extends RefCounted
class_name HungCloth

## HungCloth - the cloth of a thing: any part of any prop may say it is cloth (its `cloth`, [constant FIELDS]) - held by its side
## (a flag), by its top (a banner, washing, a valance), by its corners or all round (an awning) - and is moved by the world's one
## wind where it is drawn in a scene told of one ([ShowState], shaders/cloth_wind.gdshaderinc): nothing is worked out in a frame,
## every copy of a thing moves by its own number, and a flag streams downwind however its pole is turned. Anywhere else it stays
## as it was made.
##
## The shape `cloth` ([constant Props.SHAPES]) is a piece cut to hang so, of few faces ([method made]). Any other shape moves as
## finely as its own points allow.
##
## A part's numbers are its material's uniforms ([method told]); where it is held is its points' CUSTOM0 ([member
## Props.Tris.hold]). What streams fills a box as wide as it reaches every way round, so a flag stands by its pole. Seen small, a
## thing is one mesh in the far shader, told its cloth by the boxes it fills ([method tell_far]). On ground bent through space a
## copy's number holds how it was turned on the level ground ([method turned]), so the wind is that ground's.
##
## Test: tests/world/hung_cloth_unit.gd.

## How cloth is held, each the number the shader knows it by.
const HELD := {"side": 1, "top": 2, "corners": 3, "edges": 4}
const CUTS := ["straight", "swallowtail", "point", "scallop"]
const FIELDS := {
	"held": "how it is held: \"side\" (its left edge, at a pole: a flag, which streams downwind whichever way the pole stands), \"top\" (hung from its top edge: washing, a banner, a sign that swings), \"corners\" or \"edges\" (stretched by its corners or all round: an awning, a sail shade)",
	"stiff": "0 a thin cloth to 1 a board that only swings (0)",
	"against": "true where it hangs flat on a wall behind it: it never blows into it",
}
## How many faces across and down a piece is cut in, by how it is held.
const CELLS := {"side": Vector2i(8, 2), "top": Vector2i(3, 3), "corners": Vector2i(4, 3), "edges": Vector2i(4, 2)}
const CELLS_MOST := 16
const STRIPES_MOST := 12
## How deep a swallowtail is cut and a scallop rounded, a share of the piece.
const TAIL := 0.3
const SCALLOP := 0.4
## The most of a thing's cloths its far drawing moves (far_prop.gdshader `CLOTHS`).
const FAR_MOST := 3
## The steps a whole turn is kept in by a copy's number ([method turned]), and the steps left for the number itself.
const TURNS := 4096.0


## What a part may say of itself as cloth, `{name, what}` each, for whoever designs one.
static func told_fields() -> Array:
	var out: Array = []
	for k: String in FIELDS:
		out.append({"name": k, "what": String(FIELDS[k])})
	return out


## What [param raw] says of how a part is cloth, made safe; {} where it says nothing.
static func sanitize(raw: Variant, as_shape := false) -> Dictionary:
	if not raw is Dictionary and not as_shape:
		return {}
	var d: Dictionary = raw if raw is Dictionary else {}
	var held := Props.word(d.get("held"), "top").strip_edges().to_lower()
	return {"held": held if HELD.has(held) else "top", "stiff": Props._num(d.get("stiff"), 0.0, 0.0, 1.0),
		"against": Props._flag(d.get("against"))}


## The shape `cloth`'s own numbers as [param p] writes them, into [param out].
static func sanitize_shape(p: Dictionary, out: Dictionary, mats: Dictionary) -> void:
	var sz := Props._points2([p.get("size")], Vector2(0.5, 0.5), Vector2(Props.MAX_SIZE, Props.MAX_SIZE))
	out["size"] = sz[0] if not sz.is_empty() else Vector2(60.0, 40.0)
	var cut := Props.word(p.get("cut"), "straight").strip_edges().to_lower()
	out["cut"] = cut if CUTS.has(cut) else "straight"
	out["count"] = int(Props._num(p.get("stripes"), 0.0, 0.0, float(STRIPES_MOST)))
	var other := Props.word(p.get("base"), "").strip_edges()
	out["base"] = other if mats.has(other) else ""


