extends VBoxContainer
class_name SoundCard

## SoundCard - the note's Sound: what the show is timed by and heard with. ITS SONGS ARE A LIST, never a source picked from a mode
## list: each song an entry of its own kind ([constant KINDS]: a song from a file, a song COMPOSED for the note, another note's
## song), "+ Add" offering those kinds, and no song an empty list. WHICH SOUND TIMES THE NOTE IS WORKED OUT FROM WHAT IS
## ATTACHED: with nothing else to time it (a Voice reading it, [method clock_elsewhere]) the note is timed by its song, and plays
## one; beside a reading, every song from a file or another note is laid under the voice, each from its Start at (a moment of its
## own, as a link to a video starts it there) and coming in after its Shift by (a moment of the show), once or looped, at its own
## Level - tracks of the one mix the reading is heard in ([SongUnder], [Mixer]). A STREAM is a song from an address ([MediaFeed]:
## a video's page, a station or a stream, a file), fetched once and kept, laid under the reading as a file is - or IN THE CROWD,
## heard from where a crowd's speaker would be ([PlacedSound]: its seat, presence, room, echo, lean and near) and ducked under the
## voice as the crowd is ([member SongBed.duck]); the card moves a fetch and a placing along as it draws, and an export waits for
## both ([method under_blocked]). Its block is `sound:`, the songs its `songs` (`{kind, path | note | address, start, into, loop,
## level}`, a stream's `crowd` and its place) and the composed song's settings at its top, where the composer reads them; a block
## written before the list names a `source` (or a Song's `song: {path}`), read into the list ([method listed]) and written so at
## the card's next change.
##
## Composed, the card is choices, not a DAW: a REFERENCE (a song file the importer reads for its grid, key, chords, form, drums
## and melody - never its sound), the tempo and key (the reference's, or drawn), and its PARTS as entries ([EntryCard]): each its
## pattern and instrument (rows of [SongParts] and [Instruments]), its level, muted or not, a Roll that draws the part again and
## Roll notes, that draws only its notes (its pattern and sound kept).
## The Voice entry sings the note's words ([Lyrics]): its melody (the reference's, composed for the words, or recited), its singer
## (a Kokoro reader, or a voice kept in the library) and how tuned it is (0 a singer's glides and vibrato, 1 every note a hard
## step). THE SONG'S CODE is every setting at once ([SongCode]): it changes as anything on the card does, and a code entered there
## brings that song's settings back. EVERY PART IS USED IN THE SECTIONS IT IS GIVEN: a toggle a section of the song on its entry
## (a voice's, a section of the words), dimmed while the line-ups and the roll choose, set once one is pressed. A SONG HAS UP TO
## FOUR VOICES, each an entry of its own: what it sings (the tune, or a harmony to it) and who sings - a voice
## kept in the library, designed on a Voice card with its Tone and how it sings in its Lab, or one of Kokoro's readers
## ([Singers]); the card keeps no voice of its own. The first voice's Melody is how the tune is made. A ROLL DRAWS EVERY SETTING
## ([method Composer.rolled]): the song's Roll leaves only the reference, the parts, what is muted and where the words are pinned;
## a part's Roll draws that part alone. A setting the roll drew shows what it drew, dimmed; moved by hand it is set. Back (‹)
## walks to the song before each roll or code entered.
##
## What is made is the Pipeline card's ([method pipeline]): the reference read, the lines sung, the mix rendered
## ([SongBake]), each a row; Generate makes what is missing. A new mix is the note's song: the panel loads it
## ([signal baked]). The score opens on the one Timeline from beside Play, as every note's timeline does
## ([SoundTimeline], [TimelineDock]). The song is exported from the bottom-right row: on a note with no video the row's
## ⤓ is the card's (`sound_export`, where the shared one is off screen), and writes the mix where the author picks, as
## WAV, FLAC, MP3 or OGG; a note with a Format exports its video, the song in it.

## Under the sound effects, THE SOUNDS A SHOW MAKES ON ITS OWN ([MadeSounds]: a studio's acts, each heard from its motion), handed
## through the context's `show_sounds` ([ShowSounds]) so the card names no show; a show that makes them brings the card.
##
## EACH EPISODE KEEPS ITS OWN SONGS where its format keeps episodes' own things ([member episode], [EpisodeOwn]'s row [constant
## OWN_ROW]): the list shown is the episode's, the note's block keeps its own all the while, and an episode that keeps none yet
## shows the note's until its first change. Each song has a padlock: a new episode begun from another keeps the locked songs and
## starts without the unlocked ones, which stay with the episodes that had them ([method keep_episode]).
##
## The block this card keeps under a document's `ghost:` key.
const KEY := "sound"
## The row of an episode's own ([EpisodeOwn]) its songs are kept in.
const OWN_ROW := "sound.songs"
## The episode whose songs this card last read ("" none yet), and its list as read or last written here.
var _songs_for := ""
var _songs_read: Array = []
## What a song of the list can be, each an entry of its own kind: what "+ Add" offers.
const KINDS := {
	"file": {"label": "A sound from a file",
		"blurb": "A sound from a file: the note's sound, its beat and spectrum driving the scenes - or, beside a voice reading the note, laid under the reading."},
	"composed": {"label": "A composed song",
		"blurb": "A song composed for the note from its choices and its seed, every sound synthesized, the note's words sung."},
	"made": {"label": "A song composed for the episode",
		"blurb": "A song the note's Composer writes from what you say it is to be: every sound synthesized, any words sung. Each episode keeps its own; locked, the next keeps it too, and unlocked, Generate writes it again there."},
	"note": {"label": "Another note's song",
		"blurb": "The song another note plays: its composed mix (made again first, where its song changed since), or its file. Compose a song in a note of its own and add it here."},
	"stream": {"label": "A stream",
		"blurb": "Sound from an address, opened as a media player opens one: a video's page (YouTube and the many sites like it), a radio station's or a stream's address, or a file. Fetched once and kept, so the show always hears the same sound; beside a reading it is laid under the voice, or heard in the crowd as one more speaker there."},
}
## The kinds of song laid under a reading: a composed song is timed by its own grid, so it plays in a note of its own.
const UNDER_KINDS := ["file", "note", "stream", "made"]
## Where a stream heard in the crowd stands among the crowd's voices: the dials a crowd's speaker has, kept in its entry.
const CROWD_ROWS := {
	"seat": {"type": "angle", "label": "Seat", "default": PlacedSound.PLACE["seat"],
		"blurb": "Where it is heard from, in degrees round the listener: 0 straight ahead, 90 to the right, -90 to the left, 180 behind."},
	"presence": {"type": "fraction", "label": "Presence", "default": PlacedSound.PLACE["presence"],
		"blurb": "How close it is: 1 right here; lower, farther off, its highs dulled first the way air does, then quieter."},
	"near": {"type": "fraction", "label": "Near", "default": PlacedSound.PLACE["near"],
		"blurb": "Coming nearer and backing off now and then, as a crowd's voices do. 0 is still; higher, it moves farther and more often."},
	"lean": {"type": "fraction", "label": "Lean", "default": PlacedSound.PLACE["lean"],
		"blurb": "Swaying from one side to the other now and then. 0 is still."},
	"room": {"type": "fraction", "label": "Room", "default": PlacedSound.PLACE["room"],
		"blurb": "The space it is heard in: low a small close one, high a hall that rings on."},
	"echo": {"type": "fraction", "label": "Echo", "default": PlacedSound.PLACE["echo"],
		"blurb": "A repeat off a near wall: low it fuses with the sound, high a slapback heard apart."},
}
## Seconds between looks at a stream being fetched or placed.
const STREAM_EVERY := 0.5
## What a song of a file or another note keeps of its own: its file or note, and where it starts, whether it loops and its level
## under a reading. A block written before the list kept them at its top.
const SONG_FIELDS := ["path", "note", "start", "loop", "level"]
## The folder in the note's own folder a composed Sound keeps what it makes in.
const FOLDER := "sound"
## Its timeline's place among a note's ([method Transport.offer_timeline]): the clock's, as a reading's words.
const TIMELINE_RANK := 1
## Seconds a change waits before the stream takes it: a dial dragged is many changes.
const STREAM_SETTLE := 0.3
## The most songs Back keeps.
const HISTORY_MOST := 64
## A song laid under a reading: its level over its own (dB), as it starts and its range, the bottom of it off
## ([constant SongBed.SILENT]).
const UNDER_LEVEL := -12.0
const UNDER_LEVELS := Vector2(SongBed.SILENT, 24.0)
## The Level of a song under a reading, kept in its entry's `level`.
const UNDER_ROWS := {
	"level": {"type": "level", "label": "Level", "min": SongBed.SILENT, "max": UNDER_LEVELS.y, "default": UNDER_LEVEL,
		"blurb": "How loud the song is under the voice, in dB over the song's own loudness, all the way down to off: heard while the reading plays (a few seconds on, as the voice ahead is already laid)."},
}
## A part's Muted, kept in its `mute`.
const MUTE_ROWS := {"mute": {"type": "toggle", "label": "Muted", "blurb": "Silent in the mix, kept in the song."}}
## The dials a roll draws and a hand may set, each drawn by a form at what the roll drew, dimmed, until it is moved ([method
## _drawn_dial]): the song's Likeness and Tempo, a part's Level, a voice's Tune and Vocoder. Reset, it is drawn again.
const DIALS := {
	"likeness": {"type": "fraction", "label": "Likeness",
		"blurb": "How much of the reference a roll keeps: each thing it has - its tempo, key, form, chords, drums, bass line and tune - kept with this chance, each drawn again at every roll. At 1 the reference's own song in a new band; at 0 everything drawn afresh, only the words the same. Dimmed, the roll drew it; moved, it is set."},
	"tempo": {"type": "number", "label": "Tempo", "min": 0.0, "max": 200.0, "step": 1.0, "suffix": " BPM", "unset": 0.0,
		"blurb": "Beats a minute. Dimmed, the roll drew it (in the range the drums' pattern is played at, or the reference's, as often as Likeness says); moved, it is set; at 0, drawn again."},
	"level": {"type": "level", "label": "Level", "min": -24.0, "max": 6.0,
		"blurb": "How loud this part is in the mix, in decibels. Dimmed, the roll drew it; moved, it is set."},
	"tune": {"type": "fraction", "label": "Tune",
		"blurb": "How tuned the voice is: at 0 a singer's own glides into each note, its vibrato and drift; at 1 every note a hard step, the tuned sound of a vocoder or a pitch corrector. Dimmed, the roll drew it; moved, it is set."},
	"vocoder": {"type": "fraction", "label": "Vocoder",
		"blurb": "How much of the voice is heard through a vocoder: a synth playing the melody's own notes, given the voice's words. At 1 the robot alone, every note exactly in tune; at 0 the voice as it sings. Dimmed, the roll drew it; moved, it is set."},
}
## How long another note's song, once asked after, is held before it is asked again (s): the panel asks many times a second.
const OTHER_EVERY := 2.0

## A file was picked for the file source: its path. The panel writes it into the note and opens the note again.
signal chosen(path: String)
## A mix was made: the panel loads it as the note's song.
signal baked(path: String)
## What the card says, for the panel's status line.
signal noted(msg: String)
## A song of the list changed, or what is said of one: for a card that shows some of them too ([method voices]).
signal songs_changed

var _block := {}
var _note := ""                 # the note's file
var _note_folder := ""          # the note's own folder
var _bake: SongBake = null
var _section: MadeSteps = null
var _status := ""
var _made := {}                 # what the last mix was made from: {hash, at}
var _score := {}                # the score as it stands, worked out when asked
var _score_of := ""             # ...for this block and these words
var _dock: TimelineDock = null
var _open := {}                 # the part entries open
var _dialog: FileDialog = null
var _words_text := ""           # the note's words as last read (at a make, a timeline, the note re-read)
var _score_hash := ""           # the score's own hash, worked out with it
var _kept := 0                  # takes kept, counted when they change
var _after_reading := false     # a make waiting on the reference being read
var _making_hash := ""          # the score a bake under way was made from
var _ref_seen := 0              # counts the reference's readings, so a score is worked out again after one
var _ref := {}                  # the reference as read, held (read from disk at the start and after a reading)
var _ref_stamp_now := ""        # the chosen reference file as it stands: its path and when it last changed
var _voices := {}               # the kept voices that can sing ([method Singers.kept]), read once a library version
var _voices_at := -1
var _stream_wait := 0.0         # seconds to the next look at the streams
var _streams_said := ""         # the streams' lines at the last look: their entries said again when they change

var _songs_box: VBoxContainer  # an entry a song ([EntryCard])
var _none: Label                # what an empty list says
var _add_song: MenuButton       # "+ Add", offering the kinds
var _open_songs := {}           # the song entries open, by key
var _songs_stamp := "-"         # what the entries were drawn from: drawn again only when it changes
## Each song's entry and its own controls, in the list's order: `{entry, info, pick, start, loop, level}` (those it has).
var _song_rows: Array = []
var _parked: Control            # where the composed song's settings wait while no entry shows them
var _composed_box: VBoxContainer
var _ref_name: Label
var _ref_info: Label
var _roll_form: SchemaForm      # the song's Likeness (shown with a reference) and Tempo, at what the roll drew where unset
var _roll_info: Label           # what this roll drew
var _key: OptionButton
var _code: LineEdit             # the song's settings as one code
var _form_box: VBoxContainer
var _parts_box: VBoxContainer
var _add: MenuButton
var _status_label: Label
var _save: Button              # the song's ⤓ in the bottom-right row, where a note with no video has none
var _video := false            # the note exports a video (it has a Format): its ⤓ is the shared one
var _line: RowStatus = null    # the export's progress line, over the bottom-right row
var _stream: SongStream = null # the song heard as it is made, in a session a person plays
var _away := false             # ...whose show plays in another process ([StageFront]): its stream is begun there alone
var _live := false             # this panel is a session a person plays, not an export's render
var _begin_stream := Callable()
var _end_stream := Callable()
var _settle := 0               # the last change's number: the stream takes the score once no later one comes
var _typed := false            # the code field holds what a person typed, not the code as the settings stand
var _history: Array = []       # the codes before each roll or code entered, the latest last (Back walks them)
var _back: Button
var _saving_as := ""           # the file the mix is being exported to
var _clock_by := ""            # what else times the note (a Voice reading it): its label, "" for nothing - the song is not played
var _episode := ""             # the folder of the episode up now that keeps its own songs ("" none)
var _note_songs: Array = []    # the note's own songs, as its block keeps them, while an episode's are shown
var _note_read := false        # whether the note's songs were read once: those it gains after join the episode's
var _effects: SoundEffectsPart = null
var _made_songs: MadeSongs = null   # the songs composed for the episode
var _show_made: MadeSounds = null   # the sounds a show made on its own ([ShowSounds])
var _show_sounds := Callable()   # () -> Array of ShowSounds: the context's `show_sounds`
var _brought := false          # made with no block, by the note's sound marks: it writes none until a setting changes
var _song_of := Callable()     # (title) -> {path, why}: another note's song ([NoteSong.of_title]), the context's `song_of`
var _others := {}              # each other note's song as last asked after, by its title: {path, why, at}
var _watching := {}            # what decides one is watched ([FileWatch]), by path


