extends "res://tests/unit_case.gd"

## Test for a picture coming into focus as it fades up ([method Openings.focus_sigma]) and the easing it shares with the
## intro's focus pull ([method Openings.soft]):
##   - It opens thrown as far out of focus as [constant Openings.FOCUS_WIDE] and only ever clears: never wider a moment later.
##   - It is sharp, and the blur off, from the moment asked - and at every moment where it takes none (control: half way
##     through, it is still out of focus).
##   - It takes the whole time asked: half way it is half as far out of focus as it began, four fifths of the way still a
##     tenth, and it closes on sharp without a step.
##
## Run: a unit of tests/scene/scene_units_check.gd (`-- --only=openings_unit`)

var _fails: Array = []


func _init() -> void:
	var over := 3.0
	_ok(is_equal_approx(Openings.focus_sigma(0.0, over), Openings.FOCUS_WIDE)
		and is_equal_approx(Openings.focus_sigma(-1.0, over), Openings.FOCUS_WIDE),
		"it opens as far out of focus as it goes (%.4f)" % Openings.focus_sigma(0.0, over))
	var last := INF
	var clears := true
	for i in 300:
		var s := Openings.focus_sigma(over * float(i) / 300.0, over)
		clears = clears and s <= last
		last = s
	_ok(clears, "it only ever clears")
	_ok(last < Openings.FOCUS_WIDE * 0.001, "it closes on sharp without a step (%.6f a hundredth of a second before)" % last)
	_ok(Openings.focus_sigma(over, over) == 0.0 and Openings.focus_sigma(over + 5.0, over) == 0.0,
		"it is sharp from the moment asked")
	_ok(Openings.focus_sigma(0.0, 0.0) == 0.0 and Openings.focus_sigma(1.0, 0.0) == 0.0,
		"taking no time, it is never out of focus")
	var half := Openings.focus_sigma(over * 0.5, over)
	_ok(is_equal_approx(half, Openings.FOCUS_WIDE * 0.5), "half way it is half as far out of focus (%.4f of %.4f)"
		% [half, Openings.FOCUS_WIDE])
	var late := Openings.focus_sigma(over * 0.8, over)
	_ok(late > Openings.FOCUS_WIDE * 0.1, "four fifths of the way it is still out of focus (%.4f)" % late)
	_ok(is_equal_approx(Openings.soft(0.0, 0.1), 0.1) and Openings.soft(1.0, 0.1) == 0.0
		and is_equal_approx(Openings.soft(0.5, 0.1), sqrt(0.1 * Openings.SHARP)), "the easing runs from the width given to sharp")
	if _fails.is_empty():
		print("openings_unit: ALL OK")
		quit()
		return
	print("openings_unit: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)
