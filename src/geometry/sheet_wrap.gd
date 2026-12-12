extends Resource
class_name SheetWrap

## SheetWrap - a flat sheet (a label, the words printed on it) laid round a curved surface, as paper is wrapped on a jar: its
## middle where it was put, every point as far from it along the surface as it is on the flat, so what is on it keeps its size
## and turns away with the wall. Made by walking ([method on]): up and down the sheet's middle over the surface, then left and
## right from there, each step as long as the last and turned with the surface under it. Past the surface's edge, and over a
## corner sharper than a step can turn ([constant CREASE]), the sheet goes straight on, as card does.
##
## The sheet's space is the flat one's: x across and y up from its middle, z off it (meters). [method point] and [method turned]
## say where a point of it goes, [method bent] bends triangles drawn on the flat. Plain data, made on a worker and shared by
## every copy of its thing.
##
## Test: tests/geometry/sheet_wrap_unit.gd.

## Steps along the sheet's longer side, and the least a step is (meters).
const STEPS := 48
const STEP_LEAST := 0.0002
## A surface is curved where at least [constant CURVED_SHARE] of the sheet on it is turned from its middle past [constant
## TURNED] (a cosine, 2 degrees): a flat one whose rounded edge the sheet only touches is flat.
const TURNED := 0.99939
const CURVED_SHARE := 0.25
## The most one step may turn (a cosine, 45 degrees), and the most a flat piece of a bent mesh may (radians).
const CREASE := 0.7
const FACET := 0.12
## How square to the sheet the surface under its middle must face (a cosine).
const FACING := 0.5
## How much larger the surface is cast against than it is (a [TriangleMesh] welds points a tenth of a millimeter apart).
const RAY_SCALE := 100.0

## The sheet's size, a step along each side, and how many points each way (odd: one is the middle).
@export_storage var size := Vector2.ZERO
@export_storage var step := Vector2.ZERO
@export_storage var across := 0
@export_storage var up := 0
## Each point of it, row by row from its lower left: where it is, the way out of the surface there, and the way across it.
@export_storage var at := PackedVector3Array()
@export_storage var out := PackedVector3Array()
@export_storage var along := PackedVector3Array()
## The longest a flat piece of a mesh bent on it may be (meters).
@export_storage var fine := 0.0


## The surface a sheet is laid on: triangles to cast against, and the normals they are shaded by.
class Ground:
	extends RefCounted
	var _mesh := TriangleMesh.new()
	var _v := PackedVector3Array()
	var _n := PackedVector3Array()

	## [param v] every three points a triangle, [param n] their normals, facing out.
	func _init(v: PackedVector3Array, n: PackedVector3Array) -> void:
		_v = Transform3D(Basis.from_scale(Vector3.ONE * RAY_SCALE), Vector3.ZERO) * v
		_n = n
		_mesh.create_from_faces(_v)

	## The first of it from [param from] along [param dir] within [param reach] (meters): `[where, the way out]`, [] for none.
	func met(from: Vector3, dir: Vector3, reach: float) -> Array:
		var hit: Dictionary = _mesh.intersect_ray(from * RAY_SCALE, dir)
		if hit.is_empty():
			return []
		var p: Vector3 = hit["position"]
		if p.distance_to(from * RAY_SCALE) > reach * RAY_SCALE:
			return []
		var f := int(hit.get("face_index", -1)) * 3
		var nrm: Vector3 = hit["normal"]
		if f >= 0 and f + 2 < _n.size():
			var a := _v[f]
			var ab := _v[f + 1] - a
			var ac := _v[f + 2] - a
			var flat := ab.cross(ac)
			var area := flat.length_squared()
			if area > 1e-16:
				var wb := (p - a).cross(ac).dot(flat) / area
				var wc := ab.cross(p - a).dot(flat) / area
				var smooth := _n[f] * (1.0 - wb - wc) + _n[f + 1] * wb + _n[f + 2] * wc
				if smooth.length_squared() > 1e-8:
					nrm = smooth
		return [p / RAY_SCALE, nrm.normalized()]


