extends RefCounted
class_name FoilPrint

## FoilPrint - a printed face with foil in it (`shaders/foil_print.gdshader`): the brightest, most colorful parts of its picture,
## by the picture's own luminance and never a fixed threshold ([method keyed]), and its frame's accent ([method accented]) catch
## the light as it tilts, breathe (`pulse`) and are swept now and then by a glint (`glint`, -1 for none); `foil` is how much it
## was printed with, `lift` how much light of its own it has.
##
## Colors are written linear, as the face's texture is sampled: in sRGB a line's own color misses it and the half-blended texels
## of its edge hit it, leaving a stair-stepped fringe, and a pale stock blazes in a shaped window's corners.
##
## Test: tests/render/foil_print_unit.gd.

const SHADER := preload("res://shaders/foil_print.gdshader")


## A face drawn in [param tex], all of it its picture until it is told otherwise ([method windowed]).
static func material(tex: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	m.set_shader_parameter("tex", tex)
	return m


## Foil is keyed inside [param picture] of a face [param px] big (pixels); outside it only the frame's accent is.
static func windowed(m: ShaderMaterial, picture: Rect2, px: Vector2) -> void:
	m.set_shader_parameter("window",
		Vector4(picture.position.x / px.x, picture.position.y / px.y, picture.end.x / px.x, picture.end.y / px.y))


## Where picture [param img]'s foil begins and is full, for [method keyed]: high in its own luminance, so a dark painting's stars
## glow and a pale one's highlights do - in linear light, as the face's shader samples it. It reads many pixels: a worker's.
static func key_of(img: Image) -> Vector2:
	var small := img.duplicate() as Image
	small.resize(48, 72, Image.INTERPOLATE_BILINEAR)
	var lums := PackedFloat32Array()
	for y in small.get_height():
		for x in small.get_width():
			lums.append(small.get_pixel(x, y).get_luminance())
	lums.sort()
	var lo := Color(lums[int(lums.size() * 0.9)], 0, 0).srgb_to_linear().r
	var hi := Color(lums[int(lums.size() * 0.985)], 0, 0).srgb_to_linear().r
	return Vector2(lo, maxf(hi, lo + 0.03))


## The luminances foil comes in between (`x` none, `y` whole), the picture's own.
static func keyed(m: ShaderMaterial, key: Vector2) -> void:
	m.set_shader_parameter("lo", key.x)
	m.set_shader_parameter("hi", key.y)


## What it is printed on: never foil.
static func stocked(m: ShaderMaterial, color: Color) -> void:
	m.set_shader_parameter("stock", _linear(color))


## The color of its frame's foil.
static func accented(m: ShaderMaterial, color: Color) -> void:
	m.set_shader_parameter("accent", _linear(color))


## It breathes, a breath [param every] seconds long, at [param t]; [param off]: where in its breath it is (radians).
static func breathes(m: ShaderMaterial, t: float, every: float, off := 0.0) -> void:
	m.set_shader_parameter("pulse", 0.5 + 0.5 * sin(t * TAU / every + off))


## A glint crosses it every [param every] seconds and takes [param secs], [param since] seconds after the first began.
static func glints(m: ShaderMaterial, since: float, every: float, secs: float) -> void:
	var at := fmod(maxf(since, 0.0), every)
	m.set_shader_parameter("glint", -1.0 if at > secs else lerpf(-0.25, 1.25, at / secs))


static func _linear(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	return Vector3(c.r, c.g, c.b)