## A piece of cloth as it hangs at rest, upright in its x and y and facing +z: held by its side, its hoist runs down from its
## place and it goes out along +x; held any other way, its place is the middle of its top edge. Striped, its other stripes are a
## second geometry of the material `base`.
static func made(p: PropPart) -> Array:
	var held := String(p.cloth.get("held", "top"))
	var size := (p.size as Vector2) * 0.01
	var cells: Vector2i = CELLS[held]
	var scallops := maxi(2, roundi(size.x / maxf(size.y, 0.001) * 0.8)) if p.cut == "scallop" else 0
	if scallops > 0:
		cells.x = scallops * 3
	if p.cut == "swallowtail" and held == "side":
		cells.y = 2
	elif p.cut in ["swallowtail", "point"] and held != "side":
		cells.x = 2
	if p.count > 1:
		cells.x = maxi(ceili(float(cells.x) / p.count), 1) * p.count
	cells = cells.min(Vector2i(CELLS_MOST * 3, CELLS_MOST))
	var stripes: Array[Props.Tris] = [Props.Tris.new(), Props.Tris.new()]
	for i in cells.x:
		var g := stripes[(i * p.count / cells.x) % 2 if p.count > 1 and not p.base.is_empty() else 0]
		for j in cells.y:
			var at: Array[Vector3] = []
			var uv: Array[Vector2] = []
			for c: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var f := Vector2(c) / Vector2(cells)
				var q := _cut(f, held, p.cut, scallops) * size
				at.append(Vector3(q.x, -q.y, 0.0))
				uv.append(Vector2(f.x, 1.0 - f.y))
			for n: Vector3 in [Vector3.BACK, Vector3.FORWARD]:
				for t: Vector3i in [Vector3i(0, 1, 2), Vector3i(0, 2, 3)]:
					if (at[t.y] - at[t.x]).cross(at[t.z] - at[t.x]).length() < 1e-12:
						continue
					g.tri(at[t.x], at[t.y], at[t.z], n, n, n, uv[t.x], uv[t.y], uv[t.z], Vector2(uv[t.x].y, 0.0),
						Vector2(uv[t.y].y, 0.0), Vector2(uv[t.z].y, 0.0))
	var out: Array = []
	for k in 2:
		if not stripes[k].v.is_empty():
			stripes[k].measure()
			stripes[k].hold = Vector3.ZERO
			out.append({"geo": stripes[k], "material": p.base} if k == 1 else {"geo": stripes[k]})
	return out


# Where the place [param f] across and down a whole piece (0 to 1 each) lies once it is cut, in shares of its size.
static func _cut(f: Vector2, held: String, cut: String, scallops: int) -> Vector2:
	var side := held == "side"
	var out := f.x if side else f.y          # how far it is from where it is held
	var across := f.y if side else f.x
	match cut:
		"swallowtail":
			out *= 1.0 - TAIL * (1.0 - absf(2.0 * across - 1.0))
		"point":
			across = 0.5 + (across - 0.5) * (1.0 - out)
		"scallop":
			out *= 1.0 - SCALLOP * (1.0 - absf(sin(PI * across * float(scallops))))
	# (a flag's hoist is sunk a hair into its pole)
	return Vector2(maxf(out, 0.004), across) if side else Vector2(across - 0.5, out)


## Where the part whose geometry is [param geos] is held, for a shape of any other kind: its left edge's top, or its top's middle.
static func hold(geos: Array, cloth: Dictionary) -> void:
	for e: Dictionary in geos:
		var g: Props.Tris = e["geo"]
		if g.hold != Vector3.INF or g.v.is_empty():
			continue
		var box := Props._bounds_of(g)
		g.hold = Vector3(box.position.x if String(cloth["held"]) == "side" else box.get_center().x, box.end.y, box.get_center().z)


