extends "res://tests/unit_case.gd"

## [method Geo.has_point], on the outline of a part of the Dispatch desk's terminal (a box rounded by tiny edges, its closing
## point repeating its first):
##
##   A point 1.4 cm out past its back edge is outside, though the line from it toward the far corner the engine casts to passes
##   through the rounded corner. Control: `Geometry2D.is_point_in_polygon` reads the same point as inside.
##
##   Points inside, on an edge and well outside are read as they are, the outline wound either way and with its closing point
##   or without (no control: the plain cases the engine also reads right).
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=geo_unit`)

## The outline, x by z (m): x and z pairs as the desk built it.
const OUTLINE := [
	-0.22000049, -0.43200397, -0.21892713, -0.4369648, -0.21732964, -0.43955183, -0.21660365, -0.4403699, -0.21648563,
	-0.44048965, -0.21636592, -0.44060767, -0.21554783, -0.44133365, -0.21296081, -0.44293112, -0.20799999, -0.44400448,
	0.20800002, -0.44400448, 0.21296084, -0.44293112, 0.21554786, -0.44133365, 0.21636595, -0.44060767, 0.21648566, -0.44048965,
	0.21660368, -0.4403699, 0.21732967, -0.43955183, 0.21892716, -0.4369648, 0.22000052, -0.43200397, 0.22000052, -0.056004003,
	0.21892716, -0.051043183, 0.21732967, -0.048456162, 0.21660368, -0.047638074, 0.21648566, -0.047518358, 0.21636595,
	-0.04740034, 0.21554786, -0.046674356, 0.21296084, -0.045076862, 0.20800002, -0.0440035, -0.20799999, -0.0440035,
	-0.21296081, -0.045076862, -0.21554783, -0.046674356, -0.21636592, -0.04740034, -0.21648563, -0.047518358, -0.21660365,
	-0.047638074, -0.21732964, -0.048456162, -0.21892713, -0.051043183, -0.22000049, -0.056004003, -0.22000049, -0.43200397]
## Where a cable lay, past the outline's back edge.
const GRAZING := Vector2(-0.14526314, -0.45759696)

var _fails: Array = []


func _init() -> void:
	var o := PackedVector2Array()
	for i in range(0, OUTLINE.size(), 2):
		o.append(Vector2(OUTLINE[i], OUTLINE[i + 1]))
	_check(not Geo.has_point(o, GRAZING), "a point past the back edge, its line through the rounded corner, is outside")
	_check(Geometry2D.is_point_in_polygon(GRAZING, o),
		"control: Geometry2D.is_point_in_polygon reads it as inside (if it no longer does, the engine has mended it)")
	var open := o.slice(0, o.size() - 1)
	var back := open.duplicate()
	back.reverse()
	var right := true
	for poly: PackedVector2Array in [o, open, back]:
		right = right and Geo.has_point(poly, Vector2(0.0, -0.25)) and Geo.has_point(poly, Vector2(-0.2, -0.06))
		right = right and Geo.has_point(poly, Vector2(0.0, -0.0440035)) and Geo.has_point(poly, Vector2(0.22000052, -0.2))
		right = right and not Geo.has_point(poly, Vector2(0.3, -0.25)) and not Geo.has_point(poly, Vector2(0.0, 0.1))
		right = right and not Geo.has_point(poly, GRAZING)
	_check(right, "inside, on an edge and outside are read as they are, wound either way, closed or not")
	_check(not Geo.has_point(PackedVector2Array([Vector2.ZERO, Vector2.ONE]), Vector2(0.5, 0.5)),
		"fewer than three points hold nothing")
	quit(1 if not _fails.is_empty() else 0)


func _check(ok: bool, msg: String) -> void:
	print(("   ok   " if ok else "   FAIL ") + msg)
	if not ok:
		_fails.append(msg)
