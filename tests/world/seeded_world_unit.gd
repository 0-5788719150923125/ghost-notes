extends "res://tests/unit_ok_case.gd"

## A world from a number (src/world/seeded_world.gd): a unit of tests/world/world_units_check.gd (`-- --only=seeded_world_unit`)
##
## - every kind of data/worlds/ reads: each value can be drawn from the names before it, each `{name}` of a law is drawn (control:
##   a name nothing is drawn under is said, by where it is).
## - over many numbers every world of every kind holds: a place its own checks find nothing wrong with, and nothing drawn is
##   outside the range written for it.
## - no two of them are alike in what they are made of: of all the numbers, nearly every one has colors, sizes, a camera's way and
##   sounds (each heard as it is drawn, nothing of it put right) that no other has, and nothing drawn is the same in all of them
##   (control: a kind that draws one thing only is told so).
## - a number draws the same world again, another number another; one range changed moves nothing drawn before or beside it.
## - a code is its kind and number, there and back (control: a kind alone, or a number that is none, is no code), and one handed
##   out goes on being read whatever other kinds there are.
## - a kind that brings props has each whole in its file, its materials with it, what is written of it over the prop's own
##   (control: one drawn as nothing is not there), and its step is found by the format and the step it is for (control: none for
##   another).
## - a law broken is drawn again, and what was refused is said; one no draw can hold gives no world, never a broken one (control:
##   the same kind with the law it can hold).
## - a map whose `when` comes to nothing is left out (control: with it above 0, it is there), and warps go on as written.
## - what is hung on the middle of another thing and turned by a routine (a mill's sails, a turbine's blades) hangs before its
##   face whichever way that faces (control: one put out by a fixed step is off it).
## - a kind made of parts draws each by itself: every part of data/world_parts/ is some kind's and most come up in so many
##   numbers, and two writing a row of one key write one row (control: a part there is none of is said).

const NUMBERS := 60
const SMALL := {"label": "A row", "blurb": "", "salt": "small", "triangles": 1000, "stands": {},
	"draws": {"many": {"roll": [2, 6], "whole": true}, "apart": {"roll": [1.0, 3.0]}, "wide": {"formula": "many * apart"}},
	"holds": [{"what": "it is wide enough", "formula": "wide - 6"}],
	"gives": {"title": "x", "distributions": [
		{"key": "posts", "members": [{"thing": "barrel", "variants": 2, "warps": [{"use": "taper", "by": {"roll": [0.0, 0.5]}}]}],
			"layout": {"use": "one", "at": [{"drawn": "wide"}, 0]}, "law": {"h": "{apart} * 2", "turn": "r1 * 360"}},
		{"key": "extra", "when": "many - 4", "members": [{"thing": "crate"}], "layout": {"use": "one"}, "law": {}}]}}


## Codes people hold, and the number each is of its kind.
const HANDED := {"8TZM-9X74-CMA7": 335, "YZN7-PQGS-DMRW": 336, "EKS0-0ZZP-Y7KP": 365811119}
## What of a file is its own for each number, by where it is: a place's, and a set's.
const SET_PARTS := [["top", ["top"]], ["laid", ["layers"]], ["light", ["light"]], ["things", ["things"]]]
const PARTS := [["colors", ["colors", "sets"]], ["land", ["seen", "land"]], ["sizes", ["distributions"]],
	["camera", ["world", "passes", "ways"]], ["sounds", ["heard", "sounds"]]]


func _note(seen: Dictionary, what: String, value: Variant) -> void:
	(seen.get_or_add(what, {}) as Dictionary)[JSON.stringify(value)] = true


func _still(seen: Dictionary) -> PackedStringArray:
	return PackedStringArray(seen.keys().filter(func(k: String) -> bool: return (seen[k] as Dictionary).size() < 2))


