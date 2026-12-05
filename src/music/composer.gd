extends RefCounted
class_name Composer

## Composer - a composed Sound's score, worked out from its `sound:` block, the note's words and the song it imported
## (next/music.md): a pure function, like [method CardsPlan.make]. THE SEEDED SONG IS A SCORE NOBODY WROTE DOWN: every
## choice the block leaves open is drawn from the seed, and the author overrides choice by choice on the Sound card.
##
##   score(block, {lyrics: Lyrics.parse(...), reference: {} or a reference.json, voices: Singers.kept()}) ->
##     {tempo, beat, meter, key: {tonic, scale}, bars, start, length,
##      sections: [{kind, label, bar, bars, start, length, parts}],
##      chords: [{bar, beat, root, quality}],
##      parts: [{key, instrument (resolved), notes: [{t, len, midi | hit, vel}], level, pan, fx, mute}],
##      voices: [{key, singer, style, level, pan, fx, mute, sings, sections,
##                phrases: [{at, text, lyric, lead, words: [{text, notes: [{t, len, midi}]}]}]}]}
##
## Times in the score are seconds (`start` is where the first bar falls); the music host renders it as it is.
##
## - THE FORM. With a reference, its bar grid and its sung bars: each section of the words is laid on the stretch of
##   bars the reference sings most in, a line a bar (or two), in order (`_place_sections`), and the bars between are an
##   intro, breaks and an outro; a section the author pinned (`place`: its index -> its first bar) stays where it is
##   put. Without one, the words' sections in order, an intro and an outro around them.
## - THE HARMONY IS THE SPINE: one chord a beat every pitched part reads - the reference's, or each kind of section's
##   progression ([constant SongParts.PROGRESSIONS]) drawn from the seed.
## - A ROLL DRAWS EVERYTHING THE BLOCK LEAVES OPEN ([method drawn]): Likeness, the tempo, key and mode, the swing, the
##   form and how its lines are paced, the chords and how often they change, who plays in each section, every part's
##   pattern, sound, level and notes, the tune, the singer and how they sing, the vocoder. With a reference, `likeness`
##   is the chance each thing it has is kept instead (its tempo, key, form, chords, drums, bass line and tune), each by
##   a draw of its own. A roll on the card leaves only what [method rolled] keeps, so it draws every setting.
## - THE GROOVE LEADS: the song draws a drum pattern of its own (or takes the drums' pattern where it is set) and from
##   it its styles, the range its tempo is drawn in and its feel; every pattern, every sound and the progressions favor
##   the rows sharing a style with it (STYLE_WEIGHT, [method style_weights]), and the drums play a pattern that fits the
##   tempo and feel ([method fits]). So a song drawn hangs together, pinning the drums' pattern steers the rest, and
##   rolling the drums moves the drums alone.
## - EACH PART draws from the song's seed and its own number together (`part_seed`) - its pattern, its sound, its notes;
##   the voice its singer and manner too: rolling the song is a new song, every part moved; rolling a part moves it
##   alone, so muting or rolling a part is a fair comparison.
## - A DRAW STAYS PUT AS THE ROWS GROW: each thing is drawn from a salt of its own ([method Roll.rng]), and a pick among
##   rows by each row's own name ([method Roll.pick]), so a pattern, instrument or singer added takes only the rolls it
##   wins and a song's code ([SongCode]) keeps its sound.
## - THE VOICES (up to SongParts.VOICES_MOST parts, `vocal`, `vocal_2`...): the tune is made once, by the first voice's
##   pattern and number, and each voice sings it - in the octave nearest where its singer sits - or a harmony to it
##   (`sings_of`), in the sections of the words it is given (`voice_sections`: the first voice every one, the others
##   drawn - the last chorus most of all). Harmonies are voiced together, each on a tone of the chord the tune and the
##   voices above it leave, a low voice on the root (`_voiced`). In each section one voice leads: the first singing the
##   tune there - the one the band waits for ([SongStream]) and the subtitles show.
## - THE VOICE sings each line on the reference's melody in its bars (`reference`), or on a melody made for the words
##   (`composed`: stressed syllables on strong beats, chord tones there, a contour a line, lines answering each other),
##   or recites it (`recite`), moved by octaves to sit in the singer's range; heard, as far as its `vocoder` says,
##   through a vocoder playing those notes (the music host's).

const METER := 4
## How many of a reference's last bars go round again where the words' ending runs past its end ([method _beyond]).
const BEYOND_LOOP := 4
## Seconds past the last bar the score runs, for the tails to ring out.
const TAIL := 3.0
## The default singer: Kokoro's Puck, who holds a melody into the fourth octave (Michael breaks there).
const SINGER := {"voice": "kokoro", "speaker": 13, "name": "am_puck"}
## How the voice sings when the block says nothing: a little glide, vibrato on held notes, no hard tuning.
const STYLE := {"tune": 0.15, "vibrato": 0.15, "vibrato_rate": 5.4, "drift": 0.03}
## A sung bar in a reference: this share of it voiced.
const SUNG := 0.2
## Syllables a second a line is sung at, and what a line laid far from it costs its placing (a bar's worth an octave).
const SUNG_RATE := 2.6
const PACE_COST := 0.35
## A line on the reference's tune: how much a strong beat counts beside the reference's own onsets, and the most
## sixteenths between two syllables.
const REF_METER := 0.25
const REF_GAP := 8
## The widest leap a line read from a reference keeps between two notes (semitones); wider is taken for an octave slip.
const LEAP_MOST := 7
## A reference's bass starts a new note where its low band rises this much (0-1), even on the same pitch.
const BASS_ONSET := 0.45
## What a roll on the card leaves of a song's settings: the note's own and where its words were pinned; of each part,
## whether it is muted. Every other setting is the new roll's to draw ([method rolled]).
const ROLL_KEEPS := ["source", "path", "reference", "place", "follow_reference"]
const PART_ROLL_KEEPS := ["mute"]
## How much more often a roll picks a row sharing a style with the drums' pattern than one that does not.
const STYLE_WEIGHT := 5.0
## A part's level drawn this many dB either side of its row's; the voice's, VOCAL_LEVEL_DRAWN.
const LEVEL_DRAWN := 3.0
const VOCAL_LEVEL_DRAWN := 1.5
## The chance a roll puts the voice through the vocoder, and how far: [least, most].
const VOCODER_CHANCE := 0.3
const VOCODER := [0.3, 1.0]
## How far the kick ducks the pad, bass and keys where the drums' pattern says nothing.
const DUCK := 0.3
## A tempo drawn free of a reference (beats a minute) where the drums' pattern names no range, and one drawn over a
## reference's form, as a share of its tempo: near enough that the lines laid on its bars are still sung at a pace a
## voice can carry.
const TEMPO_FREE := [68, 160]
const TEMPO_OVER_FORM := [0.75, 1.35]
## The flute song ([method _flute_song]): where its root sits (MIDI, F#4: a mid flute), the highest step of the five a
## phrase dwells on (the octave; a grace note goes one above), a grace note's and a trill's note (seconds), the chance a
## long note has a finger lifted once, how long a slide takes, the rest between phrases (seconds) and how many times
## longer it is after a phrase that comes home, the time a walk home is left where the flute stops, how loud an echo
## is against its phrase, and the least time a phrase is begun in.
const FLUTE_ROOT := 66
const FLUTE_TOP := 5
const FLUTE_GRACE := 0.055
const FLUTE_TRILL := 0.07
const FLUTE_MORDENT := 0.35
const FLUTE_SLIDE := 0.18
const FLUTE_REST := [1.4, 3.2]
const FLUTE_HOME_REST := 1.8
const FLUTE_HOME := 10.0
const FLUTE_ECHO := 0.62
const FLUTE_LEAST := 5.0
## The modes a part plays its minor five in (the flute's song, the lead's riff).
const MINOR_MODES := ["minor", "dorian", "phrygian", "harmonic_minor", "minor_pentatonic"]
## The drone ([method _open_drone]): where its root sits (MIDI), how many bars a breath holds, and the breath between
## (seconds).
const DRONE_ROOT := 54
const DRONE_BREATH := 2
const DRONE_GAP := 0.4
## The modes a key is drawn in.
const MODES := ["major", "minor", "dorian", "mixolydian", "lydian"]
## The chance a roll swings, and how far: where an eighth's second half falls, 0.5 straight.
const SWING_CHANCE := 0.35
const SWING := [0.57, 0.67]
## The chance a part steps out of a section's usual line-up, or into it, where a roll draws who plays.
const ARRANGE := 0.25
## A free form's lines: the most syllables a second a line is laid at (a faster line takes another bar).
const SUNG_MOST := 4.2
## The singers a roll draws the voice from where the author picked none: Kokoro readers heard holding a melody, and every
## voice kept in the library that can sing ([Singers], `voices` in the context).
const SINGERS := [{"voice": "kokoro", "speaker": 13, "name": "am_puck"}, {"voice": "kokoro", "speaker": 0, "name": "af_heart"}]
## The singers a roll draws a voice after the first from where it names none: Kokoro readers of the better grades (a
## woman's voice or a man's by the name, af_, bf_, am_, bm_; the speaker numbers Kokoro's own, hosts/voice/backends/
## kokoro.py PACKS) and every voice kept in the library that can sing ([Singers]).
const VOICE_SINGERS := [
	{"voice": "kokoro", "speaker": 0, "name": "af_heart"}, {"voice": "kokoro", "speaker": 1, "name": "af_bella"},
	{"voice": "kokoro", "speaker": 2, "name": "af_nicole"}, {"voice": "kokoro", "speaker": 5, "name": "af_sarah"},
	{"voice": "kokoro", "speaker": 20, "name": "bf_emma"}, {"voice": "kokoro", "speaker": 21, "name": "bf_isabella"},
	{"voice": "kokoro", "speaker": 13, "name": "am_puck"}, {"voice": "kokoro", "speaker": 12, "name": "am_michael"},
	{"voice": "kokoro", "speaker": 11, "name": "am_fenrir"}, {"voice": "kokoro", "speaker": 24, "name": "bm_fable"},
	{"voice": "kokoro", "speaker": 25, "name": "bm_george"},
]
## A voice singing a harmony: its level where it sets none (dB), and how far either side of where its singer sits it
## sings (semitones); one sitting at or under ROOT_BELOW (MIDI) sings each chord's root, as a bass does.
const HARMONY_LEVEL := -7.0
const HARMONY_REACH := 9
const ROOT_BELOW := 51
## Where each voice after the first stands, left to right, where it sets none.
const VOICE_PAN := {"vocal_2": -0.45, "vocal_3": 0.45, "vocal_4": -0.2}
## How often a voice after the first draws a harmony rather than the tune, before the song's styles weigh in.
const SINGS_WEIGHTS := {"harmony": 2.0, "tune": 1.0}
## How a roll draws the voice's manner where the author set none: [least, most].
const STYLE_DRAWN := {"tune": [0.0, 0.8], "vibrato": [0.05, 0.35], "drift": [0.01, 0.06], "vibrato_rate": [4.6, 6.2]}


## The score of [param block] for [param ctx] (`lyrics`, `reference`).
static func score(block: Dictionary, ctx: Dictionary) -> Dictionary:
	var seed := int(block.get("seed", 1))
	var ref: Dictionary = ctx.get("reference", {}) if ctx.get("reference", {}) is Dictionary else {}
	var lyrics: Array = ctx.get("lyrics", [])
	var parts_cfg: Dictionary = (block.get("parts", {}) as Dictionary).duplicate() if block.get("parts", {}) is Dictionary else {}
	if parts_cfg.is_empty():
		for k: Variant in default_parts(ref, not lyrics.is_empty()):
			parts_cfg[k] = {}
	var roll := drawn(block, ref, parts_cfg)
	var tempo := float(roll["tempo"])
	var beat := 60.0 / tempo
	var key: Dictionary = roll["key"]
	# A KEY OVER A REFERENCE MOVES IT: its chords and its tune by the nearest interval from its key to this one
	var shift := 0
	if not ref.is_empty():
		shift = posmod(int(key["tonic"]) - int(_ref_key(ref)["tonic"]) + 6, 12) - 6
	var form := _form(block, ref if bool(roll["form"]) else {}, lyrics, tempo, seed)
	var band: Array = parts_cfg.keys().filter(func(k: String) -> bool: return not SongParts.is_voice(k))
	if bool(roll["arrange"]):
		_arrange(form, band, seed)
	# a copy of a part (a second guitar) plays where its kind does until its own sections are set
	for k: Variant in band:
		var kind := SongParts.kind_of(k)
		if kind != k:
			for s: Variant in form:
				if (s["parts"] as Array).has(kind) and not (s["parts"] as Array).has(k):
					(s["parts"] as Array).append(k)
	_used_in(form, parts_cfg)
	var bars := 0
	for s: Variant in form:
		bars = maxi(bars, int(s["bar"]) + int(s["bars"]))
	var start := float(ref.get("offset", 0.0)) if bool(roll["form"]) and bool(block.get("follow_reference", true)) else 0.0
	var swing := float(roll["swing"])
	var styles: Array = roll["styles"]
	var chords := _harmony(block, ref if bool(roll["harmony"]) else {}, form, key, seed, shift, styles)
	var per_beat := _chord_track(chords, bars)
	var voice_keys: Array = SongParts.voice_keys().filter(func(k: String) -> bool: return parts_cfg.has(k))
	var has_vocal := not voice_keys.is_empty() and not lyrics.is_empty()
	var ctx2 := {"form": form, "per_beat": per_beat, "key": key, "beat": beat, "start": start, "bars": bars,
		"ref": ref, "has_vocal": has_vocal, "shift": shift, "seed": seed, "swing": swing,
		"lyric_kinds": lyrics.map(func(x: Dictionary) -> String: return String(x["kind"])),
		"voices": ctx.get("voices", {}) if ctx.get("voices", {}) is Dictionary else {}}
	var parts: Array = []
	var kick: Array = []
	var duck := DUCK
	for k: Variant in SongParts.ordered(parts_cfg.keys()):
		if SongParts.is_voice(k) or not SongParts.PARTS.has(SongParts.kind_of(k)):
			continue
		var kind := SongParts.kind_of(k)
		var cfg: Dictionary = parts_cfg[k] if parts_cfg[k] is Dictionary else {}
		var row: Dictionary = SongParts.PARTS[kind]
		var chose := choice_of(k, cfg, seed, ref, bool((roll["follow"] as Dictionary).get(k, false)), roll)
		var pattern := String(chose["pattern"])
		var inst := String(chose["instrument"])
		var pseed := part_seed(seed, k, cfg)
		# a copy plays its kind's notes in its own sections ([method _playing] reads whose they are)
		ctx2["part"] = k
		var notes := _part_notes(kind, pattern, _rng(pseed, k), ctx2, kick)
		if k == "drums":
			duck = float(Registry.field(SongParts.PATTERNS, pattern, "duck", DUCK))
			for n: Dictionary in notes:
				if String(n.get("hit", "")) == "kick":
					kick.append(float(n["t"]))
		parts.append({"key": k, "instrument": _played(Instruments.resolve(inst, pseed), pattern),
			"notes": _to_seconds(notes, beat, start, swing), "level": _level(cfg, row, pseed, LEVEL_DRAWN),
				"pan": float(cfg.get("pan", row["pan"])),
			"fx": (row["fx"] as Dictionary).duplicate(true), "mute": bool(cfg.get("mute", false)),
			"pattern": pattern, "instrument_key": inst, "seed": pseed})
	var voices: Array = _voices(parts_cfg, voice_keys, ctx2, roll) if has_vocal else []
	var sections: Array = []
	for s: Variant in form:
		var d: Dictionary = (s as Dictionary).duplicate(true)
		d["start"] = start + int(s["bar"]) * METER * beat
		d["length"] = int(s["bars"]) * METER * beat
		d.erase("lines")
		sections.append(d)
	return {"tempo": tempo, "beat": beat, "meter": METER, "key": key, "bars": bars, "start": start,
		"length": start + bars * METER * beat + TAIL, "sections": sections, "chords": chords, "parts": parts,
		"voices": voices, "seed": seed, "kicks": _beats_to_s(kick, beat, start, swing), "roll": roll, "duck": duck}


