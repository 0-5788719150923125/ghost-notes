extends RefCounted
class_name FigureBuild

## FigureBuild - a 3D figure built from its spec (a figure's `figure.json`): its joints at rest ([method FigureBody.rest_of])
## and its pieces, each a sculpt of one color (Props' `sculpt` strokes, centimeters, facing +z with its own left at +x)
## skinned to the joints it names by how near each is (`blend` centimeters of give between them). One Skeleton3D, every
## piece a MeshInstance3D on it, drawn in flat color and ink (shaders/figure_cel.gdshader, its outline
## shaders/figure_ink.gdshader), cut as a woodblock is on where each vertex is at rest (CUSTOM0).
##
## A piece drawn on one side (`side: "l"`) is built again mirrored for the other. A hand has a piece for each shape it takes
## (`hand: "fist"`), shown only while its hand takes that shape ([method pose]). A head carries its painted face (`face`, a
## picture in the figure's folder) laid on from the front over `face_box` ([x0, y0, x1, y1] centimeters), the sides its own color;
## a stand-in's (`turn_lines`) only lines that show which way it turns.
## A piece's `marks` are patches of another color on it (`at` centimeters at rest, `r` round, `color`), riding it as it moves.
## A cloth that hangs (`drape`: each limb it lies over and how far out from its bone, centimeters) follows only the joints it
## names and is pushed out over those limbs as they move into it (shaders/figure_drape.gdshaderinc): an arm lifts it from
## inside, never comes through it.
##
## Built on a worker: nothing here needs the tree. Probe: tests/world/figure_probe.gd.

const CEL := "res://shaders/figure_cel.gdshader"
const INK := "res://shaders/figure_ink.gdshader"
## How many joints a vertex follows at most, and how many limbs a hanging cloth lies over (figure_drape.gdshaderinc's DRAPE_MOST).
const BONES_PER := 4
const DRAPE_MOST := 4
## How many marks a piece carries (figure_cel.gdshader's MARKS_MOST).
const MARKS_MOST := 4
## Where a face picture gives way to its head's own color: how far its surface faces forward at rest (the z of its normal).
const FACE_EDGE := Vector2(0.12, 0.42)
## The ink's width in pixels at the stage's height (1080), and how far down a shade is (its color times this).
const INK_PX := 3.0
const SHADE := Color(0.62, 0.5, 0.48)
## A stand-in's shade ([method plain]).
const PLAIN_SHADE := Color(0.8, 0.8, 0.82)


## The figure [param spec] built, its pictures read from [param folder]: `{node, skeleton, rest, hands, inks, drapes}` - `hands`
## each hand's MeshInstance3Ds by shape, `inks` the outline materials, `drapes` each hanging cloth's materials and the limbs it
## lies over. Its feet stand on the origin, meters.
static func build(spec: Dictionary, folder: String) -> Dictionary:
	var rest := FigureBody.rest_of(spec.get("joints", {}) as Dictionary)
	var node := Node3D.new()
	node.name = String(spec.get("name", "Figure"))
	var sk := Skeleton3D.new()
	sk.name = "Skeleton"
	node.add_child(sk)
	var skin := Skin.new()
	for j: String in FigureBody.ORDER:
		if not rest.has(j):
			continue
		var up := String(FigureBody.joint(j, "parent", ""))
		var i := sk.add_bone(j)
		var at: Vector3 = rest[j]
		if not up.is_empty() and sk.find_bone(up) >= 0:
			sk.set_bone_parent(i, sk.find_bone(up))
			at -= rest[up]
		sk.set_bone_rest(i, Transform3D(Basis(), at / 100.0))
		skin.add_named_bind(j, Transform3D(Basis(), -(rest[j] as Vector3) / 100.0))
	sk.reset_bone_poses()
	var ink := ShaderMaterial.new()
	ink.shader = load(INK)
	ink.set_shader_parameter("ink", Color(String(spec.get("ink", "#2c261e"))))
	ink.set_shader_parameter("px", INK_PX)
	var hands := {"hand_l": {}, "hand_r": {}}
	var inks: Array = [ink]
	var drapes: Array = []
	var pieces: Array = []
	for p: Variant in (spec.get("pieces", []) as Array):
		if not (p is Dictionary):
			continue
		pieces.append(p)
		if String((p as Dictionary).get("side", "")) == "l":
			pieces.append(mirrored_piece(p as Dictionary))
	for p: Dictionary in pieces:
		var mi := _piece(p, rest, sk, folder)
		if mi == null:
			continue
		mi.skin = skin
		var mat := mi.get_surface_override_material(0) as ShaderMaterial
		mat.next_pass = ink
		if p.get("drape") is Dictionary:
			mat.next_pass = ink.duplicate()
			inks.append(mat.next_pass)
			drapes.append({"mats": [mat, mat.next_pass], "limbs": p["drape"]})
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if p.has("hand"):
			var hand := "hand_r" if String(p.get("side", "l")) == "r" else "hand_l"
			var by: Dictionary = hands[hand]
			by[String(p["hand"])] = mi
			mi.visible = String(p["hand"]) == "relaxed"
	var fig := {"node": node, "skeleton": sk, "rest": rest, "hands": hands, "inks": inks, "drapes": drapes}
	pose(fig, {}, {})
	return fig


