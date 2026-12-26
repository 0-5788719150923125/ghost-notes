extends Node2D
class_name IntroBlur

## IntroBlur - a picture thrown out of focus: the whole stage read back through a wide Gaussian ([constant SHADER]), drawn over
## what is under it in the stage, and not drawn at all while it is off. The intro's under the show's name ([ShowOpening]: the card
## table's and the desk's) and the picture coming into focus as it fades up ([Director]).

## The blur: each pixel read from the screen's mips at the level whose blur matches.
const SHADER := preload("res://shaders/table_intro.gdshader")

## Never drawn in this process, whatever is asked: a picture taken of a show is of its world, sharp ([StillTaker]).
static var never := false

var _mat := ShaderMaterial.new()
var _sigma := -1.0

func _init(shader: Shader = SHADER) -> void:
	_mat.shader = shader
	material = _mat
	visible = false

## The blur's sigma, as a share of the frame's height; 0 takes it off.
func set_sigma(sigma: float) -> void:
	if sigma == _sigma:
		return
	_sigma = sigma
	_mat.set_shader_parameter("sigma", sigma)
	visible = sigma > 0.0 and not never

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color.WHITE)