## WHAT A ROLL DRAWS of the song as a whole, where [param block] leaves it open: `{likeness, form, harmony, follow: {part:
## bool}, beat, styles, tempo, key, swing, arrange, kept}` (`beat`: its groove, a drum pattern; `kept`: what of the song
## as a whole is the reference's - tempo, key, form, chords). Each thing [param ref] has - its tempo, key, form, chords,
## each part's pattern (drums, bass line, tune), its straight feel and its line-ups - is kept with the chance
## `likeness` (itself drawn where unset), each by a draw of its own; what is not kept is drawn, the tempo in the beat's
## range and the swing its feel. The reference's chords, drums, bass and tune lie on its bars, so they are kept only
## with its form, and a part pinned to the reference keeps the form.
static func drawn(block: Dictionary, ref: Dictionary, parts_cfg: Dictionary) -> Dictionary:
	var seed := int(block.get("seed", 1))
	var has_ref := not ref.is_empty() and int(ref.get("bars", 0)) > 0
	var like := 0.0
	if has_ref:
		like = clampf(float(block["likeness"]), 0.0, 1.0) if typeof(block.get("likeness")) in [TYPE_INT, TYPE_FLOAT] \
			else snappedf(Roll.unit(seed, "likeness"), 0.05)
	var keeps := func(what: String) -> bool: return has_ref and _rng(seed, "keep:" + what).randf() < like
	var pinned := false
	for k: Variant in parts_cfg:
		if parts_cfg[k] is Dictionary and String((parts_cfg[k] as Dictionary).get("pattern", "")) == "reference":
			pinned = true
	var form: bool = has_ref and (pinned or keeps.call("form"))
	var harmony: bool = form \
		and (String(block.get("harmony", "")) == "reference" or (not block.has("harmony") and keeps.call("harmony")))
	var follow := {}
	for k: Variant in ["drums", "bass", "vocal"]:
		follow[k] = form and keeps.call("pattern:" + k)
	# the groove leads: the drums' pattern where it is set, else one drawn for the song by its own number
	var dcfg: Dictionary = parts_cfg["drums"] if parts_cfg.get("drums") is Dictionary else {}
	var beat := String(dcfg.get("pattern", ""))
	if not SongParts.PATTERNS.has(beat) or beat == "reference":
		beat = String(Roll.pick(SongParts.patterns_for("drums"), seed, "groove"))
	var styles: Array = (Registry.field(SongParts.PATTERNS, beat, "styles", []) as Array).duplicate()
	var kept: Array = []
	var tempo := float(block.get("tempo", 0.0))
	if tempo <= 0.0:
		var rt := _rng(seed, "tempo")
		if has_ref and keeps.call("tempo"):
			tempo = float(ref["tempo"])
			kept.append("tempo")
		elif form:
			tempo = roundf(float(ref["tempo"]) * lerpf(float(TEMPO_OVER_FORM[0]), float(TEMPO_OVER_FORM[1]), rt.randf()))
		else:
			var span: Array = Registry.field(SongParts.PATTERNS, beat, "tempo", TEMPO_FREE)
			tempo = float(rt.randi_range(int(span[0]), int(span[1])))
	var key := MusicTheory.parse_key(String(block.get("key", "")))
	if key.is_empty():
		var rk := _rng(seed, "key")
		if has_ref and keeps.call("key"):
			key = _ref_key(ref)
			kept.append("key")
		else:
			var tonic := rk.randi_range(0, 11)
			# the reference's chords keep their own mode: a key drawn over them moves only where they stand
			key = {"tonic": tonic, "scale": _ref_key(ref)["scale"] if harmony else String(Roll.pick(MODES, seed, "mode"))}
	var swing := 0.5
	if not (has_ref and keeps.call("feel")):
		var own := float(Registry.field(SongParts.PATTERNS, beat, "swing", 0.5))
		if own > 0.5:
			swing = own
		elif not bool(Registry.field(SongParts.PATTERNS, beat, "straight", false)):
			var rs := _rng(seed, "swing")
			if rs.randf() < SWING_CHANCE:
				swing = lerpf(float(SWING[0]), float(SWING[1]), rs.randf())
	if form:
		kept.append("form")
	if harmony:
		kept.append("chords")
	return {"likeness": like, "form": form, "harmony": harmony, "follow": follow, "beat": beat, "styles": styles,
		"tempo": tempo, "key": key, "swing": swing, "arrange": not (has_ref and keeps.call("arrange")), "kept": kept}


## [param block] rolled: what ROLL_KEEPS names kept, each part kept with only what PART_ROLL_KEEPS names, and
## [param seed] the song's - every other setting left for the roll to draw.
static func rolled(block: Dictionary, seed: int) -> Dictionary:
	var out := {}
	for k: Variant in ROLL_KEEPS:
		if block.has(k):
			out[k] = block[k]
	if block.get("parts") is Dictionary:
		var parts := {}
		for p: Variant in block["parts"]:
			parts[p] = part_rolled(block["parts"][p] if block["parts"][p] is Dictionary else {})
		out["parts"] = parts
	out["seed"] = seed
	return out.duplicate(true)


## A part's settings [param cfg] rolled: only what PART_ROLL_KEEPS names kept, and [param seed] its own where one is
## handed (a part rolled alone).
static func part_rolled(cfg: Dictionary, seed := -1) -> Dictionary:
	var out := {}
	for k: Variant in PART_ROLL_KEEPS:
		if cfg.has(k):
			out[k] = cfg[k]
	if seed >= 0:
		out["seed"] = seed
	return out


## Whether drum pattern [param pattern] suits a song at [param tempo] with eighths swung to [param swing]: its tempo
## range (a tenth either way) holds it, a pattern that swings is in a swung song and a straight one in a straight song.
static func fits(pattern: String, tempo: float, swing: float) -> bool:
	var span: Array = Registry.field(SongParts.PATTERNS, pattern, "tempo", [])
	if span.size() == 2 and (tempo < float(span[0]) * 0.9 or tempo > float(span[1]) * 1.1):
		return false
	if float(Registry.field(SongParts.PATTERNS, pattern, "swing", 0.5)) > 0.5 and swing < 0.55:
		return false
	return not (bool(Registry.field(SongParts.PATTERNS, pattern, "straight", false)) and swing > 0.5)


## Each of [param names] (rows of [param rows]) weighed for a song of [param styles]: STYLE_WEIGHT where its own
## `styles` share one, else 1 ([method Roll.pick_weighted]); no weights where the song has no styles.
static func style_weights(names: Array, rows: Dictionary, styles: Array) -> Dictionary:
	var out := {}
	if styles.is_empty():
		return out
	for n: Variant in names:
		var own: Array = Registry.field(rows, String(n), "styles", [])
		out[n] = STYLE_WEIGHT if own.any(func(s: Variant) -> bool: return styles.has(s)) else 1.0
	return out


## Part [param cfg]'s level: the one set, else drawn [param spread] dB either side of its [param row]'s by its number.
static func _level(cfg: Dictionary, row: Dictionary, pseed: int, spread: float) -> float:
	if typeof(cfg.get("level")) in [TYPE_INT, TYPE_FLOAT]:
		return float(cfg["level"])
	return snappedf(float(row["level"]) + (Roll.unit(pseed, "level") * 2.0 - 1.0) * spread, 0.5)


## Instrument [param inst] as [param pattern] plays it: a `snappy` pattern's notes struck and let go at once, unglided.
static func _played(inst: Dictionary, pattern: String) -> Dictionary:
	if not bool(Registry.field(SongParts.PATTERNS, pattern, "snappy", false)):
		return inst
	var out := inst.duplicate(true)
	if out.get("amp") is Dictionary:
		out["amp"]["a"] = minf(float((out["amp"] as Dictionary).get("a", 0.005)), 0.008)
		out["amp"]["r"] = minf(float((out["amp"] as Dictionary).get("r", 0.2)), 0.12)
	if out.get("fenv") is Dictionary:
		out["fenv"]["a"] = minf(float((out["fenv"] as Dictionary).get("a", 0.005)), 0.01)
	out.erase("glide")
	return out


## A PART'S NUMBER, as it is drawn from: the song's [param seed] and the part's own number together, so rolling the song
## moves every part at once - a new song - and rolling a part moves that part alone. The part's own number is its
## variation, the song its world.
static func part_seed(seed: int, part: String, cfg: Dictionary) -> int:
	return ("part|%d|%s|%d" % [seed, part, int(cfg.get("seed", 1))]).sha256_text().substr(0, 7).hex_to_int()


## THE BAND: a part's pattern and instrument where the block names none. The reference's own where the roll keeps it
## ([param follow]) and the reference has the part (its drum pattern, its bass line, its sung tune); otherwise picked by
## the part's number ([method part_seed]) among the rows the part can play ([method Roll.pick_weighted]), those sharing
## one of the styles of the song's roll ([param song], [method drawn]) favored, a sound by its own pattern's styles too,
## and the drums among the patterns that fit the song's tempo and feel ([method fits]). So rolling the song or the part
## draws another, a row added takes only the rolls it wins, and a part the author set stays set.
static func choice_of(key: String, cfg: Dictionary, seed: int, ref: Dictionary, follow := true,
	song: Dictionary = {}) -> Dictionary:
	var styles: Array = song.get("styles", [])
	# a copy (a second guitar) draws among its kind's patterns and sounds, by its own number
	var part := SongParts.kind_of(key)
	var row: Dictionary = SongParts.PARTS.get(part, {})
	var pseed := part_seed(seed, key, cfg)
	var pattern := String(cfg.get("pattern", ""))
	if pattern.is_empty():
		var has := (ref.get("parts", []) as Array).has(part)
		if follow and part == "drums" and not (ref.get("drums", {}) as Dictionary).is_empty():
			pattern = "reference"
		elif follow and part == "bass" and not (ref.get("bass", {}) as Dictionary).is_empty():
			pattern = "reference"
		elif part == "vocal":
			# a tune made for the words, now and then recited
			pattern = "reference" if follow and not (ref.get("voice", {}) as Dictionary).is_empty() \
				else ("recite" if Roll.unit(pseed, "recite") < 0.15 else "composed")
		else:
			var offered := SongParts.patterns_for(part, false)
			if part == "drums" and song.has("tempo"):
				var fit := offered.filter(func(p: String) -> bool: return fits(p, float(song["tempo"]), float(song.get("swing", 0.5))))
				if not fit.is_empty():
					offered = fit
			pattern = String(Roll.pick_weighted(offered, style_weights(offered, SongParts.PATTERNS, styles), pseed, "pattern")) \
				if not offered.is_empty() else String(row.get("pattern", ""))
		if pattern == "reference" and not has and part != "vocal" and ref.get("parts") is Array:
			pattern = String(row.get("pattern", ""))
	var inst := String(cfg.get("instrument", ""))
	if inst.is_empty() and part != "vocal":
		var rows := Instruments.for_part(part)
		var own: Array = styles + (Registry.field(SongParts.PATTERNS, pattern, "styles", []) as Array)
		inst = String(Roll.pick_weighted(rows, style_weights(rows, Instruments.ROWS, own), pseed, "instrument")) \
			if not rows.is_empty() else String(row.get("instrument", ""))
	return {"pattern": pattern, "instrument": inst}


## The parts a song starts with, where the block names none: what the reference was heard to have (its `parts`), the
## voice too where the note has words; without a reference, a small band.
static func default_parts(ref: Dictionary, has_words: bool) -> Array:
	var out: Array = []
	if ref.get("parts") is Array:
		for k: Variant in ref["parts"]:
			if SongParts.PARTS.has(String(k)) and String(k) != "vocal":
				out.append(String(k))
	else:
		out = ["drums", "bass", "keys", "pad"]
	if has_words:
		out.append("vocal")
	return out


# --- the form -------------------------------------------------------------------------------------

