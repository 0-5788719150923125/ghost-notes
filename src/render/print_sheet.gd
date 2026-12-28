extends RefCounted
class_name PrintSheet

## PrintSheet - one sheet drawn for print as flat shapes and pictures, exact at any size: closed outlines filled even-odd (an
## outline inside another cuts it, so a letter lying across an edge comes out the opposite of what is under it on both sides) and
## pictures, in the order they are put down. Lengths are points (1/72 inch), y up from the sheet's lower left corner, as a PDF has
## them. The same sheet is a picture ([method image]), an SVG ([method svg]) and a PDF ([method pdf]).
##
## Pure, and drawn by the processor alone: a worker's, and headless.
##
## Test: tests/render/print_sheet_unit.gd.

## Points in an inch.
const PT := 72.0

## The sheet's size.
var size := Vector2.ZERO
var _marks: Array[Mark] = []


## One thing put down: outlines in a color, or a picture in its place.
class Mark:
	extends RefCounted
	var rings: Array[PackedVector2Array] = []
	var color := Color.BLACK
	var picture: Image = null
	var at := Rect2()


func _init(points := Vector2.ZERO) -> void:
	size = points


## [param rings] filled in [param color], even-odd between them.
func fill(rings: Array[PackedVector2Array], color: Color) -> void:
	var m := Mark.new()
	m.rings = rings
	m.color = color
	_marks.append(m)


## Box [param box] filled in [param color].
func box(box_at: Rect2, color: Color) -> void:
	fill([ring_of(box_at)] as Array[PackedVector2Array], color)


## The line round box [param box_at], [param wide] points wide, inside its edge.
func frame(box_at: Rect2, wide: float, color: Color) -> void:
	fill([ring_of(box_at), ring_of(box_at.grow(-wide))] as Array[PackedVector2Array], color)


## [param picture] over all of [param at], cropped at its middle to its shape.
func put(picture: Image, at: Rect2) -> void:
	var m := Mark.new()
	m.picture = cropped(picture, at.size)
	m.at = at
	_marks.append(m)


static func ring_of(b: Rect2) -> PackedVector2Array:
	return PackedVector2Array([b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y)])


## The middle of [param picture] in the shape of [param shape], its pixels as they were.
static func cropped(picture: Image, shape: Vector2) -> Image:
	var has := Vector2(picture.get_size())
	var by := minf(has.x / shape.x, has.y / shape.y)
	var cut := Vector2i((shape * by).round()).clamp(Vector2i.ONE, picture.get_size())
	return picture.get_region(Rect2i((picture.get_size() - cut) / 2, cut))


## The sheet as a picture [param wide] pixels across, null where it could not be drawn.
func image(wide: int) -> Image:
	var by := float(wide) / size.x
	var px := Vector2i(wide, roundi(size.y * by))
	var out := Image.create(px.x, px.y, false, Image.FORMAT_RGBA8)
	out.fill(Color.WHITE)
	var run: Array[Mark] = []
	for m in _marks + ([null] as Array[Mark]):
		if m != null and m.picture == null:
			run.append(m)
			continue
		if not run.is_empty():
			var drawn := Image.new()
			if drawn.load_svg_from_string(_svg(run, px), 1.0) != OK or drawn.is_empty():
				return null
			drawn.convert(Image.FORMAT_RGBA8)
			out.blend_rect(drawn, Rect2i(Vector2i.ZERO, px), Vector2i.ZERO)
			run = []
		if m != null:
			var to := Rect2i(Vector2i(roundi(m.at.position.x * by), roundi((size.y - m.at.end.y) * by)),
				Vector2i((m.at.size * by).round()).max(Vector2i.ONE))
			var p := m.picture.duplicate() as Image
			if p.is_compressed():
				p.decompress()
			p.convert(Image.FORMAT_RGBA8)
			p.resize(to.size.x, to.size.y, Image.INTERPOLATE_LANCZOS)
			out.blend_rect(p, Rect2i(Vector2i.ZERO, to.size), to.position)
	out.convert(Image.FORMAT_RGB8)
	return out


## The sheet as an SVG, its size in inches; its pictures inside it.
func svg() -> String:
	return _svg(_marks, Vector2i.ZERO)


