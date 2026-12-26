extends MeshInstance3D
class_name InkSheet

## InkSheet - a 3D world drawn in ink ([WorldLook]): contours round what stands, finer lines at its creases and hatching in its
## shade, on one sheet over the frame that reads the depth behind it (ink.gdshader; ink_hatched.gdshader where there is hatching,
## which is lit and costs its shadows' reading). It is drawn over what is solid and a miniature's sheet ([MiniatureSheet], whose
## picture is taken before anything transparent) and under the fog in layers, the clouds and what glows in them, which veil it as
## they veil the things it is drawn on. A sun hung in the world is left bare, and so is a thing that shows another world's picture
## (marked by its stencil, 1: ribbon_back.gdshader), which is inked as it is made. The world's own haze thins it with distance.
##
## Test: tests/render/world_look_check.gd, tests/render/ink_hand_over_check.gd.

const LINES := preload("res://shaders/ink.gdshader")
const HATCHED := preload("res://shaders/ink_hatched.gdshader")
## After a miniature's sheet (50), before the fog in layers ([constant FogLayers.PRIORITY], 60).
const PRIORITY := 55

var _env: Environment = null
var _mat: ShaderMaterial = null
var _haze := Vector4(-1.0, 0.0, 0.0, 0.0)
var _suns := PackedVector4Array()


func _init(env: Environment = null) -> void:
	name = "Ink"
	_env = env
	WorldLook.cover(self)


## The look [param look] ([method WorldLook.sanitize]) taken up.
func take(look: Dictionary) -> void:
	var contours := float(look["contours"])
	var hatching := float(look["hatching"])
	visible = contours > 0.0 or hatching > 0.0
	if not visible:
		_mat = null
		material_override = null
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.render_priority = PRIORITY
		_haze.x = -1.0
		_suns = PackedVector4Array()
	var by := HATCHED if hatching > 0.0 else LINES
	if _mat.shader != by:
		_mat.shader = by
	material_override = _mat
	_mat.set_shader_parameter("contours", contours)
	_mat.set_shader_parameter("hatching", hatching)
	_mat.set_shader_parameter("ink", Color.html(String(look["ink"])))


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_before_drawn)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_before_drawn)


## The world's haze and its suns as they are in the frame about to be drawn.
func _before_drawn() -> void:
	if not visible or _env == null:
		return
	var place := PackedVector4Array()
	LensFlare.hung_in(self, place)
	if place != _suns:
		_suns = place.duplicate()
		_mat.set_shader_parameter("suns", place.size())
		place.resize(LensFlare.MOST)
		_mat.set_shader_parameter("sun_at", place)
	var haze := haze_of(_env)
	if haze != _haze:
		_haze = haze
		_mat.set_shader_parameter("haze", haze)


## How [param env]'s fog hides what is far: where it begins and ends (m), its curve and the most it hides. A fog by density is
## read as one that has hidden nearly all where it has in truth.
static func haze_of(env: Environment) -> Vector4:
	if not env.fog_enabled:
		return Vector4(0.0, 1e6, 1.0, 0.0)
	if env.fog_mode == Environment.FOG_MODE_DEPTH:
		return Vector4(env.fog_depth_begin, maxf(env.fog_depth_end, env.fog_depth_begin + 0.001), env.fog_depth_curve,
			clampf(env.fog_density, 0.0, 1.0))
	return Vector4(0.0, 3.0 / maxf(env.fog_density, 1e-5), 0.8, 1.0)
