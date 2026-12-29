extends "res://tests/unit_ok_case.gd"

## Places on walls ([WallSpots], the layouts `walls` and `across`): a unit of tests/geometry/geometry_units_check.gd.
##
## - a thing's fronts are where its faces are: a block set back over its foot is told set back there, and nothing over its top.
## - a thing hung on a wall touches it, faces out of it and keeps to the wall's even stretches (control: told as its box, what
##   hangs high on a house set back hangs on the air).
## - a wall with a neighbor before it takes nothing where the street is asked for (control: not asked, it does).
## - what lies `over` a heap lies on its slope, the higher where two run together (control: told of none, on its box).
## - a line across runs from wall to wall, as long as the street is wide (control: a street wider than its span has none).
## - the rows of a distribution say both: a sign hung by its back, bunting stretched from wall to wall.


# A block 4 wide and deep, 6 tall, its upper half set 1 back from its front (cm): its triangles, flat facings.
static func _stepped() -> PackedFloat32Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	for wall: Array in [[0.0, 3.0, 2.0], [3.0, 6.0, 1.0]]:
		var a := Vector3(-2, wall[0], wall[2])
		var b := Vector3(2, wall[0], wall[2])
		var c := Vector3(2, wall[1], wall[2])
		var d := Vector3(-2, wall[1], wall[2])
		v.append_array([a, c, b, a, d, c])
		for _i in 6:
			n.append(Vector3.BACK)
	return WallSpots.fronts(v, n, AABB(Vector3(-2, 0, -2), Vector3(4, 6, 4)))


# Two rows of three houses facing each other over a street [param street] wide down x.
static func _street(street: float, told: PackedFloat32Array) -> WallSpots.Stood:
	var s := WallSpots.Stood.new()
	for side: float in [-1.0, 1.0]:
		for k in 3:
			s.at.append(Vector2((k - 1) * 4.0, side * (street * 0.5 + 2.0)))
			s.bottom.append(0.0)
			s.size.append(Vector3(4, 6, 4))
			s.yaw.append(0.0 if side < 0.0 else 180.0)
			if not told.is_empty():
				s.front.append(0)
	if not told.is_empty():
		s.fronts.append(told)
	return s