## The song's sections in order: `[{kind, label, bar, bars, parts, lines: [{line, bar, bars}]}]` - laid on [param ref]'s
## bars where it is handed, else drawn from [param seed]: an intro, the words' sections in order, each kind's lines
## paced for [param tempo] (as many bars a line as keep it under SUNG_MOST syllables a second, now and then one more),
## breaks after a chorus, an outro. THE INSTRUMENTAL SECTIONS THE WORDS WRITE (an intro, a break, an ending: [Lyrics]
## `before`/`after`) stand where they are written, at their bars, and none of a kind written is drawn. Over a reference's
## form its own bars between the sung sections are the instrumentals - one the words write there names them (its kind and
## label, the reference's bars) - and what the words write after the last sung section ends the song in place of the
## reference's last bars, each at its own bars, past the reference's end where it runs on ([method _harmony] goes on there).
static func _form(block: Dictionary, ref: Dictionary, lyrics: Array, tempo: float, seed: int) -> Array:
	var lines_of: Array = []  # each lyric section's lines
	for s: Variant in lyrics:
		lines_of.append(s["lines"])
	if not ref.is_empty() and int(ref.get("bars", 0)) > 0:
		var total := int(ref["bars"])
		var sung: Array = ref.get("sung", [])
		var fixed: Dictionary = block.get("place", {}) if block.get("place", {}) is Dictionary else {}
		var placed := _place_sections(lyrics, sung, total, float(ref.get("beat", 0.6)), fixed) if not lyrics.is_empty() else []
		var out: Array = []
		var at := 0
		for i in placed.size():
			var p: Dictionary = placed[i]
			var s: Dictionary = lyrics[i]
			if int(p["bar"]) > at:
				var gap := _section(("intro" if out.is_empty() else "break"), at, int(p["bar"]) - at)
				var named: Array = s.get("before", [])
				if not named.is_empty():
					gap = _section(String((named[0] as Dictionary)["kind"]), at, int(p["bar"]) - at,
						String((named[0] as Dictionary)["label"]))
				out.append(gap)
			var sec := _section(String(s["kind"]), int(p["bar"]), int(p["bars"]), String(s["label"]))
			var lines: Array = []
			for k in (s["lines"] as Array).size():
				lines.append({"line": s["lines"][k], "bar": int(p["bar"]) + k * int(p["per"]), "bars": int(p["per"])})
			sec["lines"] = lines
			sec["lyric"] = i
			sec["pinned"] = fixed.has(str(i))
			out.append(sec)
			at = int(p["bar"]) + int(p["bars"])
		var ending: Array = (lyrics.back() as Dictionary).get("after", []) if not lyrics.is_empty() and not placed.is_empty() \
			else []
		for x: Variant in ending:
			out.append(_section(String(x["kind"]), at, int(x["bars"]), String(x["label"])))
			at += int(x["bars"])
		if ending.is_empty() and at < total:
			out.append(_section("outro" if not out.is_empty() else "verse", at, total - at))
		return out
	# drawn: an intro, the words' sections in order (a break after a chorus that has more after it), an outro
	var rng := _rng(seed, "form")
	var intro: int = [2, 4, 4, 8][rng.randi_range(0, 3)]
	var gap: int = [0, 2, 4, 4, 8][rng.randi_range(0, 4)]
	var outro: int = [2, 4, 8][rng.randi_range(0, 2)]
	var bar_s := METER * 60.0 / maxf(tempo, 40.0)
	var written := {}  # the kinds of instrumental section the words write
	for s: Dictionary in lyrics:
		for x: Variant in (s.get("before", []) as Array) + (s.get("after", []) as Array):
			written[String(x["kind"])] = true
	var out2: Array = []
	var bar := 0
	if not written.has("intro"):
		out2.append(_section("intro", 0, intro))
		bar = intro
	if lyrics.is_empty():
		for kind: Variant in ["verse", "chorus", "break", "verse", "chorus"]:
			out2.append(_section(kind, bar, 8))
			bar += 8
	var pace := {}  # each kind of section's bars a line
	for i in lyrics.size():
		var s: Dictionary = lyrics[i]
		for x: Variant in s.get("before", []):
			out2.append(_section(String(x["kind"]), bar, int(x["bars"]), String(x["label"])))
			bar += int(x["bars"])
		var kind := String(s["kind"])
		if not pace.has(kind):
			var most := 1
			for l: Variant in s["lines"]:
				most = maxi(most, Lyrics.syllables_of(l))
			var per := clampi(ceili(most / (SUNG_MOST * bar_s)), 1, 4)
			if per < 4 and most / ((per + 1) * bar_s) >= SUNG_RATE * 0.6 and _rng(seed, "pace:" + kind).randf() < 0.3:
				per += 1
			pace[kind] = per
		var per2: int = pace[kind]
		var sec := _section(kind, bar, (s["lines"] as Array).size() * per2, String(s["label"]))
		var lines: Array = []
		for k in (s["lines"] as Array).size():
			lines.append({"line": s["lines"][k], "bar": bar + k * per2, "bars": per2})
		sec["lines"] = lines
		sec["lyric"] = i
		out2.append(sec)
		bar += int(sec["bars"])
		if kind == "chorus" and i + 1 < lyrics.size() and gap > 0 and not written.has("break"):
			out2.append(_section("break", bar, gap))
			bar += gap
		for x: Variant in s.get("after", []):
			out2.append(_section(String(x["kind"]), bar, int(x["bars"]), String(x["label"])))
			bar += int(x["bars"])
	if not written.has("outro"):
		out2.append(_section("outro", bar, outro))
	return out2


## WHO PLAYS WHERE, AS SET: each section of [param form] given its key ([method section_keys]), and a part whose
## settings name the sections it is used in (`sections`) playing in those and no others - over what the line-ups and the
## roll gave. (A voice's sections are its own, [method voice_sections].)
static func _used_in(form: Array, parts_cfg: Dictionary) -> void:
	var keys := section_keys(form)
	for i in form.size():
		form[i]["key"] = keys[i]
	for k: Variant in parts_cfg:
		if SongParts.is_voice(String(k)) or not (parts_cfg[k] is Dictionary) \
			or not ((parts_cfg[k] as Dictionary).get("sections") is Array):
			continue
		var used: Array = (parts_cfg[k]["sections"] as Array).map(func(x: Variant) -> Variant: return int(x) if typeof(x) in [TYPE_INT, TYPE_FLOAT] else String(x))
		for s: Variant in form:
			var parts: Array = s["parts"]
			if used.has(s["key"]):
				if not parts.has(k):
					parts.append(k)
			else:
				parts.erase(k)


## Each section of [param form] named as a part's `sections` names it: a section of the words by its index, another by
## its kind - `intro` and `outro`, and the rest numbered among their kind ("break 2").
static func section_keys(form: Array) -> Array:
	var out: Array = []
	var seen := {}
	for s: Dictionary in form:
		if int(s.get("lyric", -1)) >= 0:
			out.append(int(s["lyric"]))
			continue
		var kind := String(s["kind"])
		seen[kind] = int(seen.get(kind, 0)) + 1
		out.append(kind if kind in ["intro", "outro"] and int(seen[kind]) == 1 else "%s %d" % [kind, int(seen[kind])])
	return out


## WHO PLAYS WHERE, drawn: each kind of section's usual line-up ([constant SongParts.SECTIONS]) with each of the band's
## parts stepping out of it, or into it, by the chance ARRANGE - the same for every section of a kind - and never a
## section the band has left entirely.
static func _arrange(form: Array, band: Array, seed: int) -> void:
	var lineups := {}
	for s: Variant in form:
		var kind := String(s["kind"])
		if not lineups.has(kind):
			var parts: Array = (s["parts"] as Array).duplicate()
			for k: Variant in SongParts.PARTS:
				if SongParts.is_voice(k) or Roll.unit(seed, "arrange:%s:%s" % [kind, k]) >= ARRANGE:
					continue
				if parts.has(k):
					parts.erase(k)
				else:
					parts.append(k)
			if not band.is_empty() and not parts.any(func(k: String) -> bool: return band.has(k)):
				parts.append(Roll.pick(band, seed, "arrange:" + kind))
			lineups[kind] = parts
		s["parts"] = (lineups[kind] as Array).duplicate()


static func _section(kind: String, bar: int, bars: int, label := "") -> Dictionary:
	var k := kind if SongParts.SECTIONS.has(kind) else "verse"
	return {"kind": k, "label": label if not label.is_empty() else Registry.label(SongParts.SECTIONS, k), "bar": bar,
		"bars": bars, "parts": (Registry.field(SongParts.SECTIONS, k, "parts", []) as Array).duplicate(), "lines": []}


## EACH SECTION OF THE WORDS ON THE BARS THE REFERENCE SINGS: `[{bar, bars, per}]` a section, in order - its first bar
## and a line every `per` (1 or 2) bars - the placing that covers the most sung bars and the fewest unsung ones
## (a dynamic program over the sections and the bars), each section's lines at a pace words are sung at: a line laid
## over twice the bars it needs is charged for how far its syllables a second fall from SUNG_RATE. A section the author
## pinned ([param fixed]: its index -> its first bar, the block's `place`) starts there and nowhere else.
static func _place_sections(lyrics: Array, sung: Array, total: int, beat: float, fixed := {}) -> Array:
	var n := lyrics.size()
	var gain: Array = []  # gain[b] = how much bar b wants to be sung
	for b in total:
		gain.append((float(sung[b]) if b < sung.size() else 0.0) - SUNG * 1.5)
	var prefix: Array = [0.0]
	for b in total:
		prefix.append(float(prefix[b]) + float(gain[b]))
	# best[i][b]: the best score with the first i sections placed and ending at or before bar b
	var NEG := -1.0e9
	var best: Array = []
	var choice: Array = []
	for i in n + 1:
		var row: Array = []
		var ch: Array = []
		for b in total + 1:
			row.append(0.0 if i == 0 else NEG)
			ch.append(null)
		best.append(row)
		choice.append(ch)
	for i in range(1, n + 1):
		var count := (lyrics[i - 1]["lines"] as Array).size()
		var syllables := 0
		for l: Variant in lyrics[i - 1]["lines"]:
			syllables += Lyrics.syllables_of(l)
		var pace := {}  # what each `per` is charged for its pace
		for per: int in [1, 2]:
			var rate := float(syllables) / maxf(count * per * METER * beat, 0.01)
			pace[per] = PACE_COST * count * absf(log(rate / SUNG_RATE) / log(2.0))
		for b in range(1, total + 1):
			best[i][b] = best[i][b - 1]
			choice[i][b] = choice[i][b - 1]
			for per: int in [1, 2]:
				var span: int = count * per
				var s: int = b - span
				if s < 0 or float(best[i - 1][s]) <= NEG / 2:
					continue
				if fixed.has(str(i - 1)) and int(fixed[str(i - 1)]) != s:
					continue
				var v := float(best[i - 1][s]) + float(prefix[b]) - float(prefix[s]) - float(pace[per])
				if v > float(best[i][b]):
					best[i][b] = v
					choice[i][b] = {"bar": s, "bars": span, "per": per, "end": b}
	var out: Array = []
	var b := total
	for i in range(n, 0, -1):
		var c: Variant = choice[i][b]
		if c == null:
			return []
		out.push_front(c)
		b = int((c as Dictionary)["bar"])
	return out


# --- the harmony ----------------------------------------------------------------------------------

## The chords, each where it begins: `[{bar, beat, root, quality}]` - the reference's, or each kind of section's
## progression among those written for the key's mode, those sharing one of the song's [param styles] favored.
static func _harmony(block: Dictionary, ref: Dictionary, form: Array, key: Dictionary, seed: int, shift := 0,
		styles: Array = []) -> Array:
	var out: Array = []
	if not ref.is_empty() and String(block.get("harmony", "reference")) == "reference" \
		and not (ref.get("chords", []) as Array).is_empty():
		for c: Variant in ref["chords"]:
			out.append({"bar": int(c["bar"]), "beat": int(c["beat"]), "root": posmod(int(c["root"]) + shift, 12),
				"quality": String(c["quality"])})
		var end := 0
		for sec: Variant in form:
			end = maxi(end, int(sec["bar"]) + int(sec["bars"]))
		out.append_array(_beyond(out, int(ref.get("bars", 0)), end, key))
		return out
	var picks := {}  # each kind of section's progression, and its chords' length in beats
	var lengths := {}
	for s: Variant in form:
		var kind := String(s["kind"])
		if not picks.has(kind):
			var keys: Array = SongParts.progressions_for(String(key["scale"]))
			if keys.is_empty():
				keys = SongParts.PROGRESSIONS.keys()
			picks[kind] = Roll.pick_weighted(keys, style_weights(keys, SongParts.PROGRESSIONS, styles), seed, "harmony:" + kind)
			# a chord a bar mostly; now and then two bars a chord, or two chords a bar (a two-chord sway twice as long)
			var u := _rng(seed, "rhythm:" + kind).randf()
			var bars_a_chord := 1.0 if u < 0.55 else (2.0 if u < 0.8 else 0.5)
			if (SongParts.PROGRESSIONS[picks[kind]]["degrees"] as Array).size() <= 2:
				bars_a_chord *= 2.0
			var fixed := float(Registry.field(SongParts.PROGRESSIONS, String(picks[kind]), "bars", 0.0))
			lengths[kind] = int((fixed if fixed > 0.0 else bars_a_chord) * METER)
		var prog: Dictionary = SongParts.PROGRESSIONS[picks[kind]]
		var degrees: Array = prog["degrees"]
		var span: int = lengths[kind]
		var c := 0
		while c * span < int(s["bars"]) * METER:
			var at := c * span
			var d := int(degrees[c % degrees.size()])
			var ch := MusicTheory.diatonic(int(key["tonic"]), String(key["scale"]), d,
				bool(prog.get("sevenths", false)) or kind in ["verse", "bridge"])
			if prog.has("quality"):
				ch["quality"] = String(prog["quality"])
			out.append({"bar": int(s["bar"]) + at / METER, "beat": at % METER, "root": int(ch["root"]),
				"quality": String(ch["quality"])})
			c += 1
	return out


## The chords past a reference's end ([param total] bars, its [param chords]) to bar [param end], where the words' ending runs on:
## its last BEYOND_LOOP bars' chords round again, the last bar the key's home chord. [] where nothing runs past it.
static func _beyond(chords: Array, total: int, end: int, key: Dictionary) -> Array:
	var out: Array = []
	if total <= 0 or end <= total:
		return out
	var loop := mini(BEYOND_LOOP, total)
	var tail: Array = chords.filter(func(c: Dictionary) -> bool: return int(c["bar"]) >= total - loop and int(c["bar"]) < total)
	if tail.is_empty():
		var held: Array = chords.filter(func(c: Dictionary) -> bool: return int(c["bar"]) < total)
		if not held.is_empty():
			tail = [held.back()]
			tail[0] = (tail[0] as Dictionary).duplicate()
			tail[0]["bar"] = total - loop
			tail[0]["beat"] = 0
	var from := total
	while from < end - 1 and not tail.is_empty():
		for c: Variant in tail:
			var bar := from + int(c["bar"]) - (total - loop)
			if bar < end - 1:
				out.append({"bar": bar, "beat": int(c["beat"]), "root": int(c["root"]), "quality": String(c["quality"])})
		from += loop
	var home := MusicTheory.diatonic(int(key["tonic"]), String(key["scale"]), 0, false)
	out.append({"bar": end - 1, "beat": 0, "root": int(home["root"]), "quality": String(home["quality"])})
	return out


## The chord sounding on every beat: [{root, quality, since (its first beat), until}].
static func _chord_track(chords: Array, bars: int) -> Array:
	var out: Array = []
	var total := bars * METER
	var cur := {"root": 0, "quality": "", "since": 0}
	var k := 0
	var sorted := chords.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["bar"]) * METER + int(a["beat"]) < int(b["bar"]) * METER + int(b["beat"]))
	for i in total:
		while k < sorted.size() and int(sorted[k]["bar"]) * METER + int(sorted[k]["beat"]) <= i:
			cur = {"root": int(sorted[k]["root"]), "quality": String(sorted[k]["quality"]), "since": i}
			k += 1
		out.append(cur)
	# each chord's end, for parts that hold it
	var until := total
	for i in range(total - 1, -1, -1):
		if i + 1 < total and int(out[i + 1]["since"]) != int(out[i]["since"]):
			until = i + 1
		out[i] = (out[i] as Dictionary).merged({"until": until})
	return out


