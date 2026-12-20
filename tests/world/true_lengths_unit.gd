extends "res://tests/unit_ok_case.gd"

## true_lengths_unit - a place's file in true lengths and in its model's ([TrueLengths]):
##
## - a place written in true lengths at a thousand, and at a fifth, reads back as the place it was, to the last number;
## - at 100 no length worked in centimeters changes, and a file that names no scale is as it stands (control: one that does is
##   not);
## - a thing stands life size at `size` 1, and where a law says only how tall a copy is the rest goes by the row's `unit`;
## - what is set in a place and names no scale is in that place's;
## - every row of a place's schemas whose words are of meters is one that is turned over (control: one with no mark is found out).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=true_lengths_unit`)

const PLACE := {"world": {"tiles": 2, "look": {"at": [4, 0], "size": 250}, "passes": {"ways": [{"key": "in",
		"path": [[0, 3, 40], [0, 2, 10]], "look": [0, 5, 0], "lens": 60}]}},
	"courses": [{"key": "river", "through": [[-90, 10], [80, 20]], "wide": 12}],
	"seen": {"air": {"mist": {"low_fog": {"height": 8, "patch": 2, "density": 0.4}}},
		"sky": {"sight": 5000, "sun_height": 20}, "land": {"shape": "hills", "height": 40, "rough": 0.2,
			"mounds": [{"at": [10, 0], "size": 60, "height": 12}], "paint": {"ground": "#778855", "high_from": 90}}},
	"routines": [{"use": "people_about", "of": "folk", "with": {"speed": [0.6, 1.1]}}],
	"distributions": [
		{"key": "houses", "members": [{"thing": "house"}],
			"layout": {"use": "grown", "size": [160, 140], "where": "step(river, -5) * step(slope, 0.6)", "plot": [5, 6]},
			"law": [{"name": "off", "formula": "abs(river) - 4"}, {"name": "keep", "formula": "step(2, off) * step(r1, 0.8)"},
				{"name": "w", "formula": "lot_w * 0.9"}, {"name": "d", "formula": "lot_d"},
				{"name": "h", "formula": "lerp(3, 6, patch(x * 0.02, z * 0.02))"}]},
		{"key": "folk", "members": [{"thing": "walker"}], "layout": {"use": "along", "of": "houses", "spacing": 4},
			"law": [{"name": "size", "formula": "lerp(0.01, 0.014, r2)"}]},
		{"key": "poles", "members": [{"thing": "pole"}], "layout": {"use": "along", "of": "houses", "spacing": 9, "side": 0.5},
			"law": [{"name": "h", "formula": "7"}], "wanders": {"reach": 3, "speed": 1}}]}
const HOME := "user://true_lengths_unit"
## What holds a place's lengths, by name.
static var _held := {"courses": Courses.SCHEMA, "roads": RoadStrips.SCHEMA, "ribbon": Ribbon.SCHEMA, "climes": Climes.SCHEMA,
	"forms": RoundForm.SCHEMA, "passes": Passes.SCHEMA, "eye": WindowEye.SCHEMA, "row": Distribution.ROW,
	"net": LineNet.FIELDS, "layouts": Layouts.SHAPES}


