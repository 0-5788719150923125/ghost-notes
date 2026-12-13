extends RefCounted
class_name RolledPrint

## RolledPrint - a print lying on a page, held at one edge and rolled back from the other, as a photo is peeked under: drawn flat
## on the page in strips. What holds it stays flat; past that it wraps round a roller through an angle that grows to a half turn
## and runs on straight from where it leaves it, so its length is kept, and all the way up it lies back past the edge that holds
## it with a rounded loop. Each strip is lit by how far it faces from the page and shows the back once past upright; the shadow is
## the lamp's, thrown further the higher the print is. The roller, the lamp and the paper are a row ([constant SCHEMA]).
##
## Test: tests/render/rolled_print_unit.gd, tests/format/notebook_check.gd.

const SCHEMA := {"type": "record", "fields": {
	"radius": {"type": "number", "min": 0.5, "max": 2000.0, "default": 50.0,
		"blurb": "The roller it is turned over (px): wide enough to read as a curl, not so wide that it lies back over what is beside it."},
	"lamp": {"type": "list", "of": {"type": "number", "min": -10.0, "max": 10.0}, "default": [0.32, 0.42],
		"blurb": "Which way its shadow is thrown, per pixel of height over the page."},
	"lies": {"type": "list", "of": {"type": "number", "min": -1000.0, "max": 1000.0}, "default": [5.0, 7.0],
		"blurb": "Where it throws it lying flat (px)."},
	"paper": {"type": "color", "default": "#f7f6f2", "blurb": "Its paper: the border, and its back."},
	"shade": {"type": "number", "min": 0.0, "max": 1.0, "default": 0.07, "blurb": "How dark its shadow is."}}}
## The strips it is drawn in.
const STRIPS := 40

## A print's edges as it is held: the middle of the held edge, the way from it to the free one, half its width across that, and
## how long it is from one to the other - in its own frame, its middle at 0.
class Held extends RefCounted:
	var from := Vector2.ZERO
	var along := Vector2.DOWN
	var side := Vector2.ZERO
	var long := 0.0

	## One [param size] big held at its [param edge]: "top", "left" or "right".
	func _init(size: Vector2, edge: String) -> void:
		var across := size.x
		long = size.y
		match edge:
			"left", "right":
				along = Vector2(1.0 if edge == "left" else -1.0, 0.0)
				long = size.x
				across = size.y
		from = -along * long * 0.5
		side = Vector2(-along.y, along.x) * across * 0.5


## A print rolled back, along it from where the roll begins: how far on the page each step of it is, how high over the page, and
## how far it has turned (radians).
class Lay extends RefCounted:
	var on := PackedFloat32Array()
	var high := PackedFloat32Array()
	var turned := PackedFloat32Array()


var radius := 50.0
var lamp := Vector2.ZERO
var lies := Vector2.ZERO
var paper := Color.WHITE
var _shade := 0.07


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	radius = float(r["radius"])
	lamp = Vector2(float(r["lamp"][0]), float(r["lamp"][1]))
	lies = Vector2(float(r["lies"][0]), float(r["lies"][1]))
	paper = Color.html(String(r["paper"]))
	_shade = float(r["shade"])


## [param long] px of print rolled back by [param lift] (0 flat, 1 all the way over).
func rolled(long: float, lift: float) -> Lay:
	var out := Lay.new()
	var theta := clampf(lift, 0.0, 1.0) * PI
	var r := minf(radius, long / PI)
	for i in STRIPS + 1:
		var s := long * float(i) / float(STRIPS)
		var bent := minf(s / r, theta)
		var rest := maxf(s - bent * r, 0.0)
		out.on.append(r * sin(bent) + rest * cos(theta))
		out.high.append(r * (1.0 - cos(bent)) + rest * sin(theta))
		out.turned.append(bent)
	return out


## The outline of its shadow, in the print's frame turned by [param angle] on the page, the roll beginning at [param fold] and the
## whole grown by [param grow] px. Every point that faces the page throws its shadow along the lamp's way, further the higher it
## is, and the shadow is the outline of them all: from the held edge up the rising curl to where the print turns upright.
##
## ALWAYS ONE THE ENGINE CAN FILL: where the lamp shines back along the curl (a print held on the side the light comes from) the
## rising edge folds back over itself and `draw_colored_polygon` refuses the self-crossing outline, so it is its convex hull,
## which that shadow covers anyway.
func shadow(held: Held, fold: Vector2, roll: Lay, angle: float, grow: float) -> PackedVector2Array:
	var outline := _fillable(outline_of(held, fold, roll, angle))
	if grow <= 0.0:
		return outline
	var middle := Vector2.ZERO
	for q in outline:
		middle += q
	middle /= float(outline.size())
	var grown := PackedVector2Array()
	for q in outline:
		grown.append(q + (q - middle).normalized() * grow)
	return _fillable(grown)