## This card for a note's panel ([method NoteCards.make]): `blocks` the note's, `path` its file, `folder` its own folder
## (what is made for it is kept there).
static func for_note(ctx: Dictionary) -> SoundCard:
	var blocks: Dictionary = ctx.get("blocks", {})
	# with no block at all the card was brought by the note's sound marks ([method Components.brought_by]) and holds their
	# sounds alone
	var block: Dictionary = blocks["sound"] if blocks.get("sound") is Dictionary else {"songs": songs_in(blocks)}
	var card := SoundCard.new(block, String(ctx.get("path", "")), String(ctx.get("folder", "")), clock_elsewhere(blocks))
	card._brought = not (blocks.get("sound") is Dictionary) and not (blocks.get("song") is Dictionary)
	card._video = bool(ctx.get("video", false))
	card._live = bool(ctx.get("live", false))
	card._away = bool(ctx.get("away", false))
	card._begin_stream = ctx.get("begin_stream", Callable())
	card._end_stream = ctx.get("end_stream", Callable())
	card._show_sounds = ctx.get("show_sounds", Callable())
	card._song_of = ctx.get("song_of", Callable())
	card._others = {}
	card._refresh()
	card._show_save()
	return card


func _init(block := {}, note := "", note_folder := "", clock_by := "") -> void:
	_block = listed(block)
	_note_songs = (_block["songs"] as Array).duplicate(true)
	_note = note
	_note_folder = note_folder
	_clock_by = clock_by
	set_process(false)
	add_theme_constant_override("separation", 6)
	_build()
	_section = MadeSteps.of("Sound", STEPS, self)
	_read_made()
	_words_text = _words()
	_load_ref()


func _ready() -> void:
	var sh := Shell.of(self)
	if sh != null:
		sh.row_button(&"sound_export", _save)
	_offer_timeline()
	_line = RowStatus.new()
	add_child(_line)
	_bake = SongBake.new()
	add_child(_bake)
	_bake.said.connect(func(t: String) -> void: _say(t))
	_bake.done.connect(_on_done)
	_bake.saving.connect(func(f: float) -> void:
		_line.working("⏳  Exporting %s …  %d%%" % [_saving_as.get_file(), int(round(f * 100.0))]))
	_start_stream()


func _exit_tree() -> void:
	Transport.withdraw_timeline(self)
	if _dock != null and is_instance_valid(_dock):
		_dock.queue_free()
	# the ⤓ lives in the row, not under this card: it goes with the card
	if _save != null and is_instance_valid(_save) and not is_ancestor_of(_save):
		_save.queue_free()


# --- what the panel asks ----------------------------------------------------------------------------

## The block as it stands; null for a card the note's sound marks brought whose settings were never changed (no block is written
## for it, so the marks alone keep it).
func capture() -> Variant:
	if _brought and _block == {"songs": []}:
		return null
	var out := _block.duplicate(true)
	if not _episode.is_empty():
		out["songs"] = _note_songs.duplicate(true)
	return out


## The episode up now is the one kept in [param folder] ("" where none keeps its own songs): its songs shown. Carried from the
## episode before, an unlocked song not yet let go is let go now: the new episode starts without it.
func keep_episode(folder: String) -> void:
	_episode = folder
	_songs_for = ""
	var shown := _note_songs.duplicate(true)
	if not folder.is_empty():
		var own := EpisodeOwn.read(folder)
		var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
		if rows.get(OWN_ROW) is Array:
			shown = []
			var dropped := false
			for song: Variant in rows[OWN_ROW] as Array:
				var k := lock_key(song as Dictionary)
				if EpisodeOwn.to_replace(own, k, false):
					own = EpisodeOwn.made_anew(own, k)
					dropped = true
					# (a song composed for the episode before is written again for this one, from the same words)
					if MadeSongs.holds(song as Dictionary):
						shown.append(MadeSongs.anew(song as Dictionary, folder))
				else:
					shown.append((song as Dictionary).duplicate(true))
			if dropped:
				rows[OWN_ROW] = shown.duplicate(true)
				own["rows"] = rows
				EpisodeOwn.write(folder, own)
			# (a recording an actor's voice is sampled from is the note's voice, never one episode's: every episode lists it)
			var keys := shown.map(func(sg: Dictionary) -> String: return lock_key(sg))
			for sg: Dictionary in _note_songs:
				if not String(sg.get("actor", "")).strip_edges().is_empty() and not keys.has(lock_key(sg)):
					shown.insert(0, sg.duplicate(true))
		_songs_for = folder
		_songs_read = shown.duplicate(true)
	if JSON.stringify(shown) == JSON.stringify(_block["songs"]):
		return
	_block["songs"] = shown
	_open_songs = {}
	_refresh()


## The padlock's key of [param song]: what it plays.
static func lock_key(song: Dictionary) -> String:
	if MadeSongs.holds(song):
		return "%s:%s:%s" % [KEY, MadeSongs.KIND, String(song.get("id", ""))]
	var what := String(song.get("address", song.get("path", song.get("note", ""))))
	return "%s:%s:%s" % [KEY, String(song.get("kind", "")), what]


## Whether the next episode keeps song [param i]: null where no episode keeps its own songs.
func locked(i: int) -> Variant:
	if _episode.is_empty() or i < 0 or i >= songs().size():
		return null
	return EpisodeOwn.locked(EpisodeOwn.read(_episode), lock_key(songs()[i]), false)


## Song [param i] locked ([param on]: the next episode keeps it) or unlocked (the next starts without it).
func set_locked(i: int, on: bool) -> void:
	if _episode.is_empty() or i < 0 or i >= songs().size():
		return
	_keep_songs(EpisodeOwn.with_lock(EpisodeOwn.read(_episode), lock_key(songs()[i]), on))
	_songs_stamp = "-"
	_draw_songs()


# The songs shown kept: in the episode's own where one keeps its own songs (with [param own] as it is to be written), else as
# the note's.
func _keep_songs(own: Dictionary = {}) -> void:
	if _episode.is_empty():
		_note_songs = songs().duplicate(true)
		return
	var handed := not own.is_empty()
	# (only what a hand changed here is written: a list this card never read from the episode, or one as it was read, is no
	# change of its - writing it would put what this card happens to show over what the episode has)
	if not handed and (_songs_for != _episode or JSON.stringify(songs()) == JSON.stringify(_songs_read)):
		return
	if not handed:
		own = EpisodeOwn.read(_episode)
	var rows: Dictionary = own.get("rows", {}) if own.get("rows") is Dictionary else {}
	if handed or rows.get(OWN_ROW) != songs():
		rows[OWN_ROW] = songs().duplicate(true)
		own["rows"] = rows
		EpisodeOwn.write(_episode, own)
	_songs_read = songs().duplicate(true)


## The block from the note, shown - and shown again where the note's words changed though the block did not (a section
## written into them is a section every part's Used in offers).
func apply(block: Dictionary) -> void:
	var words := _words()
	var new_words := words != _words_text
	_words_text = words
	if _effects != null:
		_effects.refresh(_words_text)
	var now := listed(block)
	var was_note := _note_songs
	_note_songs = (now["songs"] as Array).duplicate(true)
	var first := not _note_read
	_note_read = true
	if not _episode.is_empty():
		now["songs"] = (_block["songs"] as Array).duplicate(true)
		# (a sound written into the note while an episode keeps its own, by a hand or an agent, joins the episode's at once)
		var have := (now["songs"] as Array).map(func(sg: Dictionary) -> String: return lock_key(sg))
		var known := was_note.map(func(sg: Dictionary) -> String: return lock_key(sg))
		var added := false
		for sg: Dictionary in _note_songs:
			var k := lock_key(sg)
			if not first and not have.has(k) and not known.has(k):
				(now["songs"] as Array).append(sg.duplicate(true))
				have.append(k)
				added = true
		if added and _songs_for == _episode:
			_block["songs"] = (now["songs"] as Array).duplicate(true)
			_keep_songs(EpisodeOwn.read(_episode))
	if JSON.stringify(now) == JSON.stringify(_block):
		if new_words:
			_changed()
		return
	_block = now
	_load_ref()
	_refresh()


## The note's words as they are typed ([method ReadingPanel._script_text_changed], the note's panel's own): the sections and the
## sounds they ask for shown again where they changed.
func set_script_text(body: String) -> void:
	if body == _words_text:
		return
	_words_text = body
	if _effects != null:
		_effects.refresh(body)
	_changed()


## The file the note plays now: the song that times it ([method clock_song]) - its file, another note's song, or the composed
## song's mix once made. "" for none (no song, or another thing times the note).
func playable() -> String:
	var song := clock_song()
	match String(song.get("kind", "")):
		"composed":
			var mix := SongBake.mix_of(folder())
			return mix if FileAccess.file_exists(mix) else ""
		"note":
			return String(other_song(String(song.get("note", "")))["path"])
		"file":
			return String(song.get("path", ""))
		"stream":
			return MediaFeed.kept(String(song.get("address", "")))
		MadeSongs.KIND:
			return MadeSongs.mix_of(song)
	return ""


## Whether the song is heard as it is made ([SongStream]): composed, in a session a person plays.
func streams() -> bool:
	return _composed() and _live and _begin_stream.is_valid()


func _start_stream() -> void:
	if not streams() or _stream != null or _away:
		return
	_stream = SongStream.new()
	_stream.begin_stream = _begin_stream
	_stream.end_stream = _end_stream
	add_child(_stream)
	_stream.said.connect(func(t: String) -> void:
		if not t.is_empty():
			_say(t))
	_stream.sung.connect(func() -> void: _count_kept())
	_stream.setup(score(), folder(), _bake)


## The song an export renders ([member Exporter.take_provider]): a composed song's mix made whole from the score as it
## stands - the one kept where it was made from this score, made first where not (the reference read, every line not
## kept sung, rendered) - its sidecar written beside it; a file's own path. "" when there is none.
func export_song() -> String:
	if not _composed():
		var p := playable()
		return p if FileAccess.file_exists(p) else ""
	if _bake == null:
		return ""
	var s := score()
	var mix := SongBake.mix_of(folder())
	while not (String(_made.get("hash", "")) == _score_hash and FileAccess.file_exists(mix)):
		if not _bake.busy():
			make()
			if not _bake.busy():
				return ""
		var got: Array = await _bake.done
		if not bool(got[1]):
			return ""
		s = score()
	SongBake.write_sidecar(s, mix)
	if _stream != null:
		_stream.takes_changed()
	return mix


## Whether there is a song for an export: composed, or a file that is there.
func can_export_song() -> bool:
	return _composed() or (not playable().is_empty() and FileAccess.file_exists(playable()))


## Whether the note's sound is there to play.
func ready_to_play() -> bool:
	var p := playable()
	return not p.is_empty() and FileAccess.file_exists(p)


## What it hands the note's Pipeline card: the reference read, the lines sung, the mix.
func pipeline() -> PipelineSection:
	return _section


## Where the composed Sound keeps what it makes: the note's own folder's `sound/`.
func folder() -> String:
	return _note_folder.path_join(FOLDER) if not _note_folder.is_empty() else "user://sound_unsaved"


## Where a song composed for the episode is made: the episode's folder, else the card's.
func _songs_base() -> String:
	return _episode if not _episode.is_empty() else folder()


func _composed() -> bool:
	return source() == "composed"


## The songs, in the list's order: `[{kind, path | note, start, loop, level}]`, a composed song's settings at the block's top.
func songs() -> Array:
	return _block["songs"]


## The song that times the note: its first, while nothing else does ([method clock_elsewhere]); {} for none.
func clock_song() -> Dictionary:
	return songs()[0] if _clock_by.is_empty() and not songs().is_empty() else {}


## The kind of song that times the note ([constant KINDS]), "none" for none.
func source() -> String:
	return String(clock_song().get("kind", "none"))


## The words of each stream laid under the reading, as subtitles show them ([member Subtitles.document]'s `captions`): `[{who,
## file, start, into, loop, length, level}]` - its title, the file of its words ([method MediaFeed.words_of]), when it comes in,
## how far into itself, whether it loops, its length and its Level. Only those told `subtitles: true`, once their words are heard.
func captions() -> Array:
	var out: Array = []
	for i in songs().size():
		var song: Dictionary = songs()[i]
		if not _subtitled(song):
			continue
		var address := String(song.get("address", ""))
		var file := MediaFeed.words_of(address)
		if file.is_empty():
			continue
		var about := MediaFeed.about(address)
		out.append({"who": String(about.get("title", "stream")), "file": ProjectSettings.globalize_path(file),
			"start": float(song.get("start", 0.0)), "into": float(song.get("into", 0.0)), "loop": bool(song.get("loop", false)),
			"length": float(about.get("length", 0.0)), "level": under_level(i)})
	return out


# Whether [param song] is a stream whose words the subtitles may show: only one told to.
static func _subtitled(song: Dictionary) -> bool:
	return String(song.get("kind", "")) == "stream" and bool(song.get("subtitles", false))


