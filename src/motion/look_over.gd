extends RefCounted
class_name LookOver

## LookOver - how steeply something standing on a top is looked down on: as steeply as its look is set, less for something tall -
## seen face on rather than from above - but never so low that the frame's top edge looks past where the top ends, into the room
## behind it ([method pitch_for]). Through [FlatShot]'s fit: what must be in frame is points on the top and standing over it, y
## up, the reader at +z. What eases it is a row ([constant SCHEMA]).
##
## Pure. Test: tests/motion/look_over_unit.gd, tests/format/popup_camera_check.gd (a pop-up book on its desk).

const SCHEMA := {"type": "record", "fields": {
	"tall_from": {"type": "number", "min": 0.0, "max": 100.0, "default": 0.0,
		"blurb": "How tall a scene stands before its looks ease off their pitch."},
	"tall_ease": {"type": "number", "min": 0.0, "max": 1000.0, "default": 0.0,
		"blurb": "How many degrees less steeply it is looked at for each unit it stands taller than that (0: never)."},
	"least_pitch": {"type": "number", "min": 0.0, "max": 90.0, "default": 30.0,
		"blurb": "The least pitch a tall scene eases a look to (degrees; a look set lower keeps its own)."},
	"steepest": {"type": "number", "min": 1.0, "max": 89.0, "default": 80.0,
		"blurb": "The steepest it looks down to keep the room past the top out of frame (degrees)."}}}

## How many steps [method pitch_for] takes toward the lowest pitch that sees only the top, and how far a top edge that looks over
## it counts as reaching.
const STEPS := 3
const OVER := 1000.0


## What a look is seen through: half its frame across and up (its lens's tangents), and how far its camera may sway either way
## (across, about its line of sight, up) and breathe nearer, as [method FlatShot.fit] keeps room for.
class Seen extends RefCounted:
	var half := Vector2.ONE
	var lo := Vector3.ZERO
	var hi := Vector3.ZERO
	var breath := 0.0

	func _init(through: Vector2, least := Vector3.ZERO, most := Vector3.ZERO, nearer := 0.0) -> void:
		half = through
		lo = least
		hi = most
		breath = nearer

	## A look from [param pitch] degrees holding [param pts] at [param fill] of the frame.
	func fit(pts: PackedVector3Array, pitch: float, fill: float) -> FlatShot.Fit:
		return FlatShot.fit(pts, pitch, half, fill, lo, hi, breath)


var _from := 0.0
var _per := 0.0
var _least := 30.0
var _steepest := 80.0


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_from = float(r["tall_from"])
	_per = float(r["tall_ease"])
	_least = float(r["least_pitch"])
	_steepest = float(r["steepest"])


## [param pitch] degrees as set, for a scene standing [param tall] high.
func eased(pitch: float, tall: float) -> float:
	if tall <= _from or _per <= 0.0:
		return pitch
	return maxf(minf(pitch, _least), pitch - _per * (tall - _from))


## The pitch of a look set at [param pitch] degrees on a scene standing [param tall] high, holding [param pts] at [param fill] of
## the frame [param seen]: eased for the scene ([method eased]), but never so low that the frame's top edge, its camera tilted as
## low as its sway goes, looks past the top's far edge, [param room] behind the middle (0: no such bound) - steeper than set where
## even that would. Found by false position over the pitch, the top edge's reach changing smoothly with it.
func pitch_for(pts: PackedVector3Array, pitch: float, tall: float, room: float, fill: float, seen: Seen) -> float:
	var a := eased(pitch, tall)
	if room <= 0.0:
		return a
	var ga := _spare(pts, a, room, fill, seen)
	if ga >= 0.0:
		return a
	var b := pitch
	var gb := _spare(pts, b, room, fill, seen) if b > a else ga
	if gb < 0.0:
		a = maxf(a, b)
		ga = gb
		b = _steepest
		gb = _spare(pts, b, room, fill, seen)
		if gb < 0.0:
			return b
	for _i in STEPS:
		var m := (a + b) * 0.5
		if ga > -OVER:
			m = clampf(a + (b - a) * -ga / (gb - ga), lerpf(a, b, 0.1), lerpf(a, b, 0.9))
		var gm := _spare(pts, m, room, fill, seen)
		if gm >= 0.0:
			b = m
			gb = gm
		else:
			a = m
			ga = gm
	return b


## How much of the top is left past where the frame's top edge meets it (below 0: it looks past).
static func _spare(pts: PackedVector3Array, pitch: float, room: float, fill: float, seen: Seen) -> float:
	return room + top_reach(seen.fit(pts, pitch, fill), pitch, seen.lo.z, seen.half.y)


## The pitch of a look held at [param aim] from [param dist] away, set at [param pitch] degrees: steeper where its frame's top
## edge ([param up] over its middle) would look past the top, [param room] behind the middle.
func pitch_from(aim: Vector3, dist: float, pitch: float, room: float, up: float) -> float:
	var f := FlatShot.Fit.new()
	f.aim = aim
	f.dist = dist
	if room <= 0.0 or room + top_reach(f, pitch, 0.0, up) >= 0.0:
		return pitch
	var low := pitch
	var high := _steepest
	for _i in STEPS + 2:
		var mid := (low + high) * 0.5
		if room + top_reach(f, mid, 0.0, up) >= 0.0:
			high = mid
		else:
			low = mid
	return high


## How far toward the reader (z; behind the middle below 0) the look [param f] from [param pitch] degrees, tilted [param tilt]
## more, meets the top at the upper edge of a frame [param up] high (its lens's tangent up from the middle): -[constant OVER]
## where that edge looks over it.
static func top_reach(f: FlatShot.Fit, pitch: float, tilt: float, up: float) -> float:
	var eye := FlatShot.eye_at(f.aim, f.dist, pitch, tilt, 0.0)
	var fwd := (f.aim - eye).normalized()
	var top := (fwd + fwd.cross(Vector3.UP).normalized().cross(fwd) * up).normalized()
	if top.y >= -1e-4:
		return -OVER
	return maxf(eye.z - top.z * eye.y / top.y, -OVER)


## The part of the edge from [param a] to [param b] between [param from] and [param to] across (x), its two ends appended to
## [param out]; nothing where it lies wholly outside.
static func cut_to(a: Vector3, b: Vector3, from: float, to: float, out: PackedVector3Array) -> void:
	if maxf(a.x, b.x) < from or minf(a.x, b.x) > to:
		return
	if absf(b.x - a.x) < 1e-6:
		out.append_array([a, b])
		return
	out.append(a.lerp(b, clampf((from - a.x) / (b.x - a.x), 0.0, 1.0)))
	out.append(a.lerp(b, clampf((to - a.x) / (b.x - a.x), 0.0, 1.0)))
