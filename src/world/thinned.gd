extends RefCounted
class_name Thinned

## Thinned - a mesh in fewer faces, for a thing seen small ([TieredProps]' `plain` drawing), made several ways and kept as the one
## that is LEAST TORN ([method torn]): how much of the thing, seen from its six sides, is open where it was closed, so that its
## inside or what is behind it shows. A thing with holes is seen to change however far off it is; one with corners cut is not.
##
## The ways: the engine's, which keeps a form's lines and loses small separate pieces whole (a cap's top, every plank of a deck
## but one); and a grid's ([method _by_grid]), all the points of a cell drawn as one, which closes what is closed and rounds what
## is fine. Where each is torn more than [constant TORN_MOST], the grid is tried with up to [constant MORE] times the faces asked.
##
## Slow (tens of milliseconds, a heavy thing's a second): for workers, its answer kept. The same mesh has the same answer.
##
## Test: tests/world/thinned_unit.gd.

## A drawing torn less than this is as good as whole.
const TORN_MOST := 0.08
const MORE := 2.0
## ...and one torn more than this, with those, is the engine's fewest, where they are no more than this many times too many.
const TORN_BADLY := 0.2
const FEWEST := 4.0
## How finely a side is looked at, and how much deeper what is seen there counts as open: a share of the thing that way, or of its
## longest side where it is thin that way (a wall made flat is no hole in it).
const PX := 32
const DEEP := 0.12
const DEEP_OF_LONGEST := 0.06
## More faces than asked for that are let be.
const OVER := 1.25
## How far what the engine left of a thing is let out to fill its box again.
const FILLED_MOST := 1.35
const CUSTOM := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT


## Mesh [param mesh] (one surface, its numbers in CUSTOM0) in about [param most] triangles, itself where it has no more.
static func of(mesh: ArrayMesh, most: int) -> ArrayMesh:
	if mesh.surface_get_array_len(0) <= most * 3 * OVER:
		return mesh
	var arrays := MadeOf.arrays(mesh, 0)
	var whole := corners(arrays)
	var sides := _sides(whole, whole)
	var deeps := _deeps(whole)
	var best: Array = []
	var least := INF
	for made: Array in _by_engine(arrays, most):
		var torn_by := _torn(sides, _sides(whole, corners(made)), deeps)
		if torn_by < least:
			least = torn_by
			best = made
	for many: float in [1.0, MORE]:
		if least <= TORN_MOST:
			break
		var made := _by_grid(arrays, whole, roundi(most * many))
		var torn_by := _torn(sides, _sides(whole, corners(made)), deeps) if not made.is_empty() else INF
		if torn_by < least:
			least = torn_by
			best = made
	if least > TORN_BADLY:
		var some := _by_engine(arrays, most, true)
		if not some.is_empty() and (some[0][Mesh.ARRAY_INDEX] as PackedInt32Array).size() <= most * 3 * FEWEST \
				and _torn(sides, _sides(whole, corners(some[0])), deeps) < least:
			best = some[0]
	if best.is_empty():
		return mesh
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, best, [], {}, CUSTOM)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, best, CUSTOM])
	return out


## How much of what is seen of triangles [param whole] from its six sides is open in [param thin] (corners, three a triangle).
static func torn(whole: PackedVector3Array, thin: PackedVector3Array) -> float:
	return _torn(_sides(whole, whole), _sides(whole, thin), _deeps(whole))


## The corners of surface [param arrays], three a triangle.
static func corners(arrays: Array) -> PackedVector3Array:
	var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	if not arrays[Mesh.ARRAY_INDEX] is PackedInt32Array:
		return v
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		return v
	var out := PackedVector3Array()
	out.resize(idx.size())
	for i in idx.size():
		out[i] = v[idx[i]]
	return out


# The engine's: the finest that is few enough, and the one before it where that is no more than MORE times too many; the fewest it
# makes alone where [param fewest].
static func _by_engine(from: Array, most: int, fewest := false) -> Array[Array]:
	var st := SurfaceTool.new()
	st.create_from_arrays(from)
	st.index()
	var arrays := st.commit_to_arrays()
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", CUSTOM)
	made.generate_lods(60.0, 25.0, [])
	var out: Array[Array] = []
	for k in made.get_surface_lod_count(0):
		var idx := made.get_surface_lod_indices(0, k)
		if idx.size() < 12:
			break
		if fewest:
			out.clear()
		if fewest or idx.size() <= most * 3 * MORE * OVER:
			var one := arrays.duplicate()
			one[Mesh.ARRAY_INDEX] = idx
			one[Mesh.ARRAY_VERTEX] = _filled_out(arrays[Mesh.ARRAY_VERTEX], idx)
			out.append(one)
		if idx.size() <= most * 3 * OVER and not fewest:
			break
	out.reverse()
	return out