static func _chord_at(ctx: Dictionary, beat: float) -> Dictionary:
	var pb: Array = ctx["per_beat"]
	return pb[clampi(int(floor(beat)), 0, pb.size() - 1)] if not pb.is_empty() \
		else {"root": 0, "quality": "", "since": 0, "until": 1}


## The sections a part of kind [param part] plays in, as [bar, bars]: the part being made's own (`part` in [param ctx], a copy's
## key where it is one).
static func _playing(part: String, ctx: Dictionary) -> Array:
	var out: Array = []
	var key := String(ctx.get("part", part))
	if SongParts.kind_of(key) != part:
		key = part
	for s: Variant in ctx["form"]:
		var parts: Array = s["parts"]
		# without a voice, the lead sings the voice's sections
		if parts.has(key) or (key == "lead" and not bool(ctx["has_vocal"]) and parts.has("vocal")):
			out.append(s)
	return out


# --- the parts ------------------------------------------------------------------------------------

## A part's notes, in beats from the first bar: [{t, len, midi | hit, vel}].
static func _part_notes(part: String, pattern: String, rng: RandomNumberGenerator, ctx: Dictionary, kick: Array) -> Array:
	match part:
		"drums":
			return _drums(pattern, rng, ctx)
		"bass":
			return _bass(pattern, rng, ctx, kick)
		"keys":
			return _keys(pattern, rng, ctx)
		"pad":
			return _pad(pattern, rng, ctx)
		"guitar":
			return _guitar(pattern, rng, ctx)
		"lead":
			match pattern:
				"riff":
					return _riff(rng, ctx)
				"arp_lead":
					return _arp_lead(ctx)
				"flute_song", "flute_echo", "flute_lament":
					return _flute_song(rng, ctx, pattern)
			return _lead(rng, ctx)
		"bells":
			return _bells(rng, ctx)
	return []