## Figure [param fig] ([method build]) posed: each joint turned as [param turns] says ([method FigureBody.pose]; one it leaves out
## as built) and each hand shown in its shape in [param hand_shapes] (`{hand_l: "fist"}`; relaxed where it has no such piece).
static func pose(fig: Dictionary, turns: Dictionary, hand_shapes: Dictionary) -> void:
	var sk: Skeleton3D = fig["skeleton"]
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, turns.get(sk.get_bone_name(i), Quaternion.IDENTITY))
	for hand: Variant in (fig["hands"] as Dictionary):
		var by: Dictionary = (fig["hands"] as Dictionary)[hand]
		var shape := String(hand_shapes.get(hand, "relaxed"))
		if not by.has(shape):
			shape = "relaxed"
		for s: Variant in by:
			var mi := by[s] as MeshInstance3D
			mi.visible = String(s) == shape and not mi.has_meta(&"hidden")
	if (fig["drapes"] as Array).is_empty():
		return
	var rest: Dictionary = fig["rest"]
	var f := FigureBody.frames(rest, turns)
	for d: Dictionary in fig["drapes"]:
		var a := PackedVector3Array()
		var b := PackedVector3Array()
		var r := PackedFloat32Array()
		for j: Variant in (d["limbs"] as Dictionary):
			var nxt := String(FigureBody.joint(String(j), "next", ""))
			if not (f.has(j) and f.has(nxt)) or a.size() >= DRAPE_MOST:
				continue
			a.append((f[j] as Transform3D).origin / 100.0)
			b.append((f[nxt] as Transform3D).origin / 100.0)
			r.append(float((d["limbs"] as Dictionary)[j]) / 100.0)
		a.resize(DRAPE_MOST)
		b.resize(DRAPE_MOST)
		var n := r.size()
		r.resize(DRAPE_MOST)
		for m: ShaderMaterial in d["mats"]:
			m.set_shader_parameter("drape_n", n)
			m.set_shader_parameter("drape_a", a)
			m.set_shader_parameter("drape_b", b)
			m.set_shader_parameter("drape_r", r)