# Points [param v] with those [param idx] still uses as large together as all of them were: a thing covered in small separate
# pieces (folds, scales, shingles) loses them whole as its faces are thinned, and what is left is what was under them. Only where
# it is smaller two ways at least, and by no more than [constant FILLED_MOST]: a lost pole or arm is no reason to swell the rest.
static func _filled_out(v: PackedVector3Array, idx: PackedInt32Array) -> PackedVector3Array:
	var was := AABB(v[0], Vector3.ZERO)
	for p in v:
		was = was.expand(p)
	var now := AABB(v[idx[0]], Vector3.ZERO)
	for i in idx:
		now = now.expand(v[i])
	var by := Vector3.ONE
	var less := 0
	for a in 3:
		if now.size[a] > 1e-6:
			by[a] = was.size[a] / now.size[a]
			less += int(by[a] > 1.04)
	if less < 2 or by[by.max_axis_index()] > FILLED_MOST:
		return v
	var out := PackedVector3Array()
	out.resize(v.size())
	for i in v.size():
		out[i] = was.position + (v[i] - now.position) * by
	return out


# The faces of surface [param from] (its corners [param v]) with the points of each cell of a grid as one, the grid as fine as
# leaves about [param most] of them. Empty where none does.
static func _by_grid(from: Array, v: PackedVector3Array, most: int) -> Array:
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	var area := 0.0
	for i in range(0, v.size() - 2, 3):
		area += (v[i + 1] - v[i]).cross(v[i + 2] - v[i]).length() * 0.5
	var cell := sqrt(area * 2.0 / float(most))
	if cell <= 0.0:
		return []
	var best: Grid = null
	var fine := 0.0
	var coarse := 0.0
	for _turn in 7:
		var got := Grid.new(v, box, cell)
		var n := got.faces.size()
		var by := sqrt(float(n) / most)
		if n > most * OVER:
			fine = cell
			cell = cell * clampf(by, 1.05, 2.0) if coarse == 0.0 else (coarse + cell) * 0.5
			continue
		if n > 0 and (best == null or n > best.faces.size()):
			best = got
		if n >= most * 0.85:
			break
		coarse = cell
		cell = cell * clampf(by, 0.5, 0.95) if fine == 0.0 else (fine + cell) * 0.5
	return best.drawn(from) if best != null else []


