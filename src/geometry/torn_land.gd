extends RefCounted
class_name TornLand

## TornLand - a place where a piece of the land has been lifted out of the ground, all its earth with it: the crater it left, its
## walls in shelves one could build a street on, and the piece itself, hanging over it - its turf, the earth and stone under it,
## the roots. [Landform] has some (`torn`), and is them where they are ([method level_at], [method top_at]): what stands in a
## crater stands on its shelves and its floor, what is laid `aboard` on the piece.
##
## The piece is cut to the crater's own outline, so one as wide as the crater (`piece` as `size`) would close it again.
##
## A place (cm) is asked by its angle round the middle and how far out it lies: the rim is ragged, and the shelves and the floor
## are as ragged as it is, so a shelf is as wide all the way round as the crater is there.
##
## Both are drawn by meshes of their own ([method hole], [method piece_top], [method piece_under]), round, never on the land's
## grid: a shelf's edge and its wall are sharp however wide the grid's cells are.
##
## A pure function of its numbers and the seed, with no tree: safe on a worker.
##
## Test: tests/geometry/torn_land_unit.gd.

## What one is told beside `at` ([x, z], cm: its middle): `[least, most, default, what]` each.
const FIELDS := {
	"size": [20.0, 6000.0, 700.0, "how far across the crater is at its rim (m)"],
	"deep": [5.0, 1500.0, 150.0, "how far its floor lies under the land round it (m)"],
	"floor": [0.1, 0.95, 0.55, "how much of the way across is its level floor: the rest is its walls"],
	"steps": [0.0, 14.0, 5.0,
		"how many shelves its walls go down in, each level and wide enough to build on, a sheer wall from one to the next, the last of them its floor (0: one slope from rim to floor). A shelf is `size` * (1 - `floor`) / 2 / `steps` wide and `deep` / `steps` under the one above"],
	"ragged": [0.0, 1.0, 0.35, "how uneven its rim is: 0 a circle, 1 torn"],
	"piece": [0.0, 5000.0, 240.0, "how far across the piece that was lifted out is (m; 0: none, the crater alone): as far as `size`, or it never came from there"],
	"up": [-200.0, 3000.0, 90.0, "how high its edge hangs over the land round the crater (m)"],
	"thick": [2.0, 2000.0, 150.0, "how far its earth hangs down under it at the most (m): keep it clear of the crater's floor"],
	"hill": [0.0, 400.0, 10.0, "how much higher its middle stands than its edge (m)"],
	"top": [0.0, 0.9, 0.6, "how much of it is level at the top"],
	"hang": [0.0, 1.0, 0.6, "how broken its underside is: 0 a smooth bowl, 1 all teeth and hanging lobes"],
	"roots": [0.0, 1.0, 0.5, "how many roots hang from it, a tangle out of the middle of its underside"],
	"twist": [0.0, 4.0, 0.9, "how many times round one another they wind as they go down"],
}
const COLORS := {"turf": "the grass along its edge", "earth": "the soil just under the grass",
	"stone": "the rock it is farther down, in layers", "root": "its roots"}
const OTHERWISE := {"turf": "#4c522b", "earth": "#2e2219", "stone": "#5d564c", "root": "#3a2c1e"}
const MOST := 4
## Its roots: how many are in the tangle and how many short ones round its edge where `roots` is 1, how much of the way out from
## its middle the tangle takes hold, and how far it hangs below the stone (a share of `thick`).
const TANGLE := 380.0
const FRINGE := 70.0
const GATHERS := 0.42
const ROOT_LONG := 0.6
## How far apart its turf's rings are at the most (cm).
const TURF := 4.0
## How many places round the rim its distance and height are kept at.
const ROUND := 720
## How much of a shelf's way in is the wall down to it, and how much the rim strays from a circle at the most.
const RISER := 0.07
const STRAYS := 0.24
## How far apart the points of its meshes are round the rim (cm), and the fewest and most of them.
const APART := 2.6
const FEWEST := 96
const FINEST := 1500
## How far past the rim the crater's mesh goes on under the land (cm), and how far under: no crack shows between the two.
const APRON := 6.0
const UNDER := 0.25
## Outside a crater, as [method shelf_at] counts.
const OUT := -1