func _init() -> void:
	for scale: float in [1000.0, 0.2, 65.0]:
		var file := TrueLengths.written(PLACE, scale)
		var back: Dictionary = TrueLengths.drawn(JSON.parse_string(JSON.stringify(file, "", false, true)))
		(back["world"] as Dictionary).erase("scale")
		_ok(_same(PLACE, back), "a place at %s reads back as it was" % scale)
	var thousand := TrueLengths.written(PLACE, 1000.0)
	var rows: Array = thousand["distributions"]
	_ok((thousand["world"]["look"]["size"]) == 2500.0 and thousand["world"]["passes"]["ways"][0]["path"][0] == [0.0, 30.0, 400.0]
		and thousand["world"]["passes"]["ways"][0]["lens"] == 60, "its lengths are true ones, and nothing else is changed")
	_ok(thousand["seen"]["air"]["mist"]["low_fog"]["height"] == 80.0 and thousand["seen"]["air"]["mist"]["low_fog"]["patch"]
		== 2000.0,
		"...one worked in meters too")
	_ok(rows[0]["law"][0]["formula"] == "abs(river) - 40" and rows[0]["law"][1]["formula"] == "step(20, off) * step(r1, 0.8)",
		"a law's own terms are lengths where it reads them as such")
	_ok(rows[1]["law"][0]["formula"] == "lerp(10, 14, r2)" and not (rows[1] as Dictionary).has("unit"),
		"a copy's size is times its life size")
	_ok(rows[2]["unit"] == 1000.0 and rows[2]["law"].size() == 1, "where only its height is said the rest goes by its unit")
	var tall := PLACE.duplicate(true)
	tall["world"]["scale"] = 1000
	_ok(float(TrueLengths.drawn(tall)["distributions"][2]["unit"]) == 0.0,
		"in a file of true lengths that names no unit the rest goes in proportion")
	var hundred := TrueLengths.written(PLACE, 100.0)
	_ok(hundred["distributions"][0] == PLACE["distributions"][0] and hundred["seen"]["land"] == PLACE["seen"]["land"],
		"at 100 a centimeter of the model is a meter")
	_ok(is_same(TrueLengths.drawn(PLACE), PLACE), "a file with no scale is as it stands")
	_ok(not (is_same(TrueLengths.drawn(thousand), thousand)), "control: one with a scale is as it stands - no")
	_set_in(thousand)
	var missed := PackedStringArray()
	for k: String in _held:
		_unmarked(_held[k], k, missed)
	_ok(missed.is_empty(), "every row said in meters is turned over (%s)" % ", ".join(missed))
	_unmarked({"type": "record", "fields": {"wide": {"type": "vec2", "blurb": "How wide it is (m)."}}}, "control", missed)
	_ok(not (missed.is_empty()), "control: a length with no mark passes - no")
	quit(mini(_fails, 1))


func _set_in(thousand: Dictionary) -> void:
	var home := ProjectSettings.globalize_path(HOME)
	for d: String in ["12", "34"]:
		DirAccess.make_dir_recursive_absolute(home.path_join(d))
	FileAccess.open(home.path_join("12/distributions.json"), FileAccess.WRITE).store_string(JSON.stringify(thousand))
	_ok(TrueLengths.scale_of({"set_in": {"episode": 12}}, home.path_join("34")) == 1000.0
		and TrueLengths.scale_of({"set_in": {"episode": 12}, "world": {"scale": 5}}, home.path_join("34")) == 5.0
		and TrueLengths.scale_in(home.path_join("12")) == 1000.0 and TrueLengths.scale_in(home.path_join("34")) == 0.0,
		"what is set in a place is in its lengths, unless it says its own")
	var drawn := PLACE.duplicate(true)
	FileAccess.open(home.path_join("34").path_join(SharedPlace.DRAWN), FileAccess.WRITE).store_string(JSON.stringify(drawn))
	var adds := [{"thing": "member", "words": "a house"}]
	var said := String(DistributedPart.distributions_kept(JSON.stringify({"set_in": {"drawn": true}, "distributions": []}), adds,
		{},
		home.path_join("34")).get("error", ""))
	_ok(not said.contains("world.scale"), "a reply set in a place drawn with no scale is asked for none")
	_ok(String(DistributedPart.distributions_kept(JSON.stringify({"distributions": []}), adds, {}, home.path_join("34"))
		.get("error", "")).contains("world.scale"), "control: one set nowhere is")
	Files.remove_tree(home)


func _unmarked(shape: Dictionary, at: String, out: PackedStringArray) -> void:
	var says := RegEx.create_from_string("\\(c?m\\b|\\bc?m a second|c?m/s").search(String(shape.get("blurb", ""))) != null
	if says and not shape.has("fields") and not shape.get("type", "") in ["data", "whole", "fraction"] \
			and TrueLengths.worked_in(shape).is_empty():
		out.append(at)
	if not TrueLengths.worked_in(shape).is_empty():
		return
	for part: String in ["fields", "shapes"]:
		for k: Variant in shape.get(part, {}):
			_unmarked(shape[part][k], "%s.%s" % [at, k], out)
	if shape.get("of") is Dictionary:
		_unmarked(shape["of"], at + "[]", out)


func _same(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		return (a as Dictionary).size() == (b as Dictionary).size() and (a as Dictionary).keys().all(func(k: Variant) -> bool:
			return (b as Dictionary).has(k) and _same(a[k], b[k]))
	if a is Array and b is Array:
		return (a as Array).size() == (b as Array).size() and range((a as Array).size()).all(
			func(i: int) -> bool: return _same(a[i], b[i]))
	return float(a) == float(b) if Schema.is_number(a) and Schema.is_number(b) else a == b
