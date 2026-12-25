extends "res://tests/unit_ok_case.gd"

## head_whole_unit - the plain figure's head whole (data/figures/plain.json, its head the form head, given the short hair of
## data/figures/hair.json): its tufts on the skin, its lids shut over the ball, its face's shapes still moving it.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=head_whole_unit`)
##
## - TUFTS ON THE SKIN: every root of the brows and of the hair lies on the skin it grows from (the hair's on its cap) within
##   0.05 mm, and no point along a tuft past its root is inside it. CONTROL: the hair laid without keeping off the skin passes
##   into it.
## - THE LIDS SHUT: turned by a blink ([method FigureFace.lid_turn]), the upper lid's edge comes down past the lower's all along
##   its width; and the lower lid takes nothing of the jaw, so a jaw opened leaves it on the ball. CONTROL: half a blink leaves
##   them apart.
## - THE FACE STILL MOVES: the head has every one of the 14 shapes the face names, each moving it, a smile and a lifted brow
##   up and a frown and a lowered brow down; the brows move with the brows' shapes.
##
## Group: figures


func _initialize() -> void:
	print("head_whole_unit")
	var spec := FigureLibrary.plain()
	for p: Dictionary in spec["pieces"]:
		if String(p.get("name", "")) == "head":
			p["hair"] = "short"
	var made := FigureForm.expanded(spec)
	var head := {}
	for p: Dictionary in made["pieces"]:
		if String(p.get("name", "")) == "head":
			head = p
	var f := Props.field_of(head["strokes"] as Array, true)
	var mid: Vector3 = FigureParts.wrap_row(head["wrap"])["middle"]

	# tufts on the skin, and kept off it
	for name: String in ["brows", "hair"]:
		var row := _part(head, name)
		var t := FigureParts.tufts(f, row, mid)
		var cap: Dictionary = FigureParts.hairline_row(row["cap"] as Dictionary) if row.get("cap") is Dictionary else {}
		var on := _field(f, cap, t["roots"] as PackedVector3Array)
		var worst := 0.0
		for v in on:
			worst = maxf(worst, absf(v))
		var inside := _inside(f, cap, t["paths"] as Array)
		_ok(worst < 0.005 and inside == 0, "the %s's %d roots lie on the skin (%.4f mm off at most), none inside it past them" % [
			name, on.size(), worst * 10.0, ])
		if name == "hair":
			var loose := row.duplicate()
			loose["off"] = -100.0
			var bare := FigureParts.tufts(f, loose, mid)
			var through := _inside(f, cap, bare["paths"] as Array)
			_ok(through > 0, "CONTROL: laid without keeping off the skin, %d of its points pass into it" % through)

	# the lids shut over the ball, and the lower takes nothing of the jaw
	var lids := FigureParts.opening_row(_part(head, "lids"))
	var face := {"lids": {"open": FigureParts.margin(0.0, true, lids)}}
	var shut := _gap(lids, FigureFace.lid_turn(face, 0.0))
	var half := _gap(lids, FigureFace.lid_turn(face, 0.5))
	_ok(shut < 0.0, "blinked, the upper lid's edge comes down past the lower's all along it: %.3f rad apart at most" % shut)
	_ok(half > 0.05, "CONTROL: half a blink leaves them %.3f rad apart" % half)
	var fig := FigureBuild.build(made, "")
	var sk := fig["skeleton"] as Skeleton3D
	var jaw := sk.find_bone("jaw")
	var lower := sk.get_node_or_null("lids_lower") as MeshInstance3D
	var taken := 0.0
	if lower != null:
		var arr := (lower.mesh as ArrayMesh).surface_get_arrays(0)
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		for k in bones.size():
			if bones[k] == jaw:
				taken = maxf(taken, weights[k])
	_ok(lower != null and taken < 0.01, "the lower lid takes nothing of the jaw: %.3f at most" % taken)

	# the face's shapes
	var shaped := sk.get_node_or_null("head") as MeshInstance3D
	var names := PackedStringArray()
	var lifts := {}
	if shaped != null:
		var am := shaped.mesh as ArrayMesh
		var rest: PackedVector3Array = am.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var moved := am.surface_get_blend_shape_arrays(0)
		for i in am.get_blend_shape_count():
			# (a shape on both sides is made one a side, `mouthSmileLeft` and `mouthSmileRight`: read as the shape it is)
			var nm := String(am.get_blend_shape_name(i))
			for side: String in FigureFace.SIDES:
				nm = nm.trim_suffix(side)
			names.append(nm)
			var pts: PackedVector3Array = (moved[i] as Array)[Mesh.ARRAY_VERTEX]
			lifts[nm] = _lift(rest, pts)
	var want := ["mouthSmile", "mouthFrown", "mouthStretch", "mouthPress", "mouthUpperUp", "mouthPucker", "mouthFunnel",
		"mouthClose", "mouthRollLower", "browInnerUp", "browDown", "browOuterUp", "cheekSquint", "noseSneer"]
	var missing: Array = want.filter(func(n: String) -> bool: return not names.has(n) or absf(float(lifts[n][1])) < 0.0005)
	_ok(missing.is_empty(), "the head has the face's 14 shapes and each moves it (missing or still: %s)" % str(missing))
	var ways: bool = missing.is_empty() and float(lifts["mouthSmile"][0]) > 0.0 and float(lifts["browInnerUp"][0]) > 0.0 \
		and float(lifts["mouthFrown"][0]) < 0.0 and float(lifts["browDown"][0]) < 0.0
	_ok(ways, "a smile and a lifted brow move it up, a frown and a lowered brow down: %s" % str(lifts.keys().map(
		func(k: String) -> String: return "%s %.2f" % [k, float(lifts[k][0]) * 100.0]).slice(0, 14)))
	var brow := sk.get_node_or_null("brows") as MeshInstance3D
	var brow_up := 0.0
	if brow != null and (brow.mesh as ArrayMesh).get_blend_shape_count() > 0:
		var am := brow.mesh as ArrayMesh
		var rest: PackedVector3Array = am.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		for i in am.get_blend_shape_count():
			if String(am.get_blend_shape_name(i)) == "browInnerUp":
				brow_up = float(_lift(rest, (am.surface_get_blend_shape_arrays(0)[i] as Array)[Mesh.ARRAY_VERTEX])[0])
	_ok(brow_up > 0.0, "the brows lift with the lifted brow: %.2f mm at most" % (brow_up * 1000.0))
	(fig["node"] as Node).free()
	print("head_whole_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


func _part(head: Dictionary, name: String) -> Dictionary:
	for r: Dictionary in head["parts"]:
		if String(r.get("name", "")) == name:
			return r
	return {}


# The field at [param pts] (grown by [param cap] where it is one).
func _field(f: Dictionary, cap: Dictionary, pts: PackedVector3Array) -> PackedFloat32Array:
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var d := Props._sample(f, Props._near(f, box.grow(3.0)), pts)
	if not cap.is_empty():
		for i in pts.size():
			d[i] -= FigureParts.cap_thick(Vector3(absf(pts[i].x), pts[i].y, pts[i].z), cap)
	return d


# How many points of tufts' [param paths] past their roots are inside the skin.
func _inside(f: Dictionary, cap: Dictionary, paths: Array) -> int:
	var pts := PackedVector3Array()
	for k in range(1, paths.size()):
		pts.append_array(paths[k] as PackedVector3Array)
	var d := _field(f, cap, pts)
	var n := 0
	for v in d:
		if v < 0.0:
			n += 1
	return n


# How far the upper lid's edge of opening [param o], turned by [param turn] about the eye's middle, stands over the lower's
# (radians, the most along its width; below 0 where it has come down past it everywhere).
func _gap(o: Dictionary, turn: Quaternion) -> float:
	var most := -INF
	for i in 21:
		var az := lerpf(-0.9, 0.9, float(i) / 20.0)
		var up := FigureParts.margin(az, true, o)
		var p := Basis(turn) * Vector3(sin(az) * cos(up), sin(up), cos(az) * cos(up))
		var az2 := atan2(p.x, p.z)
		var el2 := atan2(p.y, Vector2(p.x, p.z).length())
		most = maxf(most, el2 - FigureParts.margin(az2, false, o))
	return most


# How a shape moves points [param rest] to [param moved] (meters): [the mean upward move of the points it moves most, its
# largest move].
func _lift(rest: PackedVector3Array, moved: PackedVector3Array) -> Array:
	var largest := 0.0
	for i in rest.size():
		largest = maxf(largest, (moved[i] - rest[i]).length())
	var up := 0.0
	var n := 0
	for i in rest.size():
		var d := moved[i] - rest[i]
		if d.length() > largest * 0.5:
			up += d.y
			n += 1
	return [up / float(maxi(n, 1)), largest]
