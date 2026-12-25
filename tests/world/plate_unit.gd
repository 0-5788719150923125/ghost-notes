extends "res://tests/unit_ok_case.gd"

## plate_unit - plates laid on a figure and on what it wears under them (FigureParts.plate; the plate styles of
## data/figures/garments.json): Juno's cuisse, a surcoat worn over it at its least ease and no flare (so that, made
## without the cuisse under it, it would pass through it) and her pauldron over that, on the plain body, each made in its
## layer as FigureBuild makes it.
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=plate_unit`)
##
## - THICKNESS AS ASKED: every point of each lame's outside is as far from its inside's faces as its `thick` and `rim` ask
##   there, within a tenth.
## - EASE AS ASKED: every point of each lame's inside is as far from the nearest of what is under it - the body (its nearest
##   point found down the body's fields' slope) and the faces of the worn things below it squarely - as its `ease` asks, within
##   a tenth; where it rides up over the edge of one below it (`ride`) or bridges a hollow (`bridge`), no nearer than that.
## - NO LAYER THROUGH THE ONE UNDER IT: no point of a plate's inside within the body or squarely behind the faces of a worn
##   thing below it, and no point of the surcoat behind the cuisse it is worn over. CONTROL: the surcoat made without the
##   cuisse under it passes through it.
##
## Group: figures

const SHARE := 0.1
const THROUGH := 0.02
## The surcoat's measures: as close over the cuisse as it is made.
const TIGHT := {"ease": 0.2, "flare": 0.0}


func _initialize() -> void:
	print("plate_unit")
	var made := FigureForm.expanded(_wearing(FigureLibrary.plain(), ["cuisse", "surcoat", "pauldron"],
		{"surcoat": TIGHT}))
	var rest := FigureBody.rest_of(made["joints"] as Dictionary)
	var body: Array = []
	var worn := {}
	for p: Dictionary in made["pieces"]:
		if FigureBuild._is_worn(p):
			worn[String(p["name"])] = p
		else:
			body.append(p)
	var fields := _fields(worn["pauldron"] as Dictionary, body)
	var cuisse := _plate(worn["cuisse"] as Dictionary, body, [])
	var cuisse_faces := _faces(cuisse["outer_verts"], _grid_index(cuisse["lames"] as Array), cuisse["outer_normals"])
	var g: Dictionary = worn["surcoat"]
	var cover: Array = []
	var keep: Array = []
	for one: Array in FigureBuild._garment_cover(g, body):
		var f := Props.field_of(one[0] as Array, bool(one[1]))
		keep.append(f)
		if bool(one[2]):
			cover.append(f)
	var cuisse_layer := FigureParts.worn_layer(cuisse["outer_verts"], cuisse["outer_normals"], cuisse["outer_index"])
	var surcoat := FigureParts.garment(cover, keep, g["garment"] as Dictionary, rest, [cuisse_layer])
	var surcoat_faces := _faces(surcoat["outer_verts"], _outer_index(surcoat), surcoat["outer_normals"])
	var surcoat_layer := FigureParts.worn_layer(surcoat["outer_verts"], surcoat["outer_normals"], surcoat["outer_index"])
	var pauldron := _plate(worn["pauldron"] as Dictionary, body, [cuisse_layer, surcoat_layer])
	var pl_fields := fields
	for which: Array in [["cuisse", cuisse, _fields(worn["cuisse"] as Dictionary, body), []],
			["pauldron", pauldron, pl_fields, [cuisse_faces, surcoat_faces]]]:
		var name: String = which[0]
		var plate: Dictionary = which[1]
		var under: Array = which[2]
		var below: Array = (which[3] as Array).duplicate()
		var k := 0
		for lame: Dictionary in plate["lames"]:
			k += 1
			var thick := _thickness(lame)
			_ok(thick < SHARE, "%s, lame %d: its thickness as asked within %.3f of it everywhere" % [name, k, thick])
			var ease := _ease(lame, under, below)
			_ok(ease < SHARE, "%s, lame %d: its ease as asked within %.3f of it everywhere" % [name, k, ease])
			var through := _through(lame["inner"] as PackedVector3Array, under, below)
			_ok(through < THROUGH, "%s, lame %d: its inside %.2f mm into what is under it at most" % [name, k, through * 10.0])
			# (the next lame is laid over this one)
			below.append(_faces(lame["outer"], _grid_index([lame]), lame["normals"]))
	var sur_through := _through(surcoat["verts"] as PackedVector3Array, [], [cuisse_faces])
	_ok(sur_through < THROUGH, "the surcoat %.2f mm behind the cuisse under it at most" % (sur_through * 10.0))
	var bare := FigureParts.garment(cover, keep, g["garment"] as Dictionary, rest)
	var sunk := _through(bare["verts"] as PackedVector3Array, [], [cuisse_faces])
	_ok(sunk > THROUGH * 2.0, "CONTROL: made without the cuisse under it, the surcoat is %.1f mm behind it" % (sunk * 10.0))
	print("plate_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


# Body [param spec] wearing [param styles], each with its [param measures] if any.
func _wearing(spec: Dictionary, styles: Array, measures: Dictionary) -> Dictionary:
	var out := spec.duplicate(true)
	for st: String in styles:
		var piece := {"name": st, "garment": st}
		if measures.has(st):
			piece["measures"] = measures[st]
		(out["pieces"] as Array).append(piece)
	return out


# The fields of the body's pieces worn piece [param g] lies over.
func _fields(g: Dictionary, body: Array) -> Array:
	var out: Array = []
	for one: Array in FigureBuild._garment_cover(g, body):
		if bool(one[2]):
			out.append(Props.field_of(one[0] as Array, bool(one[1])))
	return out


func _plate(g: Dictionary, body: Array, lower: Array) -> Dictionary:
	return FigureParts.plate(_fields(g, body), lower, g["plate"] as Dictionary, FigureBody.rest_of(_joints_of(body)))


func _joints_of(_body: Array) -> Dictionary:
	return FigureForm.expanded(FigureLibrary.plain())["joints"]


# The triangles of each lame's grid ([param lames]), its points numbered as the lames' outsides one after another.
func _grid_index(lames: Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	var base := 0
	for lame: Dictionary in lames:
		var cols := int(lame["cols"])
		var n := (lame["outer"] as PackedVector3Array).size()
		var rows := n / cols - 1
		for r in rows:
			for c in cols - 1:
				var q := base + r * cols + c
				out.append_array(PackedInt32Array([q, q + 1, q + cols + 1, q, q + cols + 1, q + cols]))
		base += n
	return out


# A garment's outside's triangles: those of its first `outer_verts` points alone.
func _outer_index(m: Dictionary) -> PackedInt32Array:
	var n := (m["outer_verts"] as PackedVector3Array).size()
	var index: PackedInt32Array = m["index"]
	var out := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if index[t] < n and index[t + 1] < n and index[t + 2] < n:
			out.append_array(PackedInt32Array([index[t], index[t + 1], index[t + 2]]))
	return out


# Faces to measure against: `{verts, index, ups (each point's way out, for which side of them a point is), bins}`.
func _faces(verts: PackedVector3Array, index: PackedInt32Array, ups: PackedVector3Array) -> Dictionary:
	var bins := {}
	for t in range(0, index.size(), 3):
		var lo := verts[index[t]].min(verts[index[t + 1]]).min(verts[index[t + 2]])
		var hi := verts[index[t]].max(verts[index[t + 1]]).max(verts[index[t + 2]])
		for x in range(floori(lo.x / 2.0), floori(hi.x / 2.0) + 1):
			for y in range(floori(lo.y / 2.0), floori(hi.y / 2.0) + 1):
				for z in range(floori(lo.z / 2.0), floori(hi.z / 2.0) + 1):
					var key := Vector3i(x, y, z)
					var bin: PackedInt32Array = bins.get(key, PackedInt32Array())
					bin.append(t)
					bins[key] = bin
	return {"verts": verts, "index": index, "ups": ups, "bins": bins}


# The nearest point of faces [param f] to [param p] within 4 cm: [distance, signed (+ on the side its points face), whether
# [param p] is square to them there (in front or behind, not beside an edge)]; INF none.
func _nearest(f: Dictionary, p: Vector3) -> Array:
	var verts: PackedVector3Array = f["verts"]
	var index: PackedInt32Array = f["index"]
	var ups: PackedVector3Array = f["ups"]
	var best := INF
	var signed := INF
	var square := false
	var seen := {}
	var c := Vector3i((p / 2.0).floor())
	for dx in range(-2, 3):
		for dy in range(-2, 3):
			for dz in range(-2, 3):
				var ids: Variant = (f["bins"] as Dictionary).get(c + Vector3i(dx, dy, dz))
				if ids == null:
					continue
				for t: int in (ids as PackedInt32Array):
					if seen.has(t):
						continue
					seen[t] = true
					var a := verts[index[t]]
					var b := verts[index[t + 1]]
					var cc := verts[index[t + 2]]
					var q := _on_triangle(p, a, b, cc)
					var d := p.distance_to(q)
					if d < best:
						best = d
						var up := (ups[index[t]] + ups[index[t + 1]] + ups[index[t + 2]]).normalized()
						signed = d if (p - q).dot(up) >= 0.0 else -d
						square = d < 1e-4 or absf((p - q).dot(up)) > 0.7 * d
	return [best, signed, square]


# The point of triangle [param a] [param b] [param c] nearest [param p].
func _on_triangle(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var ab := b - a
	var ac := c - a
	var ap := p - a
	var d1 := ab.dot(ap)
	var d2 := ac.dot(ap)
	if d1 <= 0.0 and d2 <= 0.0:
		return a
	var bp := p - b
	var d3 := ab.dot(bp)
	var d4 := ac.dot(bp)
	if d3 >= 0.0 and d4 <= d3:
		return b
	var vc := d1 * d4 - d3 * d2
	if vc <= 0.0 and d1 >= 0.0 and d3 <= 0.0:
		return a + ab * (d1 / (d1 - d3))
	var cp := p - c
	var d5 := ab.dot(cp)
	var d6 := ac.dot(cp)
	if d6 >= 0.0 and d5 <= d6:
		return c
	var vb := d5 * d2 - d1 * d6
	if vb <= 0.0 and d2 >= 0.0 and d6 <= 0.0:
		return a + ac * (d2 / (d2 - d6))
	var va := d3 * d6 - d5 * d4
	if va <= 0.0 and (d4 - d3) >= 0.0 and (d5 - d6) >= 0.0:
		return b + (c - b) * ((d4 - d3) / ((d4 - d3) + (d5 - d6)))
	var den := 1.0 / (va + vb + vc)
	return a + ab * (vb * den) + ac * (vc * den)


# The worst share by which a lame's outside stands off its inside's faces other than its `tall` asks.
func _thickness(lame: Dictionary) -> float:
	var inner: PackedVector3Array = lame["inner"]
	var outer: PackedVector3Array = lame["outer"]
	var tall: PackedFloat32Array = lame["tall"]
	var faces := _faces(inner, _grid_index([{"outer": inner, "cols": lame["cols"]}]), outer)
	var worst := 0.0
	for i in outer.size():
		var d := float(_nearest(faces, outer[i])[0])
		worst = maxf(worst, absf(d - tall[i]) / tall[i])
	return worst


# The worst share by which a lame's inside stands off the nearest of what is under it ([param under] fields, [param below]
# faces) other than its `ease` asks.
func _ease(lame: Dictionary, under: Array, below: Array) -> float:
	var inner: PackedVector3Array = lame["inner"]
	var ease: PackedFloat32Array = lame["ease"]
	var ride: PackedFloat32Array = (lame["ride"] as PackedFloat32Array).duplicate()
	for i in ride.size():
		ride[i] += (lame["bridge"] as PackedFloat32Array)[i]
	var on := _fall(under, inner)
	var worst := 0.0
	for i in inner.size():
		var d := inner[i].distance_to(on[i])
		for f: Dictionary in below:
			var got := _nearest(f, inner[i])
			if bool(got[2]):
				d = minf(d, float(got[0]))
		var off := (d - ease[i]) / maxf(ease[i], 0.05)
		worst = maxf(worst, absf(off) if ride[i] < 0.01 else -off)
	return worst


# The surface of fields [param under] nearest each of [param pts]: down the union's slope, by central differences.
func _fall(under: Array, pts: PackedVector3Array) -> PackedVector3Array:
	var q := pts.duplicate()
	var box := AABB(pts[0], Vector3.ZERO)
	for p in pts:
		box = box.expand(p)
	var nears: Array = []
	for f: Dictionary in under:
		nears.append(Props._near(f, box.grow(4.0)))
	var h := 0.02
	for step in 8:
		for i in q.size():
			var d := _union(under, nears, q[i])
			var g := Vector3(_union(under, nears, q[i] + Vector3(h, 0, 0)) - _union(under, nears, q[i] - Vector3(h, 0, 0)),
				_union(under, nears, q[i] + Vector3(0, h, 0)) - _union(under, nears, q[i] - Vector3(0, h, 0)),
				_union(under, nears, q[i] + Vector3(0, 0, h)) - _union(under, nears, q[i] - Vector3(0, 0, h))) / (2.0 * h)
			if g.length_squared() > 1e-8:
				q[i] -= g * d / g.length_squared()
	return q


func _union(under: Array, nears: Array, p: Vector3) -> float:
	var best := INF
	for k in under.size():
		best = minf(best, Props._sample(under[k] as Dictionary, nears[k] as Array, PackedVector3Array([p]))[0])
	return best


# How far (centimeters) the deepest of [param pts] is inside fields [param under] or behind faces [param below] (within 2 cm of
# them, squarely behind).
func _through(pts: PackedVector3Array, under: Array, below: Array) -> float:
	var deepest := 0.0
	if not under.is_empty():
		var box := AABB(pts[0], Vector3.ZERO)
		for p in pts:
			box = box.expand(p)
		for f: Dictionary in under:
			var d := Props._sample(f, Props._near(f, box.grow(2.0)), pts)
			for v in d:
				deepest = maxf(deepest, -v)
	for f: Dictionary in below:
		for p in pts:
			var got := _nearest(f, p)
			var s := float(got[1])
			if s < 0.0 and -s < 2.0 and bool(got[2]):
				deepest = maxf(deepest, -s)
	return deepest
