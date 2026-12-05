extends RefCounted
class_name CableLay

## CableLay - cables laid over a surface from a panel's row of sockets ([method lay]), a primitive a layout recipe sets (its
## `cables` row, [Layout]): each a soft cord ([Rope]) laid first as a hand would lay it - round everything standing on the surface
## over a grid ([method _grid]), along its back where it can, beside the cables laid before it - wandering a little where it has
## room ([method _roomy]), then let fall and settled: draped over the roots in its way and over the cables laid before it where it
## crosses them, resting on the surface, never through what stands there. Each runs to a thing that takes a cable, plugged into
## the part it stands on, on a side facing the panel ([method ports_of]); the sockets go to the things in order from the left. The
## rest are laid round the panel to the surface's far edge and fall over it, down out of sight.
##
## The surface's frame is x across and z toward the viewer (m), its top at `y`, its edges `w` wide, `far` and `near`. The row's
## numbers: `count` sockets from the panel's `socket` (x, y, z off its place) a `step` apart along x, its front `front` before
## its place; each cable `radius` thick, a rope of `link` long links this `stiff`, let fall from `drop` over its way; `plug` how
## far it comes straight out of a socket or a port, `gap` how far it keeps from a thing, a root or another cable; each corner on
## the top turned on the rope's least bend in points `fillet_step` apart, the rest rounded `round` along either side; a corner set
## out from what it turns round in `corner_steps` steps of `corner_step`, its rounding `corner_spare` clear; a `meander` (how far,
## how long) faded over `meander_fade` links where it has no room; `edge_keep` back from the edges as it wanders, laid `edge_room`
## in from the back and the ends, falling `edge_clear` from a root over the far edge; the grid's `cell`, `room` kept from what
## stands, the front `front_dear` dearer than the back and a cell `beside` dearer once a cable lies on it; laid no more than
## `ahead` forward of its port; up to `port_tries` sides of a thing tried, none facing its front or the eye more than
## `port_front` (a cosine), each `port_apart` (radians) from the last.

var _w := 0.0
var _far := 0.0
var _near := 0.0
var _y := 0.0
var _edges: Array = []
var _parts := {}
var _clear: Array = []
var _count := 0
var _socket: Array = []           # x, y, z off the panel's place, kept as numbers: a socket's x is reckoned before it is a vector
var _step := 0.0
var _panel_front := 0.0
var _r := 0.0
var _link := 0.0
var _stiff := 0.0
var _drop := 0.0
var _plug := 0.0
var _gap := 0.0
var _fillet_step := 0.0
var _round := 0.0
var _corner_step := 0.0
var _corner_steps := 0
var _corner_spare := 0.0
var _meander := Vector2.ZERO
var _fade := 0
var _edge_keep := 0.0
var _edge_room := 0.0
var _edge_clear := 0.0
var _cell := 0.0
var _room := 0.0
var _front_dear := 0.0
var _beside := 0.0
var _ahead := 0.0
var _port_tries := 0
var _port_front := 0.0
var _port_apart := 0.0


## Cables by the recipe's `cables` row [param rule] over [param surface] (`{w, far, near, y}`), round [param parts] (each thing's
## parts as it stands, [method Layout.part_at]: `{outline, lo, hi, box}`) and out of [param clear] (AABBs filling the air beside
## it).
func _init(rule: Dictionary, surface: Dictionary, parts: Dictionary, clear: Array) -> void:
	_w = float(surface["w"])
	_far = float(surface["far"])
	_near = float(surface["near"])
	_y = float(surface["y"])
	_edges = [_w * 0.5, _far, _near]
	_parts = parts
	_clear = clear
	_count = int(rule["count"])
	_socket = [float(rule["socket"][0]), float(rule["socket"][1]), float(rule["socket"][2])]
	_step = float(rule["step"])
	_panel_front = float(rule["front"])
	_r = float(rule["radius"])
	_link = float(rule["link"])
	_stiff = float(rule["stiff"])
	_drop = float(rule["drop"])
	_plug = float(rule["plug"])
	_gap = float(rule["gap"])
	_fillet_step = float(rule["fillet_step"])
	_round = float(rule["round"])
	_corner_step = float(rule["corner_step"])
	_corner_steps = int(rule["corner_steps"])
	_corner_spare = float(rule["corner_spare"])
	_meander = Vector2(rule["meander"][0], rule["meander"][1])
	_fade = int(rule["meander_fade"])
	_edge_keep = float(rule["edge_keep"])
	_edge_room = float(rule["edge_room"])
	_edge_clear = float(rule["edge_clear"])
	_cell = float(rule["cell"])
	_room = float(rule["room"])
	_front_dear = float(rule["front_dear"])
	_beside = float(rule["beside"])
	_ahead = float(rule["ahead"])
	_port_tries = int(rule["port_tries"])
	_port_front = float(rule["port_front"])
	_port_apart = float(rule["port_apart"])


