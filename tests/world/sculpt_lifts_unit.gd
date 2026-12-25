extends "res://tests/unit_ok_case.gd"

## sculpt_lifts_unit - what a sculpt can say past strokes and balls ([method Props._field_of], [method Props._carved]): a ball
## turned, a part cut finer than its thinnest stroke asks, and its points slid onto its field.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=sculpt_lifts_unit`)
##
## - A BALL TURNED lies along its turn: a point 7 cm along x from an oval 16 cm wide is inside it, and turned 90 degrees about z
##   it is outside and a point 7 cm up is inside (CONTROL: unturned, the point up is outside). Mirrored from the left, its turn is
##   mirrored with it.
## - `fine` CUTS IT FINER: a head-sized sculpt asked for 0.1 cm is cut finer than it is unasked, within its most cells (CONTROL:
##   a `fine` coarser than its own cut changes nothing).
## - ITS POINTS LIE ON THE FIELD: a sphere's meshed points are within a twentieth of a cell of its radius; points set 1% off it
##   come back onto it when slid (CONTROL: before sliding they are off by a fifth of a cell and more).
##
## Group: figures


func _initialize() -> void:
	print("sculpt_lifts_unit")
	var oval := {"points": [[0, 0, 0, 1]], "size": [16, 4, 4]}
	var plain := Props._strokes([oval])
	var turned := oval.duplicate()
	turned["turn"] = [0, 0, 90]
	var up := Props._strokes([turned])
	var f0 := Props._field_of(plain, false)
	var f1 := Props._field_of(up, false)
	var pts := PackedVector3Array([Vector3(7, 0, 0), Vector3(0, 7, 0)])
	var a := Props._sample(f0, Props._near(f0, AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))), pts)
	var b := Props._sample(f1, Props._near(f1, AABB(Vector3(-10, -10, -10), Vector3(20, 20, 20))), pts)
	_ok(b[0] > 0.0 and b[1] < 0.0, "a ball turned 90 degrees lies along its turn: %.2f %.2f" % [b[0], b[1]])
	_ok(a[0] < 0.0 and a[1] > 0.0, "CONTROL: unturned, it lies along x: %.2f %.2f" % [a[0], a[1]])
	var left := Props._strokes([{"points": [[-5, 0, 0, 1]], "size": [8, 2, 2], "turn": [0, 0, 30]}])
	var fm := Props._field_of(left, true)
	var near := Props._near(fm, AABB(Vector3(-12, -12, -12), Vector3(24, 24, 24)))
	var probe := Vector3(-5, 0, 0) + Vector3(cos(deg_to_rad(30.0)), sin(deg_to_rad(30.0)), 0) * 3.5
	var m := Props._sample(fm, near, PackedVector3Array([probe, Vector3(-probe.x, probe.y, probe.z)]))
	_ok(m[0] < 0.0 and m[1] < 0.0, "mirrored from the left, a ball's turn is mirrored with it: %.2f %.2f" % [m[0], m[1]])

	var head := Props._strokes([{"points": [[0, 0, 0, 9]], "size": [15, 22, 19]}, {"points": [[0, -3, 9, 1], [0, 2, 10, 1.2]]}])
	var coarse := float(Props._cut_of(Props._field_of(head, true))[1])
	var fine := float(Props._cut_of(Props._field_of(head, true, 0.1))[1])
	var most := 22.0 / Props.SCULPT_FINE_MOST
	_ok(fine < coarse * 0.6 and fine >= most - 1e-4, "fine cuts a head finer, within its most cells: %.3f from %.3f" % [fine,
		coarse])
	var loose := float(Props._cut_of(Props._field_of(head, true, coarse * 2.0))[1])
	_ok(is_equal_approx(loose, coarse), "CONTROL: a fine coarser than its own cut changes nothing")

	var ball := Props._field_of(Props._strokes([{"points": [[0, 0, 0, 5]]}]), false)
	var g := Props._carved(ball)
	var cell := float(Props._cut_of(ball)[1])
	var worst := 0.0
	for v in g.v:
		worst = maxf(worst, absf((v * 100.0).length() - 5.0))
	_ok(worst < cell * 0.05, "a sphere's meshed points lie on it: %.4f off at most, cell %.3f" % [worst, cell])
	var off := PackedVector3Array()
	var surf := PackedInt32Array()
	var origin := Vector3(-8, -8, -8)
	var before := 0.0
	for i in 200:
		var dir := Vector3(sin(i * 1.3) * cos(i * 0.7), cos(i * 1.3), sin(i * 1.3) * sin(i * 0.7)).normalized()
		var p := dir * 5.0 * (1.01 if i % 2 == 0 else 0.99)
		off.append(p)
		var c := Vector3i(((p - origin) / cell).floor())
		surf.append_array([c.x, c.y, c.z])
		before = maxf(before, absf(p.length() - 5.0))
	off = Props._slid(ball, off, surf, origin, cell)
	var after := 0.0
	for p in off:
		after = maxf(after, absf(p.length() - 5.0))
	_ok(after < cell * 0.05 and before > cell * 0.2, "points 1%% off come back onto it: %.4f from %.4f" % [after, before])
	print("sculpt_lifts_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
