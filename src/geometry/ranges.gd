class_name Ranges
extends RefCounted
## Ranges - the mountains along both edges of a strip of land ([Landform] `rims`): how high they stand at a place ([method at]),
## and their own close mesh ([method meshes]), in stretches each simplified by its error, so points are kept where they hold the
## shape and a stretch is drawn with as many as its size on the screen asks.
##
## Where the strip has walls (a [Ribbon]'s) the mountains grow into them (`grows`): their slopes bank up against the wall, as high
## as chance has it, and one taller than it settles onto its top and ends at its edge, so there is no cleft between them.
##
## A range is worked from where a place is along the strip, never by tile: a crest that wanders between its foot and the edge, a
## draw of heights along it with outliers (`wild`), spurs running down from it, and all of it bent over the land (`arch`).
## A worker's: its meshes take seconds.

## How far apart its points are across (cm), a stretch's rows, and how far apart those are along at the most, by how far off they
## are (cm). Past [constant FAR] every second point across is left out. What is drawn of a stretch is fewer by its size on the
## screen, each point facing as the whole of it does there.
const CELL := 1.9
const ROWS := 96
const GAPS := [[3000.0, 3.0], [10000.0, 5.0], [INF, 7.0]]
const FAR := 10000.0
## Its back, from its highest edge out to the wall it stands against ([method _back]): how many points, and how near the land's
## edge it ends (cm: within the wall's own thickness) where it only goes down behind.
const BACK := 9
const FOOT_IN := 0.5
## How far apart its smallest gullies are (cm).
const GULLY := 11.0
## The highest a peak stands, in heights of the range.
const MOST := 3.4

var row := {}
var half := 0.0
var _along: FastNoiseLite
var _spurs: FastNoiseLite
var _broken: FastNoiseLite


## The ranges [param rims] tells of on a strip [param wide] cm across, the mountains [param seed] draws.
static func of(rims: Dictionary, wide: float, seed: int) -> Ranges:
	var r := Ranges.new()
	r.row = rims
	r.half = wide * 0.5
	r._along = _noise(seed + 211, 2, FastNoiseLite.FRACTAL_FBM)
	r._spurs = _noise(seed + 223, 5, FastNoiseLite.FRACTAL_RIDGED)
	r._spurs.fractal_gain = lerpf(0.32, 0.56, float(rims["rough"]))
	r._spurs.fractal_weighted_strength = 0.5
	r._broken = _noise(seed + 227, 3, FastNoiseLite.FRACTAL_RIDGED)
	return r


static func _noise(seed: int, octaves: int, kind: FastNoiseLite.FractalType) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	n.frequency = 1.0
	n.fractal_type = kind
	n.fractal_octaves = octaves
	return n


## How high they stand at [param x], [param z] (cm), over the land's own height there: 0 past their foot.
func at(x: float, z: float) -> float:
	return _high(x, z, _along_at(z, x > 0.0)) if absf(x) > half - float(row["wide"]) else 0.0


## What is the same all across an edge at [param z]: its crest's way between foot and edge, and how high the range is there - a
## draw whose outliers stand far over the rest.
func _along_at(z: float, right: bool) -> Vector2:
	var side := 0.0 if right else 431.7
	var far := z / float(row["long"])
	var drawn := _along.get_noise_2d(far, side) * 2.4 + _along.get_noise_2d(z / float(row["size"]) * 0.45, side + 20.0) * 1.1
	return Vector2(clampf(0.68 + 0.5 * _along.get_noise_2d(far * 1.7, side + 60.0), 0.42, 0.92),
		minf(exp(drawn * float(row["wild"])), MOST))


func _high(x: float, z: float, told: Vector2) -> float:
	var wide: float = row["wide"]
	var u := 1.0 - (half - absf(x)) / wide
	if u <= 0.0:
		return 0.0
	u = minf(u, 1.0)
	var side := 0.0 if x > 0.0 else 431.7
	var size: float = row["size"]
	var crest := told.x
	var tall := told.y
	var t := u / crest if u < crest else 1.0 - 0.45 * (u - crest) / maxf(1.0 - crest, 0.05)
	var body := pow(t, 1.55)
	# spurs run down from the crest: longer across the range than along it, bent as they go
	var bend := _along.get_noise_2d(z / size * 0.8, u * 1.5 + side + 90.0) * 0.9
	# (a taller one is broader: a peak, never a needle)
	var spur := lerpf(_spurs.get_noise_2d(z / size + bend, u * wide / size * 0.5 + side),
		_spurs.get_noise_2d(z / size * 0.36 + bend * 0.5 + 7.0, u * wide / size * 0.3 + side), smoothstep(0.7, 2.2, tall)) * 0.5 \
			+ 0.5
	var fine := _broken.get_noise_2d(z / size * 5.0 + bend * 2.0, u * wide / size * 4.0 + side) * 0.5
	var high := float(row["height"]) * tall
	# gullies the size of what is built under it, cut deeper the higher it stands
	var split := absf(_broken.get_noise_2d(z / GULLY + bend * 3.0, u * wide / GULLY + side + 300.0))
	var cut := (0.22 - minf(split, 0.45)) * minf(high * body * 0.2, GULLY * 0.95) * float(row["rough"])
	return maxf(cut + high * body * (0.38 + 0.82 * spur) + minf(high * 0.16, size * 0.22) * float(row["rough"]) * fine
		* minf(t * 1.4, 1.0), 0.0)


