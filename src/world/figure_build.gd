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
## A piece's `marks` are patches of another color on it (`at` centimeters at rest, `r` round or `size` an oval, `color`, `ragged`
## its edge), drawn crisp and riding it as it moves.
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
## How near two points of a piece's surface are taken to be one (meters): the sculpt's triangles each carry their own corners.
const WELD := 0.00001
## How many marks a piece carries (figure_cel.gdshader's MARKS_MOST).
const MARKS_MOST := 8
## Where a face picture gives way to its head's own color: how far its surface faces forward at rest (the z of its normal).
const FACE_EDGE := Vector2(0.12, 0.42)
## The ink's width in pixels at the stage's height (1080), and how far down a shade is (its color times this).
const INK_PX := 3.0
const SHADE := Color(0.62, 0.5, 0.48)
## A stand-in's shade ([method plain]).
const PLAIN_SHADE := Color(0.8, 0.8, 0.82)


## The figure [param written] built, its pictures read from [param folder]: `{node, skeleton, rest, hands, inks, drapes, wears}` -
## `hands` each hand's MeshInstance3Ds by shape, `inks` the outline materials, `drapes` each hanging cloth's materials and the
## limbs it lies over, `wears` what it wears by slot ([FigureWear], what could not be put on in `wear_errors`). Its feet stand on
## the origin, meters. A piece made from a form ([FigureForm]) is made before it is built.
static func build(written: Dictionary, folder: String) -> Dictionary:
	var spec := FigureForm.expanded(written)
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
		var up := FigureBody.parent_in(j, rest)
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
	var face_of: Dictionary = spec.get("face", {}) if spec.get("face") is Dictionary else {}
	for p: Dictionary in pieces:
		var mi := _piece(p, rest, sk, folder, face_of)
		if mi == null:
			continue
		mi.skin = skin
		var mat := mi.get_surface_override_material(0) as ShaderMaterial
		mat.next_pass = ink
		if p.get("drape") is Dictionary:
			mat.next_pass = PropBuilds.material_copy(ink)
			inks.append(mat.next_pass)
			drapes.append({"mats": [mat, mat.next_pass], "limbs": p["drape"]})
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if p.has("hand"):
			var hand := "hand_r" if String(p.get("side", "l")) == "r" else "hand_l"
			var by: Dictionary = hands[hand]
			by[String(p["hand"])] = mi
			mi.visible = String(p["hand"]) == "relaxed"
	var face: Dictionary = spec.get("face", {}) if spec.get("face") is Dictionary else {}
	var shaped: Array = []
	for mi: Node in sk.get_children():
		var am := (mi as MeshInstance3D).mesh as ArrayMesh if mi is MeshInstance3D else null
		if am != null and am.get_blend_shape_count() > 0:
			shaped.append(mi)
	if not face.is_empty():
		for side: String in ["_l", "_r"]:
			if rest.has("eye" + side):
				var e := _part("eye" + side, FigureFace.ball(face, rest["eye" + side]), "eye" + side, sk, skin, ink, true)
				sk.add_child(e)
				e.skeleton = NodePath("..")
			if rest.has("lid" + side) and rest.has("eye" + side):
				var lid := _part("lid" + side, FigureFace.lid(face, rest["eye" + side]), "lid" + side, sk, skin, ink, false)
				var lm := lid.get_surface_override_material(0) as ShaderMaterial
				lm.set_shader_parameter("color", Color(String((face.get("lids", {}) as Dictionary).get("color", "#d8b49a"))
					if face.get("lids") is Dictionary else "#d8b49a"))
				sk.add_child(lid)
				lid.skeleton = NodePath("..")
	var fig := {"node": node, "skeleton": sk, "rest": rest, "hands": hands, "inks": inks, "drapes": drapes,
		"fingers": sk.find_bone("index_1_l") >= 0, "face": face, "shaped": shaped, "cut": bool(spec.get("cut", true)),
		"wears": {}}
	if not bool(spec.get("cut", true)):
		uncut(fig)
	if spec.get("wears") is Array and not (spec["wears"] as Array).is_empty():
		fig["wear_errors"] = FigureWear.put_on(fig, spec, spec["wears"])
	if spec.get("look") is String and FigureLook.LOOKS.has(String(spec["look"])):
		FigureLook.apply(fig, String(spec["look"]))
	pose(fig, {}, {})
	return fig


