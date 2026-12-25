extends "res://tests/unit_ok_case.gd"

## head_wrap_unit - the form head's skin as a wrap ([method FigureParts.wrap]) on data/figures/forms/head.json at its defaults:
## it lies on the field its strokes and eye openings write, as finely as the face needs.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=head_wrap_unit`)
##
## - ON THE FIELD: every point within 0.05 mm of it, and every normal within a degree of the field's own slope (taken here
##   with differences of another width) - but on the mirror's middle, where a mirrored field folds and has no one slope.
##   CONTROL: the same points with normals from their triangles are out by more.
## - FINE WHERE THE FACE IS: the edges round the mouth are under 1.2 mm across the rays (where the skin turns along a ray, under
##   a lip, a triangle stands as a wall as deep as the turn), the back of the head's over 3 mm.
## - THE OPENING AS ITS NUMBERS SAY: inside its curve, where its reach is whole, the skin stands back behind the eyeball; just
##   over the upper lid's edge and under the lower's, and past each corner, it is in front of it.
## - THE BRIDGE WHOLE: between the eyes, at their height, the skin is the field's own - the openings' directions toward their
##   inner corners cross the bridge, and their reach stops short of it. CONTROL: an opening reaching without end cuts it away.
##
## Group: figures

const SLOPE := 0.002