func _init() -> void:
	_codes()
	var drawn_parts := {}
	for key in Data.keys("worlds"):
		var kind := Data.read("worlds", key, SeededWorld.SCHEMA)
		var wrong := SeededWorld.problems(kind)
		_ok(wrong.is_empty(), "%s: every value of it can be drawn (%s)" % [key, "; ".join(wrong)])
		var lost := PackedStringArray()
		var redrawn := 0
		var out_of := PackedStringArray()
		var seen := {}
		var unheard := PackedStringArray()
		var place := String(kind["step"]) == SeededWorld.STEP
		var parts := PARTS if place else SET_PARTS
		for seed in range(1, NUMBERS + 1):
			var w := SeededWorld.of(kind, key, seed)
			redrawn += w.draw
			if w.file.is_empty():
				lost.append("%d: %s" % [seed, "; ".join(w.refused)])
			if place:
				SoundField.heard_of(w.file, seed, unheard)
			for part: Array in parts:
				var got: Variant = DataPath.at(w.file, part[1])
				_note(seen, part[0], got if not got is String else [got, seed])   # (a field by its key is drawn by the number)
			for p in w.parts:
				drawn_parts[p] = true
				_note(seen, "parts", w.parts)
			for name: String in kind["draws"]:
				_note(seen, name, w.names[name])
				var v: Variant = kind["draws"][name]
				if v is Dictionary and Draws.form_of(v as Dictionary) == "roll" and (float(w.names[name]) < float(v["roll"][0])
						or float(w.names[name]) > float(v["roll"][1])):
					out_of.append("%d %s" % [seed, name])
		_ok(lost.is_empty(), "%s: every one of %d numbers is a world (%s)" % [key, NUMBERS, "; ".join(lost.slice(0, 3))])
		_ok(redrawn <= NUMBERS, "...drawn again less than once each (%d)" % redrawn)
		_ok(out_of.is_empty(), "...nothing drawn outside its range (%s)" % ", ".join(out_of))
		_ok(unheard.is_empty(), "...its sounds heard as they are drawn (%s)" % "; ".join(unheard.slice(0, 4)))
		var alike := parts.filter(func(p: Array) -> bool: return (seen[p[0]] as Dictionary).size() < NUMBERS * 0.9)
		_ok(alike.is_empty(), "...each with %s of its own (%s)" % [", ".join(parts.map(func(p: Array) -> String: return p[0])),
			alike])
		var still := _still(seen)
		_ok(still.is_empty(), "...and nothing drawn the same in all of them (%s)" % ", ".join(still))
		var again := SeededWorld.of(kind, key, 7)
		_ok(again.file == SeededWorld.of(kind, key, 7).file and again.file != SeededWorld.of(kind, key, 8).file,
			"...the same again from the same number, another from another")
		var unread := range(1, 400).filter(func(n: int) -> bool:
			return SeededWorld.read_code(SeededWorld.code(key, n * 2654435)) != {"kind": key, "seed": n * 2654435})
		_ok(unread.is_empty(), "...its code says which it is, the largest numbers' too (%s)" % [unread])

	_parts(drawn_parts)
	_hung()
	_brought()
	var one_thing := {}
	for seed in NUMBERS:
		_note(one_thing, "always", 4)
		_note(one_thing, "drawn", seed % 3)
	_ok(_still(one_thing) == PackedStringArray(["always"]), "control: what never changes is found")

	var torn := SMALL.duplicate(true)
	torn["gives"]["distributions"][0]["law"]["h"] = "{aprt} * 2"
	_ok(SeededWorld.problems(SMALL).is_empty()
		and "".join(SeededWorld.problems(torn)).contains("law.h: nothing is drawn under \"aprt\""),
		"control: a name nothing is drawn under is said, by where it is (%s)" % [SeededWorld.problems(torn)])

	var moved := SMALL.duplicate(true)
	moved["draws"]["apart"] = {"roll": [1.0, 9.0]}
	var one := SeededWorld.names_of(SMALL, 5)
	var other := SeededWorld.names_of(moved, 5)
	_ok(one["many"] == other["many"] and one["apart"] != other["apart"], "a range changed moves its own number alone")

	var refused := 0
	var narrow := 0
	var with_extra := 0
	var as_told := true
	for seed in range(1, NUMBERS + 1):
		var w := SeededWorld.of(SMALL, "small", seed)
		refused += w.refused.size()
		if w.file.is_empty() or float(w.names["wide"]) < 6.0:
			narrow += 1
			continue
		var rows: Array = w.file["distributions"]
		with_extra += int(rows.size() == 2)
		as_told = as_told and (rows.size() == 2) == (int(w.names["many"]) > 4)
		as_told = as_told and rows[0]["members"][0]["warps"][0]["by"] == {"roll": [0.0, 0.5]}
	_ok(refused > 0 and narrow == 0, "one that breaks a law is drawn again, and said (%d refused, %d let by)" % [refused, narrow])
	_ok(as_told and with_extra > 0 and with_extra < NUMBERS,
		"a `when` of nothing is left out, warps as written (%d of %d have it)"
		% [with_extra, NUMBERS])
	var never := SMALL.duplicate(true)
	never["holds"][0]["formula"] = "wide - 600"
	var none := SeededWorld.of(never, "small", 5)
	_ok(none.file.is_empty() and none.refused.size() == SeededWorld.TRIES, "one no draw can hold is no world (%d refused)"
		% none.refused.size())
	quit(1 if _fails > 0 else 0)


