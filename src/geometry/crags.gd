class_name Crags
extends RefCounted
## Crags - a wide land's steep ground meshed as finely as it is broken: its grid is far too coarse for a cliff, so each of the
## grid's cells that is steep and near enough ([method of]) is taken out of the land's own mesh ([method Landform.mesh]) and stood
## here in many ([method meshes]): the land's true shape there ([method Landform.shaped]), split into buttresses, gullies and
## ledges the way rock weathers, in stretches each simplified by its error.
##
## Where a cell meets one of the land's own the two lie on one line: how far a point leaves the grid is how steep the grid is at
## the cell's corners, and nothing at a corner any cell of the land's own shares.
##
##   var crags := Crags.of(land, courses)      # null where no ground is steep
##   node.mesh = land.mesh(1, crags)
##   crags.meshes(land)                         # a worker's: it takes seconds
##
## FAR OFF, GREAT MOUNTAINS (a land whose `beyond` is `massifs`) are meshed finer too, for the line they draw on the sky: every
## cell of theirs that climbs, its points as far apart as [constant FAR_CELL] of how far off they are, the land's shape alone.
##
## How many points they have in all is the land's `crags` too: a share of the most there may be.
##
## Test: tests/geometry/crags_unit.gd.

## How steep a cell is to be one (its rise over its run), and how steep its corner where it has left the grid altogether.
const STEEP := 0.62
const WHOLE := 1.0
## How far apart its points are near the middle of the world (cm), and how much further by how far off they are.
const CELL := 1.5
const FARTHER := 0.0011
## How long an edge may be beside how far apart its points are laid, before it is split (a sheer face is far longer than it is
## wide), how many times over, and how far out from the middle (cm).
const LONG := 3.0
const SPLITS := 3
const SPLIT_OUT := 1500.0
## How far out from the middle it is meshed (cm), and the most points in all: past them they are set farther apart.
const REACH := 2600.0
const MOST := 700000
## Past [constant REACH]: how steep a cell of a great mountain is to be one and to have left the grid, how far apart its points
## are (a share of how far off they are), and the most in all.
const FAR_STEEP := Vector2(0.16, 0.26)
const FAR_CELL := 0.0045
const FAR_MOST := 420000
## How many of the grid's cells a stretch is wide.
const STRETCH := 10
## How far its buttresses stand out, its gullies cut in, its ledges and its last roughness (cm), where it is as high as [constant
## TALL], and how far apart each is.
const BUTTRESS := Vector2(5.2, 36.0)
const GULLY := Vector2(4.6, 11.5)
const LEDGE := Vector2(1.5, 5.2)
const ROUGH := Vector2(1.5, 4.2)
const TALL := 24.0

var _shape: Landform.Shaped
var _steep := PackedByteArray()        # by the land's cells
var _leaves := PackedFloat32Array()    # by its points: how far it has left the grid there (0 to 1)
var _tall := PackedFloat32Array()      # ...and how high the steep ground round it stands (0 to 1)
var _across := PackedInt32Array()      # how many of its own to each of the land's cells across, and along
var _along := PackedInt32Array()
var _wide := 1.0                       # how much farther apart its points are, for the most there may be
var _big: FastNoiseLite
var _split: FastNoiseLite
var _fine: FastNoiseLite