## The cables from the panel standing at [param pp] (on the surface's top), drawn from [param r]: to the things of [param into]
## (`[[key, facing], ...]`, `facing` the way its make faces) in order from the left, draped over [param roots] (each `{points,
## radii}`) by [param eye]'s side; each cable's path (Vector3s), its sockets' order.
func lay(pp: Vector3, r: RandomNumberGenerator, into: Array, roots: Array, eye: Vector3) -> Array:
	var paths: Array = []
	var ports: Array = []             # each thing's ports, the likeliest first
	for kf: Variant in into:
		var some := ports_of(String(kf[0]), kf[1], Vector2(pp.x, pp.z), r, eye)
		if not some.is_empty():
			ports.append(some)
	ports.sort_custom(func(a: Array, b: Array) -> bool: return ((a[0] as Dictionary)["at"] as Vector3).x < ((b[0] as Dictionary)["at"] as Vector3).x)
	var grid := _grid()
	var low := _y + _r
	var solids := _solids()
	var caps := _capsules(roots)
	var roots_caps := caps.duplicate()
	_over_roots_dear(grid, caps)
	var panel_front: float = pp.z + _panel_front
	# each socket's plug, which the other cables keep clear of
	var stubs: Array = []
	for k in _count:
		var s0 := pp + Vector3(float(_socket[0]) + float(k) * _step, float(_socket[1]), float(_socket[2]))
		stubs.append([s0, s0 + Vector3(0.0, 0.0, _plug), _r + _gap])
	for k in _count:
		var a := pp + Vector3(float(_socket[0]) + float(k) * _step, float(_socket[1]), float(_socket[2]))
		var from := Vector2(a.x, panel_front + _plug + _room)
		var pts: Array = [a, a + Vector3(0.0, 0.0, _plug)]
		var laid := false
		var plug_out := Vector3.ZERO      # the way the cable comes out of the port it is plugged into
		for port: Dictionary in (ports[k] if k < ports.size() else []):
			var at: Vector3 = (port as Dictionary)["at"]
			var out: Vector3 = (port as Dictionary)["out"]
			var near := Vector3(at.x, low, at.z) + out * 0.03
			if _in_capsules(at + out * _plug, caps, _r) or _in_capsules(near, caps, _r):
				continue                    # (a root pressed against that side)
			var way := _lay(grid, from, Vector2(near.x, near.z),
				maxf(maxf(near.z, from.y), float(port.get("front", near.z)) + _room) + _ahead, true)
			if way.is_empty():
				continue
			for q: Variant in way:
				pts.append(Vector3((q as Vector2).x, low, (q as Vector2).y))
			# into its port level, as a plug goes in: straight out of it, then down to the surface
			pts.append(at + out * _plug)
			pts.append(at)
			plug_out = out
			laid = true
			break
		if not laid:
			# round the panel to the far edge beside it and over the edge, down out of sight: on its own side where the way along
			# the edge there crosses no root, else on the other, else where it was going
			var side := signf(a.x - pp.x + 0.001)
			var off := 0.24 + 0.012 * float(maxi(k - ports.size(), 0)) + r.randf_range(0.0, 0.03)
			var edge_x := pp.x + side * off
			var found := false
			for way_side: Variant in [side, -side]:
				for step in 12:
					var x: float = pp.x + way_side * (off + 0.025 * float(step))
					if absf(x) > _w * 0.5 - 0.05:
						break
					if not _edge_crosses_root(pp.x + way_side * 0.22, x, roots_caps):
						edge_x = x
						found = true
						break
				if found:
					break
			var way := _lay(grid, from, Vector2(edge_x, _far + 0.012))
			for q: Variant in way:
				pts.append(Vector3((q as Vector2).x, low, (q as Vector2).y))
			var x := (way[way.size() - 1] as Vector2).x if not way.is_empty() else edge_x
			pts.append(Vector3(x, low + 0.003, _far - 0.004))
			pts.append(Vector3(x, _y - 0.02, _far - 0.014))
			pts.append(Vector3(x + r.randf_range(-0.03, 0.03), _y - 0.34, _far - 0.03))
		# a rope laid along that way, as long as it and a little over it, let fall and settled on what is under it ([Rope]) (along
		# the way as laid - a curve drawn through its corners can overshoot into a loop the rope would keep - each corner on the
		# top turned on an arc of the rope's least bend and set out from what it turns round so the arc clears it ([method
		# _stood_off]), the rest - over an edge, up to a plug - rounded off; no longer than its way, or what lies flat on the top
		# takes the extra in ripples)
		var way := _floored(PackedVector3Array(_stood_off(pts, low, 2)), low)
		var rope := Rope.resampled(Rope.rounded(Rope.filleted(way, _bend(), 2, _fillet_step, _flat_corners(way, low)), _round,
			2, 2), _link)
		var laid_rope := rope
		rope = _roomy(Rope.meandered(rope, _meander.x, _meander.y, r.randf_range(0.0, TAU), _plug + _link * 2.0), laid_rope, grid)
		# (never wandered off the top: what was laid on it stays on it, back from its edges - a point laid nearer an edge than
		# that never pulled back from it, which would hook the cable where it goes over)
		for i in rope.size():
			var was := laid_rope[i]
			if was.y <= low + 0.01 and Layout.on_surface(was, _edges):
				rope[i].z = clampf(rope[i].z, minf(was.z, _far + _edge_keep), maxf(was.z, _near - _edge_keep))
				rope[i].x = clampf(rope[i].x, minf(was.x, -_w * 0.5 + _edge_keep), maxf(was.x, _w * 0.5 - _edge_keep))
		for i in range(1, rope.size() - 1):
			rope[i].y += _drop
		rope = Rope.lifted_over(rope, caps, _r)
		# the first link straight out of its socket, the last straight out of its port: held so, the bend begins past them
		rope[1] = rope[0] + Vector3(0.0, 0.0, 1.0) * rope[0].distance_to(rope[1])
		if laid:
			var n := rope.size()
			rope[n - 2] = rope[n - 1] + plug_out * rope[n - 1].distance_to(rope[n - 2])
		# held at its socket, and at its port where it is plugged in, straight for a link out of each as a plug holds it; one
		# fallen over the edge held where it crosses it and where it hangs down out of sight, so its weight never pulls the rest
		# taut
		var pins := [0, 1, rope.size() - 2, rope.size() - 1] if laid else [0, 1, rope.size() - 1]
		if not laid:
			# and where it goes over the edge, so what hangs never drags what lies on the top
			for i in range(2, rope.size() - 1):
				if rope[i].z < _far:
					pins.append(i)
					break
		var settled := Rope.settle(rope, pins, _r, _stiff, solids, caps + stubs.slice(0, k) + stubs.slice(k + 1), 0.0, 0.0, _gap)
		# what the next cables lie on: this one, where it crosses their way
		for i in settled.size() - 1:
			caps.append([settled[i], settled[i + 1], _r + _gap])
		paths.append(curve(Array(settled), 3))
	return paths