## Figure [param fig] ([method build]) drawn clean: flat color and its one shade, never gouged or hatched as a woodblock is.
static func uncut(fig: Dictionary) -> void:
	for n: Node in (fig["skeleton"] as Node).get_children():
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		var m := mi.get_surface_override_material(0) as ShaderMaterial
		if m != null:
			m.set_shader_parameter("carve", 0.0)
			m.set_shader_parameter("hatch", 0.0)


## Figure [param fig] ([method build]) standing as one moment: each joint turned as [param turns] says (from rest; the jaw and
## lids as its face's channels [param face] say unless [param turns] names them, [method FigureFace.face_turns]), each hand in its
## shape in [param hands] ([method pose]), its face's shapes weighed, and its node at [param at] (meters) with its hips [param
## root] centimeters from their place.
static func stand(fig: Dictionary, turns: Dictionary, hands: Dictionary, face: Dictionary, root: Vector3,
	at := Vector3.ZERO) -> void:
	var got := FigureFace.face_turns(fig.get("face", {}) as Dictionary, face)
	var all := turns.duplicate()
	all.merge(got[0] as Dictionary, false)
	pose(fig, all, hands)
	shape(fig, got[1])
	(fig["node"] as Node3D).position = at + root / 100.0


## Figure [param fig]'s face set: each shape its pieces have weighed as [param weights] says (`{name: 0..1}`, [method
## FigureFace.shapes_of]; one it leaves out at 0). A name no piece has is left alone.
static func shape(fig: Dictionary, weights: Dictionary) -> void:
	for n: Variant in (fig.get("shaped", []) as Array):
		var mi := n as MeshInstance3D
		var am := mi.mesh as ArrayMesh
		for i in am.get_blend_shape_count():
			mi.set_blend_shape_value(i, float(weights.get(String(am.get_blend_shape_name(i)), 0.0)))


## Figure [param fig] ([method build]) posed: each joint turned as [param turns] says ([method FigureBody.pose]; one it leaves out
## as built) and each hand in its shape in [param hand_shapes] (`{hand_l: "fist"}`, relaxed where it says none): a hand with
## fingers curls them ([method FigureBody.hand_turns]; a finger [param turns] names is turned as it says), one without shows its
## piece for that shape (relaxed where it has no such piece).
static func pose(fig: Dictionary, turns: Dictionary, hand_shapes: Dictionary) -> void:
	var sk: Skeleton3D = fig["skeleton"]
	var all := turns
	if bool(fig.get("fingers", false)):
		all = turns.duplicate()
		for hand: String in ["hand_l", "hand_r"]:
			var shaped := FigureBody.hand_turns(String(hand_shapes.get(hand, "relaxed")), hand)
			for j: Variant in shaped:
				if not all.has(j):
					all[j] = shaped[j]
	for i in sk.get_bone_count():
		sk.set_bone_pose_rotation(i, all.get(sk.get_bone_name(i), Quaternion.IDENTITY))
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
			var nxt := FigureBody.next_in(String(j), rest)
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
	for k: String in ["moves", "binds", "tints", "marks"]:
		for r: Variant in (out.get(k, []) as Array if out.get(k) is Array else []):
			if not (r is Dictionary):
				continue
			var rd: Dictionary = r
			for f: String in ["at", "move"]:
				if rd.get(f) is Array and (rd[f] as Array).size() >= 3:
					(rd[f] as Array)[0] = -float((rd[f] as Array)[0])
			if rd.has("joint"):
				rd["joint"] = FigureBody.mirrored(String(rd["joint"]))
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
			d[si] = v.distance_to(Geometry3D.get_closest_point_to_segment(v, s[0], s[1]))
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


## How concave a mesh is at each of its points [param cm] (normals [param normals], triangles [param index]): the mean of how far
## each point's neighbors stand along its normal, each by the edge's length - 0 on a flat or rounded-out surface, toward 1 in a
## fold's valley. The ink at creases ([constant CEL]'s `crease`).
static func creases(cm: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array) -> PackedFloat32Array:
	var sum := PackedFloat32Array()
	var n := PackedFloat32Array()
	sum.resize(cm.size())
	n.resize(cm.size())
	for t in range(0, index.size() - 2, 3):
		for e in 3:
			var a := index[t + e]
			var b := index[t + (e + 1) % 3]
			var d := cm[b] - cm[a]
			var len := d.length()
			if len < 1e-6:
				continue
			sum[a] += normals[a].dot(d) / len
			n[a] += 1.0
			sum[b] -= normals[b].dot(d) / len
			n[b] += 1.0
	var out := PackedFloat32Array()
	out.resize(cm.size())
	for i in cm.size():
		out[i] = maxf(sum[i] / maxf(n[i], 1.0), 0.0)
	return out


