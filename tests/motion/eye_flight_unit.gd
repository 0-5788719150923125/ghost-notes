extends "res://tests/unit_ok_case.gd"

## eye_flight_unit - the eye's one unbroken move from a shot into another ([EyeFlight]). It holds:
##
## - it begins as the one shot and ends as the other, both going on meanwhile, with no jump in where it is, which way it looks or
##   how fast it goes at either end, however short (control: a cut between the two is a jump);
## - between two shots of one thing it goes round it, looking at it all the while, never nearer than the nearer of the two
##   (control: a straight line between them passes close by it);
## - its frame never turns faster than the two shots differ, eased, however far apart what they look at is;
## - shots that face opposite ways and drift past it are flown between one way round (control: the shorter way round, asked anew
##   each moment, turns back on itself);
## - what stands between is gone over, the ends left as they are, the frame's up never flipped (control: with nothing there it
##   goes straight), and no arc made for what a moment of it is under;
## - what has no over is gone round (control: straight there it goes through);
## - a slab that floats is never gone through, even from a shot close under it, where its margin is in the way from the start: the
##   flight dips out from under it (control: straight there it goes through, and is known to);
## - the time it needs is the time in which its picture moves no faster than is gentle, the longer the further it goes (control:
##   in a third of that it rushes).
## - two shots going round one thing the same way are known for it, and how far a flight between them turns back; told to, it goes
##   on all the way round, never back (control: two that go opposite ways, or look at two things, are no such pair).
## - between shots whose up is not the world's it turns from the one's to the other's.
## - its picture gathers speed once and loses it once, from a thing close by to one far off and back (control: with no pace of its
##   own it moves faster at its fastest);
## - two shots that go on by themselves all the while are flown between as evenly: that is no part of its pace;
## - one that arrives at rest, the next shot going off against it, slows down to it: never fastest just before it (control: one
##   that hurries its last stretch is seen to).
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=eye_flight_unit`)


func _init() -> void:
	_ends()
	_round()
	_turns()
	_opposite()
	_over()
	_band()
	_slab()
	_ups()
	_needs()
	_all_round()
	_paced()
	_arrives()
	_drifting()
	print("eye_flight_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _still(s: EyeShot) -> Callable:
	return func(_u: float) -> EyeShot: return s


# A shot drifting by `by` over the flight.
static func _drift(eye: Vector3, at: Vector3, by: Vector3) -> Callable:
	return func(u: float) -> EyeShot: return EyeShot.of(eye + by * u, at, 40.0)


static func _looks(s: EyeShot) -> Vector3:
	return (s.at - s.eye).normalized()


func _ends() -> void:
	var a := _drift(Vector3(-9.0, 6.0, -8.0), Vector3(0.5, 4.0, -4.0), Vector3(1.0, 0.0, -1.0))
	var b := _drift(Vector3(-3.0, 4.0, -1.5), Vector3(0.5, 4.0, -4.0), Vector3(0.5, 0.0, -0.5))
	var f := EyeFlight.planned(a, b)
	var e := 1.0 / 2000.0
	var gap := 0.0
	for at: Array in [[a, 0.0, e], [b, 1.0, -e]]:
		var own: EyeShot = (at[0] as Callable).call(at[1])
		var own_next: EyeShot = (at[0] as Callable).call(float(at[1]) + float(at[2]))
		var u := float(at[1]) + float(at[2])
		var s := f.shot(a.call(u), b.call(u), u)
		gap = maxf(gap, ((s.eye - own.eye) - (own_next.eye - own.eye)).length() / e)
		gap = maxf(gap, _looks(s).angle_to(_looks(own_next)) / e)
	_ok(gap < 0.02, "at either end it is the shot's own, going as it goes (%.4f off its speed)" % gap)
	var most := 0.0
	var was := f.shot(a.call(0.0), b.call(0.0), 0.0)
	for i in range(1, 76):
		var u := i / 75.0
		var s := f.shot(a.call(u), b.call(u), u)
		most = maxf(most, s.eye.distance_to(was.eye))
		was = s
	var cut := (a.call(0.0) as EyeShot).eye.distance_to((b.call(0.0) as EyeShot).eye)
	_ok(most < cut * 0.05 and cut > 5.0, "over 75 frames no frame is a jump (%.3f m the most; a cut, %.1f)" % [most, cut])


func _round() -> void:
	var a := EyeShot.of(Vector3(-4.0, 2.0, 0.6), Vector3.ZERO, 50.0)
	var b := EyeShot.of(Vector3(3.0, 1.0, 0.4), Vector3.ZERO, 60.0)
	var f := EyeFlight.between(a, b)
	var near := INF
	var straight := INF
	var held := true
	for i in 51:
		var s := f.shot(a, b, i / 50.0)
		near = minf(near, s.eye.length())
		straight = minf(straight, a.eye.lerp(b.eye, i / 50.0).length())
		held = held and _looks(s).dot(-s.eye.normalized()) > 0.99999
	_ok(held and near > b.eye.length() - 0.001, "round one thing it looks at it all the way, no nearer than it was (%.2f m)"
		% near)
	_ok(straight < b.eye.length() * 0.7, "control: straight there it would pass %.2f m from it" % straight)


func _turns() -> void:
	var most := 0.0
	for pair: Array in [
			[EyeShot.of(Vector3(0, 8, 6), Vector3.ZERO, 30.0),
				EyeShot.of(Vector3(0.3, 0.04, 0.2), Vector3(0.6, 0.05, 0.2), 52.0)],
			[EyeShot.of(Vector3(1, 0.3, 11), Vector3(1, 0.2, 9), 58.0),
				EyeShot.of(Vector3(-11, 0.7, 9), Vector3(-3, 0.2, 2.7), 58.0)],
			[EyeShot.of(Vector3(2, 1, 0), Vector3(1.9, 1, 0), 58.0), EyeShot.of(Vector3(-2, 1, 0.1), Vector3(-9, 1, 0), 58.0)]]:
		var f := EyeFlight.between(pair[0], pair[1])
		var yaw := absf(f.round)
		var whole := yaw + absf(asin(_looks(pair[0]).y) - asin(_looks(pair[1]).y))
		for i in 200:
			var by := _looks(f.shot(pair[0], pair[1], i / 200.0)).angle_to(_looks(f.shot(pair[0], pair[1], (i + 1) / 200.0)))
			most = maxf(most, by * 200.0 / maxf(whole, 0.001))
	_ok(most < 1.9, "the frame turns no faster than the shots differ, eased (%.2f of it at the quickest)" % most)


func _opposite() -> void:
	# (a half turn apart to begin with, a little more than that by the end)
	var a := _still(EyeShot.of(Vector3(0, 1, 5), Vector3.ZERO, 40.0))
	var b := func(u: float) -> EyeShot: return EyeShot.of(Vector3(sin(PI - 0.2 + 0.4 * u) * 5.0, 1.0, cos(PI - 0.2 + 0.4 * u) * 5.0),
		Vector3.ZERO, 40.0)
	var f := EyeFlight.planned(a, b)
	var jump := 0.0
	var anew := 0.0
	for i in range(1, 201):
		var u := i / 200.0
		var v := (i - 1) / 200.0
		jump = maxf(jump, f.shot(a.call(u), b.call(u), u).eye.distance_to(f.shot(a.call(v), b.call(v), v).eye))
		anew = maxf(anew, EyeFlight.between(a.call(u), b.call(u)).shot(a.call(u), b.call(u), u).eye.distance_to(
			EyeFlight.between(a.call(v), b.call(v)).shot(a.call(v), b.call(v), v).eye))
	_ok(jump < 0.3, "between opposite ways it goes one way round (%.3f m the most in a step)" % jump)
	_ok(anew > 3.0, "control: the way round asked anew each moment jumps %.1f m" % anew)


func _over() -> void:
	var a := _still(EyeShot.of(Vector3(-5, 1, 0), Vector3(-3, 0.8, 0), 50.0))
	var b := _still(EyeShot.of(Vector3(5, 1, 0), Vector3(7, 0.8, 0), 50.0))
	var ridge := func(x: float, _z: float) -> float: return 3.0 * exp(-x * x / 2.0)
	var under := func(high: Callable) -> Callable:
		return func(_p: Vector3, q: Vector3) -> bool: return q.y < float(high.call(q.x, q.z))
	var f := EyeFlight.planned(a, b, under.call(ridge))
	var clear := INF
	var up := true
	for i in 101:
		var s := f.shot(a.call(0.0), b.call(0.0), i / 100.0)
		clear = minf(clear, s.eye.y - float(ridge.call(s.eye.x, s.eye.z)))
		up = up and s.transform().basis.y.y > 0.1
	_ok(clear > -0.02 and up, "a ridge between is gone over, right way up (%.2f m over it at the least)" % clear)
	_ok(f.shot(a.call(0.0), b.call(0.0), 1.0).eye == Vector3(5, 1, 0) and f.arc.y > 1.5, "...from the one shot into the other")
	var none := EyeFlight.planned(a, b, under.call(func(_x: float, _z: float) -> float: return 0.0))
	_ok(none.arc == Vector3.ZERO, "control: over open ground it goes straight there")
	var deep := EyeFlight.planned(a, b, under.call(func(x: float, _z: float) -> float: return 9.0 if x < -4.9 else 0.0))
	_ok(deep.arc == Vector3.ZERO, "what only its first moment is under is not worth an arc")


func _band() -> void:
	var a := _still(EyeShot.of(Vector3(-5, 0, 0), Vector3(-5, 0, -3), 50.0))
	var b := _still(EyeShot.of(Vector3(5, 0, 0), Vector3(5, 0, -3), 50.0))
	var wall := AABB(Vector3(-0.5, -90.0, -1.0), Vector3(1.0, 180.0, 2.0))
	var through := func(f: EyeFlight) -> int:
		var n := 0
		for i in 101:
			n += int(wall.has_point(f.shot(a.call(0.0), b.call(0.0), i / 100.0).eye))
		return n
	var f := EyeFlight.planned(a, b, func(p: Vector3, q: Vector3) -> bool: return wall.intersects_segment(p, q) != null)
	_ok(int(through.call(f)) == 0, "what has no over is gone round")
	_ok(int(through.call(EyeFlight.between(a.call(0.5), b.call(0.5)))) > 0, "control: straight there it goes through")


func _slab() -> void:
	var a := _still(EyeShot.of(Vector3(0, -0.15, 0.5), Vector3(0, -0.15, -3), 50.0))
	var b := _still(EyeShot.of(Vector3(-5, 0.6, -2), Vector3(0, 0, 0), 50.0))
	var slab := AABB(Vector3(-1.5, -0.1, -1.5), Vector3(3.0, 0.2, 3.0))
	var near := func(p: Vector3, q: Vector3) -> bool:
		var g := slab.grow(0.08)
		return g.has_point(p) or g.has_point(q) or g.intersects_segment(p, q) != null
	var solid := func(p: Vector3, q: Vector3) -> bool:
		return slab.has_point(p) or slab.has_point(q) or slab.intersects_segment(p, q) != null
	var inside := func(f: EyeFlight) -> int:
		var n := 0
		for i in 201:
			n += int(slab.has_point(f.shot(a.call(0.0), b.call(0.0), i / 200.0).eye))
		return n
	var f := EyeFlight.planned(a, b, near, 0, solid)
	_ok(int(inside.call(f)) == 0 and not f.goes_through(a, b, solid), "a floating slab is never gone through, even from under it")
	var straight := EyeFlight.between(a.call(0.5), b.call(0.5))
	_ok(int(inside.call(straight)) > 0 and straight.goes_through(a, b, solid),
		"control: straight there it goes through, and is known to")


func _ups() -> void:
	var a := EyeShot.of(Vector3(0, 1, 0), Vector3(0, 0.5, -2), 50.0)
	var b := EyeShot.of(Vector3(3, 4, -3), Vector3(2, 4.5, -5), 50.0)
	b.up = Vector3.RIGHT
	var f := EyeFlight.between(a, b)
	var most := 0.0
	for i in 100:
		var p := f.shot(a, b, i / 100.0).transform().basis.get_rotation_quaternion()
		most = maxf(most, p.angle_to(f.shot(a, b, (i + 1) / 100.0).transform().basis.get_rotation_quaternion()))
	_ok(most < 0.06, "from one up to another it rolls over evenly, never at once (%.3f rad the most in a step)" % most)


func _needs() -> void:
	var a := _still(EyeShot.of(Vector3(-2.0, 4.1, -5.9), Vector3(0.5, 4.2, -4.3), 60.0))
	var b := _still(EyeShot.of(Vector3(-6.4, 2.5, -9.8), Vector3(0.4, -0.7, -4.3), 60.0))
	var near := _still(EyeShot.of(Vector3(-2.2, 4.1, -6.0), Vector3(0.5, 4.2, -4.3), 60.0))
	var f := EyeFlight.planned(a, b)
	var secs := f.needs(a, b)
	# (the fastest it moves, flown in `over` seconds)
	var fastest := func(over: float) -> float:
		var most := 0.0
		for i in 600:
			var s := f.shot(a.call(0.0), b.call(0.0), i / 600.0)
			var n := f.shot(a.call(0.0), b.call(0.0), (i + 1) / 600.0)
			most = maxf(most, s.eye.distance_to(n.eye) / s.eye.distance_to(s.at) + _looks(s).angle_to(_looks(n)))
		return most * 600.0 / over
	_ok(float(fastest.call(secs)) < EyeFlight.GENTLE * 1.1, "in the %.1f s it needs it is gentle throughout (%.2f a second)"
		% [secs, fastest.call(secs)])
	_ok(float(fastest.call(secs / 3.0)) > EyeFlight.GENTLE * 2.0, "control: in a third of that it rushes")
	_ok(EyeFlight.planned(a, near).needs(a, near) < secs * 0.2, "a little way needs little time")


func _all_round() -> void:
	# (from `from` degrees round the middle, `by` degrees over the flight, `off` m from it)
	var going := func(from: float, by: float, off: float, at := Vector3.ZERO) -> Callable:
		return func(u: float) -> EyeShot:
			var way := deg_to_rad(from + by * u)
			return EyeShot.of(at + Vector3(sin(way) * off, off * 0.2, cos(way) * off), at, 50.0)
	var a: Callable = going.call(-110.0, -20.0, 10.0)
	var b: Callable = going.call(-50.0, -30.0, 4.0)
	_ok(EyeFlight.both_round(a, b) == -1 and EyeFlight.both_round(going.call(170.0, 20.0, 10.0), going.call(90.0, 9.0, 4.0)) == 1,
		"two that go round one thing the same way are known for it, and which way")
	_ok(EyeFlight.both_round(a, going.call(-50.0, 30.0, 4.0)) == 0 and EyeFlight.both_round(a, going.call(-50.0, 0.0, 4.0)) == 0
		and EyeFlight.both_round(a, going.call(-50.0, -30.0, 4.0, Vector3(9.0, 0.0, 0.0))) == 0,
		"control: not two that go opposite ways, one that stays, or two that look at two things")
	var short := EyeFlight.planned(a, b).turned_back(a, b, -1)
	var f := EyeFlight.planned(a, b, Callable(), -1)
	_ok(short > deg_to_rad(20.0), "control: the shorter way turns back (%.0f degrees)" % rad_to_deg(short))
	_ok(f.turned_back(a, b, -1) == 0.0 and f.round < -PI and f.shot(a.call(1.0), b.call(1.0), 1.0).eye
		== (b.call(1.0) as EyeShot).eye,
		"all the way round it never does, and ends in the same shot (%.0f degrees)" % rad_to_deg(f.round))


func _paced() -> void:
	var near := _still(EyeShot.of(Vector3(0.0, 1.0, 0.6), Vector3(0.0, 1.0, 0.0), 40.0))
	var far := _still(EyeShot.of(Vector3(10.0, 5.0, 12.0), Vector3(-4.0, 1.0, 2.0), 40.0))
	for way: Array in [[near, far, "leaving"], [far, near, "coming to"]]:
		var a: Callable = way[0]
		var b: Callable = way[1]
		var f := EyeFlight.planned(a, b)
		var speeds := PackedFloat32Array()
		var top := 0
		for i in 60:
			speeds.append(EyeFlight._moved(f.shot(a.call(0.0), b.call(0.0), i / 60.0),
				f.shot(a.call(0.0), b.call(0.0), (i + 1) / 60.0)))
			top = i if speeds[i] > speeds[top] else top
		var wrong := 0.0
		for i in range(1, 60):
			wrong = maxf(wrong, (speeds[i - 1] - speeds[i]) * (1.0 if i <= top else -1.0))
		var own := f.rush(a, b)
		f.pace = PackedFloat32Array()
		var plain := f.rush(a, b)
		_ok(wrong < speeds[top] * 0.1 and own < plain * 0.9,
			"%s a thing close by it speeds up once and slows once (%.2f at most, %.3f against it; control: %.2f)"
				% [way[2], own, wrong / speeds[top], plain])


# From far off to near a thing, the shot there drawing back against it: when it is fastest, as a share of the time it flies.
func _arrives() -> void:
	var a := func(_u: float) -> EyeShot: return EyeShot.of(Vector3(60, 20, 0), Vector3(40, 0, 0), 40.0)
	var b := func(u: float) -> EyeShot: return EyeShot.of(Vector3(6.0 + u * 5.0, 3, 0), Vector3.ZERO, 40.0)
	var f := EyeFlight.planned(a, b)
	_ok(f.starts, "the shot it comes to goes off against it")
	var quickest := func(of: EyeFlight) -> float:
		var most := 0.0
		var when := 0.0
		var was: EyeShot = of.shot(a.call(of.left(0.0)), b.call(of.came(0.0)), 0.0)
		for i in range(1, 201):
			var u := i / 200.0
			var now: EyeShot = of.shot(a.call(of.left(u)), b.call(of.came(u)), u)
			var moved := EyeFlight._moved(was, now)
			if moved > most:
				most = moved
				when = u
			was = now
		return when / (1.0 - of.settle)
	var at: float = quickest.call(f)
	_ok(at > 0.3 and at < 0.7, "it is fastest midway, slowing to where it rests (%.2f of the way through)" % at)
	var hurried := EyeFlight.planned(a, b)
	for i in hurried.pace.size():
		var x := i / float(hurried.pace.size() - 1)
		hurried.pace[i] = x ** 6.0
	_ok(float(quickest.call(hurried)) > at + 0.1, "control: one that hurries its last stretch is seen to (%.2f)"
		% quickest.call(hurried))


# Two shots going round far apart, each on its own way as it is flown between: how suddenly it slows, against how fast it goes.
func _drifting() -> void:
	var going := func(at: Vector3, far: float, from: float, by: float) -> Callable:
		return func(u: float) -> EyeShot:
			var way := deg_to_rad(from + by * u)
			return EyeShot.of(at + Vector3(sin(way) * far, far * 0.4, cos(way) * far), at, 40.0)
	var a: Callable = going.call(Vector3(0, 0, 60), 50.0, 0.0, 40.0)
	var b: Callable = going.call(Vector3.ZERO, 70.0, 190.0, 40.0)
	var f := EyeFlight.planned(a, b)
	var steps := PackedFloat32Array()
	for i in range(1, 121):
		steps.append(f._along(i / 120.0) - f._along((i - 1) / 120.0))
	var top := 0
	for i in steps.size():
		top = i if steps[i] > steps[top] else top
	_ok(top > 50 and top < 70, "between two shots that go on by themselves it is fastest midway (%.2f)" % (top / 120.0))
