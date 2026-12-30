extends "res://tests/unit_ok_case.gd"

## The world's eye circling what stands (src/world/circling_part.gd `shot`): a unit of tests/world/world_units_check.gd
## (`-- --only=circling_unit`)
##
## - with no wander it circles the middle of what stands at its height and distance in widths of it, round at its speed.
##   Control: a city twice as wide is circled twice as far out and as high.
## - a circle eases up to its speed from still, then goes round at it; over its Comes in over it comes nearer and lower by its
##   shares, only ever down, looking at the same place, so it sees the city more from its side (control: told neither, it holds).
## - over a ribbon it flies nearer or farther than it says, no loop between it and what it looks at (control: none in the way, as
##   it says), and one that rides it sees its ground level, its back as well as its inside, and one that Climbs rises away from
##   that ground at its speed (control: one that does not stays at its Height).
## - with wander its height and distance move, never by more than a fifth.
## - a pure function of show time: one moment, one shot; nothing standing yet, the width it is given.
## - over a district it circles a point off the middle, lower and nearer; another number another district.
## - in a street it stands over the street at its height, looks along it, and drifts along it at its speed, stopping short of
##   its end; a street is one near the middle (control: one along the city's edge is never picked).
## - the turns ([method CirclingPart.turned]): overhead before the district's turn, in the district after; a turn that flies in is
##   half way there half way through its flight (control: a cut is there at once).
## - a turn that dissolves ([method CirclingPart.seen]) is its own shot from the start, the shot before laid over it fading - half
##   of it half way, none at its end; one through black shows the shot before going dark to black half way, then its own coming
##   out of it, clear at its end (control: a cut lays nothing over it and nothing goes dark).
## - one that flies goes from the one shot to the other with no jump, round what both look at and past the towers between ([method
##   CirclingPart.flown]; control: the same towers are met where it is not told of them), and is there before the change after
##   it begins, however long it is told to take; told too short a time it takes longer, to be gentle, never past half the turn
##   it flies into, nor longer than the story leaves it (control: one told long enough takes what it is told).
## - between two that go the same way round one thing it never turns back: it takes the time their own way round needs, or goes on
##   all the way round where the turn is long enough for that (control: two that go opposite ways are flown between as they were).
## - a story that moves ([method Cameras.story_turns]) takes a turn there over another part of the place, and over the same part
##   when it comes back; it is come to about as its people speak, however long the camera before takes over a drawn turn, and
##   never slower than that camera (control: one that stays put is seen by the very turns and shots it was without, to the frame).
## - what stands nearer than a tilt-shift sheet would hang is drawn where there is no sheet (control: with one it is clipped
##   there).

const BOX := AABB(Vector3(-1.0, 0.0, -0.8), Vector3(2.0, 0.3, 1.6))


