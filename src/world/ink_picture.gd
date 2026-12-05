extends RefCounted
class_name InkPicture

## InkPicture - THE ONE WAY INK BECOMES VISIBLE. A page's ink is drawn once, off the app's thread and off the tree, into a
## picture that says of each point how much ink is on it, which of the page's writes put it there and when in that write; the
## picture is shown as far as the pen has got (`shaders/ink_shown.gdshaderinc`), so a frame draws no ink at all. The desk's pad
## ([PagePart]), a bound book's leaves ([BookPagePart], through the page part) and a sheet at the table ([SheetWriting]) each show
## their ink this way.
##
## A write is an item: item K's ink is put down while the pen's place on the page (`written`, in items - K and the share of K
## done) goes from K to K + 1, each point when the hand's stroke reaches it ([method Ink.when_along], the time [method Ink.share]
## keeps the nib to), so a stroke appears as its nib passes - never a mask wiped over finished writing. The picture is RGBA half
## floats: R the ink's coverage, G coverage times the point's share of its write, B coverage times its write's number, A its ink
## (a slot of the surface's inks, at most [constant INKS]). G and B are premultiplied, so a filtered or mipmapped picture keeps
## each point's time the time of the ink on it. Where strokes cross, a point keeps the most ink and the earliest time.
##
## What a surface differs in are settings: the pixels a TeX point (a page's own scale), the nib ([constant PAGE_NIB] on a page
## drawn in its viewport, [constant SHEET_NIB] on a sheet), how sharp the pen's front is (the shader's `sharp`), and where the
## picture lies ([PageLayer] in a page's viewport, a skin over a sheet's top).
##
## Drawn on the processor into packed arrays: the same in a test, a render and the app, on any worker.
##
## Test: tests/world/ink_picture_unit.gd, tests/world/page_ink_unit.gd; its pixels tests/world/sheet_shade_check.gd.

## The surface's inks a picture may name (the shader's `inks`): slot 0 the surface's own.
const INKS := 8
## How much ink a faint line ([constant Ink.FAINT], a figure's grid) leaves against a full one.
const FAINT := 0.38
## A nib: how much wider than its stroke's own width it is drawn, the least it is drawn (pixels at a scale of 1) and the least a
## faint line is. A page in its viewport (the desk's pad, a book's leaf) draws a line of type at its rule's weight; a sheet at the
## table at its own.
const PAGE_NIB := Vector3(1.35, 2.4, 1.3)
const SHEET_NIB := Vector3(1.0, 1.2, 1.2)
## The share of its write a write's last point is put down by: what is left is the pen's front passing it, so all of it is
## shown as the write ends.
const LAST := 0.98
## How sharp the pen's front is on a page in its viewport (the shader's `sharp`, in writes): a point comes in over this share
## of its write after the nib has passed it.
const PAGE_SHARP := 1000.0
const PAGE_SHADER := preload("res://shaders/ink_page.gdshader")

var width := 2
var height := 2
var _px := PackedFloat32Array()     # R, G, B, A of each point (the class note)
var _key := PackedFloat32Array()    # each point's earliest time: its write and the share of it (INF where none is)


func _init(w: int, h: int) -> void:
	width = maxi(w, 2)
	height = maxi(h, 2)
	_px.resize(width * height * 4)
	_key.resize(width * height)
	_key.fill(INF)


## A hand's schedule [param sched] ([method Ink.schedule]: its strokes' points in TeX points) as write [param item]'s ink: laid
## at [param origin] (pixels), [param px] pixels a TeX point, by [param nib] ([constant PAGE_NIB], [constant SHEET_NIB]) at
## [param scale]; each point put down at its stroke's own time, from [param lead] to [param lead] + [param share] of the write
## (the pen comes down and lifts off in what is left), in ink [param ink] (a slot).
func schedule(sched: Dictionary, origin: Vector2, px: float, item: int, nib: Vector3, lead := 0.0, share := LAST, ink := 0,
		scale := 1.0) -> void:
	var length := maxf(float(sched.get("length", 0.0)), 1e-3)
	var base := float(item) + lead
	for s: Variant in sched.get("strokes", []):
		var st: Dictionary = s
		var pts: PackedVector2Array = st["points"]
		if pts.is_empty():
			continue
		var t0 := float(st["t0"])
		var t1 := float(st["t1"])
		var faint := bool(st.get("faint", false))
		var r := maxf(float(st.get("width", 0.6)) * px * nib.x, (nib.z if faint else nib.y) * scale) * 0.5
		var shade := FAINT if faint else 1.0
		var total := 0.0
		for i in range(1, pts.size()):
			total += pts[i - 1].distance_to(pts[i])
		var prev := origin + pts[0] * px
		if pts.size() == 1:
			var at := base + share * t0 / length
			segment(prev, prev + Vector2(0.001, 0.0), r, at, at, shade, ink)
			continue
		var along := 0.0
		for i in range(1, pts.size()):
			var a_t := t0 + (t1 - t0) * Ink.when_along(along / maxf(total, 1e-6))
			along += pts[i - 1].distance_to(pts[i])
			var b_t := t0 + (t1 - t0) * Ink.when_along(along / maxf(total, 1e-6))
			var cur := origin + pts[i] * px
			segment(prev, cur, r, base + share * a_t / length, base + share * b_t / length, shade, ink)
			prev = cur


