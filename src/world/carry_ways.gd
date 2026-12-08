extends RefCounted
class_name CarryWays

## CarryWays - the ways a thing is carried over a set (next/formats_as_data.md): off where it stands and on to where it goes over
## what lies under its way ([method carry]), up to a mouth in an arc ([method arc]), slid out from under what reaches over it
## ([method slide]), and the searches for the lowest way that keeps clear of the set - each asked of the set through a callable,
## so any set can answer ([method route], [method drawn], [method arc_lift]); and how fast a way goes at its quickest ([method
## rate]). Pure.
##
## Test: tests/world/carry_ways_unit.gd, tests/legacy/bespoke/dispatch_check.gd (the tablet's and the mug's ways).

## A thing carried ([method carry]): the share of its way it spends going straight up out of where it stood (and straight down
## into where it goes).
const RISE := 0.3
## How many steps a way is measured in for how fast it goes at its quickest ([method rate]).
const STEPS := 32


## Where a thing is [param u] of its way from [param a] to [param b] carried over [param by] (its way bends toward `by.x, by.z`,
## at `by.y` over what lies under it): straight up out of where it stood first and straight down into where it goes, turning on
## the way.
static func carry(a: Transform3D, b: Transform3D, u: float, by: Vector3) -> Transform3D:
	var over := by.y
	var up := RISE if a.origin.y < over else 0.0
	var down := RISE if b.origin.y < over else 0.0
	var h := Hands.smooth(clampf((u - up) / maxf(1.0 - up - down, 1e-3), 0.0, 1.0))
	var o := a.origin * ((1.0 - h) * (1.0 - h)) + by * (2.0 * h * (1.0 - h)) + b.origin * (h * h)
	var floor_y := over
	if u < up:
		floor_y = lerpf(a.origin.y, over, Hands.smooth(u / up))
	elif u > 1.0 - down:
		floor_y = lerpf(over, b.origin.y, Hands.smooth((u - (1.0 - down)) / down))
	o.y = maxf(lerpf(a.origin.y, b.origin.y, Hands.smooth(u)), floor_y)
	var q := a.basis.get_rotation_quaternion().slerp(b.basis.get_rotation_quaternion(), h)
	return Transform3D(Basis(q), o)


## How fast the way [param at] (`(u) -> Vector3`, 0 to 1) goes at its quickest (m a unit of its way), over [constant STEPS] steps.
static func rate(at: Callable) -> float:
	var most := 0.0
	var last: Vector3 = at.call(0.0)
	for i in range(1, STEPS + 1):
		var p: Vector3 = at.call(float(i) / float(STEPS))
		most = maxf(most, p.distance_to(last) * float(STEPS))
		last = p
	return most


## Each step of a carry from [param home] to [param held] by [param route] ([method carry]), [param n] of them past its first
## moment (where it still stands in its place).
static func carry_way(home: Transform3D, held: Transform3D, route: Vector3, n := 40) -> Array:
	var out: Array = []
	for i in range(1, n + 1):
		out.append(carry(home, held, float(i) / float(n), route))
	return out


## A thing slid from [param home] to [param out], a step a centimeter or less.
static func slide(home: Transform3D, out: Transform3D) -> Array:
	var way: Array = []
	var n := maxi(int(ceil(home.origin.distance_to(out.origin) / 0.01)), 1)
	for i in range(1, n + 1):
		way.append(home.interpolate_with(out, float(i) / float(n)))
	return way


## A thing at [param at] raised straight up [param high] (m), a step a centimeter.
static func rise(at: Transform3D, high: float) -> Array:
	var way: Array = []
	for i in range(1, int(ceil(high / 0.01)) + 1):
		way.append(at.translated(Vector3.UP * minf(float(i) * 0.01, high)))
	return way


## What a carry from [param home] to [param held] may bend by (x, z), the straightest first: straight; half round; out toward the
## near side as far as the hand, then along; and drawn out [param draw] past the hand first, as a thing is taken from beside what
## stands close in front of it.
static func vias(home: Vector3, held: Vector3, draw: float) -> Array[Vector3]:
	var mid := home.lerp(held, 0.5)
	var corner := Vector3(home.x, mid.y, held.z)
	return [mid, mid.lerp(corner, 0.5), corner, corner + Vector3(0.0, 0.0, draw)]


## The lowest way from [param home] to [param held] that keeps clear ([param clears]: `(via, over) -> bool`): the straightest of
## [param ways] that clears no higher than the hand holds it, as low as it does; else the lowest that clears by any of them, at
## [param over]'s most (its least the lowest tried); straight at the most where nothing does. Its bend `(x, height, z)`.
static func route(home: Transform3D, held: Transform3D, ways: Array[Vector3], over: Vector2, clears: Callable) -> Vector3:
	var hand := held.origin.y - home.origin.y
	for via in ways:
		var o := over.x
		while o < hand + 0.001:
			if clears.call(via, o):
				return Vector3(via.x, home.origin.y + o, via.z)
			o += 0.01
	var o := maxf(hand, over.x) + 0.01
	while o < over.y + 0.001:
		for via in ways:
			if clears.call(via, o):
				return Vector3(via.x, home.origin.y + o, via.z)
		o += 0.01
	return Vector3(ways[0].x, home.origin.y + over.y, ways[0].z)


