extends RefCounted
class_name Crown

## Crown - leaves as a mass: a treetop, a fir, a bush, a hedge, ivy on a wall, a tuft of long grass - some hundreds of small
## sprays standing out of a dark broken core, each a sheet of leaves facing out from it, so light rakes over it, shows through
## its edge and never finds a smooth side. One form ([constant FORMS]) stretched to a size, no two seeds alike.
##
## A SPRAY IS ONE SHEET, AND ITS LEAVES ARE THE PICTURE'S: they are cut out of it by the shader, as many as its pixels hold
## (foliage.gdshaderinc), so more leaves are never more triangles. Its UV x is [constant SPRAY] and a whole number of its own
## ([constant NEEDLES] or more where its leaves are needles), and what is past that how far across it a point is (0 to 1); its y
## how far along, 0 at its root.
##
## ITS FAR SELF IS ITS CORE AND A FEW LARGER SPRAYS ([method TieredProps.faces_of]): a core's UV x is [constant CORE], so whatever
## draws it small tells the two apart. UV2's x is how far up it a point is, its y how deep in the mass (Props' hollows: 1 as dark
## as a socket).
##
## Pure, in meters, resting on y = 0. Test: tests/geometry/crown_unit.gd.

const FORMS := {
	"round": "a broad treetop, a bush: lobes heaped round a middle",
	"cone": "a fir, a spruce: skirts of boughs, narrower up to a point",
	"column": "a cypress, a poplar, a clipped hedge: upright and close",
	"mat": "ivy, undergrowth, a thatch of weeds: a low broken heap, flat beneath",
}
const CORE := 4.0
const SPRAY := 8.0
## How many whole numbers sprays have, and from which on (foliage.gdshaderinc's) a spray's leaves are needles.
const OWN := 24.0
const NEEDLES := SPRAY + OWN
## How much of it its core fills (a fir's, across it).
const CORE_SHARE := 0.74
const CORE_SHARE_FIR := 0.5
## How long a spray's sheet is for how long its leaves are asked to reach: sheets lie over each other, so none is seen alone.
const SHEET := 1.6
## Half a sheet's width where its length is 1, as the shader lays leaves on it (foliage.gdshaderinc's).
const SHEET_ACROSS := 0.36
const LEAVES_MOST := 900

var verts := PackedVector3Array()
var normals := PackedVector3Array()
var uv := PackedVector2Array()
var uv2 := PackedVector2Array()


## A crown of form [param form] filling [param size] (m): [param leaves] sprays each about [param leaf] m long, [param ragged] (0
## to 1) how broken its outline is, drawn with [param rng].
static func of(form: String, size: Vector3, leaves: int, leaf: float, ragged: float, rng: RandomNumberGenerator) -> Crown:
	var c := Crown.new()
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.seed = rng.randi()
	noise.frequency = 1.0
	noise.fractal_octaves = 2
	c._core(form, size, ragged, noise)
	var n := clampi(leaves, 8, LEAVES_MOST)
	for i in n:
		# evenly over it (a golden spiral), each a little off its place
		var up := (float(i) + 0.5) / float(n)
		var round := float(i) * 2.399963 + rng.randf_range(-0.4, 0.4)
		c._spray(form, size, leaf * rng.randf_range(0.7, 1.35), ragged, noise,
			clampf(up + rng.randf_range(-0.03, 0.03), 0.0, 1.0),
			round, rng)
	return c


## Where the outside of form [param form] is [param up] (0 its foot to 1 its top) and [param round] (radians) round it, filling a
## box 1 wide, 1 tall and 1 deep.
static func outside(form: String, up: float, round: float, ragged: float, noise: FastNoiseLite) -> Vector3:
	var way := Vector2(cos(round), sin(round))
	var r := 0.5
	var y := up
	match form:
		"cone":
			# boughs in skirts, each flaring to its foot
			var tiers := 6.0
			var f := up * tiers
			var in_tier := f - floorf(f)
			r = 0.5 * pow(1.0 - up, 0.85) * (1.0 - 0.34 * in_tier) + 0.012
		"column":
			r = 0.5 * pow(maxf(1.0 - pow(absf(up * 1.9 - 0.8) / 1.12, 3.2), 0.0), 0.5)
		"mat":
			r = 0.5 * sqrt(maxf(1.0 - up * up, 0.0))
		_:
			var a := up * 2.0 - 1.0
			r = 0.5 * sqrt(maxf(1.0 - a * a, 0.0))
	var at := Vector3(way.x * r * 2.0, (y - 0.5) * 2.0, way.y * r * 2.0)
	var lobes := noise.get_noise_3dv(at * 1.5) * 0.5 + noise.get_noise_3dv(at * 3.4 + Vector3(7.0, 3.0, 1.0)) * 0.3
	var k := 1.0 + lobes * ragged * (0.9 if form == "round" or form == "mat" else 0.5)
	if form == "round":
		return Vector3(way.x * r * k, 0.5 + (y - 0.5) * k, way.y * r * k)
	return Vector3(way.x * r * k, y * (k if form == "mat" else 1.0), way.y * r * k)