## The crags of [param land], drawn along [param courses]; null where it has none, or is no wide land.
static func of(land: Landform, courses: Array[Courses.Line]) -> Crags:
	if land == null or land.strip or land.wind <= 0.0:
		return null
	var c := Crags.new()
	c._shape = land.shaped(courses)
	var n := land.grid
	c._steep.resize(n * n)
	c._leaves.resize(n * n)
	c._tall.resize(n * n)
	var lines := land.lines_along()
	var h := land.whole()
	var any := false
	var great := String(DataPath.record(land.spec.get("beyond")).get("shape", "")) == "massifs"
	for j in n - 1:
		for i in n - 1:
			var run := Vector2(lines[i + 1] - lines[i], lines[j + 1] - lines[j])
			var far := maxf(absf(lines[i]), absf(lines[j])) > REACH
			if far and not great or land.torn_at(lines[i], lines[j]) != null \
					or land.torn_at(lines[i + 1], lines[j + 1]) != null or land.torn_at(lines[i + 1], lines[j]) != null \
					or land.torn_at(lines[i], lines[j + 1]) != null:
				continue
			var k := j * n + i
			var rise := maxf(maxf(absf(h[k + 1] - h[k]), absf(h[k + n + 1] - h[k + n])) / run.x,
				maxf(absf(h[k + n] - h[k]), absf(h[k + n + 1] - h[k + 1])) / run.y)
			if rise < (FAR_STEEP.x if far else STEEP):
				continue
			any = true
			var tall := clampf((maxf(maxf(h[k], h[k + 1]), maxf(h[k + n], h[k + n + 1]))
				- minf(minf(h[k], h[k + 1]), minf(h[k + n], h[k + n + 1]))) / TALL, 0.0, 1.0)
			for q: int in [k, k + 1, k + n, k + n + 1]:
				c._leaves[q] = maxf(c._leaves[q], smoothstep(FAR_STEEP.x, FAR_STEEP.y, rise) if far
					else smoothstep(STEEP * 0.8, WHOLE, rise))
				c._tall[q] = maxf(c._tall[q], tall)
	if not any:
		return null
	# (every cell round a corner that leaves the grid is one, and a corner one of the land's own cells has lies on it)
	for j in range(1, n - 2):
		for i in range(1, n - 2):
			var k := j * n + i
			if c._leaves[k] + c._leaves[k + 1] + c._leaves[k + n] + c._leaves[k + n + 1] > 0.0 \
					and land.torn_at(lines[i], lines[j]) == null and land.torn_at(lines[i + 1], lines[j + 1]) == null \
					and land.torn_at(lines[i + 1], lines[j]) == null and land.torn_at(lines[i], lines[j + 1]) == null:
				c._steep[k] = 1
	for j in range(1, n - 1):
		for i in range(1, n - 1):
			var k := j * n + i
			if c._steep[k] + c._steep[k - 1] + c._steep[k - n] + c._steep[k - n - 1] < 4:
				c._leaves[k] = 0.0
	c._spaced(lines, float(land.spec.get("crags", 1.0)))
	var seed := int(land.drawn_by.x)
	c._big = Ranges._noise(seed + 311, 3, FastNoiseLite.FRACTAL_FBM)
	c._split = Ranges._noise(seed + 313, 3, FastNoiseLite.FRACTAL_RIDGED)
	c._fine = Ranges._noise(seed + 317, 2, FastNoiseLite.FRACTAL_FBM)
	return c


## Whether the land's cell [param i] across and [param j] along, of [param grid] points a side, is one of these.
func has(i: int, j: int, grid: int) -> bool:
	return _steep[j * grid + i] != 0


# How many points go across each of the land's cells, so that all of them are no more than share [param fine] of the most.
func _spaced(lines: PackedFloat32Array, fine := 1.0) -> void:
	var n := lines.size()
	var wide := 1.0
	var far := 1.0
	for _try in 8:
		_across.resize(n)
		for i in n - 1:
			var mid := absf(lines[i] + lines[i + 1]) * 0.5
			var apart := CELL * wide * (1.0 + mid * FARTHER) if mid <= REACH else mid * FAR_CELL * far
			_across[i] = clampi(roundi((lines[i + 1] - lines[i]) / apart), 1, 16)
		_along = _across
		var many := 0
		var off := 0
		for j in n - 1:
			for i in n - 1:
				if _steep[j * n + i] != 0:
					if maxf(absf(lines[i]), absf(lines[j])) > REACH:
						off += _across[i] * _along[j]
					else:
						many += _across[i] * _along[j]
		_wide = wide
		if many <= MOST * fine and off <= FAR_MOST * fine:
			return
		wide *= maxf(sqrt(float(many) / (MOST * fine)) * 1.05, 1.0)
		far *= maxf(sqrt(float(off) / (FAR_MOST * fine)) * 1.05, 1.0)


## Their meshes on [param land] (meters), a stretch each, worked side by side on threads of its own.
func meshes(land: Landform) -> Array[Mesh]:
	var todo: Array[Vector2i] = []
	var n := land.grid
	for j in range(0, n - 1, STRETCH):
		for i in range(0, n - 1, STRETCH):
			var some := false
			for b in range(j, mini(j + STRETCH, n - 1)):
				for a in range(i, mini(i + STRETCH, n - 1)):
					some = some or _steep[b * n + a] != 0
			if some:
				todo.append(Vector2i(i, j))
	var threads: Array[Thread] = []
	# (a show being played beside it keeps two more of the processor's cores)
	var alone := OS.has_feature("movie") or DisplayServer.get_name() == "headless"
	var many := clampi(OS.get_processor_count() - (1 if alone else 3), 1, 5)
	for t in many:
		var thread := Thread.new()
		thread.start(_every.bind(land, todo, t, many))
		threads.append(thread)
	var out: Array[Mesh] = []
	for thread in threads:
		# (handed to the renderer here, one at a time: not every renderer takes them from many threads at once)
		for m: ImporterMesh in thread.wait_to_finish() as Array:
			if m != null:
				out.append(m.get_mesh())
	return out


