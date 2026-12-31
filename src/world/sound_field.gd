class_name SoundField

## SoundField - a distribution of sounds: what a place sounds like, drawn from a field's tiers with an episode's number - a city's
## hum far off, the wind through its streets, rain on its roofs, gutters running here and there, a set crackling somewhere, birds
## - each part where it is round the listener, how far, how wide, how loud and how its own, all of it played by [Soundscape].
##
## A field is a file of `data/draws/` named `sounds_*` ([Draws]): its `gives` are its TIERS, drawn in order, each some parts of a
## `sound` ([method Soundscape.sanitize]: `wind`, `rain`, `water`, `fire`, `stream`, `static`, `hum`, `insects`, `creatures`),
## every number a value as [Draws] reads one - a roll in a sane range, one of several by weight (`null` for none: a part that is
## there in some episodes and not others), a formula. A part a later tier gives again is a layer beside the first where it may be
## more than one ([constant Soundscape.LAYERED], the creatures), else the later one.
##
## An episode hears the field its `distributions.json` names (`heard.sounds`: a field's key, or tiers written for it), else one of
## the fields drawn by its number ([method place_of], the table pipeline's bed where the episode has no table).
##
## What a hand puts round the scene on the Environment card is heard in the place as well ([method with_placed]).
##
## Test: tests/world/sound_field_unit.gd.

## The files of `data/draws/` that are fields begin so.
const PREFIX := "sounds_"
## The episode's own rows that are the Environment card's elements ([method with_placed]).
const PLACED := "environment.elements"
## ...and the one that has how a hand set what the field itself sounds ([method tuned]): part -> `{on, level}`.
const TUNED := "environment.heard"


## Field [param sound] as a hand has it ([param how], [constant TUNED]): a part not `on` is not heard, one with a `level` that
## much louder (dB), every layer of it.
static func tuned(sound: Dictionary, how: Variant) -> Dictionary:
	if not how is Dictionary or (how as Dictionary).is_empty():
		return sound
	var out := sound.duplicate(true)
	for part: String in sound:
		var said := DataPath.record((how as Dictionary).get(part))
		if said.get("on", true) == false:
			out.erase(part)
			continue
		for layer: Dictionary in Soundscape.layers_of(out, part) if said.has("level") else []:
			layer["volume"] = clampf(float(layer.get("volume", 0.0)) + float(said["level"]), Soundscape.VOLUME.x,
				Soundscape.VOLUME.y)
	return out