## How far a point [param high] (cm) up one leans in over the land (cm): more the higher, so a tall one curls over.
func lean(high: float) -> float:
	var h: float = maxf(float(row["height"]), 1.0)
	return float(row["arch"]) * high * minf(high / (h * 2.0), 1.0)


## Their meshes on [param land], both edges', each stretch bent onto [param ribbon] where there is one.
func meshes(land: Landform, ribbon: Ribbon = null) -> Array[Mesh]:
	var out: Array[Mesh] = []
	var foot := land.ranges_from()
	if foot <= 0.0 or foot >= half:
		return out
	var zs := _rows_of(land)
	# (an even number of cells across, so a far stretch's points are every second of a near one's)
	var n := maxi(ceili((half - foot) / CELL * 0.5), 1) * 2 + 1
	for side: float in [-1.0, 1.0]:
		var from := 0
		while from < zs.size() - 1:
			var far := _is_far(zs, from)
			var to := from + 1
			while to < zs.size() - 1 and to - from < ROWS and _is_far(zs, to) == far:
				to += 1
			out.append(_stretch(land, ribbon, zs, from, to, foot, n, side, far))
			from = to
	return out


# Whether the rows from the [param j]th to the next are drawn with half the points across.
static func _is_far(zs: PackedFloat32Array, j: int) -> bool:
	return minf(absf(zs[j]), absf(zs[j + 1])) >= FAR


func _rows_of(land: Landform) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var lines := land.lines_along()
	for j in lines.size() - 1:
		var a := lines[j]
		var b := lines[j + 1]
		if b - a < 0.01:
			continue
		var each := 1
		for c: Array in GAPS:
			if minf(absf(a), absf(b)) < float(c[0]):
				each = ceili((b - a) / float(c[1]))
				break
		for k in each:
			out.append(lerpf(a, b, float(k) / float(each)))
	out.append(lines[lines.size() - 1])
	return out


# How much higher the rock stands against a wall [param cap] cm high at [param z] than the land's own [param high] there (cm):
# banked up against it, as high as chance has it, in long slopes.
func _banked(high: float, cap: float, z: float, side: float) -> float:
	var chance := clampf(_along.get_noise_2d(z / float(row["size"]) * 0.7, side * 37.0 + 150.0) * 1.4 + 0.45, 0.0, 1.0)
	return maxf(cap * float(row["grows"]) * chance * 1.1 - high, 0.0)


# How high the top of [param ribbon]'s wall is (cm), 0 where these grow into none.
func _cap(ribbon: Ribbon) -> float:
	return float(ribbon.spec["wall"]) + ribbon.rim_thick() * 0.6 \
		if ribbon != null and float(row["grows"]) > 0.0 and float(ribbon.spec["wall"]) > 0.0 else 0.0