## Whether the way along the far edge from [param x0] to [param x1] passes a root of [param roots] (`edge_clear`), or the cable
## falling over the edge at [param x1] would.
func _edge_crosses_root(x0: float, x1: float, roots: Array) -> bool:
	var n := maxi(1, ceili(absf(x1 - x0) / 0.01))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(n))
		if _in_capsules(Vector3(x, _y + 0.01, _far + 0.02), roots, _edge_clear if i == n else 0.01):
			return true
	return false


## Whether [param p] is within [param radius] of a capsule of [param caps] (each `[from, to, radius]`).
static func _in_capsules(p: Vector3, caps: Array, radius: float) -> bool:
	for c: Variant in caps:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		if p.distance_to(a + ab * t) < float(c[2]) + radius:
			return true
	return false


## What a cable lies on and keeps out of ([Rope]): the top, every part on it by its own outline from its foot to its top, and what
## fills the air beside it.
func _solids() -> Array:
	# (the top as a deep block: a cable pulled hard into it always comes out on top, never through)
	var out: Array = [AABB(Vector3(-_w * 0.5, _y - 0.5, _far), Vector3(_w, 0.5, _near - _far))]
	for k: Variant in _parts:
		for part: Variant in _parts[k]:
			var pd: Dictionary = part
			# (what stands on the top reaches down into it, so a cable caught under its foot leaves by its side, never between
			# them)
			var lo := float(pd["lo"])
			if lo <= _y + 0.003:
				lo = _y - 0.5
			if (pd["outline"] as PackedVector2Array).size() >= 3:
				out.append({"outline": pd["outline"], "lo": lo, "hi": pd["hi"]})
			else:
				out.append(pd["box"])
	out.append_array(_clear)
	return out


