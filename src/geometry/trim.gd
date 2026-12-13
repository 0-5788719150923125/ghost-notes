extends RefCounted
class_name Trim

## Trim - what is printed along an outline, as data (data/trims/, [constant SCHEMA]): the rules of a frame round a picture,
## brackets at its corners, a vine or a string of beads round a card's edge, a rope round a label. A trim is RUNS drawn in order,
## each one mark: a line all the way round, a band that tapers, or a small shape set again and again at even steps, a whole number
## of them round whatever it runs on. Two inks, the sheet's own.
##
## LENGTHS ARE 560THS OF THE SHEET'S WIDTH, so a trim is one design at every size. A mark's points are `[along, in]`: along the
## outline and in from it; a mark that leans has its first axis along its lean, one that stands upright has the sheet's own.
##
## Use: [method draw] inside a canvas item's `_draw`; [method reach] how far outside its outline it stands, for what keeps clear.
##
## Test: tests/geometry/trim_unit.gd.

## How many of a trim's units a sheet is across.
const UNITS := 560.0
const POINT := {"type": "list", "of": {"type": "number", "min": -100.0, "max": 100.0}}
## What a run may draw.
const DRAWS := ["line", "band", "shape", "stroke", "leaf", "disc", "bracket"]
const RUN := {"type": "record", "fields": {
	"draw": {"type": "choice", "options": DRAWS, "required": true,
		"blurb": "What it draws: a `line` all the way round; a `band`, filled, as wide as its `taper`; or, at each step, a filled `shape`, a `stroke` through points, a `leaf`, a `disc`; or a `bracket` at each sharp corner."},
	"ink": {"type": "fraction", "default": 0.0, "blurb": "Its color, from the sheet's ink (0) to its accent (1)."},
	"light": {"type": "fraction", "default": 0.0, "blurb": "How much lighter than that it is."},
	"wide": {"type": "number", "min": 0.1, "max": 60.0, "default": 1.0, "blurb": "How wide its line is."},
	"out": {"type": "number", "min": -60.0, "max": 60.0, "default": 0.0, "blurb": "How far outside the outline it runs."},
	"cut": {"type": "number", "min": 0.0, "max": 120.0, "default": 0.0,
		"blurb": "How much of a square corner its line cuts off."},
	"points": {"type": "list", "of": POINT, "blurb": "A shape's or a stroke's points, each `[along, in]`."},
	"size": {"type": "list", "of": {"type": "number", "min": 0.1, "max": 120.0},
		"blurb": "A leaf's length and width, a disc's radius, a bracket's arm."},
	"edge": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.0,
		"blurb": "How wide the line round a shape, a disc or a band is, in ink; 0 none."},
	"every": {"type": "number", "min": 0.0, "max": 400.0, "default": 0.0,
		"blurb": "How far apart its marks are; 0: one, where it starts."},
	"at": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 1.0},
		"blurb": "Where in each step a mark stands, shares of it; the step's start, left out."},
	"nth": {"type": "list", "of": {"type": "count", "max": 60},
		"blurb": "`[of, which]`: of that many marks in turn, only this one."},
	"from": {"type": "number", "min": 0.0, "max": 400.0, "default": 0.0, "blurb": "How far past the start it begins."},
	"to": {"type": "number", "min": 0.0, "max": 400.0, "default": 0.0, "blurb": "How far short of the end it stops."},
	"side": {"type": "choice", "options": ["in", "out", "both", "turns"], "default": "in",
		"blurb": "Which side of the outline its marks stand to."},
	"off": {"type": "list", "of": {"type": "number", "min": -100.0, "max": 100.0},
		"blurb": "Where a mark stands from its place, `[along, in]`."},
	"lean": {"type": "list", "of": {"type": "number", "min": -1.0, "max": 1.0},
		"blurb": "Which way a mark points, `[along, in]`; along the outline, left out."},
	"upright": {"type": "toggle", "default": false, "blurb": "Whether a mark stands upright on the sheet wherever it is."},
	"swing": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 400.0},
		"blurb": "`[how far, every]`: it winds in and out as it goes."},
	"taper": {"type": "list", "of": {"type": "number", "min": 0.0, "max": 60.0},
		"blurb": "`[first, last, how late]`: a band's half width from its start to its end; a mark's points are sized by it."},
}}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it looks like, as an agent choosing one is told."},
	"runs_on": {"type": "choice", "options": ["edge", "window"], "required": true,
		"blurb": "Whether it is printed round a sheet's edge or round the picture on it."},
	"starts": {"type": "vec2", "blurb": "Where on the outline it starts, shares of its box; anywhere, left out."},
	"runs": {"type": "list", "required": true, "of": RUN, "blurb": "What it is made of, drawn in order."}}}
