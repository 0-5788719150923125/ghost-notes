extends RefCounted
class_name BodyMesh

## BodyMesh - the meshes of small agents' bodies ([constant SmallAgent.MAKERS]): each built once for the numbers and the
## proportions it is built from and shared by every agent that has them ([method once]), from the points its maker laid
## ([method of]). Any thread may ask.
##
## Test: tests/world/wyvern_body_unit.gd.

static var _made := {}
static var _lock := Mutex.new()


## The mesh of maker [param maker]'s body in [param proportions] with [param numbers] of [param values] (each to a hundredth),
## made by [param make] the first time it is asked for.
static func once(maker: String, numbers: Array, values: Dictionary, proportions: Dictionary, make: Callable) -> ArrayMesh:
	var key: Array = [maker, proportions]
	for k: String in numbers:
		key.append(snappedf(float(values.get(k, 1.0)), 0.01))
	_lock.lock()
	var m: ArrayMesh = _made.get(key)
	_lock.unlock()
	if m != null:
		return m
	m = make.call()
	_lock.lock()
	_made[key] = m
	_lock.unlock()
	return m


## The triangles of points [param v], each with its normal [param n], its places [param uv] and [param uv2] and its color [param
## c].
static func of(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array, uv2: PackedVector2Array,
		c: PackedColorArray) -> ArrayMesh:
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m