## Weights [param w] (`[bones, weights]`, [method weights]) of piece [param p]'s points [param cm] given to what made them: a
## point made mostly by a stroke that names its `bone` follows that bone (its mirror's on the right of a mirrored piece), as far
## as that stroke is nearer it than any other, over the piece's `blend` - a shoulder's cap moves with the arm, not the chest.
static func stroke_bones(p: Dictionary, cm: PackedVector3Array, w: Array, sk: Skeleton3D, both: bool) -> Array:
	var strokes: Array = p.get("strokes", []) if p.get("strokes") is Array else []
	var named := false
	for st: Variant in strokes:
		named = named or (st is Dictionary and (st as Dictionary).get("bone") is String)
	if not named or cm.is_empty():
		return w
	var box := AABB(cm[0], Vector3.ZERO)
	for v in cm:
		box = box.expand(v)
	var ds: Array = []
	for st: Variant in strokes:
		if not (st is Dictionary) or bool((st as Dictionary).get("carve", false)):
			continue
		var f := Props.field_of([st], both)
		if f.is_empty():
			continue
		ds.append([String((st as Dictionary).get("bone", "")), Props._sample(f, Props._near(f, box.grow(1.0)), cm)])
	var blend := maxf(float(p.get("blend", 3.0)), 0.5)
	var bones: PackedInt32Array = w[0]
	var ws: PackedFloat32Array = w[1]
	for vi in cm.size():
		var first := -1
		var d1 := INF
		var d2 := INF
		for si in ds.size():
			var dv: float = (ds[si][1] as PackedFloat32Array)[vi]
			if dv < d1:
				d2 = d1
				d1 = dv
				first = si
			elif dv < d2:
				d2 = dv
		if first < 0 or String(ds[first][0]).is_empty():
			continue
		var name := String(ds[first][0])
		if both and cm[vi].x < 0.0:
			name = FigureBody.mirrored(name)
		var bi := sk.find_bone(name)
		if bi < 0:
			continue
		var share := clampf((d2 - d1) / blend, 0.0, 1.0) if d2 < INF else 1.0
		if share <= 0.0:
			continue
		var o := vi * BONES_PER
		var slot := -1
		var low := 0
		for k in BONES_PER:
			ws[o + k] *= 1.0 - share
			if bones[o + k] == bi:
				slot = k
			if ws[o + k] < ws[o + low]:
				low = k
		if slot < 0:
			slot = low
			bones[o + slot] = bi
			ws[o + slot] = 0.0
		ws[o + slot] += share
		var total := 0.0
		for k in BONES_PER:
			total += ws[o + k]
		for k in BONES_PER:
			ws[o + k] /= maxf(total, 1e-6)
	return [bones, ws]


