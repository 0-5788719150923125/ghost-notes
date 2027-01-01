extends Node

## Spectrum - the audio front end (autoload).
##
## Owns the show's player (its track on the one mixer, [Mixer]) and reads the analyzer on the Master bus. Every frame it
## samples the analyzer across log-spaced bands, packs the result into a typed [AudioFeatures] on
## [member current], and owns the session clock. Scenes read [member current]; they never see the
## analyzer.
##
## Two backends: the live analyzer (default) and a baked timeline ([SpectrumBake], `--use-bake`) read
## from pre-computed frames for deterministic Movie Maker exports.
##
## A second one can hear a song inside the show ([member nested]: another note played on a screen,
## [NestedShow]): its song's baked frames read on a clock its host sets ([member virtual_clock]), its own
## player kept at that time ([method follow]) - never the Master bus's analyzer, gain or the command line.

## Number of log-spaced bands in [member AudioFeatures.bands].
const BAND_COUNT := AudioFeatures.BAND_COUNT
const FREQ_MIN := AudioFeatures.FREQ_MIN
const FREQ_MAX := AudioFeatures.FREQ_MAX

## dB window mapped onto 0..1. Magnitudes quieter than -DB_FLOOR read as 0.
const DB_FLOOR := AudioFeatures.DB_FLOOR

## Frames per second the offline bake is sampled at (must match bake_runner.gd).
const BAKE_FPS := 30
const Bake := preload("res://src/audio/bake.gd")

## Named-band frequency splits (Hz), low edge inclusive.
const NAMED := {
	"bass": [30.0, 150.0],
	"low_mid": [150.0, 500.0],
	"mid": [500.0, 2000.0],
	"high": [2000.0, 6000.0],
	"treble": [6000.0, 16000.0],
}

## The latest frame. Read this from anywhere; it is replaced every frame.
var current: AudioFeatures = AudioFeatures.new()
## A song heard inside the show rather than the session's: set before it enters the tree, it leaves the Master
## bus alone (no analyzer, no bookend gain) and hears only what [method hear_baked] hands it.
var nested := false

## A stable hash of the loaded audio's path - scenes seed from this so the same
## song always renders the same video. 0 when nothing is loaded.
var song_hash: int = 0
## A clock supplied from outside, in seconds; negative means "use the audio player" (every normal
## session and every render). It lets the whole schedule be replayed with no audio device and no
## encoder. It is one branch in `_process`, so everything derived below it (energy, beat, tempo, flux,
## movement) runs unchanged. See tests/show/show_timeline_probe.gd.
var virtual_clock: float = -1.0
## The render clock: in an export, show time is counted from frames rather than asked of the audio
## player. True only in a render.
##
## Movie Maker writes one video frame per engine iteration with no device pacing anything, and
## `get_playback_position()` can stall and resume, which would freeze the output picture while the
## audio plays on. Under `--fixed-fps` a frame is exactly 1/fps of show time, so counting frames is
## the definition of the clock. A/V cannot drift under it: Movie Maker writes audio at the same fixed
## rate as frames. Live playback keeps asking the player, which is the authority on where the sound is.
var render_clock := false
## An audit run's clock (`--audit-run` beside `--export`, [AuditSteps]): a render with nothing recording it, run headless as fast
## as its frames come. Show time is counted from frames as in any render, and the player is never started - nothing paces it, and
## where it plays is not the show's - so the take ends when the count reaches its length.
var free_clock := false
var _free_on := false            # ...the take running on it (what the player's `playing` is in a render)
var _render_t := 0.0
var _sig: HarmonicSignature = null       # rolling perceptual harmonic descriptor + content seed
var _sig_fast: HarmonicSignature = null  # short-memory twin for the Echo re-localizer: recognizing
                                         # that the audio moved (a loop seam) must not wait out the
                                         # seconds of context the seeding descriptor integrates

## Emitted when a loaded song reaches its end (not in idle mode). Manual loops, Auto stops at its start
## and stays in its note. Looping streams never end, so this never fires for them.
signal song_finished
## The playhead was moved ([method seek]) to [param t] on the session clock: what follows a written show re-walks to it
## ([Director]).
signal sought(t: float)

var _player: AudioStreamPlayer
var _analyzer: AudioEffectSpectrumAnalyzerInstance
## A render's own keeping of what the show makes (`--made-to`), a [MadeApart]: named by its path, as only a render has one.
const APART := "res://src/audio/made_apart.gd"
var _apart: RefCounted = null
var _tap: AudioEffectCapture          # the LIVE_TAP recorder (see the const)
var _tap_ring := PackedFloat32Array()
var _tap_pos := 0
var _tap_filled := 0
## The heard waveform ([method AudioFeatures.wave]): the show's own bus caught for a stream, and the WAV playing read off the
## disk ([HeardWave]) - its path and its header.
var _heard := HeardWave.new()
var _wav_path := ""
var _wav := {}
## The bookend: held silence before the content and after it, so the opening words are not spoken
## behind a dark screen. [member lead_in] holds playback for that many seconds while the session clock
## runs; [member tail] keeps the session alive that long after the audio ends, before
## [signal song_finished] is emitted.
##
## [member current].time is one continuous timeline across the hold, playback and tail: `_hold` during
## the hold, `lead_in + playback_position` while playing, `lead_in + length + _tail_t` during the tail.
## The bookend fade, Echo's cursor, the subtitle time base and the exporter's progress all read it.
## Delaying `play()` instead would fade in twice. Silence is not written into the file because the
## session seed comes from the audio's fingerprint (padding would change the show and invalidate the
## bake cache), and auto mode's song belongs to the user.
var lead_in := 0.0
var tail := 0.0

## Whether the loaded audio already contains the bookend silence. Auto and manual play a song that
## must not be rewritten, so the hold is performed here at playback time. A reading renders its own
## take and writes the silence into the PCM, so the ambience pad swells during the intro and the
## analyzer hears it. When true the clock needs no offset and playback is not held, but [member
## lead_in] and [member tail] are still set because the fade windows read them.
var bookend_baked := false

## Seconds over which the audio is ramped in and out alongside the picture. Applied to the Master bus,
## not the player: the analyzer runs before the bus volume, so the ramp is heard and recorded without
## dimming what the scenes see.
var fade_audio := true
## How loud what plays is heard (dB, 0 as made): a reading's take at its input gain and Level ([ReadingCast]) - read from its
## sidecar's `take_db` as it begins, so a render hears it too. Reset with the session.
var take_db := 0.0:
	set(v):
		take_db = v
		if _player != null:
			_player.volume_db = v

## The conductor: whatever plays the show's audio when it is not a
## plain file (a live reading), and so whatever the transport's play, pause, stop and
## rail drive. One at a time, registered by its owner ([method conduct]), released by it ([method
## release_conductor]), and forgotten once the owner is freed.
##
## The hooks, each optional: `play`, `pause`, `stop` () -> void; `playing`, `can_play`, `can_stop` ()
## -> bool; `position`, `length` () -> float, seconds of content (a length of 0 is nothing to scrub
## yet); `seek` (float) -> void; `stale` () -> bool. One whose show plays in another process ([StageFront]) has also what
## this one cannot know: `step` (int) -> void, `stepping` () -> bool, `held` () -> PackedStringArray, `audio` () -> String,
## `song` () -> float. With none registered, a loaded file is its own conductor.
var _conductor := {}
# ...those asked every frame
var _song_of := Callable()
var _stale_of := Callable()
var _conductor_owner: WeakRef = null