static func _drums(pattern: String, rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var ref: Dictionary = ctx["ref"]
	var own := SongParts.drum_steps(pattern if pattern != "reference" else "backbeat")
	var swing := float(Registry.field(SongParts.PATTERNS, pattern, "swing16", 0.5))
	var plain := bool(Registry.field(SongParts.PATTERNS, pattern, "plain", false))
	var rolls := bool(Registry.field(SongParts.PATTERNS, pattern, "rolls", false)) and not plain
	var ghost := 0.0 if plain else 0.25
	var playing := _playing("drums", ctx)
	for si in playing.size():
		var s: Dictionary = playing[si]
		var energy := float(Registry.field(SongParts.SECTIONS, String(s["kind"]), "energy", 0.7))
		for b in range(int(s["bar"]), int(s["bar"]) + int(s["bars"])):
			var steps := own
			if pattern == "reference":
				steps = _ref_drums(ref, b, own)
			var last := b == int(s["bar"]) + int(s["bars"]) - 1 and int(s["bars"]) >= 4 and not plain
			# a hat roll through the second half of one beat, now and then, where the pattern rolls
			var roll_at := rng.randi_range(0, 3) if rolls and energy >= 0.6 and rng.randf() < 0.4 else -1
			for hit: Variant in steps:
				var row: Array = steps[hit]
				for k in row.size():
					var v := float(row[k])
					if v <= 0.0:
						continue
					if last and k >= 8 and hit in ["snare", "kick", "clap"]:
						continue  # the fill takes the bar's second half
					if energy < 0.5 and hit in ["snare", "clap", "open_hat"]:
						continue
					if roll_at >= 0 and hit == "hat" and k >= roll_at * 4 + 2 and k < roll_at * 4 + 4:
						continue
					out.append(_hit(hit, b, k, v * (0.75 + 0.25 * energy), swing, rng))
			if roll_at >= 0:
				var n: int = [6, 8][rng.randi_range(0, 1)]  # triplet thirty-seconds or thirty-seconds
				for i in n:
					out.append({"t": b * METER + roll_at + 0.5 + 0.5 * i / n, "hit": "hat", "vel": 0.45 + 0.4 * i / n})
			if energy >= 0.6 and rng.randf() < ghost:
				out.append(_hit("ghost", b, [6, 10, 14, 15][rng.randi_range(0, 3)], 0.8, swing, rng))
			if last and energy >= 0.6:
				# a fill into the next section: sixteenths down the toms, a snare to finish
				var toms := ["snare", "tom_hi", "tom_hi", "tom_mid", "tom_mid", "tom_lo", "tom_lo", "snare"]
				for k in range(8, 16):
					if k % 2 == 0 or rng.randf() < 0.5:
						out.append(_hit(toms[k - 8], b, k, 0.7 + 0.3 * (k - 8) / 8.0, swing, rng))
		# a crash where a section with energy begins
		if not plain and (energy >= 0.8 or (si > 0 and energy >= 0.6)):
			out.append({"t": float(s["bar"]) * METER, "hit": "crash", "vel": 0.8})
	return out


## A reference's drum pattern for bar [param b]: the pattern of the reference section it falls in, its strong steps
## played ([param fallback] where it has none).
static func _ref_drums(ref: Dictionary, b: int, fallback: Dictionary) -> Dictionary:
	var letter := ""
	for s: Variant in ref.get("sections", []):
		if b >= int(s["bar"]) and b < int(s["bar"]) + int(s["bars"]):
			letter = String(s["letter"])
	var pat: Variant = (ref.get("drums", {}) as Dictionary).get(letter)
	if not (pat is Dictionary):
		return fallback
	var out := {}
	for hit: Variant in pat:
		var row: Array = []
		for v: Variant in pat[hit]:
			row.append(clampf((float(v) - 0.3) / 0.5, 0.0, 1.0) if float(v) >= 0.4 else 0.0)
		out[hit] = row
	return out


static func _hit(hit: String, bar: int, step: int, vel: float, swing: float, rng: RandomNumberGenerator) -> Dictionary:
	var t := float(step)
	if step % 2 == 1:
		t = step - 1 + 2.0 * swing
	return {"t": bar * METER + t / 4.0 + rng.randf_range(-0.008, 0.008), "hit": hit,
		"vel": clampf(vel + rng.randf_range(-0.06, 0.06), 0.05, 1.0)}


static func _bass(pattern: String, rng: RandomNumberGenerator, ctx: Dictionary, kick: Array) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["bass"]["register"]
	var center := (int(reg[0]) + int(reg[1])) / 2 - 4
	var hop := rng.randf_range(0.1, 0.45)
	for s: Variant in _playing("bass", ctx):
		var b0 := int(s["bar"]) * METER
		var b1 := b0 + int(s["bars"]) * METER
		var thin := float(Registry.field(SongParts.SECTIONS, String(s["kind"]), "energy", 0.7)) < 0.5
		var pat := "drone" if thin and pattern != "reference" else pattern
		match pat:
			"reference":
				out.append_array(_ref_bass(ctx, b0 / METER, b1 / METER, center))
			"root_fifth":
				for beat in range(b0, b1, 2):
					var ch := _chord_at(ctx, beat)
					var root := MusicTheory.nearest(int(ch["root"]), center)
					out.append({"t": float(beat), "len": 1.7, "midi": root if (beat / 2) % 2 == 0 else root + 7, "vel": 0.85})
			"follow_kick":
				for t: Variant in kick:
					if t >= b0 and t < b1:
						var ch := _chord_at(ctx, t)
						out.append({"t": t, "len": 0.45, "midi": MusicTheory.nearest(int(ch["root"]), center), "vel": 0.9})
			"walking":
				for beat in range(b0, b1):
					var ch := _chord_at(ctx, beat)
					var root := MusicTheory.nearest(int(ch["root"]), center)
					var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
					var m := root
					match beat % METER:
						1:
							m = MusicTheory.nearest(int(pcs[1 % pcs.size()]), root + 3)
						2:
							m = MusicTheory.nearest(int(pcs[2 % pcs.size()]), root + 7)
						3:
							var nxt := _chord_at(ctx, beat + 1)
							m = MusicTheory.nearest(int(nxt["root"]), root) + (1 if rng.randf() < 0.5 else -1)
					out.append({"t": float(beat), "len": 0.9, "midi": m, "vel": 0.8})
			"octaves":
				for e in range((b1 - b0) * 2):
					var t := b0 + e * 0.5
					var root := MusicTheory.nearest(int(_chord_at(ctx, t)["root"]), center - 3)
					out.append({"t": t, "len": 0.4, "midi": root + (12 if e % 2 == 1 else 0), "vel": 0.9 if e % 2 == 0 else 0.8})
			"offbeat":
				for beat in range(b0, b1):
					var t := beat + 0.5
					out.append({"t": t, "len": 0.4, "midi": MusicTheory.nearest(int(_chord_at(ctx, t)["root"]), center),
						"vel": 0.9})
			"boogie":
				for e in range((b1 - b0) * 2):
					var t := b0 + e * 0.5
					var ch := _chord_at(ctx, t)
					var root := MusicTheory.nearest(int(ch["root"]), center - 3)
					var third := 3 if String(ch["quality"]) in ["m", "m7", "dim"] else 4
					var up := [0, third, 7, 9, 10, 9, 7, third]
					var i := int(roundf((t - float(ch["since"])) * 2.0)) % 8
					out.append({"t": t, "len": 0.42, "midi": root + int(up[i]), "vel": 0.9 if e % 2 == 0 else 0.75})
			"gallop":
				for beat in range(b0, b1):
					var root := MusicTheory.nearest(int(_chord_at(ctx, beat)["root"]), center - 3)
					for g: Variant in [[0.0, 0.45, 0.95], [0.5, 0.2, 0.75], [0.75, 0.2, 0.75]]:
						out.append({"t": beat + float(g[0]), "len": float(g[1]), "midi": root, "vel": float(g[2])})
			"slap":
				# [sixteenth, interval over the root, velocity]
				var licks := [[0, 0, 0.95], [3, 0, 0.7], [4, 12, 0.85], [7, 0, 0.75], [10, 12, 0.85], [11, 7, 0.7], [14, 0, 0.8]]
				for bar in range(b0 / METER, b1 / METER):
					for l: Variant in licks:
						var t := bar * METER + int(l[0]) / 4.0
						var root := MusicTheory.nearest(int(_chord_at(ctx, t)["root"]), center - 3)
						out.append({"t": t, "len": 0.2, "midi": root + int(l[1]), "vel": float(l[2])})
			"glide":
				var hits: Array = kick.filter(func(t: float) -> bool: return t >= b0 and t < b1)
				if hits.is_empty():
					for beat in range(b0, b1, 2):
						hits.append(float(beat))
				for i in hits.size():
					var t := float(hits[i])
					var nxt := float(hits[i + 1]) if i + 1 < hits.size() else float(b1)
					var root := MusicTheory.nearest(int(_chord_at(ctx, t)["root"]), center - 5)
					var up := i % 4 == 3 and rng.randf() < 0.35
					out.append({"t": t, "len": maxf(nxt - t - 0.05, 0.3), "midi": root + (12 if up else 0), "vel": 0.95})
			"rolling":
				for step in range((b1 - b0) * 4):
					var t := b0 + step / 4.0
					var root := MusicTheory.nearest(int(_chord_at(ctx, t)["root"]), center - 3)
					out.append({"t": t, "len": 0.2, "midi": root, "vel": 0.95 if step % 4 == 0 else 0.65})
			"drone":
				var beat := b0
				while beat < b1:
					var ch := _chord_at(ctx, beat)
					var until := mini(int(ch["until"]), b1)
					out.append({"t": float(beat), "len": maxf(until - beat - 0.1, 0.5),
						"midi": MusicTheory.nearest(int(ch["root"]), center), "vel": 0.75})
					beat = maxi(until, beat + 1)
			_:  # root eighths
				for e in range((b1 - b0) * 2):
					var t := b0 + e * 0.5
					var ch := _chord_at(ctx, t)
					var root := MusicTheory.nearest(int(ch["root"]), center)
					var up := e % 8 == 7 and rng.randf() < hop * 2.0
					out.append({"t": t, "len": 0.42, "midi": root + (12 if up else 0), "vel": 0.9 if e % 2 == 0 else 0.75})
	return out


## THE REFERENCE'S BASS LINE, bars [param a]..[param b]: a note where its low band starts one (or its pitch changes), held
## to the next, each in the register nearest [param center], moved with the song's key.
static func _ref_bass(ctx: Dictionary, a: int, b: int, center: int) -> Array:
	var out: Array = []
	var line: Dictionary = (ctx["ref"] as Dictionary).get("bass", {})
	var shift := int(ctx.get("shift", 0))
	var cur: Dictionary = {}
	for bar in range(a, b):
		var v: Variant = line.get(str(bar))
		for k in 8:
			var pc := int((v as Dictionary)["pitch"][k]) if v is Dictionary else -1
			var on := float((v as Dictionary)["onset"][k]) if v is Dictionary else 0.0
			var t := bar * METER + k * 0.5
			if pc < 0:
				if not cur.is_empty():
					out.append(cur)
					cur = {}
				continue
			var m := MusicTheory.nearest(posmod(pc + shift, 12), center)
			if cur.is_empty() or int(cur["midi"]) != m or on >= BASS_ONSET:
				if not cur.is_empty():
					out.append(cur)
				cur = {"t": t, "len": 0.45, "midi": m, "vel": 0.7 + 0.3 * clampf(on, 0.0, 1.0)}
			else:
				cur["len"] = t + 0.45 - float(cur["t"])
	if not cur.is_empty():
		out.append(cur)
	return out


static func _voicing(ctx: Dictionary, beat: float, prev: Array, count: int, reg: Array) -> Array:
	var ch := _chord_at(ctx, beat)
	return MusicTheory.voice_lead(prev, MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"])), count,
		int(reg[0]) + 3, int(reg[1]) - 3)


static func _keys(pattern: String, rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["keys"]["register"]
	var prev: Array = []
	var euclid := MusicTheory.euclid([3, 5, 5, 7][rng.randi_range(0, 3)], 16, rng.randi_range(0, 3))
	for s: Variant in _playing("keys", ctx):
		var b0 := int(s["bar"]) * METER
		var b1 := b0 + int(s["bars"]) * METER
		var energy := float(Registry.field(SongParts.SECTIONS, String(s["kind"]), "energy", 0.7))
		var pat := "block" if energy < 0.5 else pattern
		for step in range((b1 - b0) * 4):
			var t := b0 + step / 4.0
			var on := false
			var length := 0.3
			match pat:
				"block":
					on = step == 0 or int(_chord_at(ctx, t)["since"]) == int(floor(t)) and step % 4 == 0
					length = maxf(float(_chord_at(ctx, t)["until"]) - t - 0.1, 0.5)
				"syncopated":
					on = bool(euclid[step % 16])
					length = 0.4
				"arpeggio":
					var v := _voicing(ctx, t, prev, 3, reg)
					prev = v
					var up := [0, 1, 2, 1]
					out.append({"t": t, "len": 0.3, "midi": int(v[up[step % 4]]) + (12 if (step / 4) % 2 == 1 else 0),
						"vel": 0.65})
					continue
				"pounding":
					on = step % 4 == 0
					length = 0.8
				"anthem":
					on = step % 8 in [0, 3, 6]
					length = 0.35
				"comp":
					on = step % 16 in [6, 14] or (step % 16 == 0 and rng.randf() < 0.3)
					length = 0.3
				"broken":
					if step % 2 == 1:
						continue
					var v := _voicing(ctx, t, prev, 3, reg)
					prev = v
					var ch := _chord_at(ctx, t)
					if step % 4 == 0 and int(ch["since"]) == int(floor(t)):
						out.append({"t": t, "len": maxf(float(ch["until"]) - t - 0.1, 0.5),
							"midi": MusicTheory.nearest(int(ch["root"]), int(reg[0]) - 6), "vel": 0.7})
					out.append({"t": t, "len": 0.9, "midi": int(v[[0, 1, 2, 1][(step / 2) % 4]]), "vel": 0.6})
					continue
				_:  # offbeat stabs
					on = step % 4 == 2
			if on:
				prev = _voicing(ctx, t, prev, 3, reg)
				for m: Variant in prev:
					out.append({"t": t, "len": length, "midi": int(m), "vel": 0.7 * (0.7 + 0.3 * energy)})
	return out


static func _pad(pattern: String, rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["pad"]["register"]
	var prev: Array = []
	# gated: the chord on the sixteenths of an even spread drawn from the seed, where the section has the energy
	var gate := MusicTheory.euclid([5, 7, 9, 11][rng.randi_range(0, 3)], 16, rng.randi_range(0, 3)) if pattern == "gated" else []
	if pattern == "open_drone":
		return _open_drone(rng, ctx)
	for s: Variant in _playing("pad", ctx):
		if not gate.is_empty() and float(Registry.field(SongParts.SECTIONS, String(s["kind"]), "energy", 0.7)) >= 0.5:
			for step in range(int(s["bars"]) * 16):
				if not bool(gate[step % 16]):
					continue
				var t := int(s["bar"]) * METER + step / 4.0
				prev = _voicing(ctx, t, prev, 4, reg)
				for m: Variant in prev:
					out.append({"t": t, "len": 0.2, "midi": int(m), "vel": 0.6})
			continue
		var beat := int(s["bar"]) * METER
		var b1 := beat + int(s["bars"]) * METER
		while beat < b1:
			var ch := _chord_at(ctx, beat)
			var until := mini(int(ch["until"]), b1)
			prev = _voicing(ctx, beat, prev, 4, reg)
			for m: Variant in prev:
				out.append({"t": float(beat), "len": maxf(until - beat - 0.05, 0.5), "midi": int(m), "vel": 0.55 + rng.randf()
					* 0.1})
			beat = maxi(until, beat + 1)
	return out


## THE DRONE: the key's root near DRONE_ROOT and the fifth above it, each held DRONE_BREATH bars and breathed again a moment,
## the fifth a bar behind the root so the two never breathe together.
static func _open_drone(rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var root := MusicTheory.nearest(int((ctx["key"] as Dictionary)["tonic"]), DRONE_ROOT)
	var breath := DRONE_BREATH * METER
	var gap := DRONE_GAP / float(ctx["beat"])
	for s: Variant in _playing("pad", ctx):
		var b0 := float(int(s["bar"]) * METER)
		var b1 := b0 + int(s["bars"]) * METER
		for voice: Variant in [[0, 0.0], [7, float(METER)]]:
			var at := b0 + float(voice[1])
			while at < b1 - 1.0:
				var held := minf(breath, b1 - at) - gap
				if held > 1.0:
					out.append({"t": at, "len": held, "midi": root + int(voice[0]),
						"vel": (0.62 if int(voice[0]) == 0 else 0.5) + rng.randf() * 0.06})
				at += breath
	return out


static func _guitar(pattern: String, rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["guitar"]["register"]
	var strum := String((Registry.field(SongParts.PATTERNS, "strum", "steps", {}) as Dictionary).get("strum", "x.x.x.x.x.x.x.x."))
	for s: Variant in _playing("guitar", ctx):
		var b0 := int(s["bar"]) * METER
		var b1 := b0 + int(s["bars"]) * METER
		for step in range((b1 - b0) * 4):
			var t := b0 + step / 4.0
			var ch := _chord_at(ctx, t)
			var root := MusicTheory.nearest(int(ch["root"]), int(reg[0]) + 6)
			var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
			match pattern:
				"strum":
					if strum[step % 16] != "x":
						continue
					var v := MusicTheory.voice_lead([], pcs, 5, root, int(reg[1]))
					for i in v.size():
						out.append({"t": t + i * 0.012 / 0.6, "len": 0.45, "midi": int(v[i]), "vel": 0.6 + rng.randf() * 0.2})
				"palm_mute":
					var accent := step % 4 == 0
					for m: Variant in [root, root + 7]:
						out.append({"t": t, "len": 0.2 if accent else 0.12, "midi": m, "vel": 0.85 if accent else 0.6})
				"power_held":
					if step % 4 == 0 and (int(ch["since"]) == int(floor(t)) or step % 16 == 0):
						var bar_end := b0 + (step / 16 + 1) * METER
						for m: Variant in [root, root + 7, root + 12]:
							out.append({"t": t, "len": maxf(minf(float(ch["until"]), float(bar_end)) - t - 0.05, 0.4), "midi": m,
								"vel": 0.9})
				"shuffle_riff":
					if step % 2 == 1:
						continue
					var e := step / 2
					var top := 7 if e % 4 < 2 else 9
					if e % 8 == 7 and rng.randf() < 0.4:
						top = 10
					for m: Variant in [root, root + top]:
						out.append({"t": t, "len": 0.4, "midi": m, "vel": 0.85 if e % 2 == 0 else 0.7})
				"scratch":
					if step % 16 in [3, 6, 11, 14]:
						for m: Variant in MusicTheory.voice_lead([], pcs, 3, root + 12, int(reg[1]) + 6):
							out.append({"t": t, "len": 0.14, "midi": int(m), "vel": 0.8})
					elif rng.randf() < 0.7:
						out.append({"t": t, "len": 0.04, "midi": root + 12, "vel": 0.3})
				"picked":
					if step % 2 == 1:
						continue
					var v := MusicTheory.voice_lead([], pcs, 4, root, int(reg[1]) + 5)
					var order := [0, 2, 1, 3, 2, 1, 3, 2]
					out.append({"t": t, "len": 1.2, "midi": int(v[int(order[(step / 2) % 8]) % v.size()]), "vel": 0.65
						+ rng.randf() * 0.1})
				"skank":
					if step % 4 != 2:
						continue
					var v := MusicTheory.voice_lead([], pcs, 3, root + 12, int(reg[1]) + 6)
					for i in v.size():
						out.append({"t": t + i * 0.008, "len": 0.15, "midi": int(v[i]), "vel": 0.75})
				_:  # power eighths
					if step % 2 == 0:
						for m: Variant in [root, root + 7, root + 12]:
							out.append({"t": t, "len": 0.38, "midi": m, "vel": 0.85 if step % 8 == 0 else 0.7})
	return out


## THE LEAD'S MOTIF: two bars of rhythm and contour drawn from the seed, played on each chord's tones, repeated and
## varied - moved with the harmony, its answer ending lower.
static func _lead(rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["lead"]["register"]
	var center := (int(reg[0]) + int(reg[1])) / 2 - 3
	var key: Dictionary = ctx["key"]
	var scale := MusicTheory.scale_of(int(key["tonic"]), String(key["scale"]))
	var cells := [[0.0, 1.0], [0.0, 0.5, 1.0], [0.0, 1.5], [0.0, 0.5, 0.75], [0.0, 2.0]]
	var rhythm: Array = []  # beats within two bars
	var at := 0.0
	while at < 7.0:
		var c: Array = cells[rng.randi_range(0, cells.size() - 1)]
		var span := float(c[c.size() - 1])
		for x: Variant in c.slice(0, c.size() - 1):
			rhythm.append(at + float(x))
		at += maxf(span, 1.0)
	var contour: Array = []
	for i in rhythm.size():
		contour.append(rng.randi_range(-2, 3))
	for s: Variant in _playing("lead", ctx):
		var b0 := int(s["bar"]) * METER
		var b1 := b0 + int(s["bars"]) * METER
		var phrase := 0
		for p0 in range(b0, b1, 8):
			for i in rhythm.size():
				var t := p0 + float(rhythm[i])
				if t >= b1:
					break
				var ch := _chord_at(ctx, t)
				var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
				var target := center + int(contour[i]) * 2 - (3 if phrase % 2 == 1 and i == rhythm.size() - 1 else 0)
				var strong := fmod(float(rhythm[i]), 1.0) < 0.01
				var pc := int(pcs[i % pcs.size()]) if strong else int(scale[(i * 2 + phrase) % scale.size()])
				var nxt := float(rhythm[i + 1]) if i + 1 < rhythm.size() else 8.0
				out.append({"t": t, "len": maxf(nxt - float(rhythm[i]) - 0.1, 0.25), "midi": MusicTheory.nearest(pc, target),
					"vel": 0.75})
			phrase += 1
	return out


## THE LEAD'S RIFF: one bar on the key's five notes (its minor pentatonic where the key is minor, its major one where it
## is major), the rhythm an even spread and the steps drawn from the seed, moved with each bar's chord root and
## repeated, every fourth bar's end left open.
static func _riff(rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["lead"]["register"]
	var key: Dictionary = ctx["key"]
	var minor := String(key["scale"]) in MINOR_MODES
	var five: Array = [0, 3, 5, 7, 10] if minor else [0, 2, 4, 7, 9]
	var hits := MusicTheory.euclid([5, 6, 7][rng.randi_range(0, 2)], 16, rng.randi_range(0, 2))
	var line: Array = []  # a step of the five a sixteenth, -99 for none
	var at := 0
	for i in 16:
		if bool(hits[i]):
			at = clampi(at + rng.randi_range(-2, 2), -2, 6)
			line.append(at)
		else:
			line.append(-99)
	var home := MusicTheory.nearest(int(key["tonic"]), float(int(reg[0]) + 2))
	for s: Variant in _playing("lead", ctx):
		for bar in range(int(s["bar"]), int(s["bar"]) + int(s["bars"])):
			var ch := _chord_at(ctx, bar * METER)
			var shift := posmod(int(ch["root"]) - int(key["tonic"]) + 6, 12) - 6
			var open := (bar - int(s["bar"])) % 4 == 3
			for i in 16:
				if int(line[i]) == -99 or (open and i >= 12):
					continue
				var st := int(line[i])
				var nxt := i + 1
				while nxt < 16 and int(line[nxt]) == -99:
					nxt += 1
				out.append({"t": bar * METER + i / 4.0, "len": minf((nxt - i) / 4.0 - 0.05, 0.75),
					"midi": home + shift + int(five[posmod(st, 5)]) + 12 * floori(st / 5.0), "vel": 0.8 if i % 4 == 0 else 0.68})
	return out


## THE FLUTE SONG: phrases a breath long, out of time, on the key's five notes (its minor pentatonic where the key is
## minor, its major one where it is not) from the root near FLUTE_ROOT up past the octave, as the plains flute is tuned.
## A phrase is a call (a cascade of grace notes down onto a long note, trilled now and then, a flick onto the note below), a
## walk (steps down, each flicked from above or tongued twice) or a rise (a slide up onto a trilled note, a cascade back
## down). THE PHRASES RUN ACROSS THE SECTIONS the flute plays in one after another, out of time with them: a phrase begun
## in a new section opens its arc - every other one with the song's own call, drawn once so it comes back - and each
## phrase of an arc sits lower than the last; a section's last phrase walks home, to the fifth (or, kept low, the third
## step) or the root in turn, and a longer rest follows (FLUTE_HOME_REST). Where the flute stops, its last phrase leaves
## time for the walk home (FLUTE_HOME), to the root held long in the song's last section, its last note cut at the end
## rather than left out. Every note but a phrase's first and a repeated one is slurred (`slur`: the fingers alone); a
## slide names its `glide`.
##
## THE MANNER is pattern [param pattern]'s row ([constant SongParts.PATTERNS]): its `top` (the highest step a phrase dwells
## on), `hold` (how long its long notes are, against the song's), `flicks` (how often it ornaments, against the song's: a
## walk without a flick slides into its step) and `echo` (each phrase answered by itself again, softer, as often as not a
## step lower).
static func _flute_song(rng: RandomNumberGenerator, ctx: Dictionary, pattern: String) -> Array:
	var out: Array = []
	var beat_s := float(ctx["beat"])
	var key: Dictionary = ctx["key"]
	var tune := {"root": MusicTheory.nearest(int(key["tonic"]), FLUTE_ROOT), "beat": beat_s,
		"five": [0, 3, 5, 7, 10] if String(key["scale"]) in MINOR_MODES else [0, 2, 4, 7, 9]}
	var m := {"top": int(Registry.field(SongParts.PATTERNS, pattern, "top", FLUTE_TOP)),
		"hold": float(Registry.field(SongParts.PATTERNS, pattern, "hold", 1.0)),
		"flicks": float(Registry.field(SongParts.PATTERNS, pattern, "flicks", 1.0)),
		"echo": bool(Registry.field(SongParts.PATTERNS, pattern, "echo", false))}
	var top := int(m["top"])
	var middle := mini(3, top - 2)
	var theme := _flute_call(rng, top, m)
	var playing := _playing("lead", ctx)
	# the sections one after another, as spans: [first section, last section]
	var spans: Array = []
	for si in playing.size():
		if not spans.is_empty() and _bar_end(playing[spans.back()[1]]) == int(playing[si]["bar"]):
			spans.back()[1] = si
		else:
			spans.append([si, si])
	for span: Variant in spans:
		var end := float(_bar_end(playing[span[1]]) * METER)
		var at := float(int(playing[span[0]]["bar"]) * METER) + rng.randf_range(0.3, 1.5) / beat_s
		var arc := -1
		var phrase := 0
		var high := top
		while (end - at) * beat_s >= FLUTE_LEAST:
			var si := int(span[0])
			while si < int(span[1]) and at >= float(_bar_end(playing[si]) * METER):
				si += 1
			if si != arc:
				arc = si
				phrase = 0
				high = top - (si % 2)
			var peak := clampi(high - phrase + rng.randi_range(-1, 0), mini(3, top - 1), top)
			var made: Array
			if phrase == 0 and si % 2 == 0:
				made = theme.map(func(n: Array) -> Array: return n.duplicate())
			elif phrase == 0:
				made = _flute_call(rng, high, m)
			else:
				var kind := rng.randf()
				made = _flute_walk(rng, peak, maxi(peak - rng.randi_range(2, 3), 1), false, m) if kind < 0.5 \
					else (_flute_call(rng, peak, m) if kind < 0.85 else _flute_rise(rng, peak, m))
			var need := _fl_secs(made) * (2.0 if bool(m["echo"]) else 1.0)
			var stops := si == int(span[1]) and phrase > 0 \
				and (end - at) * beat_s - need - float(FLUTE_REST[1]) < FLUTE_HOME
			var home := phrase > 0 and (stops or (_bar_end(playing[si]) * METER - at) * beat_s - need < FLUTE_LEAST)
			if home:
				var to := 0 if si == playing.size() - 1 or si % 2 == 1 else middle
				made = _flute_walk(rng, maxi(peak, to + 2), to, stops and si == playing.size() - 1, m)
			var t := _fl_lay(out, made, at, end, tune)
			if stops:
				break
			if bool(m["echo"]) and not home:
				var lower := 1 if rng.randf() < 0.5 else 0
				var echo: Array = made.map(func(n: Array) -> Array:
					return _fl(float(n[0]) * 0.85, int(n[1]) - lower, float(n[2]) * FLUTE_ECHO, bool(n[3]), float(n[4])))
				var e0 := t + rng.randf_range(0.5, 1.1) / beat_s
				if (end - e0) * beat_s > _fl_secs(echo):
					t = _fl_lay(out, echo, e0, end, tune)
			var rest := rng.randf_range(float(FLUTE_REST[0]), float(FLUTE_REST[1])) * (FLUTE_HOME_REST if home else 1.0)
			at = t + rest / beat_s
			phrase += 1
	return out


## Flute phrase [param made] laid into [param out] from beat [param at], its notes on [param tune]'s five from its root,
## none past beat [param end] (the last cut there, where a second of it is left): the beat it ends on.
static func _fl_lay(out: Array, made: Array, at: float, end: float, tune: Dictionary) -> float:
	var beat_s := float(tune["beat"])
	var five: Array = tune["five"]
	var t := at
	var prev := -99
	for i in made.size():
		var n: Array = made[i]
		var d := float(n[0]) / beat_s
		if t + d > end:
			if i < made.size() - 1 or (end - t) * beat_s < 1.0:
				break
			d = end - t
		var note := {"t": t, "len": d, "midi": int(tune["root"]) + 12 * floori(int(n[1]) / 5.0) + int(five[posmod(int(n[1]), 5)]),
			"vel": float(n[2]), "slur": i > 0 and int(n[1]) != prev and not bool(n[3])}
		if float(n[4]) > 0.0:
			note["glide"] = float(n[4])
		out.append(note)
		prev = int(n[1])
		t += d
	return t


## The bar section [param s] ends at.
static func _bar_end(s: Dictionary) -> int:
	return int(s["bar"]) + int(s["bars"])


## How long flute phrase [param made] lasts (seconds).
static func _fl_secs(made: Array) -> float:
	var out := 0.0
	for n: Variant in made:
		out += float(n[0])
	return out


## A flute phrase's notes are [seconds, step of the five (0 the root), velocity, tongued, glide seconds].
static func _fl(secs: float, step: int, vel := 0.8, tongued := false, glide := 0.0) -> Array:
	return [secs, step, vel, tongued, glide]


## Whether an ornament is played, by the manner's [param flicks]: always at its full measure, drawing nothing (so a
## song in the full manner draws as it did before manners).
static func _fl_ornaments(rng: RandomNumberGenerator, flicks: float) -> bool:
	return flicks >= 1.0 or rng.randf() < flicks


## Grace notes down from [param from] to just above [param onto], each FLUTE_GRACE long.
static func _fl_cascade(made: Array, from: int, onto: int, rng: RandomNumberGenerator) -> void:
	for st in range(from, onto, -1):
		made.append(_fl(FLUTE_GRACE * rng.randf_range(0.85, 1.25), st, 0.7))


## Step [param step] held [param secs]: trilled with the step above through its middle where [param trill], else now and
## then (FLUTE_MORDENT, by the manner's `flicks`) a finger lifted off and back once partway.
static func _fl_hold(made: Array, step: int, secs: float, trill: bool, rng: RandomNumberGenerator, m: Dictionary,
	glide := 0.0) -> void:
	var lift := not trill and secs >= 1.6 and rng.randf() < FLUTE_MORDENT * float(m["flicks"])
	if not trill and not lift:
		made.append(_fl(secs, step, 0.85, false, glide))
		return
	var first := secs * rng.randf_range(0.3, 0.5)
	made.append(_fl(first, step, 0.85, false, glide))
	var flicks := rng.randi_range(4, 8) if trill else 1
	for i in flicks:
		made.append(_fl(FLUTE_TRILL, step + 1, 0.78))
		if i < flicks - 1:
			made.append(_fl(FLUTE_TRILL, step, 0.78))
	made.append(_fl(maxf(secs - first - (flicks * 2 - 1) * FLUTE_TRILL, 0.4), step, 0.82))


## A call: a cascade onto [param peak] (or, where the manner [param m] ornaments less, a slide up onto it) held long, a
## flick onto the step below held, now and then one more below.
static func _flute_call(rng: RandomNumberGenerator, peak: int, m: Dictionary) -> Array:
	var made: Array = []
	var hold := float(m["hold"])
	var flicks := float(m["flicks"])
	var slide := 0.0
	if _fl_ornaments(rng, flicks):
		_fl_cascade(made, mini(peak + rng.randi_range(2, 3), int(m["top"]) + 1), peak, rng)
	else:
		made.append(_fl(rng.randf_range(0.5, 0.9), peak - 1, 0.8))
		slide = FLUTE_SLIDE
	_fl_hold(made, peak, rng.randf_range(2.2, 3.8) * hold, rng.randf() < 0.3 * flicks, rng, m, slide)
	if _fl_ornaments(rng, flicks):
		made.append(_fl(FLUTE_GRACE, peak + 1, 0.72))
	_fl_hold(made, peak - 1, rng.randf_range(1.2, 2.0) * hold, false, rng, m, 0.0 if _fl_ornaments(rng, flicks) else FLUTE_SLIDE)
	if rng.randf() < 0.4:
		_fl_hold(made, peak - 2, rng.randf_range(1.0, 1.8) * hold, false, rng, m, FLUTE_SLIDE)
	return made


## A walk from [param peak] down to [param to], a note a step (now and then two), each left by a flick up off the note
## before (or, where the manner [param m] does not flick, slid into) or tongued twice; its last note held long -
## longest where it comes [param home].
static func _flute_walk(rng: RandomNumberGenerator, peak: int, to: int, home: bool, m: Dictionary) -> Array:
	var made: Array = []
	var hold := float(m["hold"])
	made.append(_fl(rng.randf_range(0.6, 1.0) * hold, peak, 0.85))
	var at := peak
	var slide := 0.0
	while at > to:
		var was := at
		at = maxi(at - (2 if rng.randf() < 0.2 and at - 2 >= to else 1), to)
		var r := rng.randf()
		slide = 0.0
		if r < 0.6 * float(m["flicks"]):
			made.append(_fl(FLUTE_GRACE, was + 1, 0.7))
		elif r < 0.6:
			slide = FLUTE_SLIDE
		if at == to:
			break
		var secs := rng.randf_range(0.5, 1.2) * hold
		if r > 0.85:
			made.append(_fl(secs * 0.4, at, 0.8, false, slide))
			made.append(_fl(secs * 0.6, at, 0.75, true))
		else:
			made.append(_fl(secs, at, 0.8, false, slide))
	var last := rng.randf_range(4.5, 6.5) if home and to == 0 else rng.randf_range(2.2, 3.6) * hold
	_fl_hold(made, to, last, not home and rng.randf() < 0.25 * float(m["flicks"]), rng, m, slide)
	return made


## A rise: from two steps under [param peak] a slide up onto it, held and trilled, then a cascade back down.
static func _flute_rise(rng: RandomNumberGenerator, peak: int, m: Dictionary) -> Array:
	var made: Array = []
	var hold := float(m["hold"])
	made.append(_fl(rng.randf_range(0.6, 1.0) * hold, peak - 2, 0.8))
	_fl_hold(made, peak, rng.randf_range(1.8, 3.0) * hold, _fl_ornaments(rng, float(m["flicks"])), rng, m, FLUTE_SLIDE)
	_fl_cascade(made, mini(peak + 1, int(m["top"]) + 1), peak - 2, rng)
	_fl_hold(made, peak - 2, rng.randf_range(1.6, 2.8) * hold, false, rng, m)
	return made


## THE ARPEGGIATOR: each chord's notes on the sixteenths, up through two octaves and back.
static func _arp_lead(ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["lead"]["register"]
	var prev: Array = []
	var order := [0, 1, 2, 3, 4, 5, 4, 3]
	for s: Variant in _playing("lead", ctx):
		var b0 := int(s["bar"]) * METER
		for step in range(int(s["bars"]) * 16):
			var t := b0 + step / 4.0
			prev = _voicing(ctx, t, prev, 3, [int(reg[0]) - 3, int(reg[0]) + 15])
			var i := int(order[step % 8])
			out.append({"t": t, "len": 0.2, "midi": int(prev[i % 3]) + 12 * (i / 3), "vel": 0.8 if step % 4 == 0 else 0.6})
	return out


static func _bells(rng: RandomNumberGenerator, ctx: Dictionary) -> Array:
	var out: Array = []
	var reg: Array = SongParts.PARTS["bells"]["register"]
	for s: Variant in _playing("bells", ctx):
		for b in range(int(s["bar"]), int(s["bar"]) + int(s["bars"])):
			if rng.randf() < 0.45:
				var t := b * METER + rng.randi_range(0, 7) * 0.5
				var ch := _chord_at(ctx, t)
				var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
				out.append({"t": t, "len": 2.0, "midi": MusicTheory.nearest(int(pcs[rng.randi_range(0, pcs.size() - 1)]),
					rng.randi_range(int(reg[0]) + 4, int(reg[1]) - 8)), "vel": 0.5 + rng.randf() * 0.3})
	return out


# --- the voice ------------------------------------------------------------------------------------

## Sung lines in beats ([param phrases]: {bar, text, notes, line}) as a score's phrases: their words each given its
## notes, laid in the song's seconds and swung - {at, text, words, bar, lyric}.
static func _in_seconds(phrases: Array, ctx: Dictionary) -> Array:
	var beat := float(ctx["beat"])
	var start := float(ctx["start"])
	var out_phrases: Array = []
	for p: Dictionary in phrases:
		var words := _words_on_notes(p["line"], p["notes"])
		if words.is_empty():
			continue
		var t0 := 1.0e9
		for w: Variant in words:
			t0 = minf(t0, float(w["notes"][0]["t"]))
		var swing := float(ctx.get("swing", 0.5))
		var b0 := float(int(p["bar"]) * METER)
		var at := start + warp(b0 + t0, swing) * beat
		for w: Variant in words:
			for n: Variant in w["notes"]:
				var t := float(n["t"])
				n["len"] = (warp(b0 + t + float(n["len"]), swing) - warp(b0 + t, swing)) * beat
				n["t"] = (warp(b0 + t, swing) - warp(b0 + t0, swing)) * beat
		out_phrases.append({"at": at, "text": p["text"], "words": words, "bar": p["bar"], "lyric": int(p.get("lyric", -1))})
	return out_phrases


# --- the voices -----------------------------------------------------------------------------------

## THE VOICES of [param keys] (the song's voice parts, in order): the tune made once ([method _tune], by the first
## voice's pattern and number), then each voice singing it or a harmony to it ([method sings_of]) in its sections of
## the words ([method voice_sections]) - the tune moved by octaves to where its singer sits ([method Singers.center_of]),
## the harmonies voiced together ([method _voiced]) - with its own singer (one drawn among those not yet singing, a voice
## in a register not yet sung the likelier), level and place. A voice after the first sings with the first's hard tuning
## and vocoder unless it sets its own. `[{key, singer, style, level, pan, fx, mute, pattern, sings, sections, phrases,
## vocoder}]`, each phrase marked `lead` where its voice leads that section ([method _mark_leads]).
static func _voices(parts_cfg: Dictionary, keys: Array, ctx: Dictionary, song: Dictionary) -> Array:
	var seed := int(ctx.get("seed", 1))
	var kept: Dictionary = ctx.get("voices", {})
	var ref: Dictionary = ctx["ref"]
	var first: Dictionary = parts_cfg["vocal"] if parts_cfg.get("vocal") is Dictionary else {}
	var pattern := String(choice_of("vocal", first, seed, ref,
		bool((song.get("follow", {}) as Dictionary).get("vocal", false)))["pattern"])
	if pattern == "reference" and (ref.get("voice", {}) as Dictionary).is_empty():
		pattern = "composed"
	var lines := _tune(pattern, part_seed(seed, "vocal", first), ctx)
	var kinds: Array = ctx.get("lyric_kinds", [])
	var used: Array = []
	var centers: Array = []
	var plans: Array = []
	for k: Variant in keys:
		var cfg: Dictionary = parts_cfg[k] if parts_cfg[k] is Dictionary else {}
		var pseed := part_seed(seed, k, cfg)
		var singer: Dictionary = cfg["singer"] if cfg.get("singer") is Dictionary \
			and not (cfg["singer"] as Dictionary).is_empty() \
			else (_singer(pseed, kept) if k == "vocal" else _voice_singer(pseed, used, centers, kept))
		used.append(Singers.name_of(singer))
		centers.append(Singers.center_of(singer, kept))
		plans.append({"key": k, "cfg": cfg, "seed": pseed, "singer": singer, "center": int(centers.back()),
			"sings": sings_of(k, cfg, pseed, song), "sections": voice_sections(k, cfg, kinds, pseed)})
	var voiced := _voiced(lines, plans.filter(func(pl: Dictionary) -> bool: return String(pl["sings"]) == "harmony"), ctx)
	var row: Dictionary = SongParts.PARTS["vocal"]
	var out: Array = []
	var lead_style := {}
	var lead_vocoder := -1.0
	for pl: Variant in plans:
		var cfg: Dictionary = pl["cfg"]
		var pseed := int(pl["seed"])
		var k := String(pl["key"])
		var harmony := String(pl["sings"]) == "harmony"
		var phrases: Array = []
		for li in lines.size():
			var p: Dictionary = lines[li]
			if not (pl["sections"] as Array).has(int(p["lyric"])):
				continue
			phrases.append({"bar": p["bar"], "bars": p["bars"], "text": p["text"], "line": p["line"], "lyric": p["lyric"],
				"notes": (voiced[k] as Array)[li] if harmony else (p["notes"] as Array).duplicate(true)})
		if not harmony:
			_fit_register(phrases, int(pl["center"]))
		var style: Dictionary = STYLE.duplicate()
		for x: Variant in STYLE_DRAWN:
			style[x] = snappedf(lerpf(float(STYLE_DRAWN[x][0]), float(STYLE_DRAWN[x][1]), Roll.unit(pseed, "style:" + x)), 0.01)
		if not lead_style.is_empty():
			style["tune"] = lead_style["tune"]
		_sings_as(style, pl["singer"], kept)
		for x: Variant in ["tune", "vibrato", "vibrato_rate", "drift"]:
			if cfg.has(x):
				style[x] = float(cfg[x])
		style["seed"] = int(cfg.get("seed", 1))
		var vocoder := 0.0
		if typeof(cfg.get("vocoder")) in [TYPE_INT, TYPE_FLOAT]:
			vocoder = clampf(float(cfg["vocoder"]), 0.0, 1.0)
		elif lead_vocoder >= 0.0:
			vocoder = lead_vocoder
		elif Roll.unit(pseed, "vocoder") < VOCODER_CHANCE:
			vocoder = snappedf(lerpf(float(VOCODER[0]), float(VOCODER[1]), Roll.unit(pseed, "vocoder:amount")), 0.05)
		if lead_style.is_empty():
			lead_style = style
			lead_vocoder = vocoder
		out.append({"key": k, "singer": pl["singer"], "style": style,
			"level": _level(cfg, {"level": HARMONY_LEVEL if harmony else float(row["level"])}, pseed, LEVEL_DRAWN if harmony
				else VOCAL_LEVEL_DRAWN),
			"pan": float(cfg.get("pan", VOICE_PAN.get(k, 0.0))), "fx": (row["fx"] as Dictionary).duplicate(true),
			"mute": bool(cfg.get("mute", false)), "pattern": pattern, "sings": pl["sings"], "sections": pl["sections"],
			"phrases": _in_seconds(phrases, ctx), "vocoder": vocoder})
	_mark_leads(out)
	return out


## THE TUNE: every line of the words on its melody, in beats from its bar - read from the reference's voice
## (`reference`), made for the words (`composed`) or recited (`recite`), drawn by the first voice's number
## [param seed]: `[{bar, bars, text, notes: [{t, len, midi, stress}], line, lyric}]`, before any voice moves it.
static func _tune(pattern: String, seed: int, ctx: Dictionary) -> Array:
	var ref: Dictionary = ctx["ref"]
	var phrases: Array = []
	var shapes := {}  # each kind of section's line shapes, so its verses share a tune
	for s: Dictionary in ctx["form"]:
		for li: Variant in s.get("lines", []):
			var line: Dictionary = li["line"]
			var notes: Array = []
			if pattern == "reference":
				notes = _tidy(_moved(_ref_line(ref, int(li["bar"]), int(li["bars"]), line), int(ctx.get("shift", 0))), ctx,
					int(li["bar"]))
			if notes.size() < 2:
				var shape_key := "%s:%d" % [String(s["kind"]), int(line.get("stanza", 0)) % 4]
				var at_in := (int(li["bar"]) - int(s["bar"])) / maxi(int(li["bars"]), 1)
				notes = _composed_line(line, int(li["bars"]), at_in, ctx, int(li["bar"]),
					_rng(seed, "line:" + String(s["kind"]) + ":" + str(at_in % 4)), pattern == "recite", shapes, shape_key)
			if notes.is_empty():
				continue
			phrases.append({"bar": int(li["bar"]), "bars": int(li["bars"]), "text": String(line["text"]),
				"notes": notes, "line": line, "lyric": int(s.get("lyric", -1))})
	return phrases


## Which sections of the words voice [param key] sings in ([param kinds]: each section's kind, in order): the ones its
## [param cfg] sets (`sections`); else the first voice every one, and another drawn by its number - the last chorus
## always, a chorus after the first nearly always, a bridge and the song's last section often, the first chorus now and
## then, a verse seldom; never none.
static func voice_sections(key: String, cfg: Dictionary, kinds: Array, seed: int) -> Array:
	if cfg.get("sections") is Array:
		return (cfg["sections"] as Array).map(func(x: Variant) -> int: return int(x))
	if key == "vocal":
		return range(kinds.size())
	var choruses: Array = []
	for i in kinds.size():
		if String(kinds[i]) == "chorus":
			choruses.append(i)
	var out: Array = []
	for i in kinds.size():
		var p := 0.12
		match String(kinds[i]):
			"chorus":
				p = 0.35 if i == int(choruses[0]) else 0.85
			"bridge":
				p = 0.5
		if i == kinds.size() - 1:
			p = maxf(p, 0.6)
		if not choruses.is_empty() and i == int(choruses.back()):
			p = 1.0
		if Roll.unit(seed, "sings:%d" % i) < p:
			out.append(i)
	if out.is_empty() and not kinds.is_empty():
		out.append(kinds.size() - 1)
	return out


## What voice [param key] sings ([constant SongParts.SINGS]): what its [param cfg] sets (`sings`); else the first voice
## the tune, and another drawn by its number - a harmony as often again as the tune (SINGS_WEIGHTS), the ones sharing a
## style with the song's roll ([param song]) favored.
static func sings_of(key: String, cfg: Dictionary, seed: int, song: Dictionary = {}) -> String:
	var set := String(cfg.get("sings", ""))
	if SongParts.SINGS.has(set):
		return set
	if key == "vocal":
		return "tune"
	var names: Array = SongParts.SINGS.keys()
	var styled := style_weights(names, SongParts.SINGS, song.get("styles", []))
	var weights := {}
	for n: Variant in names:
		weights[n] = float(SINGS_WEIGHTS.get(n, 1.0)) * float(styled.get(n, 1.0))
	return String(Roll.pick_weighted(names, weights, seed, "sings"))


## A singer for a voice after the first, picked by name among VOICE_SINGERS and the kept voices [param kept] that none of
## the voices before it sing ([param used]): one sitting where none of them does ([param centers]) the likelier, so a
## roll's voices spread from high to low. A kept one is `{kept, name}`.
static func _voice_singer(seed: int, used: Array, centers: Array, kept: Dictionary = {}) -> Dictionary:
	var all: Array = VOICE_SINGERS.duplicate()
	for name: Variant in kept:
		all.append({"kept": String(name), "name": String(name)})
	var names: Array = []
	var weights := {}
	for s: Variant in all:
		var n := Singers.name_of(s)
		if used.has(n):
			continue
		var apart := 12.0
		for c: Variant in centers:
			apart = minf(apart, absf(float(c) - Singers.center_of(s, kept)))
		names.append(n)
		weights[n] = 0.25 + apart / 12.0
	var picked: Variant = Roll.pick_weighted(names, weights, seed, "voice_singer")
	for s: Variant in all:
		if picked != null and Singers.name_of(s) == String(picked):
			return s
	return SINGER


## Each phrase of [param voices] marked `lead` where its voice leads its section of the words: the first voice singing
## the tune there, else the first singing at all - a muted voice never.
static func _mark_leads(voices: Array) -> void:
	var leads := {}  # section of the words -> the key of the voice leading it
	for tune_only: Variant in [true, false]:
		for v: Variant in voices:
			if bool(v["mute"]) or (tune_only and String(v["sings"]) != "tune"):
				continue
			for at: Variant in v["sections"]:
				if not leads.has(int(at)):
					leads[int(at)] = String(v["key"])
	for v: Variant in voices:
		for p: Dictionary in v["phrases"]:
			p["lead"] = String(leads.get(int(p.get("lyric", -1)), "")) == String(v["key"])


## The voice of [param score] whose part is [param key], {} for none.
static func voice_of(score: Dictionary, key := "vocal") -> Dictionary:
	for v: Variant in score.get("voices", []):
		if String((v as Dictionary).get("key", "")) == key:
			return v
	return {}


## THE HARMONIES: for each voice of [param harmonies] (`{key, center, sections}`), each of [param lines]' notes it sings
## (`{key: [line: notes]}`, [] for a line its sections leave out), the line's timing and stresses kept. Voiced together,
## the highest singer first: on each note a tone of the chord sounding that the tune and the voices before it leave free
## (all its tones once each is taken), the one nearest the voice's last note within HARMONY_REACH of where its singer
## sits - a voice sitting at or under ROOT_BELOW on the chord's root - held instead through an unstressed note the tune
## passes on, where it still sits well against it.
static func _voiced(lines: Array, harmonies: Array, ctx: Dictionary) -> Dictionary:
	var key: Dictionary = ctx["key"]
	var scale := MusicTheory.scale_of(int(key["tonic"]), String(key["scale"]))
	var order: Array = harmonies.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["center"]) > int(b["center"]))
	var out := {}
	var prev := {}
	for h: Variant in order:
		out[h["key"]] = []
		prev[h["key"]] = -1
	for p: Variant in lines:
		var notes: Array = p["notes"]
		var singing: Array = order.filter(func(h: Dictionary) -> bool: return (h["sections"] as Array).has(int(p["lyric"])))
		var got := {}
		for h: Variant in order:
			got[h["key"]] = []
		for j in notes.size():
			var n: Dictionary = notes[j]
			var mel := int(n["midi"])
			var ch := _chord_at(ctx, int(p["bar"]) * METER + float(n["t"]))
			var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
			var taken: Array = [posmod(mel, 12)]
			var stressed := int(n.get("stress", 0)) >= 1 or j == notes.size() - 1 or j == 0
			for h: Variant in singing:
				var center := int(h["center"])
				var lo := center - HARMONY_REACH
				var hi := center + HARMONY_REACH
				var last := int(prev[h["key"]])
				var iv := posmod(absi(last - mel), 12)
				var m := 0
				if last >= 0 and not stressed and not pcs.has(posmod(mel, 12)) and scale.has(posmod(last, 12)) \
						and not iv in [1, 2, 6, 10, 11]:
					m = last
				else:
					var free: Array = [int(ch["root"])] if center <= ROOT_BELOW else pcs.filter(func(pc: int) -> bool: return not taken.has(pc))
					if free.is_empty():
						free = pcs
					var near := float(last) if last >= 0 else float(center)
					var best := -1
					for pc: Variant in free:
						var q := MusicTheory.nearest(int(pc), near)
						while q > hi:
							q -= 12
						while q < lo:
							q += 12
						if best < 0 or absf(q - near) < absf(best - near):
							best = q
					m = best
				taken.append(posmod(m, 12))
				prev[h["key"]] = m
				(got[h["key"]] as Array).append({"t": n["t"], "len": n["len"], "midi": m, "stress": int(n.get("stress", 0))})
		for h: Variant in order:
			(out[h["key"]] as Array).append(got[h["key"]])
	return out


## A LINE ON THE REFERENCE'S TUNE: its syllables placed on the sixteenths of its bars where the reference's voice begins
## a sound (its `onset`) and is singing (its `pitch`), stressed syllables drawn to strong beats too (a dynamic program),
## each sung at the pitch the reference holds most until the next. [{t (beats from the line's bar), len, midi, stress}];
## [] where the reference sings nothing there.
static func _ref_line(ref: Dictionary, bar: int, bars: int, line: Dictionary) -> Array:
	var voice: Dictionary = ref.get("voice", {})
	var pitch: Array = []
	var onset: Array = []
	for b in range(bar, bar + bars):
		var v: Variant = voice.get(str(b))
		for k in 16:
			pitch.append(int((v as Dictionary)["pitch"][k]) if v is Dictionary else 0)
			onset.append(float((v as Dictionary)["onset"][k]) if v is Dictionary else 0.0)
	var sylls: Array = []
	for w: Variant in line.get("words", []):
		for st: Variant in w["stress"]:
			sylls.append(int(st))
	var n := sylls.size()
	var slots := pitch.size()
	var voiced := 0
	for p: Variant in pitch:
		voiced += 1 if int(p) > 0 else 0
	if n == 0 or voiced < 2 or n > slots:
		return []
	var metric := [1.0, 0.1, 0.3, 0.1, 0.7, 0.1, 0.3, 0.1, 0.9, 0.1, 0.3, 0.1, 0.7, 0.1, 0.3, 0.1]
	var strength: Array = []
	for k in slots:
		var v := float(onset[k]) + REF_METER * float(metric[k % 16])
		strength.append(v if int(pitch[k]) > 0 else v - 0.8)
	var NEG := -1.0e9
	var best: Array = []
	var back: Array = []
	for i in n:
		best.append([])
		back.append([])
		for k in slots:
			(best[i] as Array).append(NEG)
			(back[i] as Array).append(-1)
	for k in slots:
		best[0][k] = float(strength[k]) * (1.5 if int(sylls[0]) == 1 else 1.0)
	for i in range(1, n):
		for k in range(i, slots):
			var gain := float(strength[k]) * (1.5 if int(sylls[i]) == 1 else 1.0)
			for q in range(maxi(i - 1, k - REF_GAP), k):
				if float(best[i - 1][q]) <= NEG / 2:
					continue
				var v := float(best[i - 1][q]) + gain
				if v > float(best[i][k]):
					best[i][k] = v
					back[i][k] = q
	var end_k := -1
	var top := NEG
	for k in slots:
		# the last syllable wants room to hold: the voiced steps after it count for it
		var run := 0
		var j := k + 1
		while j < slots and int(pitch[j]) > 0 and run < 8:
			run += 1
			j += 1
		var v := float(best[n - 1][k]) + 0.05 * run
		if v > top:
			top = v
			end_k = k
	if end_k < 0:
		return []
	var place: Array = []
	place.resize(n)
	var k2 := end_k
	for i in range(n - 1, -1, -1):
		place[i] = k2
		k2 = int(back[i][k2]) if i > 0 else k2
	var out: Array = []
	for i in n:
		var a := int(place[i])
		var e := int(place[i + 1]) if i + 1 < n else a + 1
		if i + 1 == n:
			while e < slots and int(pitch[e]) > 0 and e - a < 8:
				e += 1
		var counts := {}
		for j in range(a, maxi(e, a + 1)):
			if int(pitch[j]) > 0:
				counts[int(pitch[j])] = int(counts.get(int(pitch[j]), 0)) + 1
		var m := 0
		var most := 0
		for q: Variant in counts:
			if int(counts[q]) > most:
				most = int(counts[q])
				m = int(q)
		if m == 0:
			m = _nearest_voiced(pitch, a)
		out.append({"t": a / 4.0, "len": maxf((e - a) / 4.0 - 0.04, 0.2), "midi": m, "stress": sylls[i]})
	return out


## A line read from a reference made singable: a note out of the key moved to the nearest tone of the chord sounding
## (else of the key), and each note in the octave nearest the note before it - a tracker's commonest slip is an
## octave, and a sung line rarely leaps past a fifth.
static func _tidy(notes: Array, ctx: Dictionary, bar: int) -> Array:
	var key: Dictionary = ctx["key"]
	var scale := MusicTheory.scale_of(int(key["tonic"]), String(key["scale"]))
	var prev := -1
	for n: Variant in notes:
		var m := int(n["midi"])
		if not scale.has(posmod(m, 12)):
			var ch := _chord_at(ctx, bar * METER + float(n["t"]))
			var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
			var best := m
			for d: Variant in [1, -1, 2, -2]:
				if pcs.has(posmod(m + d, 12)) and scale.has(posmod(m + d, 12)):
					best = m + d
					break
			if best == m:
				for d: Variant in [1, -1]:
					if scale.has(posmod(m + d, 12)):
						best = m + d
						break
			m = best
		if prev >= 0:
			while m - prev > LEAP_MOST:
				m -= 12
			while prev - m > LEAP_MOST:
				m += 12
		n["midi"] = m
		prev = m
	return notes


## [param notes] moved [param by] semitones.
static func _moved(notes: Array, by: int) -> Array:
	for n: Variant in notes:
		n["midi"] = int(n["midi"]) + by
	return notes


static func _nearest_voiced(pitch: Array, at: int) -> int:
	for d in pitch.size():
		for j: Variant in [at - d, at + d]:
			if j >= 0 and j < pitch.size() and int(pitch[j]) > 0:
				return int(pitch[j])
	return 60


## A LINE SET TO MUSIC FROM FIRST PRINCIPLES (textsetting, Halle and Lerdahl): its syllables placed on the eighths of its
## bars so stressed ones land on strong beats (a dynamic program), each held to the next, the last held longest; each
## stressed syllable on a tone of the chord sounding then, nearest the line's contour, the rest stepping between. A
## line's place in its stanza sets its contour: the first rises, the second answers on the fifth, the last comes home.
## Recited (a psalm tone): every syllable on one reciting tone but the last two, which turn to the cadence.
static func _composed_line(line: Dictionary, bars: int, at_in: int, ctx: Dictionary, bar: int, rng: RandomNumberGenerator,
		recite: bool, shapes: Dictionary, shape_key: String) -> Array:
	var sylls: Array = []  # stress a syllable
	for w: Variant in line.get("words", []):
		for st: Variant in w["stress"]:
			sylls.append(int(st))
	var n := sylls.size()
	if n == 0:
		return []
	var slots := bars * METER * 2  # eighths
	var strength := func(k: int) -> float:
		var pos := k % 8
		return [1.0, 0.1, 0.5, 0.1, 0.75, 0.1, 0.5, 0.15][pos]
	# DP: place syllable i at slot p_i, increasing, maximize sum(stress * strength), leaving the last beat for the hold
	var last := maxi(slots - 2, n - 1)
	var span := mini(slots, last + 1)
	var NEG := -1.0e9
	var best: Array = []
	var back: Array = []
	for i in n:
		best.append([])
		back.append([])
		for p in span:
			(best[i] as Array).append(NEG)
			(back[i] as Array).append(-1)
	for p in span:
		if p < 3:  # a line may start on a pickup into its first strong beat, never later than the second eighth past it
			best[0][p] = _fit(sylls[0], strength.call(p)) - 0.15 * p
	for i in range(1, n):
		for p in range(i, span):
			for q in range(maxi(i - 1, p - 4), p):
				if float(best[i - 1][q]) <= NEG / 2:
					continue
				var v := float(best[i - 1][q]) + _fit(sylls[i], strength.call(p)) - (0.2 if p - q > 2 else 0.0)
				if v > float(best[i][p]):
					best[i][p] = v
					back[i][p] = q
	var end_p := -1
	var top := NEG
	for p in span:
		var v: float = float(best[n - 1][p]) + float(strength.call(p)) * 0.5
		if v > top:
			top = v
			end_p = p
	if end_p < 0:  # more syllables than eighths: sixteenths, evenly
		var out_fast: Array = []
		for i in n:
			out_fast.append({"t": i * float(slots) / n * 0.5, "len": float(slots) / n * 0.5 * 0.95, "midi": 0,
				"stress": sylls[i]})
		return _pitch_line(out_fast, at_in, ctx, bar, rng, recite, shapes, shape_key)
	var place: Array = []
	place.resize(n)
	var p2 := end_p
	for i in range(n - 1, -1, -1):
		place[i] = p2
		p2 = int(back[i][p2]) if i > 0 else p2
	var out: Array = []
	for i in n:
		var t := int(place[i]) * 0.5
		var nxt := int(place[i + 1]) * 0.5 if i + 1 < n else minf(t + 2.0, bars * METER - 0.5)
		out.append({"t": t, "len": maxf(nxt - t - 0.05, 0.25), "midi": 0, "stress": sylls[i]})
	return _pitch_line(out, at_in, ctx, bar, rng, recite, shapes, shape_key)


static func _fit(stress: int, strength: float) -> float:
	var s := 1.0 if stress == 1 else (0.5 if stress == 2 else 0.0)
	return s * strength - (1.0 - s) * strength * 0.6


static func _pitch_line(notes: Array, at_in: int, ctx: Dictionary, bar: int, rng: RandomNumberGenerator, recite: bool,
		shapes: Dictionary, shape_key: String) -> Array:
	var key: Dictionary = ctx["key"]
	var tonic := int(key["tonic"])
	var scale := MusicTheory.scale_of(tonic, String(key["scale"]))
	var home := 60 + tonic if 60 + tonic <= 66 else 48 + tonic
	if not shapes.has(shape_key):
		# a contour: where the line starts and peaks, in scale steps over the tonic
		shapes[shape_key] = {"start": rng.randi_range(2, 4), "peak": rng.randi_range(4, 6)}
	var shape: Dictionary = shapes[shape_key]
	var end_step: int = [4, 4, 2, 0][at_in % 4]  # rise, answer on the fifth, lean, home
	var n := notes.size()
	var prev := home + 4
	for i in n:
		var t := float(notes[i]["t"])
		var u := float(i) / maxf(n - 1, 1)
		var arch := float(shape["start"]) + (float(shape["peak"]) - float(shape["start"])) * sin(PI * u) * (1.0 - u * 0.3)
		var steps := lerpf(arch, float(end_step), u * u)
		var target := MusicTheory.degree_midi(tonic, String(key["scale"]), int(round(steps)), 4)
		if home < 60:
			target -= 12
		if recite:
			target = MusicTheory.degree_midi(tonic, String(key["scale"]), 4 if i < n - 2 else (3 if i == n - 2 else end_step), 4)
		var ch := _chord_at(ctx, bar * METER + t)
		var pcs := MusicTheory.chord_pcs(int(ch["root"]), String(ch["quality"]))
		var m := target
		if int(notes[i]["stress"]) >= 1 or i == n - 1:
			var best := 99
			for pc: Variant in pcs:
				var q := MusicTheory.nearest(int(pc), float(target))
				if absi(q - target) < absi(best - target):
					best = q
			m = best
		else:
			m = MusicTheory.nearest(int(scale[posmod(scale.find(posmod(target, 12)), scale.size())])
				if scale.has(posmod(target, 12)) else posmod(target, 12), float(target))
		# no leap past a sixth
		while m - prev > 9:
			m -= 12
		while prev - m > 9:
			m += 12
		notes[i]["midi"] = m
		prev = m
	return notes


## Every phrase moved by whole octaves together so the song's melody sits nearest the singer's [param center]
## ([method Singers.center_of]).
static func _fit_register(phrases: Array, center: int) -> void:
	var all: Array = []
	for p: Variant in phrases:
		for n: Variant in p["notes"]:
			all.append(int(n["midi"]))
	if all.is_empty():
		return
	all.sort()
	var median := int(all[all.size() / 2])
	var shift := int(round((center - median) / 12.0)) * 12
	for p: Variant in phrases:
		for n: Variant in p["notes"]:
			n["midi"] = int(n["midi"]) + shift


## A line's notes shared among its words: each word its syllables' notes - one each where the counts agree, a note
## split where there are more syllables, a syllable held over several where there are fewer.
static func _words_on_notes(line: Dictionary, notes: Array) -> Array:
	var words: Array = line.get("words", [])
	var total := Lyrics.syllables_of(line)
	if total == 0 or notes.is_empty():
		return []
	var syll_notes: Array = []  # each syllable's notes
	var count := notes.size()
	if count >= total:
		for j in total:
			var a := j * count / total
			var b := (j + 1) * count / total
			var mine: Array = []
			for k in range(a, maxi(b, a + 1)):
				mine.append((notes[k] as Dictionary).duplicate())
			syll_notes.append(mine)
	else:
		for j in total:
			var k := j * count / total
			var share := 0
			var first := -1
			for q in total:
				if q * count / total == k:
					share += 1
					if first < 0:
						first = q
			var nt: Dictionary = (notes[k] as Dictionary).duplicate()
			var piece := float(nt["len"]) / share
			nt["t"] = float(nt["t"]) + (j - first) * piece
			nt["len"] = piece
			syll_notes.append([nt])
	var out: Array = []
	var j := 0
	for w: Dictionary in words:
		var mine: Array = []
		for _s in int(w["syllables"]):
			if j < syll_notes.size():
				for nt: Variant in syll_notes[j]:
					mine.append({"t": float(nt["t"]), "len": float(nt["len"]), "midi": float(nt["midi"])})
			j += 1
		if not mine.is_empty():
			var sung := {"text": String(w["text"]), "notes": mine}
			# how the note says the word is sung (a `say:` mark, [Lyrics]): its spelling rides with it to the voice
			for k: Variant in ["arpa", "say"]:
				if w.has(k):
					sung[k] = w[k]
			out.append(sung)
	return out


# --- helpers ----------------------------------------------------------------------------------------

static func _rng(seed: int, salt: String) -> RandomNumberGenerator:
	return Roll.rng(seed, "sound|" + salt)


## The singer a voice's number [param seed] draws among SINGERS and the kept voices [param voices], picked by name
## ([method Roll.pick]): a kept one is `{kept, name}`.
static func _singer(seed: int, voices: Dictionary = {}) -> Dictionary:
	var names: Array = SINGERS.map(func(s: Dictionary) -> String: return String(s["name"]))
	names.append_array(voices.keys())
	var name := String(Roll.pick(names, seed, "singer"))
	for s: Variant in SINGERS:
		if String(s["name"]) == name:
			return s
	return {"kept": name, "name": name} if voices.has(name) else SINGER


## [param style] sung as kept voice [param singer] sings ([param voices]): its own vibrato and drift over the drawn ones.
static func _sings_as(style: Dictionary, singer: Dictionary, voices: Dictionary) -> void:
	var name := String(singer.get("kept", ""))
	if name.is_empty() or not voices.has(name):
		return
	for k: Variant in VoiceLibrary.SINGING:
		style[k] = float((voices[name] as Dictionary).get(k, style.get(k, 0.0)))


static func _ref_key(ref: Dictionary) -> Dictionary:
	var k: Dictionary = ref.get("key", {})
	return {"tonic": int(k.get("tonic", 0)), "scale": "minor" if String(k.get("mode", "major")) == "minor" else "major"}


## Notes in beats to seconds, swung by [param swing] ([method warp]).
static func _to_seconds(notes: Array, beat: float, start: float, swing := 0.5) -> Array:
	var out: Array = []
	for n: Variant in notes:
		var d: Dictionary = (n as Dictionary).duplicate()
		var t := float(n["t"])
		d["t"] = start + warp(t, swing) * beat
		if d.has("len"):
			d["len"] = (warp(t + float(n["len"]), swing) - warp(t, swing)) * beat
		out.append(d)
	return out


## A time in beats, swung: the second half of each beat's eighths begins at [param swing] of the beat (0.5 straight)
## and everything between moves with it, so a sixteenth keeps its place in the swung eighth. Beats stay where they are.
static func warp(t: float, swing: float) -> float:
	if absf(swing - 0.5) < 1e-6:
		return t
	var b := floorf(t)
	var f := t - b
	return b + (f * swing / 0.5 if f < 0.5 else swing + (f - 0.5) * (1.0 - swing) / 0.5)


static func _beats_to_s(beats: Array, beat: float, start: float, swing := 0.5) -> Array:
	var out: Array = []
	for b: Variant in beats:
		out.append(start + warp(float(b), swing) * beat)
	return out


## What the music host is handed for [param score]: its parts, the sung takes laid at their places ([param takes]:
## `[{wav, at, voice}]`, `voice` the key of the voice or chorus voice it is, the voice's where it names none), the duck
## the kick makes in the pad and bass, and the room. ([SongBake] writes it.) The voices are left out while no take is
## sung, unless [param sung_later] (a stream's, whose takes come as they are sung).
## A voice's notes in the mix's seconds, for its vocoder to play.
static func _sung_notes(v: Dictionary) -> Array:
	var notes: Array = []
	for p: Variant in v["phrases"]:
		for w: Variant in p["words"]:
			for nt: Variant in w["notes"]:
				notes.append({"t": float(p["at"]) + float(nt["t"]), "len": float(nt["len"]), "midi": float(nt["midi"])})
	return notes


static func render_spec(score: Dictionary, takes: Array, out_dir: String, mix_name: String, sung_later := false) -> Dictionary:
	var parts: Array = []
	for p: Variant in score["parts"]:
		parts.append({"key": p["key"], "instrument": p["instrument"], "notes": p["notes"], "level": p["level"],
			"pan": p["pan"], "fx": p["fx"], "mute": p["mute"]})
	var vocals: Array = []
	if not takes.is_empty() or sung_later:
		for v: Dictionary in score.get("voices", []):
			var voc := {"key": v["key"], "level": v["level"], "pan": v["pan"], "fx": v["fx"], "mute": v["mute"],
				"takes": takes.filter(func(t: Dictionary) -> bool: return String(t.get("voice", "vocal")) == String(v["key"]))}
			if float(v.get("vocoder", 0.0)) > 0.0:
				voc["vocoder"] = float(v["vocoder"])
				voc["notes"] = _sung_notes(v)
			vocals.append(voc)
	return {"out": out_dir, "mix": mix_name, "length": score["length"], "seed": score["seed"], "beat": score["beat"],
		"parts": parts, "vocals": vocals,
		"duck": {"hits": score.get("kicks", []), "depth": float(score.get("duck", DUCK)), "release": 0.14,
			"parts": ["pad", "bass", "keys"]},
		"master": {"reverb": {"seconds": 1.9, "damp": 0.5, "predelay": 0.018}, "ceiling": -1.0}}
