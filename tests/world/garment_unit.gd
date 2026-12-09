extends "res://tests/unit_ok_case.gd"

## garment_unit - a garment made round a figure's body (FigureParts.garment; the styles of data/figures/garments.json): Karma's
## robe and Juno's surcoat on the plain body.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=garment_unit`)
##
## - NOWHERE INSIDE THE BODY: at rest, in a stride (`walk_2`) and with an arm raised (`wave`) - the garment skinned to its bones
##   (FigureBuild.garment_weights) and pushed over the limbs it drapes as the drape shader does (shaders/figure_drape.gdshaderinc,
##   its inside to the round less its thickness), each point read on the body where it lies at rest (unskinned by the body's own
##   weights) - no point of it is more than 1 mm inside the body.
## - ITS HEM WHERE IT IS ASKED: its lowest point within 5 mm of its row's `hem`.
## - THE SAME GARMENT ON THREE SEEDED BODIES: made round each, none inside it and its hem where asked. CONTROL: the robe made
##   round the plain body, worn by a body fitted a third wider, sinks into it.

const TOL := 0.1
const HEM_OFF := 0.5


func _initialize() -> void:
	print("garment_unit")
	var plain := FigureLibrary.plain()
	for style: String in ["robe", "surcoat"]:
		var spec := _wearing(plain, style)
		var got := _made(spec)
		var mesh: Dictionary = got["mesh"]
		var low := INF
		for v: Vector3 in (mesh["verts"] as PackedVector3Array):
			low = minf(low, v.y)
		var hem := float((got["garment"] as Dictionary)["garment"]["hem"])
		_ok(absf(low - hem) < HEM_OFF, "%s: its hem at %.1f cm, asked %.1f" % [style, low, hem])
		for pose: String in ["", "walk_2", "wave"]:
			var turns: Dictionary = {} if pose.is_empty() else FigureBody.pose(pose, "l", got["rest"] as Dictionary)
			var deep := _inside(got, turns)
			_ok(deep < TOL, "%s, %s: %.2f mm inside the body at most" % [style, "at rest" if pose.is_empty() else pose,
				deep * 10.0])
	for seed: int in [1, 2, 3]:
		var got := _made(_wearing(_seeded(plain, seed), "robe"))
		var low := INF
		for v: Vector3 in ((got["mesh"] as Dictionary)["verts"] as PackedVector3Array):
			low = minf(low, v.y)
		var hem := float((got["garment"] as Dictionary)["garment"]["hem"])
		var deep := _inside(got, {})
		_ok(deep < TOL and absf(low - hem) < HEM_OFF, "seed %d: the robe made round it %.2f mm inside it at most, its hem at %.1f"
			% [seed, deep * 10.0, low])
	var at: Dictionary = plain["measured"]
	var fuller := FigureFit.fitted(plain, {"girth": float(at["girth"]) * 1.35, "eye": float(at["eye"])})
	var round_plain := _made(_wearing(plain, "robe"))
	var round_fuller := _made(_wearing(fuller, "robe"))
	var worn := round_fuller.duplicate()
	worn["mesh"] = round_plain["mesh"]
	var sunk := _inside(worn, {})
	_ok(_inside(round_fuller, {}) < TOL, "made round a body a third wider, the robe is clear of it")
	_ok(sunk > 1.0, "CONTROL: made round the plain body and worn by that one, it sinks %.1f mm into it" % (sunk * 10.0))
	print("garment_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _wearing(spec: Dictionary, style: String) -> Dictionary:
	var out := spec.duplicate(true)
	(out["pieces"] as Array).append({"name": style, "garment": style})
	return out


func _seeded(spec: Dictionary, seed: int) -> Dictionary:
	var out := spec.duplicate(true)
	for p: Dictionary in out["pieces"]:
		if p.has("form") and String(p["name"]) != "head":
			p["seed"] = seed * 7919 + String(p["name"]).hash() % 1000
	return out


# The garment a figure written [param spec] wears, made as FigureBuild makes it: `{mesh (centimeters), garment (its piece),
# body (each piece: [field, bones, blend]), rest}`.
func _made(spec: Dictionary) -> Dictionary:
	var made := FigureForm.expanded(spec)
	var rest := FigureBody.rest_of(made["joints"] as Dictionary)
	var pieces: Array = []
	var g := {}
	for p: Dictionary in made["pieces"]:
		if p.get("garment") is Dictionary:
			g = p
		else:
			pieces.append(p)
	var cover: Array = []
	var keep: Array = []
	for one: Array in FigureBuild._garment_cover(g, pieces):
		var f := Props.field_of(one[0] as Array, bool(one[1]))
		keep.append(f)
		if bool(one[2]):
			cover.append(f)
	var body: Array = []
	for p: Dictionary in pieces:
		var strokes := FigureParts.strokes_of(p)
		if strokes.is_empty() or String(p.get("name", "")) == "head":
			continue
		var both := bool(p.get("mirror", false)) or String(p.get("side", "")) == "l"
		var bones: Array = (p.get("bones", []) as Array).duplicate()
		body.append([Props.field_of(strokes, both), bones, float(p.get("blend", 3.0))])
	return {"mesh": FigureParts.garment(cover, keep, g["garment"] as Dictionary, rest), "garment": g, "body": body,
		"rest": rest}


# How deep (centimeters) the garment of [param got] goes into its body at its deepest, both turned as [param turns] say.
func _inside(got: Dictionary, turns: Dictionary) -> float:
	var rest: Dictionary = got["rest"]
	var g: Dictionary = got["garment"]
	var mesh: Dictionary = got["mesh"]
	var cm: PackedVector3Array = mesh["verts"]
	var normals: PackedVector3Array = mesh["normals"]
	var frames := FigureBody.frames(rest, turns)
	# the garment skinned to its bones as FigureBuild weighs them
	var names: Array[String] = []
	var segs: Array = []
	for b: Variant in (g.get("bones", []) as Array):
		var j := String(b)
		if not rest.has(j):
			continue
		names.append(j)
		segs.append([rest[j], rest.get(FigureBody.next_in(j, rest), rest.get(j + "_tip", rest[j])), names.size() - 1])
	var w := FigureBuild.weights(cm, segs, float(g.get("blend", 3.0)))
	var bones: PackedInt32Array = w[0]
	var ws: PackedFloat32Array = w[1]
	FigureBuild.garment_weights(cm, bones, ws, func(i: int) -> String: return names[i], rest, g["garment"] as Dictionary)
	var posed := PackedVector3Array()
	var turned := PackedVector3Array()
	for i in cm.size():
		var p := Vector3.ZERO
		var n := Vector3.ZERO
		for k in FigureBuild.BONES_PER:
			var wt := ws[i * FigureBuild.BONES_PER + k]
			if wt <= 0.0:
				continue
			var j := names[bones[i * FigureBuild.BONES_PER + k]]
			var f: Transform3D = frames.get(j, Transform3D(Basis(), rest[j]))
			p += (f.origin + f.basis * (cm[i] - (rest[j] as Vector3))) * wt
			n += (f.basis * normals[i]) * wt
		posed.append(p)
		turned.append(n.normalized())
	# ...and pushed over the limbs it drapes
	var limbs: Dictionary = g.get("drape", {}) if g.get("drape") is Dictionary else {}
	for i in posed.size():
		for j: Variant in limbs:
			var nxt := FigureBody.next_in(String(j), rest)
			if not (frames.has(j) and frames.has(nxt)):
				continue
			var lb := FigureBuild.drape_limb(limbs[j], (frames[j] as Transform3D).origin, (frames[nxt] as Transform3D).origin)
			var a: Vector3 = lb[0]
			var ab: Vector3 = (lb[1] as Vector3) - a
			var r := float(lb[2])
			var c := a + ab * clampf((posed[i] - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
			var d := posed[i] - c
			var l := d.length()
			if l < r and l > 1e-5:
				var inside := maxf(r - float((g["garment"] as Dictionary).get("thick", 0.0)), 0.0)
				if turned[i].dot(d / l) >= 0.0:
					posed[i] = c + d / l * r
				elif l < inside:
					posed[i] = c + d / l * inside
	# the body read where each point lies on it at rest: unskinned by the body's own weights (FigureBuild.weights), a few
	# times over, as the skinned body has it
	var deepest := 0.0
	for piece: Array in got["body"]:
		var f: Dictionary = piece[0]
		var bsegs: Array = []
		for b: Variant in (piece[1] as Array):
			var j := String(b)
			if rest.has(j) and frames.has(j):
				bsegs.append([rest[j], rest.get(FigureBody.next_in(j, rest), rest.get(j + "_tip", rest[j])), bsegs.size(), j])
		if bsegs.is_empty():
			continue
		var q := posed.duplicate()
		for it in 4:
			var bw := FigureBuild.weights(q, bsegs, float(piece[2]))
			var bb: PackedInt32Array = bw[0]
			var bwt: PackedFloat32Array = bw[1]
			for i in posed.size():
				var A := Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
				var c := Vector3.ZERO
				for k in FigureBuild.BONES_PER:
					var wt := bwt[i * FigureBuild.BONES_PER + k]
					if wt <= 0.0:
						continue
					var seg: Array = bsegs[bb[i * FigureBuild.BONES_PER + k]]
					var fb: Transform3D = frames[seg[3]]
					A.x += fb.basis.x * wt
					A.y += fb.basis.y * wt
					A.z += fb.basis.z * wt
					c += (fb.origin - fb.basis * (rest[seg[3]] as Vector3)) * wt
				if absf(A.determinant()) > 1e-6:
					q[i] = A.inverse() * (posed[i] - c)
		var box := AABB(q[0], Vector3.ZERO)
		for v in q:
			box = box.expand(v)
		var d := Props._sample(f, Props._near(f, box.grow(2.0)), q)
		for v in d:
			deepest = maxf(deepest, -v)
	return deepest
