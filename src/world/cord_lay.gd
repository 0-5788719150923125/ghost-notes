extends RefCounted
class_name CordLay

## CordLay - cords laid between things as a row says (a layout recipe's row, [Layout]): each a soft cord settled where it would
## lie ([Rope]), or a strip folded panel over panel ([Fanfold]). Three ways ([constant WAYS]):
##
## - `route` ([method laid]): cords from a row of sockets on one thing (`from`) to things that take one (`to`), laid as a hand
##   lays them - round what stands on the surface over a grid ([SurfaceWay]), along its back where it can, beside the cords laid
##   before - wandering where there is room, then let fall and settled: draped over what lies in the way (the scene's `over`,
##   and the cords laid before where they cross), resting on the surface, never through what stands there. Each plugs into the
##   part its thing stands on, on a side facing away from its front and from the eye ([method ports_of]); the rest go round to
##   the surface's far edge and fall over it, out of sight (`spare`).
## - `span` ([method laid]): one cord hung free between named points in the air (`pins`), each stretch `slack` longer than the
##   way between its two, a catenary ([method catenary]).
## - `fold`: a strip fed out of a thing's slot, lying back on what of the thing is behind it, over the surface's end and folding
##   onto a heap on the floor ([method folded], [method end_of], [method heap], [method heap_at], [method swept]).
##
## The scene is the caller's ([method _init]): the `surface` (`{w, far, near, y}`: x across, z toward the viewer, the top at y,
## its middle at x = 0), each thing's standing `parts` ([method Layout.part_at]: `{outline, lo, hi, box}`), `clear` (boxes
## filling the air beside it), `over` (runs lying in the way, each `{points, radii}`), `stands` (each thing's place on the top and
## the way its make faces, `{at, faces}`), `points` (named points in the air) and the `eye`.
##
## Test: tests/world/cord_lay_unit.gd (a garland hung on four hooks, tests/fixtures/layouts/garland.json; cords routed on a bench,
## tests/fixtures/layouts/bench.json; paper folded off its end).

## How a row lays its cord.
const WAYS := ["route", "span", "fold"]
## How deep the top reaches down as a solid, so a cord pulled hard into it comes out on top (m).
const DEEP := 0.5
## How far apart a straight run is looked along for what it would pass through (m).
const LOOK := 0.004
## How near the top a part's foot is to stand on it, and how much lower than the lowest a part a cord plugs into may stand (m).
const ON_TOP := 0.003
const LOWEST := 0.02
## The least height of a part a cord plugs into, and the most a part may stand off the top to be laid round (m).
const PORT_LEAST := 0.006
const STANDS_ON := 0.05
## How many cells round a closed one an open one is looked for.
const NEAR_CELLS := 6

const _NUM := {"type": "number"}
const _M := {"type": "meters"}
const _NUMBERS := {"type": "list", "of": {"type": "number"}}
## What a cord's row holds, by its `way`.
const SCHEMA := {"type": "one_of", "by": "way", "fields": {"blurb": {"type": "text"}}, "shapes": {
	"route": {"fields": {
		"colors": {"type": "list", "of": {"type": "color"}, "blurb": "What the cords are colored, by turns."},
		"count": {"type": "whole", "required": true, "blurb": "How many sockets, each a cord."},
		"from": {"type": "record", "required": true, "blurb": "The row of sockets: on `thing`, the first `at` (x, y, z off its place), each next `step` along x, its front `front` before its place.",
			"fields": {"thing": {"type": "key", "required": true}, "at": _NUMBERS, "step": _M, "front": _M}},
		"to": {"type": "list", "required": true, "of": {"type": "key"},
			"blurb": "The things that take a cord, in order from the left."},
		"radius": _M, "link": _M, "stiff": {"type": "fraction"}, "drop": _M, "plug": _M, "gap": _M, "fillet_step": _M,
		"round": _M, "corner_step": _M, "corner_steps": {"type": "whole"}, "corner_spare": _M, "meander": _NUMBERS,
		"meander_fade": {"type": "whole"}, "edge_keep": _M, "edge_room": _M, "edge_clear": _M, "cell": _M, "room": _M,
		"front_dear": _NUM, "beside": _NUM, "ahead": _M,
		"ports": {"type": "record", "required": true, "blurb": "Where a cord plugs in: up to `tries` sides, none facing the front or the eye more than `front` (a cosine), each `apart` (radians) from the last; `along` the side, `inset` in, `high` off its foot; scored by `toward` the sockets and `long` (over `long_at` m); led in from `lead` out.",
			"fields": {"tries": {"type": "whole"}, "front": _NUM, "apart": _NUM, "along": _NUMBERS, "inset": _M, "high": _NUMBERS,
				"toward": _NUM, "long": _NUM, "long_at": _M, "lead": _M}},
		"spare": {"type": "record", "required": true, "blurb": "A cord with no port: round to the far edge `aside` (and `apart` more each) beyond the sockets' middle plus up to `drawn`, tried `tries` times a `try_step` further while the way along the edge from `from` (looked at every `look`, `lift` up) crosses nothing, no nearer an end than `end_in`; laid to `edge_in` from the edge, over its `lip` (points [up, out] off the top's far edge) and hanging to `hang` ([up, out]), swaying `sway`.",
			"fields": {"aside": _M, "apart": _M, "drawn": _M, "from": _M, "tries": {"type": "whole"}, "try_step": _M,
				"end_in": _M, "edge_in": _M, "lip": {"type": "list", "of": _NUMBERS}, "hang": _NUMBERS, "sway": _M,
				"look": _M, "lift": _M}},
		"over": {"type": "record", "required": true, "blurb": "What it is draped over: what lies in the way within `side`, `behind`, `below` and `above` of the top, a cell under it dearer by its height off the top over `per` to the `power`, none higher than `high`.",
			"fields": {"side": _M, "behind": _M, "below": _M, "above": _M, "high": _M, "per": _M, "power": _NUM}}}},
	"span": {"fields": {
		"pins": {"type": "list", "required": true, "of": {"type": "key"}, "blurb": "The named points it hangs from, in order."},
		"slack": {"type": "fraction", "required": true, "blurb": "How much longer it is than the way between them."},
		"radius": _M, "link": _M, "stiff": {"type": "fraction"}, "gap": _M}},
	"fold": {"fields": {
		"from": {"type": "record", "blurb": "Where it feeds out: a `thing`'s named `point`.",
			"fields": {"thing": {"type": "key"}, "point": {"type": "key"}}},
		"leans": _NUMBERS, "links": {"type": "whole"}, "sheet": _NUMBERS, "heap_gap": _M, "heap_h": _M, "heap_layer": _M,
		"heap_shift": _NUMBERS, "heap_turn": {"type": "degrees"}, "end_step": _M, "drape": _M,
		"color": {"type": "color", "blurb": "The sheet's own."}}}}}

