extends "res://tests/unit_case.gd"

## Test for how far a layer is shifted as the camera moves ([Parallax]) and where a cast standing apart stands ([StandApart]).
##
## - At the page's middle nothing shifts; at speed 1 nothing shifts anywhere. CONTROL: at 0.5, off the middle, it does - the
##   worked case of the class's header (camera 0.3 right, speed 0.5: 0.15 right); and a nearer layer (speed over 1) shifts the
##   other way.
## - Two standing apart on a painting four frames wide stand evenly, a frame apart or more, round its middle. CONTROL: four on a
##   painting two frames wide stand closer than a frame (they overlap), still evenly across it.
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=parallax_unit`)

var _fails: Array = []


func _init() -> void:
	_check(is_zero_approx(Parallax.shift(1.0, 1.0, 0.5)), "at the page's middle nothing shifts")
	_check(is_zero_approx(Parallax.shift(1.7, 1.0, 1.0)) and is_zero_approx(Parallax.shift(0.2, 1.0, 1.0)),
		"at speed 1 nothing shifts anywhere")
	_check(is_equal_approx(Parallax.shift(1.3, 1.0, 0.5), 0.15), "CONTROL: camera 0.3 right at 0.5, the layer 0.15 right")
	_check(Parallax.shift(1.3, 1.0, 1.5) < 0.0, "a nearer layer shifts the other way, passing faster")

	var two := StandApart.middles(2, 4.0, 1.0)
	_check(two.size() == 2 and is_equal_approx(two[0] + two[1], 4.0) and two[1] - two[0] >= 1.0,
		"two stand evenly round the middle, a frame apart or more: %s" % str(two))
	var four := StandApart.middles(4, 2.0, 1.0)
	_check(four.size() == 4 and four[1] - four[0] < 1.0 and is_equal_approx(four[2] - four[1], four[1] - four[0])
		and four[0] > 0.0 and four[3] < 2.0, "CONTROL: four on a painting two frames wide overlap, evenly: %s" % str(four))

	if _fails.is_empty():
		print("parallax_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("parallax_unit: FAIL  " + f)
		quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