## [param pts] (a cable's way as [method lay] lays it, [param low] its height on the top) with each corner it turns on the top set
## out from what it turns round, as far as the corner's arc ([method Rope.filleted], the rope's least bend) then passes clear of
## it
## - a rounding cut into a thing is pushed back out against the thing's own corner as the rope settles, and kinks there - and only
## where the way it then takes is clear too; its first and last [param keep] points as they are.
func _stood_off(pts: Array, low: float, keep: int) -> Array:
	var near: Array = []                  # [bounds, outline] of each part standing at the cable's height, grown by its reach
	for k: Variant in _parts:
		for part: Variant in _parts[k]:
			var pd: Dictionary = part
			if float(pd["lo"]) > low + _r or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			for g in Geometry2D.offset_polygon(pd["outline"], _r + _gap + _corner_spare):
				var poly: PackedVector2Array = g
				var bb := Rect2(poly[0], Vector2.ZERO)
				for q in poly:
					bb = bb.expand(q)
				near.append([bb, poly])
	var out := pts.duplicate()
	for i in range(keep, out.size() - keep):
		var a: Vector3 = out[i - 1]
		var b: Vector3 = out[i]
		var c: Vector3 = out[i + 1]
		if not _on_top(a, b, c, low) or _rounding_clear(a, b, c, near):
			continue
		var bis := Vector2(a.x - b.x, a.z - b.z).normalized() + Vector2(c.x - b.x, c.z - b.z).normalized()
		if bis.length() < 1e-4:
			continue
		var away := -bis.normalized()
		for step in range(1, _corner_steps + 1):
			var b2 := b + Vector3(away.x, 0.0, away.y) * (_corner_step * float(step))
			if _rounding_clear(a, b2, c, near) and _run_clear(a, b2, near) and _run_clear(b2, c, near):
				out[i] = b2
				break
	return out


## Whether the corner [param a] [param b] [param c] of a cable's way lies flat on the top, at [param low].
static func _on_top(a: Vector3, b: Vector3, c: Vector3, low: float) -> bool:
	return absf(a.y - low) <= 0.001 and absf(b.y - low) <= 0.001 and absf(c.y - low) <= 0.001


## Which corners of [param way] (a cable's, [param low] its height on the top) lie flat on it ([method _on_top]): one byte a
## point, for [method Rope.filleted].
static func _flat_corners(way: PackedVector3Array, low: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(way.size())
	for i in range(1, way.size() - 1):
		out[i] = int(_on_top(way[i - 1], way[i], way[i + 1], low))
	return out


## Whether the corner [param a] [param b] [param c] of a cable's way, turned as [method lay] turns it, keeps out of every grown
## outline of [param near] ([method _stood_off]).
func _rounding_clear(a: Vector3, b: Vector3, c: Vector3, near: Array) -> bool:
	var r := Rope.filleted(PackedVector3Array([a, b, c]), _bend(), 1, _fillet_step)
	for i in range(1, r.size() - 2):
		if not _run_clear(r[i], r[i + 1], near):
			return false
	return true


## The least radius a cable bends round ([method Rope.least_bend]): what each corner of its way is turned on.
func _bend() -> float:
	return Rope.least_bend(_r, _stiff)


## Whether the straight run from [param a] to [param b] keeps on the top and out of every grown outline of [param near] ([method
## _stood_off]), looked at every few millimeters.
func _run_clear(a: Vector3, b: Vector3, near: Array) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / 0.004))
	for s in n + 1:
		var q := a.lerp(b, float(s) / float(n))
		var at := Vector2(q.x, q.z)
		if at.y < _far + _edge_keep or at.y > _near - _edge_keep or absf(at.x) > _w * 0.5 - _edge_keep:
			return false
		for one: Variant in near:
			if (one[0] as Rect2).has_point(at) and Geo.has_point(one[1], at):
				return false
	return true


