extends RefCounted
class_name Skyline

## Skyline - how high what stands reaches over each place, smoothed: a grid of the tops of the boxes standing in a city, each
## widened by [constant PAD] and then blurred twice and read between cells on cubics, so a thing flying over it ([Routines.Flight]) can climb over and swerve round what
## stands on smooth curves, never meeting a wall. Outside the grid, and between what stands, it is the ground. Built once with
## what stands, on its worker ([method DistributedPart.built]); read by [method steer], a pure function of a place.
##
## Test: tests/world/skyline_unit.gd.

## How many cells it is across, and how far each box is widened before blurring (m).
const CELLS := 96
const PAD := 0.03
## The cells a top is spread over and then blurred by, each way.
const SPREAD := 3
const BLUR := 3
## How far a flier swerves sideways for each meter it is below its clear height on a slope of one, and the most of it (a share of
## its clearance).
const SWERVE := 0.5
const SWERVE_MOST := 1.5

var rect := Rect2()
var ground := 0.0
var tops := PackedFloat32Array()


## The skyline of boxes from [param lows] to [param highs] (m) on ground at [param ground_y], over [param framed] grown by a margin.
static func of(lows: PackedVector3Array, highs: PackedVector3Array, framed: AABB, ground_y: float) -> Skyline:
	var s := Skyline.new()
	s.ground = ground_y
	var grow := maxf(framed.size.x, framed.size.z) * 0.1 + PAD * 2.0
	s.rect = Rect2(framed.position.x - grow, framed.position.z - grow, framed.size.x + grow * 2.0, framed.size.z + grow * 2.0)
	var n := CELLS
	var raw := PackedFloat32Array()
	raw.resize(n * n)
	raw.fill(ground_y)
	if s.rect.size.x <= 0.0 or s.rect.size.y <= 0.0:
		s.tops = raw
		return s
	var cell := s.rect.size / float(n)
	for i in mini(lows.size(), highs.size()):
		var a := Vector2(lows[i].x - PAD, lows[i].z - PAD) - s.rect.position
		var b := Vector2(highs[i].x + PAD, highs[i].z + PAD) - s.rect.position
		var x0 := clampi(floori(a.x / cell.x), 0, n - 1)
		var x1 := clampi(floori(b.x / cell.x), 0, n - 1)
		var z0 := clampi(floori(a.y / cell.y), 0, n - 1)
		var z1 := clampi(floori(b.y / cell.y), 0, n - 1)
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				raw[z * n + x] = maxf(raw[z * n + x], highs[i].y)
	s.tops = _box(_box(_spread(raw, n, SPREAD), n, BLUR), n, BLUR)
	return s


## How high the skyline is over ([param x], [param z]) (m), between its cells.
func top_at(x: float, z: float) -> float:
	if tops.is_empty() or rect.size.x <= 0.0:
		return ground
	var n := CELLS
	var u := (x - rect.position.x) / rect.size.x * float(n) - 0.5
	var v := (z - rect.position.y) / rect.size.y * float(n) - 0.5
	if u < -1.0 or v < -1.0 or u > float(n) or v > float(n):
		return ground
	var x0 := floori(u)
	var z0 := floori(v)
	var fx := u - float(x0)
	var fz := v - float(z0)
	# cubic between cells, so its slope never turns at a cell's edge
	var rows := PackedFloat32Array()
	rows.resize(4)
	for j in 4:
		rows[j] = _cubic(_cell(x0 - 1, z0 - 1 + j), _cell(x0, z0 - 1 + j), _cell(x0 + 1, z0 - 1 + j), _cell(x0 + 2, z0 - 1 + j), fx)
	return _cubic(rows[0], rows[1], rows[2], rows[3], fz)


## [param p] kept [param clear] meters over the skyline: lifted smoothly where it would come nearer than that, and swerved away
## from what rises beside it, so its path bends round and over what stands, never through it.
func steer(p: Vector3, clear: float) -> Vector3:
	if clear <= 0.0:
		return p
	var h := top_at(p.x, p.z) + clear
	var below := h - p.y
	# a soft floor: no change well over it, rising smoothly to it, never under it
	var soft := clear * 0.6
	var lift := soft * log(1.0 + exp(below / soft)) if below > -soft * 8.0 else 0.0
	if lift <= 1e-5:
		return p
	var e := rect.size.x / float(CELLS)
	var g := Vector2(top_at(p.x + e, p.z) - top_at(p.x - e, p.z), top_at(p.x, p.z + e) - top_at(p.x, p.z - e))
	# away down the slope, as far as it is steep and it is low, eased toward its most: smooth wherever the slope is
	var side := -g / (2.0 * e) * lift * SWERVE
	var most := clear * SWERVE_MOST
	side /= sqrt(1.0 + side.length_squared() / (most * most))
	return Vector3(p.x + side.x, p.y + lift, p.z + side.y)


static func _cubic(a: float, b: float, c: float, d: float, f: float) -> float:
	return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)))


func _cell(x: int, z: int) -> float:
	var n := CELLS
	return tops[clampi(z, 0, n - 1) * n + clampi(x, 0, n - 1)]


# [param a] (n by n) with each cell the highest within [param r] cells of it.
static func _spread(a: PackedFloat32Array, n: int, r: int) -> PackedFloat32Array:
	var row := PackedFloat32Array()
	row.resize(n * n)
	for z in n:
		for x in n:
			var m := a[z * n + x]
			for k in range(maxi(x - r, 0), mini(x + r, n - 1) + 1):
				m = maxf(m, a[z * n + k])
			row[z * n + x] = m
	var out := PackedFloat32Array()
	out.resize(n * n)
	for z in n:
		for x in n:
			var m := row[z * n + x]
			for k in range(maxi(z - r, 0), mini(z + r, n - 1) + 1):
				m = maxf(m, row[k * n + x])
			out[z * n + x] = m
	return out


# [param a] (n by n) blurred by a box [param r] cells each way.
static func _box(a: PackedFloat32Array, n: int, r: int) -> PackedFloat32Array:
	var row := PackedFloat32Array()
	row.resize(n * n)
	for z in n:
		for x in n:
			var sum := 0.0
			var c := 0
			for k in range(x - r, x + r + 1):
				sum += a[z * n + clampi(k, 0, n - 1)]
				c += 1
			row[z * n + x] = sum / float(c)
	var out := PackedFloat32Array()
	out.resize(n * n)
	for z in n:
		for x in n:
			var sum := 0.0
			var c := 0
			for k in range(z - r, z + r + 1):
				sum += row[clampi(k, 0, n - 1) * n + x]
				c += 1
			out[z * n + x] = sum / float(c)
	return out