## What an episode whose `distributions.json` is [param file] sounds by itself, beside the Environment card's elements ([param
## own] its own rows), so that nothing is heard that is listed nowhere: `{part, name, line, on, level}` for each part of its field
## - but one an element stands in place of - and for each sound that stands somewhere in it ([HeardSpots]), and `{run, name, line,
##   on, level}` for each routine that rings.
static func listed(file: Variant, seed: int, own: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var how := DataPath.record(own.get(TUNED))
	var placed := Surroundings.sound_of(Surroundings.sanitize({"elements": own.get(PLACED, [])}))
	var field := heard_of(file, seed)
	for part: String in field:
		if not Soundscape.LAYERS.has(part) or placed.has(part) and part not in Soundscape.LAYERED \
			and part not in ["creatures", "wind"]:
			continue
		var said := DataPath.record(how.get(part))
		out.append({"part": part, "name": part.capitalize(), "line": String(Soundscape.LAYERS[part]), "on": said.get("on", true)
			!= false,
			"level": said.get("level")})
	var heard := DataPath.record((file as Dictionary).get("heard")) if file is Dictionary else {}
	for spot: Variant in heard.get("places", []) if heard.get("places") is Array else []:
		var name := String(DataPath.record(spot).get("name", ""))
		var said := DataPath.record(how.get(HeardSpots.KEY + name))
		out.append({"part": HeardSpots.KEY + name, "name": name.left(1).to_upper() + name.substr(1),
			"line": HeardSpots.line_of(DataPath.record(spot)),
			"on": said.get("on", true) != false, "level": said.get("level")})
	var hands: Variant = own.get(Routines.TUNED)
	for run in Routines.runs_of(file, hands if hands is Dictionary else {}):
		if run.does == "ring":
			out.append({"run": run, "name": run.label, "line": String(Routines.row(run.use)["blurb"]), "on": run.on,
				"level": run.numbers.get("volume")})
	return out


## The sound tiers [param gives] (a field's) draw with [param seed], salted [param salt], made safe: each tier by its own
## generator, so a tier changed moves no other. What had to change is said in [param notes].
static func drawn(gives: Dictionary, salt: String, seed: int, notes := PackedStringArray()) -> Dictionary:
	var raw := {}
	for tier: Variant in gives:
		if String(tier).begins_with("//"):
			continue
		var got: Variant = Draws.drawn(gives[tier], Draws.rng(salt, seed, String(tier)))
		if not (got is Dictionary):
			if got != null:
				notes.append("%s: a tier draws no parts of a sound - left out" % String(tier))
			continue
		for part: Variant in got:
			var v: Variant = (got as Dictionary)[part]
			if v == null:
				continue
			var many := String(part) in Soundscape.LAYERED or String(part) == "creatures"
			if many and raw.has(part):
				var was: Array = raw[part] if raw[part] is Array else [raw[part]]
				raw[part] = was + (v as Array if v is Array else [v])
			else:
				raw[part] = v
	return Soundscape.sanitize(raw, notes)


## What field [param key] (a file of `data/draws/`) draws with [param seed]; {} where there is no such field.
static func of(key: String, seed: int, notes := PackedStringArray()) -> Dictionary:
	if not files().has(key):
		return {}
	var row := Data.read("draws", key, Draws.SCHEMA)
	return drawn(row["gives"], String(row["salt"]), seed, notes)


## Every field there is: its key and its label.
static func files() -> Dictionary:
	var out := {}
	for key: String in Data.keys("draws"):
		if key.begins_with(PREFIX):
			out[key] = String(Data.read("draws", key, Draws.SCHEMA)["label"])
	return out


## Every field there is as its chooser is told: `[{key, label, blurb}]`, by key.
static func told() -> Array:
	var out: Array = []
	var keys := files().keys()
	keys.sort()
	for key: String in keys:
		var row := Data.read("draws", key, Draws.SCHEMA)
		out.append({"key": key, "label": String(row["label"]), "blurb": String(row["blurb"])})
	return out


## What is wrong with `heard` [param heard] (a `distributions.json`'s), a line each: a field there is none of, tiers that cannot
## be drawn.
static func problems(heard: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	var named: Variant = (heard as Dictionary).get("sounds") if heard is Dictionary else null
	if named is String:
		if not files().has(named):
			out.append("heard.sounds: \"%s\" is no field (%s)" % [named, ", ".join(PackedStringArray(files().keys()))])
	elif named is Dictionary:
		for tier: Variant in named:
			var why := Draws.why_not((named as Dictionary)[tier], PackedStringArray(), "heard.sounds." + String(tier))
			if not why.is_empty():
				out.append(why)
	elif named != null:
		out.append("heard.sounds: a field's key, or tiers of a field's parts")
	return out


## What an episode whose `distributions.json` is [param file] hears, drawn with its number [param seed]: the field it names in
## `heard.sounds` (a key, or tiers of its own), else one of every field, chosen by the number.
static func heard_of(file: Variant, seed: int, notes := PackedStringArray()) -> Dictionary:
	var heard: Variant = (file as Dictionary).get("heard") if file is Dictionary else null
	var named: Variant = (heard as Dictionary).get("sounds") if heard is Dictionary else null
	if named is Dictionary:
		return drawn(named, "own sounds", seed, notes)
	var keys := files().keys()
	keys.sort()
	if named is String and files().has(named):
		return of(String(named), seed, notes)
	if named != null:
		notes.append("heard.sounds names no field (%s) - one is chosen" % ", ".join(PackedStringArray(keys)))
	if keys.is_empty():
		return {}
	return of(String(keys[posmod(hash([seed, "sound field"]), keys.size())]), seed, notes)


## Where an episode whose `distributions.json` is [param file] is heard from its number [param seed] ([method heard_of]), as a
## reading lays it under its voice.
##
## The bells its routines ring are part of it ([method Routines.bells_of]), as a hand has them in [param own], the episode's own
## rows ([EpisodeOwn]), and so is what a hand has put round the scene to be heard ([method with_placed]). In a show [param length]
## seconds long (0: not known) its insects and its creatures are heard from where the camera is ([Earshot]),
## and so is what stands somewhere in it ([HeardSpots]). The file as it is written: its lengths meters.
static func place_of(file: Variant, seed: int, own: Dictionary = {}, length := 0.0) -> ReadingBed.Place:
	return Soundscape.place_of({"sound": sounds_of(file, seed, own)}, seed, {}, length,
		Earshot.of(file, seed, length, DataPath.record(own.get(Cuts.TUNED))),
		HeardSpots.said_of(file, own.get(TUNED)))


## [param sound] with what is heard of the Environment card's [param elements] (an episode's own) laid in it: a layer after the
## field's of what there may be several of (the field's last making room for it), in place of the field's own where there is one
## (its insects, its rain). The wind's element says how it blows there ([Weather]); what it sounds like is the field's, where the
## field has one.
static func with_placed(sound: Dictionary, elements: Variant) -> Dictionary:
	if not elements is Array or (elements as Array).is_empty():
		return sound
	var placed := Surroundings.sound_of(Surroundings.sanitize({"elements": elements}))
	var out := sound.duplicate(true)
	for part: String in placed:
		if part == "why" or (part == "wind" and out.has("wind")):
			continue
		var many := part == "creatures"
		if not many and part not in Soundscape.LAYERED:
			out[part] = placed[part]
			continue
		var most := Soundscape.MAX_CREATURES if many else Soundscape.LAYERS_MOST
		var mine := Soundscape.layers_of(placed, part).slice(0, most)
		out[part] = Soundscape.layers_of(out, part).slice(0, most - mine.size()) + mine
	return out


## What [method place_of] makes it heard from: its field of sounds, its bells among them.
static func sounds_of(file: Variant, seed: int, own: Dictionary = {}) -> Dictionary:
	var sound := tuned(heard_of(file, seed), own.get(TUNED))
	var hands: Variant = own.get(Routines.TUNED)
	var bells := Routines.bells_of(Routines.runs_of(file, hands if hands is Dictionary else {}), seed)
	if not bells.is_empty():
		sound = sound.duplicate(true)
		sound["bells"] = Soundscape.layers_of(sound, "bells") + bells
	return with_placed(sound, own.get(PLACED))