## Pause stops all of show time: the player, the held lead-in and the tail. The Director, scenes,
## media and karaoke advance by this clock, so they stop with it.
var paused := false
## How far the picture has been walked from where the paused show was left ([method step_frames]; seconds, either way): the
## clock every picture reads ([member current]) is there, the sound and what is heard of it stay where they were. 0 while it
## plays. Whatever sets its own count of what was heard against the clock takes this off it ([method mixed_time]).
var stepped := 0.0
var _stepping := false          # a paused show walked by the frame, until it plays or is sought
## A frame of a walk: an export's at its usual quality.
const STEP_FPS := 60.0
## Waiting, not paused ([method set_waiting]): show time held where it is while something the picture
## draws catches up (a table's physics baked on a thread of its own, behind a live reading). The player
## and the bookends stop as for a pause; the transport still says playing; a pause and a wait are each
## let go on their own. who -> true.
var _waits := {}
## A SHOW NEVER GOES ON INTO A STALL: as a session begins and as the last wait is let go, show time stays held, as for a wait
## of the clock's own ([constant DRAWN]), until the app's thread has begun [constant STEADY] frames in a row no more than
## [constant LONG_FRAME] seconds apart. What a show draws for the first time can hold one frame for seconds, and the sound
## already made would play on through it. Counted in frames, [constant STEADY_MOST] at the most: a machine that draws every
## frame slowly still plays.
const DRAWN := "the picture"
const STEADY := 3
const LONG_FRAME := 0.2
const STEADY_MOST := 20
var _steady := 0                # frames in a row begun in time since the hold was taken
var _steady_seen := 0           # frames in all since
var _frame_at := 0              # when the frame before began (ticks, microseconds)
## How far ahead each part that makes its picture ahead is ready ([method set_ready]): who -> seconds past now.
var _ready_of := {}

var _hold := 0.0                # counts up through the lead-in
var _held := false              # lead-in running: the player has NOT been started yet
var _tail_t := 0.0              # counts up through the tail
var _tailing := false           # audio has ended; running out the tail before signaling
var _bus_db := 0.0              # the show's trim we applied ([method _fade_show]), so it can be put back exactly
var _last_time := 0.0           # last published clock, held when the player stops mid-session
var _played_at := 0.0           # where the playing player was last said to be ([method paced])


## Where a playing player is (seconds into its stream), as even as the frames: THE PLAYER'S PLACE MOVES ONLY AS THE AUDIO IS
## MIXED, a step each mix and none between, and a show timed by the steps alone moves in fits - what goes quickly by show
## time shakes. [param place] is the player's own, [param since] the time since the last mix, [param was] what this last said,
## and [param length] the stream's (0 unknown: never past it). It never goes back by less than [constant MIX_STEP], the most
## a mix may be late by (a seek goes back further).
const MIX_STEP := 0.15

static func paced(place: float, since: float, was: float, length := 0.0) -> float:
	var at := place + maxf(since, 0.0)
	if length > 0.0:
		at = minf(at, length)
	return was if at < was and was - at < MIX_STEP else at


## The session clock as the audio was last mixed, nothing added for the time since ([method paced]): what a count kept mix
## by mix is set against (how much of a stream has been heard, [ReadingStream]), so the two step together and their
## difference stands still. The clock itself where no player is playing.
func mixed_time() -> float:
	if _has_audio and _player != null and _player.playing and virtual_clock < 0.0 and not render_clock:
		return _clock_offset() + _player.get_playback_position()
	return current.time - stepped


## A difference of two counts read one after the other ([param said]) against the one held: [param held] still where it is
## within [constant STEADY_WITHIN] of it; a change is taken once it has been said twice running ([param doubted]: it was said
## the time before too), so one read with a mix between its halves is passed over. `[held, doubted]`.
const STEADY_WITHIN := 0.002

static func steadied(held: float, said: float, doubted: bool) -> Array:
	if absf(said - held) <= STEADY_WITHIN:
		return [held, false]
	return [said, false] if doubted else [held, true]

var _has_audio := false
var _idle_time := 0.0
var _override_path := ""        # the note's song (main._begin_song); wins over CLI/default
var _loaded_path := ""          # the resolved path actually loaded (for re-launch/export)
var _ahead := {}   # the recording read before it is played: {path, stamp, stream} ([method read_ahead])

# Baked backend: a pre-computed per-frame spectrum timeline (one PackedFloat32Array of BAND_COUNT per
# frame), used by the export render (--use-bake). Live sessions leave it off.
var _baked := false
var _baked_frames: Array = []

# Smoothing / beat state.
var _energy_avg := 0.0          # slow moving average, for onset comparison
var _beat := 0.0
var _onset_high := false        # tempo: were we above the onset threshold last frame (edge detect)
var _last_beat_t := -1.0        # tempo: playback time of the previous beat onset
var _beat_period := 0.5         # tempo: smoothed seconds between onsets (~120 BPM default)

# Spectral-flux / movement state (drives audio-triggered scene changes).
var _prev_bands := PackedFloat32Array()
var _flux_fast := 0.0           # short EMA of flux - the current "agitation"
var _flux_slow := 0.0           # long EMA - the passage's baseline

# Per-band smoothing (anti-jitter). Lerp factor toward the new value each frame.
const SMOOTH := 0.4
var _sm_bands := PackedFloat32Array()
var _sm_named := PackedFloat64Array([0.0, 0.0, 0.0, 0.0, 0.0])   # bass, low mid, mid, high, treble, smoothed
var _band_lo := PackedFloat32Array()   # precomputed per-band edges
var _band_hi := PackedFloat32Array()


func _ready() -> void:
	if not nested:
		_setup_analyzer()
	_precompute_bands()
	# the show's own track, whose capture is the heard waveform; a nested song is made beside the clock ([Mixer])
	_player = Mixer.player(&"made" if nested else &"show", self)
	if not nested:
		_player.finished.connect(_on_player_finished)
		_heard.listen()
	#Audio is loaded in begin(), when main decides (a direct boot, or a note with a song opens).


## Load the chosen audio and start playback. Called once the session begins: with the note's song, or
## with "" on a direct boot (falls back to --audio, then res://audio/song.wav). Safe to re-point.
func begin(path := "") -> void:
	paused = false
	known = {}
	if not path.is_empty():
		_override_path = path
	_load_audio()
	if _has_audio:
		#A render counts its own time (see `render_clock`); read here from the same flag the app uses.
		render_clock = OS.get_cmdline_user_args().has("--export")
		free_clock = render_clock and OS.get_cmdline_user_args().has("--audit-run")
		_free_on = false
		if render_clock:
			print("ghost: render clock - show time counted from frames, not the audio player%s"
				% (" (an audit run: the player never started)" if free_clock else ""))
		var apart := _arg_value("--made-to")
		if render_clock and not apart.is_empty() and _apart == null:
			_apart = (load(APART) as GDScript).new(apart)
		var bake_file := _arg_value("--bake-file")
		if not bake_file.is_empty():
			#Pre-built cache (the export render's normal path): load and start, no in-process baking.
			_baked_frames = Bake.load_cache(bake_file, BAND_COUNT)
			_baked = not _baked_frames.is_empty()
			if _baked:
				print("ghost: loaded bake file - %d frames" % _baked_frames.size())
			else:
				push_warning("ghost: bake file missing/empty: %s" % bake_file)
		elif OS.get_cmdline_user_args().has("--use-bake"):
			_bake()                              # direct-CLI fallback (bakes in-process)
		#A reading's take writes its own bookend into its PCM and records it in its sidecar. Believe the
		#file over the request, or a file that already opens with silence would be held twice.
		_adopt_baked_bookend()
		_adopt_song()
		#The lead-in holds the first sample, not the session: the clock runs at once so scenes animate and
		#the picture fades up through the hold. _process starts playback when the hold is spent.
		_hold = 0.0
		_tail_t = 0.0
		_tailing = false
		_held = lead_in > 0.001 and not bookend_baked
		_await_drawn()
		if not _held:
			_play()
			_player.stream_paused = not _waits.is_empty()