func _initialize() -> void:
	print("head_wrap_unit")
	var head := _head()
	var f := Props.field_of(head["strokes"] as Array, bool(head.get("mirror", false)))
	var row := FigureParts.wrap_row(head["wrap"])
	var m := FigureParts.wrap(f, row)
	var verts: PackedVector3Array = m["verts"]
	var normals: PackedVector3Array = m["normals"]
	var index: PackedInt32Array = m["index"]
	var openings: Array = row["openings"]
	var box := AABB(verts[0], Vector3.ZERO)
	for v in verts:
		box = box.expand(v)
	var near := Props._near(f, box.grow(2.0))

	# on the field, its normals its slope
	var pts := PackedVector3Array()
	for v in verts:
		pts.append_array([v, v + Vector3(SLOPE, 0, 0), v - Vector3(SLOPE, 0, 0), v + Vector3(0, SLOPE, 0),
			v - Vector3(0, SLOPE, 0), v + Vector3(0, 0, SLOPE), v - Vector3(0, 0, SLOPE)])
	var d := _field(f, near, openings, pts)
	var off := 0.0
	var turned := 0.0
	var tri_turned := 0.0
	var tri_n := _triangle_normals(verts, index)
	for i in verts.size():
		var o := i * 7
		off = maxf(off, absf(d[o]))
		if absf(verts[i].x) < SLOPE:
			continue
		var g := Vector3(d[o + 1] - d[o + 2], d[o + 3] - d[o + 4], d[o + 5] - d[o + 6]).normalized()
		turned = maxf(turned, rad_to_deg(normals[i].angle_to(g)))
		tri_turned = maxf(tri_turned, rad_to_deg(tri_n[i].angle_to(g)))
	_ok(off < 0.005, "every point lies on the field: %.4f mm off at most, of %d" % [off * 10.0, verts.size()])
	_ok(turned < 1.0, "every normal is the field's slope: %.3f degrees at most" % turned)
	_ok(tri_turned > 1.0, "CONTROL: normals from the triangles are out by %.2f degrees" % tri_turned)

	# fine at the mouth, coarse at the back
	var mouth := Vector3(0, float(head["mouth_y"]), float(head["mouth_z"]))
	var mid: Vector3 = row["middle"]
	var at_mouth := 0.0
	var at_back := 1e9
	for k in range(0, index.size(), 3):
		var a := verts[index[k]]
		var b := verts[index[k + 1]]
		var c := verts[index[k + 2]]
		var centre := (a + b + c) / 3.0
		var longest := maxf((a - b).length(), maxf((b - c).length(), (c - a).length()))
		if centre.distance_to(mouth) < 1.0:
			var ray := (centre - mid).normalized()
			var across := 0.0
			for e: Vector3 in [a - b, b - c, c - a]:
				across = maxf(across, (e - ray * e.dot(ray)).length())
			at_mouth = maxf(at_mouth, across)
		if centre.z < mid.z - 6.0:
			at_back = minf(at_back, longest)
	_ok(at_mouth > 0.0 and at_mouth < 0.12, "the edges round the mouth are fine: %.2f mm across the rays at most" % (
		at_mouth * 10.0))
	_ok(at_back > 0.3 and at_back < 1e9, "the back of the head's are coarse: %.2f mm at least" % (at_back * 10.0))

	# the opening: back inside its curve, forward round it
	var o: Dictionary = openings[0]
	var eye: Vector3 = o["at"]
	var ball_r := float(head["eyeball"])
	var inside := 0
	var inside_out := 0
	var rim := {"over": 0.0, "under": 0.0, "out": 0.0, "in": 0.0}
	for v in verts:
		for side: float in [1.0, -1.0]:
			var e := Vector3(eye.x * side, eye.y, eye.z)
			var q := v - e
			if q.length() > 4.0 or q.z < -0.5:
				continue
			var s := q.x * side
			var az := atan2(s, q.z)
			var el := atan2(q.y, Vector2(q.z, s).length())
			var up := FigureParts.margin(az, true, o)
			var low := FigureParts.margin(az, false, o)
			if el < up + FigureParts.OPEN_ABOVE - 0.06 and el > low - FigureParts.OPEN_BELOW + 0.06 \
					and az < float(o["wide"]) - 0.1 and az > -float(o["wide"]) * FigureParts.REACH_INNER:
				inside += 1
				if q.length() > ball_r:
					inside_out += 1
			if absf(az) < 0.12:
				if el > up + FigureParts.OPEN_ABOVE + 0.04 and el < up + 0.5:
					rim["over"] = maxf(rim["over"], q.length())
				if el < low - FigureParts.OPEN_BELOW - 0.04 and el > low - 0.5:
					rim["under"] = maxf(rim["under"], q.length())
			if absf(el) < 0.1:
				if az > float(o["wide"]) + 0.08 and az < float(o["wide"]) + 0.4:
					rim["out"] = maxf(rim["out"], q.length())
	_ok(inside > 50 and inside_out == 0, "inside the opening's curve the skin is behind the eyeball: %d of %d in front" % [
		inside_out, inside])
	_ok(float(rim["over"]) > ball_r and float(rim["under"]) > ball_r and float(rim["out"]) > ball_r,
		"over, under and past its outer corner it is in front: %.2f %.2f %.2f cm from the eye's middle, the ball %.2f" % [
		rim["over"], rim["under"], rim["out"], ball_r])

	# the bridge: between the eyes the openings cut nothing
	var bridge := PackedVector3Array()
	for v in verts:
		if absf(v.x) < 1.0 and absf(v.y - eye.y) < 1.0 and v.z > eye.z:
			bridge.append(v)
	var uncut := _field(f, near, [], bridge)
	var off_field := 0.0
	for x in uncut:
		off_field = maxf(off_field, absf(x))
	_ok(bridge.size() > 20 and off_field < 0.01, "between the eyes the skin is the field's own: %.3f mm off it at most, of %d" % [
		off_field * 10.0, bridge.size()])
	var endless := o.duplicate()
	endless["reach"] = 100.0
	var cut := 0
	for x in _field(f, near, [endless], bridge):
		cut += 1 if x > 0.05 else 0
	_ok(cut > bridge.size() / 2, "CONTROL: an opening reaching without end cuts %d of the %d away" % [cut, bridge.size()])
	print("head_wrap_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


# The form head on the plain figure at its defaults, its numbers worked out: its piece, with where its mouth and eyeball are.
func _head() -> Dictionary:
	var plain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/figures/plain.json"))
	var pieces: Array = plain["pieces"]
	for i in pieces.size():
		if String((pieces[i] as Dictionary).get("name", "")) == "head":
			pieces[i] = {"name": "head", "form": "head", "color": "#e8c2a6"}
	var made := FigureForm.expanded(plain)
	for p: Dictionary in made["pieces"]:
		if String(p.get("name", "")) != "head":
			continue
		var out := p.duplicate()
		for part: Dictionary in p["parts"]:
			if String(part.get("name", "")) == "lip_line":
				var line: Array = part["points"]
				var at := FigureBody.v3(line[line.size() / 2])
				out["mouth_y"] = at.y
				out["mouth_z"] = at.z
			if String(part.get("make", "")) == "lids":
				out["eyeball"] = float(part["r"]) / 1.0469
		return out
	return {}


# The field at [param pts], each eye's opening cut from it as a wrap cuts it.
func _field(f: Dictionary, near: Array, openings: Array, pts: PackedVector3Array) -> PackedFloat32Array:
	var d := Props._sample(f, near, pts)
	for i in pts.size():
		var p := pts[i]
		p.x = absf(p.x)
		for o: Dictionary in openings:
			d[i] = -Props._smin(-d[i], FigureParts.opening(p, o), float(o["soft"]))
	return d


# Each point's normal as its triangles say: the sum of their faces' normals.
func _triangle_normals(verts: PackedVector3Array, index: PackedInt32Array) -> PackedVector3Array:
	var n := PackedVector3Array()
	n.resize(verts.size())
	for k in range(0, index.size(), 3):
		var a := verts[index[k]]
		var face := (verts[index[k + 1]] - a).cross(verts[index[k + 2]] - a)
		for j in 3:
			n[index[k + j]] += face
	for i in n.size():
		n[i] = n[i].normalized()
	return n