var spec := {}
var middle := Vector2.ZERO
var thick := 0.0                       # how deep the piece is, its turf to its point (cm)
## How high the land round it is on the whole, which its floor and its piece are measured from (cm).
var base := 0.0
var _seed := 0
var _rim := PackedFloat32Array()       # how far out the rim is, round it (cm)
var _edge := PackedFloat32Array()      # ...the piece's
var _lies := PackedFloat32Array()      # how high the land is at the rim, round it (cm)


## Every number of [param raw] in its range, its default where it says none; its middle a place, its colors colors.
static func sanitize(raw: Dictionary) -> Dictionary:
	var out := {}
	for k: String in FIELDS:
		var f: Array = FIELDS[k]
		var v: Variant = raw.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	for k: String in COLORS:
		if raw.get(k) is String and Color.html_is_valid(String(raw[k])):
			out[k] = String(raw[k])
	var at: Variant = raw.get("at")
	out["at"] = at if at is Vector2 else Vector2(float(at[0]), float(at[1]))
	return out


## What is wrong with [param raw], a list of them as a land has it, a line each.
static func problems(raw: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not raw is Array or (raw as Array).size() > MOST:
		out.append("%s: a list, at most %d" % [at, MOST])
		return out
	for t: Variant in raw:
		var place: Variant = (t as Dictionary).get("at") if t is Dictionary else null
		if not (place is Vector2 or place is Array and (place as Array).size() == 2 and Schema.is_number(place[0])
				and Schema.is_number(place[1])):
			out.append("%s: each is {at: [x, z], size, deep, ...}" % at)
			continue
		for k: Variant in t:
			if k == "at":
				continue
			if COLORS.has(k):
				if not (t[k] is String and Color.html_is_valid(String(t[k]))):
					out.append("%s.%s: a color, \"#rrggbb\"" % [at, k])
			elif not (FIELDS.has(k) and Schema.is_number(t[k])):
				out.append("%s: \"%s\" is not a number one is told (at, %s)" % [at, k,
					", ".join(PackedStringArray(FIELDS.keys()))])
	return out


## The one [param made_safe] says ([method sanitize]) with [param seed], torn out of the land whose height [param lies] answers at
## a place (cm).
static func of(made_safe: Dictionary, seed: int, lies: Callable) -> TornLand:
	var t := TornLand.new()
	t.spec = made_safe
	t.thick = float(made_safe.get("thick", 0.0))
	t.middle = made_safe["at"]
	t._seed = seed
	var ragged := float(made_safe["ragged"])
	var sum := 0.0
	for k in ROUND:
		var a := TAU * float(k) / float(ROUND)
		t._rim.append(float(made_safe["size"]) * 0.5 * (1.0 + _strays(a, seed) * ragged * STRAYS))
		t._edge.append(float(made_safe["piece"]) * 0.5 * (1.0 + _strays(a, seed) * ragged * STRAYS))
		var p := t.middle + Vector2(cos(a), sin(a)) * t._rim[k]
		t._lies.append(float(lies.call(p.x, p.y)))
		sum += t._lies[k]
	t.base = sum / float(ROUND)
	return t


# How far a rim strays out (1) or in (-1) at angle [param a]: great bays first, then bites.
static func _strays(a: float, seed: int) -> float:
	var out := 0.0
	for k: Array in [[2, 0.34], [3, 0.3], [5, 0.2], [8, 0.13], [13, 0.09], [21, 0.06], [34, 0.035]]:
		out += sin(a * float(k[0]) + TAU * float(hash([seed, k[0]]) % 1000) * 0.001) * float(k[1])
	return out


static func _round(of_it: PackedFloat32Array, a: float) -> float:
	var f := fposmod(a / TAU, 1.0) * float(ROUND)
	var i := int(f)
	return lerpf(of_it[i % ROUND], of_it[(i + 1) % ROUND], f - float(i))


## How far out the rim is at angle [param a] (cm).
func rim(a: float) -> float:
	return _round(_rim, a)


## How far inside the rim a place is (cm; below 0 outside it).
func inside(x: float, z: float) -> float:
	var d := Vector2(x, z) - middle
	var far := d.length()
	if far > float(spec["size"]) * 0.5 * (1.0 + STRAYS * 1.3) + 1000.0:
		return -1000.0
	return rim(d.angle()) - far


func holds(x: float, z: float) -> bool:
	return inside(x, z) > 0.0


## How high the crater's ground is at a place within it (cm).
func level_at(x: float, z: float) -> float:
	var d := Vector2(x, z) - middle
	var a := d.angle()
	return _level(clampf(d.length() / maxf(rim(a), 0.001), 0.0, 1.0), _round(_lies, a))


# ...[param out] of the way from its middle to its rim, the land there [param lies].
func _level(out: float, lies: float) -> float:
	var deep := float(spec["deep"])
	var t := (1.0 - out) / (1.0 - float(spec["floor"]))
	if t >= 1.0:
		return base - deep
	var n := int(spec["steps"])
	if n == 0:
		return lerpf(lies, base - deep, smoothstep(0.0, 1.0, t))
	var k := floori(t * float(n))
	var down := clampf((t * float(n) - float(k)) / RISER, 0.0, 1.0)
	return lerpf(lies if k == 0 else base - deep * float(k) / float(n), base - deep * float(k + 1) / float(n), down)


## How many levels it has to stand on, its floor the last.
func shelves() -> int:
	return maxi(int(spec["steps"]), 1)


## Which level a place is on: [constant OUT] outside, 0 the highest shelf, and so on down to its floor ([method shelves] - 1).
func shelf_at(x: float, z: float) -> int:
	var d := Vector2(x, z) - middle
	var out := d.length() / maxf(rim(d.angle()), 0.001)
	if out >= 1.0:
		return OUT
	var n := shelves()
	return clampi(floori((1.0 - out) / (1.0 - float(spec["floor"])) * float(n)), 0, n - 1)


## Where shelf [param k] lies at angle [param a]: how far out its inner edge is, and the foot of the wall behind it (cm).
func shelf(k: int, a: float) -> Vector2:
	var n := shelves()
	var r := rim(a)
	var walls := 1.0 - float(spec["floor"])
	return Vector2(r * (1.0 - walls * float(k + 1) / float(n)), r * (1.0 - walls * (float(k) + RISER) / float(n)))


# --- the piece --------------------------------------------------------------------------------------

func has_piece() -> bool:
	return float(spec["piece"]) > 0.0


## How far inside the piece's edge a place is (cm; below 0 past it).
func on_piece(x: float, z: float) -> float:
	var d := Vector2(x, z) - middle
	return _round(_edge, d.angle()) - d.length() if has_piece() else -INF


## How high the piece's turf is at a place (cm): its edge's, past it.
func top_at(x: float, z: float) -> float:
	var d := Vector2(x, z) - middle
	return _top(clampf(d.length() / maxf(_round(_edge, d.angle()), 0.001), 0.0, 1.0))


func _top(out: float) -> float:
	return base + float(spec["up"]) + float(spec["hill"]) * (1.0 - smoothstep(float(spec["top"]), 1.0, out))


# --- drawn ------------------------------------------------------------------------------------------

static func _around(size: float) -> int:
	return clampi(roundi(PI * size / APART), FEWEST, FINEST)


## The crater's ground as a mesh (m): its walls, its shelves and its floor, from a little way under the land outside its rim.
func hole() -> ArrayMesh:
	var n := int(spec["steps"])
	var walls := 1.0 - float(spec["floor"])
	# each ring: how far out (a share of the rim's), and whether what is inside it is a wall (its corners are sharp)
	var rings: Array[Vector2] = []
	if n == 0:
		for i in 25:
			rings.append(Vector2(1.0 - walls * float(i) / 24.0, 0.0))
	for k in n:
		for i in 5:
			rings.append(Vector2(1.0 - walls * (float(k) + RISER * float(i) / 4.0) / float(n), 1.0))
		for i in 3:
			rings.append(Vector2(1.0 - walls * (float(k) + lerpf(RISER, 1.0, float(i + (0 if i == 0 else 1)) / 3.0)) / float(n),
				0.0))
	var out := rings[rings.size() - 1].x
	while out > 0.04:
		out *= 0.93
		rings.append(Vector2(out, 0.0))
	var made := _Rings.new(_around(float(spec["size"])))
	var rough := _rough(0.055, 3)
	# (the apron: on under the land, where the two meshes' rims differ by a hair)
	made.ring(func(_i: int, a: float) -> Vector3:
		var r := rim(a) + APRON
		return Vector3(cos(a) * r, _round(_lies, a) - UNDER, sin(a) * r), false)
	for j in rings.size():
		var ring := rings[j]
		var wall := ring.y > 0.5
		made.ring(func(_i: int, a: float) -> Vector3:
			var r := rim(a) * ring.x
			var y := _level(ring.x, _round(_lies, a))
			var p := Vector3(cos(a) * r, y, sin(a) * r)
			if wall and j % 8 > 0 and j % 8 < 4:
				# (the rock of the wall, broken; its top and its foot stay where they are stood by)
				p += Vector3(cos(a), 0.0, sin(a)) * (rough.get_noise_3dv(p) + 0.25) * 2.2
			return p, wall and j % 8 == 0 or wall and j % 8 == 4)
	made.fill(Vector3(0.0, _level(0.0, 0.0), 0.0))
	return made.mesh(middle)


func _rough(often: float, octaves: int) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.seed = _seed * 13 + 5
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	noise.frequency = often
	noise.fractal_octaves = octaves
	return noise


## The piece's turf as a mesh (m), to its edge and turned down over it.
func piece_top() -> ArrayMesh:
	var made := _Rings.new(_around(float(spec["piece"])))
	var lip := clampf(float(spec["thick"]) * 0.02, 0.4, 3.0)
	made.ring(func(_i: int, a: float) -> Vector3:
		var r := _round(_edge, a) + lip * 0.15
		return Vector3(cos(a) * r, _top(1.0) - lip * (1.0 + 0.8 * _strays(a * 5.0, _seed)), sin(a) * r), false)
	var out := 1.0
	while out > 0.04:
		var at := out
		made.ring(func(_i: int, a: float) -> Vector3:
			var r := _round(_edge, a) * at
			return Vector3(cos(a) * r, _top(at), sin(a) * r), at == 1.0)
		# (close enough that a hill is round in a low sun)
		out -= minf(0.03 if out > 0.5 else 0.08, TURF / maxf(float(spec["piece"]) * 0.5, 1.0))
	made.fill(Vector3(0.0, _top(0.0), 0.0))
	return made.mesh(middle)


## What hangs under the piece as a mesh (m): the sides it was cut by, its earth and stone drawn down to a broken point, its
## roots. A point's color says what it is (red: how far down, 0 the turf's edge to 1 the lowest; green: 1 a root).
func piece_under() -> ArrayMesh:
	const DOWN := 46
	var made := _Rings.new(_around(float(spec["piece"])))
	var thick := float(spec["thick"])
	var hang := float(spec["hang"])
	var wide := float(spec["piece"]) * 0.5
	var lobes := _rough(2.4 / maxf(wide, 1.0), 2)
	var teeth := _rough(8.0 / maxf(wide, 1.0), 4)
	var edge_y := _top(1.0)
	var at := func(out: float, a: float) -> Vector3:
		# sheer at first, as it was cut; then in and down
		var r := _round(_edge, a) * out
		var p := Vector2(cos(a), sin(a)) * r
		var in_by := 1.0 - out
		var lobe := clampf(0.5 + lobes.get_noise_2dv(p) * 1.1, 0.0, 1.0)
		var tooth := 1.0 - absf(teeth.get_noise_2dv(p)) * 2.2
		var down := 0.2 * smoothstep(0.0, 0.07, in_by) + 0.46 * pow(clampf(in_by * 1.05, 0.0, 1.0), 0.75)
		var broken := hang * smoothstep(0.03, 0.4, in_by)
		down *= lerpf(1.0, 0.45 + 1.15 * lobe, broken)
		down += broken * 0.2 * tooth * tooth * signf(tooth) * (0.4 + lobe)
		return Vector3(p.x, edge_y - thick * clampf(down, 0.0, 1.0), p.y)
	for j in DOWN:
		# (closest together where it falls away from the edge)
		var out := 1.0 - pow(float(j) / float(DOWN), 1.45) * 0.985
		made.ring(func(_i: int, a: float) -> Vector3:
			var p: Vector3 = at.call(out, a)
			if j > 0:
				# its sides are stone in layers: some stand out, some are eaten back
				var f := lobes.get_noise_2d(p.y * 3.0, _seed % 97) + teeth.get_noise_3dv(p) * 0.8
				p += Vector3(cos(a), 0.0, sin(a)) * f * wide * 0.035 * smoothstep(0.0, 0.1, 1.0 - out) * smoothstep(0.0, 0.2, out)
			return p, false)
	made.fill(at.call(0.0, 0.0) as Vector3)
	made.flip()
	made.colored(func(p: Vector3) -> Color: return Color(clampf((edge_y - p.y) / thick, 0.0, 1.0), 0.0, 0.0))
	_roots(made, at, thick, edge_y)
	return made.mesh(middle)


# Its roots: a tangle hanging straight down out of its middle, each wound about the same wandering line (`twist` times round, a
# few the other way), crept in along the stone to where they leave it, thick as trunks to thin as string and the thick ones
# forked. They hang about as far as one another, half as far again in the middle as at the tangle's side. Round the edge a few
# short ones.
func _roots(made: _Rings, at: Callable, thick: float, edge_y: float) -> void:
	const CUT := 24
	var dice := Roll.rng(_seed, "roots")
	var lean := Vector2.from_angle(dice.randf() * TAU) * thick * 0.05
	var line := func(y: float) -> Vector2:
		return (lean * sin((edge_y - y) / thick * 4.1) + lean.orthogonal() * sin((edge_y - y) / thick * 2.7 + 1.0))
	# (how low the stone comes there: none ends behind its teeth)
	var stone := edge_y
	for i in 72:
		stone = minf(stone, (at.call(GATHERS * float(i % 6) / 5.0, TAU * float(i) / 72.0) as Vector3).y)
	for _r in roundi(float(spec["roots"]) * TANGLE):
		var a := dice.randf() * TAU
		var out := GATHERS * pow(dice.randf(), 1.35)
		var from: Vector3 = at.call(out, a)
		var mid := 1.0 - smoothstep(0.0, GATHERS, out)
		var long := thick * ROOT_LONG * lerpf(1.0, 1.6, mid) * dice.randf_range(0.9, 1.07)
		var r0 := thick * lerpf(0.004, 0.019, pow(dice.randf(), 2.4)) * lerpf(0.8, 1.35, mid)
		var turns := float(spec["twist"]) * TAU * dice.randf_range(0.65, 1.3) * (1.0 if dice.randf() < 0.8 else -0.7)
		var own := dice.randf()
		var far := Vector2(from.x, from.z).length()
		var held := far * 0.26 + thick * lerpf(0.004, 0.05, own * own)
		var pts := PackedVector3Array()
		for j in CUT + 1:
			var f := float(j) / float(CUT)
			var round := a + turns * f + 0.4 * sin(f * lerpf(5.0, 11.0, own) + a * 3.0) * f
			var off := lerpf(far, held, smoothstep(0.0, 0.45, f)) * (1.0 + (0.2 + own * 0.6) * smoothstep(0.55, 1.0, f))
			var on: Vector3 = at.call(out * minf(off / maxf(far, 0.01), 1.0), round)
			# (never up into the stone)
			var y := minf(lerpf(from.y, stone - long, f), on.y - r0 * 0.4)
			var axis: Vector2 = (line.call(y) as Vector2) * smoothstep(0.2, 0.6, f)
			pts.append(Vector3(cos(round) * off + axis.x, y, sin(round) * off + axis.y))
		_strand(made, pts, r0, thick, edge_y)
		if r0 < thick * 0.006:
			continue
		for _k in 3:
			var j := dice.randi_range(CUT / 3, CUT - 4)
			var p := pts[j]
			var way := ((pts[j + 1] - p).normalized() + Vector3(dice.randf() - 0.5, -0.25, dice.randf() - 0.5) * 1.6).normalized()
			_strand(made, _trailing(p, way, long * dice.randf_range(0.18, 0.42), dice), r0 * (1.0 - float(j) / CUT) * 0.5, thick,
				edge_y)
	for _r in roundi(float(spec["roots"]) * FRINGE):
		var a := dice.randf() * TAU
		var p: Vector3 = at.call(lerpf(0.985, 0.6, pow(dice.randf(), 1.8)), a)
		var long := thick * lerpf(0.05, 0.17, pow(dice.randf(), 2.0))
		var way := (Vector3(cos(a), -0.5, sin(a)) * 0.6 + Vector3(dice.randf() - 0.5, 0.0, dice.randf() - 0.5)).normalized()
		var r0 := long * lerpf(0.012, 0.03, dice.randf())
		_strand(made, _trailing(p - way * r0 * 4.0, way, long, dice), r0, thick, edge_y)


# A root's way from `p`, setting off along `way` and drawn down as it goes, `long` in all.
static func _trailing(p: Vector3, way: Vector3, long: float, dice: RandomNumberGenerator) -> PackedVector3Array:
	const CUT := 9
	var swing := Vector3(dice.randf() - 0.5, 0.0, dice.randf() - 0.5) * 0.9
	var at := dice.randf() * TAU
	var out := PackedVector3Array([p])
	for j in CUT:
		p += way * long / float(CUT)
		out.append(p)
		way = (way + Vector3.DOWN * 0.34 + swing * sin(float(j) / CUT * 7.0 + at) * 0.5).normalized()
	return out


# A root along `pts`, `r0` thick where it begins and a thread where it ends.
func _strand(made: _Rings, pts: PackedVector3Array, r0: float, thick: float, edge_y: float) -> void:
	const SIDES := 5
	var first := made.verts.size()
	var last := pts.size() - 1
	for j in pts.size():
		var way := (pts[mini(j + 1, last)] - pts[maxi(j - 1, 0)]).normalized()
		var r := r0 * (1.0 - 0.92 * float(j) / float(last))
		var side := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.BACK).normalized()
		var other := way.cross(side)
		for s in SIDES:
			var b := TAU * float(s) / float(SIDES)
			var n := side * cos(b) + other * sin(b)
			made.put(pts[j] + n * r, n, Color(clampf((edge_y - pts[j].y) / thick, 0.0, 1.0), 1.0, 0.0))
	for j in last:
		for s in SIDES:
			var k := first + j * SIDES + s
			var e := first + j * SIDES + (s + 1) % SIDES
			made.idx.append_array([k, k + SIDES, e, e, k + SIDES, e + SIDES])