## Where a sheet's middle (the origin, facing +z) rests on [param ground] within [param reach] (meters): `[where, the way out]`
## of what is behind it, or of what it is sunk in; [] where nothing there faces its way.
static func rest(ground: Ground, reach: float) -> Array:
	for from: Variant in [0.0001, minf(reach, 0.005)]:
		var hit := ground.met(Vector3(0.0, 0.0, float(from)), Vector3.FORWARD, reach + float(from))
		if not hit.is_empty() and (hit[1] as Vector3).z > FACING:
			return hit
	return []


## A sheet [param sheet] (meters) laid on [param ground] from where its middle rests ([method rest]'s [param middle]), standing
## [param off] it; null where the surface under it is flat.
static func on(ground: Ground, sheet: Vector2, middle: Array, off: float) -> SheetWrap:
	var w := SheetWrap.new()
	w.size = sheet
	var s := maxf(maxf(sheet.x, sheet.y) / float(STEPS), STEP_LEAST)
	var nx := maxi(ceili(sheet.x * 0.5 / s), 1)
	var ny := maxi(ceili(sheet.y * 0.5 / s), 1)
	w.step = Vector2(sheet.x * 0.5 / float(nx), sheet.y * 0.5 / float(ny))
	w.across = nx * 2 + 1
	w.up = ny * 2 + 1
	w.at.resize(w.across * w.up)
	w.out.resize(w.across * w.up)
	w.along.resize(w.across * w.up)
	var n0: Vector3 = middle[1]
	var x0 := (Vector3.RIGHT - n0 * n0.x).normalized()
	for side: int in [1, -1]:
		var spine := [middle[0], n0, x0]
		for j in ny + 1:
			if j > 0:
				spine = _stepped(ground, spine, (spine[1] as Vector3).cross(spine[2]) * float(side), w.step.y)
			if j == 0 and side < 0:
				continue
			for way: int in [1, -1]:
				var p := spine
				for i in nx + 1:
					if i > 0:
						p = _stepped(ground, p, (p[2] as Vector3) * float(way), w.step.x)
					var k := (ny + side * j) * w.across + nx + way * i
					w.at[k] = (p[0] as Vector3) + (p[1] as Vector3) * off
					w.out[k] = p[1]
					w.along[k] = p[2]
	var turned := 0
	for n in w.out:
		if n.dot(n0) < TURNED:
			turned += 1
	if float(turned) < float(w.out.size()) * CURVED_SHARE:
		return null
	w.fine = w._fineness()
	return w


## The walk from [param p] (`[where, the way out, the way across]`) a step [param far] along [param dir]: over the surface, or
## straight on where it has none.
static func _stepped(ground: Ground, p: Array, dir: Vector3, far: float) -> Array:
	var n: Vector3 = p[1]
	var to := (p[0] as Vector3) + dir * far
	var hit := ground.met(to + n * far, -n, far * 2.0)
	if hit.is_empty() or (hit[1] as Vector3).dot(n) < CREASE:
		return [to, n, p[2]]
	var m: Vector3 = hit[1]
	var x: Vector3 = p[2]
	return [hit[0], m, (x - m * m.dot(x)).normalized()]


## How long a flat piece may be before it turns past [constant FACET] where the sheet is bent most, no less than a step.
func _fineness() -> float:
	var most := 0.0
	for j in up:
		for i in across:
			var k := j * across + i
			if i > 0:
				most = maxf(most, out[k].angle_to(out[k - 1]) / step.x)
			if j > 0:
				most = maxf(most, out[k].angle_to(out[k - across]) / step.y)
	return maxf(FACET / maxf(most, 1e-6), maxf(step.x, step.y))


## Where point [param p] of the flat sheet goes: [member at] between its four nearest points, its z off the surface there.
func point(p: Vector3) -> Vector3:
	var c := _cell(p)
	return _between(at, c) + _between(out, c).normalized() * p.z


## The frame the sheet has at point [param p] of the flat one: x across it, y up it, z out of the surface.
func turned(p: Vector3) -> Basis:
	var c := _cell(p)
	var z := _between(out, c).normalized()
	var x := _between(along, c)
	x = (x - z * z.dot(x)).normalized()
	return Basis(x, z.cross(x), z)


