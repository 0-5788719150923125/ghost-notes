extends "res://tests/unit_ok_case.gd"

## Lines of equal height out of a sampled field (src/geometry/contour.gd):
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=contour_unit`)
##
## - A cone's lines are rings: each level one line, closed, its points as far from the middle as its height says. Control: at a
##   level above the cone there is none.
## - A line that leaves the grid is open. Smoothing keeps a ring closed and simplifying keeps it within its tolerance.
## - The hatching belongs to the ground: the same ground read from a corner a few cells along is ruled in the same places.
##   Control: told the corner has not moved, it is not.

const N := 41


func _init() -> void:
	var cone := PackedFloat32Array()
	for y in N:
		for x in N:
			cone.append(1.0 - Vector2(x - 20, y - 20).length() / 20.0)
	var rings := Contour.new().extract(cone, N, N, 0.25, 0.25, 4)
	var whole := true
	var off := 0.0
	for k in 3:
		whole = whole and rings[k].lines.size() == 1 and _closed(rings[k].lines[0])
		for p in rings[k].lines[0]:
			off = maxf(off, absf(p.distance_to(Vector2(20, 20)) - 20.0 * (0.75 - 0.25 * k)))
	_ok(whole, "a cone's levels are one closed ring each")
	_ok(off < 0.1, "...as far out as their height says (%.3f cells off)" % off)
	_ok(rings[3].lines.is_empty() or rings[3].lines[0].size() < 8, "control: none round the very top")
	var low := Contour.new().extract(cone, N, N, -0.2, 0.1, 1)[0].lines
	_ok(low.size() == 4 and not _closed(low[0]), "a line that leaves the grid is open, one to a corner (%d)" % low.size())
	var soft := Contour.smooth(rings[0].lines, 2)
	var few := Contour.simplify(soft, 0.1)
	_ok(_closed(soft[0]) and _closed(few[0]) and few[0].size() < soft[0].size(),
		"smoothed and simplified, a ring is closed still")
	var far := 0.0
	for p in few[0]:
		far = maxf(far, absf(p.distance_to(Vector2(20, 20)) - 15.0))
	_ok(far < 0.3, "...and where it was (%.3f cells off)" % far)
	_hatch()
	print("contour_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _closed(p: PackedVector2Array) -> bool:
	return p.size() > 3 and p[0].distance_to(p[p.size() - 1]) < 0.001


func _hatch() -> void:
	var here := _rules(Vector2.ZERO, Vector2.ZERO)
	_ok(here.size() > 16, "a band is ruled (%d corners)" % here.size())
	_ok(_unlike(here, _rules(Vector2(3, 2), Vector2(3, 2))) < 0.01,
		"read from a corner three cells along, the rules stand where they did")
	_ok(_unlike(here, _rules(Vector2(3, 2), Vector2.ZERO)) > 0.1, "control: not told its corner moved, they do not")


## How far the rules' offsets across their run lie from the lattice [param a]'s first stands on, most of [param b]'s, in cells.
func _unlike(a: PackedFloat32Array, b: PackedFloat32Array) -> float:
	var most := 0.0
	for x in b:
		var near := INF
		for y in a:
			near = minf(near, absf(x - y))
		most = maxf(most, near)
	return most


## Where each rule over flat ground lies across its own run, from the ground's origin, ruled with the grid's corner at
## [param at], told it is at [param told].
func _rules(at: Vector2, told: Vector2) -> PackedFloat32Array:
	var flat := PackedFloat32Array()
	flat.resize(N * N)
	flat.fill(0.5)
	var tb := TriBatch.new()
	Contour.hatch(tb, flat, N, N, 0.4, 0.6, 0.7, 2.7, 0.5, Color.BLACK, 0.01, Vector2.ZERO, Vector2.ONE, told)
	var across := Vector2.from_angle(0.7).orthogonal()
	var out := PackedFloat32Array()
	for i in tb.pts.size():
		var d := (tb.pts[i] + at).dot(across)
		if absf(d) < 8.0:
			out.append(d)
	return out
