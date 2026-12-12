extends "res://tests/unit_ok_case.gd"

## sheet_wrap_unit - a flat sheet laid round a curved surface ([SheetWrap]), on a drum and a ball made here:
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=sheet_wrap_unit`)
##
## - On a drum every point of the sheet stands its stand off the wall, and is as far round it as it is across the sheet (control:
##   the flat sheet's side is well off the wall); a band as long as the drum is round meets itself behind.
## - On a ball every point stands off it too, and the frame's way out is the ball's.
## - A flat wall bends nothing, nor does one whose edge alone is round; a surface turned away or out of reach is no rest.
## - Triangles bent on it are cut to the sheet's fineness, keep the way they are wound and their area (control: uncut, a triangle
##   as wide as the sheet is far inside the wall).

const R := 0.04
const OFF := 0.0002


func _initialize() -> void:
	print("sheet_wrap_unit")
	_drum()
	_ball()
	_flat()
	_bent()
	print("sheet_wrap_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _laid(ground: SheetWrap.Ground, size: Vector2) -> SheetWrap:
	var middle := SheetWrap.rest(ground, 0.006)
	return SheetWrap.on(ground, size, middle, OFF) if not middle.is_empty() else null


func _drum() -> void:
	var w := _laid(_round(false), Vector2(0.046, 0.038))
	_ok(w != null, "a sheet on a drum is bent")
	if w == null:
		return
	var off := 0.0
	var along := 0.0
	var high := 0.0
	for x: float in [-0.023, -0.011, 0.0, 0.007, 0.023]:
		for y: float in [-0.019, 0.0, 0.012, 0.019]:
			var p := w.point(Vector3(x, y, 0.0)) + Vector3(0.0, 0.0, R + OFF)
			off = maxf(off, absf(Vector2(p.x, p.z).length() - R - OFF))
			along = maxf(along, absf(atan2(p.x, p.z) * R - x))
			high = maxf(high, absf(p.y - y))
	_ok(off < 0.0001 and along < 0.0002 and high < 0.0002,
		"every point is on the wall, as far round it as across the sheet (off %.5f, along %.5f, up %.5f m)" % [off, along, high])
	_ok(Vector2(0.023, R + OFF).length() - R > 0.005, "control: the flat sheet's side is off the wall")
	var band := _laid(_round(false), Vector2(TAU * R, 0.02))
	_ok(band != null and band.point(Vector3(PI * R, 0.0, 0.0)).distance_to(band.point(Vector3(-PI * R, 0.0, 0.0))) < 0.001,
		"a band as long as the drum is round meets itself")


func _ball() -> void:
	var w := _laid(_round(true), Vector2(0.05, 0.05))
	var off := 0.0
	var out := 1.0
	for x: float in [-0.025, 0.0, 0.02]:
		for y: float in [-0.025, 0.0, 0.02]:
			var p := w.point(Vector3(x, y, 0.0)) + Vector3(0.0, 0.0, R + OFF)
			off = maxf(off, absf(p.length() - R - OFF))
			out = minf(out, w.turned(Vector3(x, y, 0.0)).z.dot(p.normalized()))
	_ok(off < 0.0001 and out > 0.999, "on a ball it lies on it every way, facing out (off %.5f, facing %.4f)" % [off, out])


func _flat() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	_quad(v, n, Vector3(-0.1, -0.1, -0.0002), Vector3(0.2, 0.0, 0.0), Vector3(0.0, 0.2, 0.0))
	_ok(not SheetWrap.rest(SheetWrap.Ground.new(v, n), 0.006).is_empty()
		and _laid(SheetWrap.Ground.new(v, n), Vector2(0.05, 0.03))
		== null, "a flat wall bends nothing")
	# the same wall ending in a round edge just inside the sheet's side
	var ev := PackedVector3Array()
	var en := PackedVector3Array()
	_quad(ev, en, Vector3(-0.1, -0.1, -0.0002), Vector3(0.122, 0.0, 0.0), Vector3(0.0, 0.2, 0.0))
	var last := Vector2(0.022, -0.0002)
	for k in range(1, 13):
		var a := PI * 0.5 * float(k) / 12.0
		var next := Vector2(0.022 + sin(a) * 0.01, -0.0102 + cos(a) * 0.01)
		_quad(ev, en, Vector3(last.x, -0.1, last.y), Vector3(next.x - last.x, 0.0, next.y - last.y), Vector3(0.0, 0.2, 0.0))
		last = next
	_ok(_laid(SheetWrap.Ground.new(ev, en), Vector2(0.05, 0.03)) == null, "nor does a wall only its edge is round of")
	var far := PackedVector3Array()
	var back := PackedVector3Array()
	for i in v.size():
		far.append(v[i] - Vector3(0.0, 0.0, 0.02))
		back.append(-n[i])
	_ok(SheetWrap.rest(SheetWrap.Ground.new(far, n), 0.006).is_empty() and SheetWrap.rest(SheetWrap.Ground.new(v, back),
		0.006).is_empty(), "a wall out of reach, or facing away, is no rest")


func _bent() -> void:
	var w := _laid(_round(false), Vector2(0.046, 0.038))
	var v := PackedVector3Array([Vector3(-0.02, -0.015, 0.0), Vector3(0.0, 0.015, 0.0), Vector3(0.02, -0.015, 0.0)])
	var n := PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	var got := w.bent(v, n, PackedVector2Array([Vector2.ZERO, Vector2.ONE, Vector2.RIGHT]))
	var bv: PackedVector3Array = got[Mesh.ARRAY_VERTEX]
	var bn: PackedVector3Array = got[Mesh.ARRAY_NORMAL]
	var area := 0.0
	var wrong := 0
	var deepest := 0.0
	for t in range(0, bv.size(), 3):
		var up := (bv[t + 1] - bv[t]).cross(bv[t + 2] - bv[t])
		area += up.length() * 0.5
		wrong += int(up.dot(bn[t]) > 0.0)
		var mid := (bv[t] + bv[t + 1] + bv[t + 2]) / 3.0 + Vector3(0.0, 0.0, R + OFF)
		deepest = maxf(deepest, R + OFF - Vector2(mid.x, mid.z).length())
	_ok(bv.size() > 30 and wrong == 0 and absf(area - 0.0006) < 0.000012 and deepest < OFF,
		"a triangle bent on it is cut fine, wound as it was, as large as it was, and never in the wall (%d, %d wrong, %.6f m2, %.6f m)"
			% [bv.size() / 3, wrong, area, deepest])
	var chord := (w.point(v[0]) + w.point(v[1]) + w.point(v[2])) / 3.0 + Vector3(0.0, 0.0, R + OFF)
	_ok(R + OFF - Vector2(chord.x, chord.z).length() > OFF * 4.0, "control: uncut, its middle is in the wall")


## A drum (or, [param ball], a ball) of radius [constant R] about y, its nearest point just behind the origin.
func _round(ball: bool) -> SheetWrap.Ground:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var rows := 48 if ball else 1
	for i in 96:
		for j in rows:
			var at: Array[Vector3] = []
			var out: Array[Vector3] = []
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var a := TAU * float(i + c.x) / 96.0
				var e := -PI * 0.5 + PI * float(j + c.y) / float(rows)
				var d := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e)) if ball else Vector3(sin(a), 0.0, cos(a))
				out.append(d)
				at.append(d * R + Vector3(0.0, 0.0 if ball else float(c.y) * 0.1 - 0.05, -R - OFF))
			for k: int in [0, 1, 2, 0, 2, 3]:
				v.append(at[k])
				n.append(out[k])
	return SheetWrap.Ground.new(v, n)


func _quad(v: PackedVector3Array, n: PackedVector3Array, at: Vector3, across: Vector3, up: Vector3) -> void:
	for p: Vector3 in [at, at + across, at + across + up, at, at + across + up, at + up]:
		v.append(p)
		n.append(across.cross(up).normalized())
