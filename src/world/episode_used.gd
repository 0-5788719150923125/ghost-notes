extends RefCounted
class_name EpisodeUsed

## EpisodeUsed - how an episode was made, read off what its steps kept, as a person is shown it on its entry ([Used], [UsedList]):
## what its producer planned, the numbers it was handed to start from, the crowd round it and how that crowd is sampled, the place
## and the layout, settings and law each of its rows was laid by, and what its air is made of.
##
## Each is a gatherer its pipeline's `card` names under `used` (data/pipelines/), handed what the step kept: `[]` where it kept
## nothing. EVERY ROW COMES FROM THE TABLE ITS SETTING IS HELD TO - data/forms/, [constant Crowd.FIELDS], [constant
## CrowdMix.ROWS], [constant Layouts.REGISTRY], [method Surroundings.fields_of] - so a field added there is shown here.
##
## Test: tests/world/episode_used_unit.gd.

## What a plan's form has that is edited on the entry itself.
const NAMED := ["episode_title", "hook"]
## What an episode drawn from a code keeps of how, in its folder.
const WORLD := "world.json"


## The parts of what [param plan] holds: the plan, how its cards are handled where it deals any, and the numbers it began from.
static func planned(plan: Variant) -> Array[Used]:
	var out: Array[Used] = []
	if not plan is Dictionary or (plan as Dictionary).is_empty():
		return out
	var p: Dictionary = plan
	var part := Used.new("plan", "Plan", "Who it is for, what happens, how it runs", "What the producer planned.")
	_take(part, Data.read("forms", "episode"), p)
	if p.has("format"):
		part.say("format", "Format", Registry.label(Format.REGISTRY, String(p["format"])), "What it is shown in.")
	var form := Data.read("forms", "plan").duplicate()
	for named: String in NAMED:
		form.erase(named)
	_take(part, form, p)
	out.append(part)
	var staging: Variant = p.get("staging")
	if staging is Dictionary and String((staging as Dictionary).get("source", "none")) != "none":
		var dealt := Used.new("staging", "Cards", "Where they come from and how they are handled",
			"How the plan has its cards handled.")
		_take(dealt, Data.read("forms", "staging"), staging as Dictionary)
		out.append(dealt)
	var dice: Variant = p.get("dice")
	if dice is Dictionary and not (dice as Dictionary).is_empty():
		var drawn := Used.new("dice", "Drawn numbers", "What its number handed the producer to start from",
			"Drawn from the episode's own number, so no two episodes begin in the same place.")
		_take(drawn, Data.read("forms", "dice"), dice as Dictionary)
		out.append(drawn)
	return out


## Crowd [param kept] (the step's `{crowd, lines}`) of the episode in folder [param dir], heard as [param mix] has it
## ([CrowdMix], the Distributions card's): which crowd, its dials, and how each of its tiers is sampled.
static func crowd(kept: Variant, dir: String, mix: Variant) -> Array[Used]:
	var out: Array[Used] = []
	var dials: Dictionary = mix if mix is Dictionary else {}
	var own: Dictionary = kept if kept is Dictionary else {}
	var which := Crowd.heard(own, dials)
	if which.is_empty() or EpisodeOwn.crowdless(dir):
		return out
	var voices: Array = []
	for c: Variant in ChorusBank.said(dir).get("copies", []):
		if c is Dictionary and String((c as Dictionary).get("key", "")) == ChorusBank.OWN:
			voices = (c as Dictionary).get("voices", [])
	var tiers := CrowdCard.tiers_of(voices)
	var drawn := {}
	for t: String in tiers:
		drawn[t] = int((tiers[t] as Dictionary)["n"])
	var crowds := Crowd.files()
	var said := PackedStringArray([String(crowds[which])])
	if not voices.is_empty():
		said.append("%d voices" % voices.size())
	var lines: Array = own.get("lines", []) if own.get("lines") is Array else []
	if not lines.is_empty():
		said.append("%d lines" % lines.size())
	var part := Used.new("crowd", "Crowd", " · ".join(said), "The people overheard round it, and how their voices are sampled.")
	part.set_row("crowd", {"type": "choice", "label": "Crowd", "options": crowds.keys(), "labels": crowds,
		"blurb": "Which crowd its voices are drawn from."}, which)
	for table: Dictionary in [CrowdMix.ROWS, CrowdMoves.ROWS]:
		for k: String in table:
			part.set_row(k, table[k] as Dictionary, dials.get(k))
	part.under = Crowd.used(which, drawn)
	out.append(part)
	return out


