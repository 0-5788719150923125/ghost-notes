extends RefCounted
class_name Mixer

## Mixer - every heard thing a track on one mixer: what the Voice, Sound and Environment cards play, the show's own sound and
## what it makes as it plays. A TRACK is a bus of the one graph ([constant TRACKS]: built once, as the app starts, [method
## build]), sent to the Master bus, where the analyzer hears everything ([Spectrum]) and a limiter keeps it from clipping. Every
## player of a heard thing is made here, on its track ([method player], [method generator]), so an effect or a level set on a
## track reaches everything on it, whichever card set it; and what is heard is measured in one place ([method peak]).
##
## The show's own track carries one stream: a song, or a reading with the place and a song laid under its voice, mixed as it is
## made ([SoundBed]) and as one take, so an export renders what was heard. What the show makes beside its clock is its own track,
## heard and recorded as it plays. Masking's editor plays its clip on players of its own.

## The tracks, each a bus of the graph: its name, the effects on it in order ([constant EFFECTS]) and whether it is never heard
## (`mute`: what is on it only feeds its effects).
const TRACKS := {
	"master": {"label": "Everything", "bus": &"Master", "effects": ["analyzer", "limiter"],
		"blurb": "Everything heard, after every effect: what the scenes' analyzer hears, held just under full scale by a limiter, and what leaves for the ears and the export."},
	"show": {"label": "The show", "bus": &"Heard", "effects": ["capture"],
		"blurb": "What times the show: a song, a reading with the place and a song laid under its voice, a song made as it plays - caught as it plays for what draws the sound as it is."},
	"made": {"label": "Made as it plays", "bus": &"Made",
		"blurb": "What the show makes beside its clock: the synthesizer's sounds, the hands', a film's on a screen, another note's song played on one."},
	"alone": {"label": "Heard alone", "bus": &"Alone", "effects": ["muffle"],
		"blurb": "What a card plays on its own while a person tunes it: a voice's Test and its sung phrase, a sound's Test through its muffle, a place's Test, the Dex's."},
	"input": {"label": "The microphone", "bus": &"VoiceIn", "effects": ["record"], "mute": true,
		"blurb": "The system's microphone, recorded and never heard: a living voice echoed."},
}
## What a track's effect can be, each its class and what is set on it: what the scenes read off what is heard (a short window,
## quick on a transient), a limiter whose ceiling is just under full scale (it acts only on what would clip), what a track played
## caught for a moment, a low-pass a track is muffled through (off until it is set, [method muffle]) and a recorder.
const EFFECTS := {
	"analyzer": {"label": "Analyzer", "class": &"AudioEffectSpectrumAnalyzer", "set": {"buffer_length": 0.1},
		"blurb": "The spectrum the scenes read, a tenth of a second at a time."},
	"limiter": {"label": "Limiter", "class": &"AudioEffectHardLimiter", "set": {"ceiling_db": -0.3},
		"blurb": "Whatever would clip held just under full scale, and nothing under it."},
	"capture": {"label": "Capture", "class": &"AudioEffectCapture", "set": {"buffer_length": 0.3},
		"blurb": "What the track played a moment ago, for what draws a sound as it is."},
	"muffle": {"label": "Muffle", "class": &"AudioEffectLowPassFilter", "set": {},
		"blurb": "A low-pass the track is heard through, as if through cloth: off until it is set."},
	"record": {"label": "Recorder", "class": &"AudioEffectRecord", "set": {"format": AudioStreamWAV.FORMAT_16_BITS},
		"blurb": "What the track hears, recorded while it is asked to."},
}
## A muffle's low-pass corner, unmuffled and fully muffled (Hz).
const MUFFLE_FROM := 9000.0
const MUFFLE_TO := 450.0
## How far a followed player ([method follow]) may stray from its time before it is sought (s); in a Movie Maker render, only a
## jump (a loop round, a seek).
const DRIFT := 0.12
const MOVIE_JUMP := 0.5

## The track everything is heard through.
const MASTER := &"master"

static var _built := false
static var _effects := {}        # track -> {effect -> the AudioEffect on its bus}
static var _analyzer: AudioEffectSpectrumAnalyzerInstance = null
static var _tap: AudioEffectCapture = null
static var _levels := {}         # track -> its level (dB, [method level])
static var _fades := {}          # track -> how far it is faded under that level (dB, [method fade])


## The graph, made once: each track's bus sent to the Master bus, its effects on it. Made as the app starts ([Spectrum]): a
## bus reshaped while the mixer is live can corrupt state under the audio thread. Asked again, nothing changes.
static func build() -> void:
	if _built:
		return
	_built = true
	for k: Variant in TRACKS:
		var row: Dictionary = TRACKS[k]
		var name := StringName(row["bus"])
		var idx := AudioServer.get_bus_index(name)
		if idx < 0:
			idx = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, name)
			AudioServer.set_bus_send(idx, &"Master")
		# (a process that is never heard has muted everything before this, and stays so: Boot.hushed)
		if bool(row.get("mute", false)):
			AudioServer.set_bus_mute(idx, true)
		var made := {}
		for e: Variant in row.get("effects", []):
			var fx := _effect_of(String(e))
			AudioServer.add_bus_effect(idx, fx)
			made[e] = fx
			if fx is AudioEffectSpectrumAnalyzer:
				_analyzer = AudioServer.get_bus_effect_instance(idx, AudioServer.get_bus_effect_count(idx) - 1)
			elif fx is AudioEffectLowPassFilter:
				AudioServer.set_bus_effect_enabled(idx, AudioServer.get_bus_effect_count(idx) - 1, false)
		_effects[k] = made