var _w := 0.0
var _far := 0.0
var _near := 0.0
var _y := 0.0
var _edges: Array = []
var _parts := {}
var _clear: Array = []
var _over: Array = []
var _stands := {}
var _points := {}
var _eye := Vector3.ZERO
var _row := {}


## Cords in [param scene] (`{surface, parts, clear, over, stands, points, eye}`, the header's).
func _init(scene: Dictionary) -> void:
	var s: Dictionary = scene.get("surface", {"w": 0.0, "far": 0.0, "near": 0.0, "y": 0.0})
	_w = float(s["w"])
	_far = float(s["far"])
	_near = float(s["near"])
	_y = float(s["y"])
	_edges = [_w * 0.5, _far, _near]
	_parts = scene.get("parts", {})
	_clear = scene.get("clear", [])
	_over = scene.get("over", [])
	_stands = scene.get("stands", {})
	_points = scene.get("points", {})
	_eye = scene.get("eye", Vector3.ZERO)


## What is wrong with cord row [param row] ([constant SCHEMA]).
static func problems(row: Dictionary) -> PackedStringArray:
	return Schema.problems(row, SCHEMA, "cord")


## The cords of [param row] (way `route` or `span`) drawn from [param r]: each a path (Vector3s), in its sockets' order.
func laid(row: Dictionary, r: RandomNumberGenerator) -> Array:
	_row = row
	match String(row["way"]):
		"route":
			return _route(r)
		"span":
			return [_span()]
	push_error("CordLay: a row of way '%s' is not laid as cords" % row.get("way"))
	return []


func _f(key: String) -> float:
	return float(_row[key])


# --- span --------------------------------------------------------------------------------------------------------------

## A cord hung on the row's `pins` in order, `slack` longer than the way between each two: hanging free, each stretch a
## catenary of just that length, its points a `link` apart or nearer.
func _span() -> PackedVector3Array:
	var pins: Array = _row["pins"]
	var out := PackedVector3Array()
	for k in range(1, pins.size()):
		var a: Vector3 = _points.get(pins[k - 1], Vector3.ZERO)
		var b: Vector3 = _points.get(pins[k], Vector3.ZERO)
		var hung := catenary(a, b, a.distance_to(b) * (1.0 + _f("slack")), _f("link"))
		if not out.is_empty():
			hung.remove_at(0)
		out.append_array(hung)
	return out


