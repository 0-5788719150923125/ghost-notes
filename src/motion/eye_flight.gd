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
## BETWEEN TWO THINGS ITS PICTURE GATHERS SPEED ONCE AND LOSES IT ONCE ([member pace]): where the eye is near what it looks at it
## goes slower than where it is far off, so leaving a thing close by for one a long way away draws back from it before it sweeps
## on.
##
## HOW LONG IT NEEDS is its own to say ([method needs]): the picture never moves faster through it than [constant GENTLE], so a
## flight across a place takes longer than one across a room.
##
## TWO SHOTS GOING ROUND ONE THING THE SAME WAY ([method both_round]) are never flown between by turning back ([method
## turned_back]): who flies it gives it the time in which their own going round carries it there, or has it go on all the way
## round ([method planned]'s `turns`) where there is time for that ([constant ROUNDING]).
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
## The least a stretch counts for in its pace, a share of what they all do: where its picture hardly moves it still goes on.
const PACE_LEAST := 0.15
## The fastest a gentle flight moves its picture: how far the eye goes a second, a share of how far off what it looks at is, and
## how far it turns (radians a second).
const GENTLE := 0.36
## ...and the fastest one that goes all the way round moves it: the same thing in the middle of the frame throughout.
const ROUNDING := 0.52
## How near each other what two shots look at is for it to be one thing, a share of how far off the nearer is seen from; how far
## round a shot goes over a flight to be going round it (radians); and how far back a flight may turn unseen (radians).
const ONE_THING := 0.5
const GOING := 0.03
const BACK := 0.035

## How calm every flight is, 0 to 1 (the Camera card's Calm, [constant CameraFollow.FIELDS]): calmer, it moves its picture slower
## ([method needs]) and its arcs are rounder ([method _arched]). Set by who plans flights, before planning them.
static var calm := 0.0

## How far round it goes (radians, below 0 the other way), as worked out halfway.
var round := 0.0
## How far off its way it is halfway (m).
var arc := Vector3.ZERO
## How much of its way is behind it, by how much of its picture's moving is, evenly from none to all; empty, the same.
var pace := PackedFloat32Array()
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
## [param turns]: how many times all the way round it goes besides (below 0 the other way).
static func planned(a: Callable, b: Callable, blocked := Callable(), turns := 0) -> EyeFlight:
	var out := between(a.call(0.5), b.call(0.5))
	out.round += TAU * turns
	if not blocked.is_valid():
		out._pace(a, b)
		return out
	var going: Array[EyeShot] = []
	var coming: Array[EyeShot] = []
	var many := STRETCHES * (1 + 2 * absi(turns))
	for i in many + 1:
		going.append(a.call(i / float(many)))
		coming.append(b.call(i / float(many)))
	var long := going[0].eye.distance_to(coming[-1].eye) + going[0].at.distance_to(coming[-1].at)
	var best := out._met(going, coming, blocked, 1.0)
	var level := going[0].up == Vector3.UP and coming[-1].up == Vector3.UP
	var over := Vector3.UP if level else out.shot(going[many / 2], coming[many / 2], 0.5).transform().basis.y
	var aside := (coming[-1].eye - going[0].eye).cross(over).normalized()
	# (over level ground nothing is gone under)
	var ways := [over, aside, -aside] if level else [over, aside, -aside, -over]
	for size: float in ARCS:
		for way: Vector3 in ways:
			# (one no better than free of everything is not looked at)
			if best <= size * COST:
				out._pace(a, b)
				return out
			var tried := EyeFlight.new()
			tried.round = out.round
			tried._turn = out._turn
			tried.arc = way * size * long
			var met := tried._met(going, coming, blocked, best - size * COST) + size * COST
			if met < best:
				best = met
				out = tried
	out._pace(a, b)
	return out


# Works out its pace from shot `a` to `b`, each as `planned` takes them: none between two of one thing, whose own going round
# carries it evenly already.
func _pace(a: Callable, b: Callable) -> void:
	pace = PackedFloat32Array()
	if one_thing(a.call(0.5), b.call(0.5)):
		return
	var many := STRETCHES * (1 + 2 * roundi(absf(round) / TAU))
	var ways := PackedFloat32Array()
	var moved := PackedFloat32Array()
	var all := 0.0
	var was := shot(a.call(0.0), b.call(0.0), 0.0)
	for i in range(1, many + 1):
		var u := i / float(many)
		var now := shot(a.call(u), b.call(u), u)
		ways.append(Hands.smooth(u))
		moved.append(_moved(was, now))
		all += moved[-1]
		was = now
	if all <= 0.0001:
		return
	var gone := PackedFloat32Array([0.0])
	var before := 0.0
	for i in many:
		gone.append(gone[i] + moved[i] + all * PACE_LEAST * (ways[i] - before))
		before = ways[i]
	ways.insert(0, 0.0)
	var out := PackedFloat32Array([0.0])
	var k := 1
	for i in range(1, many):
		var want := gone[-1] * i / many
		while gone[k] < want:
			k += 1
		out.append(lerpf(ways[k - 1], ways[k], (want - gone[k - 1]) / maxf(gone[k] - gone[k - 1], 0.000001)))
	out.append(1.0)
	pace = out