# [param marks] as an SVG [param px] pixels large, or in inches where that is none.
func _svg(marks: Array[Mark], px: Vector2i) -> String:
	var wide := str(px.x)
	var tall := str(px.y)
	if px == Vector2i.ZERO:
		wide = "%.4fin" % (size.x / PT)
		tall = "%.4fin" % (size.y / PT)
	var out := PackedStringArray(["<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%s\" height=\"%s\" viewBox=\"0 0 %.4f %.4f\" preserveAspectRatio=\"none\">"
		% [wide, tall, size.x, size.y]])
	for m in marks:
		if m.picture != null:
			out.append("<image x=\"%.3f\" y=\"%.3f\" width=\"%.3f\" height=\"%.3f\" preserveAspectRatio=\"none\" href=\"data:image/png;base64,%s\"/>"
				% [m.at.position.x, size.y - m.at.end.y, m.at.size.x, m.at.size.y,
				Marshalls.raw_to_base64(m.picture.save_png_to_buffer())])
			continue
		var d := PackedStringArray()
		for ring in m.rings:
			var to := "M"
			for p in ring:
				d.append("%s%.3f %.3f" % [to, p.x, size.y - p.y])
				to = "L"
			d.append("Z")
		out.append("<path fill=\"#%s\" fill-rule=\"evenodd\" d=\"%s\"/>" % [m.color.to_html(false), "".join(d)])
	out.append("</svg>")
	return "\n".join(out)


## The sheet as a one-page PDF, named [param title]: its shapes as shapes, no font in it to embed or to be missing, and its
## pictures at the pixels they have.
func pdf(title := "") -> PackedByteArray:
	var page := PackedStringArray()
	var pictures: Array[Image] = []
	for m in _marks:
		if m.picture != null:
			page.append("q %.4f 0 0 %.4f %.4f %.4f cm /P%d Do Q" % [m.at.size.x, m.at.size.y, m.at.position.x,
				m.at.position.y, pictures.size()])
			pictures.append(m.picture)
			continue
		page.append(_ink(m.color))
		for ring in m.rings:
			var to := "m"
			for p in ring:
				page.append("%.3f %.3f %s" % [p.x, p.y, to])
				to = "l"
			page.append("h")
		page.append("f*")
	var objects: Array[PackedByteArray] = []
	var named := PackedStringArray()
	for i in pictures.size():
		named.append("/P%d %d 0 R" % [i, 6 + i])
	objects.append("<< /Type /Catalog /Pages 2 0 R >>".to_ascii_buffer())
	objects.append("<< /Type /Pages /Kids [3 0 R] /Count 1 >>".to_ascii_buffer())
	objects.append(("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 %.4f %.4f] /Contents 4 0 R /Resources << /XObject << %s >> >> >>"
		% [size.x, size.y, " ".join(named)]).to_ascii_buffer())
	objects.append(_stream("/Filter /FlateDecode", "\n".join(page).to_ascii_buffer().compress(FileAccess.COMPRESSION_DEFLATE)))
	objects.append(("<< /Title %s /Producer (Ghost Notes) >>" % _text(title)).to_ascii_buffer())
	for picture in pictures:
		var p := picture.duplicate() as Image
		if p.is_compressed():
			p.decompress()
		p.convert(Image.FORMAT_RGB8)
		objects.append(_stream("/Type /XObject /Subtype /Image /Width %d /Height %d /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /DCTDecode"
			% [p.get_width(), p.get_height()], p.save_jpg_to_buffer(0.95)))
	var out := "%PDF-1.4\n".to_ascii_buffer()
	var places := PackedInt32Array()
	for i in objects.size():
		places.append(out.size())
		out.append_array(("%d 0 obj\n" % (i + 1)).to_ascii_buffer())
		out.append_array(objects[i])
		out.append_array("\nendobj\n".to_ascii_buffer())
	var at := out.size()
	var foot := "xref\n0 %d\n0000000000 65535 f \n" % (objects.size() + 1)
	for p in places:
		foot += "%010d 00000 n \n" % p
	foot += "trailer\n<< /Size %d /Root 1 0 R /Info 5 0 R >>\nstartxref\n%d\n%%%%EOF\n" % [objects.size() + 1, at]
	out.append_array(foot.to_ascii_buffer())
	return out


# The fill of [param color], a gray as gray: black type is then black ink alone.
static func _ink(color: Color) -> String:
	if is_equal_approx(color.r, color.g) and is_equal_approx(color.g, color.b):
		return "%.4f g" % color.r
	return "%.4f %.4f %.4f rg" % [color.r, color.g, color.b]


static func _stream(says: String, bytes: PackedByteArray) -> PackedByteArray:
	var out := ("<< %s /Length %d >>\nstream\n" % [says, bytes.size()]).to_ascii_buffer()
	out.append_array(bytes)
	out.append_array("\nendstream".to_ascii_buffer())
	return out


# [param text] as a PDF writes words of any language: big-endian UTF-16 in hexadecimal.
static func _text(text: String) -> String:
	var out := "<FEFF"
	var units := text.to_utf16_buffer()
	for i in range(0, units.size(), 2):
		out += "%02X%02X" % [units[i + 1], units[i]]
	return out + ">"
