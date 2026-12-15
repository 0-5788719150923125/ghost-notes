extends Node2D
class_name TitledOver

## TitledOver - the channel's name over the picture while the intro holds, and its byline under it
## ("with Pen & Ink"), on a soft shade with a halo round every letter, so it reads over whatever is
## behind it. Used by the table ([EpisodeSetPart]) and the opening ([OpeningPart]); the format says when
## it shows (`alpha`) and in what faces.

## A shade behind the type, at its middle (it fades to nothing above and below), and the halo round
## every letter: rings of the shade, each `x` of the type's size wide at `y` alpha, soft from the
## outside in.
const BAND := 0.32
const HALO := [Vector2(0.24, 0.06), Vector2(0.16, 0.08), Vector2(0.1, 0.12), Vector2(0.06, 0.18), Vector2(0.03, 0.3)]

## The title screen: the show's name over the table thrown out of focus, which is also the video's thumbnail. The name is as large
## as a line of it fits across WIDTH of the frame (a margin of an eighth each side), and no larger than SIZE of its height; a name
## that would come out under TWO_LINES of that on one line is set on two. The byline is BYLINE of the name's size, and the whole
## block, byline and all, is centered MIDDLE down the frame: as much space above it as below, the name a little above the middle
## since the byline hangs under it. Any higher and the name, the block's weight, reads as high.
const SIZE := 0.15
const WIDTH := 0.74
const TWO_LINES := 0.7
const BYLINE := 0.4
const MIDDLE := 0.5
## How tall the title face's capitals stand, as a share of its size (Cinzel's), and how far apart
## two lines of the name are.
const CAP := 0.7
const PITCH := 1.05
## The name's color when the set dresser chose none (a table set before it was asked, or none
## set yet), and how far the shade round it goes toward black or white ([method shade]).
const INK := "#fff7e6"
const SHADE := 0.85
## The table behind the name, thrown far out of focus so nothing is visible but the colors: a Gaussian whose sigma is this share
## of the frame's height ([EpisodeSetPart], `shaders/table_intro.gdshader`). The lens's softest bokeh (a sigma of 6.2 px, 0.0086
## of a 720 frame) shows too much table detail. tests/world/intro_blur_check.gd holds it.
const BLUR := 0.04125

var channel := ""
## A line under the name in the italic face.
var byline := ""
var face: Font = null
var italic: Font = null
var alpha := 0.0
## The name's color: the set dresser's, chosen to stand out from this table ([method ink_of]).
var ink := Colors.color(INK)
## How far the Look's fisheye bows the picture ([method ShowFeed.fisheye], handed by the format): the card is laid where
## the lens puts it back straight, as type over the picture is, never bent with it.
var fisheye := 0.0
const STRAIGHT := "res://shaders/fisheye_straight.gdshader"
var _lay := {}
var _lay_key := ""
var _straight: ShaderMaterial = null

func _draw() -> void:
	if alpha <= 0.001 or face == null or channel.is_empty():
		return
	var vp := get_viewport_rect().size
	_straighten(vp)
	var key := "%s|%s|%s" % [channel, byline, str(vp)]
	if key != _lay_key:
		_lay_key = key
		_lay = layout(face, italic, channel, byline, vp)
	var shade := shade(ink)
	# A shade behind the type, soft above and below: the cloth is whatever the episode painted
	var box: Rect2 = _lay["box"]
	var reach := box.size.y * 0.5 + vp.y * 0.12
	_band(Rect2(0.0, box.get_center().y - reach, vp.x, reach * 2.0), shade)
	for d: Dictionary in _lay["lines"]:
		var f: Font = italic if bool(d["italic"]) else face
		var size := int(d["size"])
		var at := Vector2(0.0, float(d["y"]))
		for h: Variant in HALO:
			draw_string_outline(f, at, String(d["text"]), HORIZONTAL_ALIGNMENT_CENTER, vp.x, size,
				maxi(int(size * (h as Vector2).x), 1), Color(shade, (h as Vector2).y * alpha))
		draw_string(f, at, String(d["text"]), HORIZONTAL_ALIGNMENT_CENTER, vp.x, size, Color(ink, alpha))

## The card through [constant STRAIGHT] while the fisheye is on, a viewport [param vp] across; no material while it is off.
func _straighten(vp: Vector2) -> void:
	if fisheye <= 0.0:
		material = null
		return
	if _straight == null:
		_straight = ShaderMaterial.new()
		_straight.shader = load(STRAIGHT)
	_straight.set_shader_parameter("u_size", vp)
	_straight.set_shader_parameter("u_fisheye", fisheye)
	material = _straight


## A band of [param shade] across [param r], clear at its top and bottom edges and [constant BAND]
## at its middle - a raised cosine, drawn as strips whose corners carry it, so it has no steps.
func _band(r: Rect2, shade: Color) -> void:
	var n := 12
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var a0 := Color(shade, BAND * alpha * (0.5 - 0.5 * cos(TAU * u0)))
		var a1 := Color(shade, BAND * alpha * (0.5 - 0.5 * cos(TAU * u1)))
		var y0 := r.position.y + r.size.y * u0
		var y1 := r.position.y + r.size.y * u1
		draw_polygon(PackedVector2Array([Vector2(r.position.x, y0), Vector2(r.end.x, y0), Vector2(r.end.x, y1),
			Vector2(r.position.x, y1)]),
			PackedColorArray([a0, a0, a1, a1]))