func _init() -> void:
	_near()
	_round()
	_ribbon()
	_comes_in()
	_wanders()
	_pure()
	_district()
	_street()
	_turned()
	_flown()
	_kept_round()
	_story()
	print("circling_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _entry(more := {}) -> Dictionary:
	var e := {"sort": "circle", "wander": 0.0, "ease_in": 0.0, "nearer": 0.0, "lower": 0.0}
	e.merge(more, true)
	return e


func _round() -> void:
	var e := _entry({"height": 1.0, "reach": 1.5, "speed": 3.0, "start": 0.0})
	var a := CirclingPart.shot(0.0, e, BOX)
	var flat := Vector2(a.eye.x - a.at.x, a.eye.z - a.at.z)
	_ok(absf(flat.length() - 3.0) < 0.001 and absf(a.eye.y - a.at.y - 2.0) < 0.001,
		"it circles 1.5 widths out and 1 width up (%.3f out, %.3f up)" % [flat.length(), a.eye.y - a.at.y])
	_ok(Vector2(a.at.x, a.at.z).length() < 0.001, "it looks at the middle of what stands")
	var b := CirclingPart.shot(30.0, e, BOX)
	var turned := rad_to_deg(Vector2(a.eye.x, a.eye.z).angle_to(Vector2(b.eye.x, b.eye.z)))
	_ok(absf(absf(turned) - 90.0) < 0.1, "in 30 s at 3 degrees a second it goes a quarter round (%.2f)" % turned)
	var wide := CirclingPart.shot(0.0, e, AABB(BOX.position * 2.0, BOX.size * 2.0))
	_ok(absf(Vector2(wide.eye.x, wide.eye.z).length() - 6.0) < 0.001, "control: twice as wide, twice as far out")



## Over a ribbon a circle keeps its loops out of its way, and a ride sees its ground level.
func _ribbon() -> void:
	var r := Ribbon.of({"width": 200, "thick": 10, "ahead": [{"length": 3000, "bend": 360, "aside": 300}],
		"behind": [{"length": 3000, "bend": 360, "aside": 300}]})
	var box := r.box(-100.0, 100.0)
	var list := [_entry({"height": 5.2, "reach": 0.6, "start": -60.0})]
	var lie := r.boards(box.get_center(), 40.0)
	var hit := func(takes: Array) -> int:
		var n := 0
		for k in 20:
			var s := CirclingPart.of_taken(k * 6.0, 0.0, takes[0], box)
			n += int(r.in_way(lie, s.eye, s.at, 0.1))
		return n
	var takes := CirclingPart.taken(list, 3, box, [], 2.6, r)
	var before: int = hit.call(takes)
	CirclingPart.fitted(takes, r, box, [[0.0, 0]], 120.0)
	_ok(before > 0 and hit.call(takes) == 0 and takes[0].fit != 1.0,
		"a circle keeps a ribbon's loops out of its way (%d before, fit %.2f)" % [before, takes[0].fit])
	var clear := CirclingPart.taken([{"sort": "circle", "height": 1.0, "reach": 0.4, "wander": 0.0}], 3, box, [], 2.6, r)
	CirclingPart.fitted(clear, r, box, [[0.0, 0]], 120.0)
	_ok(clear[0].fit == 1.0, "...and where none is, it flies as it says")
	for high: float in [60.0, -60.0]:
		var level: Array[Transform3D] = []
		for along: float in [100.0, 1400.0]:
			var s := CirclingPart.ride(2.0, {"sort": "ride", "along": along, "height": high, "ahead": 100.0, "side": 20.0}, r)
			level.append(s.level)
			_ok(absf(level[-1].origin.y - 0.6) < 0.001 and -level[-1].basis.z.y < -0.2 and -level[-1].basis.z.z > 0.5
				and level[-1].basis.y.y > 0.5, "over level ground it looks down and along, at %.0f, %.0f high" % [along, high])
		_ok(level[0].basis.is_equal_approx(level[1].basis) or level[0].basis.y.angle_to(level[1].basis.y) < 0.15,
			"...the same wherever on the loop it is")
		var rise := func(climb: float) -> float:
			var e := {"sort": "ride", "along": 100.0, "height": high, "ahead": 100.0, "climb": climb}
			return CirclingPart.ride(10.0, e, r).level.origin.y - CirclingPart.ride(0.0, e, r).level.origin.y
		_ok(absf(rise.call(30.0) - 3.0) < 0.001 and absf(rise.call(0.0)) < 0.001,
			"one that climbs rises away from its ground at its Climbs, %.0f high (%.2f; control: one that does not, %.2f)"
				% [high, rise.call(30.0), rise.call(0.0)])


func _comes_in() -> void:
	var e := _entry({"height": 1.0, "reach": 1.5, "speed": 2.0, "start": 0.0, "ease_in": 20.0, "nearer": 0.2, "lower": 0.4,
		"over": 90.0})
	var a := CirclingPart.shot(0.0, e, BOX)
	var b := CirclingPart.shot(5.0, e, BOX)
	var turned := absf(rad_to_deg(Vector2(a.eye.x, a.eye.z).angle_to(Vector2(b.eye.x, b.eye.z))))
	_ok(turned < 2.0 * 5.0 * 0.2, "easing in, in its first 5 s it goes much less round than at its speed (%.2f°)" % turned)
	var c := CirclingPart.shot(40.0, e, BOX)
	var d := CirclingPart.shot(41.0, e, BOX)
	var step := absf(rad_to_deg(Vector2(c.eye.x, c.eye.z).angle_to(Vector2(d.eye.x, d.eye.z))))
	_ok(absf(step - 2.0) < 0.01, "past its ease it goes round at its speed (%.3f° a second)" % step)
	var end := CirclingPart.shot(90.0, e, BOX)
	var flat := Vector2(end.eye.x - end.at.x, end.eye.z - end.at.z).length()
	_ok(absf(flat - 3.0 * 0.8) < 0.001 and absf(end.eye.y - end.at.y - 2.0 * 0.6) < 0.001,
		"over 90 s it comes a fifth nearer and two fifths lower (%.3f out, %.3f up)" % [flat, end.eye.y - end.at.y])
	_ok(end.at.is_equal_approx(a.at), "looking at the same place all the while")
	var down := true
	var last := INF
	for i in 46:
		var s := CirclingPart.shot(i * 2.0, e, BOX)
		down = down and s.eye.y - s.at.y <= last + 1e-6
		last = s.eye.y - s.at.y
	_ok(down, "it only ever comes down, never back up")
	var tilt_a := atan2(a.eye.y - a.at.y, Vector2(a.eye.x - a.at.x, a.eye.z - a.at.z).length())
	var tilt_end := atan2(end.eye.y - end.at.y, flat)
	_ok(tilt_end < tilt_a, "lower more than nearer, it looks on the city more from its side (%.1f° to %.1f°)"
		% [rad_to_deg(tilt_a), rad_to_deg(tilt_end)])
	var held := _entry({"height": 1.0, "reach": 1.5, "speed": 2.0, "over": 90.0})
	var still := CirclingPart.shot(90.0, held, BOX)
	_ok(absf(still.eye.y - still.at.y - 2.0) < 0.001, "control: told neither nearer nor lower, it holds its height")


func _wanders() -> void:
	var e := _entry({"height": 1.0, "reach": 1.5, "wander": 1.0})
	var lo := INF
	var hi := -INF
	var moved := false
	for i in 120:
		var s := CirclingPart.shot(i * 2.0, e, BOX)
		var up := s.eye.y - s.at.y
		lo = minf(lo, up)
		hi = maxf(hi, up)
		moved = moved or absf(up - 2.0) > 0.05
	_ok(moved and lo > 2.0 * 0.8 and hi < 2.0 * 1.2, "with wander it rises and falls, within a fifth (%.3f to %.3f)" % [lo, hi])


func _pure() -> void:
	var e := _entry({"wander": 0.5})
	var a := CirclingPart.shot(17.25, e, BOX)
	var b := CirclingPart.shot(17.25, e, BOX)
	_ok(a.eye == b.eye and a.at == b.at and a.fov == b.fov, "one moment, one shot")
	var empty := CirclingPart.shot(0.0, e, AABB(), 2.0)
	_ok(empty.eye.length() > 1.0 and empty.at == Vector3.ZERO, "with nothing standing it circles the width it is given")


func _district() -> void:
	var e := {"sort": "aerial", "wander": 0.0}
	var a := CirclingPart.district(0.0, e, BOX, 0.0)
	var mid := BOX.get_center()
	var off := Vector2(a.at.x - mid.x, a.at.z - mid.z).length()
	_ok(absf(off - 0.2 * 2.0) < 0.001, "it circles a district 0.2 widths off the middle (%.3f)" % off)
	var high := CirclingPart.shot(0.0, {"sort": "circle", "wander": 0.0}, BOX)
	_ok(a.eye.y - a.at.y < high.eye.y - high.at.y and a.eye.distance_to(a.at) < high.eye.distance_to(high.at),
		"lower and nearer than overhead")
	var other := CirclingPart.district(0.0, e, BOX, 0.5)
	_ok(other.at.distance_to(a.at) > 0.5, "another number, another district")


# Streets across a city two meters wide: one through the middle, one near it, one along its edge.
static func _streets() -> Array:
	var mid := PackedVector3Array()
	var near := PackedVector3Array()
	var edge := PackedVector3Array()
	for i in 21:
		var x := -1.0 + i * 0.1
		mid.append(Vector3(x, 0.0, 0.0))
		near.append(Vector3(0.2, 0.0, x * 0.8))
		edge.append(Vector3(x, 0.0, -0.8))
	return [mid, near, edge]


func _street() -> void:
	var e := {"sort": "street"}
	var edge_picked := false
	for k in 20:
		var line := CirclingPart.street_of(e, BOX, _streets(), float(k) / 20.0)
		edge_picked = edge_picked or absf(line[line.size() / 2].z + 0.8) < 0.001
	_ok(not edge_picked, "control: the street along the city's edge is never picked")
	var line: PackedVector3Array = _streets()[0]
	var a := CirclingPart.down_street(0.0, e, line, Vector3.ZERO, 0.5, 0.0)
	_ok(absf(a.eye.y - 0.04) < 0.0001 and absf(a.eye.z) < 0.0001, "it stands over the street at its height (%.4f up)" % a.eye.y)
	var look := (a.at - a.eye)
	_ok(absf(look.z) < 0.0001 and look.x > 0.0 and look.y > 0.0, "it looks along the street, and up")
	var b := CirclingPart.down_street(10.0, e, line, Vector3.ZERO, 0.5, 0.0)
	_ok(absf((b.eye.x - a.eye.x) - 0.06) < 0.0001, "it drifts along at its speed (%.4f m in 10 s)" % (b.eye.x - a.eye.x))
	var late := CirclingPart.down_street(100000.0, e, line, Vector3.ZERO, 0.5, 0.0)
	_ok(late.eye.x < 1.0 - 0.1 and late.eye.x > 0.8, "it stops short of the street's end (%.3f)" % late.eye.x)


func _turned() -> void:
	var list := [{"sort": "circle", "wander": 0.0}, {"sort": "aerial", "from": 0.5, "drawn": 0.0, "wander": 0.0}]
	var high := CirclingPart.shot(40.0, list[0], BOX)
	var takes := CirclingPart.taken(list, 3, BOX, [])
	var before := CirclingPart.turned(40.0, list, 100.0, 3, BOX, takes)
	var after := CirclingPart.turned(60.0, list, 100.0, 3, BOX, takes)
	_ok(before.eye.is_equal_approx(high.eye), "before the district's turn it is overhead")
	_ok(after.eye.is_equal_approx(CirclingPart.of_entry(60.0, 50.0, list[1], 1, 3, BOX, []).eye), "after it, over the district")
	var flown := [{"sort": "circle", "wander": 0.0, "glide": 4.0}, list[1]]
	var mid := CirclingPart.turned(52.0, flown, 100.0, 3, BOX, CirclingPart.taken(flown, 3, BOX, []))
	var from := CirclingPart.shot(52.0, list[0], BOX)
	var to := CirclingPart.of_entry(52.0, 50.0, list[1], 1, 3, BOX, [])
	_ok(absf(mid.fov - lerpf(from.fov, to.fov, 0.5)) < 0.001 and not mid.eye.is_equal_approx(to.eye),
		"flying in, half way through the flight it is half way there")
	var cut := [{"sort": "circle", "wander": 0.0, "glide": 0.0}, list[1]]
	var cut_takes := CirclingPart.taken(cut, 3, BOX, [])
	var at_cut := CirclingPart.seen(50.01, cut, 100.0, 3, BOX, cut_takes)
	_ok(at_cut.shot.eye.is_equal_approx(CirclingPart.of_entry(50.01, 50.0, cut[1], 1, 3, BOX, []).eye) and at_cut.away == null
		and at_cut.black == 0.0, "control: a cut is there at once, nothing laid over it and nothing dark")
	var melt := [{"sort": "circle", "wander": 0.0, "glide": 4.0, "transition": "dissolve"}, list[1]]
	var melt_takes := CirclingPart.taken(melt, 3, BOX, [])
	var half := CirclingPart.seen(52.0, melt, 100.0, 3, BOX, melt_takes)
	_ok(half.shot.eye.is_equal_approx(to.eye) and half.away != null and half.away.eye.is_equal_approx(from.eye)
		and absf(half.away_alpha - 0.5) < 0.001, "dissolving, half way it is its own shot with half the one before over it")
	var start := CirclingPart.seen(50.0, melt, 100.0, 3, BOX, melt_takes)
	var done := CirclingPart.seen(54.0, melt, 100.0, 3, BOX, melt_takes)
	_ok(start.away != null and start.away_alpha > 0.999 and done.away == null,
		"the shot before is whole over it as it begins, gone at its end")
	var dark := [{"sort": "circle", "wander": 0.0, "glide": 4.0, "transition": "black"}, list[1]]
	var dark_takes := CirclingPart.taken(dark, 3, BOX, [])
	var going := CirclingPart.seen(51.0, dark, 100.0, 3, BOX, dark_takes)
	var black := CirclingPart.seen(52.0, dark, 100.0, 3, BOX, dark_takes)
	var coming := CirclingPart.seen(53.0, dark, 100.0, 3, BOX, dark_takes)
	_ok(going.shot.eye.is_equal_approx(CirclingPart.shot(51.0, list[0], BOX).eye) and going.black > 0.0 and going.black < 1.0
		and is_equal_approx(black.black, 1.0) and coming.shot.eye.is_equal_approx(CirclingPart.of_entry(53.0, 50.0, dark[1],
		1, 3, BOX, []).eye) and coming.black > 0.0 and CirclingPart.seen(54.0, dark, 100.0, 3, BOX, dark_takes).black == 0.0,
		"through black: the shot before going dark, black half way, its own coming out of it, clear at the end")



func _flown() -> void:
	var at := Vector3(0.0, 1.0, 0.0)
	var way := func(from: float, a: Vector3, b: Vector3, look: Vector3) -> Dictionary:
		var line := PackedVector3Array()
		for i in Passes.PLACES + 1:
			line.append(a.lerp(b, float(i) / Passes.PLACES))
		return {"sort": "pass", "line": line, "look": look, "from": from, "drawn": 0.0, "transition": "fly", "glide": 4.0,
			"ahead": 60.0, "lens": 50.0, "miniature": 0.0}
	var list := [way.call(0.0, Vector3(-6.0, 1.5, 2.0), Vector3(-6.0, 2.0, -1.0), at),
		way.call(0.5, Vector3(4.0, 1.2, -2.0), Vector3(3.0, 1.2, -3.0), at)]
	var starts := Cameras.turn_starts(list, 100.0, 3)
	var takes := CirclingPart.taken(list, 3, BOX, [])
	CirclingPart.timed(takes, starts, 100.0)
	CirclingPart.flown(takes, starts, BOX)
	var eye := func(t: float) -> EyeShot: return CirclingPart.seen(t, list, 100.0, 3, BOX, takes, 2.6, starts).shot
	var most := 0.0
	var near := INF
	var held := true
	var secs := takes[0].glide
	for i in range(1, int((secs + 2.0) * 30.0)):
		var s: EyeShot = eye.call(49.0 + i / 30.0)
		var was: EyeShot = eye.call(49.0 + (i - 1) / 30.0)
		most = maxf(most, s.eye.distance_to(was.eye))
		near = minf(near, s.eye.distance_to(at))
		held = held and s.at.is_equal_approx(at)
	_ok(most < 0.35 and held and near > 4.0, "flying it never jumps, round what both look at (%.3f m a frame at most, %.2f m off)"
		% [most, near])
	# (a tower on the way round)
	# (half way along its way, where its pace has it, not half way through its time)
	var halfway := 0.5
	for i in 201:
		if absf(takes[0].flight._along(i / 200.0) - 0.5) < absf(takes[0].flight._along(halfway) - 0.5):
			halfway = i / 200.0
	var mid: EyeShot = eye.call(50.0 + secs * halfway)
	var low := PackedVector3Array([Vector3(mid.eye.x - 0.2, 0.0, mid.eye.z - 0.2)])
	var high := PackedVector3Array([Vector3(mid.eye.x + 0.2, 3.0, mid.eye.z + 0.2)])
	var sky := Skyline.of(low, high, AABB(Vector3(-7.0, 0.0, -7.0), Vector3(14.0, 3.0, 14.0)), 0.0)
	var tower := AABB(low[0], high[0] - low[0])
	var met := func() -> int:
		var n := 0
		for i in int(secs * 30.0) + 1:
			n += int(tower.has_point((eye.call(50.0 + i / 30.0) as EyeShot).eye))
		return n
	var blind: int = met.call()
	CirclingPart.flown(takes, starts, BOX, 2.6, false, null, sky)
	var left: int = met.call()
	_ok(left == 0 and takes[0].flight.arc != Vector3.ZERO, "a tower between is gone over or round (%d frames in it, bent by %s)"
		% [left, takes[0].flight.arc])
	_ok(blind > 0, "control: not told of it, it goes through (%d frames)" % blind)
	# (a turn shorter than the one before it takes to hand over)
	var quick := [list[0], (list[1] as Dictionary).merged({"from": 0.5}, true),
		way.call(0.52, Vector3(0.0, 4.0, 5.0), Vector3(1.0, 4.0, 5.0), at)]
	var at_once := Cameras.turn_starts(quick, 100.0, 3)
	var cut: Array[CirclingPart.Taken] = CirclingPart.taken(quick, 3, BOX, [])
	var jump := func() -> float:
		return (CirclingPart.seen(51.999, quick, 100.0, 3, BOX, cut, 2.6, at_once).shot.eye).distance_to(
			CirclingPart.seen(52.001, quick, 100.0, 3, BOX, cut, 2.6, at_once).shot.eye)
	var before: float = jump.call()
	CirclingPart.timed(cut, at_once, 100.0)
	CirclingPart.flown(cut, at_once, BOX)
	_ok(float(jump.call()) < 0.05 and before > 1.0,
		"it is there before the next change begins (control: cut off, it jumps %.1f m)"
		% before)
	# (a time too short for how far it goes)
	var over := func(told: float, next: float, most: float) -> float:
		var ways := [(list[0] as Dictionary).merged({"glide": told}, true), list[1],
			way.call(next, Vector3(0.0, 4.0, 5.0), Vector3(1.0, 4.0, 5.0), at)]
		var when := Cameras.turn_starts(ways, 100.0, 3)
		var each: Array[CirclingPart.Taken] = CirclingPart.taken(ways, 3, BOX, [])
		each[0].over_most = most
		CirclingPart.timed(each, when, 100.0)
		CirclingPart.flown(each, when, BOX)
		return each[0].glide
	var free: float = over.call(1.0, 0.95, INF)
	_ok(free > 4.0 and float(over.call(free + 3.0, 0.95, INF)) == free + 3.0,
		"told 1 s it takes the %.1f s it needs (control: told longer, as told)" % free)
	_ok(absf(float(over.call(1.0, 0.6, INF)) - 5.0) < 0.001 and absf(float(over.call(1.0, 0.95, 1.5)) - 1.5) < 0.001,
		"never past half the turn it flies into, nor than the story leaves it")
	# (to another thing, as many times as far off as it is from this one)
	var off := func(far: float, most: float) -> CirclingPart.Taken:
		var there := Vector3(far, 1.0, 0.0)
		var two := [list[0], way.call(0.9, there + Vector3(-6.0, 1.0, 0.0), there + Vector3(-6.0, 1.0, 1.0), there)]
		var each: Array[CirclingPart.Taken] = CirclingPart.taken(two, 3, BOX, [])
		each[0].over_most = most
		CirclingPart.timed(each, Cameras.turn_starts(two, 100.0, 3), 100.0)
		CirclingPart.flown(each, Cameras.turn_starts(two, 100.0, 3), BOX)
		return each[0]
	var long: CirclingPart.Taken = off.call(24.0, INF)
	var rushed: CirclingPart.Taken = off.call(24.0, 1.5)
	var hasty: CirclingPart.Taken = off.call(400.0, INF)
	_ok(long.change == CirclingPart.Change.FLY and long.glide > 5.0 and long.glide <= 7.5,
		"far off, it flies there in more than half the turn where it must (%.1f of 10 s)" % long.glide)
	_ok(rushed.change == CirclingPart.Change.DISSOLVE and rushed.flight == null and hasty.change
		== CirclingPart.Change.DISSOLVE and hasty.glide == 4.0,
		"with far too little time for it, it dissolves as long as it was told (control: the one it has time for)")


func _kept_round() -> void:
	# (two ways round a castle, in meters as a place writes them; the second as it is, or the other way)
	var castle := {"key": "castle", "path": [[-860, 470, 420], [-1120, 560, -130], [-960, 660, -860]], "look": [60, 470, -430],
		"from": 0.0,
		"transition": "fly", "glide": 3.5}
	var near := {"key": "near", "path": [[-345, 452, -170], [-262, 418, -300], [-212, 404, -440], [-205, 412, -590]],
		"look": [55, 424, -430],
		"from": 0.5, "transition": "fly", "glide": 3.5}
	# (how long the flight takes, how far back and how far in all it goes round, and the fastest, in degrees)
	var flown := func(second: Dictionary, length: float) -> Array:
		var of := Passes.of({"only": true, "ways": [castle, second]}, [] as Array[RoundForm])
		var list: Array = of["list"]
		var starts := Cameras.turn_starts(list, length, 3)
		var takes := CirclingPart.taken(list, 3, BOX, [])
		CirclingPart.timed(takes, starts, length)
		CirclingPart.flown(takes, starts, BOX)
		var back := 0.0
		var all := 0.0
		var most := 0.0
		var was := NAN
		for i in int(takes[0].glide * 30.0) + 1:
			var s := CirclingPart.seen(length * 0.5 + i / 30.0, list, length, 3, BOX, takes, 2.6, starts).shot
			var way := atan2(s.eye.x - s.at.x, s.eye.z - s.at.z)
			if not is_nan(was):
				var by := rad_to_deg(angle_difference(was, way))
				back += maxf(by, 0.0)
				all += by
				most = maxf(most, absf(by) * 30.0)
			was = way
		return [takes[0].glide, back, all, most]
	var a: Array = flown.call(near, 38.0)
	_ok(float(a[1]) < 2.5 and float(a[0]) <= 19.0 and float(a[2]) > -90.0 and float(a[3]) < 8.0,
		"both going left it goes on left, slowly (%.1f s, %.1f degrees back, %.0f in all, %.1f a second at most)" % a)
	# (seen from further on, where no time they have brings the one round to the other)
	var ahead := near.merged({"path": [[100, 452, 10], [-60, 452, 0], [-200, 452, -60]]}, true)
	var b: Array = flown.call(ahead, 160.0)
	_ok(float(b[1]) < 2.5 and float(b[2]) < -180.0 and float(b[3]) < 20.0,
		"where there is time for it, all the way round (%.1f s, %.1f degrees back, %.0f in all, %.1f a second at most)" % b)
	var c: Array = flown.call(ahead, 20.0)
	_ok(float(c[0]) <= 5.01 and float(c[2]) > 0.0, "with no time for either it goes the shorter way (%.1f s, %.0f degrees)"
		% [c[0], c[2]])
	var other := near.merged({"path": [[-205, 412, -590], [-212, 404, -440], [-262, 418, -300], [-345, 452, -170]]}, true)
	var d: Array = flown.call(other, 38.0)
	_ok(float(d[0]) <= 9.51, "control: into one going the other way it takes no more than it did (%.1f s)" % d[0])


func _story() -> void:
	var list := [{"sort": "circle"}, {"sort": "aerial"}, {"sort": "street"}]
	var streets := []
	for z: float in [-0.35, -0.1, 0.12, 0.3]:
		streets.append(PackedVector3Array([Vector3(-1.0, 0.0, z), Vector3(0.0, 0.0, z), Vector3(1.0, 0.0, z)]))
		streets.append(PackedVector3Array([Vector3(z, 0.0, -0.8), Vector3(z, 0.0, 0.0), Vector3(z, 0.0, 0.8)]))
	# (as it is without a story: the list's own turns)
	var same := true
	for seed: int in [130507]:
		var starts := Cameras.turn_starts(list, 170.0, seed)
		var takes := CirclingPart.taken(list, seed, BOX, streets)
		for still: PackedVector3Array in [PackedVector3Array(), PackedVector3Array([Vector3.ZERO])]:
			var turns := Cameras.story_turns(list, 170.0, seed, still, still.size())
			var now := CirclingPart.taken_at(turns, still.size(), seed, BOX, streets)
			same = same and turns.starts == starts and is_same(turns.list, list) and turns.length == 170.0
			for frame in range(0, 170 * 30, 11):
				var t := frame / 30.0
				var a := CirclingPart.seen(t, list, 170.0, seed, BOX, takes, 2.6, starts)
				var b := CirclingPart.seen(t, turns.list, turns.length, seed, BOX, now, 2.6, turns.starts)
				same = same and a.shot.eye == b.shot.eye and a.shot.at == b.shot.at and a.shot.fov == b.shot.fov \
					and a.away_alpha == b.away_alpha
	_ok(same, "control: a story that stays put has the cameras it had, to the frame")
	var story := PackedVector3Array([Vector3(0, 0, 0), Vector3(40, 1, 41), Vector3(80, 0, 83), Vector3(120, 1, 120.2)])
	var told := Cameras.story_turns(list, 170.0, 3, story, 2)
	var seen_at := func(t: float) -> Array:
		var turn := Cameras.turns_at(told.list, t, told.length, 3, told.starts)
		return [turn.t0, told.of[turn.index], told.places[turn.index]]
	var went := true
	for s in story:
		went = went and float((seen_at.call(s.x + 0.01) as Array)[0]) == s.x and int((seen_at.call(s.x + 0.01) as Array)[2]) \
			== int(s.y)
	_ok(went and (seen_at.call(39.9) as Array)[0] < 40.0, "a turn begins each time it moves, where it moves to")
	_ok(int((seen_at.call(41.0) as Array)[1]) == int((seen_at.call(121.0) as Array)[1])
		and int((seen_at.call(41.0) as Array)[1]) != 0, "...by the same camera for the same place, one that sees a part of it")
	for k in told.starts.size() - 1:
		went = went and float(told.starts[k + 1][0]) - float(told.starts[k][0]) >= Cameras.STORY_CLEAR
	_ok(went, "no drawn turn crowds one")
	_ok(Cameras.story_turns(list, 0.0, 3, story, 2).starts.size() == 4, "while the length is not known it moves all the same")
	# (what hands over to each: the turn before it)
	var slow := [{"sort": "circle", "glide": 5.0}, {"sort": "aerial", "glide": 5.0}, {"sort": "street", "glide": 0.5}]
	var quick := true
	var drawn_kept := 0
	var both := Cameras.story_turns(slow, 400.0, 3, story, 2)
	var takes := CirclingPart.taken_at(both, 2, 3, BOX, streets)
	for i in range(1, takes.size()):
		var own := Cameras.value(both.list[i - 1], "glide")
		var t := float(both.starts[i][0])
		var k := -1
		for j in story.size():
			k = j if story[j].x == t else k
		if k < 0:
			drawn_kept += int(takes[i - 1].glide == own)
			continue
		var most := maxf(1.5, story[k].z - t + 0.5)
		quick = quick and is_equal_approx(takes[i - 1].glide, minf(own, most))
	_ok(quick and is_equal_approx(takes[0].glide, 1.5), "it is come to within 1.5 s, or the quiet and half a second, or sooner")
	var plain := Cameras.story_turns(slow, 400.0, 3, PackedVector3Array(), 0)
	_ok(drawn_kept > 0 and CirclingPart.taken_at(plain, 0, 3, BOX, streets)[0].glide == 5.0,
		"control: a turn drawn from the seed is handed over to as slowly as its camera says")
	var apart := true
	for sort: String in ["aerial", "street"]:
		var looks := PackedVector3Array()
		for place: int in [0, 1, 0]:
			var k := CirclingPart.at_place(CirclingPart.taken_of({"sort": sort, "wander": 0.0, "speed": 0.0}, 1, 3, BOX, streets),
				place, 2, 3, BOX, streets)
			looks.append(CirclingPart.of_taken(50.0, 50.0, k, BOX).at)
		apart = apart and looks[0].distance_to(looks[1]) > 0.3 and looks[0] == looks[2]
	_ok(apart, "over a district or in a street, two places are apart and one come back to is the same")
	var r := Ribbon.of({"width": 200, "ahead": [{"length": 3000, "bend": 90}], "behind": [{"length": 3000, "bend": 90}]})
	var along := PackedFloat32Array()
	for place: int in [0, 1, 2]:
		along.append(Cameras.value(CirclingPart.at_place(CirclingPart.taken_of({"sort": "ride", "along": 100.0}, 0, 3, BOX, [],
			2.6, r),
			place, 3, 3, BOX, []).entry, "along"))
	_ok(along == PackedFloat32Array([100.0, 900.0, -700.0]), "along a ribbon they lie apart (%s)" % along)


func _near() -> void:
	var eye := Vector3(0.0, 1.0, 0.0)
	var bare := EyeShot.of(eye, eye + Vector3(1.0, 0.0, 0.0), 60.0, 0.0)
	var small := EyeShot.of(eye, eye + Vector3(1.0, 0.0, 0.0), 60.0, 0.6)
	var sheet := CirclingPart.sheet_for(bare, 0.0)
	_ok(is_equal_approx(CirclingPart.near_for(small, sheet), sheet * 0.4) and CirclingPart.near_for(bare, sheet) < sheet * 0.05,
		"with no sheet to hang, what the eye stands among is drawn")
