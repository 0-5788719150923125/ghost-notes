extends RefCounted
class_name Outlines

## Outlines - the shapes a flat thing is cut or ruled in ([constant SHAPES], each with its words: a picture's window on a card, a
## label, a plaque, a mirror), as points round a box, and what is done along one: walked by its length ([Way]), closed, its
## corners found. Pure; what is drawn along an outline is [Trim]'s.
##
## Test: tests/geometry/outlines_unit.gd.

## The shapes, each as an agent is told it.
const SHAPES := {
	"rect": "a plain rectangle",
	"rounded": "a rectangle with softly rounded corners",
	"arch": "an arched window: straight sides and bottom, the top corners stepped in and a round arch over them",
	"gothic": "a pointed Gothic arch over straight sides, as a church window",
	"oval": "an oval, as a cameo or a portrait medallion",
	"notched": "a rectangle with its corners cut in, in quarter circles, as an old label",
	"octagon": "a rectangle with its corners cut off straight",
}
## How sharply an outline turns at a corner ([method corners]): the sine of the turn.
const SHARP := 0.6


## Shape [param shape] ([constant SHAPES]; a plain rectangle for any other) round the box [param r], grown outward by [param g]: a
## grown outline is an offset of it, not the shape scaled, so rules drawn round it at several distances are one shape a little
## further out each time. Clockwise on screen, the first point not repeated. [param dome] is how tall an arch's dome stands, a
## share of a half circle's height.
static func of(shape: String, r: Rect2, g := 0.0, dome := 1.0) -> PackedVector2Array:
	var rr := r.grow(g)
	var x0 := rr.position.x
	var y0 := rr.position.y
	var x1 := rr.end.x
	var y1 := rr.end.y
	var w := r.size.x
	var pts := PackedVector2Array()
	match shape:
		"rounded":
			var cr := maxf(w * 0.06 + g, 0.5)
			pts.append_array(arc(Vector2(x0 + cr, y0 + cr), cr, PI, 1.5 * PI))
			pts.append_array(arc(Vector2(x1 - cr, y0 + cr), cr, 1.5 * PI, TAU))
			pts.append_array(arc(Vector2(x1 - cr, y1 - cr), cr, 0.0, 0.5 * PI))
			pts.append_array(arc(Vector2(x0 + cr, y1 - cr), cr, 0.5 * PI, PI))
		"arch":
			# the shoulders step in by the same amount however far out the rule is; the arch grows with it
			var sh := w * 0.07
			var R := rr.size.x * 0.5 - sh
			var ry := (w * 0.5 - sh) * dome + g
			var ys := r.position.y + (w * 0.5 - sh) * dome
			pts.append(Vector2(x0, y1))
			pts.append(Vector2(x0, ys))
			pts.append(Vector2(x0 + sh, ys))
			for a in arc(Vector2.ZERO, 1.0, PI, TAU, 40).slice(1, 40):
				pts.append(Vector2(rr.get_center().x + a.x * R, ys + a.y * ry))
			pts.append(Vector2(x1 - sh, ys))
			pts.append(Vector2(x1, ys))
			pts.append(Vector2(x1, y1))
		"gothic":
			# two arcs from centers inside the springing line, meeting in a point; grown, the same centers
			var rad := w * 0.6
			var dx := w * 0.5 - rad
			var apex := sqrt(rad * rad - dx * dx)
			var ys := r.position.y + apex
			var ra := rad + g
			var h := sqrt(maxf(ra * ra - dx * dx, 0.0))
			var cl := Vector2(r.position.x + rad, ys)
			var cr2 := Vector2(r.end.x - rad, ys)
			pts.append(Vector2(x0, y1))
			pts.append_array(arc(cl, ra, PI, TAU + atan2(-h, dx), 20))
			pts.append_array(arc(cr2, ra, TAU + atan2(-h, -dx), TAU, 20).slice(1, 21))
			pts.append(Vector2(x1, y1))
		"oval":
			var c := rr.get_center()
			for i in 72:
				var a := PI + TAU * float(i) / 72.0
				pts.append(c + Vector2(cos(a) * rr.size.x * 0.5, sin(a) * rr.size.y * 0.5))
		"notched":
			var n := maxf(w * 0.09 - g, 0.5)
			pts.append_array(arc(Vector2(x0, y0), n, 0.5 * PI, 0.0, 8))
			pts.append_array(arc(Vector2(x1, y0), n, PI, 0.5 * PI, 8))
			pts.append_array(arc(Vector2(x1, y1), n, 1.5 * PI, PI, 8))
			pts.append_array(arc(Vector2(x0, y1), n, TAU, 1.5 * PI, 8))
		"octagon":
			var c := w * 0.08 + g * 0.414
			pts.append_array(PackedVector2Array([Vector2(x0, y0 + c), Vector2(x0 + c, y0), Vector2(x1 - c, y0),
				Vector2(x1, y0 + c),
				Vector2(x1, y1 - c), Vector2(x1 - c, y1), Vector2(x0 + c, y1), Vector2(x0, y1 - c)]))
		_:
			pts.append_array(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]))
	return pts