# A range's back at [param z] on side [param side] (cm: how far out, how high), from its edge [param top] - the land there [param
# bed] high - to what it stands against. With no wall it goes down behind; one lower than its wall runs straight on into the metal
# and ends in it; one taller settles onto the wall's top and ends at its outer edge, and only the very tallest hang over it a
# little.
func _back(top: Vector2, bed: float, z: float, side: float, ribbon: Ribbon) -> PackedVector2Array:
	var out := PackedVector2Array()
	var cap := _cap(ribbon)
	var rim := ribbon.rim_thick() if ribbon != null else 0.0
	var foot := Vector2(half - FOOT_IN, minf(bed, top.y) - 1.0)
	var mid := top.lerp(foot, 0.5)
	if cap > 0.0 and top.y <= cap:
		# (within the metal from its inner face on, and never out of it again)
		foot = Vector2(half - rim * 0.4, top.y - 0.5)
		mid = Vector2(minf(top.x, half - rim), top.y).lerp(foot, 0.5)
	elif cap > 0.0:
		var most := clampf((top.y / cap - 1.7) / 1.3, 0.0, 1.0)
		foot = Vector2(half + rim * (0.3 + 0.5 * most), cap - 0.6 - cap * 0.16 * most)
		mid = Vector2(half - rim * (0.5 - 1.6 * most), cap + (top.y - cap) * 0.3 + rim * 0.5)
	var long := top.distance_to(mid) + mid.distance_to(foot)
	for i in BACK:
		var u := float(i + 1) / float(BACK)
		var p := top.lerp(mid, u).lerp(mid.lerp(foot, u), u)
		# broken as its face is, and whole where it meets what it stands against
		var rough := (_broken.get_noise_2d(z / GULLY * 0.7, u * long / GULLY * 0.7 + side * 7.0) * 0.8
			+ _broken.get_noise_2d(z / GULLY * 2.1, u * long / GULLY * 2.0 + side * 9.0) * 0.35)
		var k := minf(long * 0.1, GULLY * 0.6) * u * (1.0 - u) * 4.0 * float(row["rough"])
		# (against a wall only up and down, so none of it comes out through the metal)
		out.append(p + (Vector2(0.0, 1.0) if cap > 0.0 else Vector2(-0.7, 0.7)) * rough * k)
	return out


func _stretch(land: Landform, ribbon: Ribbon, zs: PackedFloat32Array, from: int, to: int, foot: float, fine: int,
	side: float, far: bool) -> Mesh:
	var m := to - from + 1
	var n := (fine - 1) / 2 + 1 if far else fine
	# (worked one row past each end and one column within its foot, so two stretches face alike where they meet)
	var wide := 1 + n + BACK
	var xs := PackedFloat32Array()
	for i in n + 1:
		xs.append(side * lerpf(foot, half, float(i - 1) / float(n - 1)))
	var cap := _cap(ribbon)
	var bank := minf(cap * 1.3, half - foot)
	var pts := PackedVector3Array()
	pts.resize(wide * (m + 2))
	for j in m + 2:
		var z := zs[clampi(from + j - 1, 0, zs.size() - 1)]
		var told := _along_at(z, side > 0.0)
		var bed := land.beds_at(xs, z)
		var last := _high(xs[n], z, told) * bed[n].y
		var banked := _banked(bed[n].x + last, cap, z, side) if cap > 0.0 else 0.0
		for i in n + 1:
			var high := _high(xs[i], z, told) * bed[i].y
			var near := smoothstep(half - bank, half, absf(xs[i]))
			pts[j * wide + i] = Vector3(xs[i] - side * lean(high), bed[i].x + high + banked * near * near, z) * 0.01
		var back := _back(Vector2(absf(pts[j * wide + n].x), pts[j * wide + n].y) * 100.0, bed[n].x, z, side, ribbon)
		for i in BACK:
			pts[j * wide + n + 1 + i] = Vector3(side * back[i].x, back[i].y, z) * 0.01
	var d := n + BACK
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	verts.resize(d * m)
	normals.resize(d * m)
	for j in m:
		for i in d:
			var k := (j + 1) * wide + i + 1
			verts[j * d + i] = pts[k]
			var v := (pts[k + wide] - pts[k - wide]).cross(pts[mini(k + 1, (j + 2) * wide - 1)] - pts[k - 1]) * side
			normals[j * d + i] = v.normalized() if v.length_squared() > 1e-16 else Vector3.UP
	if not far:
		# (its end against a far stretch lies on that one's edge)
		for e: int in [0, m - 1]:
			var past := from - 1 if e == 0 else to
			if past < 0 or past >= zs.size() - 1 or not _is_far(zs, past):
				continue
			for i in range(1, n - 1, 2):
				var k := e * d + i
				verts[k] = (verts[k - 1] + verts[k + 1]) * 0.5
				normals[k] = (normals[k - 1] + normals[k + 1]).normalized()
	var idx := PackedInt32Array()
	idx.resize((d - 1) * (m - 1) * 6)
	var w := 0
	for j in m - 1:
		for i in d - 1:
			var k := j * d + i
			for c: int in ([k, k + 1, k + d, k + 1, k + d + 1, k + d] if side > 0.0
					else [k, k + d, k + 1, k + 1, k + d, k + d + 1]):
				idx[w] = c
				w += 1
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = idx
	var flags := 0
	if ribbon != null:
		# (its normals as a surface holds them, each way: the same numbers as bending the mesh itself, with no waiting for it)
		arrays = MadeOf.as_held(ribbon.bent_arrays(MadeOf.as_held(arrays)))
		flags = Ribbon.BENT_FLAGS
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, null, "", flags)
	made.generate_lods(60.0, 25.0, [])
	return made.get_mesh()