## How far apart a wound line and a band are cut (units).
const STEP := 2.0


## Trim [param name]'s rows, {} for none.
static func of(name: String) -> Dictionary:
	return Data.read("trims", name, SCHEMA) if Data.keys("trims").has(name) else {}


## The trims printed on [param what] (`edge`, `window`), each name with its words.
static func offered(what: String) -> Dictionary:
	var out := {}
	for name: String in Data.keys("trims"):
		if String(of(name)["runs_on"]) == what:
			out[name] = String(of(name)["blurb"])
	return out


## How far outside its outline trim [param trim] stands, in shares of the sheet's width, its lines' own width in it.
static func reach(trim: Dictionary) -> float:
	var most := 0.0
	for run: Dictionary in trim.get("runs", []):
		if String(run["draw"]) in ["line", "bracket"]:
			most = maxf(most, float(run["out"]) + maxf(float(run["wide"]) * 0.5, float(run["edge"])))
	return most / UNITS


## Trim [param trim] drawn on [param ci] along [param outline] (`func(out: float) -> PackedVector2Array`: the outline, so far
## outside itself), one of its units [param u] pixels, in [param ink] and [param accent].
static func draw(ci: CanvasItem, trim: Dictionary, outline: Callable, u: float, ink: Color, accent: Color) -> void:
	for run: Dictionary in trim.get("runs", []):
		var pts := Outlines.clipped(outline.call(float(run["out"]) * u), float(run["cut"]) * u)
		var from := Vector2.INF
		if trim.has("starts"):
			var box := Rect2(pts[0], Vector2.ZERO)
			for p in pts:
				box = box.expand(p)
			from = box.position + box.size * Vector2(float(trim["starts"][0]), float(trim["starts"][1]))
		var color := ink.lerp(accent, float(run["ink"])).lightened(float(run["light"]))
		match String(run["draw"]):
			"line" when not run.has("swing"):
				ci.draw_polyline(Outlines.closed(pts), color, float(run["wide"]) * u, true)
			"bracket":
				var arm := float((run["size"] as Array)[0]) * u
				for c in Outlines.corners(pts):
					ci.draw_polyline(PackedVector2Array([c.origin - c.x * arm, c.origin, c.origin + c.y * arm]), color,
						float(run["wide"]) * u, true)
					if float(run["edge"]) > 0.0:
						ci.draw_circle(c.origin, float(run["edge"]) * u, color)
			"line", "band":
				_strip(ci, run, Outlines.Way.round_of(pts, from), u, color, ink)
			_:
				for m in marks(run, Outlines.Way.round_of(pts, from), u):
					_mark(ci, run, m, u, color, ink)


