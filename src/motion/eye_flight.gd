extends RefCounted
class_name EyeFlight

## EyeFlight - one unbroken move of the eye from a shot into another, both going on as it flies: it sets off as the one was
## going and arrives as the other is, at rest with them at both ends ([method Hands.smooth]), however short the time it has.
##
## WHAT IT LOOKS AT GOES STRAIGHT FROM ONE SHOT'S TO THE OTHER'S AND THE EYE SWINGS ROUND THAT: by the way round and the pitch
## between the two, so two shots of one thing are a swing round it that never lets it go, and
## two places a sweep from one to the other, the frame never turning faster than the two shots differ. The way round is settled
## once for the whole flight ([member round]): two shots that face opposite ways and drift never have it turn back on itself.
##
## WHAT IS IN ITS WAY IT GOES OVER OR ROUND ([method planned]): the whole flight bent on one arc ([member arc]), the gentlest that
## leaves the least in the way, and none where what it would spare is less than the bending costs. How it is at either end is the
## two shots' own.
##
## Pure: made once for a change, then a function of the two shots and how far through it is. Test:
## tests/motion/eye_flight_unit.gd.

## How many stretches of a flight are looked at as it is planned.
const STRETCHES := 32
## The steepest an arc has it look down (degrees from level), where the shots themselves do not.
const STEEP := 78.0
## The arcs tried, in what is flown and looked across, and what one costs: the share of the flight it must clear to be worth its
## own size.
const ARCS := [0.08, 0.16, 0.28, 0.44]
const COST := 0.35

## How far round it goes (radians, below 0 the other way), as worked out halfway.
var round := 0.0
## How far off its way it is halfway (m).
var arc := Vector3.ZERO
var _turn := Quaternion.IDENTITY     # the turn from one shot to the other, where up is not the world's


## The flight from [param a] to [param b] the shorter way round, over nothing.
static func between(a: EyeShot, b: EyeShot) -> EyeFlight:
	var f := EyeFlight.new()
	f.round = angle_difference(_way(a), _way(b))
	f._turn = _facing(a).inverse() * _facing(b)
	if f._turn.w < 0.0:
		f._turn = -f._turn
	return f


## The flight from shot [param a] to [param b], each `(u: float) -> EyeShot` over the flight (0 to 1). [param blocked]
## `(from, to) -> bool`: whether something is in the way between two places near each other (none: nothing ever is).
static func planned(a: Callable, b: Callable, blocked := Callable()) -> EyeFlight:
	var out := between(a.call(0.5), b.call(0.5))
	if not blocked.is_valid():
		return out
	var going: Array[EyeShot] = []
	var coming: Array[EyeShot] = []
	for i in STRETCHES + 1:
		going.append(a.call(i / float(STRETCHES)))
		coming.append(b.call(i / float(STRETCHES)))
	var long := going[0].eye.distance_to(coming[-1].eye) + going[0].at.distance_to(coming[-1].at)
	var best := out._met(going, coming, blocked, 1.0)
	var level := going[0].up == Vector3.UP and coming[-1].up == Vector3.UP
	var over := Vector3.UP if level else out.shot(going[STRETCHES / 2], coming[STRETCHES / 2], 0.5).transform().basis.y
	var aside := (coming[-1].eye - going[0].eye).cross(over).normalized()
	# (over level ground nothing is gone under)
	var ways := [over, aside, -aside] if level else [over, aside, -aside, -over]
	for size: float in ARCS:
		for way: Vector3 in ways:
			# (one no better than free of everything is not looked at)
			if best <= size * COST:
				return out
			var tried := EyeFlight.new()
			tried.round = out.round
			tried._turn = out._turn
			tried.arc = way * size * long
			var met := tried._met(going, coming, blocked, best - size * COST) + size * COST
			if met < best:
				best = met
				out = tried
	return out


## The eye [param u] of the way through its time, from shot [param a] to [param b] as both are then.
func shot(a: EyeShot, b: EyeShot, u: float) -> EyeShot:
	if u <= 0.0:
		return a
	if u >= 1.0:
		return b
	var w := Hands.smooth(u)
	var far_a := maxf(a.eye.distance_to(a.at), 0.0001)
	var far_b := maxf(b.eye.distance_to(b.at), 0.0001)
	var far := lerpf(far_a, far_b, w)
	var at := a.at.lerp(b.at, w)
	var up := Vector3.UP
	var off: Vector3
	if a.up == Vector3.UP and b.up == Vector3.UP:
		var way := _way(a)
		var by := angle_difference(way, _way(b))
		by += TAU * roundf((round - by) / TAU)
		way += by * w
		var pitch := lerpf(_pitch(a), _pitch(b), w)
		off = Vector3(sin(way) * cos(pitch), sin(pitch), cos(way) * cos(pitch)) * far
	else:
		var from := _facing(a)
		var by := from.inverse() * _facing(b)
		if by.dot(_turn) < 0.0:
			by = -by
		var facing := (from * Quaternion.IDENTITY.slerpni(by, w)).normalized()
		off = facing * Vector3(0.0, 0.0, far)
		up = facing * Vector3.UP
	var lifted := off + arc * _arched(w)
	# (an arc over what it looks at never has it look straight down, where a frame has no up)
	var flat := Vector2(lifted.x, lifted.z).length()
	var steep := maxf(deg_to_rad(STEEP), absf(asin(clampf(off.y / far, -1.0, 1.0))))
	if up == Vector3.UP and lifted.y > off.y and flat > 0.00001 and lifted.y > flat * tan(minf(steep, 1.55)):
		var ahead := Vector3(lifted.x, 0.0, lifted.z) / flat * (lifted.y / tan(minf(steep, 1.55)) - flat)
		at -= ahead
		lifted += ahead
	var s := EyeShot.of(at + lifted, at, lerpf(a.fov, b.fov, w), lerpf(a.mini, b.mini, w))
	s.up = up
	if a.level is Transform3D and b.level is Transform3D:
		s.level = (a.level as Transform3D).interpolate_with(b.level, w)
	else:
		s.level = b.level
	return s


# How much of its arc there is [param w] of the way: none at either end, all of it halfway.
static func _arched(w: float) -> float:
	var x := 4.0 * w * (1.0 - w)
	return x * x


# The share of the flight from shots `going` to `coming`, stretch by stretch, that something is in the way of; no
# further than it takes to be more than `most`.
func _met(going: Array[EyeShot], coming: Array[EyeShot], blocked: Callable, most: float) -> float:
	var n := 0
	var was := going[0].eye
	for i in range(1, STRETCHES + 1):
		var now := shot(going[i], coming[i], i / float(STRETCHES)).eye
		n += int(bool(blocked.call(was, now)))
		if n > most * STRETCHES:
			break
		was = now
	return n / float(STRETCHES)


# Which way round what it looks at shot `s` is seen from, and how far over it (radians).
static func _way(s: EyeShot) -> float:
	return atan2(s.eye.x - s.at.x, s.eye.z - s.at.z)


static func _pitch(s: EyeShot) -> float:
	return atan2(s.eye.y - s.at.y, Vector2(s.eye.x - s.at.x, s.eye.z - s.at.z).length())


static func _facing(s: EyeShot) -> Quaternion:
	return s.transform().basis.get_rotation_quaternion()
