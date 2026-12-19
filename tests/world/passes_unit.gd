extends "res://tests/unit_ok_case.gd"

## passes_unit - the ways a camera goes through a world ([Passes]):
##
## - a way needs a path or a form there is, and its places are three numbers (control: a good one is not refused);
## - a way down a street keeps to the one nearest the place it names, as far as it goes and as high over it as it says
##   (control: named by the other, it goes down the other);
## - past [constant Passes.MOST] there are too many.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=passes_unit`)

const GOOD := {"key": "in", "path": [[0, 10, 100], [0, 12, 0]], "look": [0, 5, -50]}


func _init() -> void:
	_ok(_wrong([GOOD]).is_empty(), "CONTROL: a good one is not refused: %s" % _wrong([GOOD]))
	_ok(not _wrong([]).is_empty(), "none at all is")
	_ok(not _wrong([{"key": "in", "form": "cave"}]).is_empty(), "a form there is none of is")
	_ok(_wrong([{"key": "in", "form": "cave"}], ["cave"]).is_empty(), "CONTROL: one there is is not")
	_ok(not _wrong([{"key": "in", "path": [[0, 10, 100]]}]).is_empty(), "a path of one place is")
	_ok(not _wrong([{"key": "in", "path": [[0, 10], [5, 5]]}]).is_empty(), "a place of two numbers is")
	_ok(not _wrong([GOOD.merged({"look": [1, 2]}, true)]).is_empty(), "a look of two numbers is")
	_ok(not _wrong([{"key": "in", "street": [5]}]).is_empty(), "a street by one number is")
	var lanes: Array = [PackedVector3Array([Vector3(-2, 0, 0), Vector3(2, 0, 0)]),
		PackedVector3Array([Vector3(-2, 0, 1), Vector3(2, 0, 1)])]
	for z: float in [0.0, 1.0]:
		var got := Passes.of({"ways": [{"key": "in", "street": [10, z * 100 + 5], "far": 100, "above": 3}]}, [], null, lanes)
		var line: PackedVector3Array = got["list"][0]["line"]
		_ok(is_equal_approx(line[0].z, z) and absf(line[0].distance_to(line[-1]) - 1.0) < 0.05
			and is_equal_approx(line[7].y, 0.03),
			"it goes down the street at %.0f: %s to %s" % [z, line[0], line[-1]])
	var many: Array = []
	for i in Passes.MOST + 1:
		many.append(GOOD)
	_ok(not _wrong(many).is_empty(), "more than %d are" % Passes.MOST)
	quit(0 if _fails == 0 else 1)


func _wrong(ways: Array, forms := PackedStringArray()) -> PackedStringArray:
	return Passes.problems({"ways": ways}, forms, "world.passes")
