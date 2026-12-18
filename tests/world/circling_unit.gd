extends "res://tests/unit_ok_case.gd"

## The world's eye circling what stands (src/world/circling_part.gd `shot`): a unit of tests/world/world_units_check.gd
## (`-- --only=circling_unit`)
##
## - with no wander it circles the middle of what stands at its height and distance in widths of it, round at its speed.
##   Control: a city twice as wide is circled twice as far out and as high.
## - a circle eases up to its speed from still, then goes round at it; over its Comes in over it comes nearer and lower by its
##   shares, only ever down, looking at the same place, so it sees the city more from its side (control: told neither, it holds).
## - over a ribbon it flies nearer or farther than it says, no loop between it and what it looks at (control: none in the way, as
##   it says), and one that rides it sees its ground level, its back as well as its inside.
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

const BOX := AABB(Vector3(-1.0, 0.0, -0.8), Vector3(2.0, 0.3, 1.6))


func _init() -> void:
	_round()
	_ribbon()
	_comes_in()
	_wanders()
	_pure()
	_district()
	_street()
	_turned()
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
	var flown := [{"sort": "circle", "wander": 0.0, "glide": 4.0, "transition": "fly"}, list[1]]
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
	var melt := [{"sort": "circle", "wander": 0.0, "glide": 4.0}, list[1]]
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