## The points of a mesh, three a triangle, by the cell of a grid each is in.
class Grid:
	var faces := PackedInt32Array()     # the triangles left, one of each that became the same
	var _at := PackedInt32Array()       # each corner's cell
	var _mid := PackedVector3Array()    # ...the middle of the points in each

	func _init(v: PackedVector3Array, box: AABB, cell: float) -> void:
		var by := Vector3.ZERO
		for a in 3:
			by[a] = maxf(ceilf(box.size[a] / cell), 1.0) / maxf(box.size[a], 1e-6)
		var ids := {}
		var many := PackedInt32Array()
		_at.resize(v.size())
		for i in v.size():
			var g := Vector3i(((v[i] - box.position) * by).floor())
			var id: int = ids.get(g, -1)
			if id < 0:
				id = _mid.size()
				ids[g] = id
				_mid.append(Vector3.ZERO)
				many.append(0)
			_at[i] = id
			_mid[id] += v[i]
			many[id] += 1
		for i in _mid.size():
			_mid[i] /= float(many[i])
		var seen := {}
		for t in v.size() / 3:
			var a := _at[t * 3]
			var b := _at[t * 3 + 1]
			var c := _at[t * 3 + 2]
			if a == b or b == c or a == c:
				continue
			# (turned so the least is first: the same face the other way round is its other side)
			var k := Vector3i(a, b, c) if a < b and a < c else Vector3i(b, c, a) if b < a and b < c else Vector3i(c, a, b)
			if not seen.has(k):
				seen[k] = true
				faces.append(t)

	## Those faces of surface [param from], each in its own color, lit as the points of its cell that face as it does are.
	func drawn(from: Array) -> Array:
		var idx: PackedInt32Array = from[Mesh.ARRAY_INDEX] if from[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array()
		var n: PackedVector3Array = from[Mesh.ARRAY_NORMAL]
		var own: PackedFloat32Array = from[Mesh.ARRAY_CUSTOM0]
		var uv: PackedVector2Array = from[Mesh.ARRAY_TEX_UV]
		var sums := {}
		for i in _at.size():
			var normal := n[idx[i] if not idx.is_empty() else i]
			var k := Vector2i(_at[i], _side(normal))
			sums[k] = (sums.get(k, Vector3.ZERO) as Vector3) + normal
		var verts := PackedVector3Array()
		var normals := PackedVector3Array()
		var owns := PackedFloat32Array()
		var uvs := PackedVector2Array()
		for t in faces:
			for i in [t * 3, t * 3 + 1, t * 3 + 2] as Array[int]:
				var j := idx[i] if not idx.is_empty() else i
				var k := Vector2i(_at[i], _side(n[j]))
				verts.append(_mid[_at[i]])
				normals.append((sums[k] as Vector3).normalized())
				uvs.append(uv[j])
				owns.append_array(own.slice(j * 4, j * 4 + 4))
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = verts
		out[Mesh.ARRAY_NORMAL] = normals
		out[Mesh.ARRAY_CUSTOM0] = owns
		out[Mesh.ARRAY_TEX_UV] = uvs
		return out

	static func _side(n: Vector3) -> int:
		var a := n.abs().max_axis_index()
		return a * 2 + int(n[a] > 0.0)


# How much deeper counts as open, along each of the sides of the box [param v] fill, as shares of it.
static func _deeps(v: PackedVector3Array) -> Vector3:
	var box := AABB(v[0], Vector3.ZERO)
	for p in v:
		box = box.expand(p)
	return (Vector3.ONE * DEEP_OF_LONGEST * box.get_longest_axis_size() / box.size.max(Vector3.ONE * 1e-6)).max(Vector3.ONE
		* DEEP)


static func _torn(whole: Array[PackedFloat32Array], thin: Array[PackedFloat32Array], deeps: Vector3) -> float:
	var seen := 0
	var open := 0
	for d in 6:
		for i in whole[d].size():
			if whole[d][i] < INF:
				seen += 1
				open += int(thin[d][i] > whole[d][i] + deeps[d / 2])
	return float(open) / maxf(float(seen), 1.0)


# How deep the nearest face turned to whoever looks is, in each of PX x PX places, from each of the six sides of the box
# [param whole] fill (shares of it; INF nothing).
static func _sides(whole: PackedVector3Array, t: PackedVector3Array) -> Array[PackedFloat32Array]:
	var box := AABB(whole[0], Vector3.ZERO)
	for p in whole:
		box = box.expand(p)
	var by := Vector3.ONE / box.size.max(Vector3.ONE * 1e-6)
	var out: Array[PackedFloat32Array] = []
	for d in 6:
		var one := PackedFloat32Array()
		one.resize(PX * PX)
		one.fill(INF)
		out.append(one)
	for i in range(0, t.size() - 2, 3):
		var a := (t[i] - box.position) * by
		var b := (t[i + 1] - box.position) * by
		var c := (t[i + 2] - box.position) * by
		var n := (c - a).cross(b - a)
		for x in 3:
			if absf(n[x]) > 1e-9:
				_face(out[x * 2 + int(n[x] > 0.0)], a, b, c, x, n)
	return out


static func _face(into: PackedFloat32Array, a: Vector3, b: Vector3, c: Vector3, x: int, n: Vector3) -> void:
	var u := (x + 1) % 3
	var w := (x + 2) % 3
	var lo := a.min(b).min(c) * PX
	var hi := a.max(b).max(c) * PX
	var over := (c[u] - a[u]) * (b[w] - a[w]) - (b[u] - a[u]) * (c[w] - a[w])
	if absf(over) < 1e-12:
		return
	for py in range(maxi(ceili(lo[w] - 0.5), 0), mini(floori(hi[w] - 0.5), PX - 1) + 1):
		for px in range(maxi(ceili(lo[u] - 0.5), 0), mini(floori(hi[u] - 0.5), PX - 1) + 1):
			var pu := (px + 0.5) / PX - a[u]
			var pw := (py + 0.5) / PX - a[w]
			var by_b := ((c[u] - a[u]) * pw - pu * (c[w] - a[w])) / over
			var by_c := (pu * (b[w] - a[w]) - (b[u] - a[u]) * pw) / over
			if by_b < -1e-4 or by_c < -1e-4 or by_b + by_c > 1.0001:
				continue
			var deep := a[x] + (b[x] - a[x]) * by_b + (c[x] - a[x]) * by_c
			deep = 1.0 - deep if n[x] > 0.0 else deep
			var k := py * PX + px
			if deep < into[k]:
				into[k] = deep