## The songs laid under what else times the note (a Voice reading it, [SongUnder]): `[{index, path, start, into, loop, level,
## duck, key}]` - its place in the list, its file, the show time it starts at, how far into itself it begins (seconds), whether
## it loops, its level (dB, heard as it is set:
## [method under_level]), how far it goes down while the voice speaks (dB, a stream in the crowd's) and what changes when any but
## the level does; each song from a file, another note or a stream whose sound is there, none where nothing else times the note.
func under_voice() -> Array:
	var out: Array = []
	if _clock_by.is_empty():
		return out
	for i in songs().size():
		var song: Dictionary = songs()[i]
		var path := _path_of(song)
		if not UNDER_KINDS.has(String(song.get("kind", ""))) or path.is_empty() or not FileAccess.file_exists(path):
			continue
		# (a muted one is kept and not heard: a recording an actor's lines are sampled from, said in the script)
		if bool(song.get("mute", false)):
			continue
		var start := maxf(float(song.get("start", 0.0)), 0.0)
		var into := maxf(float(song.get("into", 0.0)), 0.0)
		var loop := bool(song.get("loop", false))
		var duck := VoiceDuck.DUCK if _in_crowd(song) else 0.0
		out.append({"index": i, "path": path, "start": start, "into": into, "loop": loop, "level": under_level(i),
			"duck": duck,
			"key": "%s@%d|%.3f|%.3f|%s|%.1f" % [path, FileAccess.get_modified_time(path), start, into, loop, duck]})
	return out


## The file song [param song] plays: its own, or another note's song where it is there; "" for none.
func _path_of(song: Dictionary) -> String:
	match String(song.get("kind", "")):
		"note":
			return String(other_song(String(song.get("note", "")))["path"])
		"stream":
			var kept := MediaFeed.kept(String(song.get("address", "")))
			if kept.is_empty() or not _in_crowd(song):
				return kept
			var placed := PlacedSound.path_for(kept, song)
			return placed if FileAccess.file_exists(placed) else ""
		MadeSongs.KIND:
			return MadeSongs.mix_of(song)
	return String(song.get("path", ""))


## Whether stream [param song] is heard in the crowd: set so, beside a reading.
func _in_crowd(song: Dictionary) -> bool:
	return String(song.get("kind", "")) == "stream" and bool(song.get("crowd", false)) and not _clock_by.is_empty()


## Why an export may not be made yet for the songs under a reading, "" where nothing holds it back: another note's song, or a
## file, chosen to lay under the reading and not there (a mix being made, a note or file gone) - a take joined then would have
## no song under it.
func under_blocked() -> String:
	if _clock_by.is_empty():
		return ""
	for song: Dictionary in songs():
		var kind := String(song.get("kind", ""))
		if kind == "note" and not String(song.get("note", "")).strip_edges().is_empty():
			var other := other_song(String(song["note"]))
			if String(other["path"]).is_empty():
				return "the song laid under the reading is not there - %s" % String(other["why"]).trim_suffix(".")
		elif kind == "file" and not String(song.get("path", "")).is_empty() and not FileAccess.file_exists(String(song["path"])):
			return "the song laid under the reading, %s, is not there" % String(song["path"]).get_file()
		elif kind == MadeSongs.KIND and not String(song.get("words", "")).strip_edges().is_empty() and _path_of(song).is_empty():
			return "the song composed for the episode is not made yet - Generate writes it"
		elif kind == "stream" and not String(song.get("address", "")).strip_edges().is_empty() and _path_of(song).is_empty():
			return "the stream laid under the reading is not kept yet - %s" % String(_stream_said(song)).trim_suffix(".")
	return ""


## The level of song [param i] under a reading, in dB over its own: its Level dial's.
func under_level(i: int) -> float:
	var song: Dictionary = songs()[i] if i >= 0 and i < songs().size() else {}
	return clampf(float(song.get("level", UNDER_LEVEL)), UNDER_LEVELS.x, UNDER_LEVELS.y)


## The song of the note titled [param title] ([method NoteSong.of_title] through the context's `song_of`): `{title, path, why}`,
## held [constant OTHER_EVERY] seconds; while it is not there (its mix being made), what decides it is watched ([FileWatch]: the
## answer's `watch`) and the card says when it is.
func other_song(title: String) -> Dictionary:
	var now := Time.get_ticks_msec() / 1000.0
	var held: Dictionary = _others.get(title, {})
	if not held.is_empty() and now - float(held["at"]) < OTHER_EVERY:
		return held
	var got := {"title": title, "path": "", "why": "Pick the note whose song plays.", "at": now}
	var watch := PackedStringArray()
	if not title.strip_edges().is_empty():
		var said: Dictionary = _song_of.call(title) if _song_of.is_valid() \
			else {"why": "Another note's song plays where the note is open in the app."}
		got["path"] = String(said.get("path", ""))
		got["why"] = String(said.get("why", ""))
		watch = said.get("watch", PackedStringArray())
	_others[title] = got
	var was := String(held.get("path", ""))
	if String(got["path"]) != was:
		_show_lines()
		# a note whose song is its clock opens again around the song once it is there
		if was.is_empty() and not held.is_empty() and String(clock_song().get("note", "\n")) == title and is_inside_tree():
			baked.emit(String(got["path"]))
	if String(got["path"]).is_empty():
		for path: Variant in watch:
			if not _watching.has(String(path) + "\n" + title):
				_watching[String(path) + "\n" + title] = true
				FileWatch.watch(String(path), self, _other_changed.bind(title))
	return got


## What decides another note's song changed on the disk: asked after again.
func _other_changed(_path: String, title: String) -> void:
	if _others.has(title):
		_others[title]["at"] = -INF
	other_song(title)


## [param block] (a `sound:` block) in the list's shape, a copy: its `songs`, or the one song a block written before the list
## named moved into it - its `source` (a file, a composed song, another note's song; none an empty list; unnamed, composed) with
## what a file or another note's song kept of its own ([constant SONG_FIELDS]). A composed song's settings stay at the top.
static func listed(block: Dictionary) -> Dictionary:
	var out := block.duplicate(true)
	if out.get("songs") is Array:
		return out
	var kind := String(out.get("source", "composed"))
	if kind != "none" and not KINDS.has(kind):
		kind = "composed"
	var song := {"kind": kind}
	for k: Variant in SONG_FIELDS:
		if out.has(k) and UNDER_KINDS.has(kind):
			song[k] = out[k]
		out.erase(k)
	out.erase("source")
	out["songs"] = [] if kind == "none" else [song]
	return out


## [param block] (a `sound:` block, [method listed]) with the file at [param path] its first song, the one that times a note
## nothing else times: a file or another note's song first is replaced (a file's own Start at, Loop and Level kept), a composed
## one moved after it.
static func with_file(block: Dictionary, path: String) -> Dictionary:
	var out := listed(block)
	var songs: Array = out["songs"]
	var first: Dictionary = songs[0] if not songs.is_empty() else {}
	var kind := String(first.get("kind", ""))
	var song := first.duplicate() if kind == "file" else {}
	song["kind"] = "file"
	song["path"] = path
	if kind == "file" or kind == "note":
		songs[0] = song
	else:
		songs.push_front(song)
	return out


## The songs a note's [param blocks] attach, in order ([method listed]): its Sound's, or a Song's `song: {path}` written before
## the Sound; none where it has neither.
static func songs_in(blocks: Dictionary) -> Array:
	if blocks.get("sound") is Dictionary:
		return listed(blocks["sound"])["songs"]
	if blocks.get("song") is Dictionary:
		return [{"kind": "file", "path": String((blocks["song"] as Dictionary).get("path", ""))}]
	return []


## What else attached to a note with [param blocks] times it (a Voice reading it, an Actor, a cartoon, a clip): its label, ""
## for nothing. A Sound beside one holds sound effects only.
static func clock_elsewhere(blocks: Dictionary) -> String:
	for k: Variant in Components.REGISTRY:
		var row: Dictionary = Components.REGISTRY[k]
		if k == "sound" or not (row.get("slots", []) as Array).has("clock"):
			continue
		var b := String(row.get("block", ""))
		if not b.is_empty() and blocks.has(b):
			return String(row.get("label", k))
	return ""


# --- the card -----------------------------------------------------------------------------------------

## Song [param i]'s name and line, as it stands: `[name, line]`.
func _said_of(i: int) -> Array:
	var song: Dictionary = songs()[i]
	var kind := String(song.get("kind", ""))
	var under := not _clock_by.is_empty()
	if kind == "composed":
		if under:
			return ["Composed", ("Not heard: this note is timed by its %s, and a song composed here cannot play beside it - "
				+ "compose it in a note of its own and add that note's song.") % _clock_by.to_lower()]
		return ["Composed", _ref_line() if i == 0 else _second_line()]
	var laid := "Laid under the reading, from %s%s." % [_time_text(float(song.get("start", 0.0))), _played(song)]
	var heard := laid if under else ("Plays from the transport below the stage: Space plays and pauses." if i == 0
		else _second_line())
	if kind == MadeSongs.KIND and _made_songs != null:
		var made := _made_songs.said(song)
		return [made[0], String(made[1]) + ("" if MadeSongs.mix_of(song).is_empty() else " · " + heard)]
	if kind == "stream":
		var address := String(song.get("address", "")).strip_edges()
		if address.is_empty():
			return [Registry.label(KINDS, kind),
				"No address yet: paste one - a video's page, a station's or a stream's, or a file's."]
		var name := "♪  " + String(MediaFeed.about(address).get("title", MediaFeed.title_of(address)))
		if _path_of(song).is_empty():
			return [name, _stream_said(song)]
		var length := float(MediaFeed.about(address).get("length", 0.0))
		if _in_crowd(song):
			heard = "Heard in the crowd, from %s%s." % [_time_text(float(song.get("start", 0.0))), _played(song)]
		if bool(song.get("mute", false)):
			heard = ("Not heard: %s's lines are sampled from it." % String(song["actor"])) \
				if not String(song.get("actor", "")).is_empty() else "Not heard: muted."
		return [name, (Clock.text(length) + " · " if length > 0.0 else "") + heard]
	if kind == "note":
		var title := String(song.get("note", ""))
		if title.strip_edges().is_empty():
			return [Registry.label(KINDS, kind), "Pick the note whose song plays."]
		var got := other_song(title)
		var path := String(got["path"])
		if path.is_empty():
			return ["♪  " + title, String(got["why"])]
		var info := HeardWave.wav_info(path)
		var length := float(info.get("frames", 0)) / maxf(float(info.get("rate", 1)), 1.0) if not info.is_empty() else 0.0
		return ["♪  " + title, (Clock.text(length) + " · " if length > 0.0 else "") + heard]
	var p := String(song.get("path", ""))
	if p.is_empty():
		return [Registry.label(KINDS, kind), "No file yet: Choose… one - a WAV, MP3, OGG or FLAC file."]
	if not FileAccess.file_exists(p):
		return ["Missing: " + p.get_file(), "The song is not where the note says it is - choose it again."]
	return ["♪  " + p.get_file().get_basename(), heard]


## How song [param song] plays under a reading, for its line: from how far into itself, how long after the video's first frame,
## and once or looped.
static func _played(song: Dictionary) -> String:
	var into := float(song.get("into", 0.0))
	var start := float(song.get("start", 0.0))
	return (", from %s in" % _time_text(into) if into > 0.0 else "") \
		+ (", in at %s" % _time_text(start) if start > 0.0 else "") \
		+ (", looped" if bool(song.get("loop", false)) else ", once")


## What a song after the first says where the note is timed by its song.
static func _second_line() -> String:
	return "Not heard: a note timed by its song plays its first. Take that one off (×) to hear this one."


## The recordings among the songs that are a voice, by their places in the list: the streams heard as one of the crowd's speakers,
## or whose words are shown.
func voices() -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in songs().size():
		var song: Dictionary = songs()[i]
		if not String(song.get("address", "")).is_empty() and String(song.get("kind", "")) == "stream" \
			and not _clock_by.is_empty() and (bool(song.get("crowd", false)) or bool(song.get("subtitles", false))):
			out.append(i)
	return out


## What song [param i]'s entry on another card is known by: the same while its rows are.
func voice_key(i: int) -> String:
	var song: Dictionary = songs()[i]
	return "%d:%s:%s" % [i, song.get("address", ""), song.get("crowd", false)]


## What that entry shows, all of it.
func voice_sign(i: int) -> String:
	return JSON.stringify([songs()[i], _said_of(i)])


## Song [param i] as an entry of another card's list, the same song with the rows it has here: set on either, it is set on both.
## [param held] keeps which stand open, [param row] is handed its rows ([method freshen_voice]).
func voice_entry(i: int, held: Dictionary, row: Dictionary) -> EntryCard:
	var said := _said_of(i)
	var en := Entry.new(voice_key(i), String(said[0]), String(said[1]),
		"A recording from the Sound card, its settings the same ones: set here or there, they are set in both.")
	en.remove = _take_off.bind(i)
	en.remove_tip = "Take this recording off the note: off the Sound card too."
	en.opens.append(_under_rows(i, row))
	en.opens.append(_crowd_rows(i, row))
	var e := EntryCard.of(en, held)
	e.set_tag("recording", Card.family_color(&"sound"))
	row["entry"] = e
	return e


## Rows [param row] of song [param i] brought up to the song as it stands.
func freshen_voice(i: int, row: Dictionary) -> void:
	if i >= songs().size():
		return
	var song: Dictionary = songs()[i]
	var e: EntryCard = row.get("entry")
	if e != null and is_instance_valid(e):
		var said := _said_of(i)
		e.name_label.text = String(said[0])
		e.line_label.text = String(said[1])
		e.line_label.visible = not String(said[1]).is_empty()
	for k: String in ["level", "place"]:
		if row.get(k) is SchemaForm:
			(row[k] as SchemaForm).refresh()
	for k: String in ["loop", "subtitles", "crowd"]:
		if row.get(k) is Button:
			Card.put_toggle(row[k] as Button, bool(song.get(k, false)))
	for k: String in ["into", "start"]:
		var line := row.get(k) as LineEdit
		if line != null and not line.has_focus():
			line.text = _time_text(float(song.get(k, 0.0)))


## Each song's entry said again as it stands: its name, its line and its rows.
func _show_lines() -> void:
	for i in mini(_song_rows.size(), songs().size()):
		var e: Variant = (_song_rows[i] as Dictionary).get("entry")
		if is_instance_valid(e):
			freshen_voice(i, _song_rows[i])
	songs_changed.emit()


