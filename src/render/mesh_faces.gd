extends RefCounted
class_name MeshFaces

## MeshFaces - a mesh's triangles read straight off its surfaces' arrays: every three points a triangle, each point snapped to
## [constant WELD] as `Mesh.get_faces` answers (its `TriangleMesh` welds by that snap, closing the hairline seams between parts
## that a ray would slip through unsnapped). Never `get_faces` itself on a mesh built or read off the app's thread: it builds a
## `TriangleMesh` and keeps it in the mesh, and one kept from a worker crashes the engine when the mesh lets it go (a deferred
## unref of its RIDs).
##
## THE TRIANGLES OF A MESH NOBODY RESHAPES ARE HELD ([method held]): read once, and handed back however often the set it is in is
## stood again (a prop's copies share its meshes, [PropBuilds]). Read off a worker, a mesh's arrays come back only as the app's
## thread next draws - a frame waited for each mesh - so whoever makes a mesh tells its points as it does ([method tell]). One
## held is let go as its mesh goes, and past [constant MOST] points the least recently asked for goes first.
##
## Test: tests/render/mesh_faces_unit.gd.


## The grid a point is snapped to, as `TriangleMesh` snaps it (m).
const WELD := 0.0001
## The most points held ([method held]): some 100 MB.
const MOST := 8000000

static var _lock := Mutex.new()
static var _held := {}             # a mesh's instance id -> {ref, stamp, points, snapped}, the least recently asked for first
static var _points := 0            # how many points they come to
## How many meshes [method held] read off their surfaces, as opposed to handed back.
static var reads := 0


## [method of] for a mesh whose shape is never changed in place: read once while the mesh lives, the same list to everyone who
## asks (read it, never write it). One given other surfaces is read again ([method stamp_of]).
static func held(mesh: Mesh) -> PackedVector3Array:
	if mesh == null:
		return PackedVector3Array()
	var id := mesh.get_instance_id()
	var stamp := stamp_of(mesh)
	_lock.lock()
	var e: Dictionary = _held.get(id, {})
	if not e.is_empty() and e["stamp"] == stamp:
		_held.erase(id)
		_held[id] = e
		_lock.unlock()
		if not bool(e["snapped"]):
			var told: PackedVector3Array = (e["points"] as PackedVector3Array).duplicate()
			for i in told.size():
				told[i] = told[i].snappedf(WELD)
			_keep(mesh, stamp, told, true)
			return told
		return e["points"]
	reads += 1
	_lock.unlock()
	var out := of(mesh)
	_keep(mesh, stamp, out, true)
	return out


## Mesh [param mesh] just made of triangles [param points] (every three points one, with no index): what [method held] hands
## back of it, never read off its surface.
static func tell(mesh: Mesh, points: PackedVector3Array) -> void:
	_keep(mesh, stamp_of(mesh), points.duplicate(), false)


## What tells a mesh's shape from another given it in place, read off no server: its box and how many points and indices each
## of its surfaces has.
static func stamp_of(mesh: Mesh) -> Array:
	var out: Array = [mesh.get_aabb()]
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh:
			out.append((mesh as ArrayMesh).surface_get_array_len(s))
			out.append((mesh as ArrayMesh).surface_get_array_index_len(s))
	return out


static func _keep(mesh: Mesh, stamp: Array, points: PackedVector3Array, snapped: bool) -> void:
	_lock.lock()
	_drop(mesh.get_instance_id())
	_held[mesh.get_instance_id()] = {"ref": weakref(mesh), "stamp": stamp, "points": points, "snapped": snapped}
	_points += points.size()
	if _points > MOST:
		for id: Variant in _held.keys():
			if (_held[id]["ref"] as WeakRef).get_ref() == null:
				_drop(int(id))
		for id: Variant in _held.keys():
			if _points <= MOST or _held.size() == 1:
				break
			_drop(int(id))
	_lock.unlock()


static func _drop(id: int) -> void:
	if _held.has(id):
		_points -= (_held[id]["points"] as PackedVector3Array).size()
		_held.erase(id)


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
