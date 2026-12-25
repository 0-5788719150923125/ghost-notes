extends "res://tests/unit_ok_case.gd"

## sculpt_field_unit - a sculpt is meshed a block at a time from the strokes near each block ([method Props._near]), and that
## field is the field of every stroke: on the form head's strokes (data/figures/forms/head.json at its defaults), at points
## round its surface in every block the mesher reads.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=sculpt_field_unit`)
##
## - THE SAME FIELD: at every point, the field from the strokes near its block equals the field from all of them within a
##   thousandth of a millimeter. CONTROL: each stroke kept only as far as its own blend reaches (a stroke read inside a later
##   stroke's wider blend is left out) misses by a tenth of a millimeter and more.
##
## Group: figures


func _initialize() -> void:
	print("sculpt_field_unit")
	var head := _head_strokes()
	var f := Props._field_of(Props._strokes(head), true)
	var cut := Props._cut_of(f)
	var cell := float(cut[1])
	var box: AABB = cut[0]
	var all := Props._near(f, box.grow(50.0))
	# (points round the surface: a ball of directions from the head's middle, each at the field's zero and a little either side)
	var mid := box.get_center()
	var dirs: PackedVector3Array = FigureParts.directions(3, [])[0]
	var pts := PackedVector3Array()
	for dir in dirs:
		var lo := 0.0
		var hi := box.size.length()
		for _i in 40:
			var t := (lo + hi) * 0.5
			if Props._sample(f, all, PackedVector3Array([mid + dir * t]))[0] < 0.0:
				lo = t
			else:
				hi = t
		for k: float in [-0.3, 0.0, 0.3]:
			pts.append(mid + dir * (lo + k))
	var whole := Props._sample(f, all, pts)
	var block := cell * float(Props.SCULPT_BLOCK)
	var origin := box.position - Vector3.ONE * cell * 2.0
	var worst := 0.0
	var worst_old := 0.0
	for i in pts.size():
		var key := ((pts[i] - origin) / block).floor()
		var b := AABB(origin + key * block, Vector3.ONE * block).grow(cell)
		var here := Props._sample(f, Props._near(f, b), PackedVector3Array([pts[i]]))[0]
		var old := Props._sample(f, _own_reach(f, b), PackedVector3Array([pts[i]]))[0]
		worst = maxf(worst, absf(here - whole[i]))
		worst_old = maxf(worst_old, absf(old - whole[i]))
	_ok(worst < 1e-4, "the field from the strokes near each block is every stroke's: %.6f mm off at most, %d points" % [
		worst * 10.0, pts.size()])
	_ok(worst_old > 0.01, "CONTROL: each stroke kept only as far as its own blend reaches misses by %.3f mm" % (worst_old * 10.0))
	print("sculpt_field_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


# The form head's strokes at its defaults, their numbers worked out.
func _head_strokes() -> Array:
	var plain: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/figures/plain.json"))
	var pieces: Array = plain["pieces"]
	for i in pieces.size():
		if String((pieces[i] as Dictionary).get("name", "")) == "head":
			pieces[i] = {"name": "head", "form": "head", "color": "#e8c2a6"}
	for p: Dictionary in FigureForm.expanded(plain)["pieces"]:
		if String(p.get("name", "")) == "head":
			return p["strokes"]
	return []


# The strokes near [param box_in] as a cull that keeps each stroke only as far as its own blend reaches.
func _own_reach(f: Dictionary, box_in: AABB) -> Array:
	var lo := box_in.position
	var hi := box_in.end
	var x0 := 0.0 if lo.x <= 0.0 and hi.x >= 0.0 else minf(absf(lo.x), absf(hi.x))
	var x1 := maxf(absf(lo.x), absf(hi.x))
	lo.x = x0
	hi.x = x1
	var folded := AABB(lo, hi - lo)
	var ids := PackedInt32Array()
	var segs: Array = []
	var LO: PackedVector3Array = f["lo"]
	var HI: PackedVector3Array = f["hi"]
	var K: PackedFloat32Array = f["k"]
	var list: Array = f["strokes"]
	for si in list.size():
		var e: Dictionary = list[si]
		if not (e["box"] as AABB).intersects(folded):
			continue
		var g := K[si] * Props.SCULPT_REACH
		var mine := PackedInt32Array()
		for j in range(int(e["from"]), int(e["to"])):
			if LO[j].x - g <= hi.x and HI[j].x + g >= lo.x and LO[j].y - g <= hi.y and HI[j].y + g >= lo.y \
					and LO[j].z - g <= hi.z and HI[j].z + g >= lo.z:
				mine.append(j)
		if int(e["to"]) > int(e["from"]) and mine.is_empty():
			continue
		ids.append(si)
		segs.append(mine)
	return [ids, segs]