## The songs drawn, an entry each, where the list changed since they were drawn (else only their lines said again), and "+ Add a
## song" offering what can be added now.
func _draw_songs() -> void:
	var stamp := JSON.stringify([_clock_by, _episode, songs().map(func(sg: Dictionary) -> Array:
		return [sg.get("kind", ""), sg.get("path", ""), sg.get("note", ""), sg.get("address", ""), sg.get("crowd", false)])])
	_offer_songs()
	if stamp == _songs_stamp:
		_show_lines()
		return
	_songs_stamp = stamp
	_park_composed()
	for c in _songs_box.get_children():
		_songs_box.remove_child(c)
		c.queue_free()
	_song_rows = []
	for i in songs().size():
		var row := {}
		_song_rows.append(row)
		var song: Dictionary = songs()[i]
		var kind := String(song.get("kind", ""))
		var said := _said_of(i)
		var en := Entry.new("%d:%s" % [i, kind], String(said[0]), String(said[1]), Registry.blurb(KINDS, kind))
		en.remove = _take_off.bind(i)
		en.locked = locked(i)
		en.lock = func() -> void: set_locked(i, locked(i) != true)
		en.lock_tip = ("Locked: a new episode keeps it. Press to unlock it, and a new episode starts without it; this one and those "
			+ "before keep it.") if locked(i) == true else ("Unlocked: a new episode starts without it, and this one keeps it. "
			+ "Press to lock it, and every new episode keeps it.")
		en.remove_tip = "Take this song off the note." if kind != "composed" \
			else "Take the composed song off the note, and its settings with it (Ctrl+Z brings them back)."
		if kind == "file":
			en.opens.append(_button("Choose…", "Choose the song - a WAV, MP3, OGG or FLAC file.", _choose_file.bind(i)))
		elif kind == "note":
			en.opens.append(_note_row(i, row))
		elif kind == "stream":
			en.opens.append(_address_row(i, row))
		elif kind == MadeSongs.KIND and _made_songs != null:
			en.opens.append_array(_made_songs.opens(song, func(w: String) -> void:
				song["words"] = w
				_changed()))
		elif kind == "composed" and _clock_by.is_empty() and _composed_box.get_parent() == _parked:
			_parked.remove_child(_composed_box)
			en.opens.append(_composed_box)
		if UNDER_KINDS.has(kind) and not _clock_by.is_empty():
			en.opens.append(_under_rows(i, row))
		if kind == "stream" and not _clock_by.is_empty():
			en.opens.append(_crowd_rows(i, row))
		# a note's one song stands open until it is closed
		if songs().size() == 1 and not _open_songs.has(en.key):
			_open_songs[en.key] = true
		var e := EntryCard.of(en, _open_songs)
		row["entry"] = e
		_songs_box.add_child(e)
	songs_changed.emit()
	_composed_box.visible = true
	_none.visible = songs().is_empty()
	_none.text = ("Nothing added: the note is timed by its %s, and the card holds its sound effects. + Add lays a sound under the "
		+ "reading.") % _clock_by.to_lower() if not _clock_by.is_empty() \
		else "Nothing added: + Add takes a file, a song composed for the note, another note's song, or a stream. The card holds the note's sound effects too."


## The composed song's settings put by while no entry shows them, so they stay the card's.
func _park_composed() -> void:
	if _composed_box.get_parent() != _parked:
		if _composed_box.get_parent() != null:
			_composed_box.get_parent().remove_child(_composed_box)
		_parked.add_child(_composed_box)


## "+ Add"'s kinds, each offered where it can be added now and said why not where not.
func _offer_songs() -> void:
	var popup := _add_song.get_popup()
	popup.clear()
	var has_composed := songs().any(func(sg: Dictionary) -> bool: return String(sg.get("kind", "")) == "composed")
	for k: Variant in KINDS:
		popup.add_item(Registry.label(KINDS, k))
		var at := popup.item_count - 1
		var why := ""
		if _clock_by.is_empty() and not songs().is_empty():
			why = ("This note is timed by its song, and plays one: take it off (×) to add another. Beside a voice reading the "
				+ "note, songs are laid under the reading, as many as you like.")
		elif not _clock_by.is_empty() and not UNDER_KINDS.has(k):
			why = ("This note is timed by its %s: a song composed here cannot play beside it. Compose it in a note of its own "
				+ "and add that note's song here.") % _clock_by
		elif k == "composed" and has_composed:
			why = "The note has its composed song."
		popup.set_item_disabled(at, not why.is_empty())
		popup.set_item_tooltip(at, why if not why.is_empty() else Registry.blurb(KINDS, k) \
			+ (" Laid under the %s's reading, from its Start at, once or looped." % _clock_by.to_lower()
				if not _clock_by.is_empty()
				else ""))


## A song of kind [param kind] added at the end of the list: a file chosen first, the others opened to be set.
func _add_kind(kind: String) -> void:
	if kind == "file":
		_pick_file("Choose a sound for this note", func(p: String) -> void:
			songs().append({"kind": "file", "path": p})
			_changed()
			if String(clock_song().get("path", "")) == p:
				chosen.emit(p))
		return
	songs().append({"kind": kind} if kind == "composed" else {"kind": kind, "address": ""} if kind == "stream"
		else MadeSongs.entry("", _songs_base()) if kind == MadeSongs.KIND else {"kind": kind, "note": ""})
	_open_songs["%d:%s" % [songs().size() - 1, kind]] = true
	_changed()


## Song [param i] taken off the list; a composed song's settings go with it.
func _take_off(i: int) -> void:
	if i < 0 or i >= songs().size():
		return
	var gone: Dictionary = songs()[i]
	songs().remove_at(i)
	_open_songs = {}
	if String(gone.get("kind", "")) == "composed":
		for k: Variant in _block.keys():
			if not String(k) in ["songs"]:
				_block.erase(k)
		_load_ref()
	_changed()


## Song [param i]'s file chosen: a song that times the note opens the note again around it ([signal chosen]).
func _choose_file(i: int) -> void:
	_pick_file("Choose a sound for this note", func(p: String) -> void:
		if i >= songs().size():
			return
		songs()[i]["path"] = p
		_changed()
		if i == 0 and _clock_by.is_empty():
			chosen.emit(p))


## Song [param i]'s note picker, listing the notes with a song as it opens.
func _note_row(i: int, row: Dictionary) -> VBoxContainer:
	var box := Controls.column(4)
	var r := _row("Note", box)
	var pick := OptionButton.new()
	pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pick.fit_to_longest_item = false
	pick.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	pick.tooltip_text = "The note whose song plays: every note with a Sound is listed. Its composed mix is made again first where its song changed since it was made."
	var title := String((songs()[i] as Dictionary).get("note", ""))
	pick.add_item(title if not title.is_empty() else "Pick a note…")
	pick.set_item_metadata(0, title)
	# the notes are listed as the picker opens, so it lists them as they are now
	pick.button_down.connect(func() -> void: _list_notes(pick, String((songs()[i] as Dictionary).get("note", ""))))
	pick.item_selected.connect(func(at: int) -> void:
		var t := String(pick.get_item_metadata(at))
		if i >= songs().size() or t == String((songs()[i] as Dictionary).get("note", "")):
			return
		songs()[i]["note"] = t
		_others.erase(t)
		_changed()
		var path := String(other_song(t)["path"])
		if i == 0 and _clock_by.is_empty() and not path.is_empty() and is_inside_tree():
			baked.emit(path))
	r.add_child(pick)
	row["pick"] = pick
	return box


## Stream [param i]'s address: pasted or typed, and fetched as it is taken.
func _address_row(i: int, row: Dictionary) -> VBoxContainer:
	var box := Controls.column(4)
	var r := _row("Address", box)
	var line := LineEdit.new()
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.placeholder_text = "https://..."
	line.select_all_on_focus = true
	line.text = String((songs()[i] as Dictionary).get("address", ""))
	line.tooltip_text = "Where the sound comes from: a video's page (YouTube and the many sites like it), a radio station's or a stream's address, or a file on this computer. It is fetched once and kept: the show always hears the same sound, even with the page gone."
	line.text_submitted.connect(func(t: String) -> void:
		_take_address(i, t)
		line.release_focus())
	line.focus_exited.connect(func() -> void: _take_address(i, line.text))
	r.add_child(line)
	row["address"] = line
	var a := _row("Actor", box)
	var actor := LineEdit.new()
	actor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actor.placeholder_text = "Whose voice, to sample it"
	actor.text = String((songs()[i] as Dictionary).get("actor", ""))
	actor.tooltip_text = "Who speaks in it. Named, its words are heard by Whisper and cut into lines, the samples kept in that actor's bank in the library: every stream that names the same actor adds to one bank, on the Dex's Actors shelf."
	actor.text_submitted.connect(func(t: String) -> void:
		_take_actor(i, t)
		actor.release_focus())
	actor.focus_exited.connect(func() -> void: _take_actor(i, actor.text))
	a.add_child(actor)
	var again := _button("Sample again", "Cut its words into lines again, in place of the lines its actor's bank keeps from it.",
		func() -> void: _sample(i, true))
	a.add_child(again)
	var said := Label.new()
	said.add_theme_font_size_override("font_size", 11)
	said.modulate = Color(1, 1, 1, 0.7)
	box.add_child(said)
	row["sampled"] = said
	return box


## The actor typed into stream [param i] taken: its words heard and sampled into that actor's bank.
func _take_actor(i: int, t: String) -> void:
	if i >= songs().size() or t.strip_edges() == String((songs()[i] as Dictionary).get("actor", "")):
		return
	if t.strip_edges().is_empty():
		(songs()[i] as Dictionary).erase("actor")
	else:
		songs()[i]["actor"] = t.strip_edges()
	_changed(false)
	_sample(i)


## Stream [param i]'s words heard and cut into its actor's bank ([SampleBank]) once heard; [param again] cuts them anew where the
## bank holds them already. What it says of it is shown under its Actor.
func _sample(i: int, again := false) -> String:
	if i >= songs().size():
		return ""
	var song: Dictionary = songs()[i]
	var actor := String(song.get("actor", "")).strip_edges()
	var address := String(song.get("address", "")).strip_edges()
	if actor.is_empty() or address.is_empty():
		return ""
	var hearing := MediaFeed.hear(address)
	var why := ""
	if not hearing.is_empty():
		why = "Its words: %s." % hearing
	elif again or not SampleBank.holds(actor, address):
		why = SampleBank.take(actor, address)
	if why.is_empty():
		var lines := (SampleBank.shelf.find(actor, false).get("sources", {}) as Dictionary).get(address, {}) as Dictionary
		why = "%d lines sampled into %s's bank (%s in all)." % [(lines.get("lines", []) as Array).size(), actor,
			SampleBank.said(SampleBank.shelf.find(actor, false))]
	if i < _song_rows.size() and (_song_rows[i] as Dictionary).get("sampled") is Label:
		((_song_rows[i] as Dictionary)["sampled"] as Label).text = why
	return why


## An address typed into stream [param i], taken and fetched: why not said where it cannot be.
func _take_address(i: int, t: String) -> void:
	if i >= songs().size() or t.strip_edges() == String((songs()[i] as Dictionary).get("address", "")):
		return
	songs()[i]["address"] = t.strip_edges()
	_changed()
	if not t.strip_edges().is_empty():
		var why := MediaFeed.fetch(t)
		if not why.is_empty():
			_say(why[0].to_upper() + why.substr(1) + ".")


## Stream [param i] with its words among the subtitles or not, then in the crowd or not, and where it stands there ([constant
## CROWD_ROWS]).
func _crowd_rows(i: int, row: Dictionary) -> VBoxContainer:
	var box := Controls.column(4)
	var shown := Button.new()
	shown.toggle_mode = true
	shown.focus_mode = Control.FOCUS_NONE
	shown.tooltip_text = "Its words may be one of the voices the subtitles show, where the Look's subtitles show voices: those heard most, by how long and how loud. They are heard once, on this computer. Off, it is heard and never shown."
	Card.toggle_look(shown, &"sound", "Show its words")
	Card.put_toggle(shown, _subtitled(songs()[i]))
	shown.toggled.connect(func(on: bool) -> void:
		if on:
			songs()[i]["subtitles"] = true
		else:
			(songs()[i] as Dictionary).erase("subtitles")
		_changed())
	_row("Subtitles", box).add_child(shown)
	row["subtitles"] = shown
	var r := _row("Crowd", box)
	var crowd := Button.new()
	crowd.toggle_mode = true
	crowd.focus_mode = Control.FOCUS_NONE
	crowd.tooltip_text = "In the crowd: heard from where one of the crowd's speakers would be, nearer and farther as they are, and going down while the reading's voice speaks, as the crowd does. Off, it is laid under the reading as a song is."
	Card.toggle_look(crowd, &"sound", "In the crowd")
	Card.put_toggle(crowd, bool((songs()[i] as Dictionary).get("crowd", false)))
	crowd.toggled.connect(func(on: bool) -> void:
		if on:
			songs()[i]["crowd"] = true
		else:
			(songs()[i] as Dictionary).erase("crowd")
		_changed())
	r.add_child(crowd)
	if bool((songs()[i] as Dictionary).get("crowd", false)):
		var place := SchemaForm.bound(CROWD_ROWS, func(k: String) -> Variant: return (songs()[i] as Dictionary).get(k),
			func(k: String, v: Variant) -> void:
				if v == null:
					(songs()[i] as Dictionary).erase(k)
				else:
					songs()[i][k] = v
				_changed(false)
				_show_lines())
		box.add_child(place)
		row["place"] = place
	row["crowd"] = crowd
	return box


## Where stream [param song]'s sound is while it is not there to play: fetched, placed, or why not.
func _stream_said(song: Dictionary) -> String:
	var address := String(song.get("address", "")).strip_edges()
	var kept := MediaFeed.kept(address)
	if kept.is_empty():
		var at := MediaFeed.look(address)
		match String(at["step"]):
			"failed":
				return "Not fetched: %s." % String(at["said"]).trim_suffix(".")
			"":
				return "Waiting to be fetched."
		return String(at["said"])
	var placed := PlacedSound.path_for(kept, song)
	var why := PlacedSound.failed(placed)
	if not why.is_empty():
		return "Not placed in the crowd: %s." % why
	return "Placing it in the crowd… %d%%" % int(PlacedSound.share(placed) * 100.0)


