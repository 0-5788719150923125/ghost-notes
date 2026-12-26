class_name Undergrowth
extends Object

## Undergrowth - what grows close to the ground of a [Landform], for a camera that comes down to it: grass, weeds in flower along
## the lanes and walls, stones, bushes. Each kind is one mesh drawn many times, which the card places in what each camera sees
## (shaders/undergrowth.gdshader, [GroundEyes]): nothing is laid out ahead, so a land of any size costs the same, and a high
## camera sees none.
##
##   root.add_child(Undergrowth.node(land, mat_of_the_land, verge))
##
## How much there is follows the land's `lush` (0: none). On a land bent onto a [Ribbon] it is placed over the level ground that
## was bent, where each camera is over it ([GroundEyes]), and stands up off the ribbon; none past the foot of the ranges along its
## edges ([method Landform.ranges_from]), whose ground is a mesh of their own. Trap: every copy's own place is the same one, so
## the node's box is the whole land's and it is never culled.
##
## Test: tests/world/undergrowth_unit.gd.

## Each kind: how many to a side, how far apart (cm), what share of its cells have one, and whether it casts a shadow.
const KINDS := [
	{"kind": 0, "across": 220, "step": 0.3, "share": 1.0, "casts": false},
	{"kind": 0, "across": 160, "step": 0.85, "share": 0.9, "casts": false},
	{"kind": 0, "across": 170, "step": 1.9, "share": 0.95, "casts": false},
	{"kind": 1, "across": 90, "step": 1.1, "share": 0.5, "casts": true},
	{"kind": 2, "across": 90, "step": 0.9, "share": 0.3, "casts": true},
	{"kind": 3, "across": 70, "step": 3.2, "share": 0.55, "casts": true},
]
## How near the ground a camera sees any of it (m): the farthest a kind is laid.
const NEAR := 1.2
## What blooms in it, as much as its land's `paint` says (`flowers`).
const BLOOMS := ["#e9e4d2", "#d9b23c", "#a33a2c", "#7d6aa8"]
## What the land's own material is told that this is told too.
const SHARED := ["ground", "ground2", "growth", "rock", "broad_size", "gather", "steep", "lush", "wet", "lanes", "lanes_rect",
	"lanes_far",
	"lanes_far_rect", "cover", "cover_rect", "cover_near", "cover_near_rect", "grounds", "grounds_rect"]


## All of it over [param land], painted as [param painted] (its land's material) is, none nearer a lane's edge than [param verge]
## cm; on [param ribbon] where the land is bent onto it. A worker's.
static func node(land: Landform, painted: ShaderMaterial, verge: float, ribbon: Ribbon = null) -> Node3D:
	var out := GroundEyes.on(land, NEAR) if ribbon == null else GroundEyes.over(ribbon, NEAR)
	out.name = "Undergrowth"
	var lines: ImageTexture = ImageTexture.create_from_image(lines_of(land, ribbon)) if ribbon != null else null
	var whole := ribbon.box(ribbon.from, ribbon.to).grow(maxf(land.high, 0.0) * 0.01 + 0.2) if ribbon != null else AABB()
	var heights := ImageTexture.create_from_image(
		Image.create_from_data(land.grid, land.rows, false, Image.FORMAT_RF, land.heights.to_byte_array()))
	var blooms := PackedVector3Array()
	for b: String in BLOOMS:
		var c := Color.html(b).srgb_to_linear()
		blooms.append(Vector3(c.r, c.g, c.b))
	var flowers := float((land.spec.get("paint", {}) as Dictionary).get("flowers", 1.0))
	var reach := land.rect.size.x * 0.005
	for i in KINDS.size():
		var k: Dictionary = KINDS[i]
		var across := int(k["across"])
		var mat := ShaderMaterial.new()
		mat.shader = SHADER
		for named: String in SHARED:
			var v: Variant = painted.get_shader_parameter(named)
			if v != null:
				mat.set_shader_parameter(named, v)
		mat.set_shader_parameter("heights", heights)
		mat.set_shader_parameter("reach", reach)
		mat.set_shader_parameter("wind", land.wind)
		mat.set_shader_parameter("verge", verge)
		mat.set_shader_parameter("blooms", blooms)
		mat.set_shader_parameter("flowers", flowers)
		mat.set_shader_parameter("kind", int(k["kind"]))
		mat.set_shader_parameter("across", across)
		mat.set_shader_parameter("step_cm", float(k["step"]))
		mat.set_shader_parameter("share", float(k["share"]))
		mat.set_shader_parameter("salt", 500 + i * 20)
		if ribbon != null:
			mat.set_shader_parameter("bent", true)
			mat.set_shader_parameter("lines", lines)
			mat.set_shader_parameter("strip",
				Vector4(land.rect.position.x, land.rect.position.y, land.rect.size.x, land.rect.size.y))
			mat.set_shader_parameter("open", land.open)
			mat.set_shader_parameter("foot", land.ranges_from() if land.ranges != null else land.rect.size.x * 0.5)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = _mesh(int(k["kind"]), i)
		many.instance_count = across * across
		var one := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0])
		var all := PackedFloat32Array()
		while all.size() < across * across * 12:
			all.append_array(one if all.is_empty() else all)
		all.resize(across * across * 12)
		many.buffer = all
		var drawn := MultiMeshInstance3D.new()
		drawn.name = "Kind%d" % i
		drawn.multimesh = many
		drawn.material_override = mat
		drawn.custom_aabb = AABB(Vector3(-reach, land.low * 0.01 - 0.1, -reach),
			Vector3(reach * 2.0, (land.high - land.low) * 0.01 + 0.2, reach * 2.0)) if ribbon == null else whole
		drawn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if bool(k["casts"]) \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.add_child(drawn)
	return out


