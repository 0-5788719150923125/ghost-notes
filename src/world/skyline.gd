extends RefCounted
class_name Skyline

## Skyline - how high what stands reaches over each place, smoothed: a grid of the tops of the boxes standing in a city, each
## widened by [constant PAD] and then blurred twice and read between cells on cubics, so a thing flying over it
## ([Flights.Flight]) can climb over and swerve round what stands on smooth curves, never meeting a wall. Outside the grid, and
## between what stands, it is the ground. Built once with what stands, on its worker ([method DistributedPart.built]); read by
## [method steer], a pure function of a place.
##
## It keeps every box too, unblurred, in its cells: an eye is kept out of them as they are, a sign or a wall's edge the blur would
## lose, looking only in the cells round it ([method kept_out]).
##
## A world bent onto a ribbon has no one height over a place: there it is the band itself, its walls and its suns ([method
## along]), which a way through the air meets or does not ([method meets]).
##
## Test: tests/world/skyline_unit.gd.

## How many cells it is across, and how far each box is widened before blurring (m).
const CELLS := 96
const PAD := 0.03
## The cells a top is spread over and then blurred by, each way.
const SPREAD := 3
const BLUR := 3
## How far off what stands is sensed (cells it is spread and blurred over), and how much of a flier's clearance it keeps over
## that wider skyline: where it begins to climb before it is near.
const WIDE := 7
const WIDE_BLUR := 5
const WIDE_CLEAR := 0.4
## How far a flier is pushed off what it senses for a slope of one, and the most it is (a share of its length's clearance).
const REPEL := 2.2
const REPEL_MOST := 3.0

var rect := Rect2()
var ground := 0.0
var tops := PackedFloat32Array()
## The skyline as sensed from farther off: each top spread [constant WIDE] cells and blurred wide, what a flier sees coming.
var wide := PackedFloat32Array()
## The wider skyline's slope each way (m a meter), by cell.
var slope_x := PackedFloat32Array()
var slope_z := PackedFloat32Array()
## The highest either skyline reaches round each cell (m): a flier well over it there is left be with one look.
var ceiling := PackedFloat32Array()
## The band what stands is on, as boards (its frame, and the box over each that is filled, in it), and its suns ([center,
## radius]).
var _boards: Array = []
## Every box standing, unblurred (m), and those over each cell: what an eye is kept out of near where it is ([method kept_out]).
var _lows := PackedVector3Array()
var _highs := PackedVector3Array()
var _in_cell: Array[PackedInt32Array] = []
## The highest box over each cell, unblurred (m): an eye over every one round it is let be at once.
var _raw_tops := PackedFloat32Array()
var _suns: Array = []


## What a flier over [param ribbon] keeps clear of: the band, what stands on it as high as [param stands] (m), its sides and suns.
static func along(ribbon: Ribbon, stands: float) -> Skyline:
	var s := Skyline.of(PackedVector3Array(), PackedVector3Array(), AABB(), -1e6)
	var half := ribbon.width * 0.005
	var thick := float(ribbon.spec["thick"]) * 0.01
	for b: Array in ribbon.boards(Vector3.ZERO, INF):
		var long: float = b[1]
		# (a board is as flat as the band is not: its sides and what stands on it reach as high all over it)
		var high := maxf(stands, float(b[2]))
		s._boards.append([(b[0] as Transform3D).affine_inverse(), AABB(Vector3(-half, -thick, -long),
			Vector3(half * 2.0, thick + high, long * 2.0))])
	for sun: Array in ribbon.hung_suns:
		s._suns.append([sun[0], float(sun[1])])
	return s


## Whether the way straight from [param a] to [param b] comes within [param clear] (m) of a band or a sun. Nothing for level
## ground, whose tops are asked by place.
func meets(a: Vector3, b: Vector3, clear: float) -> bool:
	for sun: Array in _suns:
		var at: Vector3 = sun[0]
		if Geometry3D.get_closest_point_to_segment(at, a, b).distance_to(at) < float(sun[1]) + clear:
			return true
	for board: Array in _boards:
		var into: Transform3D = board[0]
		var box := (board[1] as AABB).grow(clear)
		var p := into * a
		var q := into * b
		if box.has_point(p) or box.has_point(q) or box.intersects_segment(p, q) != null:
			return true
	return false


