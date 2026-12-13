extends RefCounted
class_name FoilPrint

## FoilPrint - a printed face with foil in it (`shaders/foil_print.gdshader`): the brightest, most colorful parts of its picture, by the
## picture's own luminance and never a fixed threshold ([method keyed]), and its frame's accent ([method accented]) catch the light as it
## tilts, breathe (`pulse`) and are swept now and then by a glint (`glint`, -1 for none); `foil` is how much it was printed with, `lift` how
## much light of its own it has.
##
## Colors are written linear, as the face's texture is sampled: in sRGB a line's own color misses it and the half-blended texels of its
## edge hit it, leaving a stair-stepped fringe, and a pale stock blazes in a shaped window's corners.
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
	m.set_shader_parameter("window", Vector4(picture.position.x / px.x, picture.position.y / px.y, picture.end.x / px.x, picture.end.y / px.y))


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


static func _linear(color: Color) -> Vector3:
	var c := color.srgb_to_linear()
	return Vector3(c.r, c.g, c.b)