## Figure [param fig] ([method build]) drawn as a stand-in a painter paints over: uncut, its shade a light gray, and only its
## pieces named in [param shown] where that is not empty (a head alone).
static func plain(fig: Dictionary, shown: PackedStringArray = PackedStringArray()) -> void:
	var todo: Array[Node] = [fig["node"] as Node]
	while not todo.is_empty():
		var n: Node = todo.pop_back()
		todo.append_array(n.get_children())
		if not (n is MeshInstance3D):
			continue
		var mi := n as MeshInstance3D
		if not shown.is_empty() and not shown.has(String(mi.name)):
			mi.visible = false
			mi.set_meta(&"hidden", true)
		var m := mi.get_surface_override_material(0) as ShaderMaterial
		if m != null:
			m.set_shader_parameter("carve", 0.0)
			m.set_shader_parameter("hatch", 0.0)
			m.set_shader_parameter("shade", PLAIN_SHADE)


## Piece [param p] drawn on its left, mirrored onto its right: every point across x, every joint it follows the other side's.
static func mirrored_piece(p: Dictionary) -> Dictionary:
	var out := p.duplicate(true)
	out["side"] = "r"
	out["name"] = String(p.get("name", "")) + "_r"
	var bones: Array = []
	for b: Variant in (p.get("bones", []) as Array):
		bones.append(FigureBody.mirrored(String(b)))
	out["bones"] = bones
	for s: Variant in (out.get("strokes", []) as Array):
		for q: Variant in ((s as Dictionary).get("points", []) as Array):
			(q as Array)[0] = -float((q as Array)[0])
	return out


## Where each of [param verts] (centimeters) follows the joints [param segs] (`[from, to, bone]` each, a joint's piece and its
## bone's index): the [constant BONES_PER] nearest, each by how much nearer it is than the rest, over [param blend] centimeters of
## give. `[bones, weights]`, [constant BONES_PER] to a vertex.
static func weights(verts: PackedVector3Array, segs: Array, blend: float) -> Array:
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	var n := mini(segs.size(), BONES_PER)
	bones.resize(verts.size() * BONES_PER)
	ws.resize(verts.size() * BONES_PER)
	var d := PackedFloat32Array()
	d.resize(segs.size())
	for vi in verts.size():
		var v := verts[vi]
		var least := INF
		for si in segs.size():
			var s: Array = segs[si]
			d[si] = _to_segment(v, s[0], s[1])
			least = minf(least, d[si])
		var taken := PackedInt32Array()
		var total := 0.0
		for k in BONES_PER:
			var best := -1
			for si in segs.size():
				if not taken.has(si) and (best < 0 or d[si] < d[best]):
					best = si
			var w := 0.0
			var b := 0
			if k < n and best >= 0:
				taken.append(best)
				b = int((segs[best] as Array)[2])
				w = exp(-(d[best] - least) / maxf(blend, 0.01))
			bones[vi * BONES_PER + k] = b
			ws[vi * BONES_PER + k] = w
			total += w
		for k in BONES_PER:
			ws[vi * BONES_PER + k] /= total
	return [bones, ws]