## A nested song ([member nested]): [param stream] (the song, its file at [param path]) heard through [param frames] (its
## bake, [SpectrumBake]) on [member virtual_clock], its grid and seed from the file's sidecar as a session's are. No
## lead-in or tail: its clock's 0 is its first sample.
func hear_baked(path: String, stream: AudioStream, frames: Array) -> void:
	fade_audio = false
	_player.stream = stream
	_has_audio = stream != null
	_loaded_path = path
	song_hash = _fingerprint(path)
	_baked_frames = frames
	_baked = not frames.is_empty()
	lead_in = 0.0
	tail = 0.0
	bookend_baked = false
	_held = false
	_tailing = false
	paused = false
	_adopt_song()
	if virtual_clock < 0.0:
		virtual_clock = 0.0


## A nested show with no sound at all ([member nested]: a silent note played on a screen, timed by its storyboard): nothing heard,
## the bands quiet, its clock [member virtual_clock] as its host sets it, its seed the note's [param name]'s - the same note plays
## the same show.
func hear_silence(name: String) -> void:
	hear_baked("", null, [])
	song_hash = hash("silent:" + name)


## A nested song's sound at [param t] seconds into it while [param on], held while [param held] ([method Mixer.follow]).
func follow(t: float, on: bool, held: bool) -> void:
	Mixer.follow(_player, t, on, held)


# Pre-analyze the loaded song into a spectrum timeline (export render only). Blocks until done; Movie
# Maker only starts recording once it is ready. Cached per song.
func _bake() -> void:
	var cache := _bake_cache_path()
	_baked_frames = Bake.load_cache(cache, BAND_COUNT)
	if not _baked_frames.is_empty():
		print("ghost: loaded cached bake - %d frames" % _baked_frames.size())
	else:
		_baked_frames = Bake.bake(_loaded_path, BAKE_FPS, BAND_COUNT, FREQ_MIN, FREQ_MAX, DB_FLOOR)
		if not _baked_frames.is_empty():
			Bake.save_cache(cache, _baked_frames, BAND_COUNT)
			print("ghost: baked spectrum - %d frames (cached)" % _baked_frames.size())
	_baked = not _baked_frames.is_empty()
	if not _baked:
		push_warning("ghost: bake failed; the render will fall back to the live analyzer")


# The cache the exporter wrote for the loaded song ([method Bake.cache_path]) - or, with `--bake-from <file>`, for that file: an
# audit run plays a copy of the episode's take, and its bake is the take's, kept for the next run.
func _bake_cache_path() -> String:
	var args := OS.get_cmdline_user_args()
	var at := args.find("--bake-from")
	return Bake.cache_path(args[at + 1] if at >= 0 and at + 1 < args.size() else _loaded_path)


## A COMPOSED SONG'S OWN GRID: `{beats: PackedFloat32Array, bar: int (beats a bar), beat: float (seconds), sections:
## PackedFloat32Array}`, every time in the song's own seconds - from a file's sidecar (`grid`, [method begin]) or handed
## by what streams the song ([SongStream]). While it is set,
## the beat pulses on the song's beats (fullest on a bar's first), the beat period is its beat and the movement rises
## where its sections begin - nothing guessed from a mix whose loudness hardly moves. {} for a song read by ear. The
## spectrum and the harmony are still what is heard.
var known := {}:
	set(v):
		known = v
		_known_beats = v.get("beats", PackedFloat32Array())
		_known_bar = maxi(int(v.get("bar", 4)), 1)
		_known_has_beat = v.has("beat")
		_known_beat = float(v.get("beat", 0.5))
		_known_sections = v.get("sections", PackedFloat32Array())
## ...as a frame reads it ([method _known_frame]).
var _known_beats := PackedFloat32Array()
var _known_bar := 4
var _known_has_beat := false
var _known_beat := 0.5
var _known_sections := PackedFloat32Array()
## Seconds on the session clock where the song's own second 0 is heard (a file's held intro; a stream's start, minus
## where in the song it began): the grid's times are read against it.
var known_origin := 0.0

## Generator ring size (seconds) for streamed sessions - see begin_stream().
const STREAM_BUFFER := 4.0

## Diagnostic: record the Master bus (everything the mixer hears) into a rolling ring, written to
## user://synth/live_tap.wav on quit, to tell whether an artifact is inside the mix or after it (audio
## driver / OS). Off by default; `--live-tap` arms it for one run without touching this constant.
const LIVE_TAP := false
const TAP_SECONDS := 120.0            # rolling window: the LAST two minutes

var _streaming := false
## A stream's whole length on the session clock, its holds included, once whoever conducts it knows where it ends (a reading's
## last sentence made, its outro on the stream): 0 until then. The show's to be told ([method ShowFeed.show_length]), so a
## format closes in its outro hold live as it does rendered; never [method song_length], which is a file's.
var stream_length := 0.0


## Begin a streamed session: no file - the caller pushes PCM into the returned generator playback as it
## produces it ([VoiceStream]), and the analyzer bus hears it like a song. `fp` stands in for the file
## fingerprint as the session seed source (derived from the caller's own content, so the same input
## replays the same show). The audio path and length are unknown: the caller answers for them as it
## conducts.
func begin_stream(fp: int, sr: int) -> AudioStreamGeneratorPlayback:
	var held := paused
	stop()
	paused = held
	_player.stream = Mixer.generator(sr, STREAM_BUFFER)
	song_hash = fp
	_loaded_path = ""
	_streaming = true
	stream_length = 0.0
	_has_audio = true
	#play() first, then the caller pushes its prebuffer in the same frame, so pushed sample N plays at
	#N / sr and timing maps cannot drift.
	_player.play()
	#...held where the session is paused: a reading sought to while paused begins its new stream paused (ReadingStream.seek_now)
	#- and until its picture is drawn ([constant DRAWN])
	_await_drawn()
	_player.stream_paused = paused or not _waits.is_empty()
	return _player.get_stream_playback()


## True while the session is a streamed take (a reading said live).
func is_streaming() -> bool:
	return _streaming


## Did audio actually load for this session? An export render checks this: with no audio, song_finished
## cannot fire.
func has_audio() -> bool:
	return _has_audio


## Can this session be scrubbed at all? A file can be seeked; a generator cannot (nothing behind the
## playhead still exists), so the scrubber hides itself.
func seekable() -> bool:
	if not conductor().is_empty():
		return _hook("seek").is_valid() and scrub_length() > 0.0
	return _has_audio and not _streaming and _content_length() > 0.0


## Where the scrub bar should sit, and how long the thing is. A stream's player position resets on
## restart, so the session that owns the audio answers instead when it can (the conductor's `position`
## and `length`).
func scrub_position() -> float:
	var h := _hook("position")
	return float(h.call()) + stepped if h.is_valid() else current.time


func scrub_length() -> float:
	var h := _hook("length")
	return float(h.call()) if h.is_valid() else song_length()