## A mesh made of closed rings of points about the upright, each joined to the one before it; its points' normals from the faces
## they are on. A ring made `sharp` is two: the faces to either side of it are lit apart.
class _Rings:
	extends RefCounted
	var around := 96
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var _before := -1
	var _own := PackedInt32Array()      # the points whose normals are worked from their faces

	func _init(n: int) -> void:
		around = n

	## A ring whose points [param at] answers (which, its angle), cm about the middle.
	func ring(at: Callable, sharp: bool) -> void:
		var first := verts.size()
		for i in around:
			verts.append(at.call(i, TAU * float(i) / float(around)) as Vector3)
		if _before >= 0:
			for i in around:
				var e := (i + 1) % around
				idx.append_array([_before + i, _before + e, first + i, _before + e, first + e, first + i])
		_before = first
		if sharp:
			_before = verts.size()
			verts.append_array(verts.slice(first, first + around))

	## The last ring closed over [param at].
	func fill(at: Vector3) -> void:
		var k := verts.size()
		verts.append(at)
		for i in around:
			idx.append_array([_before + i, _before + (i + 1) % around, k])

	## Seen from under.
	func flip() -> void:
		for i in range(0, idx.size(), 3):
			var k := idx[i]
			idx[i] = idx[i + 1]
			idx[i + 1] = k

	## Its normals, from its faces so far.
	func _face() -> void:
		var from := normals.size()
		if from >= verts.size():
			return
		normals.resize(verts.size())
		for i in range(0, idx.size(), 3):
			# (a front face winds clockwise)
			var n := (verts[idx[i + 2]] - verts[idx[i]]).cross(verts[idx[i + 1]] - verts[idx[i]])
			for c in 3:
				normals[idx[i + c]] += n
		for i in range(from, normals.size()):
			normals[i] = normals[i].normalized()

	func colored(of: Callable) -> void:
		_face()
		for p in verts:
			colors.append(of.call(p) as Color)

	## A point that comes with its normal, after [method colored].
	func put(p: Vector3, n: Vector3, c: Color) -> void:
		verts.append(p)
		normals.append(n)
		colors.append(c)

	## All of it about [param middle] (cm), in meters.
	func mesh(middle: Vector2) -> ArrayMesh:
		_face()
		var at := PackedVector3Array()
		at.resize(verts.size())
		var off := Vector3(middle.x, 0.0, middle.y)
		for i in verts.size():
			at[i] = (verts[i] + off) * 0.01
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = at
		arrays[Mesh.ARRAY_NORMAL] = normals
		if not colors.is_empty():
			arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = idx
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
		return out
