extends "res://tests/unit_ok_case.gd"

## hair_unit - long hair hung over a figure and what it wears (FigureParts.tufts with `hang`; the `long` style of
## data/figures/hair.json, at [constant TUFTS] tufts): the plain body in the surcoat and both pauldrons.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=hair_unit`)
##
## - NO LOCK INSIDE THE HEAD, THE BODY OR A PLATE: at rest, no point of a tuft past its root ring is more than 1 mm inside the
##   head, any other piece of the body, or behind the outside of the surcoat or a pauldron (FigureParts.layer_depth, as a worn
##   thing over it is kept off).
## - THE SAME WITH THE HEAD TURNED: the hair skinned as FigureBuild skins it, each lock riding what it lies on
##   (FigureBuild.resting_weights at its tufts' points), the head turned 35 degrees and the neck 12, each point read on the
##   body where it lies at rest (unskinned by the body's own weights). The worn things ride the chest and the arms, which do
##   not turn. Both are read before the face's moves.
## - IT FALLS: its lowest tips past the shoulders, below the head by most of its length.
## - CONTROL: the same hair hung with nothing round it (no `world`) goes into the shoulders and the pauldrons.
##
## Group: figures

const TOL := 0.1
const TURN := 35.0
const NECK_TURN := 12.0
## The tufts the style is hung with here (fewer than it writes), and every how many is measured.
const TUFTS := 700
const EVERY := 2


func _initialize() -> void:
	print("hair_unit")
	var spec := FigureLibrary.plain()
	for p: Dictionary in spec["pieces"]:
		if String(p.get("name", "")) == "head":
			p["hair"] = "long"
	for style: String in ["surcoat", "pauldron"]:
		(spec["pieces"] as Array).append({"name": style, "garment": style})
	var made := FigureForm.expanded(spec)
	var rest := FigureBody.rest_of(made["joints"] as Dictionary)
	var body: Array = []
	var worn := {}
	var head := {}
	for p: Dictionary in made["pieces"]:
		if FigureBuild._is_worn(p):
			worn[String(p["name"])] = p
		else:
			body.append(p)
			if String(p.get("name", "")) == "head":
				head = p
	var row := {}
	for r: Variant in (head.get("parts", []) as Array):
		if r is Dictionary and (r as Dictionary).get("hang") is Dictionary:
			row = (r as Dictionary).duplicate()
			row["count"] = TUFTS
	_ok(not row.is_empty(), "the long style's tufts hang")
	if row.is_empty():
		quit(1)
		return
	# the worn things, made as FigureBuild makes them: the surcoat, then each pauldron over it
	var g: Dictionary = worn["surcoat"]
	var cover: Array = []
	var keep: Array = []
	for one: Array in FigureBuild._garment_cover(g, body):
		var f := Props.field_of(one[0] as Array, bool(one[1]))
		keep.append(f)
		if bool(one[2]):
			cover.append(f)
	var surcoat := FigureParts.garment(cover, keep, g["garment"] as Dictionary, rest)
	var surcoat_layer := FigureParts.worn_layer(surcoat["outer_verts"], surcoat["outer_normals"], surcoat["outer_index"])
	var pl: Dictionary = worn["pauldron"]
	var under: Array = []
	for one: Array in FigureBuild._garment_cover(pl, body):
		under.append(Props.field_of(one[0] as Array, bool(one[1])))
	var pauldron := FigureParts.plate(under, [surcoat_layer], pl["plate"] as Dictionary, rest)
	var left := FigureParts.worn_layer(pauldron["outer_verts"], pauldron["outer_normals"], pauldron["outer_index"])
	var flipped := FigureParts.mirrored({"verts": pauldron["outer_verts"], "normals": pauldron["outer_normals"],
		"index": pauldron["outer_index"]})
	var right := FigureParts.worn_layer(flipped["verts"], flipped["normals"], flipped["index"])
	var layers: Array = [surcoat_layer, left, right]
	var world := FigureBuild._hair_world(made["pieces"] as Array, layers, 0)
	_ok(not world.is_empty() and not (world["fields"] as Array).is_empty(), "the hair's world holds the body's other pieces")
	var hair := FigureBuild._made(head, row, world)
	var fields := _fields(body)
	var past := _past_roots(hair, row)
	var pts: PackedVector3Array = past[0]
	var at_rest := _deepest(pts, {}, fields, layers, rest)
	_ok(at_rest < TOL, "at rest: %.2f mm inside the head, the body or a worn thing at most" % (at_rest * 10.0))
	var turns := {"head": Quaternion(Vector3.UP, deg_to_rad(TURN)), "neck": Quaternion(Vector3.UP, deg_to_rad(NECK_TURN))}
	var turned := _deepest(_skinned(pts, past[1] as PackedInt32Array, hair, world, row, rest, turns), turns, fields, layers,
		rest)
	_ok(turned < TOL, "the head turned: %.2f mm inside at most" % (turned * 10.0))
	var paths: Array = hair["paths"]
	var tips: PackedVector3Array = paths[paths.size() - 1]
	var low := INF
	for p in tips:
		low = minf(low, p.y)
	var shoulder := (rest["upper_arm_l"] as Vector3).y
	_ok(low < shoulder - 10.0, "it falls: its lowest tip %.1f cm below the shoulders" % (shoulder - low))
	# CONTROL: hung with nothing round it
	var bare := FigureBuild._made(head, row, {})
	var bare_deep := _deepest(_past_roots(bare, row)[0] as PackedVector3Array, {}, fields, layers, rest)
	_ok(bare_deep > TOL * 3.0, "CONTROL: hung with nothing round it, %.1f mm inside" % (bare_deep * 10.0))
	quit(1 if _fails > 0 else 0)


