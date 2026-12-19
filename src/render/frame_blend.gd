extends CompositorEffect
class_name FrameBlend

## FrameBlend - a share of the last frame kept in each new one: what crawls along an edge from frame to frame is evened out, for
## one pass over the 3D as it is drawn.
##
## [Graphics] lays it over a stage's world with the choices of its Supersampling that blend ([constant Graphics.BLENDED]). Every
## view of that world keeps a last frame of its own, at the size it is drawn. What is drawn over the 3D (words, the interface) is
## not blended, and nothing follows what moves: the share is short enough that what moves leaves no trail ([constant KEEPS]), and
## the last frame is held within the colors round each pixel of the new one, so a cut leaves no ghost (the shader).
##
## Nudged ([member nudged]), each frame is the even mean of itself and the one before, whatever their times: the eye is moved half
## a pixel between one and the next ([method Graphics._nudge]), so the two are different samples of each pixel and cancel evenly.
##
## Test: tests/render/frame_blend_check.gd. To look, and what it costs: tests/render/edges_probe.gd.

const SHADER := "res://shaders/frame_blend.glsl"
## How long the last frame is kept (seconds, to 1/e): 35% of it at 60 frames a second, 12% at 30. Half of it or more smears.
const KEEPS := 0.016
const CONTEXT := &"frame_blend"
const USES := RenderingDevice.TEXTURE_USAGE_STORAGE_BIT | RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT

## Set by a probe, never by the app: seconds between frames, for a show stepped by hand. Under 0, the process's own.
static var step_told := -1.0

## Whether the frames come in nudged pairs.
var nudged := false

var _rd: RenderingDevice
var _shader := RID()
var _pipe := RID()


func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	access_resolved_color = true


func _notification(what: int) -> void:
	# (the pipeline goes with its shader)
	if what == NOTIFICATION_PREDELETE and _rd != null and _shader.is_valid():
		_rd.free_rid(_shader)


## How much of the last frame is kept after [param dt] seconds.
static func share(dt: float) -> float:
	return exp(-maxf(dt, 0.0) / KEEPS)


static func _step() -> float:
	if step_told >= 0.0:
		return step_told
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_process_delta_time() if tree != null else 1.0


func _ready_to_draw() -> bool:
	if _pipe.is_valid():
		return true
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	_shader = _rd.shader_create_from_spirv((load(SHADER) as RDShaderFile).get_spirv())
	_pipe = _rd.compute_pipeline_create(_shader)
	return _pipe.is_valid()


func _render_callback(_type: int, data: RenderData) -> void:
	var bufs := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if bufs == null or not _ready_to_draw():
		return
	var size := bufs.get_internal_size()
	if size.x < 1 or size.y < 1:
		return
	# (the buffers forget these as they change size, so a last frame is always this frame's size)
	var first := not bufs.has_texture(CONTEXT, &"last")
	if first:
		for named: StringName in [&"last", &"next"]:
			bufs.create_texture(CONTEXT, named, RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT, USES,
				RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var uniforms: Array[RDUniform] = []
	for tex: RID in [bufs.get_color_layer(0), bufs.get_texture(CONTEXT, &"last"), bufs.get_texture(CONTEXT, &"next")]:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
		u.binding = uniforms.size()
		u.add_id(tex)
		uniforms.append(u)
	var its := UniformSetCacheRD.get_cache(_shader, 0, uniforms)
	for at in 2:
		var told := PackedByteArray()
		told.resize(16)
		told.encode_s32(0, size.x)
		told.encode_s32(4, size.y)
		told.encode_float(8, 0.0 if first else (0.5 if nudged else share(_step())))
		told.encode_s32(12, 2 if at == 1 and nudged else at)
		var pass_list := _rd.compute_list_begin()
		_rd.compute_list_bind_compute_pipeline(pass_list, _pipe)
		_rd.compute_list_bind_uniform_set(pass_list, its, 0)
		_rd.compute_list_set_push_constant(pass_list, told, told.size())
		_rd.compute_list_dispatch(pass_list, ceili(size.x / 8.0), ceili(size.y / 8.0), 1)
		_rd.compute_list_end()