## Move the playhead to [param t] on the session clock - the clock [member current].time runs on,
## bookend included, so a caller can hand back a position it read from there.
##
## Everything that reads the clock follows at once (the baked spectrum lookup, the karaoke, the bookend fade). A seeded show
## is a simulation whose scene choice, hold schedule and RNG evolve from the events it has seen: after a seek it carries on from
## the scene that is up ([Echo] pulls it back toward the content as a drift). A WRITTEN storyboard is where it is told to be: the
## [Director] hears [signal sought] and plays the entry at that moment up to it.
func seek(t: float) -> void:
	_let_step()
	sought.emit(t)
	var h := _hook("seek")
	if h.is_valid():
		h.call(t)
		return
	if not conductor().is_empty():
		return
	seek_file(t)


## The session's file heard from the one at [param path] instead, from where it is and held if it is: another take of the same
## show ([Versions]), as long as it. The show, its seed and what it was analyzed as stay the first one's. False where it will not
## load.
func swap(path: String) -> bool:
	if not _has_audio or _streaming:
		return false
	var stream := _load_external(path)
	if stream == null:
		return false
	# (where the player is, which a seek made this frame has moved and the clock has not said yet)
	var at := _clock_offset() + _player.get_playback_position() if _player.playing or _player.stream_paused else current.time
	_player.stop()
	_player.stream = stream
	_loaded_path = path
	_override_path = path
	_adopt_baked_bookend()
	if not _held and not _tailing:
		seek_file(at)
	return true


## The file's own seek, [param t] on the session clock: what [method seek] does where nothing conducts,
## and what a conductor playing a file of its own asks for ([method ReadingStream.seek]). Nothing for a stream.
func seek_file(t: float) -> void:
	if not _has_audio or _streaming or _content_length() <= 0.0:
		return
	var content := _content_length()
	var want := clampf(t, 0.0, lead_in + content + tail)
	_tailing = false
	_tail_t = 0.0
	if not bookend_baked and want < lead_in:
		#Landed inside the held silence: hold there rather than starting the audio early.
		_held = true
		_hold = want
		_player.stop()
		return
	_held = false
	var pos := clampf(want - _clock_offset(), 0.0, maxf(0.0, content - 0.05))
	if not _player.playing:
		_player.play(pos)
		#...a fresh playback, which the player does not hold where the session is paused - held again, set
		#both ways since the player skips a value it already has
		var hold := paused or not _waits.is_empty()
		_player.stream_paused = not hold
		_player.stream_paused = hold
		#...and, held, the clock put there now: a paused player is not `playing`, so [method _process] publishes the last
		#time it held until Play, and the picture, the playhead and the words would stay where they were
		if hold:
			_last_time = _clock_offset() + pos
	else:
		_player.seek(pos)


## A render begun [param t] seconds in (`--from`; [Stitch]): its frame-counted clock starts there and
## the take plays from there, so Movie Maker records only the stretch from [param t].
func render_from(t: float) -> void:
	_held = false
	_render_t = maxf(0.0, t - _clock_offset())
	if free_clock:
		_free_on = true
	elif _player.playing:
		_player.seek(_render_t)
	else:
		_player.play(_render_t)


## The take started where a render starts it: on an audit run's own count ([member free_clock]), else the player.
func _play() -> void:
	if _apart != null:
		_apart.call(&"take_starts")
	if free_clock:
		_free_on = true
	else:
		_player.play()


## Whether the take is running: an audit run's count while it is short of the take's end, else the player playing.
func _playing() -> bool:
	return _free_on if free_clock else _player.playing


## Restart the loaded song from the top without touching session state (no reseed, no reload; the
## fingerprint and analyzers carry on). Manual mode loops with this; whether the visuals restart is the
## storyboard's own business (its `loop` / `tail` fields).
func replay() -> void:
	if _has_audio and _player != null and _player.stream != null:
		_player.play()


## Pause the show where it is - the player and the bookend clock together (see `paused`). A streaming
## caller finds no room to push more audio until it resumes.
func set_paused(on: bool) -> void:
	paused = on
	if not on and _stepping:
		var at := current.time
		_let_step()
		# (a file goes on from the frame walked to; a stream's sound is already made, and goes on from where it was paused)
		seek_file(at)
	if _player != null:
		_player.stream_paused = on or not _waits.is_empty()


## Whether a paused show is being walked by the frame ([method step_frames]).
func stepping() -> bool:
	var h := _hook("stepping")
	return bool(h.call()) if h.is_valid() else _stepping


## The paused picture walked [param n] frames of [constant STEP_FPS], back where it is below 0, onto a whole one: from the
## show's start to its end, and no further ahead than a stream's sound is made. A conductor with a clock of its own (a clip
## being masked) is sought there instead. Nothing while the show plays.
func step_frames(n: int) -> void:
	if not timed() or transport_playing() or nested or render_clock or virtual_clock >= 0.0:
		return
	var h := _hook("step")
	if h.is_valid():
		h.call(n)
		return
	if not paused:
		if seekable():
			seek(clampf(scrub_position() + float(n) / STEP_FPS, 0.0, scrub_length()))
		return
	var was := _last_time + stepped
	var most := INF
	var total := scrub_length()
	if total > 0.0:
		most = maxf(total - (scrub_position() - stepped), 0.0)
	var made := _hook("ahead")
	if made.is_valid() and float(made.call()) >= 0.0:
		most = minf(most, float(made.call()))
	var to := (roundf(was * STEP_FPS) + float(n)) / STEP_FPS
	stepped = clampf(to - _last_time, -_last_time, most)
	_stepping = true
	if _last_time + stepped < was:
		sought.emit(_last_time + stepped)


func _let_step() -> void:
	stepped = 0.0
	_stepping = false


## Show time held for [param who] while [param on]: what the picture needs and has not got yet ([member
## _waits]). Never in a render, whose clock is its own.
func set_waiting(who: String, on: bool) -> void:
	if on == _waits.has(who) or (on and render_clock):
		return
	if on:
		if _waits.is_empty():
			WorkWatch.moved()
		_waits[who] = true
	else:
		_waits.erase(who)
		if _waits.is_empty() and who != DRAWN:
			_await_drawn()
	if _player != null:
		_player.stream_paused = paused or not _waits.is_empty()


## Show time held until the picture is drawn at pace ([constant DRAWN]). Never in a render or on a clock set from outside,
## whose frames are not the wall clock's.
func _await_drawn() -> void:
	if render_clock or virtual_clock >= 0.0 or nested or not _has_audio:
		return
	_waits[DRAWN] = true
	_steady = 0
	_steady_seen = 0


## A frame begun [param apart] seconds after the one before, while the show is held for its picture: let go once
## [constant STEADY] in a row came in time and nothing else holds it.
func _tick_drawn(apart: float) -> void:
	if _waits.size() > 1:
		_steady = 0
		return
	_steady = _steady + 1 if apart <= LONG_FRAME else 0
	_steady_seen += 1
	if _steady >= STEADY or _steady_seen >= STEADY_MOST:
		set_waiting(DRAWN, false)


## Whether show time is held for something that is catching up ([method set_waiting]).
func waiting() -> bool:
	var h := _hook("held")
	return not (h.call() as PackedStringArray).is_empty() if h.is_valid() else not _waits.is_empty()


## Whether it is held for something being made (a set stood on a worker, physics behind), not only for the picture to be drawn at
## pace: what the Pipeline card lists as the show being built ([WarmUp]).
func being_built() -> bool:
	var who := held_for()
	return who.size() > (1 if who.has(DRAWN) else 0)