## The roots of [param paths] (each `{points, radii}`) down at the top - on it, or just past its far edge where a cable falls over
## it - as capsules a cable lies over ([Rope]): each `[from, to, radius]`.
func _capsules(paths: Array) -> Array:
	var near := AABB(Vector3(-_w * 0.5 - 0.05, _y - 0.4, _far - 0.12), Vector3(_w + 0.1, 0.55, _near - _far + 0.12))
	var out: Array = []
	for path: Variant in paths:
		var pts: PackedVector3Array = (path as Dictionary)["points"]
		var rad: PackedFloat32Array = (path as Dictionary)["radii"]
		for j in pts.size() - 1:
			if near.has_point(pts[j]) or near.has_point(pts[j + 1]):
				out.append([pts[j], pts[j + 1], maxf(rad[j], rad[j + 1]) + _gap])
	return out


## The top as a grid a cable is laid over (`cell` a cell): every cell under something standing on it (a part whose foot is on it,
## a little round it) closed, and each cell dearer the nearer the front it is, so a cable keeps to the back where it can.
func _grid() -> AStarGrid2D:
	var g := AStarGrid2D.new()
	var cols := ceili(_w / _cell)
	var rows := ceili((_near - _far) / _cell)
	g.region = Rect2i(0, 0, cols, rows)
	g.cell_size = Vector2.ONE
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	g.update()
	for row in rows:
		var w := 1.0 + _front_dear * float(row) / float(rows)
		for col in cols:
			g.set_point_weight_scale(Vector2i(col, row), w)
			# (never along the very back edge or an end, where a nudge would tip a cable over it)
			var c := _at_cell(Vector2i(col, row))
			if c.y < _far + _edge_room or absf(c.x) > _w * 0.5 - _edge_room:
				g.set_point_solid(Vector2i(col, row), true)
	for k: Variant in _parts:
		for part: Variant in _parts[k]:
			var pd: Dictionary = part
			if float(pd["lo"]) > _y + 0.05 or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			for poly in Geometry2D.offset_polygon(pd["outline"], _room):
				var outline: PackedVector2Array = poly
				var bb := Rect2(outline[0], Vector2.ZERO)
				for q in outline:
					bb = bb.expand(q)
				var c0 := _cell_of(bb.position)
				var c1 := _cell_of(bb.end)
				for row in range(maxi(c0.y, 0), mini(c1.y, rows - 1) + 1):
					for col in range(maxi(c0.x, 0), mini(c1.x, cols - 1) + 1):
						if Geo.has_point(outline, _at_cell(Vector2i(col, row))):
							g.set_point_solid(Vector2i(col, row), true)
	return g


## The cells of [param grid] under a root of [param caps] ([method _capsules]) made dearer the higher it stands off the top there,
## so a cable is laid over a root where it is lowest and round where it stands up, as a hand would lay it - never under one (one
## well over the top it passes beneath).
func _over_roots_dear(grid: AStarGrid2D, caps: Array) -> void:
	var dear := {}
	for c: Variant in caps:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var rad := float(c[2])
		var n := maxi(1, ceili(a.distance_to(b) / _cell))
		for i in n + 1:
			var q := a.lerp(b, float(i) / float(n))
			if q.y - rad > _y + 0.08:
				continue
			var top := q.y + rad - _y
			var w := 1.0 + pow(maxf(top, 0.0) / 0.02, 2.0)
			var reach := rad + _room
			var c0 := _cell_of(Vector2(q.x - reach, q.z - reach))
			var c1 := _cell_of(Vector2(q.x + reach, q.z + reach))
			for row in range(maxi(c0.y, 0), mini(c1.y, grid.region.size.y - 1) + 1):
				for col in range(maxi(c0.x, 0), mini(c1.x, grid.region.size.x - 1) + 1):
					var cell := Vector2i(col, row)
					if _at_cell(cell).distance_to(Vector2(q.x, q.z)) <= reach:
						dear[cell] = maxf(float(dear.get(cell, 1.0)), w)
	for cell: Variant in dear:
		grid.set_point_weight_scale(cell, grid.get_point_weight_scale(cell) * float(dear[cell]))


