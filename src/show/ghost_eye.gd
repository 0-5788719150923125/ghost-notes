extends Node
class_name GhostEye

## GhostEye - what the show's camera would see past a portrait frame's sides, for [GhostSides]: a small wide view of the stage's
## world from the stage's own camera, unshaded and with no sky, drawn [constant EVERY_S] apart and read off the card with nothing
## waiting ([PictureReader]), handed on as its brightness alone.
##
##   var eye := GhostEye.new(func(image: Image) -> void: ..., is_portrait)   # an L8 image, [constant SIZE] wide
##   eye.every = 0.0                                   # an export's: every frame
##   add_child(eye)                                    # draws only while is_portrait.call() is true
##
## The same vertical angle as the stage's camera: the frame's picture is the middle of what it draws.
##
## Test: tests/show/ghost_sides_check.gd.

## The view's size (pixels), 16:9: live and in an export alike, since the ghost's lines are as wide as its pixels.
const SIZE := Vector2i(384, 216)
## Seconds between two views, live.
const EVERY_S := 0.1

## The seconds between two views, set before it is added.
var every := EVERY_S

var _done: Callable
var _wanted: Callable
var _view: SubViewport = null
var _eye: Camera3D = null
var _reader: PictureReader = null
var _in := 0.0
var _due := false        # copied this frame, read once it is drawn


func _init(done: Callable, wanted: Callable) -> void:
	_done = done
	_wanted = wanted


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = SIZE
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_view.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	_view.positional_shadow_atlas_size = 0
	_view.msaa_3d = Viewport.MSAA_DISABLED
	_view.use_taa = false
	_view.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	_eye = Camera3D.new()
	_eye.keep_aspect = Camera3D.KEEP_HEIGHT
	var plain := Environment.new()
	plain.background_mode = Environment.BG_COLOR
	plain.background_color = Color.BLACK
	_eye.environment = plain
	_view.add_child(_eye)
	add_child(_view)
	_reader = PictureReader.new(_view, _read)
	RenderingServer.frame_pre_draw.connect(_copy)
	RenderingServer.frame_post_draw.connect(_ask)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_copy):
		RenderingServer.frame_pre_draw.disconnect(_copy)
		RenderingServer.frame_post_draw.disconnect(_ask)


func _process(delta: float) -> void:
	_in -= delta


# The stage's camera copied as it is drawn, when a view is due.
func _copy() -> void:
	if Graphics.unseen:
		return
	_due = false
	if _in > 0.0 or not bool(_wanted.call()):
		return
	var st := Graphics.stage()
	var cam := st.get_camera_3d() if st != null else null
	if cam == null or not cam.is_inside_tree():
		return
	_in = every
	_view.world_3d = st.find_world_3d()
	_eye.global_transform = cam.global_transform
	_eye.projection = cam.projection
	_eye.near = cam.near
	_eye.far = cam.far
	_eye.cull_mask = cam.cull_mask
	_eye.h_offset = cam.h_offset
	_eye.v_offset = cam.v_offset
	var aspect := float(st.size.x) / maxf(float(st.size.y), 1.0)
	var widths := cam.keep_aspect == Camera3D.KEEP_WIDTH
	if cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
		_eye.size = cam.size / aspect if widths else cam.size
	else:
		_eye.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(cam.fov) * 0.5) / aspect)) if widths else cam.fov
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_due = true


func _ask() -> void:
	if Graphics.unseen:
		return
	if _due:
		_due = false
		_reader.ask()


func _read(image: Image) -> void:
	image.convert(Image.FORMAT_L8)
	_done.call(image)
