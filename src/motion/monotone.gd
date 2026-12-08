extends RefCounted
class_name Monotone

## Monotone - a curve through keys that never overshoots them: a cubic between each two keys whose slopes are chosen so the
## curve rises wherever its keys rise and falls wherever they fall (Fritsch and Carlson, "Monotone Piecewise Cubic
## Interpolation", 1980). A value carried through keys this way eases only where it turns - it passes through a key on its way
## without stopping, and comes to rest at a key where the next goes back or holds - as a body's joint does, never the stop and
## start at every key a smoothstep makes. Before the first key it holds the first, after the last the last.
##
## Pure and allocation-free past [method slopes]; safe on a worker. Test: tests/motion/monotone_unit.gd.


## The slope at each of the keys [param xs] (rising, at least two apart) with values [param ys]: what [method at] takes.
static func slopes(xs: PackedFloat32Array, ys: PackedFloat32Array) -> PackedFloat32Array:
	var n := xs.size()
	var m := PackedFloat32Array()
	m.resize(n)
	if n < 2:
		return m
	var d := PackedFloat32Array()
	d.resize(n - 1)
	for i in n - 1:
		var h := xs[i + 1] - xs[i]
		d[i] = (ys[i + 1] - ys[i]) / h if h > 0.000001 else 0.0
	m[0] = d[0]
	m[n - 1] = d[n - 2]
	for i in range(1, n - 1):
		m[i] = 0.0 if d[i - 1] * d[i] <= 0.0 else (d[i - 1] + d[i]) * 0.5
	for i in n - 1:
		if absf(d[i]) < 0.000001:
			m[i] = 0.0
			m[i + 1] = 0.0
			continue
		var a := m[i] / d[i]
		var b := m[i + 1] / d[i]
		var s := a * a + b * b
		if s > 9.0:
			var t := 3.0 / sqrt(s)
			m[i] = t * a * d[i]
			m[i + 1] = t * b * d[i]
	# a key at either end comes to rest there
	m[0] = 0.0
	m[n - 1] = 0.0
	return m


## The curve through keys [param xs], [param ys] with slopes [param ms] ([method slopes]) at [param x].
static func at(xs: PackedFloat32Array, ys: PackedFloat32Array, ms: PackedFloat32Array, x: float) -> float:
	var n := xs.size()
	if n == 0:
		return 0.0
	if n == 1 or x <= xs[0]:
		return ys[0]
	if x >= xs[n - 1]:
		return ys[n - 1]
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) >> 1
		if xs[mid] <= x:
			lo = mid
		else:
			hi = mid
	var h := xs[hi] - xs[lo]
	if h <= 0.000001:
		return ys[hi]
	var t := (x - xs[lo]) / h
	var t2 := t * t
	var t3 := t2 * t
	return (2.0 * t3 - 3.0 * t2 + 1.0) * ys[lo] + (t3 - 2.0 * t2 + t) * h * ms[lo] + (-2.0 * t3 + 3.0 * t2) * ys[hi] \
		+ (t3 - t2) * h * ms[hi]
