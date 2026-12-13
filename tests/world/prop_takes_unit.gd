extends "res://tests/unit_ok_case.gd"

## prop_takes_unit - one description stands as many things by what it is told ([PropTakes]): a shelf made here and the desk's base
## (data/props/desk_base.prop.json):
##
## - A number written as a formula is worked from what it is told and the terms before it, a `take` is the value itself (a color
##   darkened), and a part whose `when` is nought is left out (control: told otherwise, it stands).
## - What is left untold is at its default; a description with no `takes` comes back as it is.
## - A formula naming nothing it takes, and a `take` of none, are told in words (control: as written, nothing is wrong).
## - EVERY SHIPPED PROP NAMES ONLY SHAPES THERE ARE: one that is none is dropped as it is built, without a word (control: one
##   named here is told).
## - THE DESK'S BASE BUILDS for each base, its top at the underside of a top that thick, its drawers as many as it is told.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_takes_unit`)

const SHELF := {"name": "a shelf",
	"takes": {"boards": {"type": "whole", "default": 3}, "gap": {"type": "number", "default": 30.0},
		"back": {"type": "toggle", "default": true}, "wood": {"type": "color", "default": "#804020"}},
	"terms": [["tall", "boards * gap"]],
	"thing": {"name": "a shelf", "parts": [
		{"shape": "box", "size": [80, 2, 25], "at": [0, 0, 0], "material": "wood",
			"copies": {"line": {"count": {"formula": "boards"}, "step": [0, {"formula": "gap"}, 0]}}},
		{"shape": "box", "size": [80, {"formula": "tall"}, 1], "at": [0, 0, -12], "material": "wood", "when": "back"}]},
	"materials": {"wood": {"kind": "wood", "color": {"take": "wood", "darken": 0.5}}}}


func _init() -> void:
	var own := PropTakes.written(SHELF)
	var open := PropTakes.written(SHELF, {"boards": 5, "back": false})
	var parts: Array = own["thing"]["parts"]
	_ok(parts.size() == 2 and parts[0]["copies"]["line"]["count"] == 3.0 and parts[1]["size"][1] == 90.0 and not own.has("takes"),
		"untold, it stands at its defaults, its terms worked (%s)" % [parts[1]["size"]])
	_ok((open["thing"]["parts"] as Array).size() == 1 and open["thing"]["parts"][0]["copies"]["line"]["count"] == 5.0,
		"told, its numbers are what it was told, the part left out that its `when` leaves out (control: untold, it stands)")
	_ok(String(own["materials"]["wood"]["color"]) == "#" + Color.html("#804020").darkened(0.5).to_html(false),
		"a color taken, darkened")
	var plain := {"thing": {"name": "a box", "parts": []}}
	_ok(PropTakes.written(plain) == plain, "one that takes nothing comes back as it is")
	var bad := SHELF.duplicate(true)
	bad["thing"]["parts"][1]["size"][1] = {"formula": "taller"}
	var none := SHELF.duplicate(true)
	none["materials"]["wood"]["color"] = {"take": "paint"}
	_ok(PropTakes.why_not(bad).contains("taller") and PropTakes.why_not(none).contains("paint")
		and PropTakes.why_not(SHELF).is_empty(),
		"a name it does not take is told (%s; %s; control: as written, nothing)"
			% [PropTakes.why_not(bad), PropTakes.why_not(none)])

	var base: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/desk_base.prop.json"))
	_ok(PropTakes.why_not(base).is_empty(), "the desk's base reads (%s)" % PropTakes.why_not(base))
	var heights: Array = []
	var shapes := {}
	for kind: String in ["pedestals", "pedestal", "legs"]:
		for drawers: int in [2, 4]:
			var b := PropMakes.made("desk_base", {}, 1, {"base": kind, "drawers": drawers, "thick": 6.0})
			var size: AABB = b["size"]
			heights.append(snappedf(size.size.y, 0.001))
			shapes[[kind, drawers]] = (b["solids"] as Array).size()
			(b["node"] as Node3D).free()
	_ok(heights.all(func(h: float) -> bool: return is_equal_approx(h, 0.703)), "each base stands to the underside of a top 6 cm thick (%s)" % [heights])
	_ok(shapes[["pedestals", 4]] - shapes[["pedestals", 2]] == 8 and shapes[["pedestal", 4]] - shapes[["pedestal", 2]] == 4
		and shapes[["legs", 4]] == shapes[["legs", 2]],
			"two drawers more are two fronts and two handles on each pedestal, none on legs (%s)" % shapes)
	var odd := PackedStringArray()
	for f in DirAccess.get_files_at("res://data/props"):
		if f.ends_with(".json"):
			_odd(JSON.parse_string(FileAccess.get_file_as_string("res://data/props/" + f)), f, odd)
	var told := PackedStringArray()
	_odd({"shape": "cylinder"}, "a tin", told)
	_ok(odd.is_empty() and told.size() == 1,
		"every prop shipped names only shapes there are (%s; control: one that is none is told)" % [odd])
	print("prop_takes_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## Each `shape` in [param v] that is none of [constant Props.SHAPES], with [param where] it is.
static func _odd(v: Variant, where: String, out: PackedStringArray) -> void:
	if v is Array:
		for x: Variant in v:
			_odd(x, where, out)
	elif v is Dictionary:
		var d: Dictionary = v
		if d.get("shape") is String and not Props.SHAPES.has(d["shape"]):
			out.append("%s: %s" % [where, d["shape"]])
		for k: Variant in d:
			_odd(d[k], where, out)