## ...as the lamp throws it, whether or not it can be filled.
func outline_of(held: Held, fold: Vector2, roll: Lay, angle: float) -> PackedVector2Array:
	var light := lamp.rotated(-angle)
	var base := lies.rotated(-angle)
	var upper := PackedVector2Array([held.from + held.side + base, fold + held.side + base])
	var lower := PackedVector2Array([held.from - held.side + base, fold - held.side + base])
	for i in range(1, roll.on.size()):
		if roll.turned[i] > PI * 0.5 + 0.01:
			break
		var at := fold + held.along * roll.on[i] + base + light * roll.high[i]
		upper.append(at + held.side)
		lower.append(at - held.side)
	lower.reverse()
	return upper + lower


## [param poly] if the engine can triangulate it, else its convex hull (open, as a fill wants).
static func _fillable(poly: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.triangulate_polygon(poly).is_empty():
		return poly
	var hull := Geometry2D.convex_hull(poly)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull


## [param tex], the whole print ([method print_of]), drawn on [param ci] with its middle at [param at] turned by [param angle],
## [param size] big, held at its [param edge] as far in as [param pin] px and lifted by [param lift] (0 to 1).
func draw(ci: CanvasItem, tex: Texture2D, at: Vector2, size: Vector2, angle: float, edge: String, pin: float,
	lift: float) -> void:
	var held := Held.new(size, edge)
	var flat := clampf(pin / held.long, 0.0, 0.5)
	var rest := (1.0 - flat) * held.long
	var fold := held.from + held.along * flat * held.long
	var roll := rolled(rest, lift)
	ci.draw_set_transform(at, angle, Vector2.ONE)
	var fade := 1.0 - 0.45 * sin(lift * PI * 0.5)
	for grow: float in [4.0, 0.0]:
		ci.draw_colored_polygon(shadow(held, fold, roll, angle, grow), Color(0, 0, 0, _shade * fade))
	_strip(ci, tex, held, size, held.from, fold, 0.0, flat * held.long, 1.0)
	# strip by strip in order along the print: what comes later lies over what came before
	for i in STRIPS:
		var from := fold + held.along * roll.on[i]
		var to := fold + held.along * roll.on[i + 1]
		if from.distance_to(to) < 0.4:
			continue                 # edge-on at the top of the roll
		var turned := 0.5 * (roll.turned[i] + roll.turned[i + 1])
		var faces := cos(turned)
		if faces >= 0.0 and tex != null:
			_strip(ci, tex, held, size, from, to, flat * held.long + rest * float(i) / float(STRIPS),
				flat * held.long + rest * float(i + 1) / float(STRIPS), 0.62 + 0.38 * faces)
		else:
			# its back: plain paper, lit less the more it faces away from the lamp
			ci.draw_colored_polygon(PackedVector2Array([from + held.side, from - held.side, to - held.side, to + held.side]),
				paper.darkened(0.03 + 0.16 * (1.0 + faces) * 0.5 + 0.1 * sin(turned)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## What of the print is between [param t0] and [param t1] px from its held edge, drawn from [param from] to [param to] and lit by
## [param shade].
func _strip(ci: CanvasItem, tex: Texture2D, held: Held, size: Vector2, from: Vector2, to: Vector2, t0: float, t1: float,
		shade: float) -> void:
	var quad := PackedVector2Array([from + held.side, from - held.side, to - held.side, to + held.side])
	if tex == null:
		ci.draw_colored_polygon(quad, paper.darkened(1.0 - shade))
		return
	var a := held.from + held.along * t0
	var b := held.from + held.along * t1
	var uv := PackedVector2Array()
	for p: Vector2 in [a + held.side, a - held.side, b - held.side, b + held.side]:
		uv.append((p + size * 0.5) / size)
	var lit := Color(shade, shade, shade)
	ci.draw_polygon(quad, PackedColorArray([lit, lit, lit, lit]), uv, tex)


## How big the picture is in a print [param size] big with a border [param border] px wide.
static func inside(size: Vector2i, border: int) -> Vector2i:
	return (size - Vector2i.ONE * border * 2).max(Vector2i.ONE)


## The whole print as one picture, [param size] big: what is in [param part] of [param picture] filling it inside a border [param
## border] px wide, [param blank] where there is no picture yet.
func print_of(picture: Texture2D, part: Rect2, size: Vector2i, border: int, blank: Color) -> Image:
	var out := Image.create(maxi(size.x, 8), maxi(size.y, 8), false, Image.FORMAT_RGBA8)
	out.fill(paper)
	var into := inside(out.get_size(), border)
	if picture == null:
		out.fill_rect(Rect2i(Vector2i(border, border), into), blank)
	else:
		var pic := picture.get_image().duplicate() as Image
		pic.clear_mipmaps()
		pic.convert(Image.FORMAT_RGBA8)
		pic = pic.get_region(Rect2i(part))
		pic.resize(into.x, into.y, Image.INTERPOLATE_BILINEAR)
		out.blit_rect(pic, Rect2i(Vector2i.ZERO, into), Vector2i(border, border))
	out.generate_mipmaps()
	return out
