extends RefCounted
class_name Course

## Course - a path without an end, made as it is followed: a frame (right, up, forward) carried along it and turned at each step
## about its own axes, by as much as three [Bend]s say at that length. What is held is a window about a place on it: stations
## [member step] apart, some behind it and more ahead ([method follow]).
##
## Carried, not fitted to points: it can loop and roll, and a bend held long enough comes right over. Each axis is the frame's
## own, so yaw, pitch and roll compose into spirals, never into a wobble about the world's. Forward is -z.
##
## The lengths of a bend's waves share no common measure, or the path would come back to one shape every so often.
##
## Test: tests/geometry/course_unit.gd


## How hard a path turns about one axis at each length: waves added together, [param size] in radians to a unit of length, the
## `length` of one round and the `phase` it begins at.
class Bend:
	extends RefCounted
	var _size := PackedFloat32Array()
	var _pace := PackedFloat32Array()
	var _phase := PackedFloat32Array()

	func wave(size: float, length: float, phase: float) -> void:
		_size.append(size)
		_pace.append(TAU / length)
		_phase.append(phase)

	func at(s: float) -> float:
		var sum := 0.0
		for i in _size.size():
			sum += _size[i] * sin(_pace[i] * s + _phase[i])
		return sum


var step := 0.5
var behind := 1
var ahead := 1
var yaw := Bend.new()
var pitch := Bend.new()
var roll := Bend.new()

## The stations held, the length along the path of the first of them being [member from].
var places := PackedVector3Array()
var frames: Array[Basis] = []
var from := 0.0


func _init(apart: float, held_behind: int, held_ahead: int) -> void:
	step = apart
	behind = maxi(1, held_behind)
	ahead = maxi(2, held_ahead)


## How many stations are held.
func size() -> int:
	return places.size()


## How long a stretch lies behind the place followed once the path is begun: where a follower sets out.
func lead() -> float:
	return float(behind) * step


## The path from its beginning, as its bends say now.
func begin() -> void:
	from = 0.0
	places = PackedVector3Array([Vector3.ZERO])
	frames = [Basis.IDENTITY]
	follow(0.0)


## Move the window on to the length [param s]: what is far behind it goes, and as much is made ahead.
func follow(s: float) -> void:
	while s - from > float(behind) * step:
		if places.size() < 3:            # further on than all that is held
			_extend()
		places.remove_at(0)
		frames.remove_at(0)
		from += step
	while places.size() < ahead + behind + 2:
		_extend()


func _extend() -> void:
	var last := places.size() - 1
	var b := frames[last]
	var s := from + float(last) * step
	b = b.rotated(b.y, yaw.at(s) * step)
	b = b.rotated(b.x, pitch.at(s) * step)
	b = b.rotated(-b.z, roll.at(s) * step)
	b = b.orthonormalized()      # thousands of turns of a kept frame would shear it
	places.append(places[last] - b.z * step)
	frames.append(b)


## The frame at the length [param s], between the stations held. Cubic, the turn as well as the place: along straight stretches an
## eye would change its way at every station, which is seen as a jitter.
func at(s: float) -> Transform3D:
	var along := (s - from) / step
	var i := clampi(floori(along), 1, places.size() - 3)
	var k := clampf(along - float(i), 0.0, 1.0)
	return Transform3D(
		Basis(Quaternion(frames[i]).spherical_cubic_interpolate(Quaternion(frames[i + 1]), Quaternion(frames[i - 1]),
			Quaternion(frames[i + 2]), k)),
		places[i].cubic_interpolate(places[i + 1], places[i - 1], places[i + 2], k))
