extends "res://tests/unit_ok_case.gd"

## look_over_unit - how steeply something on a top is looked down on ([LookOver]): a clock tower of blocks on a mantelpiece, its
## top shallow, the wall behind it never in frame. No renderer.
##
## - A tall thing is seen less steeply, never under the least; a low one, or a look set lower, as set.
## - Eased, the frame's top edge stays on the mantel; what is found is nearly the lowest that does (control: eased with no bound,
##   it looks past).
## - A deep top bounds nothing; one too shallow for any look is seen as steeply as it may be.
## - A look held from where it stands is steepened the same (control: with room, left as set).
## - An edge is cut to the width looked at, an upright one kept whole, one outside left out.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=look_over_unit`)

const ROW := {"tall_from": 0.1, "tall_ease": 60.0, "least_pitch": 20.0, "steepest": 75.0}


func _init() -> void:
	var over := LookOver.new(ROW)
	_ok(over.eased(50.0, 0.1) == 50.0 and is_equal_approx(over.eased(50.0, 0.3), 38.0) and over.eased(50.0, 3.0) == 20.0
		and over.eased(12.0, 3.0) == 12.0, "a tall thing is seen less steeply, never under the least")
	var tower := PackedVector3Array([Vector3(-0.2, 0.0, 0.1), Vector3(0.2, 0.0, 0.1), Vector3(-0.05, 0.5, 0.0),
		Vector3(0.05, 0.5, 0.0)])
	var seen := LookOver.Seen.new(Vector2(0.35, 0.2), Vector3(-2.0, -1.0, -1.5), Vector3(2.0, 1.0, 1.5), 0.05)
	var shelf := 0.6
	var reach := func(pitch: float) -> float:
		return LookOver.top_reach(seen.fit(tower, pitch, 0.9), pitch, seen.lo.z, seen.half.y)
	var got := over.pitch_for(tower, 50.0, 0.5, shelf, 0.9, seen)
	var loose := over.eased(50.0, 0.5)
	_ok(shelf + float(reach.call(got)) >= 0.0 and shelf + float(reach.call(got - 8.0)) < 0.0 and shelf + float(reach.call(loose))
		< 0.0,
		"the frame's top edge stays on the mantel (%.1f degrees; control: at %.1f it looks past)" % [got, loose])
	_ok(over.pitch_for(tower, 50.0, 0.5, 0.0, 0.9, seen) == loose and over.pitch_for(tower, 50.0, 0.5, 500.0, 0.9, seen) == loose,
		"a top with room to spare bounds nothing")
	_ok(over.pitch_for(tower, 50.0, 0.5, -0.4, 0.9, seen) == loose and over.pitch_for(tower, 50.0, 0.5, 0.0001, 0.9, seen)
		== 75.0,
		"one too shallow for any look is seen as steeply as may be")
	var f := PageShot.Fit.new()
	f.dist = 2.0
	var from := over.pitch_from(Vector3.ZERO, 2.0, 25.0, 1.0, 0.2)
	_ok(from > 25.0 and 1.0 + LookOver.top_reach(f, from, 0.0, 0.2) >= 0.0 and 1.0 + LookOver.top_reach(f, 25.0, 0.0, 0.2) < 0.0
		and over.pitch_from(Vector3.ZERO, 2.0, 25.0, 50.0, 0.2) == 25.0, "a look from where it stands is steepened too (%.1f)"
			% from)
	var cut := PackedVector3Array()
	LookOver.cut_to(Vector3(-1.0, 0.0, 0.0), Vector3(1.0, 1.0, 0.0), -0.5, 0.5, cut)
	LookOver.cut_to(Vector3(0.1, 0.0, 0.0), Vector3(0.1, 1.0, 0.0), -0.5, 0.5, cut)
	LookOver.cut_to(Vector3(0.6, 0.0, 0.0), Vector3(1.0, 1.0, 0.0), -0.5, 0.5, cut)
	_ok(cut
		== PackedVector3Array([Vector3(-0.5, 0.25, 0.0), Vector3(0.5, 0.75, 0.0), Vector3(0.1, 0.0, 0.0),
		Vector3(0.1, 1.0, 0.0)]),
		"an edge is cut to the width looked at (%s)" % cut)
	print("look_over_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