## A cord [param length] long hanging free from [param a] to [param b]: a catenary, its points no more than [param link] apart
## along the ground; a straight line where it is no longer than the way between them.
static func catenary(a: Vector3, b: Vector3, length: float, link: float) -> PackedVector3Array:
	var flat := Vector2(b.x - a.x, b.z - a.z)
	var h := flat.length()
	var v := b.y - a.y
	var n := maxi(2, ceili(length / maxf(link, 1e-4)))
	var out := PackedVector3Array()
	if h < 1e-6 or length <= sqrt(h * h + v * v) + 1e-6:
		for i in n + 1:
			out.append(a.lerp(b, float(i) / float(n)))
		return out
	# 2A sinh(h / 2A) = sqrt(L² - v²), solved for A by halving (the left side falls as A grows)
	var want := sqrt(length * length - v * v)
	var lo := h * 1e-4
	var hi := h * 1e4
	for _k in 80:
		var mid := (lo + hi) * 0.5
		if 2.0 * mid * sinh(h / (2.0 * mid)) > want:
			lo = mid
		else:
			hi = mid
	var big := (lo + hi) * 0.5
	var x0 := h * 0.5 - big * atanh(clampf(v / length, -0.999999, 0.999999))
	var c := a.y - big * cosh(-x0 / big)
	var dir := flat / h
	for i in n + 1:
		var x := h * float(i) / float(n)
		out.append(Vector3(a.x + dir.x * x, big * cosh((x - x0) / big) + c, a.z + dir.y * x))
	out[n] = b
	return out


# --- route -------------------------------------------------------------------------------------------------------------

## The cords from the row's sockets ([method laid], way `route`).
func _route(r: RandomNumberGenerator) -> Array:
	var from: Dictionary = _row["from"]
	var stand: Dictionary = _stands.get(String(from["thing"]), {})
	if stand.is_empty():
		return []
	var pp: Vector3 = stand["at"]
	var socket := Vector3(float(from["at"][0]), float(from["at"][1]), float(from["at"][2]))
	var step := float(from["step"])
	var count := int(_row["count"])
	var rad := _f("radius")
	var plug := _f("plug")
	var room := _f("room")
	var gap := _f("gap")
	var sp: Dictionary = _row["spare"]
	var paths: Array = []
	var ports: Array = []             # each thing's ports, the likeliest first
	for k: Variant in _row["to"]:
		var st: Dictionary = _stands.get(String(k), {})
		var some := ports_of(String(k), st.get("faces", Vector3.BACK), Vector2(pp.x, pp.z), r)
		if not some.is_empty():
			ports.append(some)
	ports.sort_custom(func(a: Array, b: Array) -> bool:
		return ((a[0] as Dictionary)["at"] as Vector3).x < ((b[0] as Dictionary)["at"] as Vector3).x)
	var way := _grid()
	var low := _y + rad
	var solids := _solids()
	var caps := _capsules(_over)
	var over_caps := caps.duplicate()
	_over_dear(way, caps)
	var panel_front: float = pp.z + float(from["front"])
	# each socket's plug, which the other cords keep clear of
	var stubs: Array = []
	for k in count:
		var s0 := pp + socket + Vector3(float(k) * step, 0.0, 0.0)
		stubs.append([s0, s0 + Vector3(0.0, 0.0, plug), rad + gap])
	var lead := float((_row["ports"] as Dictionary)["lead"])
	for k in count:
		var a := pp + socket + Vector3(float(k) * step, 0.0, 0.0)
		var start := Vector2(a.x, panel_front + plug + room)
		var pts: Array = [a, a + Vector3(0.0, 0.0, plug)]
		var plugged := false
		var plug_out := Vector3.ZERO      # the way the cord comes out of the port it is plugged into
		for port: Dictionary in (ports[k] if k < ports.size() else []):
			var at: Vector3 = port["at"]
			var out: Vector3 = port["out"]
			var near := Vector3(at.x, low, at.z) + out * lead
			if _in_capsules(at + out * plug, caps, rad) or _in_capsules(near, caps, rad):
				continue                    # (something lying pressed against that side)
			var cells := _lay(way, start, Vector2(near.x, near.z),
				maxf(maxf(near.z, start.y), float(port.get("front", near.z)) + room) + _f("ahead"), true)
			if cells.is_empty():
				continue
			for q: Vector2 in cells:
				pts.append(Vector3(q.x, low, q.y))
			# into its port level, as a plug goes in: straight out of it, then down to the surface
			pts.append(at + out * plug)
			pts.append(at)
			plug_out = out
			plugged = true
			break
		if not plugged:
			# round the sockets to the far edge beside them and over it, down out of sight: on its own side where the way along
			# the edge there crosses nothing lying there, else on the other, else where it was going
			var side := signf(a.x - pp.x + 0.001)
			var off := float(sp["aside"]) + float(sp["apart"]) * float(maxi(k - ports.size(), 0)) \
				+ r.randf_range(0.0, float(sp["drawn"]))
			var edge_x := pp.x + side * off
			var found := false
			for way_side: float in [side, -side]:
				for t in int(sp["tries"]):
					var x: float = pp.x + way_side * (off + float(sp["try_step"]) * float(t))
					if absf(x) > _w * 0.5 - float(sp["end_in"]):
						break
					if not _edge_crosses(pp.x + way_side * float(sp["from"]), x, over_caps):
						edge_x = x
						found = true
						break
				if found:
					break
			var cells := _lay(way, start, Vector2(edge_x, _far + float(sp["edge_in"])))
			for q: Vector2 in cells:
				pts.append(Vector3(q.x, low, q.y))
			var x := (cells[cells.size() - 1] as Vector2).x if not cells.is_empty() else edge_x
			for q: Array in sp["lip"]:
				pts.append(Vector3(x, _y + float(q[0]), _far + float(q[1])))
			var sway := float(sp["sway"])
			var hang: Array = sp["hang"]
			pts.append(Vector3(x + r.randf_range(-sway, sway), _y + float(hang[0]), _far + float(hang[1])))
		# a rope laid along that way, as long as it and a little over it, let fall and settled on what is under it ([Rope]) (along
		# the way as laid - a curve drawn through its corners can overshoot into a loop the rope would keep - each corner on the
		# top turned on an arc of the rope's least bend and set out from what it turns round so the arc clears it ([method
		# _stood_off]), the rest - over an edge, up to a plug - rounded off; no longer than its way, or what lies flat on the top
		# takes the extra in ripples)
		var path := _floored(PackedVector3Array(_stood_off(pts, low, 2)), low)
		var rope := Rope.resampled(Rope.rounded(Rope.filleted(path, _bend(), 2, _f("fillet_step"), _flat_corners(path, low)),
			_f("round"), 2, 2), _f("link"))
		var laid_rope := rope
		var meander: Array = _row["meander"]
		rope = _roomy(Rope.meandered(rope, float(meander[0]), float(meander[1]), r.randf_range(0.0, TAU),
			plug + _f("link") * 2.0), laid_rope, way)
		# (never wandered off the top: what was laid on it stays on it, back from its edges - a point laid nearer an edge than
		# that never pulled back from it, which would hook the cord where it goes over)
		var keep := _f("edge_keep")
		for i in rope.size():
			var was := laid_rope[i]
			if was.y <= low + 0.01 and Layout.on_surface(was, _edges):
				rope[i].z = clampf(rope[i].z, minf(was.z, _far + keep), maxf(was.z, _near - keep))
				rope[i].x = clampf(rope[i].x, minf(was.x, -_w * 0.5 + keep), maxf(was.x, _w * 0.5 - keep))
		for i in range(1, rope.size() - 1):
			rope[i].y += _f("drop")
		rope = Rope.lifted_over(rope, caps, rad)
		# the first link straight out of its socket, the last straight out of its port: held so, the bend begins past them
		rope[1] = rope[0] + Vector3(0.0, 0.0, 1.0) * rope[0].distance_to(rope[1])
		if plugged:
			var n := rope.size()
			rope[n - 2] = rope[n - 1] + plug_out * rope[n - 1].distance_to(rope[n - 2])
		# held at its socket, and at its port where it is plugged in, straight for a link out of each as a plug holds it; one
		# fallen over the edge held where it crosses it and where it hangs down out of sight, so its weight never pulls the rest
		# taut
		var pins := [0, 1, rope.size() - 2, rope.size() - 1] if plugged else [0, 1, rope.size() - 1]
		if not plugged:
			for i in range(2, rope.size() - 1):
				if rope[i].z < _far:
					pins.append(i)
					break
		var settled := Rope.settle(rope, pins, rad, _f("stiff"), solids, caps + stubs.slice(0, k) + stubs.slice(k + 1), 0.0, 0.0,
			gap)
		# what the next cords lie on: this one, where it crosses their way
		for i in settled.size() - 1:
			caps.append([settled[i], settled[i + 1], rad + gap])
		paths.append(curve(Array(settled), 3))
	return paths