func _parts(drawn_parts: Dictionary) -> void:
	var may := {}
	for key in Data.keys("worlds"):
		for p in SeededWorld.parts_in(Data.read("worlds", key, SeededWorld.SCHEMA)):
			may[p] = true
	var never := Array(Data.keys("world_parts")).filter(func(p: String) -> bool: return not may.has(p))
	_ok(never.is_empty(), "every part of data/world_parts/ is some kind's (%s)" % [never])
	_ok(drawn_parts.size() >= may.size() * 0.8, "most of them are drawn in %d numbers (%d of %d)"
		% [NUMBERS, drawn_parts.size(), may.size()])
	var under := {"rows": [{"key": "a", "law": [{"name": "h", "formula": "1"}, {"name": "keep", "formula": "1"}]}],
		"land": {"size": 4, "paint": {"x": 1}}}
	var over := {"rows": [{"key": "b"},
		{"key": "a", "layout": {"use": "grid"}, "law": [{"name": "keep", "formula": "0"}, {"name": "w", "formula": "h"}]}],
		"land": {"paint": {"y": 2}, "size": 5}}
	var both: Dictionary = SeededWorld.joined(under, over)
	_ok(both["rows"]
		== [{"key": "a", "law": [{"name": "h", "formula": "1"}, {"name": "keep", "formula": "0"}, {"name": "w", "formula": "h"}],
		"layout": {"use": "grid"}}, {"key": "b"}]
		and both["land"] == {"size": 5, "paint": {"x": 1, "y": 2}},
			"two parts' rows of one key are one row, a term said again said over, and the rest beside it (%s)" % [both])
	_ok(under["rows"][0]["law"].size() == 2 and SeededWorld.joined({"at": [1, 2]}, {"at": [3, 4]}) == {"at": [3, 4]},
		"control: a pair of numbers is taken whole, and what was laid over is as it was")
	var made_of := SMALL.duplicate(true)
	made_of["parts"] = ["light_day", {"one_of": [["light_day", 1]]}, {"one_of": [[null, 1]]}]
	var w := SeededWorld.of(made_of, "small", 5)
	_ok(w.parts == PackedStringArray(["light_day"]) and String(DataPath.at(w.file, ["seen", "sky"])) == "sky_clear_day"
		and w.names.has("night"),
		"a part's names and its share are the world's, one drawn twice laid once (%s)" % [w.parts])
	_ok(w.names["many"] == SeededWorld.of(SMALL, "small", 5).names["many"], "...and what the kind draws is as it was without")
	made_of["parts"] = ["no_such_part"]
	_ok("".join(SeededWorld.problems(made_of)).contains("no_such_part"), "control: a part there is none of is said")
	var town := Data.read("worlds", "town", SeededWorld.SCHEMA)
	_ok(SeededWorld.parts_in(town).size() > 40, "a town may be made of %d parts" % SeededWorld.parts_in(town).size())


# Every row turned by a routine on the middle of another, in every world and part, over hosts facing every way.
func _hung() -> void:
	var found := PackedStringArray()
	var off := PackedStringArray()
	for shelf: String in ["worlds", "world_parts"]:
		for key in Data.keys(shelf):
			var gives: Dictionary = (Data.read(shelf, key) as Dictionary).get("gives", {})
			var turned := (gives.get("routines", []) as Array).filter(func(r: Variant) -> bool:
				return r is Dictionary and String((r as Dictionary).get("use", "")) == "mill_sails").map(
				func(r: Dictionary) -> String: return String(r["of"]))
			for row: Dictionary in gives.get("distributions", []):
				var lay: Variant = row.get("layout")
				if not lay is Dictionary or String((lay as Dictionary).get("where", "")) != "middle":
					continue
				if turned.has(String(row["key"])):
					found.append(key)
					if _off_face(row["law"]) > 0.02:
						off.append("%s %s" % [key, row["key"]])
	_ok(found.size() >= 3 and off.is_empty(), "what turns on another hangs before its face, whichever way it faces (%s; off: %s)"
		% [", ".join(found), ", ".join(off)])
	_ok(_off_face({"dx": "-2.8", "dz": "6.4"}) > 0.3, "control: put out by a fixed step, it is off it")