func _every(land: Landform, todo: Array[Vector2i], from: int, by: int) -> Array:
	var out: Array = []
	for k in range(from, todo.size(), by):
		out.append(_stretch(land, todo[k]))
	return out


func _stretch(land: Landform, at: Vector2i) -> ImporterMesh:
	var n := land.grid
	var lines := land.lines_along()
	# where each line of its own lies: which of the land's cells, and how far over it; one past each end, for how it faces there
	var us := _cut(at.x, mini(at.x + STRETCH, n - 1), _across, n)
	var vs := _cut(at.y, mini(at.y + STRETCH, n - 1), _along, n)
	var wide := us.size()
	var pts := PackedVector3Array()
	pts.resize(wide * vs.size())
	var wanted := PackedByteArray()
	wanted.resize(pts.size())
	for j in range(1, vs.size() - 2):
		for i in range(1, wide - 2):
			if _steep[int(vs[j].x) * n + int(us[i].x)] != 0:
				for b in range(j - 1, j + 3):
					for a in range(i - 1, i + 3):
						wanted[b * wide + a] = 1
	for j in vs.size():
		for i in wide:
			if wanted[j * wide + i] != 0:
				pts[j * wide + i] = _point(land, lines, us[i], vs[j])
	var index := PackedInt32Array()
	var mine := PackedInt32Array()
	mine.resize(pts.size())
	mine.fill(-1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var over := PackedVector2Array()
	for j in range(1, vs.size() - 2):
		for i in range(1, wide - 2):
			if _steep[int(vs[j].x) * n + int(us[i].x)] == 0:
				continue
			var k := j * wide + i
			for q: int in [k, k + 1, k + wide, k + 1, k + wide + 1, k + wide]:
				if mine[q] < 0:
					mine[q] = verts.size()
					verts.append(pts[q] * 0.01)
					var u := us[q % wide]
					var v := vs[q / wide]
					over.append(Vector2(u.x + u.y, v.x + v.y))
					normals.append((pts[q + wide] - pts[q - wide]).cross(pts[q + 1] - pts[q - 1]).normalized())
				index.append(mine[q])
	if index.is_empty():
		return null
	for _n in SPLITS:
		index = _split_long(land, lines, over, verts, normals, index)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = index
	var made := ImporterMesh.new()
	made.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	made.generate_lods(60.0, 25.0, [])
	return made


# [param index] with each of its edges longer than it may be split at its middle, the new points on the rock themselves and
# appended to [param over] (where each lies among the land's lines), [param verts] and [param normals]. Whether an edge is split
# is its own matter, so two faces that share one agree, in one stretch or two.
func _split_long(land: Landform, lines: PackedFloat32Array, over: PackedVector2Array, verts: PackedVector3Array,
		normals: PackedVector3Array, index: PackedInt32Array) -> PackedInt32Array:
	var halves := {}
	var out := PackedInt32Array()
	for f in range(0, index.size(), 3):
		var mids := Vector3i(-1, -1, -1)
		for s in 3:
			var a := index[f + s]
			var b := index[f + (s + 1) % 3]
			var away := maxf(absf(verts[a].x + verts[b].x), absf(verts[a].z + verts[b].z)) * 50.0
			if away > SPLIT_OUT or verts[a].distance_to(verts[b]) * 100.0 <= CELL * LONG * _wide * (1.0 + away * FARTHER):
				continue
			var key := Vector2i(mini(a, b), maxi(a, b))
			if not halves.has(key):
				var mid := (over[a] + over[b]) * 0.5
				halves[key] = verts.size()
				const E := 0.02
				var p := _on(land, lines, mid)
				var x := _on(land, lines, mid + Vector2(E, 0.0)) - p
				var z := _on(land, lines, mid + Vector2(0.0, E)) - p
				over.append(mid)
				verts.append(p * 0.01)
				normals.append(z.cross(x).normalized())
			mids[s] = halves[key]
		var i := index[f]
		var j := index[f + 1]
		var k := index[f + 2]
		# turned so that its first edge is split, and where two are, its first two
		var many := int(mids.x >= 0) + int(mids.y >= 0) + int(mids.z >= 0)
		for _t in 2:
			if many == 1 and mids.x < 0 or many == 2 and mids.z >= 0:
				var first := i
				i = j
				j = k
				k = first
				mids = Vector3i(mids.y, mids.z, mids.x)
		match many:
			0:
				out.append_array(PackedInt32Array([i, j, k]))
			1:
				out.append_array(PackedInt32Array([i, mids.x, k, mids.x, j, k]))
			2:
				out.append_array(PackedInt32Array([mids.x, j, mids.y, i, mids.x, mids.y, i, mids.y, k]))
			_:
				out.append_array(PackedInt32Array([i, mids.x, mids.z, mids.x, j, mids.y, mids.z, mids.y, k, mids.x, mids.y,
					mids.z]))
	return out


# The point at [param at] among the land's lines.
func _on(land: Landform, lines: PackedFloat32Array, at: Vector2) -> Vector3:
	var last := float(land.grid - 2)
	var i := clampf(floorf(at.x), 0.0, last)
	var j := clampf(floorf(at.y), 0.0, last)
	return _point(land, lines, Vector2(i, at.x - i), Vector2(j, at.y - j))


# The lines from the land's line [param from] to its line [param to], each cell in as many as [param by] says: x the cell, y how
# far over it; with one more past each end.
static func _cut(from: int, to: int, by: PackedInt32Array, n: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var before := maxi(from - 1, 0)
	out.append(Vector2(before, 1.0 - 1.0 / float(maxi(by[before], 1))) if from > 0 else Vector2(0, 0))
	for c in range(from, to):
		for k in by[c]:
			out.append(Vector2(c, float(k) / float(by[c])))
	out.append(Vector2(to - 1, 1.0))
	var after := mini(to, n - 2)
	out.append(Vector2(after, 1.0 / float(maxi(by[after], 1))) if to < n - 1 else Vector2(to - 1, 1.0))
	return out


# The point over the land's cell [param u].x, [param v].x, as far over it as their y (cm).
func _point(land: Landform, lines: PackedFloat32Array, u: Vector2, v: Vector2) -> Vector3:
	var n := land.grid
	var i := int(u.x)
	var j := int(v.x)
	var k := j * n + i
	var x := lerpf(lines[i], lines[i + 1], u.y)
	var z := lerpf(lines[j], lines[j + 1], v.y)
	var h := land.whole()
	# on the very triangle the land's own mesh would have there
	var lies := h[k] + (h[k + 1] - h[k]) * u.y + (h[k + n] - h[k]) * v.y if u.y + v.y <= 1.0 \
		else h[k + n + 1] + (h[k + n] - h[k + n + 1]) * (1.0 - u.y) + (h[k + 1] - h[k + n + 1]) * (1.0 - v.y)
	var leaves := _over(_leaves, k, n, u.y, v.y)
	if leaves <= 0.0:
		return Vector3(x, lies, z)
	var p := Vector2(x, z)
	var own := _shape.at(p).x
	if maxf(absf(x), absf(z)) > REACH * 1.1:
		return Vector3(x, lerpf(lies, own, leaves), z)
	var e := 1.5
	var ax := _shape.at(p + Vector2(e, 0.0)).x - own
	var az := _shape.at(p + Vector2(0.0, e)).x - own
	var up := Vector3(-ax / e, 1.0, -az / e)
	var lean := Vector2(up.x, up.z).length()
	up = up.normalized()
	# (roads and bores are cut into the grid after it was drawn: there the ground is as the grid has it)
	var stands := lerpf(lies, own, leaves * (1.0 - smoothstep(6.0, 14.0, absf(own - lies)))
		if absf(own - lies) > 6.0 and lean < STEEP else leaves)
	var much := leaves * smoothstep(0.25, 1.1, lean) * lerpf(0.3, 1.0, _over(_tall, k, n, u.y, v.y))
	if much <= 0.0:
		return Vector3(x, stands, z)
	# split down its face, not along it: a gully is many times longer than it is wide
	var big := _big.get_noise_3d(x / BUTTRESS.y, stands / BUTTRESS.y * 0.35, z / BUTTRESS.y)
	var bend := big * 0.8
	var gully := _split.get_noise_3d(x / GULLY.y + bend, stands / GULLY.y * 0.22, z / GULLY.y - bend)
	var fine := _fine.get_noise_3d(x / ROUGH.y, stands / ROUGH.y, z / ROUGH.y)
	# beds of rock lying nearly level: a hard one stands out over a soft one, each its own depth
	var bed := (stands + big * 7.0 + (x * 0.06 + z * 0.04)) / LEDGE.y
	var step := bed - floorf(bed)
	var hard := _fine.get_noise_2d(floorf(bed) * 7.3, big * 1.5) * 0.5 + 0.5
	var ledge := (smoothstep(0.0, 0.18, step) - smoothstep(0.55, 1.0, step)) * hard
	var out := big * BUTTRESS.x * 1.6 + gully * GULLY.x + ledge * LEDGE.x + fine * ROUGH.x
	return Vector3(x, stands, z) + Vector3(up.x, up.y * 0.35, up.z) * out * much


static func _over(of: PackedFloat32Array, k: int, n: int, u: float, v: float) -> float:
	return lerpf(lerpf(of[k], of[k + 1], u), lerpf(of[k + n], of[k + n + 1], u), v)