## Whether the way along the far edge from [param x0] to [param x1] passes what lies there ([param caps]), or a cord falling over
## the edge at [param x1] would (`edge_clear`).
func _edge_crosses(x0: float, x1: float, caps: Array) -> bool:
	var sp: Dictionary = _row["spare"]
	var look := float(sp["look"])
	var n := maxi(1, ceili(absf(x1 - x0) / look))
	for i in n + 1:
		var x := lerpf(x0, x1, float(i) / float(n))
		if _in_capsules(Vector3(x, _y + float(sp["lift"]), _far + float(sp["lift"]) * 2.0), caps,
				_f("edge_clear") if i == n else look):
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


## What a cord lies on and keeps out of ([Rope]): the top, every part on it by its own outline from its foot to its top, and what
## fills the air beside it.
func _solids() -> Array:
	# (the top as a deep block: a cord pulled hard into it always comes out on top, never through)
	var out: Array = [AABB(Vector3(-_w * 0.5, _y - DEEP, _far), Vector3(_w, DEEP, _near - _far))]
	for k: Variant in _parts:
		for pd: Dictionary in _parts[k]:
			# (what stands on the top reaches down into it, so a cord caught under its foot leaves by its side, never between
			# them)
			var lo := float(pd["lo"])
			if lo <= _y + ON_TOP:
				lo = _y - DEEP
			if (pd["outline"] as PackedVector2Array).size() >= 3:
				out.append({"outline": pd["outline"], "lo": lo, "hi": pd["hi"]})
			else:
				out.append(pd["box"])
	out.append_array(_clear)
	return out