## Who holds it ([method set_waiting]).
func held_for() -> PackedStringArray:
	var h := _hook("held")
	return h.call() if h.is_valid() else PackedStringArray(_waits.keys())


## How far ahead [param who] is ready to draw (seconds past now - [method ShowFeed.ready_ahead]), said
## every frame by what makes its picture ahead; a negative figure takes it off.
func set_ready(who: String, seconds: float) -> void:
	if seconds < 0.0:
		_ready_of.erase(who)
	else:
		_ready_of[who] = seconds


## How far ahead the show is ready to play (seconds past the playhead): the least of what the conductor
## has made (its `ahead` hook) and what every part that draws ahead has ([method set_ready]); -1 when
## nothing says. The transport shows it as buffered.
func ready_ahead() -> float:
	var h := _hook("ahead")
	var said := false
	var least := INF
	if h.is_valid():
		var a := float(h.call())
		if a >= 0.0:
			said = true
			least = maxf(a - stepped, 0.0)
	for k: Variant in _ready_of:
		said = true
		least = minf(least, float(_ready_of[k]))
	return least if said else -1.0


## The panels' name for [method set_paused].
func set_stream_paused(on: bool) -> void:
	set_paused(on)


func stream_paused() -> bool:
	return paused


# --- the conductor and the transport ---------------------

## Register [param owner] as what the transport drives, with [param hooks] (see `_conductor`). Replaces
## any other: there is one clock.
func conduct(owner: Object, hooks: Dictionary) -> void:
	_conductor_owner = weakref(owner)
	_conductor = hooks.duplicate()
	_song_of = _hook("song")
	_stale_of = _hook("stale")


## Let go, if [param owner] is the conductor; safe to call when it is not.
func release_conductor(owner: Object) -> void:
	if _conductor_owner != null and _conductor_owner.get_ref() == owner:
		_conductor_owner = null
		_conductor = {}


## The conductor's hooks, {} when none is registered or its owner has been freed or is on its way out (which releases
## it): a panel replaced in one frame is freed at its end, after the new one has begun.
func conductor() -> Dictionary:
	if _conductor_owner != null and (_conductor_owner.get_ref() == null or _leaving(_conductor_owner.get_ref())):
		_conductor_owner = null
		_conductor = {}
	return _conductor


## Whether [param o] is a node queued for deletion, or under one.
static func _leaving(o: Object) -> bool:
	var n := o as Node
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return false


func _hook(name: String) -> Callable:
	var c: Variant = conductor().get(name)
	return c if c is Callable and (c as Callable).is_valid() else Callable()


## Whether what plays is no longer what is written (the next Play reads it anew).
func stale() -> bool:
	return _stale_of.is_valid() and not conductor().is_empty() and bool(_stale_of.call())


## Is the show timed - is there anything for the transport to play? A conductor, or a loaded file or
## stream. An untimed note shows no transport.
func timed() -> bool:
	return not conductor().is_empty() or _has_audio


## Is the show playing right now (not paused, not stopped)?
func transport_playing() -> bool:
	var h := _hook("playing")
	if h.is_valid():
		return bool(h.call())
	if not conductor().is_empty():
		return false
	#Not `_player.playing` alone: setting stream_paused turns that false at once, the held bookends play
	#with the player stopped, and a wait is playing, held ([method set_waiting])
	return _has_audio and not paused and (_playing() or _held or _tailing or not _waits.is_empty())


## Can Play do anything now? A reading with no voice loaded cannot start.
func transport_can_play() -> bool:
	var h := _hook("can_play")
	if h.is_valid():
		return bool(h.call())
	return not conductor().is_empty() or _has_audio


## Is there anything for Stop to end? A conductor says (`can_stop`), else: it is playing or has
## something on the rail. A loaded file can always go back to its start.
func transport_can_stop() -> bool:
	var h := _hook("can_stop")
	if h.is_valid():
		return bool(h.call())
	if not conductor().is_empty():
		return transport_playing() or scrub_length() > 0.0
	return _has_audio


func transport_play() -> void:
	var h := _hook("play")
	if h.is_valid():
		h.call()
		return
	if conductor().is_empty() and _has_audio:
		set_paused(false)


func transport_pause() -> void:
	var h := _hook("pause")
	if h.is_valid():
		h.call()
		return
	if conductor().is_empty() and _has_audio:
		set_paused(true)


## Stop: a conductor's own stop (a reading ends and hands the stage back); a file goes back to
## its start and waits there, paused.
func transport_stop() -> void:
	var h := _hook("stop")
	if h.is_valid():
		h.call()
		return
	if conductor().is_empty() and _has_audio:
		seek(0.0)
		set_paused(true)


func transport_toggle() -> void:
	if transport_playing():
		transport_pause()
	else:
		transport_play()


## Stop playback and reset to a clean, songless state, so the next begin() starts fresh.
func stop() -> void:
	paused = false
	_let_step()
	_waits = {}
	known = {}
	_free_on = false
	if _player != null:
		_player.stream_paused = false
		_player.stop()
		_player.volume_db = 0.0      # a mid-fade session end must not mute the next
	take_db = 0.0
	_has_audio = false
	_idle_time = 0.0
	_last_time = 0.0
	_override_path = ""
	_streaming = false
	stream_length = 0.0
	song_hash = 0
	current = AudioFeatures.new()
	#Put the show's tracks back where they were: the bookend trims global buses, so a session that ended mid-fade
	#would hand the next one a quiet mixer.
	_held = false
	_tailing = false
	_hold = 0.0
	_tail_t = 0.0
	if absf(_bus_db) > 0.0001:
		_bus_db = 0.0
		_fade_show(0.0)


func _on_player_finished() -> void:
	if not _has_audio:
		return
	#Run the tail out before telling anyone the song ended: the export quits on this signal (main.gd), so
	#the deferral is the outro. Movie Maker records the audio bus, so the held silence stays locked to
	#the picture.
	if tail > 0.001 and not bookend_baked and not _tailing:
		_tailing = true
		_tail_t = 0.0
		return
	song_finished.emit()


## Read the loaded take's sidecar and adopt the bookend it was rendered with, if any. A take that
## carries `bookend` was padded at render time and its word timings are already shifted, so this sets
## `bookend_baked` rather than reconciling two offsets.
func _adopt_baked_bookend() -> void:
	bookend_baked = false
	if _loaded_path.is_empty():
		return
	var side := _loaded_path.get_basename() + ".json"
	if not FileAccess.file_exists(side):
		return
	var parsed: Variant = Files.json(side)
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var bk: Variant = (parsed as Dictionary).get("bookend")
	if typeof(bk) != TYPE_DICTIONARY:
		return
	lead_in = maxf(0.0, float((bk as Dictionary).get("in", 0.0)))
	tail = maxf(0.0, float((bk as Dictionary).get("out", 0.0)))
	bookend_baked = lead_in > 0.001 or tail > 0.001
	# ...and how loud it is heard (its input gain and its Level, written beside it): the same live and in a render
	var tdb: Variant = (parsed as Dictionary).get("take_db")
	if tdb is float or tdb is int:
		take_db = clampf(float(tdb), -40.0, 40.0)


