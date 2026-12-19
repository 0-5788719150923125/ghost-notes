extends "res://tests/unit_ok_case.gd"

## MadeOf: arrays told are handed back as the server would, without asking it; the control is a mesh nobody told, and one told
## outside a build.


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i in 3000:
		v.append(Vector3(rng.randf(), rng.randf(), rng.randf()))
		n.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized())
		c.append(Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	# (the last: no tangent can be made up from it)
	for d: Vector3 in [Vector3.UP, Vector3.DOWN, Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK,
		Vector3(1, 1, -1).normalized()]:
		v.append(d)
		n.append(d)
		c.append(Color.WHITE)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(mesh, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	_ok(MadeOf.of(mesh) == null, "told outside a build, nothing is held")
	MadeOf.begin()
	MadeOf.tell(mesh, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	var asked := MadeOf.asked
	var got := MadeOf.arrays(mesh, 0)
	_ok(MadeOf.asked == asked, "the server is not asked")
	var real := mesh.surface_get_arrays(0)
	for k in Mesh.ARRAY_MAX:
		_ok(got[k] == real[k], "array %d is as the server has it" % k)
	_ok(arrays[Mesh.ARRAY_NORMAL] != real[Mesh.ARRAY_NORMAL], "control: the arrays as they were made are not")
	var other := ArrayMesh.new()
	other.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.arrays(other, 0)
	MadeOf.arrays(other, 0)
	_ok(MadeOf.asked == asked + 1, "control: one nobody told is asked for, once")
	var with := arrays.duplicate()
	var t := PackedFloat32Array()
	for i in v.size():
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		t.append_array([d.x, d.y, d.z, 1.0 if i % 2 == 0 else -1.0])
	with[Mesh.ARRAY_TANGENT] = t
	var turned := ArrayMesh.new()
	turned.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, with)
	var as_is: PackedFloat32Array = turned.surface_get_arrays(0)[Mesh.ARRAY_TANGENT]
	_ok(MadeOf.as_held(with)[Mesh.ARRAY_TANGENT] == as_is, "tangents given are as the server has them")
	_ok(t != as_is, "control: as they were made they are not")
	MadeOf.end()
	_ok(MadeOf.of(mesh) == null, "let go with the build")
	quit(1 if _fails > 0 else 0)
