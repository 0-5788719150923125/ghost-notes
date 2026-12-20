extends RefCounted
class_name MadeOf

## MadeOf - what meshes, MultiMeshes and pictures were made from, held while something is being built. Once one is made its
## numbers are the graphics card's, and a worker that asks for them back (`surface_get_arrays`, `buffer`, `get_image`) waits for
## the app's thread to draw its next frame, each time: a build of a thousand parts waits a thousand frames. So whoever makes one
## tells what it was made of ([method tell]), and whoever needs it asks here ([method arrays], [method of]).
##
##   MadeOf.begin()                          # a build, on any of its threads
##   MadeOf.tell(mesh, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
##   MadeOf.tell_surface(mesh, 2, arrays)    # one surface of a mesh of several, or of one with shapes
##   MadeOf.arrays(mesh, 0)                  # as the server would give them back
##   MadeOf.end()                            # each begin's own; with the last, all of it is let go
##
## Outside a build nothing is held, and [method arrays] asks the server. What is handed back is SHARED: never changed in place.
##
## Test: tests/render/made_of_unit.gd.

static var _lock := Mutex.new()
static var _open := 0
static var _told := {}            # a resource's instance id -> what it was made of
static var _parts := {}           # [instance id, surface] -> the arrays it was made of
static var _read := {}            # [instance id, surface] -> its arrays as the server has them
## How many times [method arrays] had to ask the server.
static var asked := 0


static func begin() -> void:
	_lock.lock()
	_open += 1
	_lock.unlock()


static func end() -> void:
	_lock.lock()
	_open = maxi(_open - 1, 0)
	if _open == 0:
		_told = {}
		_parts = {}
		_read = {}
	_lock.unlock()


## Resource [param what] was just made of [param from]: a mesh of one surface `[primitive, arrays, flags]`, a mesh of any its
## `_surfaces`, a MultiMesh its buffer, a texture its [Image].
static func tell(what: Resource, from: Variant) -> void:
	_lock.lock()
	if _open > 0 and what != null:
		_told[what.get_instance_id()] = from
	_lock.unlock()


## Surface [param s] of [param mesh] was just made of [param arrays]: for [method arrays] alone, not [method of].
static func tell_surface(mesh: Mesh, s: int, arrays: Array) -> void:
	_lock.lock()
	if _open > 0:
		_parts[[mesh.get_instance_id(), s]] = arrays.duplicate()
	_lock.unlock()


## What [param what] was made of, as it was told; null where nobody did.
static func of(what: Resource) -> Variant:
	_lock.lock()
	var out: Variant = _told.get(what.get_instance_id())
	_lock.unlock()
	return out


## Surface [param s] of [param mesh] as `surface_get_arrays` answers.
static func arrays(mesh: Mesh, s: int) -> Array:
	var key := [mesh.get_instance_id(), s]
	_lock.lock()
	var held: Variant = _read.get(key)
	var part: Variant = _parts.get(key)
	_lock.unlock()
	if held is Array:
		return held
	var told: Variant = of(mesh)
	var out: Array
	if part is Array:
		out = as_held(part)
	elif s == 0 and told is Array and (told as Array).size() == 3 and (told as Array)[0] is int:
		out = as_held((told as Array)[1])
	else:
		_lock.lock()
		asked += 1
		_lock.unlock()
		out = mesh.surface_get_arrays(s)
	_lock.lock()
	if _open > 0:
		_read[key] = out
	_lock.unlock()
	return out


## Arrays [param from] as a surface made of them holds them: the way each point faces and its tangent in two numbers of 16 bits
## each, its color in four of 8, how much each bone has of it in 16. Tangents nobody gave are those the server makes up from the
## normals.
static func as_held(from: Array) -> Array:
	var out := from.duplicate()
	if out[Mesh.ARRAY_NORMAL] is PackedVector3Array:
		var n: PackedVector3Array = (out[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
		if out[Mesh.ARRAY_TANGENT] == null:
			var made := PackedFloat32Array()
			made.resize(n.size() * 4)
			for i in n.size():
				var v := Vector3(n[i].z, -n[i].x, n[i].y).cross(n[i].normalized()).normalized()
				made[i * 4] = v.x
				made[i * 4 + 1] = v.y
				made[i * 4 + 2] = v.z
				made[i * 4 + 3] = 1.0
			out[Mesh.ARRAY_TANGENT] = made
		for i in n.size():
			# (worked in the engine's own 32 bits)
			n[i] = Vector3.octahedron_decode((n[i].octahedron_encode() * 65535.0).floor() / 65535.0)
		out[Mesh.ARRAY_NORMAL] = n
	if out[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		var t: PackedFloat32Array = (out[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
		for i in t.size() / 4:
			# (its way round is told by which half its second number lies in)
			var as_given := Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
			# (one that points nowhere is stored as the first corner)
			var o := as_given.octahedron_encode() if as_given != Vector3.ZERO else Vector2.ZERO
			o.y = maxf(o.y, 1.0 / 32767.0)
			o.y = o.y * 0.5 + 0.5
			if t[i * 4 + 3] < 0.0:
				o.y = 1.0 - o.y
			o = (o * 65535.0).floor() / 65535.0
			o.y = o.y * 2.0 - 1.0
			t[i * 4 + 3] = 1.0 if o.y >= 0.0 else -1.0
			o.y = absf(o.y)
			var v := Vector3.octahedron_decode(o)
			t[i * 4] = v.x
			t[i * 4 + 1] = v.y
			t[i * 4 + 2] = v.z
		out[Mesh.ARRAY_TANGENT] = t
	if out[Mesh.ARRAY_WEIGHTS] is PackedFloat32Array:
		var w: PackedFloat32Array = (out[Mesh.ARRAY_WEIGHTS] as PackedFloat32Array).duplicate()
		for i in range(0, w.size() - 3, 4):
			# (worked in the engine's own 32 bits)
			var q := (Vector4(w[i], w[i + 1], w[i + 2], w[i + 3]) * 65535.0).floor() / 65535.0
			for k in 4:
				w[i + k] = clampf(q[k], 0.0, 1.0)
		out[Mesh.ARRAY_WEIGHTS] = w
	if out[Mesh.ARRAY_COLOR] is PackedColorArray:
		var c: PackedColorArray = (out[Mesh.ARRAY_COLOR] as PackedColorArray).duplicate()
		for i in c.size():
			c[i] = Color(floorf(clampf(c[i].r * 255.0, 0.0, 255.0)), floorf(clampf(c[i].g * 255.0, 0.0, 255.0)),
				floorf(clampf(c[i].b * 255.0, 0.0, 255.0)), floorf(clampf(c[i].a * 255.0, 0.0, 255.0))) / 255.0
		out[Mesh.ARRAY_COLOR] = c
	return out