## Each of [param land]'s lines along as [param ribbon] lies there, a row of three: its middle (m; with it how far along it is,
## cm), its across and its up.
static func lines_of(land: Landform, ribbon: Ribbon) -> Image:
	var data := PackedFloat32Array()
	for z in land.lines_along():
		var f := ribbon.frame(z)
		data.append_array(PackedFloat32Array([f.origin.x, f.origin.y, f.origin.z, z, f.basis.x.x, f.basis.x.y, f.basis.x.z, 0.0,
			f.basis.y.x, f.basis.y.y, f.basis.y.z, 0.0]))
	return Image.create_from_data(3, data.size() / 12, false, Image.FORMAT_RGBAF, data.to_byte_array())


# One of a kind, in meters: UV.y how far up it a point is, UV2.x 1 on a bloom, COLOR how light it is.
static func _mesh(kind: int, seed: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("undergrowth-%d" % seed)
	match kind:
		0:
			var wide := seed > 0
			# (the widest, what is left of it far off: whole tussocks)
			var by := 2.1 if seed > 1 else 1.0
			for i in 9 if not wide else 8:
				var a := rng.randf() * TAU
				var out := Vector3(cos(a), 0.0, sin(a))
				_blade(st, out * rng.randf_range(0.0, 0.14 if not wide else 0.4) * 0.01 * by, out,
					rng.randf_range(0.22, 0.5) * 0.01 * sqrt(by), rng.randf_range(0.08, 0.26) * 0.01 * by,
					0.034 * 0.01 * (2.0 if wide else 1.0) * by,
					rng.randf_range(0.8, 1.2))
		1:
			for i in 8:
				var a := TAU * float(i) / 8.0 + rng.randf() * 0.5
				_blade(st, Vector3.ZERO, Vector3(cos(a), 0.0, sin(a)), rng.randf_range(0.1, 0.3) * 0.01,
					rng.randf_range(0.2, 0.42) * 0.01, 0.13 * 0.01, rng.randf_range(0.75, 1.1))
			for i in 4:
				var a := rng.randf() * TAU
				var out := Vector3(cos(a), 0.0, sin(a))
				var h := rng.randf_range(0.5, 0.95) * 0.01
				var lean := rng.randf_range(0.05, 0.22) * 0.01
				_blade(st, Vector3.ZERO, out, h, lean, 0.028 * 0.01, 1.0)
				_bloom(st, out * lean + Vector3(0.0, h, 0.0), rng.randf_range(0.06, 0.12) * 0.01, rng)
		2:
			_stone(st, 0.2 * 0.01, rng)
		3:
			for i in 110:
				var d := Vector3(rng.randfn(), absf(rng.randfn()) * 0.9, rng.randfn()).normalized()
				var at := d * rng.randf_range(0.5, 1.0) * Vector3(0.72, 0.85, 0.72) * 0.01
				var side := d.cross(Vector3(rng.randfn(), rng.randfn(), rng.randfn())).normalized()
				_leaf(st, at, side, (side.cross(d) + d * 0.7).normalized(), rng.randf_range(0.13, 0.24) * 0.01,
					clampf(at.y / 0.0085, 0.0, 1.0), rng.randf_range(0.6, 1.1), d)
			for i in 5:
				var a := rng.randf() * TAU
				_blade(st, Vector3.ZERO, Vector3(cos(a), 0.0, sin(a)), rng.randf_range(0.7, 1.15) * 0.01,
					rng.randf_range(0.5, 1.1) * 0.01, 0.04 * 0.01, 0.8)
	# (what corners are alike is told, and worked out, once)
	st.index()
	return st.commit()


static func _point(st: SurfaceTool, at: Vector3, normal: Vector3, up: float, light: float, bloom := 0.0) -> void:
	st.set_normal(normal)
	st.set_uv(Vector2(0.5, up))
	st.set_uv2(Vector2(bloom, 0.0))
	st.set_color(Color(light, light, light))
	st.add_vertex(at)


# A blade from [param foot] going [param high] up and bending [param lean] over toward [param out], [param wide] at its widest.
static func _blade(st: SurfaceTool, foot: Vector3, out: Vector3, high: float, lean: float, wide: float, light: float) -> void:
	var side := Vector3(-out.z, 0.0, out.x) * wide * 0.5
	var mid := foot + out * lean * 0.3 + Vector3(0.0, high * 0.6, 0.0)
	var tip := foot + out * lean + Vector3(0.0, high, 0.0)
	var n := (out + Vector3(0.0, 0.6, 0.0)).normalized()
	for q: Array in [[foot - side * 0.7, 0.0], [foot + side * 0.7, 0.0], [mid + side, 0.6], [foot - side * 0.7, 0.0],
		[mid + side, 0.6],
			[mid - side, 0.6], [mid - side, 0.6], [mid + side, 0.6], [tip, 1.0]]:
		_point(st, q[0], n, float(q[1]), light)


static func _leaf(st: SurfaceTool, at: Vector3, side: Vector3, along: Vector3, size: float, up: float, light: float,
	n: Vector3) -> void:
	var a := at - along * size
	var b := at + side * size * 0.5
	var c := at + along * size
	var d := at - side * size * 0.5
	for q: Vector3 in [a, b, c, a, c, d]:
		_point(st, q, n, up, light)


# A flower's head: petals round, a little raised at their ends.
static func _bloom(st: SurfaceTool, at: Vector3, size: float, rng: RandomNumberGenerator) -> void:
	var from := rng.randf() * TAU
	for i in 5:
		var a := from + TAU * float(i) / 5.0
		var b := a + TAU / 5.0
		_point(st, at, Vector3.UP, 1.0, 0.7, 1.0)
		_point(st, at + Vector3(cos(a), 0.35, sin(a)) * size, Vector3.UP, 1.0, 1.1, 1.0)
		_point(st, at + Vector3(cos(b), 0.35, sin(b)) * size * 0.8, Vector3.UP, 1.0, 1.0, 1.0)


# A stone half in the ground: a ball of few faces, each its own way.
static func _stone(st: SurfaceTool, size: float, rng: RandomNumberGenerator) -> void:
	var rings: Array[PackedVector3Array] = []
	for j in 4:
		var ring := PackedVector3Array()
		var up := float(j) / 3.0
		for i in 7:
			var a := TAU * (float(i) + 0.5 * float(j % 2)) / 7.0
			var r := sqrt(maxf(1.0 - up * up, 0.0)) * rng.randf_range(0.78, 1.12)
			ring.append(Vector3(cos(a) * r, up * 0.7, sin(a) * r * 0.75) * size)
		rings.append(ring)
	for j in 3:
		for i in 7:
			var a := rings[j][i]
			var b := rings[j][(i + 1) % 7]
			var c := rings[j + 1][i]
			var d := rings[j + 1][(i + 1) % 7]
			for tri: Array in [[a, b, d], [a, d, c]]:
				var n := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				n = n if n.dot(a) >= 0.0 else -n
				for q: Vector3 in tri:
					_point(st, q, n, clampf(q.y / (size * 0.7), 0.0, 1.0), rng.randf_range(0.92, 1.05))


const SHADER := preload("res://shaders/undergrowth.gdshader")
