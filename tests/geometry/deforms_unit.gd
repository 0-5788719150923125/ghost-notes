extends "res://tests/unit_ok_case.gd"

## A chain of nonlinear transforms on a whole shape (src/geometry/deforms.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=deforms_unit`)
##
## - a box cut into bands keeps its area and every piece lies within one band. Control: uncut, a side's triangles span it all.
## - taper narrows the top only; twist turns the top by its angle; lean moves the top, the base kept; bend turns the top's normal
##   by its angle, the height along the curve kept.
## - a curve's points are met at their heights (width, shift), smoothly between.
## - steps chain: each measures what the one before made.
## - what is written wrong is said, and sanitizing drops what changes nothing.


func _init() -> void:
	_slicing()
	_steps()
	_curve()
	_chain()
	_written()
	print("deforms_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A box 2 wide, [param tall] tall and 2 deep, its base at y = 0, as triangles with flat normals.
func _box(tall := 10.0) -> Deforms.Soup:
	var s := Deforms.Soup.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(2.0, tall, 2.0)
	var arr := mesh.get_mesh_arrays()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	for i in idx:
		s.at.append(v[i] + Vector3(0.0, tall * 0.5, 0.0))
		s.normal.append(n[i])
	return s


func _area(s: Deforms.Soup) -> float:
	var a := 0.0
	for t in s.count() / 3:
		a += (s.at[t * 3 + 1] - s.at[t * 3]).cross(s.at[t * 3 + 2] - s.at[t * 3]).length() * 0.5
	return a


## The points of [param s] at height [param y] (within a hair).
func _at_height(s: Deforms.Soup, y: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for p in s.at:
		if absf(p.y - y) < 1e-4:
			out.append(p)
	return out


func _slicing() -> void:
	var box := _box()
	var cut := Deforms.sliced(box, 5)
	_ok(absf(_area(cut) - _area(box)) < 1e-3, "cut into bands, the box keeps its area (%.3f of %.3f)" % [_area(cut), _area(box)])
	var within := true
	for t in cut.count() / 3:
		var lo := minf(cut.at[t * 3].y, minf(cut.at[t * 3 + 1].y, cut.at[t * 3 + 2].y))
		var hi := maxf(cut.at[t * 3].y, maxf(cut.at[t * 3 + 1].y, cut.at[t * 3 + 2].y))
		within = within and hi - lo <= 2.0 + 1e-4
	_ok(within, "every piece lies within one band")
	var spans := false
	for t in box.count() / 3:
		spans = spans or absf(box.at[t * 3].y - box.at[t * 3 + 1].y) > 9.0 or absf(box.at[t * 3].y - box.at[t * 3 + 2].y) > 9.0
	_ok(spans, "control: uncut, a side's triangles span the whole height")
	_ok(not _at_height(cut, 4.0).is_empty(), "a cut makes points at its height")
	var carried := Deforms.Soup.new()
	carried.at = box.at
	carried.normal = box.normal
	carried.widths = PackedInt32Array([1])
	var ys := PackedFloat32Array()
	for p in box.at:
		ys.append(p.y)
	carried.extra = [ys]
	var cc := Deforms.sliced(carried, 4)
	var same := true
	for i in cc.count():
		same = same and absf(cc.extra[0][i] - cc.at[i].y) < 1e-4
	_ok(same and cc.extra[0].size() == cc.count(), "a number carried along is cut with the points")


func _steps() -> void:
	var s := Deforms.sliced(_box(), 10)
	Deforms.worked(s, Deforms.sanitize([{"use": "taper", "by": 0.5}]), 1.0)
	var top := _at_height(s, 10.0)
	var base := _at_height(s, 0.0)
	var wide_top := 0.0
	var wide_base := 0.0
	for p in top:
		wide_top = maxf(wide_top, absf(p.x))
	for p in base:
		wide_base = maxf(wide_base, absf(p.x))
	_ok(absf(wide_top - 0.5) < 1e-3 and absf(wide_base - 1.0) < 1e-3, "taper narrows the top only (%.3f, base %.3f)" % [wide_top,
		wide_base])
	var tw := Deforms.sliced(_box(), 10)
	Deforms.worked(tw, Deforms.sanitize([{"use": "twist", "by": 90.0}]), 1.0)
	var corner_turned := false
	for p in _at_height(tw, 10.0):
		corner_turned = corner_turned or (absf(p.x - -1.0) < 1e-3 and absf(p.z - 1.0) < 1e-3)
	_ok(corner_turned, "twist turns the top by its angle (the corner at +x, +z now at -x, +z)")
	var ln := _box()
	Deforms.worked(ln, Deforms.sanitize([{"use": "lean", "by": [300.0, 0.0]}]), 0.01)
	var top_x := 0.0
	for p in _at_height(ln, 10.0):
		top_x += p.x
	var base_x := 0.0
	for p in _at_height(ln, 0.0):
		base_x += p.x
	_ok(absf(top_x / maxf(_at_height(ln, 10.0).size(), 1) - 3.0) < 1e-3 and absf(base_x) < 1e-3,
		"lean moves the top 300 cm (3 m), the base kept")
	var bn := Deforms.sliced(_box(), 30)
	Deforms.worked(bn, Deforms.sanitize([{"use": "bend", "by": 90.0, "toward": 0.0}]), 1.0)
	# the top's upward normal now points along +x
	var up_top := Vector3.ZERO
	var hi := -INF
	for i in bn.count():
		if bn.at[i].x > hi:
			hi = bn.at[i].x
	for i in bn.count():
		if bn.at[i].x > hi - 0.01 and bn.normal[i].dot(Vector3.RIGHT) > 0.5:
			up_top = bn.normal[i]
	_ok(up_top.dot(Vector3.RIGHT) > 0.99, "a bend of 90° turns the top to face its way (%s)" % str(up_top))
	# the middle line's length is kept: a quarter circle of radius h / (pi / 2), whose top face stands in the plane x = radius
	var reach := 10.0 / (PI * 0.5)
	_ok(absf(hi - reach) < 0.05, "the bend keeps the height along the curve (reaches %.2f, about %.2f)" % [hi, reach])


func _curve() -> void:
	var s := Deforms.sliced(_box(), 16)
	var pts := [{"width": 1.0}, {"width": 2.0, "shift": [100.0, 0.0]}, {"width": 1.0}]
	Deforms.worked(s, Deforms.sanitize([{"use": "curve", "points": pts}]), 0.01)
	var mid := _at_height(s, 5.0)
	var lo := INF
	var hi := -INF
	for p in mid:
		lo = minf(lo, p.x)
		hi = maxf(hi, p.x)
	_ok(absf(hi - lo - 4.0) < 1e-2 and absf((hi + lo) * 0.5 - 1.0) < 1e-2,
		"a curve's middle point is met at its height: twice as wide, moved 1 m (%.3f wide at %.3f)" % [hi - lo, (hi + lo) * 0.5])
	var top := _at_height(s, 10.0)
	var tw := 0.0
	for p in top:
		tw = maxf(tw, absf(p.x))
	_ok(absf(tw - 1.0) < 1e-3, "and its last at the top")
	_ok(Deforms.rows(Deforms.sanitize([{"use": "curve", "points": pts}])) >= 12, "a curve wants bands by its points")


func _chain() -> void:
	var a := Deforms.sliced(_box(), 10)
	Deforms.worked(a, Deforms.sanitize([{"use": "scale", "by": [1.0, 2.0, 1.0]}, {"use": "taper", "by": 0.5}]), 1.0)
	var hi := -INF
	for p in a.at:
		hi = maxf(hi, p.y)
	var top := _at_height(a, 20.0)
	var w := 0.0
	for p in top:
		w = maxf(w, absf(p.x))
	_ok(absf(hi - 20.0) < 1e-3 and absf(w - 0.5) < 1e-3, "steps chain: the taper measures the box the scale made")


func _written() -> void:
	_ok(Deforms.problems([{"use": "twist", "by": 30.0}]).is_empty(), "a chain written right has no problem")
	_ok(not Deforms.problems([{"use": "melt"}]).is_empty(), "an unknown step is said")
	_ok(not Deforms.problems([{"use": "curve", "points": [{"width": 1.0}]}]).is_empty(), "a curve of one point is said")
	_ok(Deforms.sanitize([{"use": "twist", "by": 0.0}, {"use": "scale", "by": [1, 1, 1]}]).is_empty(),
		"sanitizing drops a step that changes nothing")
	_ok(Deforms.rows(Deforms.sanitize([{"use": "taper", "by": 0.3}])) == 0, "a taper needs no bands")
