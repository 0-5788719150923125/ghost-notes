extends "res://tests/unit_ok_case.gd"

## schema_unit - what a value may be, as rows ([code]src/core/schema.gd[/code]). No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=schema_unit`)
##
## - Each type a value is written as is held: a number, a whole number, a toggle, words, a color written #rrggbb, two and three
##   numbers, a box, a choice among its options or a catalog's keys, a value - a number, a range or a formula over its row's names
##   - and a sampled - a number or a range (control: each wrong value is caught, its right twin is not: a range backwards, a
##   formula naming what its row does not, a bare pair of numbers or a formula where a sampled is).
## - A record names its fields: a field it has not is caught, a required one missing is caught, a nested record's and a list's
##   and a map's elements are checked with their path (control: the same record written right says nothing).
## - A ref is a key of its catalog: one the catalog lacks is caught; a catalog not handed is not checked.
## - A one_of is the shape its `by` field names, with the fields every shape has: an unknown name is caught, a field of another
##   shape is caught, a shared field is checked. A map with `fields` is a record.
## - A row naming a type data/types.json has not is caught.
## - Filled: a record's defaults are laid under what it holds, records within records and lists of records too, and the value
##   handed is not changed (control: a given value is never replaced by a default). Whole: a record nobody wrote has its own
##   fields' defaults too (control: filled leaves it as its default is).


func _initialize() -> void:
	print("schema_unit")
	_types()
	_records()
	_refs()
	_variants()
	_filled()
	_whole()
	quit(1 if _fails > 0 else 0)


func _caught(v: Variant, shape: Dictionary, catalogs := {}) -> bool:
	return not Schema.problems(v, shape, "x", catalogs).is_empty()


func _types() -> void:
	var pairs := [
		[{"type": "number"}, 1.5, "one"], [{"type": "whole"}, 3.0, 3.5], [{"type": "toggle"}, true, 1],
		[{"type": "text"}, "words", 4], [{"type": "color"}, "#a0b0c0", [1.0, 1.0, 1.0]],
		[{"type": "pair"}, [1.0, 2.0], [1.0]], [{"type": "vec3"}, [1.0, "0.2..0.5", 3.0], [1.0, 2.0]],
		[{"type": "box"}, [0, 0, 0, 1, 1, 1], [0, 0, 0]], [{"type": "choice", "options": ["a", "b"]}, "a", "c"],
		[{"type": "choice", "options": "letters"}, "a", "z"], [{"type": "key"}, "k", ""], [{"type": "list"}, [], {}],
		[{"type": "map"}, {}, []], [{"type": "value"}, 2.0, "2"], [{"type": "value"}, {"roll": [1, 2]}, {"roll": [2, 1]}],
		[{"type": "value", "names": ["w"]}, {"formula": "w * 0.5"}, {"formula": "h * 0.5"}],
		[{"type": "value"}, {"formula": "pi / 2"}, {"formula": "1 +"}],
		[{"type": "sampled"}, {"roll": [0.2, 0.5]}, [0.2, 0.5]], [{"type": "sampled"}, 0.3, {"formula": "0.3"}]]
	var wrong := []
	for p: Array in pairs:
		if _caught(p[1], p[0], {"letters": ["a", "b"]}) or not _caught(p[2], p[0], {"letters": ["a", "b"]}):
			wrong.append(p[0]["type"])
	_ok(wrong.is_empty(), "each type holds its right value and catches its wrong one (%s)" % ", ".join(wrong))
	_ok(not _caught(null, {"type": "number"}) and _caught(1, {"type": "no_such_type"}),
		"an unset value is fine; a type data/types.json has not is caught")