# Piece [param p] built: its sculpt meshed through Props, moved by its `moves`, skinned to its bones (and its `binds`), tinted by
# its `tints`, colored, and given its face's shapes where it is a head (`fit` "head"). Null where it builds nothing.
static func _piece(p: Dictionary, rest: Dictionary, sk: Skeleton3D, folder: String, face: Dictionary = {}) -> MeshInstance3D:
	var surf := _surface(p)
	if surf.is_empty():
		return null
	var verts: PackedVector3Array = (surf[0] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (surf[1] as PackedVector3Array).duplicate()
	var index: PackedInt32Array = surf[2]
	var cm := PackedVector3Array()
	cm.resize(verts.size())
	for i in verts.size():
		cm[i] = verts[i] * 100.0
	var both := bool(p.get("mirror", false))
	if p.get("moves") is Array and not (p["moves"] as Array).is_empty():
		var moved := FigureFace.shaped(cm, FigureFace.moves_of(p["moves"], both))
		normals = _renormal(normals, index, cm, moved)
		cm = moved
		for i in verts.size():
			verts[i] = cm[i] / 100.0
	var segs: Array = []
	for bone: Variant in (p.get("bones", []) as Array):
		var j := String(bone)
		var bi := sk.find_bone(j)
		if bi < 0 or not rest.has(j):
			continue
		var nxt := FigureBody.next_in(j, rest)
		var to: Vector3 = rest.get(nxt, rest.get(j + "_tip", rest[j]))
		segs.append([rest[j], to, bi])
	if segs.is_empty():
		return null
	var skin_key := hash([_surface_key(p), p.get("moves", []), segs, float(p.get("blend", 3.0))])
	var w: Array = _held(skin_key, func() -> Array:
		return stroke_bones(p, cm, weights(cm, segs, float(p.get("blend", 3.0))), sk, both))
	w = [(w[0] as PackedInt32Array).duplicate(), (w[1] as PackedFloat32Array).duplicate()]
	if p.get("binds") is Array:
		FigureFace.binds(cm, w[0], w[1], _both_sides(p["binds"], both), func(j: String) -> int: return sk.find_bone(j))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = w[0]
	arrays[Mesh.ARRAY_WEIGHTS] = w[1]
	arrays[Mesh.ARRAY_INDEX] = index
	var tinted: bool = p.get("tints") is Array and not (p["tints"] as Array).is_empty()
	if tinted:
		arrays[Mesh.ARRAY_COLOR] = FigureFace.tinted(cm, _both_sides(p["tints"], both))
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
	mat.set_shader_parameter("tinted", tinted)
	var marks: Array = p.get("marks", []) if p.get("marks") is Array else []
	if not marks.is_empty():
		var at := PackedVector3Array()
		var size := PackedVector3Array()
		var ragged := PackedFloat32Array()
		var colors := PackedColorArray()
		for m: Variant in marks.slice(0, MARKS_MOST):
			if m is Dictionary and (m as Dictionary).get("at") is Array:
				var d: Dictionary = m
				var a: Array = d["at"]
				at.append(Vector3(float(a[0]), float(a[1]), float(a[2])) / 100.0)
				var r := float(d.get("r", 3.0))
				var s: Variant = d.get("size")
				size.append((Vector3(float(s[0]), float(s[1]), float(s[2])) if s is Array and (s as Array).size() == 3
					else Vector3(r, r, r)).max(Vector3.ONE * 0.05) / 100.0)
				ragged.append(clampf(float(d.get("ragged", 1.0)), 0.0, 1.0))
				colors.append(Color(String(d.get("color", "#808080"))))
		var n := at.size()
		at.resize(MARKS_MOST)
		size.resize(MARKS_MOST)
		ragged.resize(MARKS_MOST)
		colors.resize(MARKS_MOST)
		mat.set_shader_parameter("marks_n", n)
		mat.set_shader_parameter("mark_at", at)
		mat.set_shader_parameter("mark_size", size)
		mat.set_shader_parameter("mark_ragged", ragged)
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
	# (how concave each point is, for the ink at creases; and, where a face is drawn on, how far forward it faces)
	var uv2 := PackedVector2Array()
	uv2.resize(cm.size())
	var folds := creases(cm, normals, index)
	for i in cm.size():
		uv2[i] = Vector2(0.0, folds[i])
	if shown:
		var box: Array = p["face_box"]
		var uv := PackedVector2Array()
		uv.resize(cm.size())
		for i in cm.size():
			uv[i] = Vector2((cm[i].x - float(box[0])) / (float(box[2]) - float(box[0])),
				(float(box[3]) - cm[i].y) / (float(box[3]) - float(box[1])))
			uv2[i].x = smoothstep(FACE_EDGE.x, FACE_EDGE.y, normals[i].z)
		arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	var mesh := ArrayMesh.new()
	# (each shape is written whole, its points where they go: the mesh mixes them over its own by their weights)
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	var shapes: Array = []
	if String(p.get("fit", "")) == "head" and not face.is_empty():
		var by := FigureFace.shapes_of(face)
		var base := hash([_surface_key(p), p.get("moves", [])])
		for k: Variant in by:
			# (each shape made once for this head and these moves: an edit makes again only the shapes it changed)
			var sa: Array = _held(hash([base, by[k]]), func() -> Array:
				var moved := FigureFace.shaped(cm, by[k])
				var sv := PackedVector3Array()
				sv.resize(moved.size())
				for i in moved.size():
					sv[i] = moved[i] / 100.0
				var made := []
				made.resize(Mesh.ARRAY_MAX)
				made[Mesh.ARRAY_VERTEX] = sv
				made[Mesh.ARRAY_NORMAL] = _renormal(normals, index, cm, moved)
				return made)
			mesh.add_blend_shape(String(k))
			shapes.append(sa)
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, shapes, {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mi := MeshInstance3D.new()
	mi.name = String(p.get("name", "piece"))
	mi.mesh = mesh
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# Piece [param p]'s sculpted surface, welded: `[verts, normals, index]` (meters), [] for none. Made once for each way its strokes,
# mirror and detail are written and kept ([method Props.held]), so a figure built again makes only the pieces whose shape
# changed: a move, a tint, a mark, a face shape or a joint changes none.
static func _surface(p: Dictionary) -> Array:
	return _held(_surface_key(p), func() -> Array: return _surface_made(p))


static func _surface_key(p: Dictionary) -> int:
	return hash([p.get("strokes", []), bool(p.get("mirror", false)), float(p.get("detail", 0.0)), p.get("fine", 0.0)])


# What [param make] makes, kept by [param key] ([method Props.held]).
static func _held(key: int, make: Callable) -> Array:
	return Props.held(hash(["figure", key]), make)


static func _surface_made(p: Dictionary) -> Array:
	var part := {"shape": "sculpt", "material": "m", "mirror": bool(p.get("mirror", false)), "strokes": p.get("strokes", [])}
	if p.get("fine") is float or p.get("fine") is int:
		part["fine"] = p["fine"]
	var thing := {"name": String(p.get("name", "piece")), "parts": [part]}
	var safe := Props.sanitize({"things": [thing], "materials": {"m": {"color": "#808080"}}}, [])
	if (safe["things"] as Array).is_empty():
		return []
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], 0, true)
	var root: Node = b["node"]
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var index := PackedInt32Array()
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
			var from := verts.size()
			for i in vs.size():
				verts.append(t * vs[i])
				normals.append((t.basis * ns[i]).normalized())
			if idx is PackedInt32Array and not (idx as PackedInt32Array).is_empty():
				for i: int in idx:
					index.append(from + i)
			else:
				for i in vs.size():
					index.append(from + i)
	root.free()
	if verts.is_empty():
		return []
	var welded := welded(verts, normals, index, float(p.get("detail", 0.0)) / 100.0)
	return [welded[0], welded[1], welded[2]]


