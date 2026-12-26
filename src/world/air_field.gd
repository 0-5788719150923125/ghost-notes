class_name AirField

## AirField - a distribution of the air a place is seen through, and the land it stands on: low fog lying in the streets and out
## over the land, clouds drifting under the eye, showers hanging from them, a haze far off, snow - Environment elements
## ([Surroundings]: `low_fog`, `clouds`, `showers`, `haze`, `fog`, `snow`, `dust`...) drawn from a field's tiers with an episode's
## number, every number a roll in a sane range, dressed into the world by its [EnvironmentPart] beside the note's own.
##
## A field of air is a file of `data/draws/` named `air_*` ([Draws]): its `gives` are its TIERS, drawn in order, each some
## elements by kind (`{"low_fog": {...}}`; `{"many": [lo, hi], "of": {...}}` for several; `null` none: an element some episodes
## have and others not), an element's properties as its kind's fields take them, the rest rolled from its number. A land field is
## a file named `land_*` whose one tier gives a land ([Landform]).
##
## An episode is seen through the field its `distributions.json` names (`seen.air`: a field's key, or tiers written for it), else
## one drawn by its number ([method elements_of]); it stands on the land `seen.land` names (a land field's key, or a land written
## for it), else on level ground ([method land_of]).
##
## Test: tests/world/air_field_unit.gd.

## The files of `data/draws/` that are fields of air begin so, and those that are lands.
const PREFIX := "air_"
const LAND_PREFIX := "land_"


## The tiers [param gives] (a field's) drawn with [param seed], salted [param salt]: each tier by its own generator, so a tier
## changed moves no other; every element `{kind, seed, ...}` its kind's, numbered for the episode. What had to change is said in
## [param notes].
static func drawn(gives: Dictionary, salt: String, seed: int, notes := PackedStringArray()) -> Array:
	var out: Array = []
	for tier: Variant in gives:
		if String(tier).begins_with("//"):
			continue
		var got: Variant = Draws.drawn(gives[tier], Draws.rng(salt, seed, String(tier)))
		if not (got is Dictionary):
			if got != null:
				notes.append("%s: a tier draws no elements - left out" % String(tier))
			continue
		for kind: Variant in got:
			var k := String(kind)
			var v: Variant = (got as Dictionary)[kind]
			if v == null:
				continue
			var row: Dictionary = Surroundings.KINDS.get(k, {})
			if row.is_empty() or String(row.get("group", "")) != "air":
				notes.append("%s: \"%s\" is no element of the air - left out" % [String(tier), k])
				continue
			var each: Array = v if v is Array else [v]
			for j in each.size():
				var el: Dictionary = (each[j] as Dictionary).duplicate() if each[j] is Dictionary else {}
				el["kind"] = k
				el["seed"] = absi(hash([seed, salt, String(tier), k, j])) % 1000000
				out.append(el)
	return out


## What field [param key] draws with [param seed]; [] where there is no such field.
static func of(key: String, seed: int, notes := PackedStringArray()) -> Array:
	if not files().has(key):
		return []
	var row := Data.read("draws", key, Draws.SCHEMA)
	return drawn(row["gives"], String(row["salt"]), seed, notes)


## Every field of air there is ([param prefix] another kind of field's: [constant LAND_PREFIX]): its key and its label.
static func files(prefix := PREFIX) -> Dictionary:
	var out := {}
	for key: String in Data.keys("draws"):
		if key.begins_with(prefix):
			out[key] = String(Data.read("draws", key, Draws.SCHEMA)["label"])
	return out


## Every field of air (or of [param prefix]) as its chooser is told: `[{key, label, blurb}]`, by key.
static func told(prefix := PREFIX) -> Array:
	var out: Array = []
	var keys := files(prefix).keys()
	keys.sort()
	for key: String in keys:
		var row := Data.read("draws", key, Draws.SCHEMA)
		out.append({"key": key, "label": String(row["label"]), "blurb": String(row["blurb"])})
	return out