## The shade round the title: the ink's own hue taken nearly to black or white, whichever stands
## further from it - dark round a light name, light round a dark one - so the letters always have an
## edge to read against, whatever the table behind them is.
static func shade(ink: Color) -> Color:
	var to := Color.WHITE if Colors.contrast(Color.WHITE, ink) > Colors.contrast(Color.BLACK, ink) else Color.BLACK
	return ink.lerp(to, SHADE)


## The title screen's type for a [param frame] (pixels): the show's [param name] in [param face] -
## on one line as large as fits ([constant SIZE], [constant WIDTH]), or on two where one
## would set it under [constant TWO_LINES] of that and two set it larger - and [param under]
## (the byline) beneath it in [param italic]. `{lines: [{text, italic, size, y}], box: Rect2}`: `y` is
## a line's baseline, every line centered across the frame; `box` runs from the top of the name's
## capitals to the foot of the last line.
static func layout(face: Font, italic: Font, name: String, under: String, frame: Vector2) -> Dictionary:
	var cap := maxi(int(frame.y * SIZE), 8)
	var room := frame.x * WIDTH
	var rows := PackedStringArray([name.strip_edges()])
	var size := fit_rows(face, rows, cap, room)
	var words := name.strip_edges().split(" ", false)
	if size < cap * TWO_LINES and words.size() >= 2:
		# the break whose longer half is the shortest
		var best := PackedStringArray()
		var widest := INF
		for i in range(1, words.size()):
			var pair := PackedStringArray([" ".join(words.slice(0, i)), " ".join(words.slice(i))])
			var w := maxf(face.get_string_size(pair[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x,
				face.get_string_size(pair[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)
			if w < widest:
				widest = w
				best = pair
		var two := fit_rows(face, best, cap, room)
		if two > size:
			rows = best
			size = two
	var lines: Array = []
	var pitch := size * PITCH
	for i in rows.size():
		lines.append({"text": rows[i], "italic": false, "size": size, "y": pitch * i})
	var top := -size * CAP
	var bottom := pitch * (rows.size() - 1) + size * 0.05
	var u := under.strip_edges()
	if not u.is_empty() and italic != null:
		var us := fit_rows(italic, PackedStringArray([u]), maxi(int(size * BYLINE), 8), frame.x * 0.8)
		var uy := pitch * (rows.size() - 1) + size * 0.32 + us * 0.8
		lines.append({"text": u, "italic": true, "size": us, "y": uy})
		bottom = uy + us * 0.25
	var shift := frame.y * MIDDLE - (top + bottom) * 0.5
	for l: Variant in lines:
		(l as Dictionary)["y"] = float((l as Dictionary)["y"]) + shift
	return {"lines": lines, "box": Rect2(0.0, top + shift, frame.x, bottom - top)}


## The largest size up to [param cap] at which every one of [param rows] fits [param room] pixels
## across in [param font].
static func fit_rows(font: Font, rows: PackedStringArray, cap: int, room: float) -> int:
	var w := 0.0
	for r in rows:
		w = maxf(w, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x)
	var s := mini(cap, int(100.0 * room / maxf(w, 1.0)))
	# a face's widths are not quite proportional to its size: step down to where it truly fits
	while s > 8:
		var widest := 0.0
		for r in rows:
			widest = maxf(widest, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x)
		if widest <= room:
			break
		s -= 1
	return maxi(s, 8)


## The color a set's name is printed in over it, as set [param spec] says (its `title`'s `color`), [constant INK] where it says
## none.
static func ink_of(spec: Dictionary) -> Color:
	var title: Dictionary = spec.get("title", {}) if spec.get("title") is Dictionary else {}
	return Colors.color(String(title.get("color", "")) if title.get("color") is String else "", Colors.color(INK))


## How far [param ink] stands out from [param frame] behind the name's lines in [param lay] (set in
## [param face]): the WCAG contrast against the mean color of the left, middle and right third of
## each line's capitals - the lowest of them.
static func contrast_on(frame: Image, ink: Color, lay: Dictionary, face: Font) -> float:
	var worst := INF
	for d: Dictionary in lay.get("lines", []):
		if bool(d["italic"]):
			continue
		var size := int(d["size"])
		var w := face.get_string_size(String(d["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		var top := float(d["y"]) - size * CAP
		for third in 3:
			var x0 := (frame.get_width() - w) * 0.5 + w * third / 3.0
			var r := Rect2i(Vector2i(roundi(x0), roundi(top)), Vector2i(roundi(w / 3.0), roundi(size * CAP)))
			r = r.intersection(Rect2i(Vector2i.ZERO, frame.get_size()))
			if r.size.x <= 0 or r.size.y <= 0:
				continue
			worst = minf(worst, Colors.contrast(ink, _mean(frame, r)))
	return worst if worst < INF else 0.0


## The mean color of [param img] over [param r], read every few pixels.
static func _mean(img: Image, r: Rect2i) -> Color:
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for y in range(r.position.y, r.end.y, 3):
		for x in range(r.position.x, r.end.x, 3):
			sum += img.get_pixel(x, y)
			n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n) if n > 0 else Color.BLACK