## What a composed song's file says of itself in its sidecar (`SongBake.write_sidecar`): its grid ([member known]) and
## its seed (the show's, over the file's fingerprint). A file with neither has no grid.
func _adopt_song() -> void:
	known = {}
	if _loaded_path.is_empty() or not FileAccess.file_exists(_loaded_path.get_basename() + ".json"):
		return
	var parsed: Variant = Files.json(_loaded_path.get_basename() + ".json")
	if not (parsed is Dictionary):
		return
	var side: Dictionary = parsed
	if side.get("seed") is float:
		song_hash = int(side["seed"])
	var grid: Variant = side.get("grid")
	if grid is Dictionary and (grid as Dictionary).get("beats") is Array:
		var g: Dictionary = grid
		known = {"beats": PackedFloat32Array(g["beats"]), "bar": int(g.get("bar", 4)), "beat": float(g.get("beat", 0.5)),
			"sections": PackedFloat32Array(g.get("sections", []))}
		known_origin = _clock_offset()


## How far the session clock runs ahead of the player's own position. Zero when the bookend is baked
## into the file.
func _clock_offset() -> float:
	return 0.0 if bookend_baked else lead_in


## The show time of a stream's first sample: pushed frame N is heard at this plus N / rate - where a
## sound made to go with the picture ([Soundscape]) starts its clock.
func stream_origin() -> float:
	return _clock_offset()


## The audio's own length, without the bookend - what the player is actually playing.
func _content_length() -> float:
	if _streaming:
		return 0.0
	if _has_audio and _player != null and _player.stream != null:
		return _player.stream.get_length()
	return 0.0


## Ramp the show's tracks in over the lead-in and out over the tail, so the sound arrives and leaves with
## the picture. Equal-power rather than linear: a linear ramp on a sustained bed dips audibly mid-way.
func _apply_bookend_gain(t: float) -> void:
	if not _has_audio:
		return
	var g := 1.0
	if lead_in > 0.001:
		g = minf(g, clampf(t / lead_in, 0.0, 1.0))
	if tail > 0.001:
		var total := song_length()
		if total > 0.0:
			g = minf(g, clampf((total - t) / tail, 0.0, 1.0))
	var want := -80.0 if g <= 0.0005 else linear_to_db(sqrt(g))
	if absf(want - _bus_db) < 0.05:
		return
	_bus_db = want
	_fade_show(want)


## The show's own tracks faded [param db]: what it plays and what it makes beside its clock, never the Master, so a card's Test
## heard alone beside a show held at its opening is heard.
func _fade_show(db: float) -> void:
	Mixer.fade(&"show", db)
	Mixer.fade(&"made", db)


## The filesystem path of the song actually loaded (or "" if idle); the exporter re-passes it to the
## Movie Maker render.
func audio_path() -> String:
	var h := _hook("audio")
	return String(h.call()) if h.is_valid() else _loaded_path


## Length of the loaded song in seconds (0 when idle / unknown); the exporter compares it with the
## playback position ([member current].time) to know it is near the end.
func song_length() -> float:
	if _song_of.is_valid() and not conductor().is_empty():
		return float(_song_of.call())
	#The whole timeline, bookend included, because that is the clock `current.time` runs on: the fade,
	#Echo's arc roll and the exporter's percentage compare against it.
	var content := _content_length()
	if content <= 0.0:
		return 0.0                       # streaming and not yet measured: unknown
	if bookend_baked:
		return content                   # the file already spans the bookend
	return lead_in + content + tail


## The current perceptual harmonic descriptor (12 chroma + coarse shape, normalized), for smooth
## content-driven modulation of a scene's dynamics. Empty until the analyzer is up.
func harmonic_signature() -> PackedFloat32Array:
	return _sig.vector() if _sig != null else PackedFloat32Array()

## The fast descriptor (same shape, ~0.7 s of context instead of 2.5 s) for listeners that must notice
## a content change quickly, like the [Echo] re-localizer, at the cost of jitter.
func harmonic_signature_fast() -> PackedFloat32Array:
	return _sig_fast.vector() if _sig_fast != null else PackedFloat32Array()

## A coarse content seed (SimHash bucket) from the harmonics right now: the same for the same music
## even re-encoded or cut up. `bits` sets bucket width (fewer = wider, more robust). For discrete
## choices (which scene / behavior).
func harmonic_bucket(bits := 10) -> int:
	return _sig.bucket(bits) if _sig != null else 0


## A live harmonic-derived seed bias, meant to be XOR-mixed into any seed expression: it biases the
## existing seed (session identity, scene index, history stay) so the harmonics steer the sampled
## randomness. Read it at the moment a thing is instanced. Coarse and smoothed, so it survives
## re-encoding and a cut-out segment carries its own.
func seed_bias() -> int:
	if _sig == null:
		return 0
	return _sig.bucket(12) * 0x2545F4914F6CDD1D   # spread the coarse harmonic bucket across the bits


func _exit_tree() -> void:
	_write_tap()
	if _apart != null:
		_apart.call(&"end")


