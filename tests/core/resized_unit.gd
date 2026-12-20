extends "res://tests/unit_ok_case.gd"

## resized_unit - a formula written again for lengths in another unit ([Resized]):
##
## - each comes to what it did, its lengths so many times what they were: sums, products, noises, steps, powers, calls;
## - only the numbers in it change, where there are numbers to change, and one with nothing to change is the text it was;
## - there and back it is worked the same;
## - the control: the same formula left as it was comes to something else.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=resized_unit`)

## Each `[formula, how many times its result is to be, what it is written as]` for x, w and clear ten times as long.
const CASES := [["lerp(28, 40, r2)", 10.0, "lerp(280, 400, r2)"], ["patch(x * 0.02 + seed, x * 0.02)", 1.0,
	"patch(x * 0.002 + seed, x * 0.002)"], ["step(6, clear)", 1.0, "step(60, clear)"], ["w * 1.5", 10.0, "w * 1.5"],
	["w * lerp(0.8, 1.3, r2)", 10.0, "w * lerp(0.8, 1.3, r2)"], ["max(w, 3) + 2", 10.0, "max(w, 30) + 20"],
	["sqrt(x * x + 9)", 10.0, "sqrt(x * x + 900)"], ["(x / 4) ^ 2", 1.0, "(x / 40) ^ 2"], ["r2 * 360", 1.0, "r2 * 360"],
	["5 - w", 10.0, "50 - w"], ["-3", 10.0, "-30"], ["x / w", 1.0, "x / w"], ["sin(x * pi / 8)", 1.0, "sin(x * pi / 80)"]]
const LONG := ["x", "w", "clear"]


func _init() -> void:
	var by := {}
	var back := {}
	for k: String in LONG:
		by[k] = 10.0
		back[k] = 0.1
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var same := true
	for c: Array in CASES:
		var now := Resized.formula(c[0], by, c[1])
		_ok(now == String(c[2]), "%s is %s (%s)" % [c[0], c[2], now])
		var again := Resized.formula(now, back, 1.0 / float(c[1]))
		for i in 8:
			var at := {"x": rng.randf_range(-90.0, 90.0), "w": rng.randf_range(1.0, 9.0), "clear": rng.randf_range(0.0, 12.0),
				"r2": rng.randf(), "seed": 3.0}
			var far := at.duplicate()
			for k: String in LONG:
				far[k] = float(at[k]) * 10.0
			var was := _at(c[0], at)
			_ok(Measure.same(_at(now, far), was * float(c[1]), 1.0e-9) and Measure.same(_at(again, at), was, 1.0e-9),
				"...and comes to what it did")
			same = same and Measure.same(_at(c[0], far), was * float(c[1]), 1.0e-9)
	_ok(not (same), "control: a formula left as it was comes to the same - no")
	_ok(Resized.formula("lerp(.5,1 , r2)", by) == "lerp(.5,1 , r2)", "one with nothing to change is the text it was")
	_ok(Resized.formula("lerp(x,", by).is_empty(), "one that does not read is none")
	quit(mini(_fails, 1))


func _at(text: String, at: Dictionary) -> float:
	var got := Formula.compile(text, PackedStringArray(at.keys()))
	return Formula.run(got["code"], at) if bool(got["ok"]) else NAN