## The grid square [param p] is in and how far through it (x and y), as `[first point, x share, y share]`.
func _cell(p: Vector3) -> Array:
	var x := clampf((p.x + size.x * 0.5) / step.x, 0.0, float(across - 1))
	var y := clampf((p.y + size.y * 0.5) / step.y, 0.0, float(up - 1))
	var i := mini(int(x), across - 2)
	var j := mini(int(y), up - 2)
	return [j * across + i, x - float(i), y - float(j)]


func _between(a: PackedVector3Array, c: Array) -> Vector3:
	var k: int = c[0]
	var u: float = c[1]
	return a[k].lerp(a[k + 1], u).lerp(a[k + across].lerp(a[k + across + 1], u), c[2])


## Triangles drawn on the flat sheet, bent on it: [param v] every three points one, [param n] their normals, [param uv] their
## UVs, each cut to [member fine] first so it can bend. A mesh surface's arrays, its tangents across the sheet.
func bent(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array) -> Array:
	var cut := _cut(v, n, uv)
	v = cut[0]
	n = cut[1]
	var tangents := PackedFloat32Array()
	tangents.resize(v.size() * 4)
	var seen := {}     # a flat point -> [where its foot goes, its frame]: every corner is shared by a few triangles
	for i in v.size():
		var flat := Vector2(v[i].x, v[i].y)
		var got: Variant = seen.get(flat)
		if got == null:
			got = [point(Vector3(flat.x, flat.y, 0.0)), turned(v[i])]
			seen[flat] = got
		var b: Basis = (got as Array)[1]
		v[i] = ((got as Array)[0] as Vector3) + b.z * v[i].z
		n[i] = b * n[i]
		tangents[i * 4] = b.x.x
		tangents[i * 4 + 1] = b.x.y
		tangents[i * 4 + 2] = b.x.z
		tangents[i * 4 + 3] = 1.0
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_NORMAL] = n
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = cut[2]
	return arrays


## Triangles cut until no edge is longer than [member fine]: an edge too long is cut in half whichever triangle has it, so two
## that share one never come apart. Each keeps the way it is wound.
func _cut(v: PackedVector3Array, n: PackedVector3Array, uv: PackedVector2Array) -> Array:
	for pass_n in 12:
		var longest := 0
		var v2 := PackedVector3Array()
		var n2 := PackedVector3Array()
		var t2 := PackedVector2Array()
		for t in range(0, v.size() - 2, 3):
			var long: Array[int] = []
			for e in 3:
				if v[t + e].distance_to(v[t + (e + 1) % 3]) > fine:
					long.append(e)
			# corners 0 1 2, and the middle of the edge leaving each 3 4 5, turned so the cut ones come first
			var first := 0
			if long.size() == 1:
				first = long[0]
			elif long.size() == 2:
				first = long[0] if long[1] == long[0] + 1 else long[1]
			var c: Array[int] = [t + first, t + (first + 1) % 3, t + (first + 2) % 3]
			var ps: Array[Vector3] = [v[c[0]], v[c[1]], v[c[2]]]
			var ns: Array[Vector3] = [n[c[0]], n[c[1]], n[c[2]]]
			var ts: Array[Vector2] = [uv[c[0]], uv[c[1]], uv[c[2]]]
			for e in 3:
				var f := (e + 1) % 3
				ps.append((ps[e] + ps[f]) * 0.5)
				ns.append((ns[e] + ns[f]).normalized())
				ts.append((ts[e] + ts[f]) * 0.5)
			longest = maxi(longest, long.size())
			for k: int in CUTS[long.size()]:
				v2.append(ps[k])
				n2.append(ns[k])
				t2.append(ts[k])
		v = v2
		n = n2
		uv = t2
		if longest == 0:
			break
	return [v, n, uv]


## A triangle's pieces by how many of its edges are cut, its corners 0 1 2 and the middles of the edges leaving them 3 4 5.
const CUTS := [[0, 1, 2], [0, 3, 2, 3, 1, 2], [0, 3, 2, 3, 4, 2, 3, 1, 4], [0, 3, 5, 3, 1, 4, 5, 4, 2, 3, 4, 5]]
