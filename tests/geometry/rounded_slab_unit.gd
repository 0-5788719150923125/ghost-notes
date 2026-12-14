extends "res://tests/unit_ok_case.gd"

## rounded_slab_unit - a thin flat thing with rounded corners ([RoundedSlab]), a card's and a square coaster's:
##
## - three surfaces, its face under, its back over and its edge between, as big and as thick as it is asked;
## - nothing of it is in a square corner (the control: with no radius it reaches there);
## - its picture is the right way round on both sides: the top of its face is at -Z, and turned about its long side its left is on
##   the left.
##
##     a unit of tests/geometry/geometry_units_check.gd (`-- --only=rounded_slab_unit`)


func _init() -> void:
	for size: Vector2 in [Vector2(0.07, 0.12), Vector2(0.1, 0.1)]:
		var m := RoundedSlab.mesh(size, 0.002, 0.01)
		_ok(m.get_surface_count() == 3 and m.get_aabb().size.is_equal_approx(Vector3(size.x, 0.002, size.y)), "a slab %s" % size)
		for s in 2:
			var at: PackedVector3Array = m.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = m.surface_get_arrays(s)[Mesh.ARRAY_TEX_UV]
			var side := -1.0 if s == 0 else 1.0
			var flat := true
			var right := true
			for i in at.size():
				flat = flat and is_equal_approx(at[i].y, side * 0.001)
				right = right and is_equal_approx(uv[i].y, 0.5 + at[i].z / size.y) \
					and is_equal_approx(uv[i].x, 0.5 + side * at[i].x / size.x)
			_ok(flat and right, "its %s is the right way round" % ("back" if s == 1 else "face"))
		_ok(_corner(m, size) > 0.01 * (sqrt(2.0) - 1.0) * 0.95, "its corners are rounded")
		_ok(_corner(RoundedSlab.mesh(size, 0.002, 0.0), size) < 1e-5, "control: square with no radius")
	print("rounded_slab_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## How far [param m] stays from the square corner of [param size].
static func _corner(m: ArrayMesh, size: Vector2) -> float:
	var out := INF
	for p: Vector3 in m.surface_get_arrays(1)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
		out = minf(out, Vector2(p.x, p.z).distance_to(size * 0.5))
	return out
