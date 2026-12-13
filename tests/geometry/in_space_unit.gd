extends "res://tests/unit_ok_case.gd"

## in_space_unit - where a node stands in the space of one above it ([InSpace]) and a face wound to be seen from where it is to be
## ([Faced]), a crane's hook far down its arm, nothing in any tree.
##
## - A point of the hook carried up through every node between lies where each node's own place puts it (control: its own place
##   alone does not say).
## - The box of a node with nothing drawn is none; of one with two meshes, both.
## - What hangs under a node is under it, what hangs beside it is not.
## - A quad faces the way asked whichever way round its corners are written.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=in_space_unit`)


func _init() -> void:
	var crane := Node3D.new()
	crane.position = Vector3(50, 0, 0)        # (its own place is not part of its space)
	var arm := Node3D.new()
	arm.transform = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 10, 0))
	crane.add_child(arm)
	var hook := _box(Vector3(4, 0, 0), 2.0)
	arm.add_child(hook)
	var weight := _box(Vector3(0, -3, 0), 1.0)
	crane.add_child(weight)
	_ok((InSpace.of(hook, crane) * Vector3.ZERO).is_equal_approx(Vector3(0, 14, 0))
		and not hook.position.is_equal_approx(Vector3(0, 14, 0)),
		"four along an arm turned up is four over it")
	var both := InSpace.box(crane, crane)
	_ok(both.position.is_equal_approx(Vector3(-1, -3.5, -1)) and both.end.is_equal_approx(Vector3(1, 15, 1)),
		"both its meshes (%s)" % both)
	_ok(InSpace.box(Node3D.new(), crane).size == Vector3.ZERO, "control: nothing drawn, no box")
	_ok(InSpace.under(hook, {arm: true}, crane) and not InSpace.under(weight, {arm: true}, crane),
		"under its arm (control: beside it)")
	crane.free()
	for corners: Array in [[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(0, 0, 1)],
			[Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(1, 0, 1), Vector3(1, 0, 0)]]:
		for way: Vector3 in [Vector3.UP, Vector3.DOWN]:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			Faced.quad(st, corners[0], corners[1], corners[2], corners[3], way)
			st.generate_normals()
			var n: PackedVector3Array = st.commit().surface_get_arrays(0)[Mesh.ARRAY_NORMAL]
			_ok(n.size() == 6 and n[0].dot(way) > 0.99 and n[5].dot(way) > 0.99, "it faces %s" % way)
	quit(0 if _fails == 0 else 1)


func _box(at: Vector3, big: float) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * big
	out.mesh = mesh
	out.position = at
	return out
