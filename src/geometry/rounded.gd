extends RefCounted
class_name Rounded

## Rounded - a mesh cut finer where it is curved, for a thing seen close: a ball of 32 sides has as many more as its outline needs
## to be round there, a flat wall is let be. What it curves by is its own normals (Vlachos' curved triangles): an edge between two
## faces shaded as one bows out as its normals turn, and one where two shaded apart meet - a cylinder's rim - bows along the line
## they meet on. So a form cut flat-sided on purpose stays so, and nobody writes how fine a thing is to be.
##
## EACH EDGE IS CUT OR NOT BY ITSELF, by how far its middle bows ([param by] m or more), and is the same edge to every face on it,
## so no gap opens between two. A point put in has its normal, colors and places between its ends'.
##
## Slow (a few tens of milliseconds for a thousand faces): for workers. A mesh of more than [constant FINE] triangles is fine as
## it is.
##
## Test: tests/geometry/rounded_unit.gd.

const FINE := 12000
## Times an edge may be halved.
const TIMES := 3
## Two normals nearer than this are one surface's.
const ONE := 0.995
## A line two surfaces meet on that leaves an edge's own way by more than this (its cosine) turns a corner there, and is straight.
const ALONG := 0.6
## Points nearer than this share of the thing are one.
const SAME := 2e-5


## The triangles of surface [param arrays] ([method Mesh.surface_get_arrays]; indexed or not), its edges that bow [param by] (m)
## or more cut: the same arrays, longer. [param arrays] itself where none does.
static func of(arrays: Array, by: float) -> Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if not arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array or v.size() < 3 or by <= 0.0:
		return arrays
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array \
		and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty() else PackedInt32Array(range(v.size()))
	if idx.size() > FINE * 3:
		return arrays
	var out := arrays
	for _time in TIMES:
		var cut := Cut.new(out, idx, by)
		if not cut.any:
			break
		out = cut.arrays
		idx = cut.index
	return out


## Mesh [param mesh] of one surface so cut, itself where nothing bows.
static func mesh_of(mesh: ArrayMesh, by: float) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() != 1:
		return mesh
	var was := MadeOf.arrays(mesh, 0)
	var now := of(was, by)
	if is_same(now, was):
		return mesh
	var flags := mesh.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM_BASE << Mesh.ARRAY_FORMAT_CUSTOM_BASE
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, now, [], {}, flags)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, now, flags])
	return out


## Which place each of points [param v] is in, those as good as in one the same.
static func places(v: PackedVector3Array) -> PackedInt32Array:
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var step := maxf(box.get_longest_axis_size() * SAME, 1e-9)
	var seen := {}
	var out := PackedInt32Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = seen.get_or_add(Vector3i(((v[i] - box.position) / step).round()), seen.size())
	return out


## An edge between two places: the normals at its ends on the first face found on it, and on the one most unlike it.
class Edge:
	var a: Vector3
	var b: Vector3
	var na: Vector3
	var nb: Vector3
	var ma: Vector3
	var mb: Vector3
	var apart := false
	var mid: Vector3
	var cut := false

	func meet(at_a: Vector3, at_b: Vector3) -> void:
		if absf(na.dot(at_a)) < ONE or absf(nb.dot(at_b)) < ONE:
			apart = true
			ma = at_a
			mb = at_b

	func work(by: float, long: float) -> void:
		var e := b - a
		# (as far as the arc between them bows, which the curve through its ends' normals falls short of the more it turns)
		var c := _half(na.dot(nb))
		var bow := (na * e.dot(na) - nb * e.dot(nb)) * -0.25 / ((1.0 + c) * c)
		if apart:
			var way := e.normalized()
			var ta := _line(na, ma, way)
			var tb := _line(nb, mb, way)
			bow = (ta - tb) * e.length() * 0.25 / (1.0 + _half(ta.dot(tb)))
		cut = bow.length() >= by or e.length() > long
		mid = (a + b) * 0.5 + bow

	# The cosine of half the angle whose own is [param c].
	static func _half(c: float) -> float:
		return maxf(sqrt(maxf(0.5 + c * 0.5, 0.0)), 0.5)

	static func _line(n: Vector3, m: Vector3, way: Vector3) -> Vector3:
		var t := n.cross(m)
		if t.length() < 0.05:
			return way
		t = t.normalized()
		var along := t.dot(way)
		return t * signf(along) if absf(along) > ALONG else way