## [param pts] (a cord's way as laid, [param low] its height on the top) with each corner it turns on the top set out from what it
## turns round, as far as the corner's arc ([method Rope.filleted], the rope's least bend) then passes clear of it - a rounding
## cut into a thing is pushed back out against the thing's own corner as the rope settles, and kinks there - and only where the
## way it then takes is clear too; its first and last [param keep] points as they are.
func _stood_off(pts: Array, low: float, keep: int) -> Array:
	var near: Array = []                  # [bounds, outline] of each part standing at the cord's height, grown by its reach
	for k: Variant in _parts:
		for pd: Dictionary in _parts[k]:
			if float(pd["lo"]) > low + _f("radius") or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			for g in Geometry2D.offset_polygon(pd["outline"], _f("radius") + _f("gap") + _f("corner_spare")):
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
		for s in range(1, int(_row["corner_steps"]) + 1):
			var b2 := b + Vector3(away.x, 0.0, away.y) * (_f("corner_step") * float(s))
			if _rounding_clear(a, b2, c, near) and _run_clear(a, b2, near) and _run_clear(b2, c, near):
				out[i] = b2
				break
	return out


## Whether the corner [param a] [param b] [param c] of a cord's way lies flat on the top, at [param low].
static func _on_top(a: Vector3, b: Vector3, c: Vector3, low: float) -> bool:
	return absf(a.y - low) <= 0.001 and absf(b.y - low) <= 0.001 and absf(c.y - low) <= 0.001


## Which corners of [param way] (a cord's, [param low] its height on the top) lie flat on it ([method _on_top]): one byte a
## point, for [method Rope.filleted].
static func _flat_corners(way: PackedVector3Array, low: float) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(way.size())
	for i in range(1, way.size() - 1):
		out[i] = int(_on_top(way[i - 1], way[i], way[i + 1], low))
	return out


## Whether the corner [param a] [param b] [param c] of a cord's way, turned as it is laid, keeps out of every grown outline of
## [param near] ([method _stood_off]).
func _rounding_clear(a: Vector3, b: Vector3, c: Vector3, near: Array) -> bool:
	var r := Rope.filleted(PackedVector3Array([a, b, c]), _bend(), 1, _f("fillet_step"))
	for i in range(1, r.size() - 2):
		if not _run_clear(r[i], r[i + 1], near):
			return false
	return true


## The least radius a cord bends round ([method Rope.least_bend]): what each corner of its way is turned on.
func _bend() -> float:
	return Rope.least_bend(_f("radius"), _f("stiff"))


## Whether the straight run from [param a] to [param b] keeps on the top and out of every grown outline of [param near], looked
## at every few millimeters.
func _run_clear(a: Vector3, b: Vector3, near: Array) -> bool:
	var keep := _f("edge_keep")
	var n := maxi(1, ceili(a.distance_to(b) / LOOK))
	for s in n + 1:
		var q := a.lerp(b, float(s) / float(n))
		var at := Vector2(q.x, q.z)
		if at.y < _far + keep or at.y > _near - keep or absf(at.x) > _w * 0.5 - keep:
			return false
		for one: Variant in near:
			if (one[0] as Rect2).has_point(at) and Geo.has_point(one[1], at):
				return false
	return true


## What of [param runs] (each `{points, radii}`) lies down at the top - on it, or just past its edges where a cord falls over -
## as capsules a cord lies over ([Rope]): each `[from, to, radius]`.
func _capsules(runs: Array) -> Array:
	var ov: Dictionary = _row["over"]
	var side := float(ov["side"])
	var behind := float(ov["behind"])
	var below := float(ov["below"])
	var near := AABB(Vector3(-_w * 0.5 - side, _y - below, _far - behind),
		Vector3(_w + side * 2.0, below + float(ov["above"]), _near - _far + behind))
	var out: Array = []
	for run: Variant in runs:
		var pts: PackedVector3Array = (run as Dictionary)["points"]
		var rad: PackedFloat32Array = (run as Dictionary)["radii"]
		for j in pts.size() - 1:
			if near.has_point(pts[j]) or near.has_point(pts[j + 1]):
				out.append([pts[j], pts[j + 1], maxf(rad[j], rad[j + 1]) + _f("gap")])
	return out


## The surface's (u, v) of a place on the top (x, z), and back.
func _uv(p: Vector2) -> Vector2:
	return Vector2(p.x + _w * 0.5, p.y - _far)


func _xz(uv: Vector2) -> Vector2:
	return Vector2(uv.x - _w * 0.5, uv.y + _far)