## Points round an arc, [param a0] to [param a1] (radians, screen-wise: y down), [param n] steps.
static func arc(c: Vector2, r: float, a0: float, a1: float, n := 10) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		out.append(c + Vector2(cos(a), sin(a)) * r)
	return out


## The box [param r] with its corners rounded to [param radius]: the edge of a card, a tag, a board.
static func rounded(r: Rect2, radius: float) -> PackedVector2Array:
	var pts := arc(r.position + Vector2(radius, radius), radius, PI, 1.5 * PI)
	pts.append_array(arc(Vector2(r.end.x - radius, r.position.y + radius), radius, 1.5 * PI, TAU))
	pts.append_array(arc(r.end - Vector2(radius, radius), radius, 0.0, 0.5 * PI))
	pts.append_array(arc(Vector2(r.position.x + radius, r.end.y - radius), radius, 0.5 * PI, PI))
	return pts


## A leaf's outline: pointed at both ends, [param long] from the origin along x, [param wide] across its middle.
static func leaf(long: float, wide: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 9:
		out.append(Vector2(long * i / 8.0, sin(PI * i / 8.0) * wide * 0.5))
	for i in range(7, 0, -1):
		out.append(Vector2(long * i / 8.0, -sin(PI * i / 8.0) * wide * 0.5))
	return out


## [param pts] closed for a line drawn round them.
static func closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := pts.duplicate()
	if not pts.is_empty():
		out.append(pts[0])
	return out


## The corners outline [param pts] turns out at, sharply ([constant SHARP]) - a rectangle's four, an arch's foot and shoulders -
## never on a curve or where it turns in: each the way in along it (x), the way out (y) and where it is.
static func corners(pts: PackedVector2Array) -> Array[Transform2D]:
	var out: Array[Transform2D] = []
	var n := pts.size()
	for i in n:
		var come := (pts[i] - pts[(i - 1 + n) % n]).normalized()
		var go := (pts[(i + 1) % n] - pts[i]).normalized()
		if come.cross(go) >= SHARP:
			out.append(Transform2D(come, go, pts[i]))
	return out


## The four corners of rectangle [param pts] cut off straight, [param cut] along each side; any other outline as it is.
static func clipped(pts: PackedVector2Array, cut: float) -> PackedVector2Array:
	if pts.size() != 4 or cut <= 0.0:
		return pts
	var out := PackedVector2Array()
	for i in 4:
		out.append(pts[i].move_toward(pts[(i + 3) % 4], cut))
		out.append(pts[i].move_toward(pts[(i + 1) % 4], cut))
	return out


## Whether [param poly] can be drawn filled: the renderer triangulates it as this does.
static func drawable(poly: PackedVector2Array) -> bool:
	return poly.size() >= 3 and not Geometry2D.triangulate_polygon(poly).is_empty()


## An outline walked by its length.
class Way:
	extends RefCounted

	var pts: PackedVector2Array      # its points, closed
	var along: PackedFloat32Array    # how far along it each is
	var length := 0.0
	var start := 0.0                 # how far along it a walk begins
	var _mid := Vector2.ZERO

	## The walk round [param outline] (not closed), beginning nearest [param from] where it is given.
	static func round_of(outline: PackedVector2Array, from := Vector2.INF) -> Way:
		var w := Way.new()
		w.pts = Outlines.closed(outline)
		w.along = PackedFloat32Array([0.0])
		for i in range(1, w.pts.size()):
			w.along.append(w.along[i - 1] + w.pts[i].distance_to(w.pts[i - 1]))
		w.length = w.along[w.along.size() - 1]
		for p in outline:
			w._mid += p / float(maxi(outline.size(), 1))
		if from != Vector2.INF:
			var near := INF
			for i in range(1, w.pts.size()):
				var on := Geometry2D.get_closest_point_to_segment(from, w.pts[i - 1], w.pts[i])
				if on.distance_squared_to(from) < near:
					near = on.distance_squared_to(from)
					w.start = w.along[i - 1] + on.distance_to(w.pts[i - 1])
		return w

	## Where [param s] along it is, from its start: the way it goes there (x), the way in (y) and the point.
	func at(s: float) -> Transform2D:
		s = fposmod(s + start, length)
		var i := clampi(along.bsearch(s), 1, along.size() - 1)
		var p := pts[i - 1].lerp(pts[i], (s - along[i - 1]) / maxf(along[i] - along[i - 1], 1e-4))
		var t := (pts[i] - pts[i - 1]).normalized()
		var n := t.orthogonal()
		return Transform2D(t, n if n.dot(_mid - p) >= 0.0 else -n, p)
