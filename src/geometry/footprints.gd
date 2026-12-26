extends RefCounted
class_name Footprints

## Footprints - where the ground is taken, for what walks on it: each solid's outline, a box turned as it stands with its corners
## rounded, from how low to how high it reaches. A walker is moved out of what it would be inside of ([method out_of]), asks how
## far off the nearest is ([method near]) and how high what is under it gets ([method top_at]). Lengths in cm.
##
##   var solid := Footprints.new(4.0, ground)            # squares about as wide as a few of the walker's lengths, over that ground
##   solid.add(Vector2(3, 1), Vector2(2, 1), 0.3, 0, 5)   # its middle, half its width and depth, its turn, its foot and top
##   p = solid.out_of(p, 0.6)
##
## Test: tests/geometry/footprints_unit.gd.

## How round a corner is, a share of the shorter side's half.
const ROUND := 0.35
## What is close by a place is told of a small square round it, so many to a square, as far as this share of one: asked for over
## and over, it is found once.
const FINE := 4.0
const CLOSE := 0.6

var at := PackedVector2Array()
var half := PackedVector2Array()
var turn := PackedVector2Array()     # its turn's cosine and sine
var low := PackedFloat32Array()
var high := PackedFloat32Array()
var _square := 1.0
var _within := Rect2()               # the ground asked about, none: anywhere
var _in := {}                        # a square -> the solids over it
var _by := {}                        # a small square -> those close to it, as they are asked for


func _init(square: float, within := Rect2()) -> void:
	_square = maxf(square, 1e-6)
	_within = within


func add(mid: Vector2, halves: Vector2, yaw: float, foot: float, top: float) -> int:
	var i := at.size()
	_by.clear()
	at.append(mid)
	half.append(halves)
	turn.append(Vector2(cos(yaw), sin(yaw)))
	low.append(foot)
	high.append(top)
	var c := turn[i].abs()
	var reach := Vector2(halves.x * c.x + halves.y * c.y, halves.x * c.y + halves.y * c.x)
	var from := mid - reach
	var to := mid + reach
	if _within.has_area():
		# (a great thing beside a mite's ground is only told of where that is)
		from = from.max(_within.position)
		to = to.min(_within.end)
	var a := Vector2i((from / _square).floor()) - Vector2i.ONE
	var b := Vector2i((to / _square).floor()) + Vector2i.ONE
	for z in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var here: PackedInt32Array = _in.get(Vector2i(x, z), PackedInt32Array())
			here.append(i)
			_in[Vector2i(x, z)] = here
	return i


## How far [param p] is outside solid [param i] (below 0 inside), and the way straight out of it: (x, z, how far).
func off(i: int, p: Vector2) -> Vector3:
	var d := p - at[i]
	var c := turn[i]
	# (a thing turned by its yaw has its own x along (cos, -sin))
	var q := Vector2(d.x * c.x - d.y * c.y, d.x * c.y + d.y * c.x)
	var r := minf(half[i].x, half[i].y) * ROUND
	var e := q.abs() - half[i] + Vector2(r, r)
	var way := Vector2.ZERO
	var far := 0.0
	if e.x > 0.0 and e.y > 0.0:
		far = e.length()
		way = e / far
	elif e.x > e.y:
		far = e.x
		way = Vector2(1.0, 0.0)
	else:
		far = e.y
		way = Vector2(0.0, 1.0)
	way *= Vector2(-1.0 if q.x < 0.0 else 1.0, -1.0 if q.y < 0.0 else 1.0)
	return Vector3(way.x * c.x + way.y * c.y, way.y * c.x - way.x * c.y, far - r)


## The solids in the square [param p] is in and those next to it reach into.
func by(p: Vector2) -> PackedInt32Array:
	return _in.get(Vector2i((p / _square).floor()), PackedInt32Array())


## The solids no farther than [constant CLOSE] of a square from [param p], and perhaps a few a little farther.
func close(p: Vector2) -> PackedInt32Array:
	var c := Vector2i((p / _square * FINE).floor())
	if _by.has(c):
		return _by[c]
	var mid := (Vector2(c) + Vector2(0.5, 0.5)) * _square / FINE
	var out := PackedInt32Array()
	for i in by(mid):
		if off(i, mid).z < _square * (CLOSE + 0.71 / FINE):
			out.append(i)
	_by[c] = out
	return out


## The nearest solid close to [param p] ([method close]), and how far off (cm): (its number, how far), (-1, INF) where there is
## none.
func near(p: Vector2) -> Vector2:
	var best := Vector2(-1.0, INF)
	for i in close(p):
		var d := off(i, p).z
		if d < best.y:
			best = Vector2(i, d)
	return best


## [param p] moved [param room] clear of every solid it is in or too near to; as it is where it is clear. Between two too near to
## one another for it to pass it stays in one of them ([method near] says so).
func out_of(p: Vector2, room: float) -> Vector2:
	var out := p
	for _again in 4:
		var moved := false
		for i in close(out):
			var o := off(i, out)
			if o.z < room:
				out += Vector2(o.x, o.y) * (room - o.z + room * 0.01)
				moved = true
		if not moved:
			break
	return out


## How high the highest solid within [param room] of [param p] reaches (cm), -INF over open ground.
func top_at(p: Vector2, room: float) -> float:
	var out := -INF
	for i in close(p):
		if high[i] > out and off(i, p).z < room:
			out = high[i]
	return out