## A cable laid over [param grid] from [param from] to [param to] (on the top, x and z): the way round what stands there, its
## corners cut where nothing is in the way, ending at [param to] - and the cells it lies on made dearer, so the next lies beside
## it. [] where there is no way, or where the way comes further forward than [param ahead] (z): a cable is never laid round the
## front of what stands before it; or, [param exact], where [param to] itself is closed (a side of a thing that faces into
## another).
func _lay(grid: AStarGrid2D, from: Vector2, to: Vector2, ahead := INF, exact := false) -> Array:
	if exact and (not grid.region.has_point(_cell_of(to)) or grid.is_point_solid(_cell_of(to))):
		return []
	var c0 := _free_near(grid, _cell_of(from))
	var c1 := _free_near(grid, _cell_of(to))
	if c0.x < 0 or c1.x < 0:
		return []
	var cells := grid.get_id_path(c0, c1)
	if cells.is_empty() or cells.any(func(c: Vector2i) -> bool: return _at_cell(c).y > ahead):
		return []
	for c in cells:
		grid.set_point_weight_scale(c, grid.get_point_weight_scale(c) + _beside)
	# its corners cut: from each point, on to the furthest it can see straight
	var out: Array = [_at_cell(cells[0])]
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not _clear_line(grid, cells[i], cells[j]):
			j -= 1
		out.append(_at_cell(cells[j]))
		i = j
	out[out.size() - 1] = to
	return out


## [param wandered] (a cable's way [param laid] wandered, [method Rope.meandered]) kept as laid wherever its wander would take it
## where [param grid] ([method _grid]) has no room - beside a thing, or by the edges - and faded back to its wander over
## `meander_fade` links either side: what it lies along it lies straight beside, never pressed into it, so the rope settles with
## no length to spare there to fold into a knot.
func _roomy(wandered: PackedVector3Array, laid: PackedVector3Array, grid: AStarGrid2D) -> PackedVector3Array:
	var n := wandered.size()
	var blocked := PackedByteArray()
	blocked.resize(n)
	for i in n:
		var c := _cell_of(Vector2(wandered[i].x, wandered[i].z))
		blocked[i] = int(grid.region.has_point(c) and grid.is_point_solid(c))
	var out := wandered.duplicate()
	for i in n:
		var room := 1.0
		for j in range(maxi(i - _fade, 0), mini(i + _fade, n - 1) + 1):
			if blocked[j] != 0:
				room = minf(room, float(absi(j - i)) / float(_fade + 1))
		out[i] = laid[i] + (wandered[i] - laid[i]) * smoothstep(0.0, 1.0, room)
	return out


## Whether the cells between [param a] and [param b] (in a straight line) are all open on [param grid].
static func _clear_line(grid: AStarGrid2D, a: Vector2i, b: Vector2i) -> bool:
	var n := maxi(absi(b.x - a.x), absi(b.y - a.y))
	for s in range(1, n):
		var c := Vector2i(roundi(lerpf(a.x, b.x, float(s) / float(n))), roundi(lerpf(a.y, b.y, float(s) / float(n))))
		if grid.is_point_solid(c):
			return false
	return true


## The open cell of [param grid] nearest [param c] (within 6 cells), or (-1, -1).
static func _free_near(grid: AStarGrid2D, c: Vector2i) -> Vector2i:
	var region := grid.region
	for ring in 7:
		for dy in range(-ring, ring + 1):
			for dx in range(-ring, ring + 1):
				if maxi(absi(dx), absi(dy)) != ring:
					continue
				var q := c + Vector2i(dx, dy)
				if region.has_point(q) and not grid.is_point_solid(q):
					return q
	return Vector2i(-1, -1)


## The cell of [method _grid] a place on the top (x, z) falls in, and the middle of a cell.
func _cell_of(p: Vector2) -> Vector2i:
	return Vector2i(floori((p.x + _w * 0.5) / _cell), floori((p.y - _far) / _cell))


func _at_cell(c: Vector2i) -> Vector2:
	return Vector2((float(c.x) + 0.5) * _cell - _w * 0.5, (float(c.y) + 0.5) * _cell + _far)


