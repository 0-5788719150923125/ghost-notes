extends "res://tests/unit_ok_case.gd"

## flat_lay_unit - flat things lying on a surface and on one another ([FlatLay]), with no tree, on beer mats:
##
## - one slides out from under what lies on it the shortest way, and is clear of it there (the control: half as far, it is not),
##   round one lying beside it, and never over the edge; hemmed in on every side it stays;
## - each lies a thickness above the highest of those it overlaps that were set down before it, so one put back is on top; one
##   touching none, and one in a hand, are not raised.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=flat_lay_unit`)

const MAT := Vector2(0.09, 0.09)
const BAR := Rect2(-0.5, -0.3, 1.0, 0.6)
const NONE := Rect2(5.0, 5.0, 0.1, 0.1)


func _init() -> void:
	var over: Array[Dictionary] = [_mat(0.03, 0.0)]
	var none: Array[Dictionary] = []
	var way := FlatLay.slid_out(Vector2.ZERO, 0.0, MAT, over, none, NONE, BAR)
	_ok(way.x < 0.0 and absf(way.y) < 0.001 and not FlatLay.overlaps(_mat(way.x, way.y), over[0], MAT),
		"a mat slides out from under one (%s)" % way)
	_ok(FlatLay.overlaps(_mat(way.x * 0.5, 0.0), over[0], MAT), "control: half as far it is still under it")
	var beside: Array[Dictionary] = [_mat(-0.1, 0.0)]
	var round_it := FlatLay.slid_out(Vector2.ZERO, 0.0, MAT, over, beside, NONE, BAR)
	_ok(round_it != Vector2.ZERO and not FlatLay.overlaps(_mat(round_it.x, round_it.y), beside[0], MAT)
		and not FlatLay.overlaps(_mat(round_it.x, round_it.y), over[0], MAT), "round one lying beside it (%s)" % round_it)
	var edge := FlatLay.slid_out(Vector2(-0.45, 0.0), 0.0, MAT, [_mat(-0.42, 0.0)] as Array[Dictionary], none, NONE, BAR)
	_ok(BAR.encloses(FlatLay.foot(Vector3(-0.45 + edge.x, 0.0, edge.y), 0.0, MAT)) and edge != Vector2.ZERO,
		"never over the edge (%s)" % edge)
	_ok(FlatLay.slid_out(Vector2.ZERO, 0.0, MAT, over, none, BAR, BAR) == Vector2.ZERO, "with nowhere to go it stays")

	var heights := PackedFloat32Array([0.001, 0.002, 0.003, 0.001])
	var laps := [[1, 2], [0, 2], [0, 1], []]
	var dealt := PackedFloat32Array([1.0, 2.0, 3.0, 4.0])
	_ok(is_equal_approx(FlatLay.risen(0, dealt, heights, laps, 0.002), 0.0)
		and is_equal_approx(FlatLay.risen(2, dealt, heights, laps, 0.002), 0.002),
		"each lies on those set down before it")
	var again := PackedFloat32Array([9.0, 2.0, 3.0, 4.0])
	_ok(0.001 + FlatLay.risen(0, again, heights, laps, 0.002) > 0.003 + FlatLay.risen(2, again, heights, laps, 0.002),
		"one put back is on top (control: before, it was under them)")
	_ok(FlatLay.risen(3, dealt, heights, laps, 0.002) == 0.0
		and FlatLay.risen(0, PackedFloat32Array([INF, 2.0, 3.0, 4.0]), heights, laps, 0.002) == 0.0,
		"one touching none, and one in a hand, are not raised")
	print("flat_lay_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _mat(x: float, z: float) -> Dictionary:
	return {"pos": Vector3(x, 0.0, z), "yaw": 0.0}