## The place in [param file] (a `distributions.json`), and every row it was laid out by.
static func place(file: Variant) -> Array[Used]:
	var out: Array[Used] = []
	if file is Dictionary and not Distribution.rows_of(file).is_empty():
		out.append(_place("place", "Place", file as Dictionary))
		var through: Variant = (file as Dictionary).get("through")
		if through is Dictionary and not Distribution.rows_of(through).is_empty():
			out.append(_place("through", "Seen through it", through as Dictionary, _scaled(file as Dictionary)))
	return out


## The world drawn from a code that the episode in folder [param dir] is ([SeededWorld]): its code, what drew it and when, and
## under it every value that was drawn, by the name its kind draws it under.
static func world(dir: String) -> Array[Used]:
	var out: Array[Used] = []
	var path := dir.path_join(WORLD)
	var kept: Variant = Files.held(path, Episode.json_at) if FileAccess.file_exists(path) else null
	if not kept is Dictionary:
		return out
	var w: Dictionary = kept
	var part := Used.new("world", "World", String(w.get("code", "")), "Drawn from its code alone, with no agent.")
	part.copies = String(w.get("code", ""))
	part.copy_label = "Copy code"
	part.copy_tip = "The world as it was first drawn, to paste on a notes list: what was changed since is this note's alone."
	part.say("code", "Code", String(w.get("code", "")), "Paste it on the notes list, and the same version draws the same place.")
	part.say("kind", "Kind", String(w.get("kind", "")).capitalize(), "The kind of world it is.")
	part.say("parts", "Made of", ", ".join((w.get("parts", []) as Array).map(func(p: String) -> String:
		return String(SeededWorld.piece_of(p)["label"]) if Data.has("world_parts", p) \
			else p)), "The parts it drew, each with any of the others.")
	part.say("seed", "Seed", Used.plain(w.get("seed", "")), "The number everything in it is drawn from.")
	part.say("says", "What it is", String(w.get("says", "")), "In a sentence.")
	part.say("build", "Drawn by", String(w.get("build", "")).left(7) if not String(w.get("build", "")).is_empty()
		else "a development build", "The version of Ghost Notes that drew it. Another may draw another place from the same code.")
	part.say("at", "Drawn on", Time.get_datetime_string_from_unix_time(int(w.get("at", 0)), true).left(16) + " UTC" if w.has("at")
		else "", "When.")
	part.say("refused", "Refused first", "; ".join(PackedStringArray(w.get("refused", []))),
		"What it drew before that broke a law of its kind, each drawn again.")
	var drawn: Dictionary = w.get("drawn", {}) if w.get("drawn") is Dictionary else {}
	var names := Used.new("drawn", "What was drawn", "%d values" % drawn.size(),
		"Each by the name its kind of world draws it under.")
	for k: String in drawn:
		names.say(k, k.replace("_", " ").capitalize(), _said(drawn[k]))
	part.under.append(names)
	out.append(part)
	return out


static func _said(v: Variant) -> String:
	return ", ".join(PackedStringArray((v as Array).map(_said))) if v is Array else Used.plain(v)


static func _scaled(file: Dictionary) -> bool:
	return file.get("world") is Dictionary and (file["world"] as Dictionary).has("scale")


# ([param round]: whether the world it is seen through is in true lengths, which its own then are)
static func _place(key: String, label: String, file: Dictionary, round := false) -> Used:
	var rows := Distribution.rows_of(file)
	var by := {}
	for r: Dictionary in rows:
		by[_layout_of(r).get("use", "")] = true
	var part := Used.new(key, label, "%d rows laid by %d layout%s" % [rows.size(), by.size(), "" if by.size() == 1 else "s"],
		"What stands there, and the layout each kind of thing was laid by.")
	var world: Dictionary = file["world"] if file.get("world") is Dictionary else {}
	var other: Variant = file.get("set_in")
	if other is Dictionary:
		part.say("set_in", "Set in", "a shared drawing" if (other as Dictionary).get("drawn", false) == true
			else "episode #%s" % Used.plain((other as Dictionary).get("episode", 0)),
			"The episode whose place this one is in; the rows here are what it adds.")
	part.say("bent", "Bent", "Onto a ribbon" if world.has("ribbon") else "", "Whether the world is bent.")
	for of: Array in [["heard", "sounds", "Sounds", "What it is heard in."], ["seen", "air", "Air", "What it is seen through."]]:
		var said: Variant = (file[of[0]] as Dictionary).get(of[1]) if file.get(of[0]) is Dictionary else null
		part.say(String(of[1]), String(of[2]), _drawn_label(said), String(of[3]))
	var colors: Dictionary = file["colors"] if file.get("colors") is Dictionary else {}
	part.say("palette", "Palette", String(ColorSets.files().get(String(colors.get("palette", "")), "")),
		"The sets of colors it is drawn from.")
	var scaled := round or _scaled(file)
	var routines: Array = file["routines"] if file.get("routines") is Array else []
	part.more = func() -> Array[Used]:
		var each: Array[Used] = []
		for r: Dictionary in rows:
			each.append(row_used(r, scaled, routines))
		return each
	return part


