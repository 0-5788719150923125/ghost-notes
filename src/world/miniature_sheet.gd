extends MeshInstance3D
class_name MiniatureSheet

## MiniatureSheet - what makes a picture a tilt-shift photograph of a model (`shaders/table_tilt.gdshader`): a sheet in front of
## the lens, sharp in a band across where the camera looks and soft over and under it, as narrow as the shot's `mini` says; hidden
## at none.
##
## A profile laid over every camera ([CameraProfile]) stands in its place.
##
## `focus` keeps the shot's own point ([method focus_of]). Test: tests/world/filmed_top_unit.gd.

const SHADER := preload("res://shaders/table_tilt.gdshader")
## Less of a miniature than this is none.
const LEAST := 0.02

var _band := Vector2.ONE
var _far := 0.1
## How far in front of the lens it hangs (m): set before [method before] where the eye goes low, so what stands near it stays
## behind it.
var far: float:
	get:
		return _far
	set(v):
		_far = maxf(v, 0.0005)
var _mat := ShaderMaterial.new()


## A sheet [param distance] meters in front of the lens whose band in focus, either side of where the camera looks, is [param
## band] of the frame's height: at none of it and at the most.
func _init(band: Vector2, distance: float) -> void:
	_band = band
	_far = distance
	mesh = QuadMesh.new()
	_mat.shader = SHADER
	_mat.render_priority = 50
	material_override = _mat
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Laid before [param s] in a frame [param aspect] wide for its height.
func before(s: EyeShot, aspect: float) -> void:
	var m := clampf(s.mini, 0.0, 1.0)
	visible = m > LEAST and not CameraProfile.on()
	if not visible:
		return
	var frame := Cameras.lens(s.fov, aspect) * 2.0 * _far * 1.05
	(mesh as QuadMesh).size = Vector2(frame.x * 1.3, frame.y)
	transform = s.transform() * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -_far))
	_mat.set_shader_parameter("focus", focus_of(s, aspect))
	_mat.set_shader_parameter("band", lerpf(_band.x, _band.y, m))
	_mat.set_shader_parameter("strength", m)


## How far up the frame what [param s] looks at is (0 its bottom, 1 its top).
static func focus_of(s: EyeShot, aspect: float) -> float:
	var v := s.transform().affine_inverse() * s.at
	return clampf(0.5 + 0.5 * (v.y / maxf(-v.z, 0.001)) / Cameras.lens(s.fov, aspect).y, 0.1, 0.9)