## Material [param mat] of a part of cloth [param cloth] told how it moves: [param box] its geometry's own box, [param xf] where
## its first copy stands in its mesh.
static func told(mat: ShaderMaterial, cloth: Dictionary, box: AABB, xf: Transform3D) -> void:
	var held := int(HELD[String(cloth["held"])])
	var s := xf.basis.get_scale()
	var far := box.size.x * s.x if held == 1 else box.size.y * s.y
	var wide := box.size.y * s.y if held == 1 else box.size.x * s.x
	mat.set_shader_parameter("cloth", Vector4(held, maxf(far, 1e-4), maxf(wide, 1e-4), cloth["stiff"]))
	var n := (xf.basis * Vector3.BACK).normalized()
	mat.set_shader_parameter("cloth_face", Vector4(n.x, n.y, n.z, 1.0 if cloth["against"] else 0.0))


## The cloths of a built prop's meshes [param meshes] ([method InstancedProps.meshes_of]), each `{lo, hi, hold, of, faces}` in the
## thing's own space (m).
static func of(meshes: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for m: Dictionary in meshes:
		var said: Variant = (m["material"] as ShaderMaterial).get_shader_parameter("cloth")
		if not said is Vector4 or (said as Vector4).x < 0.5:
			continue
		var xf: Transform3D = m["xform"]
		var arrays := MadeOf.arrays(m["mesh"] as Mesh, 0)
		var mids: PackedFloat32Array = arrays[Mesh.ARRAY_CUSTOM0]
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var box := AABB(xf * v[0], Vector3.ZERO)
		for p in v:
			box = box.expand(xf * p)
		var k := xf.basis.get_scale().x
		var by: Vector4 = said
		out.append({"lo": box.position - Vector3.ONE * 1e-4 * k, "hi": box.end + Vector3.ONE * 1e-4 * k,
			"hold": xf * Vector3(mids[0], mids[1], mids[2]), "of": Vector4(by.x, by.y * k, by.z * k, by.w),
			"faces": (m["material"] as ShaderMaterial).get_shader_parameter("cloth_face")})
	return out


## The materials under [param node] - copies of a prop of meshes [param meshes] - told its cloth where it is seen small, and
## whether its copies stand on ground bent through space ([param bent], their numbers [method turned]).
static func tell_far(node: Node, meshes: Array[Dictionary], bent := false) -> void:
	var cloths := of(meshes)
	if cloths.is_empty():
		return
	for mat in CityLights.mats_of(node):
		if bent:
			mat.set_shader_parameter("cloth_turned", true)
		if mat.shader != TieredProps.FAR_SHADER:
			continue
		var n := mini(cloths.size(), FAR_MOST)
		mat.set_shader_parameter("cloths", n)
		for k: String in ["lo", "hi", "hold"]:
			var places := PackedVector3Array()
			for i in FAR_MOST:
				places.append(cloths[mini(i, n - 1)][k])
			mat.set_shader_parameter("cloth_" + k, places)
		for k: String in ["of", "faces"]:
			var numbers := PackedVector4Array()
			for i in FAR_MOST:
				numbers.append(cloths[mini(i, n - 1)][k])
			mat.set_shader_parameter("cloth_" + k, numbers)


## The numbers of copies [param copies], each told in its last digits how far the copy is turned over the level ground ([param
## copies] standing on it yet, before it is bent): a number still, as even as it was.
static func turned(copies: InstancedProps.Copies) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in copies.count():
		var x: Vector3 = copies.xforms[i].basis.x
		out.append(with_turn(copies.own[i], atan2(-x.z, x.x)))
	return out


## Number [param own] (0 to 1) holding turn [param yaw] (radians about the upright) in its last digits.
static func with_turn(own: float, yaw: float) -> float:
	var at := floorf(fposmod(yaw / TAU, 1.0) * TURNS)
	return (clampf(floorf(own * TURNS), 0.0, TURNS - 1.0) + minf(at, TURNS - 1.0) / TURNS) / TURNS