## The top as a grid a cord is laid over (`cell` a cell): every cell under something standing on it (`room` round its outline)
## closed, and the very back edge and the ends, where a nudge would tip a cord over; each cell dearer the nearer the front, so a
## cord keeps to the back where it can.
func _grid() -> SurfaceWay:
	var way := SurfaceWay.new(Vector2(_w, _near - _far), _f("cell"), true)
	var rows := way.cells_across().y
	var dear := _f("front_dear")
	var edge := _f("edge_room")
	way.set_costs(func(c: Vector2i) -> float: return 1.0 + dear * float(c.y) / float(rows))
	way.close_where(func(uv: Vector2) -> bool: return uv.y < edge or uv.x < edge or uv.x > _w - edge)
	for k: Variant in _parts:
		for pd: Dictionary in _parts[k]:
			if float(pd["lo"]) > _y + STANDS_ON or (pd["outline"] as PackedVector2Array).size() < 3:
				continue
			var uv_outline := PackedVector2Array()
			for q in pd["outline"] as PackedVector2Array:
				uv_outline.append(_uv(q))
			way.close_outline(uv_outline, _f("room"))
	return way


## The cells of [param way] under what lies on the top ([param caps], [method _capsules]) made dearer the higher it stands off
## the top there, so a cord is laid over it where it is lowest and round where it stands up, as a hand would lay it - never
## under it (one well over the top it passes beneath).
func _over_dear(way: SurfaceWay, caps: Array) -> void:
	var ov: Dictionary = _row["over"]
	var high := float(ov["high"])
	var per := float(ov["per"])
	var power := float(ov["power"])
	var cell := _f("cell")
	var dear := {}
	for c: Variant in caps:
		var a: Vector3 = c[0]
		var b: Vector3 = c[1]
		var rad := float(c[2])
		var n := maxi(1, ceili(a.distance_to(b) / cell))
		for i in n + 1:
			var q := a.lerp(b, float(i) / float(n))
			if q.y - rad > _y + high:
				continue
			var top := q.y + rad - _y
			var w := 1.0 + pow(maxf(top, 0.0) / per, power)
			var reach := rad + _f("room")
			var c0 := way.cell_at(_uv(Vector2(q.x - reach, q.z - reach)))
			var c1 := way.cell_at(_uv(Vector2(q.x + reach, q.z + reach)))
			var size := way.cells_across()
			for row in range(maxi(c0.y, 0), mini(c1.y, size.y - 1) + 1):
				for col in range(maxi(c0.x, 0), mini(c1.x, size.x - 1) + 1):
					var cl := Vector2i(col, row)
					if _xz(way.at_cell(cl)).distance_to(Vector2(q.x, q.z)) <= reach:
						dear[cl] = maxf(float(dear.get(cl, 1.0)), w)
	for cl: Variant in dear:
		way.set_cost(cl, way.cost_at(cl) * float(dear[cl]))


## A cord laid over [param way] from [param from] to [param to] (on the top, x and z): the way round what stands there, its
## corners cut where nothing is in the way, ending at [param to] - and the cells it lies on made dearer (`beside`), so the next
## lies beside it. [] where there is no way, or where the way comes further forward than [param ahead] (z): a cord is never laid
## round the front of what stands before it; or, [param exact], where [param to] itself is closed (a side of a thing that faces
## into another).
func _lay(way: SurfaceWay, from: Vector2, to: Vector2, ahead := INF, exact := false) -> Array:
	var ct := way.cell_at(_uv(to))
	if exact and (not way.on_grid(ct) or way.closed_cell(ct)):
		return []
	var c0 := way.free_near(way.cell_at(_uv(from)), NEAR_CELLS)
	var c1 := way.free_near(ct, NEAR_CELLS)
	if c0.x < 0 or c1.x < 0:
		return []
	var cells := way.cells(c0, c1)
	if cells.is_empty() or cells.any(func(c: Vector2i) -> bool: return _xz(way.at_cell(c)).y > ahead):
		return []
	for c in cells:
		way.set_cost(c, way.cost_at(c) + _f("beside"))
	# its corners cut: from each point, on to the furthest it can see straight
	var out: Array = [_xz(way.at_cell(cells[0]))]
	var i := 0
	while i < cells.size() - 1:
		var j := cells.size() - 1
		while j > i + 1 and not way.sees(cells[i], cells[j]):
			j -= 1
		out.append(_xz(way.at_cell(cells[j])))
		i = j
	out[out.size() - 1] = to
	return out


## [param wandered] (a cord's way [param laid] wandered, [method Rope.meandered]) kept as laid wherever its wander would take it
## where [param way] has no room - beside a thing, or by the edges - and faded back to its wander over `meander_fade` links
## either side: what it lies along it lies straight beside, never pressed into it.
func _roomy(wandered: PackedVector3Array, laid_rope: PackedVector3Array, way: SurfaceWay) -> PackedVector3Array:
	var fade := int(_row["meander_fade"])
	var n := wandered.size()
	var blocked := PackedByteArray()
	blocked.resize(n)
	for i in n:
		var c := way.cell_at(_uv(Vector2(wandered[i].x, wandered[i].z)))
		blocked[i] = int(way.on_grid(c) and way.closed_cell(c))
	var out := wandered.duplicate()
	for i in n:
		var room := 1.0
		for j in range(maxi(i - fade, 0), mini(i + fade, n - 1) + 1):
			if blocked[j] != 0:
				room = minf(room, float(absi(j - i)) / float(fade + 1))
		out[i] = laid_rope[i] + (wandered[i] - laid_rope[i]) * smoothstep(0.0, 1.0, room)
	return out


