extends RefCounted
class_name Heaved

## Heaved - a rough thing's own surface stood up in its form, for one seen close: its faces cut small ([Rounded]'s cutting, so its
## curves come round and nothing opens) and every point moved out or in by noise as large as its texture's features, so a crag has
## a crag's outline and not a polygon's. Points in one place move together, along the middle of the ways its faces look there; an
## edge between two faces stays one, no longer straight.
##
## Slow (some hundred milliseconds): for workers. The same mesh and numbers have the same answer.
##
## Test: tests/geometry/heaved_unit.gd.

## About how many faces it may have.
const MOST := 5000
## Times an edge may be halved.
const TIMES := 5
## Faces turned less than this from each other (a cosine) are shaded as one.
const ONE := 0.62


## Mesh [param mesh] (one surface) heaved by up to [param by] m, its features [param size] m across. Itself where that is nothing.
static func mesh_of(mesh: ArrayMesh, by: float, size: float) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() != 1 or by <= 0.0 or size <= 0.0:
		return mesh
	var arrays := of(MadeOf.arrays(mesh, 0), by, size)
	var flags := mesh.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM_BASE << Mesh.ARRAY_FORMAT_CUSTOM_BASE
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
	return out


## Surface [param from]'s arrays so heaved, indexed.
static func of(from: Array, by: float, size: float) -> Array:
	var out := from
	var idx: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
	if idx.is_empty():
		idx = PackedInt32Array(range((from[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()))
	var area := 0.0
	var at: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
	for t in range(0, idx.size() - 2, 3):
		area += (at[idx[t + 1]] - at[idx[t]]).cross(at[idx[t + 2]] - at[idx[t]]).length() * 0.5
	var long := maxf(size * 0.6, sqrt(area / (0.3 * MOST)))
	for _time in TIMES:
		var cut := Rounded.Cut.new(out, idx, long * 0.05, long)
		if not cut.any or cut.index.size() > MOST * 6:
			break
		out = cut.arrays
		idx = cut.index
	out = out.duplicate()
	var v := (out[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var n := (out[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var place := Rounded.places(v)
	var ways := PackedVector3Array()
	var told := {}
	for i in v.size():
		while ways.size() <= place[i]:
			ways.append(Vector3.ZERO)
		# (each way its faces look counted once, however many of them look it)
		var k := Vector4i(place[i], roundi(n[i].x * 20.0), roundi(n[i].y * 20.0), roundi(n[i].z * 20.0))
		if not told.has(k):
			told[k] = true
			ways[place[i]] += n[i]
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	noise.fractal_octaves = 3
	noise.frequency = 1.0
	var wide := maxf(size, long * 1.2) * 3.0
	for i in v.size():
		v[i] += ways[place[i]].normalized() * noise.get_noise_3dv(v[i] / wide) * by
	_lit(v, n, idx, place)
	out[Mesh.ARRAY_VERTEX] = v
	out[Mesh.ARRAY_NORMAL] = n
	out[Mesh.ARRAY_INDEX] = idx
	return out


# Normals [param n] of points [param v] as their faces [param idx] now lie, those at one of [param place]s that were near enough
# one another shaded as one.
static func _lit(v: PackedVector3Array, n: PackedVector3Array, idx: PackedInt32Array, place: PackedInt32Array) -> void:
	var groups := {}
	var group := PackedInt32Array()
	group.resize(v.size())
	var firsts := PackedVector3Array()
	for i in v.size():
		var here: PackedInt32Array = groups.get(place[i], PackedInt32Array())
		var found := -1
		for g in here:
			if firsts[g].dot(n[i]) > ONE:
				found = g
				break
		if found < 0:
			found = firsts.size()
			firsts.append(n[i])
			here.append(found)
			groups[place[i]] = here
		group[i] = found
	var sums := PackedVector3Array()
	sums.resize(firsts.size())
	for t in range(0, idx.size() - 2, 3):
		var up := (v[idx[t + 2]] - v[idx[t]]).cross(v[idx[t + 1]] - v[idx[t]])
		for s in 3:
			sums[group[idx[t + s]]] += up
	for i in v.size():
		var sum := sums[group[i]]
		if sum.length() > 1e-20 and sum.dot(n[i]) > 0.0:
			n[i] = sum.normalized()
