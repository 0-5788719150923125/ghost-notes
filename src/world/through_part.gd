extends FormatPart
class_name ThroughPart

## ThroughPart - the world seen through the back of a ribbon ([Ribbon]; answered as `world_through` by [DistributedPart], the
## file's `through`): stood in a stage of its own under its own sky and its own sun, and seen each frame by an eye that stands in
## it ([WindowEye]): held at one place, in a street, turning as the show's camera turns. Its picture is laid behind the bars of
## the ribbon's outer face where that is on the screen (ribbon_back.gdshader, the node named `Back`), so the back of the band is
## a window and what is past it goes on past its edges. That world may lie on a ribbon of its own, seen climbing away from inside.
##
## WHILE ONE SHOT DISSOLVES INTO ANOTHER each has its own view of it (`eye_looks`), the second drawn only then; the grate knows
## which eye is looking by where it is.
##
## It comes after the part that moves the camera in its format's list, and its stage under the show's, which draws it first: one
## frame is one eye's. With no such world there is no stage, and the grate is dark behind.
##
## Test: tests/world/ribbon_check.gd.

const FIELDS := {
	"scale": {"label": "Scale", "type": "share", "min": 0.25, "max": 1.0, "default": 0.8,
		"blurb": "How finely the world seen through is drawn, a share of the stage's size."},
}
## How far its eye sees at the least, how near (m: it stands in a street a few centimeters wide), and how far off its sun's
## shadows are drawn (m).
const FAR := 120.0
const NEAR := 0.004
const SHADOWS := 9.0

var _asks := Callable()
var _looks: WindowEye.Looks = null      # how the show's eye turns
var _eye: WindowEye = null
var _stage: SubViewport = null
var _cam: Camera3D = null
## The view of the shot a dissolve still shows.
var _away: SubViewport = null
var _away_cam: Camera3D = null
var _windows: Array[ShaderMaterial] = []      # the backs it is seen through
var _light: DirectionalLight3D = null
var _env := Environment.new()
var _sky_mat := ShaderMaterial.new()
var _quad: MeshInstance3D = null
var _st: SubViewport = null
var _of := {}                     # the world that stands in it
var _state: ShowState = null
var _scale := 0.8
var _seed := 0


func took_parts() -> void:
	var who: Object = format.answerer("world_through")
	_asks = Callable(who, "world_through") if who != null else Callable()
	var flies: Object = format.answerer("eye_looks")
	_looks = Callable(flies, "eye_looks").call() as WindowEye.Looks if flies != null else null


func settings_changed() -> void:
	_scale = float(setting("scale"))


func mount(st: SubViewport) -> void:
	settings_changed()
	_st = st


func took_document(doc: Dictionary, _changed: PackedStringArray) -> void:
	_seed = int(EpisodePlan.handed(doc, "table").get("seed", _seed))


func after_advance(_delta: float) -> void:
	var world: Dictionary = _asks.call() if _asks.is_valid() else {}
	if _changed(world):
		_stand(world)
	if _stage == null or format.world_camera == null:
		return
	var t := format.feed.show_time() if format.feed != null else 0.0
	var length := format.feed.show_length() if format.feed != null else 0.0
	if _state != null:
		_state.tick(t, clampf(t / length, 0.0, 1.0) if length > 0.0 else 0.0)
	_sky_mat.set_shader_parameter("clock", t)
	var size := Vector2i((Vector2(_st.size) * _scale).round())
	if _stage.size != size:
		_stage.size = size
	var keep := format.world_camera.keep_aspect
	_seen_by(_cam, t, length, _looks.turned if _looks != null else Vector2.ZERO, keep)
	var other := _looks != null and _looks.away != null
	if other != (_away.render_target_update_mode == SubViewport.UPDATE_ALWAYS):
		_away.render_target_update_mode = SubViewport.UPDATE_ALWAYS if other else SubViewport.UPDATE_DISABLED
		for w in _windows:
			w.set_shader_parameter("away", other)
	if not other:
		return
	if _away.size != size:
		_away.size = size
	_seen_by(_away_cam, t, length, _looks.away_turned, keep)
	for w in _windows:
		w.set_shader_parameter("away_eye", _looks.away.global_position)


## [param cam] put where the eye stands at show time [param t] of [param length], turned by [param turned].
func _seen_by(cam: Camera3D, t: float, length: float, turned: Vector2, keep: Camera3D.KeepAspect) -> void:
	cam.global_transform = _eye.seen(t, length, turned)
	cam.keep_aspect = keep
	cam.fov = _eye.fov


## Whether another world than the one that stands is [param world].
func _changed(world: Dictionary) -> bool:
	return not is_same(world, _of)


## World [param world] ([method DistributedPart.built]'s) stood in the stage in place of what stood there; {} none.
func _stand(world: Dictionary) -> void:
	_clear()
	_of = world
	if world.is_empty() or _st == null or not is_instance_valid(world.get("root")):
		return
	_eye = world["eye"] as WindowEye
	_stage = _view("Through")
	_stage.own_world_3d = true
	var sky := SkyLook.of(world.get("sky", {}) if not (world.get("sky", {}) as Dictionary).is_empty() else SkyField.sanitize({}))
	sky.dress(_env)
	_env.background_mode = Environment.BG_COLOR
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_light = DirectionalLight3D.new()
	_light.shadow_enabled = true
	_light.directional_shadow_max_distance = SHADOWS
	_stage.add_child(_light)
	_quad = SkyLook.quad(_sky_mat)
	_stage.add_child(_quad)
	_stage.add_child(world["root"])
	_cam = _camera(_stage, float(world.get("reach", 0.0)))
	_st.add_child(_stage)
	_away = _view("ThroughAway")
	_away.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_away.world_3d = _stage.find_world_3d()
	_away_cam = _camera(_away, float(world.get("reach", 0.0)))
	_st.add_child(_away)
	sky.shine_on(_light)
	sky.draw(_sky_mat, hash([_seed, "through"]))
	_state = world.get("state") as ShowState
	if format.world_root != null:
		for n in format.world_root.find_children("Back", "MeshInstance3D", true, false):
			var mat := (n as MeshInstance3D).material_override as ShaderMaterial
			if mat != null:
				mat.set_shader_parameter("through", _stage.get_texture())
				mat.set_shader_parameter("through_away", _away.get_texture())
				mat.set_shader_parameter("seen", true)
				_windows.append(mat)


## A view of the other world, as large as the stage: handed on as light, not as a picture, since the show's own stage grades it.
func _view(named: String) -> SubViewport:
	var v := SubViewport.new()
	v.name = named
	v.msaa_3d = Viewport.MSAA_2X
	v.use_hdr_2d = true
	v.positional_shadow_atlas_size = 0
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	v.size = _st.size
	return v


## The camera of view [param v] in a world that reaches [param reach] (m).
func _camera(v: SubViewport, reach: float) -> Camera3D:
	var cam := Camera3D.new()
	cam.environment = _env
	cam.near = NEAR
	cam.far = maxf(FAR, reach * 1.5)
	v.add_child(cam)
	cam.current = true
	return cam


func _clear() -> void:
	for v: SubViewport in [_away, _stage]:
		if v != null and is_instance_valid(v):
			v.queue_free()
	_stage = null
	_cam = null
	_away = null
	_away_cam = null
	_eye = null
	_windows.clear()
	_light = null
	_quad = null
	_state = null
	_of = {}


func release() -> void:
	_clear()