## The skyline of boxes from [param lows] to [param highs] (m) on ground at [param ground_y], over [param framed] grown by a
## margin.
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
		s.wide = raw
		s.ceiling = raw
		s.slope_x.resize(n * n)
		s.slope_z.resize(n * n)
		return s
	var cell := s.rect.size / float(n)
	s._lows = lows
	s._highs = highs
	s._in_cell.resize(n * n)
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
				s._in_cell[z * n + x].append(i)
	s._raw_tops = raw
	s.tops = _box(_box(_spread(raw, n, SPREAD), n, BLUR), n, BLUR)
	s.wide = _box(_box(_spread(raw, n, WIDE), n, WIDE_BLUR), n, WIDE_BLUR)
	s.slope_x.resize(n * n)
	s.slope_z.resize(n * n)
	for z in n:
		for x in n:
			s.slope_x[z * n + x] = (s.wide[z * n + mini(x + 1, n - 1)] - s.wide[z * n + maxi(x - 1, 0)]) / (2.0 * cell.x)
			s.slope_z[z * n + x] = (s.wide[mini(z + 1, n - 1) * n + x] - s.wide[maxi(z - 1, 0) * n + x]) / (2.0 * cell.y)
	var both := PackedFloat32Array()
	both.resize(n * n)
	for k in n * n:
		both[k] = maxf(s.tops[k], s.wide[k])
	s.ceiling = _spread(both, n, 3)
	return s


## [param p] (m) moved out of every box standing that it is within [param room] of, by the least way out of each: what an eye is
## kept out of, the boxes as they are, never blurred. Only the cells round it are looked in, so it is cheap where nothing stands.
func kept_out(p: Vector3, room: float) -> Vector3:
	if _in_cell.is_empty() or not rect.grow(room).has_point(Vector2(p.x, p.z)):
		return p
	var n := CELLS
	var cell := rect.size / float(n)
	var out := p
	for _pass in 2:
		var x0 := clampi(floori((out.x - room - rect.position.x) / cell.x), 0, n - 1)
		var x1 := clampi(floori((out.x + room - rect.position.x) / cell.x), 0, n - 1)
		var z0 := clampi(floori((out.z - room - rect.position.y) / cell.y), 0, n - 1)
		var z1 := clampi(floori((out.z + room - rect.position.y) / cell.y), 0, n - 1)
		var moved := false
		for z in range(z0, z1 + 1):
			for x in range(x0, x1 + 1):
				if out.y >= _raw_tops[z * n + x] + room:
					continue
				for i in _in_cell[z * n + x]:
					var lo := _lows[i] - Vector3.ONE * room
					var hi := _highs[i] + Vector3.ONE * room
					if out.x <= lo.x or out.x >= hi.x or out.y <= lo.y or out.y >= hi.y or out.z <= lo.z or out.z >= hi.z:
						continue
					# (the least way out; never down, under what it stands on)
					var ways := [Vector3(lo.x - out.x, 0, 0), Vector3(hi.x - out.x, 0, 0), Vector3(0, hi.y - out.y, 0),
						Vector3(0, 0, lo.z - out.z), Vector3(0, 0, hi.z - out.z)]
					var least: Vector3 = ways[0]
					for w: Vector3 in ways:
						if w.length() < least.length():
							least = w
					out += least
					moved = true
		if not moved:
			break
	return out


## How high the skyline is over ([param x], [param z]) (m), between its cells.
func top_at(x: float, z: float) -> float:
	return _at(tops, x, z)


## How high the skyline sensed from farther off is over ([param x], [param z]) (m).
func wide_at(x: float, z: float) -> float:
	return _at(wide, x, z)