## Every stream moved along: fetched where it is not kept, placed in the crowd where it is heard there and not placed; their
## entries said again as their lines change, and a stream that times the note handed on once it is kept ([signal baked]).
func _look_at_streams() -> void:
	var said := PackedStringArray()
	for song: Dictionary in songs():
		var address := String(song.get("address", "")).strip_edges()
		if String(song.get("kind", "")) != "stream" or address.is_empty():
			continue
		var kept := MediaFeed.kept(address)
		if kept.is_empty():
			if MediaFeed.look(address)["step"] == "":
				MediaFeed.fetch(address)
		else:
			if _in_crowd(song):
				PlacedSound.begin(kept, song, PlacedSound.path_for(kept, song))
			# ...and its words heard, where subtitles are to show them
			if _subtitled(song):
				MediaFeed.hear(address)
			# ...and sampled into its actor's bank, where it names one
			if not String(song.get("actor", "")).strip_edges().is_empty():
				_sample(songs().find(song))
		said.append(_path_of(song) + "|" + (_stream_said(song) if _path_of(song).is_empty() else "")
			+ "|" + MediaFeed.words_of(address))
	var now := "\n".join(said)
	if now == _streams_said:
		return
	var was_playable := not _streams_said.is_empty() and source() == "stream"
	_streams_said = now
	_show_lines()
	var p := playable()
	if was_playable and source() == "stream" and not p.is_empty() and is_inside_tree():
		baked.emit(p)


func _process(delta: float) -> void:
	_stream_wait -= delta
	if _stream_wait > 0.0:
		return
	_stream_wait = STREAM_EVERY
	if (_block.get("songs", []) as Array).any(func(sg: Variant) -> bool:
			return sg is Dictionary and String((sg as Dictionary).get("kind", "")) == "stream"):
		_look_at_streams()


## The notes with a song to pick, listed in [param pick] as they are now: every note with a Sound playing one, but this note;
## [param title] the one picked.
func _list_notes(pick: OptionButton, title: String) -> void:
	pick.clear()
	var titles: Array = []
	for n: Variant in NoteStore.list():
		var p := String((n as Dictionary)["path"])
		if p != _note and not songs_in(NoteStore.blocks_of(p)).is_empty():
			titles.append(String((n as Dictionary)["title"]))
	titles.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	if not title.is_empty() and not titles.has(title):
		titles.push_front(title)
	if titles.is_empty():
		pick.add_item("No other note has a song")
		pick.set_item_metadata(0, "")
		pick.set_item_disabled(0, true)
	for t: Variant in titles:
		pick.add_item(String(t))
		pick.set_item_metadata(pick.item_count - 1, String(t))
		if String(t) == title:
			pick.select(pick.item_count - 1)


## Song [param i] under a reading: how far into itself it starts (Start at), how long after the video's first frame it comes in
## (Shift by), whether it loops and its Level ([constant UNDER_ROWS]).
func _under_rows(i: int, row: Dictionary) -> VBoxContainer:
	var box := Controls.column(4)
	var ur := _row("Start at", box)
	var start_at := LineEdit.new()
	start_at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_at.placeholder_text = "0:00"
	start_at.select_all_on_focus = true
	start_at.text = _time_text(float((songs()[i] as Dictionary).get("into", 0.0)))
	start_at.tooltip_text = "Where in the song or clip it starts, as a link to a video starts it: minutes and seconds (0:15), or seconds (15). 0:00 its own first moment; looped, it plays again from there."
	start_at.text_submitted.connect(func(t: String) -> void:
		_take_time(i, "into", t, start_at)
		start_at.release_focus())
	start_at.focus_exited.connect(func() -> void: _take_time(i, "into", start_at.text, start_at))
	ur.add_child(start_at)
	var loop := Button.new()
	loop.toggle_mode = true
	loop.focus_mode = Control.FOCUS_NONE
	loop.tooltip_text = "Loop: the song plays again from its start each time it ends, to the end of the video. Off, it plays once."
	Card.toggle_look(loop, &"sound", "Loop")
	Card.put_toggle(loop, bool((songs()[i] as Dictionary).get("loop", false)))
	loop.toggled.connect(func(on: bool) -> void:
		if on:
			songs()[i]["loop"] = true
		else:
			(songs()[i] as Dictionary).erase("loop")
		_changed(false)
		_show_lines())
	ur.add_child(loop)
	var sr := _row("Shift by", box)
	var shift_by := LineEdit.new()
	shift_by.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shift_by.placeholder_text = "0:00"
	shift_by.select_all_on_focus = true
	shift_by.text = _time_text(float((songs()[i] as Dictionary).get("start", 0.0)))
	shift_by.tooltip_text = "How long after the video's first frame it comes in: minutes and seconds (0:15), or seconds (15) of the video before it is heard. The video's opening hold counts; 0:00 it is heard from the first frame."
	shift_by.text_submitted.connect(func(t: String) -> void:
		_take_time(i, "start", t, shift_by)
		shift_by.release_focus())
	shift_by.focus_exited.connect(func() -> void: _take_time(i, "start", shift_by.text, shift_by))
	sr.add_child(shift_by)
	var level := SchemaForm.bound(UNDER_ROWS, func(_k: String) -> Variant: return (songs()[i] as Dictionary).get("level"),
		func(_k: String, v: Variant) -> void:
			songs()[i]["level"] = v
			if _made_songs != null:
				_made_songs.level_set(songs()[i] as Dictionary)
			_changed(false))
	box.add_child(level)
	row["into"] = start_at
	row["start"] = shift_by
	row["loop"] = loop
	row["level"] = level
	return box


## A time typed into song [param i]'s Start at or Shift by ([param key] `into` or `start`, its [param field]), taken: written
## where it reads as one, else the time it had shown again.
func _take_time(i: int, key: String, t: String, field: LineEdit) -> void:
	if i >= songs().size():
		return
	var song: Dictionary = songs()[i]
	var at := Clock.parse(t) if not t.strip_edges().is_empty() else 0.0
	if at >= 0.0 and absf(at - float(song.get(key, 0.0))) > 0.0005:
		if at > 0.0:
			song[key] = at
		else:
			song.erase(key)
		_changed(false)
		_show_lines()
	elif at < 0.0:
		_say("%s reads a time as 1:30 or 90 seconds." % ("Start at" if key == "into" else "Shift by"))
	field.text = _time_text(float(song.get(key, 0.0)))


## [param t] seconds as the clock says it, with its tenths where it has them.
static func _time_text(t: float) -> String:
	var whole := Clock.text(t)
	var tenths := int(round(fposmod(t, 1.0) * 10.0))
	return whole if tenths == 0 or tenths == 10 else "%s.%d" % [whole, tenths]


func _build() -> void:
	# ...+ Add over the songs: the card opens at its top, and its list grows down
	_add_song = MenuButton.new()
	_add_song.text = "+ Add"
	_add_song.flat = false
	_add_song.tooltip_text = "Another sound for the note: a file, a song composed for it, another note's song, or a stream."
	_add_song.get_popup().id_pressed.connect(func(id: int) -> void: _add_kind(String(KINDS.keys()[id])))
	add_child(_add_song)
	_none = _small("")
	add_child(_none)
	_songs_box = Controls.column(4)
	add_child(_songs_box)
	_parked = Control.new()
	_parked.visible = false
	add_child(_parked)
	_composed_box = VBoxContainer.new()
	_composed_box.add_theme_constant_override("separation", 6)
	_parked.add_child(_composed_box)
	var rr := HBoxContainer.new()
	_composed_box.add_child(rr)
	var rl := Controls.label("Reference", 12)
	rl.tooltip_text = "A song the importer reads for its patterns - its tempo, key, chords, form, drums and sung melody. Nothing of its sound is kept."
	rl.custom_minimum_size = Vector2(72, 0)
	rr.add_child(rl)
	_ref_name = Label.new()
	_ref_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ref_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	rr.add_child(_ref_name)
	rr.add_child(_button("Choose…", "A song to take this one's patterns from: its grid, key, chords, form, drums and melody.", func() -> void:
		_pick_file("Choose a song to take patterns from", func(p: String) -> void:
			_block["reference"] = {"path": p}
			_load_ref()
			_changed())))
	rr.add_child(_button("×", "Compose without a reference: the tempo, key, harmony, form and melody drawn from the seed and the words.", func() -> void:
		_block.erase("reference")
		_changed()))
	_ref_info = _small("")
	_composed_box.add_child(_ref_info)
	_roll_form = SchemaForm.bound({"likeness": (DIALS["likeness"] as Dictionary).merged({"unset": null}),
		"tempo": DIALS["tempo"]}, func(k: String) -> Variant:
			return _block.get(k) if _number(_block.get(k)) and (k == "likeness" or float(_block[k]) > 0.0) else null,
		func(k: String, v: Variant) -> void:
			if v == null or k == "tempo" and float(v) <= 0.0:
				_block.erase(k)
			else:
				_block[k] = v
			_changed(false))
	_composed_box.add_child(_roll_form)
	var kr := _row("Key", _composed_box)
	_key = OptionButton.new()
	_key.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_key.fit_to_longest_item = false
	_key.tooltip_text = "The key every pitched part and the voice are in. Auto: drawn by the roll, its mode too (the reference's, as often as Likeness says)."
	_key.add_item("Auto")
	_key.set_item_metadata(0, "")
	for scale: Variant in ["major", "minor", "dorian", "mixolydian", "lydian"]:
		for t in 12:
			_key.add_item(MusicTheory.key_name(t, scale))
			_key.set_item_metadata(_key.item_count - 1, MusicTheory.key_name(t, scale))
	_key.item_selected.connect(func(i: int) -> void:
		var k := String(_key.get_item_metadata(i))
		if k.is_empty():
			_block.erase("key")
		else:
			_block["key"] = k
		_changed())
	kr.add_child(_key)
	var sr := _row("Code", _composed_box)
	_code = LineEdit.new()
	_code.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_code.select_all_on_focus = true
	_code.add_theme_font_size_override("font_size", 12)
	_code.tooltip_text = "Every setting of this song as one code: it changes as anything on the card does. Keep a code to come back to a song - paste it here and press Enter, and its settings come back (Escape lets it be). The note's words and the reference are not in it, so a code on another note is the same choices over its words."
	_code.text_changed.connect(func(_t: String) -> void: _typed = true)
	_code.text_submitted.connect(func(t: String) -> void:
		enter_code(t)
		_code.release_focus())
	_code.focus_exited.connect(func() -> void:
		if _typed:
			enter_code(_code.text)
		_typed = false
		_show_code())
	_code.gui_input.connect(func(ev: InputEvent) -> void:
		if ev.is_action_pressed("ui_cancel"):
			_typed = false
			_show_code()
			_code.release_focus()
			_code.accept_event())
	sr.add_child(_code)
	sr.add_child(_button("Copy", "Copy the song's code.", func() -> void:
		DisplayServer.clipboard_set(SongCode.of(_block))
		_say("The song's code is copied.")))
	_back = _button("‹", "Back: the song before the last roll or code entered.", back)
	sr.add_child(_back)
	sr.add_child(_button("Roll", "A new song: every setting drawn again - Likeness, the tempo, key and swing, the form, the chords, who plays where, every part's pattern, sound, level and notes, the singer and how they sing. Kept: the reference, which parts the song has, what is muted, and where the words are pinned. ‹ brings the song before back.", roll_song))
	_roll_info = _small("")
	_composed_box.add_child(_roll_info)
	_form_box = VBoxContainer.new()
	_form_box.add_theme_constant_override("separation", 2)
	_composed_box.add_child(_form_box)
	_parts_box = VBoxContainer.new()
	_parts_box.add_theme_constant_override("separation", 4)
	_composed_box.add_child(_parts_box)
	_add = MenuButton.new()
	_add.text = "+ Add a part"
	_add.flat = false
	_add.tooltip_text = ("Another part for the song: a drum kit, a bass, keys, a pad, a guitar, a lead, bells, a voice - up to four of each, "
		+ "each with its own pattern, sound and sections (a second guitar for the chorus alone).")
	_add.get_popup().id_pressed.connect(func(id: int) -> void:
		var parts := _parts()
		var k := SongParts.next_key(String(SongParts.PARTS.keys()[id]), parts.keys())
		if k.is_empty():
			return
		parts[k] = {}
		_block["parts"] = parts
		_open[k] = true
		_changed())
	_composed_box.add_child(_add)
	var br := Controls.row(6)
	_composed_box.add_child(br)
	# saving the song is the bottom-right row's, where a video is exported ([method _ready] hands it there)
	_save = Button.new()
	_save.text = "⤓"                    # icon-only, the row's export glyph
	_save.focus_mode = Control.FOCUS_NONE
	_save.custom_minimum_size = Vector2(40, 40)
	_save.pressed.connect(_save_audio)
	br.add_child(_save)
	_effects = SoundEffectsPart.new()
	_effects.title = String(FrontMatter.field_of(FileAccess.get_file_as_string(_note), "title")) if not _note.is_empty() \
		and FileAccess.file_exists(_note) else ""
	_effects.noted.connect(_say)
	add_child(_effects)
	_made_songs = MadeSongs.new(self)
	_made_songs.title = _effects.title
	_made_songs.noted.connect(_say)
	_made_songs.changed.connect(_show_lines)
	_show_made = MadeSounds.new()
	_show_made.follow(_made_sources)
	add_child(_show_made)
	_status_label = _small("")
	_status_label.add_theme_color_override("font_color", Color(0.55, 0.95, 0.75, 0.85))
	add_child(_status_label)


## The shows whose sounds the card lists ([MadeSounds]): a method, so a refresh owed past the card's end finds it invalid.
func _made_sources() -> Array:
	return _show_sounds.call() if _show_sounds.is_valid() else []


func _refresh() -> void:
	var composed := _composed()
	_draw_songs()
	if _effects != null:
		_effects.refresh(_words_text)
	_show_save()
	_offer_timeline()
	if not composed:
		return
	var ref_path := _ref_path()
	_ref_name.text = ("♪  " + ref_path.get_file().get_basename()) if not ref_path.is_empty() else "None"
	_ref_name.tooltip_text = ref_path
	_ref_info.text = _ref_line()
	var sc := score()
	_roll_form.rows["likeness"]["default"] = float((sc.get("roll", {}) as Dictionary).get("likeness", 0.5))
	_roll_form.rows["tempo"]["default"] = float(sc.get("tempo", 0.0))
	_roll_form.refresh()
	_roll_form.show_row("likeness", not ref_path.is_empty())
	_roll_info.text = _roll_line()
	_show_back()
	var key := String(_block.get("key", ""))
	for i in _key.item_count:
		if String(_key.get_item_metadata(i)) == key:
			_key.select(i)
	_show_code()
	_build_form()
	_build_parts()


