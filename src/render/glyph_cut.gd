extends RefCounted
class_name GlyphCut

## GlyphCut - words cut from a font as flat shapes: the triangles that fill their letters and the outlines round them, set in
## centered lines (or from the left) as a [Label3D] sets them. For lettering that has to be bent ([FaceWords]), which a label's
## flat pictures of letters cannot be. Every letter is cleaned first, so one drawn with strokes that cross or overlap is whole (a
## [TextMesh] leaves such a letter out). Pure, off the fonts' own contours.
##
## Test: tests/render/glyph_cut_unit.gd.

## A contour's points as a font keeps them (their z): on the curve, or pulling a cubic one; any other pulls a quadratic.
const ON := 1
const CUBIC := 2
## The least a piece of a letter may cover (square pixels): less is what is left where two strokes cross.
const SPECK := 0.02


## [param words] (lines apart by a new line) in [param font] at [param px] pixels, its curves cut every [param fine] pixels:
## `{fill, rings}` - every three points of `fill` a triangle, wound clockwise (a front, seen from +z); each of `rings` an
## outline, a letter's own counterclockwise and a hole's clockwise. In pixels, y up, round the middle of the whole - or, [param
## left], every line from x 0. The lines stand [param apart] line heights from each other.
static func of(words: String, font: Font, px: int, fine: float, left := false, apart := 1.0) -> Dictionary:
	var ts := TextServerManager.get_primary_interface()
	var fill := PackedVector2Array()
	var rings: Array[PackedVector2Array] = []
	var rows: Array[TextLine] = []
	var tall := 0.0
	for row in words.split("\n"):
		var line := TextLine.new()
		line.add_string(row, font, px)
		rows.append(line)
		tall += line.get_size().y * (1.0 if rows.size() == 1 else apart)
	var cut := {}     # a letter met before: font, size and glyph -> its shapes
	var y := tall * 0.5
	for line in rows:
		var at := Vector2(0.0 if left else -line.get_size().x * 0.5, y - line.get_line_ascent())
		for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
			var id := int(g["index"])
			var face: RID = g["font_rid"]
			var key := [face, g["font_size"], id]
			if id != 0 and face.is_valid() and not cut.has(key):
				cut[key] = _glyph(ts.font_get_glyph_contours(face, int(g["font_size"]), id), fine)
			var off: Vector2 = g["offset"]
			for _again in int(g["repeat"]):
				if cut.has(key):
					var to := Transform2D(0.0, at + Vector2(off.x, -off.y))
					fill.append_array(to * ((cut[key] as Dictionary)["fill"] as PackedVector2Array))
					for ring: PackedVector2Array in (cut[key] as Dictionary)["rings"]:
						rings.append(to * ring)
				at.x += float(g["advance"])
		y -= line.get_size().y * apart
	return {"fill": fill, "rings": rings}


## One line of [param words] in [param font] at [param px] pixels from the pen's start, on its baseline at 0 (y up), its curves
## cut every [param fine] pixels: `{rings, advance}` - its letters' outlines, as [method of]'s, and how far the pen has gone.
static func line(words: String, font: Font, px: int, fine: float) -> Dictionary:
	var ts := TextServerManager.get_primary_interface()
	var set_in := TextLine.new()
	set_in.add_string(words, font, px)
	var rings: Array[PackedVector2Array] = []
	var cut := {}
	var at := 0.0
	for g: Dictionary in ts.shaped_text_get_glyphs(set_in.get_rid()):
		var id := int(g["index"])
		var face: RID = g["font_rid"]
		var key := [face, g["font_size"], id]
		if id != 0 and face.is_valid() and not cut.has(key):
			cut[key] = _glyph(ts.font_get_glyph_contours(face, int(g["font_size"]), id), fine)["rings"]
		var off: Vector2 = g["offset"]
		for _again in int(g["repeat"]):
			for ring: PackedVector2Array in cut.get(key, []):
				rings.append(Transform2D(0.0, Vector2(at + off.x, -off.y)) * ring)
			at += float(g["advance"])
	return {"rings": rings, "advance": at}


## One letter of [param contours] ([method TextServer.font_get_glyph_contours]) as [method of] gives them.
static func _glyph(contours: Dictionary, fine: float) -> Dictionary:
	var fill := PackedVector2Array()
	var rings: Array[PackedVector2Array] = []
	var points: PackedVector3Array = contours.get("points", PackedVector3Array())
	var ends: PackedInt32Array = contours.get("contours", PackedInt32Array())
	var solid: Array[PackedVector2Array] = []
	var holes: Array[PackedVector2Array] = []
	# (which way a solid contour runs is the font's: the widest is always one)
	var raw: Array[PackedVector2Array] = []
	var widest := 0.0
	var start := 0
	for end in ends:
		var ring := _flat(points.slice(start, end + 1), fine)
		start = end + 1
		if ring.size() < 3:
			continue
		raw.append(ring)
		if absf(_area(ring)) > absf(widest):
			widest = _area(ring)
	for ring in raw:
		(solid if _area(ring) * widest > 0.0 else holes).append_array(_simple(ring))
	# strokes drawn over one another made one
	var whole: Array[PackedVector2Array] = []
	for s: PackedVector2Array in solid:
		var one := s
		for k in range(whole.size() - 1, -1, -1):
			if Geometry2D.intersect_polygons(whole[k], one).is_empty():
				continue
			for m: PackedVector2Array in Geometry2D.merge_polygons(whole[k], one):
				if Geometry2D.is_polygon_clockwise(m):
					holes.append(m)
				else:
					one = m
			whole.remove_at(k)
		whole.append(one)
	for outer in whole:
		var mine: Array[PackedVector2Array] = []
		for h: PackedVector2Array in holes:
			if absf(_area(h)) > SPECK and not Geometry2D.intersect_polygons(outer, h).is_empty():
				mine.append(h)
		rings.append(_wound(outer, false))
		for h: PackedVector2Array in mine:
			rings.append(_wound(h, true))
		_filled(outer, mine, fill, 0)
	return {"fill": fill, "rings": rings}


