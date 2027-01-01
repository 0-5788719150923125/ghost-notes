extends Node3D
class_name MirrorGlass

## MirrorGlass - a round polished face, a little domed, that shows what is before it: a second eye stands behind it where the
## camera's own reflection is and looks straight out through the face as through a window, so its picture is the face's own square
## and begins at the face - nothing on the far side of it is in the way. One round at its own size: radius 1, facing +z, scaled as
## it stands.
##
## It is ready from when the camera is before it and near ([constant NEAR] radii), and drawn while any of it is in the frame or
## about to be ([method in_frame]), so it never comes into view empty.
##
## ITS OWN FACE IS NEVER IN ITS PICTURE ([constant FACE]): that face wears the picture, and one drawn into itself is a hole that
## pulses. The eye is placed as each frame is handed over ([method _placed]), for a camera may still move after [method tick], and
## a window measured from where it was opens before or behind the face.
##
## It may break ([method breaking]): one crack, all of it there from one frame to the next, and what is seen beside it a little
## aside. What is heard of it is [Soundscape]'s `glass`, at the same moment.
##
## Test: tests/world/row_mirrors_unit.gd.

const SHADER := preload("res://shaders/mirror_glass.gdshader")
const NEAR := 30.0
## The visual layer of the faces themselves, which their own eyes do not see.
const FACE := 1 << 14
## How far past the frame's edge one is drawn already, of its radius.
const EARLY := 1.0
## What of the air changes as a show goes, carried to the eye's own each frame.
const AIR := ["ambient_light_color", "ambient_light_energy", "background_color", "background_energy_multiplier", "fog_enabled",
	"fog_light_color", "fog_light_energy", "fog_density", "fog_height", "fog_height_density", "fog_depth_begin", "fog_depth_end",
	"fog_sky_affect"]
const DOME := 0.07                       # how far its middle stands out, of its radius
const RINGS := 10
const ROUND := 48
const FINE_LEAST := 64
const FINE_MOST := 2048

var _seen: SubViewport = null
var _eye: Camera3D = null
var _mat: ShaderMaterial = null
var _layers := 0
var _breaks := 0.0                       # when it is struck (s of show time), 0 never
var _cam: Camera3D = null
var _air: Environment = null             # the camera's, as last carried


## Of a metal of color [param tint], showing what is on the layers [param layers].
func made(tint: Color, layers: int) -> void:
	_layers = layers
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter("tint", tint)
	var face := MeshInstance3D.new()
	face.mesh = _dome()
	face.material_override = _mat
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.layers = FACE
	add_child(face)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_placed)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_placed)


## It breaks at [param at] seconds of the show (0: never), struck at [param struck], across and up it from its middle (-1 to 1).
func breaking(at: float, struck: Vector2) -> void:
	_breaks = at
	_mat.set_shader_parameter("struck", struck)


## It as it is at show time [param t]: whole, or cracked.
func at_time(t: float) -> void:
	if _breaks > 0.0:
		_mat.set_shader_parameter("broken", t >= _breaks)


## Whether it is drawn cracked.
func broken() -> bool:
	return _mat.get_shader_parameter("broken") == true


## The eye behind the face [param face] (its +z outward) that sees what an eye at [param at] sees in it: as far behind as that is
## before, looking straight out.
static func reflected(at: Vector3, face: Transform3D) -> Transform3D:
	var n := face.basis.z.normalized()
	var y := face.basis.y.normalized()
	var off := at - face.origin
	return Transform3D(Basis(y.cross(-n), y, -n), face.origin + off - n * (2.0 * off.dot(n)))


## Where the middle of the face is in that eye's picture, across and up (m at the face): what its window is moved by.
static func aside(eye: Transform3D, face: Transform3D) -> Vector2:
	var to := face.origin - eye.origin
	return Vector2(to.dot(eye.basis.x), to.dot(eye.basis.y))


## How far before the face [param face] an eye at [param cam] is (m), 0 where it sees nothing in it: behind it, or too far off.
static func before(cam: Transform3D, face: Transform3D) -> float:
	var off := cam.origin - face.origin
	var far := off.dot(face.basis.z.normalized())
	return far if far > 0.0 and off.length() < NEAR * face.basis.x.length() else 0.0