func _at(grid: PackedFloat32Array, x: float, z: float) -> float:
	if grid.is_empty() or rect.size.x <= 0.0:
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
	# cubic between cells, so its slope never turns at a cell's edge (read straight off the grid: this runs often)
	var xa := clampi(x0 - 1, 0, n - 1)
	var xb := clampi(x0, 0, n - 1)
	var xc := clampi(x0 + 1, 0, n - 1)
	var xd := clampi(x0 + 2, 0, n - 1)
	var r0 := clampi(z0 - 1, 0, n - 1) * n
	var r1 := clampi(z0, 0, n - 1) * n
	var r2 := clampi(z0 + 1, 0, n - 1) * n
	var r3 := clampi(z0 + 2, 0, n - 1) * n
	return _cubic(_cubic(grid[r0 + xa], grid[r0 + xb], grid[r0 + xc], grid[r0 + xd], fx),
		_cubic(grid[r1 + xa], grid[r1 + xb], grid[r1 + xc], grid[r1 + xd], fx),
		_cubic(grid[r2 + xa], grid[r2 + xb], grid[r2 + xc], grid[r2 + xd], fx),
		_cubic(grid[r3 + xa], grid[r3 + xb], grid[r3 + xc], grid[r3 + xd], fx), fz)


## [param p] kept [param clear] meters over the skyline, flying toward [param ahead] (its heading; zero for none): climbing
## gently as it nears what stands taller than it (the wider skyline), never coming nearer a roof or the ground than [param clear],
## and pushed off what it senses - the push turned across its heading, so met head on it banks round one side, never stopping
## short. Smooth wherever it is: a path through it bends on curves.
func steer(p: Vector3, clear: float, ahead := Vector3.ZERO) -> Vector3:
	# well over what stands it is left be: faded out over a clearance before that, so leaving it never jumps
	var over := (p.y - _ceiling_at(p.x, p.z) - clear * 3.5) / clear
	if clear <= 0.0 or over >= 1.0:
		return p
	var keep := 1.0 - smoothstep(0.0, 1.0, over)
	var soft := clear * 0.6
	# the floor it keeps: the near skyline's roof and clearance, or the wider one's sooner and lower, whichever is higher
	var near := _at(tops, p.x, p.z) + clear
	var far := _at(wide, p.x, p.z) + clear * WIDE_CLEAR
	var h := maxf(near, far) + soft * 0.3 * log(1.0 + exp(-absf(near - far) / (soft * 0.3)))
	var below := h - p.y
	var lift := soft * log(1.0 + exp(maxf(below / soft, -30.0)))
	var slope := Vector2(_at(slope_x, p.x, p.z), _at(slope_z, p.x, p.z))
	# (every corner rounded - a cap, a sign - so the path through it never turns at a point)
	var push := -slope * clear * REPEL * lift / sqrt(lift * lift + clear * clear)
	var fwd := Vector2(ahead.x, ahead.z)
	if fwd.length() > 1e-5:
		fwd = fwd.normalized()
		var right := Vector2(-fwd.y, fwd.x)
		var back := push.dot(fwd)
		var across := push.dot(right)
		var round := clear * 0.25
		var size := sqrt(back * back + round * round)
		# what pushes it back is turned across its way: to the side it is already pushed to, or its right met square on
		var turn := tanh((across + size * 0.15) / (size * 0.3))
		push = right * (across + 0.5 * (size - back) * turn) + fwd * 0.25 * (size + back - round)
	var most := clear * REPEL_MOST
	push /= sqrt(1.0 + push.length_squared() / (most * most))
	return Vector3(p.x + push.x * keep, p.y + lift * keep, p.z + push.y * keep)


# The ceiling under ([param x], [param z]), between its cells (bilinear: it only fades the steering out); the ground off the grid.
func _ceiling_at(x: float, z: float) -> float:
	if ceiling.is_empty() or rect.size.x <= 0.0:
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
	var xa := clampi(x0, 0, n - 1)
	var xb := clampi(x0 + 1, 0, n - 1)
	var ra := clampi(z0, 0, n - 1) * n
	var rb := clampi(z0 + 1, 0, n - 1) * n
	return lerpf(lerpf(ceiling[ra + xa], ceiling[ra + xb], fx), lerpf(ceiling[rb + xa], ceiling[rb + xb], fx), fz)


static func _cubic(a: float, b: float, c: float, d: float, f: float) -> float:
	return b + 0.5 * f * (c - a + f * (2.0 * a - 5.0 * b + 4.0 * c - d + f * (3.0 * (b - c) + d - a)))


static func _cell(grid: PackedFloat32Array, x: int, z: int) -> float:
	var n := CELLS
	return grid[clampi(z, 0, n - 1) * n + clampi(x, 0, n - 1)]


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