## A surface of triangles [param index] over [param verts] (meters) with each point made once: points at one place joined, or,
## where [param cell] (meters) is over zero, every point within one cell of a grid that size joined at their middle, so a piece
## seen small is drawn with fewer (a triangle left with two corners in one place dropped). Points of two [param colors] (one a
## point, where given) stay two, so where one color meets another stays sharp. `[verts, normals, index, colors]`.
static func welded(verts: PackedVector3Array, normals: PackedVector3Array, index: PackedInt32Array, cell := 0.0,
		colors := PackedColorArray()) -> Array:
	var step := cell if cell > 0.0 else WELD
	var colored := colors.size() == verts.size()
	var at := {}
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	var out_c := PackedColorArray()
	var count := PackedInt32Array()
	var remap := PackedInt32Array()
	remap.resize(verts.size())
	for i in verts.size():
		var p := Vector3i((verts[i] / step).round())
		var key := Vector4i(p.x, p.y, p.z, hash(colors[i]) if colored else 0)
		var k: Variant = at.get(key)
		if k == null:
			at[key] = out_v.size()
			remap[i] = out_v.size()
			out_v.append(verts[i])
			out_n.append(normals[i])
			if colored:
				out_c.append(colors[i])
			count.append(1)
		else:
			var j: int = k
			remap[i] = j
			if cell > 0.0:
				out_v[j] += verts[i]
			out_n[j] += normals[i]
			count[j] += 1
	for j in out_v.size():
		if cell > 0.0:
			out_v[j] /= float(count[j])
		out_n[j] = out_n[j].normalized() if out_n[j].length_squared() > 0.0 else Vector3.UP
	var out_i := PackedInt32Array()
	for k in range(0, index.size() - 2, 3):
		var a := remap[index[k]]
		var b := remap[index[k + 1]]
		var c := remap[index[k + 2]]
		if a != b and b != c and a != c:
			out_i.append_array(PackedInt32Array([a, b, c]))
	return [out_v, out_n, out_i, out_c]


