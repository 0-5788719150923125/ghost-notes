extends "res://tests/unit_ok_case.gd"

## monotone_unit - a curve through keys that never overshoots them ([Monotone]).
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=monotone_unit`)
##
## - IT PASSES THROUGH EVERY KEY, holding the first before it and the last after it.
## - IT NEVER OVERSHOOTS: between two keys it stays between their values, sampled finely over keys that rise, hold and fall
##   (CONTROL: a cubic whose slopes are its neighbors' average, Catmull-Rom's, overshoots the same keys).
## - A HELD KEY HOLDS: between two keys of one value it is that value.
## - IT EASES ONLY WHERE IT TURNS: passing a key on a steady rise it does not slow to a stop there (its slope there is the
##   rise's), and at a key where the keys turn back it comes to rest.

const XS := [0.0, 1.0, 1.5, 3.0, 4.0, 5.0]
const YS := [0.0, 2.0, 2.2, 2.2, -1.0, 0.0]


func _init() -> void:
	var xs := PackedFloat32Array(XS)
	var ys := PackedFloat32Array(YS)
	var ms := Monotone.slopes(xs, ys)
	var through := true
	for i in xs.size():
		through = through and absf(Monotone.at(xs, ys, ms, xs[i]) - ys[i]) < 0.0001
	_ok(through and Monotone.at(xs, ys, ms, -1.0) == ys[0] and Monotone.at(xs, ys, ms, 9.0) == ys[ys.size() - 1],
		"it passes through every key and holds the first and last beyond them")
	var within := true
	var cr_over := false
	for i in xs.size() - 1:
		var lo := minf(ys[i], ys[i + 1]) - 0.0001
		var hi := maxf(ys[i], ys[i + 1]) + 0.0001
		for s in 50:
			var x := lerpf(xs[i], xs[i + 1], float(s) / 50.0)
			var v := Monotone.at(xs, ys, ms, x)
			within = within and v >= lo and v <= hi
			var c := _catmull(xs, ys, x)
			cr_over = cr_over or c < lo - 0.01 or c > hi + 0.01
	_ok(within, "between two keys it stays between their values")
	_ok(cr_over, "CONTROL: Catmull-Rom's slopes overshoot the same keys")
	_ok(absf(Monotone.at(xs, ys, ms, 2.25) - 2.2) < 0.0001, "between two keys of one value it holds that value")
	var rise := PackedFloat32Array([0.0, 1.0, 2.0, 3.0])
	var rx := PackedFloat32Array([0.0, 1.0, 2.0, 3.0])
	var rm := Monotone.slopes(rx, rise)
	_ok(absf(rm[1] - 1.0) < 0.0001 and absf(rm[2] - 1.0) < 0.0001,
		"on a steady rise it passes its keys at the rise's own pace (%s, %s)" % [rm[1], rm[2]])
	_ok(absf(ms[3]) < 0.0001 and absf(ms[0]) < 0.0001, "at a key where the keys turn back, and at the ends, it comes to rest")
	quit(1 if _fails > 0 else 0)


func _catmull(xs: PackedFloat32Array, ys: PackedFloat32Array, x: float) -> float:
	var i := 0
	while i < xs.size() - 2 and xs[i + 1] < x:
		i += 1
	var h := xs[i + 1] - xs[i]
	var m0 := (ys[i + 1] - ys[maxi(i - 1, 0)]) / (xs[i + 1] - xs[maxi(i - 1, 0)])
	var m1 := (ys[mini(i + 2, ys.size() - 1)] - ys[i]) / (xs[mini(i + 2, xs.size() - 1)] - xs[i])
	var t := (x - xs[i]) / h
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * ys[i] + (t3 - 2.0 * t2 + t) * h * m0 + (-2.0 * t3 + 3.0 * t2) * ys[i + 1] \
		+ (t3 - t2) * h * m1