## Every edge that bows halved, once.
class Cut:
	var any := false
	var arrays: Array
	var index := PackedInt32Array()
	var _new := {}          # Vector2i(two points of it, the lesser first) -> the point put between them

	func _init(from: Array, idx: PackedInt32Array, by: float, long := INF) -> void:
		var v: PackedVector3Array = from[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		var place := Rounded.places(v)
		var edges := {}
		var of: Array[Edge] = []
		of.resize(idx.size())
		for t in range(0, idx.size() - 2, 3):
			for s in 3:
				var i := idx[t + s]
				var j := idx[t + (s + 1) % 3]
				if place[i] > place[j]:
					var sw := i
					i = j
					j = sw
				var k := Vector2i(place[i], place[j])
				var e: Edge = edges.get(k)
				if e == null:
					e = Edge.new()
					e.a = v[i]
					e.b = v[j]
					e.na = n[i]
					e.nb = n[j]
					edges[k] = e
				else:
					e.meet(n[i], n[j])
				of[t + s] = e
		for e: Edge in edges.values():
			e.work(by, long)
			any = any or e.cut
		if not any:
			return
		var many := v.size()
		arrays = from.duplicate()
		var pairs := PackedInt32Array()
		var mids := PackedVector3Array()
		for t in range(0, idx.size() - 2, 3):
			var c: Array[int] = [idx[t], idx[t + 1], idx[t + 2]]
			var m: Array[int] = [-1, -1, -1]
			var cuts := 0
			for s in 3:
				var e := of[t + s]
				if not e.cut:
					continue
				cuts += 1
				var k := Vector2i(mini(c[s], c[(s + 1) % 3]), maxi(c[s], c[(s + 1) % 3]))
				if not _new.has(k):
					_new[k] = many + mids.size()
					mids.append(e.mid)
					pairs.append(k.x)
					pairs.append(k.y)
				m[s] = _new[k]
			_faces(c, m, cuts)
		for a in Mesh.ARRAY_MAX:
			if a != Mesh.ARRAY_INDEX and arrays[a] != null:
				arrays[a] = _between(arrays[a], many, pairs)
		var now: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in mids.size():
			now[many + i] = mids[i]
		arrays[Mesh.ARRAY_VERTEX] = now
		arrays[Mesh.ARRAY_INDEX] = index

	func _faces(c: Array[int], m: Array[int], cuts: int) -> void:
		if cuts == 0:
			index.append_array(PackedInt32Array(c))
		elif cuts == 3:
			index.append_array(PackedInt32Array([c[0], m[0], m[2], m[0], c[1], m[1], m[2], m[1], c[2], m[0], m[1], m[2]]))
		elif cuts == 1:
			var s := 0 if m[0] >= 0 else (1 if m[1] >= 0 else 2)
			index.append_array(PackedInt32Array([c[s], m[s], c[(s + 2) % 3], m[s], c[(s + 1) % 3], c[(s + 2) % 3]]))
		else:
			# (the corner between the two that are cut, and what is left as two)
			var s := 1 if m[2] < 0 else (2 if m[0] < 0 else 0)
			var back := m[(s + 2) % 3]
			var on := m[s]
			index.append_array(PackedInt32Array([c[s], on, back, on, c[(s + 1) % 3], back, back, c[(s + 1) % 3], c[(s + 2) % 3]]))

	# (a copy: packed arrays held in an Array are shared, and the caller's own would grow)
	static func _between(was: Variant, many: int, pairs: PackedInt32Array) -> Variant:
		var n := pairs.size() / 2
		if was is PackedVector3Array:
			var out := (was as PackedVector3Array).duplicate()
			out.resize(many + n)
			for i in n:
				var mid := out[pairs[i * 2]] + out[pairs[i * 2 + 1]]
				out[many + i] = mid.normalized() if mid.length() > 1e-6 else out[pairs[i * 2]]
			return out
		if was is PackedVector2Array:
			var out := (was as PackedVector2Array).duplicate()
			out.resize(many + n)
			for i in n:
				out[many + i] = (out[pairs[i * 2]] + out[pairs[i * 2 + 1]]) * 0.5
			return out
		if was is PackedColorArray:
			var out := (was as PackedColorArray).duplicate()
			out.resize(many + n)
			for i in n:
				out[many + i] = out[pairs[i * 2]].lerp(out[pairs[i * 2 + 1]], 0.5)
			return out
		if was is PackedFloat32Array:
			var out := (was as PackedFloat32Array).duplicate()
			var wide := out.size() / many
			out.resize((many + n) * wide)
			for i in n:
				for k in wide:
					out[(many + i) * wide + k] = (out[pairs[i * 2] * wide + k] + out[pairs[i * 2 + 1] * wide + k]) * 0.5
			return out
		return was
