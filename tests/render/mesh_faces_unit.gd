extends "res://tests/unit_ok_case.gd"

## mesh_faces_unit - a mesh's triangles read off its surfaces' arrays ([MeshFaces]), never through the `TriangleMesh` that
## `Mesh.get_faces` builds and keeps in the mesh.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=mesh_faces_unit`)
##
## - A box and an indexed mesh give the triangles `get_faces` gives, point for point (control: the index left unread gives
##   another list); no mesh gives none.
## - A mesh whose points lie off the weld's grid gives `get_faces`' snapped points, point for point (control: its points as they
##   are differ).
## - One held is read once and handed back, to a copy of its thing too, and let go as it goes; given another shape in place it is
##   read again (control: the first asked for is read). One told as it is made is never read, and is as it would have been.


func _initialize() -> void:
	print("mesh_faces_unit")
	var box := BoxMesh.new()
	box.size = Vector3(1.0, 2.0, 3.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Variant in [Vector3.ZERO, Vector3.RIGHT, Vector3.UP, Vector3(1, 1, 0)]:
		st.add_vertex(p)
	for i: Variant in [0, 1, 2, 2, 1, 3]:
		st.add_index(i)
	var indexed := st.commit()
	var raw: PackedVector3Array = indexed.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var ours := MeshFaces.of(indexed)
	_ok(MeshFaces.of(box) == box.get_faces() and ours == indexed.get_faces() and raw != ours,
		"the triangles read off the arrays are not get_faces' (control: the bare vertices are another list)")
	_ok(MeshFaces.of(null).is_empty(), "no mesh has no triangles")
	var off := SurfaceTool.new()
	off.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p: Variant in [Vector3(0.0123456, 0.0, -0.0076543), Vector3(0.2101987, 0.0000449, 0.0),
		Vector3(-0.0000551, 0.1789012, 0.0333333)]:
		off.add_vertex(p)
	var off_mesh := off.commit()
	var off_raw: PackedVector3Array = off_mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	_ok(MeshFaces.of(off_mesh) == off_mesh.get_faces() and off_raw != off_mesh.get_faces(),
		"points off the weld's grid are not snapped as get_faces snaps them (control: as they are, they differ)")
	var reads := MeshFaces.reads
	var first := MeshFaces.held(indexed)
	var once := MeshFaces.reads - reads
	_ok(once == 1 and MeshFaces.held(indexed) == first and first == ours and MeshFaces.reads - reads == 1,
		"a mesh asked for twice is read once (%d; control: the first is read)" % once)
	var other := box.get_mesh_arrays()
	indexed.clear_surfaces()
	indexed.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, other)
	_ok(MeshFaces.held(indexed) == MeshFaces.of(indexed) and MeshFaces.held(indexed) != first,
		"one given another shape in place is read again")
	reads = MeshFaces.reads
	var corners := PackedVector3Array([Vector3(0.0123456, 0.0, -0.0076543), Vector3(0.2101987, 0.0000449, 0.0),
		Vector3(-0.0000551, 0.1789012, 0.0333333)])
	MeshFaces.tell(off_mesh, corners)
	_ok(MeshFaces.held(off_mesh) == MeshFaces.of(off_mesh) and MeshFaces.held(off_mesh) == MeshFaces.of(off_mesh)
		and MeshFaces.reads == reads, "one told its points as it is made is never read, and is as it would have been")
	print("mesh_faces_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