## Where a cable may plug into thing [param k], the likeliest first ([] where the surface has none): each `{at, out, front}` - on
## the part it stands on (of its parts on the top, one whose foot is lowest and which reaches nearest the panel at [param panel]:
## the case of a terminal, the base of a lamp), on stretches of that part's outline facing other ways: its own back first (the way
## its make faces, [param faces], turned about), then its sides, never its front nor a side [param eye] sees (`port_front`) - a
## cable goes round to the back of what it plugs into, as one does; of two alike, the one facing the panel and a long one first. A
## little way along it ([param r]), half its height up (at most 3 cm) and just inside it; `out` the way that stretch faces, along
## the top; `front` how far toward the viewer that part comes (z), which a cable may go round it as far as.
func ports_of(k: String, faces: Vector3, panel: Vector2, r: RandomNumberGenerator, eye: Vector3) -> Array:
	var parts: Array = (_parts.get(k, []) as Array).filter(func(p: Dictionary) -> bool: return float(p["lo"]) >= _y - 0.02)
	if parts.is_empty():
		return []
	var lowest := INF
	for part: Variant in parts:
		lowest = minf(lowest, float((part as Dictionary)["lo"]))
	var best: Dictionary = {}
	var nearest := INF
	for part: Variant in parts:
		var pd: Dictionary = part
		if float(pd["lo"]) > lowest + 0.02 or float(pd["hi"]) - float(pd["lo"]) < 0.006 \
			or (pd["outline"] as PackedVector2Array).size() < 3:
			continue
		var b: AABB = pd["box"]
		var d := Vector2(clampf(panel.x, b.position.x, b.end.x), clampf(panel.y, b.position.z, b.end.z)).distance_to(panel)
		if d < nearest:
			nearest = d
			best = pd
	if best.is_empty():
		return []
	var hull: PackedVector2Array = best["outline"]
	var mid := Vector2.ZERO
	for q in hull:
		mid += q
	mid /= float(hull.size())
	var toward := (panel - mid).normalized() if panel.distance_to(mid) > 1e-4 else Vector2(0.0, -1.0)
	var front := Vector2(faces.x, faces.z).normalized() if Vector2(faces.x, faces.z).length() > 1e-4 else Vector2(0.0, 1.0)
	var seen := (Vector2(eye.x, eye.z) - mid).normalized()
	var edges: Array = []             # [score, p0, p1, out]
	for i in hull.size():
		var p0: Vector2 = hull[i]
		var p1: Vector2 = hull[(i + 1) % hull.size()]
		var along := p1 - p0
		if along.length() < 0.001:
			continue
		var out := Vector2(along.y, -along.x).normalized()
		if out.dot((p0 + p1) * 0.5 - mid) < 0.0:
			out = -out
		if out.dot(front) > _port_front or out.dot(seen) > _port_front:
			continue
		edges.append([-out.dot(front) + 0.25 * out.dot(toward) + 0.2 * minf(along.length() / 0.1, 1.0), p0, p1, out])
	edges.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var lo := float(best["lo"])
	var y := lo + clampf((float(best["hi"]) - lo) * 0.5, 0.004, 0.03)
	var out_ports: Array = []
	var tried: Array = []             # the ways the sides chosen face: each next one faces another way
	for e: Variant in edges:
		if out_ports.size() >= _port_tries:
			break
		var facing: Vector2 = e[3]
		if tried.any(func(f: Vector2) -> bool: return f.angle_to(facing) < _port_apart and f.angle_to(facing) > -_port_apart):
			continue
		tried.append(facing)
		var at: Vector2 = (e[1] as Vector2).lerp(e[2], r.randf_range(0.3, 0.7)) - facing * 0.004
		out_ports.append({"at": Vector3(at.x, y, at.y), "out": Vector3(facing.x, 0.0, facing.y),
			"front": (best["box"] as AABB).end.z})
	return out_ports


## A smooth path through [param pts] (a Catmull-Rom curve, [param per] points between each two), from the first to the last.
static func curve(pts: Array, per := 6) -> PackedVector3Array:
	var out := PackedVector3Array()
	if pts.size() < 2:
		for p: Variant in pts:
			out.append(p)
		return out
	for i in pts.size() - 1:
		var p0: Vector3 = pts[maxi(i - 1, 0)]
		var p1: Vector3 = pts[i]
		var p2: Vector3 = pts[i + 1]
		var p3: Vector3 = pts[mini(i + 2, pts.size() - 1)]
		for j in per:
			var t := float(j) / float(per)
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5
				* ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3)
				* t3))
	out.append(pts[pts.size() - 1])
	return out


## [param path] kept off the top: nowhere on it lower than [param low] (a curve may dip between its points).
func _floored(path: PackedVector3Array, low: float) -> PackedVector3Array:
	for i in path.size():
		if path[i].z >= _far and path[i].y < low:
			path[i].y = low
	return path