## Where each section of the words is sung, with a reference: its first bar, moved a bar at a time (‹ ›) when the
## reading laid it wrong, which pins it there (`place`); Auto lets the reading lay it again.
func _build_form() -> void:
	for c in _form_box.get_children():
		c.queue_free()
	if _ref.is_empty():
		return
	var place: Dictionary = _block.get("place", {}) if _block.get("place", {}) is Dictionary else {}
	for sec: Dictionary in score().get("sections", []):
		if not (sec as Dictionary).has("lyric"):
			continue
		var i := int(sec["lyric"])
		var bar := int(sec["bar"])
		var r := _row(String(sec["label"]), _form_box)
		var pinned := "  (pinned)" if bool(sec.get("pinned", false)) else ""
		var at := Controls.label("bars %d-%d%s" % [bar + 1, bar + int(sec["bars"]), pinned], 12)
		at.tooltip_text = "Where this section of the words is sung over the reference. The reading lays each section where the reference's voice sings; move it a bar when it laid it wrong."
		at.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(at)
		var put := func(to: int) -> void:
			var p: Dictionary = (_block.get("place", {}) as Dictionary).duplicate() if _block.get("place", {}) is Dictionary \
				else {}
			if to < 0:
				p.erase(str(i))
			else:
				p[str(i)] = to
			if p.is_empty():
				_block.erase("place")
			else:
				_block["place"] = p
			_changed()
		r.add_child(_button("‹", "A bar earlier (pins it).", func() -> void: put.call(maxi(bar - 1, 0))))
		r.add_child(_button("›", "A bar later (pins it).", func() -> void: put.call(bar + 1)))
		if place.has(str(i)):
			r.add_child(_button("Auto", "Let the reading lay this section again.", func() -> void: put.call(-1)))


func _build_parts() -> void:
	for c in _parts_box.get_children():
		c.queue_free()
	var parts := _parts()
	var popup := _add.get_popup()
	popup.clear()
	# every part the song has, by kind, each kind's copies after it; "+" offers each kind while it has room for another
	for k: Variant in SongParts.ordered(parts.keys()):
		if SongParts.PARTS.has(SongParts.kind_of(String(k))):
			_parts_box.add_child(_part_entry(String(k), parts[k] if parts[k] is Dictionary else {}))
	var kinds: Array = SongParts.PARTS.keys()
	for i in kinds.size():
		var kind := String(kinds[i])
		var next := SongParts.next_key(kind, parts.keys())
		if next.is_empty():
			continue
		popup.add_item(Registry.label(SongParts.PARTS, kind), i)
		popup.set_item_tooltip(popup.item_count - 1, Registry.blurb(SongParts.PARTS, kind))
	_add.disabled = popup.item_count == 0


func _part_entry(k: String, cfg: Dictionary) -> EntryCard:
	var row: Dictionary = SongParts.PARTS[SongParts.kind_of(k)]
	var en := Entry.new(k, SongParts.label_of(k), _entry_line(k, cfg), String(row["blurb"]))
	en.remove = func() -> void:
		var parts := _parts()
		parts.erase(k)
		_block["parts"] = parts
		_open.erase(k)
		_changed()
	en.remove_tip = "Take this part out of the song."
	var e := EntryCard.of(en, _open)
	# who may sing is the voice host's to list: asked when the Voice entry is opened, the first time
	e.toggled.connect(func(on: bool) -> void:
		if on and SongParts.is_voice(k) and VoiceReaders.all("kokoro").is_empty() and _bake != null:
			_bake.list_singers(func() -> void: _build_parts()))
	e.fill_on_open(func() -> void: _part_options(e, k, cfg))
	return e


## What can be done with part [param k], in its entry [param e].
func _part_options(e: EntryCard, k: String, cfg: Dictionary) -> void:
	var row: Dictionary = SongParts.PARTS[SongParts.kind_of(k)]
	var voice := SongParts.is_voice(k)
	var chose := _chosen(k, cfg)
	var has_ref := not _ref.is_empty()
	var o := e.options
	# a voice after the first sings the tune the first's Melody makes
	var pr := _row("Melody" if voice else "Pattern", o if not voice or k == "vocal" else null)
	if voice and k != "vocal":
		pr.queue_free()
	var pat := OptionButton.new()
	pat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pat.fit_to_longest_item = false
	_auto_item(pat, Registry.label(SongParts.PATTERNS, String(chose["pattern"])) if not cfg.has("pattern") else "", "")
	var set_inst := String(cfg.get("instrument", ""))
	for p: Variant in SongParts.patterns_for(SongParts.kind_of(k), has_ref):
		pat.add_item(Registry.label(SongParts.PATTERNS, p))
		pat.set_item_metadata(pat.item_count - 1, p)
		var tip := Registry.blurb(SongParts.PATTERNS, p)
		if not set_inst.is_empty() and not Instruments.plays(set_inst, Composer.hits_of(String(p))):
			tip += " The %s lacks its hits: picking it puts the sound back on Auto." % Registry.label(Instruments.ROWS, set_inst)
		pat.set_item_tooltip(pat.item_count - 1, tip)
		if p == String(cfg.get("pattern", "")):
			pat.select(pat.item_count - 1)
	pat.item_selected.connect(func(i: int) -> void: _set_played(k, "pattern", String(pat.get_item_metadata(i))))
	pr.add_child(pat)
	if voice:
		_voice_rows(o, k, cfg)
	else:
		var ir := _row("Sound", o)
		var inst := OptionButton.new()
		inst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inst.fit_to_longest_item = false
		_auto_item(inst, Registry.label(Instruments.ROWS, String(chose["instrument"])) if not cfg.has("instrument") else "", "")
		var set_pat := String(cfg.get("pattern", ""))
		for key: Variant in Instruments.for_part(SongParts.kind_of(k)):
			inst.add_item(Registry.label(Instruments.ROWS, key))
			inst.set_item_metadata(inst.item_count - 1, key)
			var tip := Registry.blurb(Instruments.ROWS, key)
			if not set_pat.is_empty() and not Instruments.plays(String(key), Composer.hits_of(set_pat)):
				tip += " It lacks the hits of the %s pattern: picking it puts the pattern back on Auto." \
					% Registry.label(SongParts.PATTERNS, set_pat)
			inst.set_item_tooltip(inst.item_count - 1, tip)
			if key == String(cfg.get("instrument", "")):
				inst.select(inst.item_count - 1)
		inst.item_selected.connect(func(i: int) -> void: _set_played(k, "instrument", String(inst.get_item_metadata(i))))
		ir.add_child(inst)
		var playing: Array = []
		var named: Array = []
		var counted := {}
		for sec: Dictionary in score().get("sections", []):
			var label := String(sec["label"])
			counted[label] = int(counted.get(label, 0)) + 1
			named.append({"key": sec.get("key", ""), "name": "%s %d" % [label, int(counted[label])] if int(sec.get("lyric", -1))
				>= 0 or counted[label] > 1 or label not in ["Intro", "Outro"] else label})
			if (sec["parts"] as Array).has(k):
				playing.append(sec.get("key", ""))
		_used_in_row(o, k, cfg, named, playing)
	var roll := _button("Roll", "This part drawn again, alone: what of it is on Auto - %s - and the details of its notes." \
		% ("the tune itself, what it sings, the sections it sings in, its singer and how they sing" if k == "vocal" else
			("what it sings, the sections it sings in, its singer and how they sing" if voice else "its pattern and its sound")),
		func() -> void: roll_part(k))
	roll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if voice:
		o.add_child(roll)
	else:
		var rolls := HBoxContainer.new()
		rolls.add_child(roll)
		var notes := _button("Roll notes", "New notes for this part, its pattern and sound kept as they are (what Auto drew kept as set): a new tune in the same style.",
			func() -> void: roll_notes(k))
		notes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rolls.add_child(notes)
		o.add_child(rolls)
	_drawn_dial(o, "level", cfg.get("level"), float(_sounded(k).get("level", row["level"])),
		func(v: Variant) -> void: _set_part(k, "level", v, false))
	o.add_child(SchemaForm.bound(MUTE_ROWS, func(f: String) -> Variant: return (_parts().get(k, {}) as Dictionary).get(f),
		func(f: String, on: Variant) -> void:
			_set_part(k, f, bool(on), false)
			e.line_label.text = _entry_line(k, _parts().get(k, {}) as Dictionary)))


## What a picker offers first: Auto, the roll's choice, saying what it drew ([param drawn]) where it is the one in use.
static func _auto_item(picker: OptionButton, drawn: String, meta: Variant) -> void:
	picker.add_item("Auto · " + drawn if not drawn.is_empty() else "Auto")
	picker.set_item_metadata(picker.item_count - 1, meta)
	picker.set_item_tooltip(picker.item_count - 1, "Drawn by the roll: the song's number and this part's.")
	picker.select(picker.item_count - 1)


## What the score made of part [param k]: its pattern and sound, as the roll drew them where [param cfg] says nothing.
func _chosen(k: String, cfg: Dictionary) -> Dictionary:
	var s := score()
	if SongParts.is_voice(k):
		var v := Composer.voice_of(s, k)
		if not v.is_empty():
			return {"pattern": String(v.get("pattern", "composed")), "instrument": ""}
		return Composer.choice_of("vocal", cfg, int(_block.get("seed", 1)), _ref, false)
	else:
		for p: Variant in s.get("parts", []):
			if String(p["key"]) == k:
				return {"pattern": String(p["pattern"]), "instrument": String(p["instrument_key"])}
	return Composer.choice_of(k, cfg, int(_block.get("seed", 1)), _ref, false)


## What this roll drew of the song as a whole, and what of the reference it kept.
func _roll_line() -> String:
	var s := score()
	if s.is_empty() or not s.has("roll"):
		return ""
	var roll: Dictionary = s["roll"]
	var key: Dictionary = s["key"]
	var bits: Array = ["%d BPM" % int(roundf(float(s["tempo"]))), MusicTheory.key_name(int(key["tonic"]), String(key["scale"]))]
	if float(roll.get("swing", 0.5)) > 0.5:
		bits.append("swung")
	bits.append("%d bars" % int(s["bars"]))
	var line := " · ".join(bits)
	if not _ref.is_empty():
		var kept: Array = (roll.get("kept", []) as Array).duplicate()
		for p: Variant in s.get("parts", []):
			if String(p["pattern"]) == "reference":
				kept.append({"drums": "drums", "bass": "bass line"}.get(String(p["key"]), String(p["key"])))
		if String((((s.get("voices", []) as Array).front() if not (s.get("voices", []) as Array).is_empty()
			else {}) as Dictionary).get("pattern",
			"")) == "reference":
			kept.append("tune")
		line += "\nFrom the reference: " + (", ".join(kept) if not kept.is_empty() else "nothing")
	return line


## What a part's entry says under its name: its pattern, its sound or singer, muted.
func _entry_line(k: String, cfg: Dictionary) -> String:
	var chose := _chosen(k, cfg)
	var line := Registry.label(SongParts.PATTERNS, String(chose["pattern"]))
	if SongParts.is_voice(k):
		var v := Composer.voice_of(score(), k)
		var bits: Array = [Registry.label(SongParts.SINGS, String(v.get("sings", "tune"))), _singer_name(k, cfg)]
		if k == "vocal":
			bits.push_front(line)
		var sections: Array = v.get("sections", [])
		var all := Lyrics.parse(_words_text).size()
		if sections.size() < all:
			bits.append(", ".join(PackedStringArray(_section_names().filter(func(n: String) -> bool:
				return sections.has(_section_names().find(n))))) if not sections.is_empty() else "sings nowhere")
		line = " · ".join(PackedStringArray(bits))
	else:
		line += " · " + Registry.label(Instruments.ROWS, String(chose["instrument"]))
	return line + (" · muted" if bool(cfg.get("mute", false)) else "")


## The Used in row of part [param k]: a toggle each of [param named] (`{key, name}`, the sections it may be used in), those
## in [param used] pressed - the line-ups' and the roll's while its settings name none; pressing one sets them all as they
## stand, and Auto lets them be drawn again.
func _used_in_row(o: VBoxContainer, k: String, cfg: Dictionary, named: Array, used: Array) -> void:
	var set_sections := cfg.get("sections") is Array
	var ir := _row("Used in", o)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ir.add_child(flow)
	for n: Variant in named:
		var key: Variant = n["key"]
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = used.has(key)
		Card.toggle_look(b, &"sound", String(n["name"]))
		b.tooltip_text = "Whether this part is used in this section of the song. Dimmed, the line-ups and the roll chose; pressed, they are set."
		b.toggled.connect(func(on: bool) -> void:
			var now: Array = used.duplicate()
			if on and not now.has(key):
				now.append(key)
			elif not on:
				now.erase(key)
			_set_part(k, "sections", now))
		flow.add_child(b)
	# always there, grayed while there is nothing set to let go: a row that grew a button would wrap its toggles anew
	var auto := _button("Auto", "Let the line-ups and the roll choose the sections again.", func() -> void: _set_part(k, "sections", {}))
	auto.disabled = not set_sections
	ir.add_child(auto)


## Each section of the note's words named as the card shows it: its label and how many of that label so far ("Chorus 2").
func _section_names() -> Array:
	var out: Array = []
	var seen := {}
	for s: Variant in Lyrics.parse(_words_text):
		var label := String(s["label"])
		seen[label] = int(seen.get(label, 0)) + 1
		out.append("%s %d" % [label, int(seen[label])])
	return out