# Each piece of [param body]'s field with its bones and blend: [field, bones, blend].
func _fields(body: Array) -> Array:
	var out: Array = []
	for p: Dictionary in body:
		var strokes := FigureParts.strokes_of(p)
		if strokes.is_empty():
			continue
		var both := bool(p.get("mirror", false)) or String(p.get("side", "")) == "l"
		out.append([Props.field_of(strokes, both), (p.get("bones", []) as Array).duplicate(), float(p.get("blend", 3.0))])
	return out


# The points of every [constant EVERY]th of [param hair]'s tufts past their root rings (each tuft `steps` rings of `segs` and
# its tip; the first ring sinks into the skin by design), and the point of its tuft's path each goes with: [points, rides].
func _past_roots(hair: Dictionary, row: Dictionary) -> Array:
	var verts: PackedVector3Array = hair["verts"]
	var rides: PackedInt32Array = hair.get("rides", PackedInt32Array())
	var segs := clampi(int(row.get("segs", 5)), 3, 12)
	var steps := clampi(int(row.get("steps", 5)), 1, FigureParts.TUFT_STEPS_MOST)
	var per := steps * segs + 1
	var out := PackedVector3Array()
	var on := PackedInt32Array()
	for i in verts.size():
		if i % per >= segs and (i / per) % EVERY == 0:
			out.append(verts[i])
			if not rides.is_empty():
				on.append(rides[i])
	return [out, on]