# Piece [param p] built: its sculpt meshed through Props, skinned to its bones, colored. Null where it builds nothing.
static func _piece(p: Dictionary, rest: Dictionary, sk: Skeleton3D, folder: String) -> MeshInstance3D:
	var thing := {"name": String(p.get("name", "piece")), "parts": [{"shape": "sculpt", "material": "m",
		"mirror": bool(p.get("mirror", false)), "strokes": p.get("strokes", [])}]}
	var safe := Props.sanitize({"things": [thing], "materials": {"m": {"color": "#808080"}}}, [])
	if (safe["things"] as Array).is_empty():
		return null
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 0, true)
	var root: Node = b["node"]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	for m: Variant in (b["meshes"] as Array):
		var mi := m as MeshInstance3D
		var t := mi.transform
		var up := mi.get_parent()
		while up != null and up != root and up is Node3D:
			t = (up as Node3D).transform * t
			up = up.get_parent()
		for s in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ns: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var idx: Variant = arr[Mesh.ARRAY_INDEX]
			if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
				for i: int in idx:
					verts.append(t * vs[i])
					normals.append((t.basis * ns[i]).normalized())
			else:
				for i in vs.size():
					verts.append(t * vs[i])
					normals.append((t.basis * ns[i]).normalized())
	root.free()
	if verts.is_empty():
		return null
	var cm := PackedVector3Array()
	cm.resize(verts.size())
	for i in verts.size():
		cm[i] = verts[i] * 100.0
	var segs: Array = []
	for bone: Variant in (p.get("bones", []) as Array):
		var j := String(bone)
		var bi := sk.find_bone(j)
		if bi < 0 or not rest.has(j):
			continue
		var nxt := String(FigureBody.joint(j, "next", ""))
		var to: Vector3 = rest.get(nxt, rest.get(j + "_tip", rest[j]))
		segs.append([rest[j], to, bi])
	if segs.is_empty():
		return null
	var w := weights(cm, segs, float(p.get("blend", 3.0)))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = w[0]
	arrays[Mesh.ARRAY_WEIGHTS] = w[1]
	var at_rest := PackedFloat32Array()
	at_rest.resize(verts.size() * 3)
	for i in verts.size():
		at_rest[i * 3] = verts[i].x
		at_rest[i * 3 + 1] = verts[i].y
		at_rest[i * 3 + 2] = verts[i].z
	arrays[Mesh.ARRAY_CUSTOM0] = at_rest
	var mat := ShaderMaterial.new()
	mat.shader = load(CEL)
	mat.set_shader_parameter("color", Color(String(p.get("color", "#808080"))))
	mat.set_shader_parameter("shade", SHADE)
	var marks: Array = p.get("marks", []) if p.get("marks") is Array else []
	if not marks.is_empty():
		var at := PackedVector3Array()
		var r := PackedFloat32Array()
		var colors := PackedColorArray()
		for m: Variant in marks.slice(0, MARKS_MOST):
			if m is Dictionary and (m as Dictionary).get("at") is Array:
				var a: Array = (m as Dictionary)["at"]
				at.append(Vector3(float(a[0]), float(a[1]), float(a[2])) / 100.0)
				r.append(float((m as Dictionary).get("r", 3.0)) / 100.0)
				colors.append(Color(String((m as Dictionary).get("color", "#808080"))))
		var n := at.size()
		at.resize(MARKS_MOST)
		r.resize(MARKS_MOST)
		colors.resize(MARKS_MOST)
		mat.set_shader_parameter("marks_n", n)
		mat.set_shader_parameter("mark_at", at)
		mat.set_shader_parameter("mark_r", r)
		mat.set_shader_parameter("mark_color", colors)
	var shown := false
	if p.get("face") is String and p.get("face_box") is Array:
		var img := Image.load_from_file(folder.path_join(String(p["face"])))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			mat.set_shader_parameter("face", ImageTexture.create_from_image(img))
			mat.set_shader_parameter("has_face", true)
			shown = true
	if bool(p.get("turn_lines", false)) and p.get("face_box") is Array:
		mat.set_shader_parameter("turn_lines", true)
		shown = true
	if shown:
		var box: Array = p["face_box"]
		var uv := PackedVector2Array()
		var uv2 := PackedVector2Array()
		uv.resize(cm.size())
		uv2.resize(cm.size())
		for i in cm.size():
			uv[i] = Vector2((cm[i].x - float(box[0])) / (float(box[2]) - float(box[0])),
				(float(box[3]) - cm[i].y) / (float(box[3]) - float(box[1])))
			uv2[i] = Vector2(smoothstep(FACE_EDGE.x, FACE_EDGE.y, normals[i].z), 0.0)
		arrays[Mesh.ARRAY_TEX_UV] = uv
		arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = String(p.get("name", "piece"))
	mi.mesh = mesh
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _to_segment(v: Vector3, a: Vector3, b: Vector3) -> float:
	var ab := b - a
	var l := ab.length_squared()
	if l < 0.0001:
		return v.distance_to(a)
	return v.distance_to(a + ab * clampf((v - a).dot(ab) / l, 0.0, 1.0))
