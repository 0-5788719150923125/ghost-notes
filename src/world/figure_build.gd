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
## A garment (`garment`, its row worked from data/figures/garments.json by FigureForm) is a surface of its own made round the
## body's other pieces ([method FigureParts.garment]), after them; a plate (`plate`, from the same file) is laid on them
## ([method FigureParts.plate]). Worn things are made in the order of their `layer`, each kept off those below it.
## A cloth that hangs (`drape`: each limb it lies over and how far out from its bone, centimeters, [method drape_limb]) follows
## only the joints it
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
## The girth and height a worn piece's own material is laid out for, centimeters: its grain's and ornament's scale.
const OWN_GIRTH := 40.0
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
	# (what is worn is made round the body's other pieces, after them, in the order of its layers - each over the worn things
	# below it, keyed by all it is made round; a right-side one the mirror of its left. A thing worn in a slot with a `layer`
	# is in that order too, shaped here and put on the same after)
	var worn: Array = []
	var body: Array = []
	for p: Dictionary in pieces:
		(worn if _is_worn(p) or _layered(p) else body).append(p)
	var order: Array = []
	for i in worn.size():
		order.append([worn_layer_of(worn[i] as Dictionary), 0, i])
	var wears: Array = FigureWear.resolved(spec["wears"] as Array) if spec.get("wears") is Array else []
	for i in mini(wears.size(), FigureWear.MOST):
		if wears[i] is Dictionary and not is_nan(FigureWear.layer_of(wears[i] as Dictionary)):
			order.append([FigureWear.layer_of(wears[i] as Dictionary), 1, i])
	order.sort()
	var dressing := {"rest": rest, "skeleton": sk, "wear_lower": {}}
	if order.any(func(li: Array) -> bool: return int(li[1]) == 1):
		dressing["girth"] = FigureWear.girths(spec, rest)
		dressing["body"] = FigureWear.body_of(spec)
	var worn_surf := {}
	var lower: Array = []
	var lower_key := 0
	for li: Array in order:
		if int(li[1]) == 1:
			var w: Dictionary = wears[int(li[2])]
			var outside := FigureWear.layer_surface(dressing, w, lower, lower_key)
			if outside.size() == 3:
				lower.append(FigureParts.worn_layer(outside[0] as PackedVector3Array, outside[1] as PackedVector3Array,
					outside[2] as PackedInt32Array))
			lower_key = hash([lower_key, "wear", w])
			continue
		var keyed := (worn[int(li[2])] as Dictionary).duplicate()
		if _layered(keyed):
			# (a sculpted piece with a layer lies on what is under it, and what is over it keeps off it)
			var lname := String(keyed.get("name", ""))
			var lsurf: Array = []
			if String(keyed.get("side", "")) == "r" and worn_surf.has(lname.trim_suffix("_r")):
				lsurf = _mirrored_surface(worn_surf[lname.trim_suffix("_r")] as Array)
			else:
				lsurf = _layered_surface(keyed, body, rest, lower, lower_key)
			worn_surf[lname] = lsurf
			if lsurf.size() > 7:
				lower.append(FigureParts.worn_layer(lsurf[5] as PackedVector3Array, lsurf[6] as PackedVector3Array,
					lsurf[7] as PackedInt32Array))
			keyed["garment_body"] = lower_key
			lower_key = hash([lower_key, "piece", _surface_key(keyed)])
			body.append(keyed)
			continue
		keyed["garment_body"] = hash([_garment_body(keyed, body), lower_key])
		var name := String(keyed.get("name", ""))
		var surf: Array = []
		if String(keyed.get("side", "")) == "r" and worn_surf.has(name.trim_suffix("_r")):
			surf = _mirrored_surface(worn_surf[name.trim_suffix("_r")] as Array)
		else:
			surf = _worn_surface(keyed, body, rest, lower, lower_key)
		worn_surf[name] = surf
		if surf.size() > 7:
			lower.append(FigureParts.worn_layer(surf[5] as PackedVector3Array, surf[6] as PackedVector3Array,
				surf[7] as PackedInt32Array))
		lower_key = hash([lower_key, keyed.get("garment", keyed.get("plate", {})), keyed.get("side", "")])
		body.append(keyed)
	pieces = body
	var world := _hair_world(pieces, lower, lower_key)
	var face_of: Dictionary = spec.get("face", {}) if spec.get("face") is Dictionary else {}
	var own_lids := false
	var lids_edge := 0.0
	for p: Dictionary in pieces:
		var surf_in: Array = worn_surf.get(String(p.get("name", "")), []) if _is_worn(p) or _layered(p) else []
		var mi := _piece(p, rest, sk, folder, face_of, surf_in)
		for part: MeshInstance3D in _parts(p, rest, sk, skin, ink, face_of, world):
			sk.add_child(part)
			part.skeleton = NodePath("..")
		if mi == null:
			continue
		if _makes(p, "lids"):
			own_lids = true
			lids_edge = _lids_edge(p)
		mi.skin = skin
		var mat := mi.get_surface_override_material(0) as ShaderMaterial
		mat.next_pass = ink
		if _is_worn(p) and p.get("material") != null:
			_own_material(mi, p, mat)
		if p.get("drape") is Dictionary:
			mat.next_pass = PropBuilds.material_copy(ink)
			inks.append(mat.next_pass)
			# (a worn piece's own material drapes with it, by its key: never a wear's)
			var drape := {"mats": [mat, mat.next_pass], "limbs": p["drape"]}
			if mi.has_meta(&"drape_key"):
				drape["wear"] = mi.get_meta(&"drape_key")
			drapes.append(drape)
			if p.get("garment") is Dictionary:
				# (a garment's inside pushed out to the limb's round less its thickness)
				for m: ShaderMaterial in [mat, mat.next_pass as ShaderMaterial]:
					m.set_shader_parameter("drape_thick", float((p["garment"] as Dictionary).get("thick", 0.0)) / 100.0)
		sk.add_child(mi)
		mi.skeleton = NodePath("..")
		if p.has("hand"):
			var hand := "hand_r" if String(p.get("side", "l")) == "r" else "hand_l"
			var by: Dictionary = hands[hand]
			by[String(p["hand"])] = mi
			mi.visible = String(p["hand"]) == "relaxed"
	var face: Dictionary = spec.get("face", {}) if spec.get("face") is Dictionary else {}
	if own_lids:
		# (a head's own lids blink from the edge they are built at: the opening's upper curve at the eye's middle)
		face = face.duplicate()
		var lids: Dictionary = (face["lids"] as Dictionary).duplicate() if face.get("lids") is Dictionary else {}
		lids["open"] = lids_edge
		face["lids"] = lids
	var shaped: Array = []
	for mi: Node in sk.get_children():
		var am := (mi as MeshInstance3D).mesh as ArrayMesh if mi is MeshInstance3D else null
		if am != null and am.get_blend_shape_count() > 0:
			shaped.append(mi)
	if not face.is_empty():
		for side: String in ["_l", "_r"]:
			if rest.has("eye" + side):
				var e := _part("eye" + side, FigureFace.ball(face, rest["eye" + side]), "eye" + side, sk, skin, ink, true)
				(e.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("glow", FigureFace.glow_of(face))
				sk.add_child(e)
				e.skeleton = NodePath("..")
			if rest.has("lid" + side) and rest.has("eye" + side) and not own_lids:
				var lid := _part("lid" + side, FigureFace.lid(face, rest["eye" + side]), "lid" + side, sk, skin, ink, false)
				var lm := lid.get_surface_override_material(0) as ShaderMaterial
				lm.set_shader_parameter("color", Color(String((face.get("lids", {}) as Dictionary).get("color", "#d8b49a"))
					if face.get("lids") is Dictionary else "#d8b49a"))
				sk.add_child(lid)
				lid.skeleton = NodePath("..")
	var fig := {"node": node, "skeleton": sk, "rest": rest, "hands": hands, "inks": inks, "drapes": drapes,
		"fingers": sk.find_bone("index_1_l") >= 0, "face": face, "shaped": shaped, "cut": bool(spec.get("cut", true)),
		"wears": {}}
	fig.merge(dressing)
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
			var got := drape_limb((d["limbs"] as Dictionary)[j], (f[j] as Transform3D).origin, (f[nxt] as Transform3D).origin)
			a.append((got[0] as Vector3) / 100.0)
			b.append((got[1] as Vector3) / 100.0)
			r.append(float(got[2]) / 100.0)
		a.resize(DRAPE_MOST)
		b.resize(DRAPE_MOST)
		var n := r.size()
		r.resize(DRAPE_MOST)
		for m: ShaderMaterial in d["mats"]:
			m.set_shader_parameter("drape_n", n)
			m.set_shader_parameter("drape_a", a)
			m.set_shader_parameter("drape_b", b)
			m.set_shader_parameter("drape_r", r)


## A limb a cloth drapes, as its `drape` row writes it ([param v]: its radius, centimeters, or `[radius, reach]`, `reach` how far
## along its bone it lies, past its next joint where over 1 - a shin's past the ankle, over the heel), from [param a] to
## [param b]: [from, to, radius] (centimeters).
static func drape_limb(v: Variant, a: Vector3, b: Vector3) -> Array:
	if v is Array and (v as Array).size() >= 2:
		return [a, a.lerp(b, clampf(float(v[1]), 0.1, 2.0)), float(v[0])]
	return [a, b, float(v)]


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


## Where each of [param verts] (centimeters) follows the body it lies on: each of [param rests] (`[field, segs, blend]`, a
## piece's field and its joints as [method weights] takes them) by how much nearer its skin is than the nearest's, over
## [param blend] centimeters of give, and each piece's own weights at the point. Long hair rides this way: what lies on a
## shoulder goes as the shoulder does, what hangs by the face as the head. `[bones, weights]`, [constant BONES_PER] to a vertex.
static func resting_weights(verts: PackedVector3Array, rests: Array, blend: float) -> Array:
	var n := verts.size()
	var bones := PackedInt32Array()
	var ws := PackedFloat32Array()
	bones.resize(n * BONES_PER)
	ws.resize(n * BONES_PER)
	if n == 0 or rests.is_empty():
		return [bones, ws]
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	var ds: Array[PackedFloat32Array] = []
	var least := PackedFloat32Array()
	least.resize(n)
	least.fill(INF)
	for r: Array in rests:
		var f: Dictionary = r[0]
		var d := Props._sample(f, Props._near(f, box.grow(1.0)), verts)
		for i in n:
			d[i] = maxf(d[i], 0.0)
			least[i] = minf(least[i], d[i])
		ds.append(d)
	var sums: Array[Dictionary] = []
	sums.resize(n)
	for i in n:
		sums[i] = {}
	for ri in rests.size():
		var d := ds[ri]
		var ids := PackedInt32Array()
		var pts := PackedVector3Array()
		for i in n:
			if d[i] - least[i] < blend * 5.0:
				ids.append(i)
				pts.append(verts[i])
		if ids.is_empty():
			continue
		var w := weights(pts, rests[ri][1] as Array, float(rests[ri][2]))
		var wb: PackedInt32Array = w[0]
		var wv: PackedFloat32Array = w[1]
		for t in ids.size():
			var i := ids[t]
			var share := exp(-(d[i] - least[i]) / maxf(blend, 0.01))
			var sum: Dictionary = sums[i]
			for k in BONES_PER:
				var wt := wv[t * BONES_PER + k]
				if wt > 0.0:
					sum[wb[t * BONES_PER + k]] = float(sum.get(wb[t * BONES_PER + k], 0.0)) + wt * share
	for i in n:
		var sum: Dictionary = sums[i]
		var keys: Array = sum.keys()
		keys.sort_custom(func(x: int, y: int) -> bool: return float(sum[x]) > float(sum[y]))
		var total := 0.0
		for k in mini(keys.size(), BONES_PER):
			total += float(sum[keys[k]])
		for k in BONES_PER:
			if k < keys.size() and total > 0.0:
				bones[i * BONES_PER + k] = int(keys[k])
				ws[i * BONES_PER + k] = float(sum[keys[k]]) / total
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


# Piece [param p] built: its sculpt meshed through Props (or its `wrap`, [method FigureParts.wrap]), moved by its `moves`,
# skinned to its bones (and its `binds`), painted ([method FigureParts.painted]) or tinted by its `tints`, colored, and given
# its face's shapes where it is a head (`fit` "head"). A part of it that rides it ([param part]: `{name, color, key}` and its
# mesh [param surf_in], meters) is skinned, moved and shaped as the piece is where it lies, in its own color. Null where it
# builds nothing.
static func _piece(p: Dictionary, rest: Dictionary, sk: Skeleton3D, folder: String, face: Dictionary = {},
		surf_in: Array = [], part: Dictionary = {}) -> MeshInstance3D:
	var surf := surf_in if not surf_in.is_empty() else _surface(p)
	if surf.is_empty():
		return null
	var own := part.is_empty()
	var surf_key: int = _surface_key(p) if own else int(part["key"])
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
	var skin_key := hash([surf_key, p.get("moves", []), segs, float(p.get("blend", 3.0))])
	var w: Array = part["weights"] if part.get("weights") is Array else _held(skin_key, func() -> Array:
		var near := weights(cm, segs, float(p.get("blend", 3.0)))
		return stroke_bones(p, cm, near, sk, both) if own else near)
	w = [(w[0] as PackedInt32Array).duplicate(), (w[1] as PackedFloat32Array).duplicate()]
	if p.get("garment") is Dictionary:
		garment_weights(cm, w[0], w[1], func(i: int) -> String: return sk.get_bone_name(i), rest, p["garment"] as Dictionary)
	if p.get("binds") is Array:
		FigureFace.binds(cm, w[0], w[1], _both_sides(p["binds"], both), func(j: String) -> int: return sk.find_bone(j))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_BONES] = w[0]
	arrays[Mesh.ARRAY_WEIGHTS] = w[1]
	arrays[Mesh.ARRAY_INDEX] = index
	if surf.size() > 4 and surf[4] is PackedVector2Array and (surf[4] as PackedVector2Array).size() == verts.size():
		arrays[Mesh.ARRAY_TEX_UV] = surf[4]
	var tinted: bool = own and p.get("tints") is Array and not (p["tints"] as Array).is_empty()
	var painted: bool = own and p.get("paint") is Array and not (p["paint"] as Array).is_empty()
	if not own and surf.size() > 3:
		arrays[Mesh.ARRAY_COLOR] = surf[3]
		painted = true
	elif painted:
		var colors := FigureParts.painted(cm, Color(String(p.get("color", "#808080"))), p["paint"],
			p.get("strokes", []) as Array, both)
		if tinted:
			var over := FigureFace.tinted(cm, _both_sides(p["tints"], both))
			for i in colors.size():
				colors[i] *= over[i]
		arrays[Mesh.ARRAY_COLOR] = colors
	elif tinted:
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
	mat.set_shader_parameter("color", Color.WHITE if painted else Color(String(part.get("color", p.get("color", "#808080")))))
	mat.set_shader_parameter("shade", SHADE)
	mat.set_shader_parameter("tinted", tinted or painted)
	var marks: Array = p.get("marks", []) if own and p.get("marks") is Array else []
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
	if own and p.get("face") is String and p.get("face_box") is Array:
		var img := Image.load_from_file(folder.path_join(String(p["face"])))
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			mat.set_shader_parameter("face", ImageTexture.create_from_image(img))
			mat.set_shader_parameter("has_face", true)
			shown = true
	if own and bool(p.get("turn_lines", false)) and p.get("face_box") is Array:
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
		var base := hash([surf_key, p.get("moves", [])])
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
	mi.name = String(part.get("name", p.get("name", "piece")))
	mi.mesh = mesh
	mi.set_surface_override_material(0, mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# How high the edge of piece [param p]'s own upper lid stands at the eye's middle (radians), as its `lids` part makes it.
static func _lids_edge(p: Dictionary) -> float:
	for r: Variant in (p.get("parts", []) as Array):
		if r is Dictionary and String((r as Dictionary).get("make", "")) == "lids":
			return FigureParts.margin(0.0, true, FigureParts.opening_row(r as Dictionary))
	return 0.22


## Whether piece [param p] makes a part with maker [param maker] (its `parts`, [FigureParts]).
static func _makes(p: Dictionary, maker: String) -> bool:
	for r: Variant in (p.get("parts", []) as Array if p.get("parts") is Array else []):
		if r is Dictionary and String((r as Dictionary).get("make", "")) == maker:
			return true
	return false


# Piece [param p]'s parts (`parts`: rows of [FigureParts]' makers), each its own mesh in its own color: one naming a `joint`
# rides that joint whole; the rest ride the piece where they lie - skinned, moved and shaped as it is ([method _piece]). A row
# with `side: "l"` is made again mirrored for the right, its joint the other side's. `lids` makes four: the upper lid and its
# lash ride the lid's joint (they blink), the lower and its lash ride the piece. A part is inked where it says `ink`.
static func _parts(p: Dictionary, rest: Dictionary, sk: Skeleton3D, skin: Skin, ink: ShaderMaterial,
		face: Dictionary, world: Dictionary = {}) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var rows: Array = p.get("parts", []) if p.get("parts") is Array else []
	for ri in rows.size():
		if not (rows[ri] is Dictionary):
			continue
		var row: Dictionary = rows[ri]
		var name := String(row.get("name", "%s_part_%d" % [String(p.get("name", "piece")), ri]))
		var skin_color := Color(String(p.get("color", "#808080")))
		var made: Array = []           # [name, mesh (cm), joint or "", color, inked]
		if String(row.get("make", "")) == "lids":
			var o := FigureParts.opening_row(row)
			var lid: Dictionary = Props.held(hash(["figure lids", o, float(row.get("r", 1.34))]), func() -> Dictionary:
				return FigureParts.lids(o, float(row.get("r", 1.34))))
			var joint := String(row.get("joint", "lid_l"))
			var lids_of: Dictionary = face.get("lids", {}) if face.get("lids") is Dictionary else {}
			var upper := _color_of(row, "color", "times", skin_color, Color(String(lids_of.get("color", "#e8c2ac"))))
			made.append([name + "_upper", lid["upper"], joint, upper, false])
			made.append([name + "_lash", lid["lash"], joint, Color(String(row.get("lash", "#2c1812"))), false])
			made.append([name + "_lower", lid["lower"], "", _color_of(row, "below", "below_times", skin_color, upper), false])
			made.append([name + "_low_lash", lid["low_lash"], "", Color(String(row.get("low_lash", "#805242"))), false])
		else:
			var hangs := row.get("hang") is Dictionary
			var m: Dictionary = Props.held(hash(["figure part", row, _surface_key(p), world.get("key", 0) if hangs else 0]),
				func() -> Dictionary: return _made(p, row, world if hangs else {}))
			if m.is_empty() or (m["verts"] as PackedVector3Array).is_empty():
				continue
			made.append([name, m, String(row.get("joint", "")), _color_of(row, "color", "times", skin_color, skin_color),
				bool(row.get("ink", false))])
		var both := String(row.get("side", "")) == "l"
		# (a piece made again for the right ([method mirrored_piece]) makes its parts mirrored)
		var flip := String(p.get("side", "")) == "r"
		for one: Array in made:
			for side: int in ([0, 1] if both else [0]):
				var mirror := (side == 1) != flip
				var mesh: Dictionary = FigureParts.mirrored(one[1] as Dictionary) if mirror else one[1]
				var part_name := String(one[0]) + ("_r" if side == 1 or flip else "")
				var joint := FigureBody.mirrored(String(one[2])) if mirror else String(one[2])
				var mi: MeshInstance3D
				if not joint.is_empty() and sk.find_bone(joint) >= 0:
					var m_meters := _meters(mesh)
					mi = _part(part_name, m_meters, joint, sk, skin, ink, not bool(one[4]))
					var pm := mi.get_surface_override_material(0) as ShaderMaterial
					var colored := mesh.get("colors") is PackedColorArray
					if colored:
						var am := mi.mesh as ArrayMesh
						var arrays := am.surface_get_arrays(0)
						arrays[Mesh.ARRAY_COLOR] = mesh["colors"]
						am.clear_surfaces()
						am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {},
							Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
					pm.set_shader_parameter("color", Color.WHITE if colored else one[3] as Color)
					pm.set_shader_parameter("tinted", colored)
				else:
					var surf := [_meters(mesh)["verts"], mesh["normals"], mesh["index"]]
					if mesh.get("colors") is PackedColorArray:
						surf.append(mesh["colors"])
					var part := {"name": part_name, "color": (one[3] as Color).to_html(false),
						"key": hash([row, side, String(one[0])])}
					# (hung hair rides what it lies on)
					if mesh.get("rides") is PackedInt32Array and world.get("rests") is Array:
						part["weights"] = _hung_weights(mesh, world["rests"] as Array, float(row.get("blend", 2.5)), rest, sk)
					mi = _piece(p, rest, sk, "", face, surf, part)
					if mi == null:
						continue
					mi.skin = skin
					if bool(one[4]):
						(mi.get_surface_override_material(0) as ShaderMaterial).next_pass = ink
				out.append(mi)
	return out


# A part of piece [param p] made by its maker ([FigureParts]), centimeters: a cap and tufts grow from the piece's skin, its
# field and its wrap's middle.
static func _made(p: Dictionary, row: Dictionary, world: Dictionary = {}) -> Dictionary:
	var maker := String(row.get("make", ""))
	if maker != "cap" and maker != "tufts":
		return FigureParts.made(row)
	var f := Props.field_of(p.get("strokes", []) as Array, bool(p.get("mirror", false)))
	if f.is_empty():
		return {}
	var wrap := FigureParts.wrap_row(p.get("wrap"))
	var mid: Vector3 = wrap["middle"] if not wrap.is_empty() else (Props._cut_of(f)[0] as AABB).get_center()
	return FigureParts.cap(f, row, mid) if maker == "cap" else FigureParts.tufts(f, row, mid, world)


## What hair that hangs is kept off ([method FigureParts.tufts]'s `world`): the fields of the body's pieces but the one it grows
## on, and the worn things made round them ([param lower], [method FigureParts.worn_layer]s, keyed by [param lower_key]).
## `{fields, layers, rests, key}`: `rests` each piece's `[field, bones, blend]`, the hair's own piece too
## ([method resting_weights]); {} where no piece's part hangs.
static func _hair_world(pieces: Array, lower: Array, lower_key: int) -> Dictionary:
	var any := false
	var fields: Array = []
	var rests: Array = []
	var keys: Array = []
	for p: Dictionary in pieces:
		var hangs := false
		for row: Variant in (p.get("parts", []) as Array if p.get("parts") is Array else []):
			hangs = hangs or (row is Dictionary and (row as Dictionary).get("hang") is Dictionary)
		any = any or hangs
		if _is_worn(p) or String(p.get("side", "")) == "r":
			continue
		var strokes := FigureParts.strokes_of(p)
		if strokes.is_empty():
			continue
		var both := bool(p.get("mirror", false)) or String(p.get("side", "")) == "l"
		var f := Props.field_of(strokes, both)
		if f.is_empty():
			continue
		keys.append([strokes, both, p.get("bones", []), p.get("blend", 3.0)])
		var bones: Array = (p.get("bones", []) as Array).duplicate()
		if both:
			for b: Variant in (p.get("bones", []) as Array):
				var other := FigureBody.mirrored(String(b))
				if not bones.has(other):
					bones.append(other)
		rests.append([f, bones, float(p.get("blend", 3.0))])
		if not hangs:
			fields.append(f)
	if not any:
		return {}
	return {"fields": fields, "layers": lower, "rests": rests, "key": hash([keys, lower_key])}


## Hung hair [param mesh]'s weights on [param sk]: each of its tufts' points' ([method resting_weights] over [param rests],
## each `[field, joint names, blend]`, at rest as [param rest]), every vertex taking its point's (`rides`).
static func _hung_weights(mesh: Dictionary, rests: Array, blend: float, rest: Dictionary, sk: Skeleton3D) -> Array:
	var on: Array = []
	for r: Array in rests:
		var segs: Array = []
		for b: Variant in (r[1] as Array):
			var j := String(b)
			var bi := sk.find_bone(j)
			if bi < 0 or not rest.has(j):
				continue
			segs.append([rest[j], rest.get(FigureBody.next_in(j, rest), rest.get(j + "_tip", rest[j])), bi])
		if not segs.is_empty():
			on.append([r[0], segs, r[2]])
	var flat := PackedVector3Array()
	for row: PackedVector3Array in (mesh["paths"] as Array):
		flat.append_array(row)
	var w := resting_weights(flat, on, blend)
	return FigureParts.ridden(w, mesh["rides"] as PackedInt32Array, BONES_PER)


# A part's color as [param row] writes it: its own [param key], or the piece's color [param skin] times its [param times_key]
# (so a part keeps to the skin it is on), or [param dflt].
static func _color_of(row: Dictionary, key: String, times_key: String, skin: Color, dflt: Color) -> Color:
	if row.get(key) is String:
		return Color(String(row[key]))
	if row.get(times_key) is String:
		return skin * Color(String(row[times_key]))
	return dflt


# Mesh [param m] (centimeters) in meters: `{verts, normals, index}`.
static func _meters(m: Dictionary) -> Dictionary:
	var verts: PackedVector3Array = (m["verts"] as PackedVector3Array).duplicate()
	for i in verts.size():
		verts[i] /= 100.0
	return {"verts": verts, "normals": m["normals"], "index": m["index"]}


# Piece [param p]'s sculpted surface, welded: `[verts, normals, index]` (meters), [] for none. Made once for each way its strokes,
# mirror and detail are written and kept ([method Props.held]), so a figure built again makes only the pieces whose shape
# changed: a move, a tint, a mark, a face shape or a joint changes none.
static func _surface(p: Dictionary) -> Array:
	return _held(_surface_key(p), func() -> Array: return _surface_made(p))


static func _surface_key(p: Dictionary) -> int:
	return hash([p.get("strokes", []), bool(p.get("mirror", false)), float(p.get("detail", 0.0)), p.get("fine", 0.0),
		p.get("wrap", {}), p.get("loft", {}), p.get("garment", {}), p.get("plate", {}), p.get("garment_body", 0)])


## How far below where a garment hangs a leg's bone pulls it fully, centimeters ([method garment_weights]).
const GARMENT_LEG_RAMP := 20.0


## A garment's weights ([param bones], [param ws]: [constant BONES_PER] a point, its points [param cm]) held to where it hangs:
## a bone that starts below its `hang` ([param row]; a leg's) pulls a point only below there, fully [constant GARMENT_LEG_RAMP]
## lower, so a robe's waist never follows a thigh; the rest of each point's weights grown to make it whole. [param name_of]
## names a bone by its number.
static func garment_weights(cm: PackedVector3Array, bones: PackedInt32Array, ws: PackedFloat32Array, name_of: Callable,
		rest: Dictionary, row: Dictionary) -> void:
	var hang := float(row.get("hang", INF))
	if is_inf(hang):
		return
	var low := {}
	for i in cm.size():
		var sum := 0.0
		for k in BONES_PER:
			var at := i * BONES_PER + k
			if ws[at] <= 0.0:
				continue
			var b := bones[at]
			if not low.has(b):
				var j := String(name_of.call(b))
				low[b] = rest.has(j) and (rest[j] as Vector3).y <= hang + 0.5
			if bool(low[b]):
				ws[at] *= clampf((hang - cm[i].y) / GARMENT_LEG_RAMP, 0.0, 1.0)
			sum += ws[at]
		if sum > 1e-6:
			for k in BONES_PER:
				ws[i * BONES_PER + k] /= sum
		else:
			# (all of it on legs above where it hangs: held by the first bone that is not one)
			for k in BONES_PER:
				ws[i * BONES_PER + k] = 0.0
			for b: Variant in low:
				if not bool(low[b]):
					bones[i * BONES_PER] = int(b)
					ws[i * BONES_PER] = 1.0
					break


## A worn piece's own material (`material`: a material as a prop writes one, or a kind's name - its color the piece's where it
## gives none) kept on its mesh [param mi] as a worn thing's are, with its flat one [param cel], for a look that draws things
## as they are ([method FigureLook.apply]); `drape_key` names its drape apart from any wear's.
static func _own_material(mi: MeshInstance3D, p: Dictionary, cel: ShaderMaterial) -> void:
	var m: Variant = p["material"]
	var d: Dictionary = (m as Dictionary).duplicate() if m is Dictionary else {"kind": String(m)} if m is String else {}
	if d.is_empty():
		return
	var color := String(p.get("color", "#808080"))
	if not d.has("color"):
		d["color"] = color
	var own := Props.material(Props.sanitize_material(d, color), null, OWN_GIRTH, OWN_GIRTH, hash(String(p.get("name", ""))),
		true)
	mi.set_meta(&"cel", cel)
	mi.set_meta(&"own_src", [own])
	mi.set_meta(&"drape_key", "piece " + String(p.get("name", "")))


## Whether piece [param p] is worn: a garment or a plate, made round the body after its other pieces.
static func _is_worn(p: Dictionary) -> bool:
	return p.get("garment") is Dictionary or p.get("plate") is Dictionary


## Whether piece [param p] is sculpted and says its `layer`: worn among the garments and plates in that order, lying on those
## below it ([method _layered_surface]) - a strap over a surcoat.
static func _layered(p: Dictionary) -> bool:
	return not _is_worn(p) and (p.get("layer") is float or p.get("layer") is int) and p.get("strokes") is Array \
		and not (p["strokes"] as Array).is_empty()


# Layered piece [param p]'s surface ([method _surface]) lifted onto the worn layers below it ([param lower], keyed by
# [param lower_key]) over the body's [param pieces], with its outside as a layer for what is over it: [verts (meters), normals,
# index, colors (none), uvs (none), its outside (centimeters), its outside's normals and triangles]; [] where it makes nothing.
static func _layered_surface(p: Dictionary, pieces: Array, rest: Dictionary, lower: Array, lower_key: int) -> Array:
	var base := _surface(p)
	if base.is_empty():
		return []
	var made: Array = []
	for q: Dictionary in pieces:
		if _is_worn(q) or String(q.get("side", "")) == "r":
			continue
		var strokes := FigureParts.strokes_of(q)
		if not strokes.is_empty():
			made.append([strokes, bool(q.get("mirror", false)) or String(q.get("side", "")) == "l"])
	return _held(hash(["layered", _surface_key(p), made, rest, lower_key]), func() -> Array:
		var keep: Array = []
		for one: Array in made:
			var f := Props.field_of(one[0] as Array, bool(one[1]))
			if not f.is_empty():
				keep.append(f)
		var bones: Array = []
		for j: Variant in (p.get("bones", []) as Array):
			if rest.has(String(j)):
				var nxt := FigureBody.next_in(String(j), rest)
				bones.append([rest[String(j)], rest.get(nxt, rest.get(String(j) + "_tip", rest[String(j)]))])
		var verts: PackedVector3Array = base[0]
		var index: PackedInt32Array = base[2]
		var cm := PackedVector3Array()
		cm.resize(verts.size())
		for i in verts.size():
			cm[i] = verts[i] * 100.0
		var moved := FigureParts.lifted(cm, bones, keep, lower, FigureParts.GARMENT_KEEP)
		var normals := _renormal(base[1] as PackedVector3Array, index, cm, moved)
		var meters := PackedVector3Array()
		meters.resize(moved.size())
		for i in moved.size():
			meters[i] = moved[i] / 100.0
		var uvs: Variant = base[4] if base.size() > 4 else PackedVector2Array()
		return [meters, normals, index, PackedColorArray(), uvs, moved, normals,
			FigureParts.outside(moved, normals, index, bones)])


## Which layer worn piece [param p] is: its `layer`, or a garment's 1 and a plate's 2. Lower layers are made first; each
## worn thing is kept off those below it - a thing worn in a slot among them where it says its `layer` ([method
## FigureWear.layer_of]).
static func worn_layer_of(p: Dictionary) -> float:
	return float(p.get("layer", 1.0 if p.get("garment") is Dictionary else 2.0))


# What worn piece [param g] is made round of the body's [param pieces]: each piece's strokes ([method
# FigureParts.strokes_of]), whether mirrored, and whether it lies over it (its `over`: a garment's the trunk and legs, a plate's
# the trunk, neck, arms and legs, unless it says).
static func _garment_cover(g: Dictionary, pieces: Array) -> Array:
	var row: Dictionary = g["garment"] if g.get("garment") is Dictionary else g["plate"]
	var plain: Array = ["torso", "legs"] if g.get("garment") is Dictionary else ["torso", "neck", "arms", "legs"]
	var over: Array = row.get("over", plain) if row.get("over") is Array else plain
	var out: Array = []
	for p: Dictionary in pieces:
		if _is_worn(p) or String(p.get("side", "")) == "r":
			continue
		var strokes := FigureParts.strokes_of(p)
		if not strokes.is_empty():
			out.append([strokes, bool(p.get("mirror", false)) or String(p.get("side", "")) == "l",
				over.has(String(p.get("name", "")))])
	return out


static func _garment_body(g: Dictionary, pieces: Array) -> int:
	return hash(_garment_cover(g, pieces))


## Worn piece [param g]'s surface round the rest of [param pieces] and over the worn things below it ([param lower],
## [method FigureParts.worn_layer]s, all they are keyed by [param lower_key]): a garment's ([method FigureParts.garment]) shaped
## by the pieces it covers and kept clear of every one, a plate's ([method FigureParts.plate]) laid on those it lies over.
## [verts (meters), normals, index, colors (none), uvs, its outside (centimeters), its outside's normals and triangles]; []
## where it makes nothing.
static func _worn_surface(g: Dictionary, pieces: Array, rest: Dictionary, lower: Array, lower_key: int) -> Array:
	var made := _garment_cover(g, pieces)
	var is_plate := g.get("plate") is Dictionary
	var row: Dictionary = g["plate"] if is_plate else g["garment"]
	return _held(hash(["worn", row, made, rest, lower_key]), func() -> Array:
		var cover: Array = []
		var keep: Array = []
		for one: Array in made:
			var f := Props.field_of(one[0] as Array, bool(one[1]))
			if f.is_empty():
				continue
			keep.append(f)
			if bool(one[2]):
				cover.append(f)
		var m := FigureParts.plate(cover, lower, row, rest) if is_plate else FigureParts.garment(cover, keep, row, rest, lower)
		if m.is_empty():
			return []
		return [_meters(m)["verts"], m["normals"], m["index"], PackedColorArray(), m["uvs"], m["outer_verts"],
			m["outer_normals"], m["outer_index"]])


# Worn surface [param surf] ([method _worn_surface]'s) mirrored across x, for its piece's right side.
static func _mirrored_surface(surf: Array) -> Array:
	if surf.size() < 8:
		return []
	var m := FigureParts.mirrored({"verts": surf[0], "normals": surf[1], "index": surf[2]})
	var o := FigureParts.mirrored({"verts": surf[5], "normals": surf[6], "index": surf[7]})
	return [m["verts"], m["normals"], m["index"], surf[3], surf[4], o["verts"], o["normals"], o["index"]]


# What [param make] makes, kept by [param key] ([method Props.held]).
static func _held(key: int, make: Callable) -> Array:
	return Props.held(hash(["figure", key]), make)


static func _surface_made(p: Dictionary) -> Array:
	if p.get("loft") is Dictionary or p.get("loft") is Array:
		# (one loft, or several - each its own; each made again on the right where it says `mirror`, or its piece does)
		var list: Array = p["loft"] if p["loft"] is Array else [p["loft"]]
		var meshes: Array = []
		for r: Variant in list:
			if not (r is Dictionary):
				continue
			var m := FigureParts.loft(r as Dictionary)
			if m.is_empty():
				continue
			meshes.append(m)
			if bool((r as Dictionary).get("mirror", p.get("mirror", false))):
				meshes.append(FigureParts.mirrored(m))
		if meshes.is_empty():
			return []
		var lm := FigureParts.joined(meshes)
		return [_meters(lm)["verts"], lm["normals"], lm["index"]]
	var wrap := FigureParts.wrap_row(p.get("wrap"))
	if not wrap.is_empty():
		var f := Props.field_of(p.get("strokes", []) as Array, bool(p.get("mirror", false)))
		if f.is_empty():
			return []
		var m := FigureParts.wrap(f, wrap)
		return [_meters(m)["verts"], m["normals"], m["index"]]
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