static func _effect_of(name: String) -> AudioEffect:
	if not EFFECTS.has(name):
		push_error("Mixer: no effect '%s' (%s)" % [name, ", ".join(EFFECTS.keys())])
		return AudioEffect.new()
	var row: Dictionary = EFFECTS[name]
	var fx := ClassDB.instantiate(row["class"]) as AudioEffect
	for k: String in row["set"]:
		fx.set(k, row["set"][k])
	return fx


## Track [param track]'s bus (the graph made first, where it is not); an unknown track is said, and is the Master bus.
static func bus(track: StringName) -> StringName:
	build()
	if not TRACKS.has(track):
		push_error("Mixer: no track '%s' (%s)" % [track, ", ".join(TRACKS.keys())])
		return &"Master"
	return StringName((TRACKS[track] as Dictionary)["bus"])


## Track [param track]'s effect [param name] as it was put on its bus, null where it has none.
static func effect(track: StringName, name: String) -> AudioEffect:
	bus(track)
	return (_effects.get(track, {}) as Dictionary).get(name) as AudioEffect


## The analyzer on the Master bus, as the scenes' spectrum reads it.
static func analyzer() -> AudioEffectSpectrumAnalyzerInstance:
	build()
	return _analyzer


## A capture last on the Master bus, made the first time it is asked for: everything heard, for a diagnostic tap.
static func tap() -> AudioEffectCapture:
	build()
	if _tap == null:
		_tap = AudioEffectCapture.new()
		_tap.buffer_length = 0.5
		AudioServer.add_bus_effect(AudioServer.get_bus_index(&"Master"), _tap)
	return _tap


## A player of a heard thing on track [param track]: playing [param stream] (null: set later), named [param name] ("" its own),
## put under [param host] (null: where the caller puts it).
static func player(track: StringName, host: Node = null, stream: AudioStream = null, name := "") -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus(track)
	p.stream = stream
	if not name.is_empty():
		p.name = name
	if host != null:
		host.add_child(p)
	return p


## A stream pushed into as it is made, [param rate] samples a second, holding [param seconds] (Godot rounds its ring up to a
## power of two: measure it empty, never compute it).
static func generator(rate: int, seconds: float) -> AudioStreamGenerator:
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = rate
	gen.buffer_length = seconds
	return gen


## [param player] heard at [param t] seconds into its stream while [param on] (stopped while not, or outside its stream), held
## where it is while [param held]: started there, sought where it strays more than [constant DRIFT]. In a Movie Maker render the
## mixer moves one frame of sound a frame and the wall clock since the last mix means nothing, so it is sought only where
## [param t] jumps ([constant MOVIE_JUMP]).
static func follow(player: AudioStreamPlayer, t: float, on: bool, held: bool) -> void:
	if player == null or player.stream == null:
		return
	var inside := on and t >= 0.0 and t < player.stream.get_length()
	if not inside:
		if player.playing:
			player.stop()
		return
	player.stream_paused = held
	if held:
		return
	if not player.playing:
		player.play(t)
		return
	var movie := not Engine.get_write_movie_path().is_empty()
	var at := player.get_playback_position() + (0.0 if movie else AudioServer.get_time_since_last_mix())
	if absf(at - t) > (MOVIE_JUMP if movie else DRIFT):
		player.seek(t)


## Track [param track] muffled by [param m], 0 (as made) to 1 (through thick cloth): its low-pass's corner from [constant
## MUFFLE_FROM] down to [constant MUFFLE_TO] Hz, off at 0. A track with no muffle is said.
static func muffle(track: StringName, m: float) -> void:
	var lp := effect(track, "muffle") as AudioEffectLowPassFilter
	if lp == null:
		push_error("Mixer: the track '%s' has no muffle" % track)
		return
	var on := m > 0.001
	lp.cutoff_hz = MUFFLE_FROM * pow(MUFFLE_TO / MUFFLE_FROM, clampf(m, 0.0, 1.0))
	var idx := AudioServer.get_bus_index(bus(track))
	for i in AudioServer.get_bus_effect_count(idx):
		if AudioServer.get_bus_effect(idx, i) == lp:
			AudioServer.set_bus_effect_enabled(idx, i, on)


## Track [param track] heard [param db] louder than it is made (its bus's level, under any [method fade]; 0 as made).
static func level(track: StringName, db: float) -> void:
	_levels[track] = db
	_set_volume(track)


## Track [param track] faded [param db] (0 or less) under its [method level]: a show's bookends, which fade the show's own tracks
## and never what a card plays alone beside it.
static func fade(track: StringName, db: float) -> void:
	_fades[track] = minf(db, 0.0)
	_set_volume(track)


static func _set_volume(track: StringName) -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus(track)),
		float(_levels.get(track, 0.0)) + float(_fades.get(track, 0.0)))


## Each ear's peak on everything another process plays for this one ([StageFront]), as it said last (dBFS).
static var heard_away := Vector2.ONE * -80.0


## Each ear's peak on track [param track] now (dBFS, after its effects), as the engine measures it - all that is heard, with what
## another process plays.
static func peak(track: StringName) -> Vector2:
	var idx := AudioServer.get_bus_index(bus(track))
	var here := Vector2(AudioServer.get_bus_peak_volume_left_db(idx, 0), AudioServer.get_bus_peak_volume_right_db(idx, 0))
	return here.max(heard_away) if track == MASTER else here