## Polygon [param outer] less [param holes] as triangles, onto [param fill]: cut in two down the middle of a hole, and again
## through the next, until no piece has one inside it.
static func _filled(outer: PackedVector2Array, holes: Array[PackedVector2Array], fill: PackedVector2Array, deep: int) -> void:
	if holes.is_empty() or deep > 12:
		var tris := Geometry2D.triangulate_polygon(outer)
		for t in range(0, tris.size() - 2, 3):
			var a := outer[tris[t]]
			var b := outer[tris[t + 1]]
			var c := outer[tris[t + 2]]
			if (b - a).cross(c - a) > 0.0:
				fill.append_array([a, c, b])
			else:
				fill.append_array([a, b, c])
		return
	var box := _box(outer).grow(1.0)
	var mid := _box(holes[0]).get_center().x
	for half: Rect2 in [Rect2(box.position, Vector2(mid - box.position.x, box.size.y)),
			Rect2(Vector2(mid, box.position.y), Vector2(box.end.x - mid, box.size.y))]:
		if half.size.x <= 0.0:
			continue
		var pane := PackedVector2Array([half.position, Vector2(half.end.x, half.position.y), half.end,
			Vector2(half.position.x, half.end.y)])
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(outer, pane):
			for left: PackedVector2Array in Geometry2D.clip_polygons(piece, holes[0]):
				if absf(_area(left)) < SPECK:
					continue
				var rest: Array[PackedVector2Array] = []
				for h: PackedVector2Array in holes.slice(1):
					if not Geometry2D.intersect_polygons(left, h).is_empty():
						rest.append(h)
				_filled(left, rest, fill, deep + 1)


## Ring [param ring] as the outlines it makes without crossing itself.
static func _simple(ring: PackedVector2Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for p: PackedVector2Array in Geometry2D.merge_polygons(ring, PackedVector2Array()):
		if absf(_area(p)) > SPECK and not Geometry2D.is_polygon_clockwise(p):
			out.append(p)
	return out


## A contour's points ([constant ON], [constant CUBIC] or a quadratic's pull) as a line, its curves cut every [param fine].
static func _flat(pts: PackedVector3Array, fine: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var n := pts.size()
	if n < 3:
		return out
	# begun on the curve: at its first point that is, or halfway between two that pull
	var first := 0
	while first < n and int(pts[first].z) != ON:
		first += 1
	var here := _xy(pts[first]) if first < n else (_xy(pts[0]) + _xy(pts[n - 1])) * 0.5
	first = first if first < n else n - 1
	out.append(here)
	var i := 1
	while i <= n:
		var p := pts[(first + i) % n]
		if int(p.z) == ON:
			here = _xy(p)
			out.append(here)
			i += 1
		elif int(p.z) == CUBIC:
			var to := _xy(pts[(first + i + 2) % n])
			_curved(out, here, _xy(p), _xy(pts[(first + i + 1) % n]), to, fine)
			here = to
			i += 3
		else:
			var next := pts[(first + i + 1) % n]
			var on := int(next.z) == ON
			var to := _xy(next) if on else (_xy(p) + _xy(next)) * 0.5
			# (a quadratic is the cubic whose pulls are two thirds of the way to its one)
			_curved(out, here, here.lerp(_xy(p), 2.0 / 3.0), to.lerp(_xy(p), 2.0 / 3.0), to, fine)
			here = to
			i += 2 if on else 1
	if out[0].distance_to(out[out.size() - 1]) < 1e-3:
		out.remove_at(out.size() - 1)
	return out


static func _curved(out: PackedVector2Array, a: Vector2, b: Vector2, c: Vector2, d: Vector2, fine: float) -> void:
	var cuts := clampi(ceili((a.distance_to(b) + b.distance_to(c) + c.distance_to(d)) / fine), 1, 24)
	for k in range(1, cuts + 1):
		out.append(a.bezier_interpolate(b, c, d, float(k) / float(cuts)))


## A contour's point, y up (a font keeps its down).
static func _xy(p: Vector3) -> Vector2:
	return Vector2(p.x, -p.y)


static func _wound(ring: PackedVector2Array, clockwise: bool) -> PackedVector2Array:
	if Geometry2D.is_polygon_clockwise(ring) != clockwise:
		ring = ring.duplicate()
		ring.reverse()
	return ring


## The area of [param ring], negative where it runs the other way round.
static func _area(ring: PackedVector2Array) -> float:
	var a := 0.0
	for i in ring.size():
		a += ring[i].cross(ring[(i + 1) % ring.size()])
	return a * 0.5


static func _box(ring: PackedVector2Array) -> Rect2:
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	return box