## A Voice entry's own rows: what it sings (the tune or a harmony), the sections of the words it sings in (a toggle
## each; dimmed, the roll's), who sings, how tuned, and through how much vocoder. How the singer sings - its size, its
## vibrato and drift - is the voice's own, set in a Voice card's Lab and kept.
func _voice_rows(o: VBoxContainer, k: String, cfg: Dictionary) -> void:
	var sung := Composer.voice_of(score(), k)
	var wr := _row("Sings", o)
	var what := OptionButton.new()
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.fit_to_longest_item = false
	_auto_item(what, Registry.label(SongParts.SINGS, String(sung.get("sings", "tune"))) if not cfg.has("sings") else "", "")
	for x: Variant in SongParts.SINGS:
		what.add_item(Registry.label(SongParts.SINGS, x))
		what.set_item_metadata(what.item_count - 1, x)
		what.set_item_tooltip(what.item_count - 1, Registry.blurb(SongParts.SINGS, x))
		if x == String(cfg.get("sings", "")):
			what.select(what.item_count - 1)
	what.item_selected.connect(func(i: int) -> void: _set_part(k, "sings", String(what.get_item_metadata(i))))
	wr.add_child(what)
	var names := _section_names()
	var named: Array = []
	for n in names.size():
		named.append({"key": n, "name": names[n]})
	_used_in_row(o, k, cfg, named, sung.get("sections", []))
	var sr := _row("Singer", o)
	var singer: Dictionary = cfg["singer"] if cfg.get("singer") is Dictionary else {}
	var who := _singer_picker(singer, _singer_name(k, cfg) if singer.is_empty() else "")
	who.item_selected.connect(func(i: int) -> void: _set_part(k, "singer", who.get_item_metadata(i)))
	sr.add_child(who)
	sr.add_child(_button("Choose…", "Choose who sings from the voices kept in your library, heard on the Dex: a Kokoro voice or the formant voice, kept from any note's Voice card.",
		func() -> void: _choose_singer(k)))
	var style: Dictionary = sung.get("style", Composer.STYLE)
	_drawn_dial(o, "tune", cfg.get("tune"), float(style.get("tune", Composer.STYLE["tune"])),
		func(v: Variant) -> void: _set_part(k, "tune", v, false))
	_drawn_dial(o, "vocoder", cfg.get("vocoder"), float(sung.get("vocoder", 0.0)),
		func(v: Variant) -> void: _set_part(k, "vocoder", v, false))


## Who sings voice [param k] ([param cfg] its settings): the one set, or the one this roll drew.
func _singer_name(k: String, cfg: Dictionary) -> String:
	var s: Variant = cfg.get("singer") if cfg.get("singer") is Dictionary and not (cfg["singer"] as Dictionary).is_empty() \
		else Composer.voice_of(score(), k).get("singer", Composer.SINGER)
	return Singers.name_of(s) if s is Dictionary else "a voice"


## A picker of who sings, [param singer] chosen in it: Auto (the roll's, saying [param drawn]), the voices kept in the
## library that can sing (♥, first: a voice made for the song on a Voice card), then Kokoro's readers.
func _singer_picker(singer: Dictionary, drawn: String) -> OptionButton:
	var who := OptionButton.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.fit_to_longest_item = false
	who.tooltip_text = "Who sings: a voice kept in the library (♥) - a Kokoro voice or the formant voice made on a Voice card, its size set by its Tone and its vibrato and drift in its Lab, then kept - or one of Kokoro's readers. Auto: the roll's pick among them."
	_auto_item(who, drawn, {})
	for name: Variant in _voices:
		who.add_item("♥ " + String(name))
		who.set_item_metadata(who.item_count - 1, {"kept": String(name), "name": String(name)})
		if String(singer.get("kept", "")) == String(name):
			who.select(who.item_count - 1)
	var readers := VoiceReaders.all("kokoro")
	if readers.is_empty():
		for i in Delivery.KOKORO_READERS.size():
			readers.append({"i": i, "reader": String(Delivery.KOKORO_READERS[i])})
	for r: Variant in readers:
		who.add_item(String(r["reader"]))
		who.set_item_metadata(who.item_count - 1, {"voice": "kokoro", "speaker": int(r["i"]), "name": String(r["reader"])})
		if not singer.is_empty() and String(singer.get("kept", "")).is_empty() and int(r["i"]) == int(singer.get("speaker", -1)):
			who.select(who.item_count - 1)
	return who


var _singer_dex: DexWindow = null


## The Dex opened on the voices that can sing ([SingerShelf]): the one picked there sings voice part [param k].
func _choose_singer(k: String) -> void:
	if _singer_dex == null or not is_instance_valid(_singer_dex):
		_singer_dex = DexWindow.new()
		add_child(_singer_dex)
	_singer_dex.open([SingerShelf.new(func(name: String) -> void:
		_set_part(k, "singer", {"kept": name, "name": name})
		_singer_dex.hide())], func(err: String) -> void:
		if not err.is_empty():
			_say(err))


## Part [param k]'s [param field] set to [param value]; an empty one (Auto) is the roll's again.
func _set_part(k: String, field: String, value: Variant, rebuild := true) -> void:
	var parts := _parts()
	var cfg: Dictionary = parts.get(k, {}) if parts.get(k, {}) is Dictionary else {}
	if value == null or (value is String and (value as String).is_empty()) \
			or (value is Dictionary and (value as Dictionary).is_empty()):
		cfg.erase(field)
	else:
		cfg[field] = value
	parts[k] = cfg
	_block["parts"] = parts
	_changed(rebuild)


## Part [param k]'s pattern or sound ([param field]) set to [param value]; the other put back on Auto where it is set and the
## kit lacks the pattern's hits ([method Instruments.plays]), so the roll draws one that has them.
func _set_played(k: String, field: String, value: String) -> void:
	var parts := _parts()
	var cfg: Dictionary = parts.get(k, {}) if parts.get(k, {}) is Dictionary else {}
	var pattern := value if field == "pattern" else String(cfg.get("pattern", ""))
	var inst := value if field == "instrument" else String(cfg.get("instrument", ""))
	if not pattern.is_empty() and not inst.is_empty() and not Instruments.plays(inst, Composer.hits_of(pattern)):
		cfg.erase("instrument" if field == "pattern" else "pattern")
		parts[k] = cfg
		_block["parts"] = parts
	_set_part(k, field, value)


func _parts() -> Dictionary:
	var p: Variant = _block.get("parts")
	if p is Dictionary and not (p as Dictionary).is_empty():
		return (p as Dictionary).duplicate(true)
	var out := {}
	for k: Variant in Composer.default_parts(_ref, not Lyrics.parse(_words_text).is_empty()):
		out[k] = {}
	return out


## A new song: every setting drawn again but what a roll keeps ([method Composer.rolled]); Back brings this one back.
func roll_song() -> void:
	_remember()
	_block = Composer.rolled(_block, SongCode.fresh(int(_block.get("seed", 1))))
	_changed()


## Part [param k] drawn again alone: a number of its own, every setting of it drawn but whether it is muted.
func roll_part(k: String) -> void:
	_remember()
	var parts := _parts()
	var cfg: Dictionary = parts.get(k, {}) if parts.get(k, {}) is Dictionary else {}
	parts[k] = Composer.part_rolled(cfg, SongCode.fresh(int(cfg.get("seed", 1))))
	_block["parts"] = parts
	_changed()


## Part [param k]'s notes drawn again: a number of its own, its pattern and sound kept - what Auto drew of them set as it
## is - and every other setting of it kept.
func roll_notes(k: String) -> void:
	_remember()
	var parts := _parts()
	var cfg: Dictionary = (parts.get(k, {}) as Dictionary).duplicate(true) if parts.get(k, {}) is Dictionary else {}
	var chose := _chosen(k, cfg)
	cfg["pattern"] = String(chose["pattern"])
	cfg["instrument"] = String(chose["instrument"])
	cfg["seed"] = SongCode.fresh(int(cfg.get("seed", 1)))
	parts[k] = cfg
	_block["parts"] = parts
	_changed()


## The song's settings from [param code] ([SongCode]), the note's words, source and reference kept: "" when it read,
## else what is wrong with it - said, and nothing changed. Back brings the song before back.
func enter_code(code: String) -> String:
	var got := SongCode.applied(_block, code)
	if String(got["why"]).is_empty() and SongCode.of(got["block"]) != SongCode.of(_block):
		_remember()
	return _put_code(got, "The song's settings are back from its code.")


## The song before the last roll or code entered.
func back() -> void:
	if not _history.is_empty():
		_put_code(SongCode.applied(_block, String(_history.pop_back())), "The song before is back.")
	_show_back()


func _put_code(got: Dictionary, said: String) -> String:
	_typed = false
	if not String(got["why"]).is_empty():
		_say("That code is %s." % String(got["why"]))
		_show_code(true)
		return String(got["why"])
	if SongCode.of(got["block"]) != SongCode.of(_block):
		_block = got["block"]
		_load_ref()
		_changed()
		_say(said)
	_show_code(true)
	return ""


## This song's code kept for Back.
func _remember() -> void:
	var c := SongCode.of(_block)
	if _history.is_empty() or String(_history.back()) != c:
		_history.append(c)
		if _history.size() > HISTORY_MOST:
			_history.pop_front()
	_show_back()


func _show_back() -> void:
	if _back != null:
		_back.disabled = _history.is_empty()


## The code as the settings stand, unless a person is typing one ([param now] true writes it anyway).
func _show_code(now := false) -> void:
	if _code != null and (now or not _typed):
		_code.text = SongCode.of(_block)


## A press anywhere outside the code field lets it go: a line edit keeps the keyboard until something else takes it,
## and most of the card takes nothing.
func _input(event: InputEvent) -> void:
	if _code == null or not _code.has_focus() or not (event is InputEventMouseButton) \
		or not (event as InputEventMouseButton).pressed:
		return
	var local := _code.make_input_local(event) as InputEventMouseButton
	if local != null and not Rect2(Vector2.ZERO, _code.size).has_point(local.position):
		_code.release_focus()


## Dial [param key] of [constant DIALS] on [param box]: [param set] where a hand set it (null where unset), else what the roll
## drew ([param drawn]). Moved, [param apply] takes its value; reset, null (drawn again).
func _drawn_dial(box: Container, key: String, set: Variant, drawn: float, apply: Callable) -> void:
	var held := [set if _number(set) else null]
	box.add_child(SchemaForm.bound({key: (DIALS[key] as Dictionary).merged({"default": drawn, "unset": null})},
		func(_k: String) -> Variant: return held[0], func(_k: String, v: Variant) -> void:
			held[0] = v
			apply.call(v)))


## What the score made of part [param k] ([member score]): its part, or the voice.
func _sounded(k: String) -> Dictionary:
	var s := score()
	if SongParts.is_voice(k):
		return Composer.voice_of(s, k)
	for p: Variant in s.get("parts", []):
		if String(p["key"]) == k:
			return p
	return {}


static func _number(v: Variant) -> bool:
	return typeof(v) in [TYPE_INT, TYPE_FLOAT]


## The block changed: shown again ([param rebuild] false for a dial, whose own row is under the hand), the timeline if it
## is open, and the stream once the dials settle (STREAM_SETTLE).
func _changed(rebuild := true) -> void:
	_keep_songs()
	if rebuild:
		_refresh()
	else:
		_show_code()
		_show_lines()
	if _stream != null and is_inside_tree():
		# counted, not timed: the timer runs on the frames' clock, which the wall clock does not keep pace with
		_settle += 1
		var mine := _settle
		get_tree().create_timer(STREAM_SETTLE).timeout.connect(func() -> void:
			if _stream != null and mine == _settle:
				_stream.update(score()))
	if _dock != null and is_instance_valid(_dock):
		_dock.timeline = SoundTimeline.of(score())
		_dock.reload(_dock.timeline)


## What the composed song is made over, in a line: its reference read, or none.
func _ref_line() -> String:
	var ref_path := _ref_path()
	if ref_path.is_empty():
		return "Composed from the seed and the words alone."
	if needs_reading():
		return "Not read yet: Generate reads it."
	return "%.1f BPM · %s · %d bars · %d chords · %d bars sung" % [float(_ref.get("tempo", 0.0)),
		String((_ref.get("key", {}) as Dictionary).get("name", "")), int(_ref.get("bars", 0)),
		(_ref.get("chords", []) as Array).size(), (_ref.get("voice", {}) as Dictionary).size()]


func _ref_path() -> String:
	var r: Variant = _block.get("reference")
	return String((r as Dictionary).get("path", "")) if r is Dictionary else ""


func _ref_stamp() -> String:
	return _ref_stamp_now


## The reference read from the note's folder, and the chosen file's stamp, held until either changes.
func _load_ref() -> void:
	var p := _ref_path()
	_ref_stamp_now = "%s@%d" % [p, FileAccess.get_modified_time(p)] if not p.is_empty() and FileAccess.file_exists(p) else ""
	_ref = SongBake.reference_of(folder()) if not p.is_empty() else {}


# --- the score and what is made of it -------------------------------------------------------------------

## The score as the block and the note's words stand: worked out again only when either has changed.
func score() -> Dictionary:
	if _voices_at != VoiceLibrary.version:
		_voices = Singers.kept()
		_voices_at = VoiceLibrary.version
	var made_of := JSON.stringify([_block, _words_text, _ref_seen, _voices_at]).sha1_text()
	if made_of != _score_of:
		_score = score_of(_block, _words_text, _ref, _voices)
		_score_hash = stamp(_score)
		_score_of = made_of
		_count_kept()
	return _score


## The score of composed Sound [param block] over the note's words [param words], its reference as read [param ref] and the kept
## voices [param voices] ([method Singers.kept]): [method score]'s, and whoever plays the note's song without its card.
## Words that sing nothing but give a form are played in it ([method Lyrics.played]).
static func score_of(block: Dictionary, words: String, ref: Dictionary, voices: Dictionary) -> Dictionary:
	var form := Lyrics.played(words)
	if not form.is_empty() and not block.has("played"):
		block = block.duplicate()
		block["played"] = form
	return Composer.score(block, {"lyrics": Lyrics.parse(words), "reference": ref, "voices": voices})


## What a mix made from [param score] is stamped with (`made.json`'s `hash`, [constant SongBake.MADE]): its keys sorted, so the
## same score read from the note or held by a card stamps alike.
static func stamp(score: Dictionary) -> String:
	return JSON.stringify(score, "", true).sha1_text()


## The mix in [param folder] marked made from a score stamped [param hash]: what is written, `{hash, at}`.
static func mark_made(folder: String, hash: String) -> Dictionary:
	var made := {"hash": hash, "at": Time.get_unix_time_from_system()}
	Files.write_text(ProjectSettings.globalize_path(folder).path_join(SongBake.MADE), JSON.stringify(made))
	return made