func _records() -> void:
	var shape := {"type": "record", "fields": {
		"name": {"type": "text", "required": true},
		"size": {"type": "record", "fields": {"w": {"type": "number"}}},
		"tags": {"type": "list", "of": {"type": "key"}},
		"by": {"type": "map", "of": {"type": "number"}}}}
	var right := {"name": "a", "size": {"w": 1.0}, "tags": ["x"], "by": {"k": 2.0}}
	_ok(Schema.problems(right, shape, "x").is_empty(), "CONTROL: a record written right says nothing")
	var spelled := Schema.problems({"name": "a", "sise": {}}, shape, "f")
	_ok(spelled.size() == 1 and spelled[0].contains("'sise'") and spelled[0].begins_with("f "),
		"a field the record has not is caught, naming it and its path (%s)" % ", ".join(spelled))
	_ok(_caught({"size": {"w": 1.0}}, shape), "a required field missing is caught")
	var deep := Schema.problems({"name": "a", "size": {"w": "far"}, "tags": ["x", ""], "by": {"k": "two"}}, shape, "f")
	_ok(deep.size() == 3 and deep[0].begins_with("f.size.w ") and deep[1].begins_with("f.tags[1] ")
		and deep[2].begins_with("f.by.k "), "a nested record's, a list's and a map's elements are checked by path (%s)"
		% ", ".join(deep))


func _refs() -> void:
	var shape := {"type": "ref", "to": "roles"}
	_ok(not _caught("lamp", shape, {"roles": ["lamp"]}) and _caught("lmap", shape, {"roles": ["lamp"]}),
		"a ref is a key of its catalog: a key it lacks is caught")
	_ok(not _caught("anything", shape), "a catalog not handed is not checked")


func _variants() -> void:
	var shape := {"type": "one_of", "by": "play", "fields": {"level": {"type": "number"}}, "shapes": {
		"tone": {"type": "record", "fields": {"hz": {"type": "number"}}},
		"noise": {"type": "record", "fields": {"color": {"type": "key"}}}}}
	_ok(Schema.problems({"play": "tone", "hz": 440.0, "level": 0.5}, shape, "x").is_empty(),
		"CONTROL: a one_of written right says nothing, a field every shape has too")
	_ok(_caught({"play": "chirp"}, shape) and _caught({"play": "tone", "color": "pink"}, shape)
		and _caught({"play": "noise", "level": "loud"}, shape),
			"an unknown shape is caught, a field of another shape, and a shared one written wrong")
	var framing := {"type": "map", "fields": {"dist": {"type": "meters"}}}
	_ok(not _caught({"dist": 1.0}, framing) and _caught({"dist": 1.0, "pitch": 70.0}, framing),
		"a map with fields is a record: a field it has not is caught")


func _filled() -> void:
	var shape := {"type": "record", "fields": {
		"fade": {"type": "seconds", "default": 0.1},
		"at": {"type": "seconds", "default": 0.0},
		"rows": {"type": "list", "of": {"type": "record", "fields": {"on": {"type": "toggle", "default": true}}}}}}
	var given := {"at": 0.3, "rows": [{}, {"on": false}]}
	var got: Dictionary = Schema.filled(given, shape)
	_ok(got["fade"] == 0.1 and got["at"] == 0.3 and got["rows"][0]["on"] == true and got["rows"][1]["on"] == false,
		"defaults laid under what it holds, a list's records too; a given value kept (%s)" % JSON.stringify(got))
	_ok(not given.has("fade") and (given["rows"][0] as Dictionary).is_empty(), "the value handed is not changed")


func _whole() -> void:
	var lamp := {"type": "record", "default": {}, "fields": {"watts": {"type": "number", "default": 40},
		"shade": {"type": "record", "default": {}, "fields": {"color": {"type": "color", "default": "#ffffff"}}}}}
	var room := {"type": "record", "fields": {"lamp": lamp, "lamps": {"type": "list", "of": lamp, "default": []}}}
	_ok(Schema.whole({}, room) == {"lamp": {"watts": 40, "shade": {"color": "#ffffff"}}, "lamps": []},
		"a record nobody wrote is whole")
	_ok((Schema.filled({}, room) as Dictionary)["lamp"] == {}, "control: filled leaves it empty")
	var given := {"lamp": {"watts": 60}, "lamps": [{"shade": {"color": "#000000"}}]}
	_ok(Schema.whole(given, room) == {"lamp": {"watts": 60, "shade": {"color": "#ffffff"}},
		"lamps": [{"watts": 40, "shade": {"color": "#000000"}}]} and given["lamp"] == {"watts": 60},
			"what was written stays, and the value handed is not changed")