func _core(form: String, size: Vector3, ragged: float, noise: FastNoiseLite) -> void:
	var rings := 9 if form == "cone" else 7
	var sides := 9
	var mid := Vector3(0.0, 0.5 if form != "mat" else 0.0, 0.0)
	var grid: Array[PackedVector3Array] = []
	for j in rings + 1:
		var row := PackedVector3Array()
		var up := float(j) / float(rings)
		# (between the skirts of a fir its core goes in and out)
		if form == "cone":
			up = minf(up + (0.06 if j % 2 == 1 else 0.0), 1.0)
		elif form == "round":
			up = 0.5 - 0.5 * cos(PI * up)
		for i in sides:
			row.append(mid + (outside(form, up, TAU * (float(i) + 0.5 * float(j % 2)) / float(sides), ragged, noise) - mid)
				* (Vector3(CORE_SHARE_FIR, 0.92, CORE_SHARE_FIR) if form == "cone" else Vector3.ONE * CORE_SHARE))
		grid.append(row)
	for j in rings:
		for i in sides:
			var a := grid[j][i]
			var b := grid[j][(i + 1) % sides]
			var c := grid[j + 1][(i + 1) % sides]
			var d := grid[j + 1][i]
			for t: Array in [[a, b, c], [a, c, d]]:
				# (a fir's and a poplar's face out from their trunk at every height, not from their middle)
				var from := Vector3(0.0, (t[0].y + t[1].y + t[2].y) / 3.0 * 0.9, 0.0) if form == "cone" or form == "column" \
					else mid
				_tri(size, t[0], t[1], t[2], from, CORE, 0.42)


func _spray(form: String, size: Vector3, leaf: float, ragged: float, noise: FastNoiseLite, up: float, round: float,
		rng: RandomNumberGenerator) -> void:
	var at := outside(form, up, round, ragged, noise)
	var deep := rng.randf()
	var mid := Vector3(0.0, 0.5 if form == "round" else at.y * 0.75, 0.0)
	at = mid + (at - mid) * lerpf(1.06, 0.86, deep * deep)
	var p := at * size
	var out := Vector3(at.x / maxf(size.x, 0.001), (at.y - mid.y) / maxf(size.y, 0.001), at.z / maxf(size.z, 0.001)).normalized()
	if out.length() < 0.5:
		out = Vector3.UP
	# it lies out from the mass and hangs: along it, across it
	var fir := form == "cone"
	var hang := -0.35 if fir else (0.1 if form == "mat" else -0.1)
	# (a fir's boughs lie as each other do, near level, its last ones up)
	var astray := 0.45 if fir else 1.0
	var along := ((Vector3(out.x, maxf(up - 0.8, 0.0) * 6.0, out.z) if fir else out)
		+ Vector3(rng.randf_range(-0.7, 0.7) * astray, rng.randf_range(-0.5, 0.7) * astray + hang,
			rng.randf_range(-0.7, 0.7) * astray)).normalized()
	var face := (out + Vector3.UP * 0.45 + Vector3(rng.randf_range(-0.4, 0.4), 0.0, rng.randf_range(-0.4, 0.4))).normalized()
	var side := along.cross(face)
	side = side.normalized() if side.length() > 0.05 else along.cross(Vector3.RIGHT).normalized()
	face = side.cross(along).normalized()
	var long := leaf * SHEET
	var wide := long * rng.randf_range(0.3, 0.42)
	var root := p - along * long * 0.6
	var tip := p + along * long * 0.42 - face * long * 0.1
	# lit as the mass is, a little each its own way
	var n := (out * 0.8 + Vector3.UP * 0.25 + face * 0.4).normalized()
	var dark := clampf(deep * 0.5 + (0.3 if out.y < -0.2 else 0.0), 0.0, 0.8)
	var tall := clampf(p.y / maxf(size.y, 0.001), 0.0, 1.0)
	var own := (NEEDLES if fir else SPRAY) + floorf(rng.randf() * OWN)
	var corners: Array[Vector3] = [root + side * wide, root - side * wide, tip - side * wide, tip + side * wide]
	var told: Array[Vector2] = [Vector2(own + 0.02, 0.0), Vector2(own + 0.98, 0.0), Vector2(own + 0.98, 1.0),
		Vector2(own + 0.02, 1.0)]
	# (the engine's front faces run clockwise: it faces out from the mass)
	var turned := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(face) > 0.0
	for k: int in ([0, 2, 1, 0, 3, 2] if turned else [0, 1, 2, 0, 2, 3]):
		verts.append(corners[k])
		normals.append(n)
		uv.append(told[k])
		uv2.append(Vector2(tall, dark))


func _tri(size: Vector3, a: Vector3, b: Vector3, c: Vector3, mid: Vector3, tag: float, dark: float) -> void:
	var p := a * size
	var q := b * size
	var r := c * size
	var n := (q - p).cross(r - p)
	if n.length() < 1e-12:
		return
	if n.dot((p + q + r) / 3.0 - mid * size) > 0.0:
		var sw := q
		q = r
		r = sw
	for v: Vector3 in [p, q, r]:
		verts.append(v)
		var o := v - mid * size
		normals.append(Vector3(o.x / size.x, o.y / size.y + 0.15, o.z / size.z).normalized())
		uv.append(Vector2(tag, 0.5))
		uv2.append(Vector2(clampf(v.y / maxf(size.y, 0.001), 0.0, 1.0), dark))