## What is wrong with `seen.air` [param air], a line each: a field there is none of, tiers that cannot be drawn.
static func problems(air: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if air is String:
		if not files().has(air):
			out.append("seen.air: \"%s\" is no field (%s)" % [air, ", ".join(PackedStringArray(files().keys()))])
	elif air is Dictionary:
		for tier: Variant in air:
			var why := Draws.why_not((air as Dictionary)[tier], PackedStringArray(), "seen.air." + String(tier))
			if not why.is_empty():
				out.append(why)
	elif air != null:
		out.append("seen.air: a field's key, or tiers of the elements it gives")
	return out


## What is wrong with `seen.land` [param land], a line each: a land field there is none of, a land that is not one.
static func land_problems(land: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if land is String:
		if not files(LAND_PREFIX).has(land):
			out.append("seen.land: \"%s\" is no land (%s)" % [land, ", ".join(PackedStringArray(files(LAND_PREFIX).keys()))])
	elif land is Dictionary:
		var why := Draws.why_not(land, PackedStringArray(), "seen.land")
		if not why.is_empty():
			out.append(why)
		else:
			out.append_array(Landform.problems(Draws.drawn(land, Draws.rng("own land", 0, "land")), "seen.land"))
	elif land != null:
		out.append("seen.land: a land field's key, or a land ({shape, height, size, ...})")
	return out


## The elements an episode whose `distributions.json` is [param file] is seen through, drawn with its number [param seed]: the
## field it names in `seen.air` (a key, or tiers of its own), else one of every field, chosen by the number.
static func elements_of(file: Variant, seed: int, notes := PackedStringArray()) -> Array:
	var named: Variant = _seen(file).get("air")
	if named is Dictionary:
		return drawn(named, "own air", seed, notes)
	var keys := files().keys()
	keys.sort()
	if named is String and files().has(named):
		return of(String(named), seed, notes)
	if named != null:
		notes.append("seen.air names no field (%s) - one is chosen" % ", ".join(PackedStringArray(keys)))
	if keys.is_empty():
		return []
	return of(String(keys[posmod(hash([seed, "air field"]), keys.size())]), seed, notes)


## The row of an episode's own ([EpisodeOwn]) that keeps what a hand set on the air its place brings: `{key: {on, <values>}}`,
## each under its key ([method key_of]).
const TUNED := "environment.air"
## ...and what the environment's block hands a playing show of it.
const HERE := "air_here"


## What element [param i] of [param elements] is kept under: its kind and how many of its kind come before it.
static func key_of(elements: Array, i: int) -> String:
	var kind := String((elements[i] as Dictionary)["kind"])
	var n := 0
	for j in i:
		n += int(String((elements[j] as Dictionary)["kind"]) == kind)
	return "%s:%d" % [kind, n]


## Air [param elements] as a hand has it ([param how], [constant TUNED]): each with what is set on it over its own, one not `on`
## left out.
static func tuned(elements: Array, how: Variant) -> Array:
	var set := DataPath.record(how)
	if set.is_empty():
		return elements
	var out: Array = []
	for i in elements.size():
		var said := DataPath.record(set.get(key_of(elements, i)))
		if said.get("on", true) == false:
			continue
		var el: Dictionary = elements[i]
		out.append(el.merged(Roll.clean(Surroundings.fields_of(String(el["kind"])), said), true))
	return out


## The air an episode whose `distributions.json` is [param file] brings by itself, beside the Environment card's elements, so that
## nothing is seen in it that is listed nowhere: `{key, name, line, tip, on, fields, values}` each, as a hand has it ([param own],
## the episode's own rows). A length is the place's, told where it is laid out, never here.
static func listed(file: Variant, seed: int, own: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var how := DataPath.record(own.get(TUNED))
	var all := elements_of(file, seed)
	for i in all.size():
		var key := key_of(all, i)
		var said := DataPath.record(how.get(key)).duplicate()
		var on: bool = said.get("on", true) != false
		said.erase("on")
		var el := Surroundings.element((all[i] as Dictionary).merged(said, true))
		if el.is_empty():
			continue
		var fields := {}
		var shows := Surroundings.shown_of(Surroundings.element(all[i]))
		var has := Surroundings.set_of(Surroundings.element(all[i]))
		for k: String in shows:
			if (shows[k] as Dictionary).has("length"):
				continue
			fields[k] = shows[k]
			# (unset, it is as the place has it)
			if has.has(k):
				(fields[k] as Dictionary)["default"] = has[k]
		out.append({"key": key, "name": Registry.label(Surroundings.KINDS, String(el["kind"])),
			"line": Surroundings.line_of(el) if not fields.has("density") else "%d%% thick" % roundi(float(el.get("density",
				(fields["density"] as Dictionary).get("default", 0.0))) * 100.0),
			"tip": Registry.blurb(Surroundings.KINDS, String(el["kind"])), "on": on, "fields": fields, "values": said})
	return out


## Air [param elements] (as [method elements_of] gives them) under sky [param sky] ([SkyField]; {}: as they are): mist takes the
## color of the sky it is seen against and hides little, and the veil toward the horizon is left to the sky's own haze.
static func under(elements: Array, sky: Dictionary) -> Array:
	if sky.is_empty():
		return elements
	var out: Array = []
	for e: Dictionary in elements:
		var own := e.duplicate()
		if String(own["kind"]) == "low_fog":
			own["color"] = "#" + Color.html(String(own.get("color", sky["horizon"]))).lerp(Color.html(String(sky["horizon"])),
				0.8).to_html(false)
			# (one told the most it may hide is as heavy as it is written: a morning's fog, a bank off the sea)
			if not own.has("most"):
				own["density"] = float(own.get("density", 0.1)) \
					* (VEIL_LEFT if float(own.get("height", 0.0)) > VEIL_FROM else MIST_LEFT)
				own["most"] = MIST_MOST
		out.append(own)
	return out


## Fog lying deeper than this (cm) is a veil over everything, and how much of it is left under a sky, whose haze is its own.
const VEIL_FROM := 15.0
const VEIL_LEFT := 0.15
## ...and of the mist in the low places, which the sun lights.
const MIST_LEFT := 0.35
## The most any of it hides of what is behind it, where its field says nothing: lit by a sun it is bright, and a hollow it lies in
## is deep.
const MIST_MOST := 0.3


## The land an episode whose `distributions.json` is [param file] stands on, drawn with its number [param seed]: the land field
## `seen.land` names, or the land written there (its numbers may be rolls), [param color] where it says none; {} for level ground.
static func land_of(file: Variant, seed: int, color := "#0b0d12", notes := PackedStringArray()) -> Dictionary:
	var named: Variant = _seen(file).get("land")
	var raw: Variant = null
	if named is String:
		if files(LAND_PREFIX).has(named):
			var row := Data.read("draws", String(named), Draws.SCHEMA)
			var got: Variant = Draws.drawn(row["gives"], Draws.rng(String(row["salt"]), seed, "land"))
			raw = (got as Dictionary).get("land") if got is Dictionary else null
		else:
			notes.append("seen.land: \"%s\" is no land - level ground" % named)
	elif named is Dictionary:
		raw = Draws.drawn(named, Draws.rng("own land", seed, "land"))
	return Landform.sanitize(raw, color) if raw is Dictionary else {}


static func _seen(file: Variant) -> Dictionary:
	var seen: Variant = (file as Dictionary).get("seen") if file is Dictionary else null
	return seen if seen is Dictionary else {}