## A way drawn as strokes taken in pairs of points ([param path], pixels: a cross-out, one stroke a row of words and the pen
## lifted between) as write [param item]'s ink, [param r] its half width: put down along the whole way's length, the lifts' with
## it, from [param lead] to [param lead] + [param share] of the write.
func pairs(path: PackedVector2Array, r: float, item: int, lead := 0.0, share := LAST, ink := 0) -> void:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var base := float(item) + lead
	var along := 0.0
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		if i % 2 == 1:
			segment(path[i - 1], path[i], r, base + share * along / maxf(total, 1e-6),
				base + share * (along + seg) / maxf(total, 1e-6), 1.0, ink)
		along += seg


## A segment of ink from [param a] to [param b] (pixels), [param r] its half width, put down from [param wa] to [param wb] (a
## write and the share of it), [param shade] of a full line's ink: each point it covers keeps the most ink and the earliest time
## of all the ink over it.
func segment(a: Vector2, b: Vector2, r: float, wa: float, wb: float, shade := 1.0, ink := 0) -> void:
	var x0 := maxi(int(floor(minf(a.x, b.x) - r - 1.0)), 0)
	var y0 := maxi(int(floor(minf(a.y, b.y) - r - 1.0)), 0)
	var x1 := mini(int(ceil(maxf(a.x, b.x) + r + 1.0)), width - 1)
	var y1 := mini(int(ceil(maxf(a.y, b.y) + r + 1.0)), height - 1)
	var abx := b.x - a.x
	var aby := b.y - a.y
	var len2 := maxf(abx * abx + aby * aby, 1e-9)
	var reach := r + 0.5
	for y in range(y0, y1 + 1):
		var py := float(y) + 0.5 - a.y
		var row := y * width
		for x in range(x0, x1 + 1):
			var pxx := float(x) + 0.5 - a.x
			var u := clampf((pxx * abx + py * aby) / len2, 0.0, 1.0)
			var dx := pxx - abx * u
			var dy := py - aby * u
			var cov := minf(reach - sqrt(dx * dx + dy * dy), 1.0)
			if cov <= 0.0:
				continue
			_put(row + x, cov * shade, wa + (wb - wa) * u, ink)


## Point ([param x], [param y]) given [param cov] of ink put down at [param key] (a write and the share of it): a glyph's that is
## set, not written.
func put(x: int, y: int, cov: float, key: float, ink := 0) -> void:
	if x < 0 or y < 0 or x >= width or y >= height or cov <= 0.0:
		return
	_put(y * width + x, cov, key, ink)


## Another picture's ink [param other] (a picture of [method floats], RGBAF - a typewriter's line, scaled to its place) laid at
## [param at] as write [param item]'s: its own time (0 to [constant LAST]) put into [param lead] to [param lead] + [param share]
## of the write.
func stamp(other: Image, at: Vector2i, item: int, lead := 0.0, share := 1.0) -> void:
	var src := other.get_data().to_float32_array()
	var w := other.get_width()
	for yy in other.get_height():
		var y := at.y + yy
		if y < 0 or y >= height:
			continue
		for xx in w:
			var x := at.x + xx
			if x < 0 or x >= width:
				continue
			var o := (yy * w + xx) * 4
			var cov := src[o]
			if cov <= 0.0:
				continue
			var own := clampf((src[o + 1] + src[o + 2]) / cov, 0.0, LAST) / LAST
			_put(y * width + x, minf(cov, 1.0), float(item) + lead + own * share, 0)


func _put(i: int, cov: float, key: float, ink: int) -> void:
	var o := i * 4
	var had := _px[o]
	var k := _key[i]
	if key < k:
		k = key
		_key[i] = key
		_px[o + 3] = float(ink)
	if cov > had:
		had = cov
	var item := floorf(k)
	_px[o] = had
	_px[o + 1] = had * (k - item)
	_px[o + 2] = had * item


