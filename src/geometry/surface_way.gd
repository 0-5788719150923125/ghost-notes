extends RefCounted
class_name SurfaceWay

## SurfaceWay - ways over a flat rect, found round what stands on it: a grid of cells over the rect (meters, its corner the
## origin), a cell closed where a thing stands with a margin round it, each open cell as dear to cross as a weigh makes it, and
## the cheapest way between two points through the open cells. What a run lying on a surface is routed by ([Growth]).
##
## - [method stand]: what stands there (rects), each cell's room to the nearest kept exactly ([method room_at]).
## - [method weigh]: each open cell's cost from its middle and its room, plus what [method dear_along] laid on it (a run already
##   lying there, dearer for the next).
## - [method way]: the cheapest way, cell middles in meters ([] for none); [method flood]: every open cell reached from a point.
## - By cell, for a router that keeps its own costs ([CordLay]): [method close_outline], [method close_where], [method set_costs],
##   [method cost_at] and [method set_cost], [method cells] (the cheapest way as cells), [method sees], [method free_near].
##
## Test: tests/geometry/surface_way_unit.gd.

## The rect's size (meters) and its cells' (square).
var size := Vector2.ZERO
var cell := 0.02
var _grid := AStarGrid2D.new()
var _n := Vector2i.ZERO
var _feet: Array[Rect2] = []
var _room := PackedFloat32Array()     # each cell: how far its middle is from the nearest thing standing (m)
var _dear := PackedFloat32Array()     # each cell: what [method dear_along] laid on it


## A grid over a rect [param over] (meters), [param cell_m] a cell; [param octile] its ways reckoned octile (a diagonal step
## costs its own length on a grid of eight ways), else straight.
func _init(over: Vector2, cell_m: float, octile := false) -> void:
	size = over
	cell = cell_m
	_n = Vector2i(maxi(1, ceili(size.x / cell)), maxi(1, ceili(size.y / cell)))
	_grid.region = Rect2i(Vector2i.ZERO, _n)
	_grid.cell_size = Vector2.ONE
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE if octile else AStarGrid2D.HEURISTIC_EUCLIDEAN
	if octile:
		_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_room.resize(_n.x * _n.y)
	_room.fill(INF)
	_dear.resize(_n.x * _n.y)


## What stands on the rect: [param feet] (Rect2s in its own meters), each cell within [param margin] of one closed.
func stand(feet: Array, margin: float) -> void:
	_feet.assign(feet)
	for j in _n.y:
		for i in _n.x:
			var c := Vector2i(i, j)
			var p := at_cell(c)
			_room[j * _n.x + i] = room_at(p)
			_grid.set_point_solid(c, blocked(p, margin))


## How far [param p] is from the nearest thing standing (m; 0 inside one, INF with none).
func room_at(p: Vector2) -> float:
	var least := INF
	for rect in _feet:
		least = minf(least, Vector2(maxf(maxf(rect.position.x - p.x, p.x - rect.end.x), 0.0),
			maxf(maxf(rect.position.y - p.y, p.y - rect.end.y), 0.0)).length())
	return least


## Whether [param p] lies within [param margin] of a thing standing (each rect grown by it).
func blocked(p: Vector2, margin: float) -> bool:
	for rect in _feet:
		if rect.grow(margin).has_point(p):
			return true
	return false


## Whether the cell under [param p] is closed.
func closed(p: Vector2) -> bool:
	return _grid.is_point_solid(cell_of(p))


## Each open cell's cost to cross: [param cost] `(p: Vector2, room: float) -> float` of its middle and its room, plus what
## [method dear_along] laid on it.
func weigh(cost: Callable) -> void:
	for j in _n.y:
		for i in _n.x:
			var c := Vector2i(i, j)
			if not _grid.is_point_solid(c):
				_grid.set_point_weight_scale(c, float(cost.call(at_cell(c), _room[j * _n.x + i])) + _dear[j * _n.x + i])


## Each cell a run along [param path] ([param radii] thick at its points) lies over made [param by] dearer at the next weigh
## (the most laid on a cell, not their sum).
func dear_along(path: PackedVector2Array, radii: PackedFloat32Array, by: float) -> void:
	for k in path.size():
		var reach := ceili((radii[k] + cell) / cell)
		var c := cell_of(path[k])
		for dx in range(-reach, reach + 1):
			for dz in range(-reach, reach + 1):
				var n := c + Vector2i(dx, dz)
				if n.x >= 0 and n.x < _n.x and n.y >= 0 and n.y < _n.y:
					_dear[n.y * _n.x + n.x] = maxf(_dear[n.y * _n.x + n.x], by)