## Row [param row] of a place: its layout and every setting of it, then its law, a formula a row. Its lengths are meters where the
## place is [param scaled] ([TrueLengths]), else its model's centimeters; [param routines] are the place's.
static func row_used(row: Dictionary, scaled: bool, routines: Array = []) -> Used:
	var lay := _layout_of(row)
	var use := String(lay.get("use", ""))
	var layout: Dictionary = Layouts.REGISTRY.get(use, {})
	var name := String(row.get("label", ""))
	var part := Used.new(String(row.get("key", "")), name if not name.is_empty() else String(row.get("key", "")).capitalize(),
		String(layout.get("label", use)), String(layout.get("blurb", "")))
	part.say("layout", "Layout", String(layout.get("label", use)), String(layout.get("blurb", "")))
	var fields: Dictionary = layout.get("fields", {})
	for f: String in fields:
		var field: Dictionary = fields[f]
		var v: Variant = lay.get(f, field.get("default"))
		if bool(field.get("length", false)) or String(field.get("type", "")) == "centimeters":
			part.say(f, f.capitalize(), measured(v, scaled), String(field.get("blurb", "")))
		else:
			part.set_row(f, field, v)
	part.set_row("most", {"type": "text", "label": "At most", "blurb": "The most copies of it."},
		Used.plain(row["most"]) if row.get("most") != null else null)
	for term: Variant in row.get("law", []):
		if term is Dictionary:
			var named := String((term as Dictionary).get("name", ""))
			part.say("law " + named, named, str((term as Dictionary).get("formula", "")),
				String(Distribution.READS.get(named, "a number of its own, read by the terms after it")))
	var colors: Dictionary = row["colors"] if row.get("colors") is Dictionary else {}
	part.say("colors", "Colors", ", ".join(PackedStringArray(colors.keys().map(func(k: Variant) -> String:
		return "%s: %s" % [k, colors[k]]))), "Which set of colors each of its parts is drawn from.")
	part.say("routines", "Routines", ", ".join(PackedStringArray(routines.filter(func(r: Variant) -> bool:
		return r is Dictionary and str((r as Dictionary).get("of", "")) == part.key).map(func(r: Dictionary) -> String:
			return String(r.get("use", "")).replace("_", " ")))), "What goes on in it over and over.")
	return part


## Length or lengths [param v] as a person reads them: meters where [param scaled], else a model's centimeters.
static func measured(v: Variant, scaled: bool) -> String:
	if v is Array:
		return ", ".join(PackedStringArray((v as Array).map(func(x: Variant) -> String: return measured(x, scaled))))
	return Measure.said(float(v) * (1.0 if scaled else 0.01)) if typeof(v) in [TYPE_INT, TYPE_FLOAT] \
		else "" if v == null else Draws.said(v)


## What [param rows] (an episode's own, [EpisodeOwn]) has in its air and its light: a part an element, with every setting of it.
static func air(rows: Variant) -> Array[Used]:
	var out: Array[Used] = []
	var elements: Variant = (rows as Dictionary).get("environment.elements") if rows is Dictionary else null
	if not elements is Array or (elements as Array).is_empty():
		return out
	var part := Used.new("air", "Environment", "", "What is in its light, its air and its sound.")
	var names := PackedStringArray()
	for e: Variant in elements as Array:
		if not e is Dictionary:
			continue
		var kind := String((e as Dictionary).get("kind", ""))
		var row: Dictionary = Surroundings.KINDS.get(kind, {})
		var one := Used.new(kind, String(row.get("label", kind.capitalize())), "", String(row.get("blurb", "")))
		var fields := Surroundings.fields_of(kind)
		for f: String in fields:
			one.set_row(f, fields[f] as Dictionary, (e as Dictionary).get(f))
		names.append(one.label)
		part.under.append(one)
	part.line = ", ".join(names)
	out.append(part)
	return out


static func _take(part: Used, form: Dictionary, from: Dictionary) -> void:
	for k: String in form:
		part.set_row(k, form[k] as Dictionary, from.get(k))


static func _layout_of(row: Dictionary) -> Dictionary:
	return row["layout"] if row.get("layout") is Dictionary else {}


# What a place says it is heard in or seen through: the label of the file of data/draws/ it names, or that it wrote its own.
static func _drawn_label(said: Variant) -> String:
	if said is String and Data.keys("draws").has(said):
		return String(Data.read("draws", String(said), Draws.SCHEMA)["label"])
	return "Its own" if said is Dictionary else ""
