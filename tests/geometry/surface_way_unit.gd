extends "res://tests/unit_ok_case.gd"

## surface_way_unit - ways over a rect round what stands on it ([SurfaceWay]):
##
## - A way across a 1 by 0.6 m rect round a square standing in its middle exists and no point of it comes within the margin of
##   the square (CONTROL: the square widened to span the rect, there is no way).
## - A run laid along a row of cells makes them dearer: the next way keeps off them where the rect is open.
## - A flood from a point reaches every open cell on its side of a wall and none past it.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=surface_way_unit`)

const SIZE := Vector2(1.0, 0.6)
const SQUARE := Rect2(0.4, 0.15, 0.2, 0.3)
const MARGIN := 0.03


func _init() -> void:
	var w := SurfaceWay.new(SIZE, 0.02)
	w.stand([SQUARE], MARGIN)
	w.weigh(func(_p: Vector2, _room: float) -> float: return 1.0)
	var path := w.way(Vector2(0.05, 0.3), Vector2(0.95, 0.3))
	var into := false
	for p in path:
		into = into or SQUARE.grow(MARGIN).has_point(p)
	_ok(path.size() > 40 and not into, "a way round the square exists (%d cells) and keeps its margin" % path.size())
	var spans := SurfaceWay.new(SIZE, 0.02)
	spans.stand([Rect2(0.4, -0.1, 0.2, 0.8)], MARGIN)
	spans.weigh(func(_p: Vector2, _room: float) -> float: return 1.0)
	_ok(spans.way(Vector2(0.05, 0.3), Vector2(0.95, 0.3)).is_empty(), "CONTROL: the square spanning the rect leaves no way")
	# a run laid along the straight line under the square makes it dear; the next way from end to end goes round it
	var open := SurfaceWay.new(SIZE, 0.02)
	open.stand([], 0.0)
	open.weigh(func(_p: Vector2, _room: float) -> float: return 1.0)
	var first := open.way(Vector2(0.05, 0.1), Vector2(0.95, 0.1))
	var rad := PackedFloat32Array()
	rad.resize(first.size())
	rad.fill(0.01)
	open.dear_along(first, rad, 5.0)
	open.weigh(func(_p: Vector2, _room: float) -> float: return 1.0)
	var second := open.way(Vector2(0.05, 0.3), Vector2(0.95, 0.3))
	var on_first := 0
	for p in second:
		on_first += int(absf(p.y - 0.1) < 0.03)
	_ok(on_first == 0 and second.size() > 0, "a way laid makes its cells dear: the next keeps off them (%d on it)" % on_first)
	# a wall across the rect: a flood from its left reaches only its left
	var walled := SurfaceWay.new(SIZE, 0.02)
	walled.stand([Rect2(0.49, -0.1, 0.02, 0.8)], 0.0)
	var reached := walled.flood(Vector2(0.1, 0.3))
	var past := false
	for p in reached:
		past = past or p.x > 0.5
	_ok(not past and reached.size() >= 24 * 30 - 30, "a flood stays on its side of a wall (%d cells)" % reached.size())
	quit(1 if _fails > 0 else 0)