## Where a thing lying at [param home] is slid out to before it is lifted toward [param held]: where it lies, where it rises clear
## ([param rises]: `(at) -> bool`); else the least way out ([param step] at a time, at most [param most]) from which it rises
## clear, sliding clear ([param slides]: `(home, out) -> bool`), and [param more] further where that is clear too - toward the
## hand first, then toward the near side, then either way across. Where it lies when none is.
static func drawn(home: Transform3D, held: Transform3D, rises: Callable, slides: Callable, step: float, most: float,
		more: float) -> Transform3D:
	if rises.call(home):
		return home
	var toward := Vector3(held.origin.x - home.origin.x, 0.0, held.origin.z - home.origin.z).normalized()
	for dir: Variant in [toward, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var s := step
		while s <= most + 0.0001:
			var out := Transform3D(home.basis, home.origin + (dir as Vector3) * s)
			if rises.call(out) and slides.call(home, out):
				var further := Transform3D(home.basis, out.origin + (dir as Vector3) * more)
				return further if rises.call(further) and slides.call(home, further) else out
			s += step
	return home


## Where a thing is [param s] of its arc from [param home] up to a mouth at [param mouth], lifted [param lift] out of where it
## stood: a cubic curve from there up and over, coming up to the mouth from [param under] below it and [param nearer] nearer the
## near side.
static func arc(home: Vector3, mouth: Vector3, lift: float, s: float, nearer: float, under: float) -> Vector3:
	var flat := Vector3(home.x - mouth.x, 0.0, home.z - mouth.z)
	var back := flat.normalized() * nearer if flat.length() > 1e-4 else Vector3.ZERO
	var p1 := home + Vector3(0.0, lift, 0.0)
	var p2 := mouth + back + Vector3(0.0, -under, 0.0)
	var u := clampf(s, 0.0, 1.0)
	var v := 1.0 - u
	return home * (v * v * v) + p1 * (3.0 * v * v * u) + p2 * (3.0 * v * u * u) + mouth * (u * u * u)


## The arc ([method arc]) sampled in 24 steps.
static func arc_samples(home: Vector3, mouth: Vector3, lift: float, nearer: float, under: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in range(1, 25):
		out.append(arc(home, mouth, lift, float(i) / 24.0, nearer, under))
	return out


## How far a thing is lifted on its arc ([method arc]): the least of [param lifts] (at its most, the tallest) whose way keeps
## clear ([param clears]: `(samples) -> bool`), 2 cm at a time.
static func arc_lift(home: Vector3, mouth: Vector3, lifts: Vector2, nearer: float, under: float, clears: Callable) -> float:
	var lift := lifts.x
	while lift < lifts.y and not clears.call(arc_samples(home, mouth, lift, nearer, under)):
		lift += 0.02
	return minf(lift, lifts.y)


## The least seconds a way takes at the show audit's pace ([method ShowAudit.least_secs]) with the camera at spot [param spot]
## (`{eye, aim}`): [param way_of] makes the way for that camera (`(camera) -> (u) -> Vector3`, a point for each share of it, eased
## as it is posed); worked out once, kept in [param cache] by [param key] and the spot.
static func least_secs(cache: Dictionary, spot: Dictionary, key: String, way_of: Callable) -> float:
	var k := "%s|%s|%s" % [key, str(spot.get("aim")), str(spot.get("eye"))]
	if not cache.has(k):
		var cam := Transform3D(Basis.looking_at((spot["aim"] as Vector3) - (spot["eye"] as Vector3), Vector3.UP), spot["eye"])
		cache[k] = ShowAudit.least_secs(rate(way_of.call(cam)), 1.0)
	return float(cache[k])


## A thing held at [param local] in the eye's frame, the eye at [param cam_xf]: as far out as it is held where that keeps clear
## ([param clears]: `(xf) -> bool`), else the farthest out along its line from the eye that does, down to [param nearest] of the
## way; where none does, as it is held.
static func held_before(cam_xf: Transform3D, local: Transform3D, clears: Callable, nearest: float) -> Transform3D:
	var full := cam_xf * local
	if clears.call(full):
		return full
	var lo := nearest
	var hi := 1.0
	if not clears.call(cam_xf * Transform3D(local.basis, local.origin * lo)):
		return full
	for i in 8:
		var mid := (lo + hi) * 0.5
		if clears.call(cam_xf * Transform3D(local.basis, local.origin * mid)):
			lo = mid
		else:
			hi = mid
	return cam_xf * Transform3D(local.basis, local.origin * lo)
