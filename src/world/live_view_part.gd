extends FormatPart
class_name LiveViewPart

## LiveViewPart - the world seen live by a second camera, for a screen that shows it (next/formats_as_data.md): a viewport of its
## own onto the format's world, its camera where the Camera card's Cameras stand the entry `camera` (a change there seen on its
## next frame) looking at `aim`, drawn only on a frame a part asks for it ([method live_view], through [method Format.asked]) and
## still otherwise. Named last in a definition: it is drawn or stilled once every other part has posed.
##
## Test: tests/legacy/bespoke/dispatch_check.gd (a screen and the tablet showing the desk live).

const FIELDS := {
	"camera": {"label": "Camera", "type": "ref", "to": "cameras", "default": "behind",
		"blurb": "The Camera card's entry its camera stands where ([constant Cameras.REGISTRY])."},
	"aim": {"label": "Aim", "type": "vec3", "default": [-0.05, 0.86, -0.15],
		"blurb": "Where it looks (meters, in the set's frame)."},
	"size": {"label": "Size", "type": "pair", "default": [480, 360],
		"blurb": "Its picture's size (pixels)."},
}

var _vp: SubViewport = null
var _cam: Camera3D = null
var _asked := false                 # whether a part has shown it this frame


## Its viewport stood in the set the generator made (its `desk_root`, else the set's root), onto the format's world.
func stood(on: Dictionary) -> void:
	var under: Variant = (on.get("generated", {}) as Dictionary).get("desk_root", on.get("root"))
	if not (under is Node3D) or format.world_root == null:
		return
	var size := vec2("size")
	_vp = SubViewport.new()
	_vp.size = Vector2i(int(size.x), int(size.y))
	_vp.own_world_3d = false
	_vp.world_3d = format.world_root.get_world_3d()
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cam = Camera3D.new()
	_cam.environment = format.world_env
	_vp.add_child(_cam)
	(under as Node3D).add_child(_vp)
	_place()


## The world seen live, for a screen showing it this frame: asked, it is drawn.
func live_view() -> Texture2D:
	_asked = true
	return live_texture()


## Its picture as it stands (null before the set stands), drawn or not.
func live_texture() -> Texture2D:
	return _vp.get_texture() if _vp != null else null


## Drawn this frame where a part asked for it, else still.
func pose(_t: float) -> void:
	if _vp == null:
		return
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _asked else SubViewport.UPDATE_DISABLED
	if _asked:
		_place()
	_asked = false


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_camera_key = String(setting("camera"))
	_aim = vec3("aim")


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _camera_key := ""
var _aim := Vector3.ZERO
var _in_force := Cameras.InForce.new()  # its camera's entry, as a frame asks it


func _place() -> void:
	if _cam == null:
		return
	if not _settings_taken:
		_take_settings()
	var e := _in_force.entry(format.feed.cameras if format.feed != null else [], format.key, _camera_key)
	_cam.fov = Cameras.value(e, "lens")
	var eye := Vector3(Cameras.value(e, "side"), Cameras.value(e, "height"), Cameras.value(e, "back")) * 0.01
	_cam.look_at_from_position(eye, _aim, Vector3.UP)