## The cheapest way from [param from] to [param to] through the open cells, their middles in meters; [] where there is none.
func way(from: Vector2, to: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for c in _grid.get_point_path(cell_of(from), cell_of(to), false):
		out.append(at_cell(Vector2i(int(c.x), int(c.y))))
	return out


## Every open cell reached from [param from] over open cells (side by side, never corner to corner), their middles in the order
## a depth-first flood comes to them.
func flood(from: Vector2) -> PackedVector2Array:
	var start := cell_of(from)
	var seen := {start: true}
	var front: Array[Vector2i] = [start]
	var out := PackedVector2Array()
	while not front.is_empty():
		var c: Vector2i = front.pop_back()
		out.append(at_cell(c))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n := c + d
			if _grid.is_in_boundsv(n) and not seen.has(n) and not _grid.is_point_solid(n):
				seen[n] = true
				front.append(n)
	return out


## The middles of every [param every]th open cell along one edge of the rect ([param edge]: `start` or `end` of its height, `left`
## or `right` of its width), short of its two corners.
func edge_cells(edge: String, every: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	var along_x := edge in ["start", "end"]
	var n := _n.x if along_x else _n.y
	for i in range(1, n - 1, maxi(1, every)):
		var c := Vector2i(i, 0 if edge == "start" else _n.y - 1) if along_x else Vector2i(0 if edge == "left" else _n.x - 1, i)
		if not _grid.is_point_solid(c):
			out.append(at_cell(c))
	return out


## Every cell inside [param outline] grown by [param margin] closed.
func close_outline(outline: PackedVector2Array, margin: float) -> void:
	for poly in Geometry2D.offset_polygon(outline, margin):
		var grown: PackedVector2Array = poly
		var bb := Rect2(grown[0], Vector2.ZERO)
		for q in grown:
			bb = bb.expand(q)
		var c0 := cell_at(bb.position)
		var c1 := cell_at(bb.end)
		for j in range(maxi(c0.y, 0), mini(c1.y, _n.y - 1) + 1):
			for i in range(maxi(c0.x, 0), mini(c1.x, _n.x - 1) + 1):
				if Geo.has_point(grown, at_cell(Vector2i(i, j))):
					_grid.set_point_solid(Vector2i(i, j), true)


## Every cell whose middle [param test] `(p: Vector2) -> bool` holds closed.
func close_where(test: Callable) -> void:
	for j in _n.y:
		for i in _n.x:
			if bool(test.call(at_cell(Vector2i(i, j)))):
				_grid.set_point_solid(Vector2i(i, j), true)


## Each cell's cost to cross set to [param cost] `(c: Vector2i) -> float`.
func set_costs(cost: Callable) -> void:
	for j in _n.y:
		for i in _n.x:
			_grid.set_point_weight_scale(Vector2i(i, j), float(cost.call(Vector2i(i, j))))


## Cell [param c]'s cost to cross, and set it to [param w].
func cost_at(c: Vector2i) -> float:
	return _grid.get_point_weight_scale(c)


func set_cost(c: Vector2i, w: float) -> void:
	_grid.set_point_weight_scale(c, w)


## The cheapest way from cell [param a] to cell [param b], as cells ([] for none).
func cells(a: Vector2i, b: Vector2i) -> Array[Vector2i]:
	return _grid.get_id_path(a, b)


## Whether every cell on the straight line between cells [param a] and [param b] is open.
func sees(a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for k in range(1, n):
		var c := Vector2i(roundi(lerpf(a.x, b.x, float(k) / float(n))), roundi(lerpf(a.y, b.y, float(k) / float(n))))
		if _grid.is_point_solid(c):
			return false
	return true


## The open cell nearest [param c] within [param rings] cells, or (-1, -1).
func free_near(c: Vector2i, rings: int) -> Vector2i:
	for ring in rings + 1:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var q := c + Vector2i(dx, dy)
				if on_grid(q) and not _grid.is_point_solid(q):
					return q
	return Vector2i(-1, -1)


## Whether cell [param c] is on the grid, and whether it is closed.
func on_grid(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < _n.x and c.y < _n.y


func closed_cell(c: Vector2i) -> bool:
	return _grid.is_point_solid(c)


## How many cells across and along.
func cells_across() -> Vector2i:
	return _n


## The cell [param p] falls in, on the grid or not.
func cell_at(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / cell), floori(p.y / cell))


## The cell [param p] lies in, kept on the grid.
func cell_of(p: Vector2) -> Vector2i:
	return Vector2i(clampi(int(p.x / cell), 0, _n.x - 1), clampi(int(p.y / cell), 0, _n.y - 1))


## The middle of cell [param c] (m).
func at_cell(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * cell, (float(c.y) + 0.5) * cell)
