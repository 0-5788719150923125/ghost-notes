extends RefCounted
class_name MeshFaces

## MeshFaces - a mesh's triangles read straight off its surfaces' arrays: every three points a triangle, each point snapped to
## [constant WELD] as `Mesh.get_faces` answers (its `TriangleMesh` welds by that snap, closing the hairline seams between parts
## that a ray would slip through unsnapped). Never `get_faces` itself on a mesh built or read off the app's thread: it builds a
## `TriangleMesh` and keeps it in the mesh, and one kept from a worker crashes the engine when the mesh lets it go (a deferred
## unref of its RIDs).
##
## Test: tests/render/mesh_faces_unit.gd.


## The grid a point is snapped to, as `TriangleMesh` snaps it (m).
const WELD := 0.0001


## The triangles of [param mesh] (every three points one, in its own space), its surfaces in order; empty for none.
static func of(mesh: Mesh) -> PackedVector3Array:
	var out := PackedVector3Array()
	if mesh == null:
		return out
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh and (mesh as ArrayMesh).surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
			continue
		var arrays := mesh.surface_get_arrays(s)
		# (a surface read back while it is still being made can answer with no points)
		if arrays.is_empty() or not (arrays[Mesh.ARRAY_VERTEX] is PackedVector3Array):
			continue
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = verts[i].snappedf(WELD)
		var index: Variant = arrays[Mesh.ARRAY_INDEX]
		if index is PackedInt32Array and not (index as PackedInt32Array).is_empty():
			for i: int in index:
				out.append(verts[i])
		else:
			out.append_array(verts)
	return out
