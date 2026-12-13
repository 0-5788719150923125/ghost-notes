extends "res://tests/unit_ok_case.gd"

## tube_mesh_unit - a tube along a path ([TubeMesh]): every corner its radius off the path (a path's own radii where it has them),
## its faces turned outward (CONTROL: the same faces turned over are not), and nothing for a path of one point.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=tube_mesh_unit`)


func _init() -> void:
	var path := PackedVector3Array([Vector3.ZERO, Vector3(0, 0, 0.5), Vector3(0, 0, 1.0)])
	var v := TubeMesh.of(path, 0.1, 12).get_faces()
	_ok(v.size() == 2 * 12 * 6 and _round(v, func(_z: float) -> float: return 0.1), "every corner is its radius off the path")
	var over := v.duplicate()
	over.reverse()
	_ok(_outward(v) and not _outward(over), "its faces are turned outward (CONTROL: turned over, they are not)")
	var thins := TubeMesh.of(path, 0.1, 12, PackedFloat32Array([0.2, 0.15, 0.1])).get_faces()
	_ok(_round(thins, func(z: float) -> float: return 0.2 - z * 0.1), "a path's own radii are kept")
	_ok(TubeMesh.of(PackedVector3Array([Vector3.ZERO]), 0.1).get_surface_count() == 0, "a path of one point has no tube")
	print("tube_mesh_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _round(v: PackedVector3Array, radius: Callable) -> bool:
	for p in v:
		if absf(Vector2(p.x, p.y).length() - float(radius.call(p.z))) > 1e-4:
			return false
	return not v.is_empty()


## Whether every face is clockwise seen from outside the axis (Godot's front).
static func _outward(v: PackedVector3Array) -> bool:
	for t in range(0, v.size(), 3):
		var mid := (v[t] + v[t + 1] + v[t + 2]) / 3.0
		if (v[t + 1] - v[t]).cross(v[t + 2] - v[t]).dot(Vector3(mid.x, mid.y, 0.0)) >= 0.0:
			return false
	return true