## Whether any of a face at [param at], [param round] m from its middle to its edge, is within [param planes] (a camera's frustum,
## each plane facing out of it).
static func in_frame(planes: Array[Plane], at: Vector3, round: float) -> bool:
	for p in planes:
		if p.distance_to(at) > round:
			return false
	return true


## Shows what is before it, for [param cam].
func tick(cam: Camera3D) -> void:
	_cam = cam
	if cam == null or not is_inside_tree() or before(cam.global_transform, global_transform) <= 0.0:
		_cam = null
		if _seen != null:
			_seen.queue_free()
			_seen = null
		return
	if _seen == null:
		_open(cam)
	var wide := global_transform.basis.x.length()
	# (as fine as the face is large in the frame, in steps, and never coarser again: a new size is a new picture to make)
	# (in the pixels it is drawn at: a viewport's own rect is its canvas's, which may be half as many)
	var of := get_viewport() as SubViewport
	var tall := float(of.size.y) if of != null else get_viewport().get_visible_rect().size.y
	var large := tall * wide / (cam.global_position.distance_to(global_position) * tan(deg_to_rad(cam.fov) * 0.5))
	_seen.size = _seen.size.max(Vector2i.ONE * clampi(nearest_po2(int(large)), FINE_LEAST, FINE_MOST))
	_placed()


## The eye put where the camera is seen from as a frame is handed over, and drawn only where the face is in it.
func _placed() -> void:
	if _seen == null or not is_instance_valid(_cam) or not _cam.is_inside_tree():
		return
	var at := _cam.global_transform
	var far := before(at, global_transform)
	var wide := global_transform.basis.x.length()
	var on := far > 0.0 and in_frame(_cam.get_frustum(), global_position, wide * (1.0 + EARLY))
	var to := SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if _seen.render_target_update_mode != to:
		_seen.render_target_update_mode = to
	if not on:
		return
	_eye.global_transform = reflected(at.origin, global_transform)
	_eye.set_frustum(wide * 2.0, aside(_eye.global_transform, global_transform), far, maxf(_cam.far, far * 2.0))
	_eye.force_update_transform()
	if _air != null and _eye.environment != null:
		for k: String in AIR:
			var v: Variant = _air.get(k)
			if _eye.environment.get(k) != v:
				_eye.environment.set(k, v)


func _open(cam: Camera3D) -> void:
	_seen = SubViewport.new()
	_seen.use_hdr_2d = true
	_seen.msaa_3d = Viewport.MSAA_4X
	_seen.positional_shadow_atlas_size = 0
	# (it is a whole second look at the place: what is small in it is drawn as if it were farther off)
	_seen.mesh_lod_threshold = 2.0
	_seen.size = Vector2i.ONE * FINE_LEAST
	_eye = Camera3D.new()
	_eye.cull_mask = _layers & ~FACE
	var env := cam.environment if cam.environment != null else get_world_3d().environment
	_air = env
	if env != null:
		# (the picture it is laid in is toned and glows once)
		env = env.duplicate() as Environment
		env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		env.tonemap_exposure = 1.0
		env.glow_enabled = false
		env.ssao_enabled = false
		env.ssr_enabled = false
		env.adjustment_enabled = false
		_eye.environment = env
	_seen.add_child(_eye)
	add_child(_seen)
	_mat.set_shader_parameter("seen", _seen.get_texture())


static func _dome() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in RINGS + 1:
		var r := float(i) / RINGS
		for j in ROUND + 1:
			var a := TAU * j / ROUND
			st.set_uv(Vector2(0.5 - cos(a) * r * 0.5, 0.5 - sin(a) * r * 0.5))
			st.set_normal(Vector3(cos(a) * r * 2.0 * DOME, sin(a) * r * 2.0 * DOME, 1.0).normalized())
			st.add_vertex(Vector3(cos(a) * r, sin(a) * r, -DOME * r * r))
	for i in RINGS:
		for j in ROUND:
			var a := i * (ROUND + 1) + j
			for k: int in [a, a + 1, a + ROUND + 1, a + 1, a + ROUND + 2, a + ROUND + 1]:
				st.add_index(k)
	return st.commit()