## Whether any ink is on it.
func inked() -> bool:
	for i in _key.size():
		if _key[i] < INF:
			return true
	return false


## The picture to show (RGBA half floats, the class note), with its mipmaps where it is seen from afar ([param mipmaps]: a sheet
## at the table; a page in its viewport is drawn at its own size).
func image(mipmaps := false) -> Image:
	var img := floats()
	img.convert(Image.FORMAT_RGBAH)
	if mipmaps:
		img.generate_mipmaps()
	return img


## The picture as full floats (RGBAF), for one laid into another ([method stamp]).
func floats() -> Image:
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBAF, _px.to_byte_array())


## The ink at ([param x], [param y]) of a picture shown ([method image]): `Vector2(coverage, its time)`, its time the write and
## the share of it (INF where there is no ink).
static func at(img: Image, x: int, y: int) -> Vector2:
	var c := img.get_pixel(x, y)
	return Vector2(c.r, (c.g + c.b) / c.r if c.r > 0.0 else INF)


## How much of texel [param c]'s ink is shown with the pen [param written] writes along, its front [param sharp]: what
## `shaders/ink_shown.gdshaderinc`'s `ink_shown` answers, line for line (for a test).
static func shown(c: Color, written: float, sharp: float) -> float:
	var key := (c.g + c.b) / maxf(c.r, 1e-5)
	return c.r * clampf((written - key) * sharp, 0.0, 1.0)


## A page's ink: [param draws] (each one write's - `{item, ink, sched, origin, px}` a hand's schedule, `{item, ink, path, r}` a
## cross-out's strokes) drawn into a picture [param size] pixels, each draw's place moved by [param offset] and then scaled by
## [param scale], by the page's nib ([constant PAGE_NIB]). Pure, for a worker.
static func drawn(size: Vector2i, draws: Array, offset: Vector2, scale: float) -> Image:
	var pic := InkPicture.new(size.x, size.y)
	for d: Variant in draws:
		var dr: Dictionary = d
		if dr.has("path"):
			var path := PackedVector2Array()
			for p in dr["path"] as PackedVector2Array:
				path.append((p + offset) * scale)
			pic.pairs(path, float(dr["r"]) * scale, int(dr["item"]), 0.0, LAST, int(dr["ink"]))
		else:
			pic.schedule(dr["sched"], ((dr["origin"] as Vector2) + offset) * scale, float(dr["px"]) * scale, int(dr["item"]),
				PAGE_NIB, 0.0, LAST, int(dr["ink"]), scale)
	return pic.image()


## The colors of a picture's inks by slot ([param names]: "" the surface's own [param own], else a pen's ink by name,
## [method HandLayout.ink_color]), for the shader's `inks`.
static func colors(names: PackedStringArray, own: Color) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(INKS)
	for s in INKS:
		var c := own if s >= names.size() or names[s].is_empty() else HandLayout.ink_color(names[s])
		out[s] = Vector3(c.r, c.g, c.b)
	return out


## A canvas's ink made and uploaded: its picture, the names of its inks by slot, how many writes it has, at what scale it was
## drawn.
class Laid:
	extends RefCounted
	var texture: Texture2D
	var names := PackedStringArray()
	var count := 0
	var scale := 1.0


## A page's ink in its viewport, over its paper: a [Laid] picture shown as far as the pen has got (`shaders/ink_page.gdshader`),
## at the picture's own size, so the page draws nothing as the pen moves.
class PageLayer:
	extends TextureRect
	var _laid: Laid = null
	var _own := Color(0, 0, 0, 0)
	var _written := NAN

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mat := ShaderMaterial.new()
		mat.shader = PAGE_SHADER
		mat.set_shader_parameter("sharp", PAGE_SHARP)
		material = mat

	## Shows [param laid] (null: nothing yet) as far as [param written] (in its writes), its own ink [param own]: true when what
	## it shows changed, for the viewport to draw again.
	func show_ink(laid: Laid, written: float, own: Color) -> bool:
		var changed := false
		var mat := material as ShaderMaterial
		if laid != _laid:
			_laid = laid
			texture = laid.texture if laid != null else null
			visible = laid != null
			_own = Color(0, 0, 0, 0)
			changed = true
		if laid == null:
			return changed
		if own != _own:
			_own = own
			mat.set_shader_parameter("inks", InkPicture.colors(laid.names, own))
			changed = true
		if written != _written:
			_written = written
			mat.set_shader_parameter("written", written)
			changed = true
		return changed

	## Shown again from nothing: the next [method show_ink] sets everything.
	func forget() -> void:
		_laid = null
		_written = NAN
