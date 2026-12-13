extends RefCounted
class_name CutSolid

## CutSolid - a solid given by its corners, its edges taken back and words printed on its faces: a shape of [Props] (`solid`),
## built on [Convex]. A die, a cut gem, a lettered block, a caltrop. Its printing is cut as shapes ([LetterCut]) into geometry of
## its own as the solid is built, so it costs the app's thread nothing and any number of them stand at once, where a `face`'s
## words ([FaceWords]) are a node each.
##
## `printed` is one text a face, along [method Convex.paired]: numbers in order come to the same on any two opposite faces, as a
## die's do. `marks` says where: in the `middle` of a face, or at its `corners` - each corner of the solid has a text then, and
## every face shows those of the corners it has, upright toward them (a die read at its top point, a face down on the table being
## the one that is missing it). A text that reads as another upside down has a dot after it ([constant TURNED]).
##
## Made many times over ([method mesh]), one mesh is shared: its first surface the solid, its second the printing. What fell face
## up is asked of [method lies]; what to turn the printing by so it reads as wanted, of [method turn_for].
##
## Units: centimeters in, meters out, as [Props] builds. Any thread.
##
## Test: tests/world/cut_solid_unit.gd.

const MARKS := ["middle", "corners"]
## Texts that read as another turned round.
const TURNED := ["6", "9"]
## How far the printing stands off a face, and where between a face's middle and its corner a corner's text stands (shares of the
## solid's reach, and of the way).
const LIFT := 0.004
const OUT := 0.52
## Pixels a letter is cut at, how finely its curves are, and how much of a wide text's width counts against its size.
const PX := 64
const FINE := 1.5
const WIDE := 0.7
## The most its edges are taken back (a share of each face).
const BEVEL_MOST := 0.45

static var _meshes := {}          # the part and its printing -> ArrayMesh
static var _shipped := {}         # a file -> its solid ([method of_file])
static var _lock := Mutex.new()


## What a part of shape `solid` says ([param p], as written) made safe into [param out]: false where its corners make no solid.
static func sanitize(p: Dictionary, out: Dictionary) -> bool:
	out["points"] = Props._points3(p.get("points"), Props.MAX_SIZE).slice(0, Convex.MOST)
	if convex(out).faces.is_empty():
		return false
	out["bevel"] = Props._num(p.get("bevel"), 0.0, 0.0, 5.0)
	var printed: Array = []
	for t: Variant in (p["printed"] as Array).slice(0, Convex.MOST * 2) if p.get("printed") is Array else []:
		printed.append(Props._text(str(int(t)) if t is float and float(t) == floorf(t) else str(t), 24))
	out["printed"] = printed
	var marks := Props.word(p.get("marks"), MARKS[0]).strip_edges().to_lower()
	out["marks"] = marks if MARKS.has(marks) else MARKS[0]
	out["hand"] = String(p["hand"]) if FaceWords.HANDS.has(p.get("hand")) else "garamond"
	out["fill"] = Props._num(p.get("fill"), 0.6, 0.1, 1.5)
	return true


## The solid the prop in file [param path] is ([method PropMakes.shipped]): the first part of shape `solid` in it, made safe. Read
## once, and only to be read; null where it has none.
static func of_file(path: String) -> PropPart:
	_lock.lock()
	var had: PropPart = _shipped.get(path)
	_lock.unlock()
	if had != null:
		return had
	var e := PropMakes.shipped(path)
	var safe := Props.sanitize({"things": [e.get("thing", {})], "materials": e.get("materials", {})}, [])
	var out: PropPart = null
	for p in PropPart.list((safe["things"][0] as Dictionary)["parts"] if not (safe["things"] as Array).is_empty() else []):
		if p.shape == "solid" and out == null:
			out = p
	_lock.lock()
	_shipped[path] = out
	_lock.unlock()
	return out


## The solid a part's `points` make (centimeters), [param p] a part made safe or its dictionary.
static func convex(p: Variant) -> Convex:
	var points: Array = p.points if p is PropPart else (p as Dictionary)["points"]
	return Convex.of(PackedVector3Array(points))


## Its geometry as [method Props._shaped] hands it: the solid, then its printing in the material `printing` names.
static func shaped(p: PropPart) -> Array:
	var c := convex(p)
	var out: Array = [{"geo": _solid(c, p.bevel)}]
	var ink := _print(c, p.printed, p.marks, FaceWords.font_of({"hand": p.hand}), p.fill as float)
	if not ink.v.is_empty():
		out.append({"geo": ink, "material": p.printing})
	return out


## Part [param p] (made safe) as one mesh with [param printed] on it: the solid its first surface, the printing its second, where
## there is any. Made once for each printing.
static func mesh(p: PropPart, printed: Array) -> ArrayMesh:
	var key := hash([p.points, p.bevel, p.marks, p.hand, p.fill, printed])
	_lock.lock()
	var had: ArrayMesh = _meshes.get(key)
	_lock.unlock()
	if had != null:
		return had
	var c := convex(p)
	var out := _solid(c, p.bevel).mesh()
	var ink := _print(c, printed, p.marks, FaceWords.font_of({"hand": p.hand}), p.fill as float)
	if not ink.v.is_empty():
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ink.mesh().surface_get_arrays(0))
	_lock.lock()
	_meshes[key] = out
	_lock.unlock()
	return out