func _words() -> String:
	if _note.is_empty() or not FileAccess.file_exists(_note):
		return ""
	return String(FrontMatter.split(FileAccess.get_file_as_string(_note)).get("body", ""))


func _read_made() -> void:
	var path := ProjectSettings.globalize_path(folder()).path_join(SongBake.MADE)
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	_made = got if got is Dictionary else {}


## Whether the reference wants reading: one is chosen, and what was read is not of it.
func needs_reading() -> bool:
	if _ref_path().is_empty():
		return false
	return _ref.is_empty() or String(_ref.get("stamp", "")) != _ref_stamp()


## The reference read again ([SongBake.analyze]), the lyrics' lines handed to it.
func read_reference() -> void:
	if _ref_path().is_empty() or _bake == null:
		return
	var lines: Array = []
	for l: Variant in Lyrics.lines_of(Lyrics.parse(_words())):
		lines.append({"text": l["text"], "syllables": Lyrics.syllables_of(l), "section": l["kind"]})
	_bake.analyze(_ref_path(), lines, folder())


## The song made: what is missing read and sung, then the mix rendered.
func make() -> void:
	if _bake == null or _bake.busy():
		return
	_words_text = _words()
	_load_ref()
	if needs_reading():
		_after_reading = true
		read_reference()
		return
	var s := score()
	_making_hash = _score_hash
	_bake.bake(s, folder())


## Every line sung again: the kept takes thrown away, then the song made.
func sing_again() -> void:
	var dir := ProjectSettings.globalize_path(folder()).path_join("takes")
	for f in DirAccess.get_files_at(dir):
		Files.remove(dir.path_join(f))
	_kept = 0
	make()


## How many of the score's lines have their take kept (two lines sung alike share one).
func _count_kept() -> void:
	_kept = 0
	for line: Variant in SongBake.lines_of(_score):
		var wav := SongBake.take_of(folder(), line["voice"], line["phrase"])
		if FileAccess.file_exists(wav) and FileAccess.file_exists(wav.get_basename() + ".json"):
			_kept += 1


func _on_done(job: String, ok: bool, path: String, why: String) -> void:
	if job == "save":
		if ok:
			_line.done("✓  Saved  %s" % path)
		else:
			_line.failed("⚠  The song could not be exported: %s" % why)
		return
	if not ok:
		_say("⚠  " + why)
		_after_reading = false
		_count_kept()
		return
	if job == "analyze":
		# the reference keeps what it was read from, so a new file is known to want reading
		var ref := SongBake.reference_of(folder())
		_load_ref()
		ref["stamp"] = _ref_stamp()
		ref["song"] = _ref_path()
		Files.write_text(path, JSON.stringify(ref, " "))
		_ref = ref
		_ref_seen += 1
		_refresh()
		if _after_reading:
			_after_reading = false
			make()
		return
	_count_kept()
	_made = mark_made(folder(), _making_hash)
	_show_save()
	_say("✓  The song is made: %s" % path.get_file())
	# a bake keeps only the takes its lines name: the stream reads what is there now
	if _stream != null:
		_stream.takes_changed()
	baked.emit(path)


## The song's steps on the Pipeline card, then each sound effect's ([MadeSteps]): the reference read, the lines sung, the mix, a
## sound a mark asks for.
const STEPS := {
	"reference": {"label": "Reference read", "blurb": "The reference song read for its tempo, key and sections.",
		"rules": "sound/song", "again": "reference", "local": true},
	"takes": {"label": "Lines sung", "blurb": "Every line of the song sung by its voice, each kept.",
		"rules": "sound/song", "again": "sing", "asks": "sing_asks", "local": true},
	"mix": {"label": "Mix", "blurb": "The song rendered from its parts and the lines sung.",
		"rules": "sound/song", "again": true, "local": true},
	"sound:K": {"label": "Sound", "blurb": "A sound the script's marks ask for, made by a designer as a synth patch.",
		"rules": "sound/designer", "again": true, "by": "composer"},
	"song:K": {"label": "Song", "blurb": "A song composed for the episode, written by the Composer from its words and mixed.",
		"rules": "sound/songwriter", "again": true, "by": "composer"},
}


## The song's rows ([PipelineRow]): the reference, the sung lines, the mix.
func pipeline_rows() -> Array:
	return _section.rows().filter(func(r: PipelineRow) -> bool: return not r.key.begins_with("sound:"))


func reads_reference() -> bool:
	return _composed() and not _ref_path().is_empty()


func sings_lines() -> bool:
	return _composed() and not SongBake.lines_of(score()).is_empty()


func composed_song() -> bool:
	return _composed()


## The reference read, the lines sung and the mix where the song has each, then each sound effect ([StepPlan]).
func made_steps() -> Array:
	var out: Array = []
	if reads_reference():
		out.append("reference")
	if sings_lines():
		out.append("takes")
	if composed_song():
		out.append("mix")
	return out + StepPlan.each("sound:K", effect_keys()) + StepPlan.each("song:K", made_keys())


## Each song composed for the episode's key, as its row on the Pipeline card has it.
func made_keys() -> Array:
	return (_made_songs.rows(songs()) if _made_songs != null else []).map(func(r: PipelineRow) -> String:
		return r.key.trim_prefix(MadeSongs.ROW))


## Each sound effect's key, as its row on the Pipeline card has it.
func effect_keys() -> Array:
	return (_effects.rows() if _effects != null else []).map(func(r: PipelineRow) -> String:
		return r.key.trim_prefix("sound:"))


func step_row(step: String, r: PipelineRow) -> void:
	var busy := _bake != null and _bake.busy()
	match step:
		"reference":
			r.state = "running" if busy and _bake.job() == "analyze" \
				else ("stale" if needs_reading() and not _ref.is_empty() else ("missing" if needs_reading() else "made"))
			r.said = _ref_info.text if _ref_info != null else ""
		"takes":
			var phrases := SongBake.lines_of(score())
			r.state = "running" if busy and _bake.job() == "sing" \
				else ("made" if _kept >= phrases.size() else ("on_demand" if streams() else "missing"))
			r.said = "%d lines, %d kept" % [phrases.size(), mini(_kept, phrases.size())] \
				+ (" - sung as the song plays" if r.state == "on_demand" else "")
			r.vars = {"made": _kept > 0}
		"mix":
			_mix_row(r, busy)
		_ when step.begins_with(MadeSongs.ROW):
			for mr: Variant in _made_songs.rows(songs()):
				if (mr as PipelineRow).key == step:
					r.label = (mr as PipelineRow).label
					r.state = (mr as PipelineRow).state
					r.said = (mr as PipelineRow).said
		_:
			for er: Variant in _effects.rows():
				if (er as PipelineRow).key == step:
					r.label = (er as PipelineRow).label
					r.state = (er as PipelineRow).state
					r.said = (er as PipelineRow).said


func _mix_row(m: PipelineRow, busy: bool) -> void:
	var s := score()
	var mix := SongBake.mix_of(folder())
	if busy and _bake.job() == "render":
		m.state = "running"
	elif busy:
		m.state = "queued"
	elif not FileAccess.file_exists(mix):
		m.state = "missing"
	else:
		m.state = "made" if String(_made.get("hash", "")) == _score_hash else "stale"
	# heard as it is made, the song needs no mix until it is exported or played on another note's screen, which make it; a mix
	# made from what the song was is stale all the same, since that is what is played until then
	if streams() and m.state == "missing":
		m.state = "on_demand"
	var voices := (s.get("voices", []) as Array).size()
	m.said = _status if busy else ("%d parts%s, %s" % [(s.get("parts", []) as Array).size(),
		(" and the voice" if voices == 1 else " and %d voices" % voices) if voices > 0 else "",
			Clock.text(float(s.get("length", 0.0)))]
		+ (" - made by an export" if m.state == "on_demand"
			else (" - made from the song as it was" if m.state == "stale" else "")))


func step_redo(step: String) -> void:
	match step:
		"reference":
			read_reference()
		"takes":
			sing_again()
		"mix":
			make()
		_ when step.begins_with(MadeSongs.ROW):
			for mr: Variant in _made_songs.rows(songs()):
				if (mr as PipelineRow).key == step:
					(mr as PipelineRow).redo.call()
		_:
			for er: Variant in _effects.rows():
				if (er as PipelineRow).key == step:
					(er as PipelineRow).redo.call()


func made_shown() -> bool:
	return _composed() or (_effects != null and _effects.has_sounds()) or songs().any(func(sg: Dictionary) -> bool: return MadeSongs.holds(sg))


func made_line() -> String:
	return _status


## Generate: the song (the reference read, every line not kept sung, the mix rendered) and every sound effect not made yet.
func made_generate() -> void:
	if _composed():
		make()
	if _effects != null:
		_effects.make_missing()
	if _made_songs != null:
		_made_songs.make_missing(songs())


func made_busy() -> bool:
	return (_bake != null and _bake.busy()) or (_effects != null and _effects.busy()) \
		or (_made_songs != null and _made_songs.busy(songs()))


func made_blocked() -> String:
	return under_blocked()


func made_missing() -> bool:
	if _effects != null and _effects.missing():
		return true
	if _made_songs != null and _made_songs.missing(songs()):
		return true
	if not _composed():
		return false
	for r: Variant in pipeline_rows():
		if String((r as PipelineRow).state) in ["missing", "stale"]:
			return true
	return false


func made_stop() -> void:
	if _bake != null:
		_bake.stop()
	if _effects != null:
		_effects.stop()
	if _made_songs != null:
		_made_songs.stop(songs())


func _say(text: String) -> void:
	_status = text
	if _status_label != null:
		_status_label.text = text
	noted.emit(text)


# --- the timeline -----------------------------------------------------------------------------------

## A composed Sound's timeline offered beside Play, as every note's is ([method Transport.offer_timeline]): the clock's
## own, as a reading's words are (TIMELINE_RANK), under a show's storyboard where the note has one.
func _offer_timeline() -> void:
	if not is_inside_tree():
		return
	if not _composed():
		Transport.withdraw_timeline(self)
		return
	Transport.offer_timeline(self, TIMELINE_RANK, open_timeline,
		func() -> bool: return _dock != null and is_instance_valid(_dock),
		"The song's timeline: its sections, each part's patterns and chords, and every word sung on its note.")


## The score on the one Timeline, docked under the show ([TimelineDock], read-only): its sections, each part's
## patterns and chords, every word sung on its note. Pressed again, it closes.
func open_timeline() -> void:
	if _dock != null and is_instance_valid(_dock):
		_dock.queue_free()
		_dock = null
		return
	_words_text = _words()
	_dock = TimelineDock.new()
	_dock.title = "Sound"
	_dock.timeline = SoundTimeline.of(score())
	_dock.inspector = func(what: Dictionary, box: VBoxContainer) -> void: SoundTimeline.inspect(what, box)
	_dock.closed.connect(func() -> void: _dock = null)
	get_tree().root.add_child(_dock)


# --- saving the mix ---------------------------------------------------------------------------------

## The song's ⤓: the row's export where the note exports no video (a mode's own export takes the shared one's place
## while that is off screen, as Masking's does), for a composed Sound, grayed until its song is made. A note with a
## Format exports its video, the song in it, from the shared ⤓.
func _show_save() -> void:
	if _save == null:
		return
	var made := FileAccess.file_exists(SongBake.mix_of(folder()))
	_save.visible = _composed() and not _video
	_save.disabled = not made
	_save.tooltip_text = ("Export the song to an audio file - WAV, FLAC, MP3 or OGG, where you choose." if made
		else "Export the song to an audio file, once it is made: the Pipeline card's Generate makes it.")


func _save_audio() -> void:
	var mix := SongBake.mix_of(folder())
	if not FileAccess.file_exists(mix):
		_say("Nothing to save yet: Generate makes the song first.")
		return
	_close_dialog()
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_dialog.use_native_dialog = false
	_dialog.title = "Save the song"
	_dialog.filters = PackedStringArray(["*.wav ; WAV", "*.flac ; FLAC", "*.mp3 ; MP3", "*.ogg ; OGG"])
	_dialog.current_file = NoteStore.name_of(NoteStore.title_of(_note)) + ".wav" if not _note.is_empty() else "song.wav"
	_dialog.size = Vector2i(820, 560)
	_dialog.file_selected.connect(func(p: String) -> void:
		_close_dialog()
		_saving_as = p
		var why := _bake.save_as(mix, p)
		if not why.is_empty():
			_line.failed("⚠  " + why)
		elif p.get_extension().to_lower() != "wav":  # (a WAV is copied, and has said so already)
			_line.working("⏳  Exporting %s …" % p.get_file()))
	_dialog.canceled.connect(_close_dialog)
	add_child(_dialog)
	_dialog.popup_centered()


func _pick_file(title: String, then: Callable) -> void:
	_close_dialog()
	_dialog = FileDialog.new()
	_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_dialog.access = FileDialog.ACCESS_FILESYSTEM
	# In-window, never native: the portal dialog shows nothing on a Linux box without xdg-desktop-portal.
	_dialog.use_native_dialog = false
	_dialog.title = title
	_dialog.filters = PackedStringArray(["*.wav, *.mp3, *.ogg, *.oga, *.flac ; Songs", "* ; Every file"])
	_dialog.size = Vector2i(820, 560)
	_dialog.file_selected.connect(func(p: String) -> void:
		_close_dialog()
		then.call(p))
	_dialog.canceled.connect(_close_dialog)
	add_child(_dialog)
	_dialog.popup_centered()


func _close_dialog() -> void:
	if _dialog != null and is_instance_valid(_dialog):
		_dialog.queue_free()
	_dialog = null


# --- small controls -----------------------------------------------------------------------------------

func _row(label: String, into: Container = null) -> HBoxContainer:
	var r := Controls.row(6)
	(into if into != null else self).add_child(r)
	var l := Controls.label(label, 12)
	l.custom_minimum_size = Vector2(72, 0)
	r.add_child(l)
	return r


func _button(text: String, tip: String, act: Callable) -> Button:
	var b := Controls.button(text, tip, act)
	return b


func _small(text: String) -> Label:
	var l := Controls.words(text, 12)
	l.modulate = Color(1, 1, 1, 0.7)
	return l