## Where a cord may plug into thing [param k], the likeliest first ([] where the surface has none): each `{at, out, front}` - on
## the part it stands on (of its parts on the top, one whose foot is lowest and which reaches nearest the sockets at [param
## panel]), on stretches of that part's outline facing other ways: its own back first (the way its make faces, [param faces],
## turned about), then its sides, never its front nor a side the eye sees (`ports`' `front`) - a cord goes round to the back of
## what it plugs into, as one does; of two alike, the one facing the sockets and a long one first. A little way along it, up off
## its foot and just inside it; `out` the way that stretch faces, along the top; `front` how far toward the viewer that part
## comes (z), which a cord may go round it as far as.
func ports_of(k: String, faces: Vector3, panel: Vector2, r: RandomNumberGenerator) -> Array:
	var po: Dictionary = _row["ports"]
	var parts: Array = (_parts.get(k, []) as Array).filter(func(p: Dictionary) -> bool: return float(p["lo"]) >= _y - LOWEST)
	if parts.is_empty():
		return []
	var lowest := INF
	for part: Dictionary in parts:
		lowest = minf(lowest, float(part["lo"]))
	var best: Dictionary = {}
	var nearest := INF
	for pd: Dictionary in parts:
		if float(pd["lo"]) > lowest + LOWEST or float(pd["hi"]) - float(pd["lo"]) < PORT_LEAST \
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
	var seen := (Vector2(_eye.x, _eye.z) - mid).normalized()
	var most := float(po["front"])
	var long_at := float(po["long_at"])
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
		if out.dot(front) > most or out.dot(seen) > most:
			continue
		edges.append([-out.dot(front) + float(po["toward"]) * out.dot(toward)
			+ float(po["long"]) * minf(along.length() / long_at, 1.0), p0, p1, out])
	edges.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) > float(b[0]))
	var lo := float(best["lo"])
	var high: Array = po["high"]
	var y := lo + clampf((float(best["hi"]) - lo) * 0.5, float(high[0]), float(high[1]))
	var spot: Array = po["along"]
	var apart := float(po["apart"])
	var out_ports: Array = []
	var tried: Array = []             # the ways the sides chosen face: each next one faces another way
	for e: Variant in edges:
		if out_ports.size() >= int(po["tries"]):
			break
		var facing: Vector2 = e[3]
		if tried.any(func(f: Vector2) -> bool: return f.angle_to(facing) < apart and f.angle_to(facing) > -apart):
			continue
		tried.append(facing)
		var at: Vector2 = (e[1] as Vector2).lerp(e[2], r.randf_range(float(spot[0]), float(spot[1]))) \
			- facing * float(po["inset"])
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


# --- fold --------------------------------------------------------------------------------------------------------------

## A panel of fold row [param row]'s strip, across and along (m).
static func sheet(row: Dictionary) -> Vector2:
	return Vector2(row["sheet"][0], row["sheet"][1])


## How far short of the surface's end ([param half_w] from its middle) a slot at [param x] is, told to the row's `end_step`.
static func end_of(row: Dictionary, half_w: float, x: float) -> float:
	var step := float(row["end_step"])
	return ceilf((half_w - absf(x)) / step) * step


## The strip baked ([method Fanfold.baked]) for make [param node] with its slot at [param slot], the slot [param high] over the
## floor and [param end] short of the surface's end, its top at [param top_y]: the first of the row's `leans` that lays its folds
## on the heap, else the first.
static func folded(row: Dictionary, node: Node3D, slot: Vector3, high: float, end: float, top_y: float) -> Dictionary:
	var out := {}
	for lean: Variant in row["leans"]:
		var baked := Fanfold.baked(fold_scene(row, node, slot, high, end, float(lean), top_y))
		if out.is_empty() or bool(baked["laid"]):
			out = baked
		if bool(baked["laid"]):
			break
	return out


## The strip's scene ([method Fanfold.bake]) in its own plane (x out behind the slot, toward the surface's end; y up from it):
## make [param node] with its slot at [param slot] (its own space), standing with the slot [param high] over the floor and [param
## end] short of the surface's end (m), the top at [param top_y], the strip leaving it [param lean] degrees back from straight up
## - what of the make it lies on, the surface, the heap past its end and the floor.
static func fold_scene(row: Dictionary, node: Node3D, slot: Vector3, high: float, end: float, lean: float,
		top_y: float) -> Dictionary:
	var solids := []
	_side_outlines(node, Transform3D.IDENTITY, slot, sheet(row), solids)
	var floor_y := snappedf(-high, 0.001)
	var top := snappedf(top_y - high, 0.001)
	solids.append(PackedVector2Array([Vector2(-2.0, floor_y), Vector2(end, floor_y), Vector2(end, top), Vector2(-2.0, top)]))
	var heap_top := snappedf(float(row["heap_h"]) + float(row["heap_layer"]) - high, 0.001)
	var exit := Vector2(sin(deg_to_rad(lean)), cos(deg_to_rad(lean))).snappedf(0.0001)
	return {"exit": exit, "solids": solids, "heap": Vector2(end + float(row["heap_gap"]), heap_top), "floor": floor_y,
		"panel": sheet(row).y, "links": int(row["links"])}