## Where [param run]'s marks stand along [param way], each its axes and its place (pixels; its axes one unit long, or as long as
## its `taper` says there).
static func marks(run: Dictionary, way: Outlines.Way, u: float) -> Array[Transform2D]:
	var out: Array[Transform2D] = []
	var at: Array = run.get("at", [0.0])
	var first := float(run["from"]) * u
	var long := way.length - first - float(run["to"]) * u
	var every := float(run["every"]) * u
	var steps := maxi(int(long / every), 1) if every > 0.0 else 1
	var nth: Array = run.get("nth", [1, 0])
	var lean: Array = run.get("lean", [1.0, 0.0])
	var off: Array = run.get("off", [0.0, 0.0])
	for k in steps * at.size():
		if k % maxi(int(nth[0]), 1) != int(nth[1]):
			continue
		var s := first + (long / steps * (float(k / at.size()) + float(at[k % at.size()])) if every > 0.0 else 0.0)
		var on := way.at(s)
		on.origin += on.y * _swung(run, way, s, u)
		var side := String(run["side"])
		for way_in: float in ([1.0, -1.0] if side == "both"
			else [-1.0 if side == "out" or (side == "turns" and k % 2 == 1) else 1.0]):
			var x := on.x
			var y := on.y * way_in
			if run.has("lean"):
				x = (on.x * float(lean[0]) + y * float(lean[1])).normalized()
				y = x.orthogonal()
			if bool(run["upright"]):
				x = Vector2.RIGHT
				y = Vector2.DOWN
			var unit := _taper(run, s / way.length) * u if run.has("taper") else u
			out.append(Transform2D(x * unit, y * unit, on.origin + (x * float(off[0]) + y * float(off[1])) * unit))
	return out


static func _mark(ci: CanvasItem, run: Dictionary, on: Transform2D, u: float, color: Color, ink: Color) -> void:
	var edge := float(run["edge"]) * u
	var size: Array = run.get("size", [1.0, 1.0])
	if String(run["draw"]) == "disc":
		var r := float(size[0]) * on.x.length()
		ci.draw_circle(on.origin, r, color)
		if edge > 0.0:
			ci.draw_arc(on.origin, r, 0.0, TAU, 16, ink, edge, true)
		return
	var pts := PackedVector2Array()
	if String(run["draw"]) == "leaf":
		pts = on * Outlines.leaf(float(size[0]), float(size[1]))
	else:
		for p: Array in run.get("points", []):
			pts.append(on * Vector2(float(p[0]), float(p[1])))
	if String(run["draw"]) == "stroke":
		ci.draw_polyline(pts, color, float(run["wide"]) * u, true)
		return
	ci.draw_colored_polygon(pts, color)
	if edge > 0.0:
		ci.draw_polyline(Outlines.closed(pts), ink, edge, true)


## A wound line or a band along [param way].
static func _strip(ci: CanvasItem, run: Dictionary, way: Outlines.Way, u: float, color: Color, ink: Color) -> void:
	var first := float(run["from"]) * u
	var last := way.length - float(run["to"]) * u
	var steps := maxi(int(way.length / (STEP * u)), 8)
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for i in steps + 1:
		var s := lerpf(first, last, float(i) / steps)
		var on := way.at(s)
		var half := _taper(run, s / way.length) * u if String(run["draw"]) == "band" else 0.0
		var mid := on.origin + on.y * _swung(run, way, s, u)
		left.append(mid + on.y * half)
		right.append(mid - on.y * half)
	if String(run["draw"]) == "line":
		ci.draw_polyline(left, color, float(run["wide"]) * u, true)
		return
	var back := right.duplicate()
	back.reverse()
	ci.draw_colored_polygon(left + back, color)
	if float(run["edge"]) > 0.0:
		ci.draw_polyline(left, ink, float(run["edge"]) * u, true)
		ci.draw_polyline(right, ink, float(run["edge"]) * u, true)


## How far in [param run] has wound [param s] along [param way]: a whole number of turns round it.
static func _swung(run: Dictionary, way: Outlines.Way, s: float, u: float) -> float:
	if not run.has("swing"):
		return 0.0
	var swing: Array = run["swing"]
	var turns := maxi(int(way.length / maxf(float(swing[1]) * u, 1.0)), 1)
	return float(swing[0]) * u * sin(TAU * turns * s / way.length)


static func _taper(run: Dictionary, k: float) -> float:
	var t: Array = run.get("taper", [1.0, 1.0, 1.0])
	return lerpf(float(t[0]), float(t[1]), pow(clampf(k, 0.0, 1.0), float(t[2])))