func _init() -> void:
	var told := _stepped()
	var s := _street(3.0, told)
	_ok(is_equal_approx(WallSpots.wall_at(s, 0, 0, 0.0, 1.0), 0.0) and is_equal_approx(WallSpots.wall_at(s, 0, 0, 0.0, 4.5), 1.0),
		"the wall is at the box below and set back above")
	_ok(is_nan(WallSpots.wall_at(s, 0, 0, 0.0, 2.0, Vector2(1, 2))), "nothing hangs across the step")
	_ok(is_nan(WallSpots.wall_at(s, 0, 2, 0.0, 1.0)), "no wall where the thing has no face")

	# a roof 4 wide and deep, its back half 6 up and its front half 3
	var up := PackedVector3Array()
	for part: Array in [[-2.0, 0.0, 6.0], [0.0, 2.0, 3.0]]:
		var h := float(part[2])
		var from := float(part[0])
		var to := float(part[1])
		up.append_array([Vector3(-2, h, from), Vector3(2, h, from), Vector3(2, h, to),
			Vector3(-2, h, from), Vector3(2, h, to), Vector3(-2, h, to)])
	var roofs := told.duplicate()
	roofs.append_array(WallSpots.tops(up, AABB(Vector3(-2, 0, -2), Vector3(4, 6, 4))))
	var r := _street(3.0, roofs)
	_ok(absf(WallSpots.roof_at(r, 0, Vector2(0, -1), 1.0) - 6.0) < 0.001
		and absf(WallSpots.roof_at(r, 0, Vector2(0, 1), 1.0) - 3.0) < 0.001,
		"what stands on a roof stands on the terrace under it")
	_ok(is_nan(WallSpots.roof_at(r, 0, Vector2.ZERO, 1.0)), "nothing stands over the step between two")
	_ok(is_nan(WallSpots.roof_at(r, 0, Vector2(1.8, -1), 1.0)), "nor past the edge")
	_ok(not is_nan(WallSpots.roof_at(s, 0, Vector2.ZERO, 1.0)), "THE CONTROL: told of no roofs, it is level all over")

	# a gable roof whose line runs down x, 6 up at its middle and 3 at its eaves
	var gable := PackedVector3Array()
	for z: float in [-2.0, 2.0]:
		gable.append_array([Vector3(-2, 3, z), Vector3(2, 3, z), Vector3(2, 6, 0), Vector3(-2, 3, z), Vector3(2, 6, 0),
			Vector3(-2, 6, 0)])
	var gabled := told.duplicate()
	gabled.append_array(WallSpots.tops(gable, AABB(Vector3(-2, 0, -2), Vector3(4, 6, 4))))
	var heaps := _street(3.0, gabled)
	heaps.lay()
	_ok(absf(WallSpots.over(heaps, Vector2(-4.0, -2.5)) - 4.5) < 0.01 and absf(WallSpots.over(heaps, Vector2(-4.0, 3.0)) - 5.25)
		< 0.01, "what lies on a slope lies on it, halfway up halfway down")
	_ok(is_nan(WallSpots.over(heaps, Vector2(-4.0, 0.0))), "...and on nothing between two")
	heaps.at[1] = Vector2(-4.0, -1.5)
	heaps.set("_in", {})
	heaps.lay()
	_ok(absf(WallSpots.over(heaps, Vector2(-4.0, -1.8)) - 5.55) < 0.02, "where two run together, on the higher")
	var plain := _street(3.0, PackedFloat32Array())
	plain.lay()
	_ok(is_equal_approx(WallSpots.over(plain, Vector2(-4.0, -2.5)), 6.0), "THE CONTROL: told of no roofs, it is its box")
	var crest := WallSpots.ridge(gabled)
	var along := 0.0
	var aside := 0.0
	for p in crest:
		along = maxf(along, absf(p.x))
		aside = maxf(aside, absf(p.z))
	_ok(crest.size() >= 3 and along > 0.2 and aside < 0.1, "a gable's ridge is its line alone (%d, %.2f along, %.2f aside)"
		% [crest.size(), along, aside])
	_ok(WallSpots.ridge(told).is_empty(), "THE CONTROL: told of no roof, it has no ridge")

	var spec := {"of": "h", "side": "front", "count": [2.0, 2.0], "up": [4.0, 5.0], "along": [-0.8, 0.8], "room": [0.5, 0.5],
		"open": 0.0}
	var high := WallSpots.on_walls(spec, s, 7)
	var off := 0.0
	for i in high.count():
		off = maxf(off, absf(absf(high.at[i].y) - 2.5))
	_ok(high.count() >= 10 and off < 0.001, "what hangs high is on the wall set back (%d, %.3f off)" % [high.count(), off])
	var boxed := WallSpots.on_walls(spec, _street(3.0, PackedFloat32Array()), 7)
	_ok(absf(absf(boxed.at[0].y) - 2.5) > 0.9, "THE CONTROL: told as its box, it hangs a step off the wall")
	var out_of := true
	for i in high.count():
		out_of = out_of and is_equal_approx(wrapf(high.yaw[i], -180.0, 180.0), 0.0) == (high.at[i].y < 0.0)
	_ok(out_of, "each faces out over the street")

	spec.merge({"up": [1.0, 1.0], "side": "any", "open": 2.0, "count": [6.0, 6.0]}, true)
	var flat := _street(3.0, PackedFloat32Array())
	var open := WallSpots.on_walls(spec, flat, 3)
	var between := func(pts: Layouts.Points) -> int:
		var n := 0
		for p in pts.at:
			n += 1 if absf(absf(p.x) - 2.0) < 0.01 else 0
		return n
	_ok(open.count() > 0 and int(between.call(open)) == 0, "no wall against its neighbor where the open is asked for")
	spec["open"] = 0.0
	_ok(int(between.call(WallSpots.on_walls(spec, flat, 3))) > 0, "THE CONTROL: not asked, it is hung between two houses")

	var line := {"of": "h", "side": "front", "count": [1.0, 1.0], "up": [4.0, 5.0], "span": [1.0, 6.0], "along": [-0.5, 0.5],
		"apart": 0.0}
	var lines := WallSpots.across(line, s, 5)
	var long := PackedFloat32Array()
	for l in lines.lot:
		long.append(l.x)
	_ok(lines.count() == 6 and absf(long[0] - 5.0) < 0.01 and absf(lines.at[0].y) < 0.01,
		"a line runs from the one wall set back to the other (%d, %s)" % [lines.count(), long])
	line["span"] = [1.0, 4.0]
	_ok(WallSpots.across(line, s, 5).count() == 0, "THE CONTROL: a street wider than its span has none")

	var rows := [{"key": "homes", "members": [{"thing": "home"}], "layout": {"use": "grid", "size": [1, 16], "step": [8, 16]},
		"law": [{"name": "turn", "formula": "180 * step(0, z)"}]},
		{"key": "signs", "members": [{"thing": "sign"}], "layout": {"use": "walls", "of": "homes", "up": [2, 3], "room": [1, 1]}},
		{"key": "lines", "members": [{"thing": "line"}],
			"layout": {"use": "across", "of": "homes", "count": [1, 1], "up": [3, 3], "span": [1, 20]}}]
	_ok(Distribution.problems({"distributions": rows}).is_empty(), "both read: %s"
		% [Distribution.problems({"distributions": rows})])
	var boxes := {}
	for at: Array in [["homes", "home", Vector3(4, 6, 4)], ["signs", "sign", Vector3(1, 1, 2)],
		["lines", "line", Vector3(2, 1, 0.2)]]:
		boxes[Distribution.variant_key(at[1], 0, at[0])] = AABB(Vector3.ZERO, (at[2] as Vector3) * 0.01)
	var placed := Distribution.work(rows, boxes, 4)
	_ok(placed[1].count() == 2 and is_equal_approx(absf(placed[1].at[0].y), 5.0), "a sign's back is on its wall: %s"
		% placed[1].at)
	_ok(placed[2].count() == 2 and is_equal_approx(placed[2].size[0].x, 12.0) and is_equal_approx(placed[2].size[0].y, 1.0),
		"a line is as long as its street is wide: %s" % placed[2].size)
	quit(0 if _fails == 0 else 1)