# How far aside of its host's facing a row by `law` hangs at worst (a share of how far out it is), over hosts facing every way.
static func _off_face(law: Dictionary) -> float:
	var worst := 0.0
	var said := law.keys().map(func(k: String) -> Dictionary: return {"name": k, "formula": String(law[k])})
	for facing in range(0, 360, 30):
		var file := {"distributions": [
			{"key": "host", "members": [{"thing": "barrel"}], "layout": {"use": "one"}, 
				"law": [{"name": "h", "formula": "27"}, {"name": "turn", "formula": str(facing)}]},
			{"key": "hung", "members": [{"thing": "crate"}], "layout": {"use": "on", "of": "host", "where": "middle"},
				"law": said}]}
		var box := AABB(Vector3(-0.1, 0.0, -0.1), Vector3(0.2, 0.3, 0.2))
		var placed := Distribution.work(Distribution.rows_of(file), {Distribution.variant_key("barrel", 0, "host"): box,
			Distribution.variant_key("crate", 0, "hung"): box}, 7)
		var out := placed[1].at[0] - placed[0].at[0]
		var ahead := Vector2(sin(deg_to_rad(facing)), cos(deg_to_rad(facing)))
		if out.length() < 0.1:
			return INF           # (not put out at all: the law was not read)
		worst = maxf(worst, (out - ahead * out.length()).length() / maxf(out.length(), 0.001))
	return worst


func _brought() -> void:
	var kind := SMALL.duplicate(true)
	kind.merge({"step": "table", "format": "table", "brings": [{"prop": "mug", "place": "left", "turn": {"roll": [5, 5]}},
		{"prop": "mug", "when": "many - 99"}, {"prop": "mug", "place": "right"}]})
	var w := SeededWorld.of(kind, "small", 5)
	var things: Array = w.file["things"]
	_ok(things.size() == 2 and things[0]["place"] == "left" and is_equal_approx(float(things[0]["turn"]), 5.0)
		and things[1]["name"] != things[0]["name"],
		"what it brings stands in it, each where it is put; one drawn as nothing does not (%d)" % things.size())
	var bare := things.filter(func(t: Dictionary) -> bool: return (t["parts"] as Array).any(func(p: Dictionary) -> bool:
		return not (w.file["materials"] as Dictionary).has(p["material"])))
	_ok(bare.is_empty(), "...with all it is made of")
	var got: Variant = SeededWorld.drawn("table", "table", 7)
	_ok(got is Dictionary and got["keeps"] == SeededWorld.made("table", 7).file and got["beside"][EpisodeUsed.WORLD]["code"]
		== SeededWorld.code("table", 7),
		"a step is drawn by the kind that is for it, how beside it")
	_ok(SeededWorld.drawn("table", "acts", 7) == null, "control: none is for another step")


func _codes() -> void:
	var lost := HANDED.keys().filter(func(c: String) -> bool: return SeededWorld.read_code(c) != {"kind": "village", "seed": HANDED[c]})
	_ok(lost.is_empty(), "the codes people hold are read (%s)" % [lost])
	var kind := Data.keys("worlds")[0]
	var one := SeededWorld.code(kind, 335)
	_ok(RegEx.create_from_string("^[0-9A-HJKMNP-TV-Z]{4}(-[0-9A-HJKMNP-TV-Z]{4}){2}$").search(one) != null,
		"a code is twelve letters and digits (%s)" % one)
	var next := SeededWorld.code(kind, 336)
	var alike := range(one.length()).filter(func(i: int) -> bool: return one[i] != "-" and one[i] == next[i]).size()
	_ok(alike <= 4, "the next number's looks nothing like it (%s: %d of 12 the same)" % [next, alike])
	for text: String in ["  %s\n" % one.to_lower(), one.replace("-", ""), "ghost-notes -- --world " + one, "`%s`." % one,
			one.replace("0", "O").replace("1", "l")]:
		_ok(SeededWorld.read_code(text) == {"kind": kind, "seed": 335}, "\"%s\" says it" % text.c_escape())
	for text: String in ["", kind, "335", "village-335", one + "-" + one.left(4)]:
		_ok(SeededWorld.read_code(text).is_empty() and SeededWorld.code_fault(text).contains("no world's code"),
			"control: \"%s\" is no code" % text)
	var caught := 0
	var tried := 0
	for i in one.length():
		for c in SeededWorld.ALPHABET:
			if one[i] != "-" and c != one[i]:
				tried += 1
				caught += int(SeededWorld.code_fault(one.left(i) + c + one.substr(i + 1)).contains("mistyped"))
	_ok(caught >= tried - 3, "one letter wrong is caught (%d of %d)" % [caught, tried])
	_ok(SeededWorld.seed_of("run 7") == SeededWorld.seed_of("run 7") and SeededWorld.seed_of("run 7")
		!= SeededWorld.seed_of("run 8")
		and SeededWorld.seed_of("335") == 335 and SeededWorld.seed_of("") != SeededWorld.seed_of(""),
		"words stand for a number, the same for the same; none is a new one each time")