# Points [param pts] (centimeters) skinned as FigureBuild skins hung hair: each with the weights of its tuft's point
# ([param rides] into [param hair]'s `paths`), worked by FigureBuild.resting_weights over the [param world]'s `rests`, turned
# as [param turns].
func _skinned(pts: PackedVector3Array, rides: PackedInt32Array, hair: Dictionary, world: Dictionary, row: Dictionary,
		rest: Dictionary, turns: Dictionary) -> PackedVector3Array:
	var names: Array[String] = []
	var on: Array = []
	for r: Array in (world["rests"] as Array):
		var segs: Array = []
		for b: Variant in (r[1] as Array):
			var j := String(b)
			if not rest.has(j):
				continue
			if not names.has(j):
				names.append(j)
			segs.append([rest[j], rest.get(FigureBody.next_in(j, rest), rest.get(j + "_tip", rest[j])), names.find(j)])
		if not segs.is_empty():
			on.append([r[0], segs, r[2]])
	var flat := PackedVector3Array()
	for one: PackedVector3Array in (hair["paths"] as Array):
		flat.append_array(one)
	var gw := FigureBuild.resting_weights(flat, on, float(row.get("blend", 2.5)))
	var w := FigureParts.ridden(gw, rides, FigureBuild.BONES_PER)
	var bones: PackedInt32Array = w[0]
	var ws: PackedFloat32Array = w[1]
	var frames := FigureBody.frames(rest, turns)
	var out := PackedVector3Array()
	for i in pts.size():
		var p := Vector3.ZERO
		for k in FigureBuild.BONES_PER:
			var wt := ws[i * FigureBuild.BONES_PER + k]
			if wt <= 0.0:
				continue
			var j := names[bones[i * FigureBuild.BONES_PER + k]]
			var f: Transform3D = frames.get(j, Transform3D(Basis(), rest[j]))
			p += (f.origin + f.basis * (pts[i] - (rest[j] as Vector3))) * wt
		out.append(p)
	return out


# How deep (centimeters) points [param posed] go at their deepest into the body's [param fields] (each read where the point
# lies on it at rest, unskinned by its own weights, the body turned as [param turns]) or behind the outside of a worn
# [param layers] (which do not turn).
func _deepest(posed: PackedVector3Array, turns: Dictionary, fields: Array, layers: Array, rest: Dictionary) -> float:
	var frames := FigureBody.frames(rest, turns)
	var deepest := 0.0
	for piece: Array in fields:
		var f: Dictionary = piece[0]
		var q := posed
		if _moves(piece[1] as Array, frames, rest):
			q = _unskinned(posed, piece[1] as Array, float(piece[2]), frames, rest)
		var box := AABB(q[0], Vector3.ZERO)
		for v in q:
			box = box.expand(v)
		var d := Props._sample(f, Props._near(f, box.grow(2.0)), q)
		for v in d:
			deepest = maxf(deepest, -v)
	for layer: Dictionary in layers:
		var verts: PackedVector3Array = layer["verts"]
		var lbox := AABB(verts[0], Vector3.ZERO)
		for v in verts:
			lbox = lbox.expand(v)
		lbox = lbox.grow(FigureParts.LAYER_BAND)
		for p in posed:
			if not lbox.has_point(p):
				continue
			var got := FigureParts.layer_depth(layer, p)
			var d := float(got[0])
			if d < 0.0 and d > -FigureParts.LAYER_BAND:
				deepest = maxf(deepest, -d)
	return deepest


# Whether any of [param bone_names] is turned or carried from its place at rest in [param frames].
func _moves(bone_names: Array, frames: Dictionary, rest: Dictionary) -> bool:
	for b: Variant in bone_names:
		var j := String(b)
		if frames.has(j) and rest.has(j):
			var f: Transform3D = frames[j]
			if not f.is_equal_approx(Transform3D(Basis(), rest[j] as Vector3)):
				return true
	return false


# Points [param posed] read back to where they lie at rest on a piece skinned to [param bone_names] with [param blend]: its
# skinning undone a few times over, as the skinned body has it.
func _unskinned(posed: PackedVector3Array, bone_names: Array, blend: float, frames: Dictionary,
		rest: Dictionary) -> PackedVector3Array:
	var bsegs: Array = []
	for b: Variant in bone_names:
		var j := String(b)
		if rest.has(j) and frames.has(j):
			bsegs.append([rest[j], rest.get(FigureBody.next_in(j, rest), rest.get(j + "_tip", rest[j])), bsegs.size(), j])
	if bsegs.is_empty():
		return posed
	var q := posed.duplicate()
	for it in 4:
		var bw := FigureBuild.weights(q, bsegs, blend)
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
	return q