# [param normals] as built for [param before], turned as the surface moved to [param after] (both centimeters, [param index] its
# triangles): each vertex's normal moved by how its triangles' own normals moved, so a surface left alone keeps its own.
static func _renormal(normals: PackedVector3Array, index: PackedInt32Array, before: PackedVector3Array,
		after: PackedVector3Array) -> PackedVector3Array:
	var a := _face_normals(index, before)
	var b := _face_normals(index, after)
	var out := PackedVector3Array()
	out.resize(normals.size())
	for i in normals.size():
		var d := b[i] - a[i]
		out[i] = (normals[i] + d).normalized() if d.length_squared() > 0.000001 else normals[i]
	return out


# Each vertex's normal as the triangles round it face ([param index] over [param verts]), weighed by their size.
static func _face_normals(index: PackedInt32Array, verts: PackedVector3Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(verts.size())
	for k in range(0, index.size() - 2, 3):
		var a := verts[index[k]]
		var n := (verts[index[k + 2]] - a).cross(verts[index[k + 1]] - a)
		out[index[k]] += n
		out[index[k + 1]] += n
		out[index[k + 2]] += n
	for i in out.size():
		out[i] = out[i].normalized() if out[i].length_squared() > 0.0 else Vector3.UP
	return out


# Rows placed on a piece (`binds`, `tints`: each `{at, ...}`, a bind naming its `joint`), each written again across x on its
# other side where [param both] says (a piece that is its own mirror), its joint the other side's.
static func _both_sides(rows: Array, both: bool) -> Array:
	if not both:
		return rows
	var out: Array = []
	for r: Variant in rows:
		if not (r is Dictionary) or not ((r as Dictionary).get("at") is Array):
			continue
		out.append(r)
		var a: Array = (r as Dictionary)["at"]
		if absf(float(a[0])) < 0.01:
			continue
		var m := (r as Dictionary).duplicate(true)
		m["at"] = [-float(a[0]), float(a[1]), float(a[2])]
		if m.has("joint"):
			m["joint"] = FigureBody.mirrored(String(m["joint"]))
		out.append(m)
	return out


# A part of the face made by [FigureFace] (`{verts, normals, index, colors?}`, meters) as a piece of the figure: skinned wholly to
# joint [param joint], drawn as its pieces are, its own colors on it where it has them, and inked unless it is an eye's ball
# (whose outline would ring it inside its lids).
static func _part(name: String, made: Dictionary, joint: String, sk: Skeleton3D, skin: Skin, ink: ShaderMaterial,
		tinted_by_color: bool) -> MeshInstance3D:
	var verts: PackedVector3Array = made["verts"]
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	bones.resize(verts.size() * BONES_PER)
	ws.resize(verts.size() * BONES_PER)
	var bi := sk.find_bone(joint)
	for i in verts.size():
		bones[i * BONES_PER] = bi
		ws[i * BONES_PER] = 1.0
	var at_rest := PackedFloat32Array()
	at_rest.resize(verts.size() * 3)
	for i in verts.size():
		at_rest[i * 3] = verts[i].x
		at_rest[i * 3 + 1] = verts[i].y
		at_rest[i * 3 + 2] = verts[i].z
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = made["normals"]
	arrays[Mesh.ARRAY_BONES] = bones
	arrays[Mesh.ARRAY_WEIGHTS] = ws
	arrays[Mesh.ARRAY_INDEX] = made["index"]
	arrays[Mesh.ARRAY_CUSTOM0] = at_rest
	if made.has("colors"):
		arrays[Mesh.ARRAY_COLOR] = made["colors"]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
		Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	var mat := ShaderMaterial.new()
	mat.shader = load(CEL)
	mat.set_shader_parameter("color", Color.WHITE)
	mat.set_shader_parameter("shade", SHADE)
	mat.set_shader_parameter("tinted", tinted_by_color and made.has("colors"))
	if not tinted_by_color:
		mat.next_pass = ink
	var mi := MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.skin = skin
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
