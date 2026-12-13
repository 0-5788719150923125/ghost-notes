extends "res://tests/unit_ok_case.gd"

## surface_points_unit - whether a box held anywhere keeps clear of solid things ([SurfacePoints]): a 20 cm crate on a floor.
##
## - A box beside the crate by more than the gap is clear, and not by less; nor is one whose corner reaches into its side.
## - One turned 45 degrees is judged by itself: clear where the upright box round it is not (CONTROL: that box).
## - Nothing reaches under the floor, and a mesh not shown is in nobody's way (CONTROL: shown, it is).
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=surface_points_unit`)

const BODY := AABB(Vector3(-0.05, -0.05, -0.05), Vector3(0.1, 0.1, 0.1))


func _init() -> void:
	var crate := _box(Vector3(0.2, 0.2, 0.2))
	var s := SurfacePoints.new(0.0)
	s.add(crate, Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)))
	_ok(s.clear(BODY, _at(0.18, 0.1), 0.02) and not s.clear(BODY, _at(0.18, 0.1), 0.04)
		and not s.clear(BODY, _at(0.13, 0.1), 0.0),
		"a box is clear by more than its gap, and by no less")
	var turned := Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0.155, 0.1, 0.155))
	_ok(s.clear(BODY, turned, 0.002)
		and not s.clear(Transform3D(turned.basis, Vector3.ZERO) * BODY, Transform3D(Basis.IDENTITY, turned.origin), 0.002),
		"a box turned is judged by itself (CONTROL: the upright box round it meets the corner)")
	_ok(not s.clear(BODY, _at(0.5, 0.04), 0.0) and s.clear(BODY, _at(0.5, 0.06), 0.0), "nothing reaches under the floor")
	var hidden := _box(Vector3(0.2, 0.2, 0.2))
	var both: Array[bool] = []
	for shown: bool in [false, true]:
		hidden.visible = shown
		var of := SurfacePoints.new()
		of.add(hidden, Transform3D.IDENTITY)
		both.append(of.clear(BODY, _at(0.1, 0.0), 0.0))
	_ok(both[0] and not both[1], "a mesh not shown is in nobody's way (CONTROL: shown, it is)")
	crate.free()
	hidden.free()
	print("surface_points_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _at(x: float, y: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, 0.0))


static func _box(size: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	return m