# How much of its way is behind it `u` of the way through its time.
func _along(u: float) -> float:
	var w := Hands.smooth(u)
	var last := pace.size() - 1
	if last < 1:
		return w
	var i := mini(int(w * last), last - 1)
	var before := pace[i - 1] if i > 0 else -pace[1]
	var after := pace[i + 2] if i + 2 <= last else 2.0 - pace[last - 1]
	return clampf(cubic_interpolate(pace[i], pace[i + 1], before, after, w * last - i), 0.0, 1.0)


# How far the picture moves from shot `was` to `now`: how far the eye goes, a share of how far off what it looks at is, and how
# far it turns (radians).
static func _moved(was: EyeShot, now: EyeShot) -> float:
	var off := maxf(minf(was.eye.distance_to(was.at), now.eye.distance_to(now.at)), 0.0001)
	return was.eye.distance_to(now.eye) / off + (was.at - was.eye).angle_to(now.at - now.eye)


## How long it has to take (s) from shot [param a] to [param b], each as [method planned] takes them, for its picture to move no
## faster than [constant GENTLE] anywhere along it.
func needs(a: Callable, b: Callable) -> float:
	return rush(a, b) / (GENTLE * (1.0 - 0.6 * calm))


## How fast its picture moves where it moves fastest, from shot [param a] to [param b] as [method planned] takes them, were it
## flown in one second: over its time, the speed [constant GENTLE] is said in.
func rush(a: Callable, b: Callable) -> float:
	var most := 0.0
	var was := shot(a.call(0.0), b.call(0.0), 0.0)
	for i in range(1, STRETCHES + 1):
		var u := i / float(STRETCHES)
		var now := shot(a.call(u), b.call(u), u)
		most = maxf(most, _moved(was, now))
		was = now
	return most * STRETCHES


## Whether shots [param s] and [param n] look at one thing.
static func one_thing(s: EyeShot, n: EyeShot) -> bool:
	return s.at.distance_to(n.at) <= ONE_THING * minf(s.eye.distance_to(s.at), n.eye.distance_to(n.at))


## Which way round both shots [param a] and [param b], each as [method planned] takes them, go round one thing as it is flown
## (1, or -1 the other way); 0 where they go opposite ways, one stays where it is, or they look at two things.
static func both_round(a: Callable, b: Callable) -> int:
	for u: float in [0.0, 1.0]:
		var s: EyeShot = a.call(u)
		var n: EyeShot = b.call(u)
		if s.up != Vector3.UP or n.up != Vector3.UP or not one_thing(s, n):
			return 0
	var gone := Vector2.ZERO
	for i in STRETCHES:
		var u := i / float(STRETCHES)
		var v := (i + 1) / float(STRETCHES)
		gone += Vector2(angle_difference(_way(a.call(u)), _way(a.call(v))), angle_difference(_way(b.call(u)), _way(b.call(v))))
	if absf(gone.x) < GOING or absf(gone.y) < GOING or signf(gone.x) != signf(gone.y):
		return 0
	return int(signf(gone.x))


## How far it turns back (radians) on its way from shot [param a] to [param b], each as [method planned] takes them, where both
## go round [param way] ([method both_round]).
func turned_back(a: Callable, b: Callable, way: int) -> float:
	var back := 0.0
	var was := _way(a.call(0.0))
	for i in range(1, STRETCHES + 1):
		var u := i / float(STRETCHES)
		var now := _way(shot(a.call(u), b.call(u), u))
		back += maxf(-way * angle_difference(was, now), 0.0)
		was = now
	return back


## The eye [param u] of the way through its time, from shot [param a] to [param b] as both are then.
func shot(a: EyeShot, b: EyeShot, u: float) -> EyeShot:
	if u <= 0.0:
		return a
	if u >= 1.0:
		return b
	var w := _along(u)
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
	return pow(x, 2.0 - calm)


# The share of the flight from shots `going` to `coming`, stretch by stretch, that something is in the way of; no
# further than it takes to be more than `most`.
func _met(going: Array[EyeShot], coming: Array[EyeShot], blocked: Callable, most: float) -> float:
	var n := 0
	var was := going[0].eye
	var many := going.size() - 1
	for i in range(1, many + 1):
		var now := shot(going[i], coming[i], i / float(many)).eye
		n += int(bool(blocked.call(was, now)))
		if n > most * many:
			break
		was = now
	return n / float(many)


# Which way round what it looks at shot `s` is seen from, and how far over it (radians).
static func _way(s: EyeShot) -> float:
	return atan2(s.eye.x - s.at.x, s.eye.z - s.at.z)


static func _pitch(s: EyeShot) -> float:
	return atan2(s.eye.y - s.at.y, Vector2(s.eye.x - s.at.x, s.eye.z - s.at.z).length())


static func _facing(s: EyeShot) -> Quaternion:
	return s.transform().basis.get_rotation_quaternion()