## The heap of folded strip on the floor, under where the strip hangs: its layers of [param mat], each a little off (`heap_shift`)
## and turned (`heap_turn`, degrees) by [param r], and its top; `{node, top}`.
static func heap(row: Dictionary, r: RandomNumberGenerator, mat: Material) -> Dictionary:
	var size := sheet(row)
	var high := float(row["heap_h"])
	var layer := float(row["heap_layer"])
	var shift := Vector2(row["heap_shift"][0], row["heap_shift"][1])
	var turn := float(row["heap_turn"])
	var node := Node3D.new()
	node.name = "Heap"
	for k in int(high / layer):
		var y := float(k) * layer
		var m := _box(node, Vector3(size.x, layer, size.y), mat,
			Vector3(r.randf_range(-shift.x, shift.x), y + layer * 0.5, r.randf_range(-shift.y, shift.y)),
			Vector3(0, 90 + r.randf_range(-turn, turn), 0))
		m.name = "Layer %d" % k
	var top := _box(node, Vector3(size.x, layer, size.y), mat, Vector3(0, high + layer * 0.5, 0), Vector3(0, 90, 0))
	return {"node": node, "top": top}


## Where the heap stands (x, z on the floor) for a make standing as [param xf] with its slot at [param slot], [param end] short
## of the surface's end.
static func heap_at(row: Dictionary, xf: Transform3D, slot: Vector3, end: float) -> Vector3:
	var under := xf * (slot + Vector3(0.0, 0.0, -(end + float(row["heap_gap"]) + sheet(row).y * 0.5)))
	return Vector3(under.x, 0.0, under.z)


## Everywhere the strip [param baked] goes as it feeds, its edges placed by the make's [param xf] and [param slot]: `[over, past]`
## - over the surface, and what hangs past its end and drapes over it (the row's `drape` short of [param end]).
static func swept(row: Dictionary, baked: Dictionary, xf: Transform3D, slot: Vector3, end: float) -> Array:
	var over := PackedVector3Array()
	var past := PackedVector3Array()
	var size := sheet(row)
	var drape := float(row["drape"])
	for q in Fanfold.swept(baked):
		for x: float in [-size.x * 0.5, size.x * 0.5]:
			var w := xf * (slot + Vector3(x, q.y, -q.x))
			if q.x < end - drape:
				over.append(w)
			else:
				past.append(w)
	return [over, past]


static func _box(parent: Node3D, size: Vector3, mat: Material, at: Vector3, rot: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var m := MeshInstance3D.new()
	m.mesh = b
	m.material_override = mat
	m.position = at
	m.rotation_degrees = rot
	parent.add_child(m)
	return m


## What of [param n]'s meshes the strip lies on, in its own plane ([Fanfold]: x out behind [param slot], y up from it): each mesh
## the strip ([param size] across) passes over, its outline from the side, placed by [param xf] in the make's own space.
static func _side_outlines(n: Node3D, xf: Transform3D, slot: Vector3, size: Vector2, out: Array) -> void:
	var mi := n as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.mesh.has_meta(Layout.THIN) and not Layout.lies_flat(mi):
		var side := PackedVector2Array()
		var lo := INF
		var hi := -INF
		for q in xf * MeshFaces.held(mi.mesh):
			lo = minf(lo, q.x)
			hi = maxf(hi, q.x)
			side.append(Vector2(slot.z - q.z, q.y - slot.y))
		if side.size() >= 3 and lo < size.x * 0.5 - 0.01 and hi > -size.x * 0.5 + 0.01:
			var hull := _thinned(Geometry2D.convex_hull(side))
			if hull.size() >= 3:
				out.append(hull)
	for c in n.get_children():
		var c3 := c as Node3D
		if c3 != null:
			_side_outlines(c3, xf * c3.transform, slot, size, out)


## Outline [param hull] with the points that turn it less than 2 mm left out, each told to the millimeter.
static func _thinned(hull: PackedVector2Array) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for q in hull:
		var s := q.snappedf(0.001)
		if pts.is_empty() or not s.is_equal_approx(pts[pts.size() - 1]):
			pts.append(s)
	if pts.size() > 1 and pts[0].is_equal_approx(pts[pts.size() - 1]):
		pts.remove_at(pts.size() - 1)
	var cut := true
	while cut and pts.size() > 3:
		cut = false
		for i in pts.size():
			var a := pts[(i - 1 + pts.size()) % pts.size()]
			var c := pts[(i + 1) % pts.size()]
			if absf((c - a).cross(pts[i] - a)) < 0.002 * maxf((c - a).length(), 1.0e-6):
				pts.remove_at(i)
				cut = true
				break
	return pts