## Its corners [param times] its size, in meters: what physics is handed.
static func corners(p: PropPart, times := 1.0) -> PackedVector3Array:
	var out := convex(p).verts.duplicate()
	for i in out.size():
		out[i] *= 0.01 * times
	return out


## How far its farthest corner, and the face it lies on, stand from its middle (meters).
static func reach(p: PropPart) -> float:
	return convex(p).reach * 0.01


static func lift(p: PropPart) -> float:
	var c := convex(p)
	return (c.faces[0].center - c.mid).dot(c.faces[0].normal) * 0.01


## The way the face a part [param p] is read by looks: up, or down for one marked at its corners.
static func read_way(p: PropPart) -> Vector3:
	return Vector3.DOWN if p.marks == "corners" else Vector3.UP


## What part [param p] shows turned by [param basis] (x: the face it is read by; y: how squarely it lies, 1 flat).
static func lies(p: PropPart, basis: Basis) -> Vector2:
	return convex(p).facing(basis, read_way(p))


## The turn that takes text [param printed] (its place in `printed`) to face [param face]: drawn under the body's own turn, the
## solid looks as it fell and reads that text.
static func turn_for(p: PropPart, printed: int, face: int) -> Basis:
	var c := convex(p)
	var pairs := c.paired()
	return c.turn(pairs[clampi(printed, 0, pairs.size() - 1)], face)


static func _solid(c: Convex, bevel: float) -> Props.Tris:
	var g := Props.Tris.new()
	var least := INF
	for f in c.faces:
		least = minf(least, f.reach)
	var low := INF
	var high := -INF
	for p in c.verts:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var tall := maxf(high - low, 1e-6)
	c.body(minf(bevel / maxf(least, 1e-6), BEVEL_MOST), func(a: Vector3, b: Vector3, d: Vector3, na: Vector3, nb: Vector3,
			nd: Vector3) -> void:
		var way := (na + nb + nd).normalized()
		var x := (Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).cross(way).normalized()
		var y := way.cross(x)
		var at := func(q: Vector3) -> Vector2: return Vector2(q.dot(x), q.dot(y)) / (c.reach * 2.0) + Vector2(0.5, 0.5)
		var up := func(q: Vector3) -> Vector2: return Vector2((q.y - low) / tall, 0.0)
		g.tri(a * 0.01, b * 0.01, d * 0.01, na, nb, nd, at.call(a), at.call(b), at.call(d), up.call(a), up.call(b), up.call(d)))
	g.measure()
	return g


static func _print(c: Convex, printed: Array, marks: String, font: Font, fill: float) -> Props.Tris:
	var g := Props.Tris.new()
	if printed.is_empty() or font == null:
		return g
	var pairs := c.paired()
	if marks == "corners":
		# (a corner's text is that of the face it is not on)
		var of_corner := {}
		for k in pairs.size():
			for v in c.verts.size():
				if not c.faces[pairs[k]].ring.has(v) and not of_corner.has(v):
					of_corner[v] = k
		for f in c.faces:
			for v in f.ring:
				var up := (c.verts[v] - f.center).normalized()
				_lay(g, c, printed, int(of_corner.get(v, -1)), font, f.center + up * f.reach * OUT, f.normal, up, f.reach * fill)
	else:
		for k in pairs.size():
			var f := c.faces[pairs[k]]
			_lay(g, c, printed, k, font, f.center, f.normal, (c.verts[f.ring[0]] - f.center).normalized(), f.reach * fill)
	g.measure()
	return g


## Text [param k] of [param printed] laid on a face looking [param n], its middle at [param at], upright toward [param up], [param
## tall] high (centimeters).
static func _lay(g: Props.Tris, c: Convex, printed: Array, k: int, font: Font, at: Vector3, n: Vector3, up: Vector3,
	tall: float) -> void:
	var text := String(printed[k]) if k >= 0 and k < printed.size() else ""
	if text.is_empty():
		return
	var cut: PackedVector2Array = LetterCut.of(text + "." if TURNED.has(text) else text, font, PX, FINE)["fill"]
	if cut.is_empty():
		return
	var box := Rect2(cut[0], Vector2.ZERO)
	for q in cut:
		box = box.expand(q)
	var size := tall / maxf(maxf(box.size.y, box.size.x * WIDE), 1e-6)
	var right := up.cross(n).normalized()
	var off := at + n * c.reach * LIFT
	var mid := box.get_center()
	for i in range(0, cut.size() - 2, 3):
		var p: Array[Vector3] = []
		var uv: Array[Vector2] = []
		for j in 3:
			var q := (cut[i + j] - mid) * size
			p.append((off + right * q.x + up * q.y) * 0.01)
			uv.append((cut[i + j] - box.position) / box.size)
		g.tri(p[0], p[1], p[2], n, n, n, uv[0], uv[1], uv[2], Vector2(0.5, 0.0), Vector2(0.5, 0.0), Vector2(0.5, 0.0))