## Dump the LIVE_TAP ring (oldest -> newest) as a WAV at the bus mix rate: the actual mixer output.
func _write_tap() -> void:
	if _tap == null or _tap_filled == 0:
		return
	var rate := int(AudioServer.get_mix_rate())
	var n := _tap_filled
	var start := (_tap_pos - n + _tap_ring.size()) % _tap_ring.size()
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var v := clampf(_tap_ring[(start + i) % _tap_ring.size()], -1.0, 1.0)
		bytes.encode_s16(i * 2, int(v * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = bytes
	Files.save_wav(wav, "user://synth/live_tap.wav")
	print("ghost: live tap written -> %s (%.1fs @ %d Hz)" % [
		ProjectSettings.globalize_path("user://synth/live_tap.wav"),
		float(n) / float(rate), rate])


# The mixer's graph made ([Mixer.build]: the analyzer and the limiter on the Master bus), its analyzer taken; and the diagnostic
# tap armed where it is asked for.
func _setup_analyzer() -> void:
	Mixer.build()
	_analyzer = Mixer.analyzer()
	if LIVE_TAP or OS.get_cmdline_user_args().has("--live-tap"):
		_tap = Mixer.tap()
		_tap_ring.resize(int(TAP_SECONDS * AudioServer.get_mix_rate()))
		print("ghost: LIVE TAP armed - last %ds of the Master bus -> synth/live_tap.wav on quit (mix %d Hz, out latency %.1f ms, device '%s')"
			% [int(TAP_SECONDS), int(AudioServer.get_mix_rate()),
				AudioServer.get_output_latency() * 1000.0, AudioServer.get_output_device()])


# Log-spaced band edges, computed once.
func _precompute_bands() -> void:
	_band_lo.resize(BAND_COUNT)
	_band_hi.resize(BAND_COUNT)
	var ratio := FREQ_MAX / FREQ_MIN
	var centers := PackedFloat32Array()
	centers.resize(BAND_COUNT)
	for i in BAND_COUNT:
		_band_lo[i] = FREQ_MIN * pow(ratio, float(i) / float(BAND_COUNT))
		_band_hi[i] = FREQ_MIN * pow(ratio, float(i + 1) / float(BAND_COUNT))
		centers[i] = sqrt(_band_lo[i] * _band_hi[i])     # geometric center (log-spaced)
	_sig = HarmonicSignature.new(centers)
	_sig_fast = HarmonicSignature.new(centers, 0.7)


func _process(delta: float) -> void:
	# drain the LIVE_TAP capture into the rolling ring (mono-averaged)
	if _tap != null:
		while _tap.get_frames_available() > 0:
			var got := _tap.get_buffer(mini(_tap.get_frames_available(), 4096))
			if got.is_empty():
				break
			for v in got:
				_tap_ring[_tap_pos] = (v.x + v.y) * 0.5
				_tap_pos = (_tap_pos + 1) % _tap_ring.size()
			_tap_filled = mini(_tap_filled + got.size(), _tap_ring.size())
	_heard.drain()
	if _apart != null:
		_apart.call(&"drain")
	var began := Time.get_ticks_usec()
	if _waits.has(DRAWN):
		_tick_drawn(float(began - _frame_at) * 1e-6)
	_frame_at = began

	var f := AudioFeatures.new()

	#--- the bookend clock (see lead_in / tail) ---
	#Held silence counts as session time so the picture can fade up through it, but the bands stay zero
	#(scenes idle and the Director holds one shot). A pause holds it where it is (see `paused`).
	if _held:
		if not paused and _waits.is_empty():
			_hold += delta
		if _hold >= lead_in:
			_play()
			_held = false
	elif _tailing:
		if not paused and _waits.is_empty():
			_tail_t += delta
		if _tail_t >= tail:
			_tailing = false
			song_finished.emit()

	if virtual_clock >= 0.0:
		#A clock from outside (see `virtual_clock`). Everything below runs as in a render. The held lead-in
		#and the tail are silence here too: bands fill only where the player would be playing.
		f.time = virtual_clock
		var pos := virtual_clock - _clock_offset()
		if pos >= 0.0 and pos < _content_length():
			if _baked:
				_fill_bands_baked(f)
			else:
				_fill_bands(f)
			_hear(f, pos)
	elif _has_audio and _playing():
		#The render clock: accumulated fixed-fps time, not the player's position (see `render_clock`).
		if render_clock:
			_render_t += delta
			f.time = _clock_offset() + _render_t
			# (an audit run's take ends where its count reaches its length, as a player's would: the tail, then the end)
			if free_clock and _render_t >= _content_length():
				_free_on = false
				_on_player_finished.call_deferred()
		else:
			_played_at = paced(_player.get_playback_position(),
				AudioServer.get_time_since_last_mix() if Engine.get_write_movie_path().is_empty() else 0.0, _played_at,
				_content_length())
			f.time = _clock_offset() + _played_at
		if _baked:
			_fill_bands_baked(f)
		else:
			_fill_bands(f)
		_hear(f, f.time - _clock_offset())
	elif _held or _tailing:
		#Bookend silence: continuous with the playing branch above, only quiet.
		f.time = _hold if _held else lead_in + _content_length() + _tail_t
	elif _has_audio:
		#A loaded session never falls back to the idle clock: the player can stop while audio is loaded (past
		#the end, or a seek onto the last fraction of a second), and reverting to `_idle_time` would restart
		#the clock from zero. Hold the last position; the tail and the finish signal own what happens next. A
		#paused or waiting player is not `playing` either: it is held here, where a seek puts it ([method seek_file]).
		f.time = _last_time
	else:
		_idle_time += delta
		f.time = _idle_time
		# bands stay zero; scenes idle-animate on f.time
	_last_time = f.time
	if _stepping:
		f.time += stepped
		var heard_at := f.time - _clock_offset()
		if _baked and heard_at >= 0.0 and heard_at < _content_length():
			_fill_bands_baked(f)
			_hear(f, heard_at)
	if fade_audio:
		_apply_bookend_gain(f.time)

	# Overall energy: mean of the spectrum, lightly smoothed.
	var sum := 0.0
	for v in f.bands:
		sum += v
	var raw_energy := sum / float(max(1, f.bands.size()))
	f.energy = raw_energy

	# Beat: pulse when energy jumps above its slow average.
	_energy_avg = lerpf(_energy_avg, raw_energy, 0.08)
	var onset := raw_energy > _energy_avg * 1.4 + 0.02
	#Tempo: on the rising edge of an onset, measure the interval since the last one and fold it into a
	#smoothed beat period. Implausible gaps (~30..270 BPM) are rejected.
	if onset and not _onset_high:
		if _last_beat_t >= 0.0:
			var ibi := f.time - _last_beat_t
			if ibi > 0.22 and ibi < 2.0:
				_beat_period = lerpf(_beat_period, ibi, 0.2)
		_last_beat_t = f.time
	_onset_high = onset
	if onset:
		_beat = 1.0
	else:
		_beat = maxf(0.0, _beat - delta * 4.0)
	f.beat = _beat
	f.beat_period = _beat_period

	_compute_movement(f)
	if not known.is_empty():
		_known_frame(f)
	current = f

	#Roll the perceptual harmonic descriptor and its content seed, so scenes can be seeded from the
	#harmonics rather than the file (HarmonicSignature).
	if _sig != null:
		_sig.update(f.bands, f.bass + f.low_mid, f.mid, f.high + f.treble, f.flux, delta)
	if _sig_fast != null:
		_sig_fast.update(f.bands, f.bass + f.low_mid, f.mid, f.high + f.treble, f.flux, delta)


## Where frame [param f]'s heard waveform is read from ([method AudioFeatures.wave]): the WAV playing, read [param pos] seconds
## into it; else, for the session's own player, what its bus played (a stream, a file of another kind).
func _hear(f: AudioFeatures, pos: float) -> void:
	if _loaded_path != _wav_path:
		_wav_path = _loaded_path
		_wav = HeardWave.wav_info(_loaded_path) if _loaded_path.to_lower().ends_with(".wav") else {}
	if not _wav.is_empty():
		f.hear_wav(_wav_path, _wav, pos)
	elif not nested:
		f.hear_from(_heard.caught())


# The grid a composed song hands ([member known]) laid over this frame: the beat a pulse from the last beat (decaying as
# an onset's does, fullest on a downbeat), the period the song's beat, the movement up for two seconds after a section
# begins.
func _known_frame(f: AudioFeatures) -> void:
	var t := f.time - known_origin
	var beats := _known_beats
	var i := beats.bsearch(t, true) - 1
	if i >= 0:
		var since := t - beats[i]
		var peak := 1.0 if i % _known_bar == 0 else 0.75
		f.beat = maxf(0.0, peak - since * 4.0) if since >= 0.0 else 0.0
	if _known_has_beat:
		f.beat_period = _known_beat
	var secs := _known_sections
	var k := secs.bsearch(t, true) - 1
	if k >= 0 and t - secs[k] < 2.0:
		f.movement = maxf(f.movement, 1.0 - (t - secs[k]) / 2.0)


# Spectral flux plus a sliding-window movement score: flux is how much new frequency content arrived
# this frame; movement is the short-term flux against the passage's own baseline, so it spikes at
# section changes and stays low through a steady groove.
func _compute_movement(f: AudioFeatures) -> void:
	var flux := 0.0
	if _prev_bands.size() == f.bands.size() and f.bands.size() > 0:
		for i in f.bands.size():
			flux += maxf(0.0, f.bands[i] - _prev_bands[i])
		flux /= float(f.bands.size())
	_prev_bands = f.bands.duplicate()
	f.flux = flux

	_flux_fast = lerpf(_flux_fast, flux, 0.18)
	_flux_slow = lerpf(_flux_slow, flux, 0.012)
	# How far the recent agitation sits above the running baseline.
	var ratio := _flux_fast / (_flux_slow + 0.0008)
	f.movement = clampf((ratio - 1.3) * 0.7, 0.0, 1.0)


# Sample the analyzer into f.bands and the named fields, EMA-smoothed against the previous frame.
func _fill_bands(f: AudioFeatures) -> void:
	if _sm_bands.size() != BAND_COUNT:
		_sm_bands.resize(BAND_COUNT)
	f.bands.resize(BAND_COUNT)
	for i in BAND_COUNT:
		var raw := _band_energy(_band_lo[i], _band_hi[i])
		_sm_bands[i] = lerpf(_sm_bands[i], raw, SMOOTH)
		f.bands[i] = _sm_bands[i]
	f.bass = _smooth_named(0, NAMED.bass)
	f.low_mid = _smooth_named(1, NAMED.low_mid)
	f.mid = _smooth_named(2, NAMED.mid)
	f.high = _smooth_named(3, NAMED.high)
	f.treble = _smooth_named(4, NAMED.treble)


# Baked counterpart of _fill_bands: read the band frame at the current playback time and apply the
# same EMA smoothing. Named bands are aggregated from the 64 baked bands.
func _fill_bands_baked(f: AudioFeatures) -> void:
	if _sm_bands.size() != BAND_COUNT:
		_sm_bands.resize(BAND_COUNT)
	f.bands.resize(BAND_COUNT)
	#The bake is of the file, so it is indexed by the file's position: the session clock less the held
	#lead-in.
	var idx := clampi(int((f.time - _clock_offset()) * BAKE_FPS), 0, _baked_frames.size() - 1)
	var raw: PackedFloat32Array = _baked_frames[idx]
	for i in BAND_COUNT:
		_sm_bands[i] = lerpf(_sm_bands[i], raw[i], SMOOTH)
		f.bands[i] = _sm_bands[i]
	f.bass = _named_baked(0, raw, NAMED.bass)
	f.low_mid = _named_baked(1, raw, NAMED.low_mid)
	f.mid = _named_baked(2, raw, NAMED.mid)
	f.high = _named_baked(3, raw, NAMED.high)
	f.treble = _named_baked(4, raw, NAMED.treble)


# A named band (its [member _sm_named] slot) averaged from the baked log bands over its frequency range, smoothed.
func _named_baked(slot: int, raw: PackedFloat32Array, pair: Array) -> float:
	var ratio := FREQ_MAX / FREQ_MIN
	var b0 := clampi(int(BAND_COUNT * log(float(pair[0]) / FREQ_MIN) / log(ratio)), 0, BAND_COUNT - 1)
	var b1 := clampi(int(BAND_COUNT * log(float(pair[1]) / FREQ_MIN) / log(ratio)), 0, BAND_COUNT - 1)
	var s := 0.0
	for b in range(b0, b1 + 1):
		s += raw[b]
	var rawv := s / float(maxi(1, b1 - b0 + 1))
	var v := lerpf(_sm_named[slot], rawv, SMOOTH)
	_sm_named[slot] = v
	return v


# A named band (its [member _sm_named] slot), EMA-smoothed like the spectrum.
func _smooth_named(slot: int, pair: Array) -> float:
	var raw := _band_energy(pair[0], pair[1])
	var v := lerpf(_sm_named[slot], raw, SMOOTH)
	_sm_named[slot] = v
	return v


# One band: magnitude over a frequency range, mapped from dB to 0..1.
func _band_energy(lo: float, hi: float) -> float:
	var mag := _analyzer.get_magnitude_for_frequency_range(
		lo, hi, AudioEffectSpectrumAnalyzerInstance.MAGNITUDE_MAX)
	var db := linear_to_db(mag.length())
	return clampf((db + DB_FLOOR) / DB_FLOOR, 0.0, 1.0)


# Resolve a stream from `--audio <path>` or res://audio/song.wav and load it.
func _load_audio() -> void:
	var path := _audio_path_from_args()
	var stream: AudioStream = null

	if not path.is_empty():
		stream = _load_external(path)
		if stream == null:
			push_warning("ghost: could not load audio at %s" % path)
	if stream == null and ResourceLoader.exists("res://audio/song.wav"):
		path = "res://audio/song.wav"
		stream = load(path)

	if stream != null:
		_player.stream = stream
		_has_audio = true
		song_hash = _fingerprint(path)
		_loaded_path = path
	else:
		print("ghost: no audio loaded - scenes will idle-animate.")


# A content fingerprint of the audio file, so the seed matches the same sound whatever the file's name
# or location. Samples up to ~768 KB from the start, middle and end plus the byte length. Falls back to
# the path hash if the bytes can't be read. (A perceptual signature that also matches re-encodes is
# planned; see next/roadmap.md.)
func _fingerprint(path: String) -> int:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return hash(path)
	var size := f.get_length()
	var chunk := 262144
	var acc := PackedByteArray()
	acc.append_array(f.get_buffer(chunk))                 # start
	if size > chunk * 2:
		f.seek(size / 2)
		acc.append_array(f.get_buffer(chunk))             # middle
	if size > chunk:
		f.seek(maxi(0, size - chunk))
		acc.append_array(f.get_buffer(chunk))             # end
	f.close()
	return hash(acc) ^ int(size * 0x9E3779B1)


# Value following a `--flag` in the user args, or "".
func _arg_value(flag: String) -> String:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == flag and i + 1 < args.size():
			return args[i + 1]
	return ""


func _audio_path_from_args() -> String:
	if not _override_path.is_empty():
		return _override_path
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--audio" and i + 1 < args.size():
			return args[i + 1]
	return ""


## The file at [param path] read on a worker and held for the [method begin] that plays it (`await` it): a take of minutes is most
## of a second to read. Nothing for a file the engine does not read itself, which [method begin] then reads.
func read_ahead(path: String) -> void:
	if is_ahead(path) or not _reads(path.to_lower()):
		return
	var stamp := FileAccess.get_modified_time(path)
	var stream: AudioStream = await Workers.away(_read.bind(path), "a recording read")
	if stream != null:
		_ahead = {"path": path, "stamp": stamp, "stream": stream}


## Whether the file at [param path], as it is now, is read and held ([method read_ahead]).
func is_ahead(path: String) -> bool:
	return String(_ahead.get("path", "")) == path and int(_ahead["stamp"]) == FileAccess.get_modified_time(path)


## Whether the engine reads a file named [param lower] itself.
static func _reads(lower: String) -> bool:
	return lower.get_extension() in ["wav", "mp3", "ogg", "oga"]


static func _read(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"wav":
			return AudioStreamWAV.load_from_file(path)
		"mp3":
			return AudioStreamMP3.load_from_file(path)
	return AudioStreamOggVorbis.load_from_file(path)


# External (non-res://) files via the runtime loaders, by extension.
func _load_external(path: String) -> AudioStream:
	if is_ahead(path):
		var kept: AudioStream = _ahead["stream"]
		_ahead = {}
		return kept
	var lower := path.to_lower()
	if _reads(lower):
		return _read(path)
	if lower.ends_with(".flac"):
		return _load_flac(path)
	if ResourceLoader.exists(path):
		return load(path)
	return null


# Godot has no runtime FLAC loader, so transcode to a temp WAV with ffmpeg. Degrades gracefully while
# FFmpeg is not there yet.
func _load_flac(path: String) -> AudioStream:
	var tmp := ProjectSettings.globalize_path("user://ghost_flac.wav")
	var code := Deps.execute("ffmpeg", ["-y", "-loglevel", "error", "-i", path, tmp])
	if code == 0 and FileAccess.file_exists(tmp):
		return AudioStreamWAV.load_from_file(tmp)
	Provision.ensure("ffmpeg")
	push_warning("ghost: FLAC playback needs FFmpeg to decode %s - %s" % [path, Deps.hint("ffmpeg")])
	return null
