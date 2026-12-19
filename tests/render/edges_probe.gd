extends "res://tests/world/city_look_probe.gd"

## Not a test. How smooth a City episode's edges are drawn, and what each way of smoothing them costs the graphics card: the
## probe's show run a moment each way, its frames written for `tests/render/edges_probe.py` to score against one drawn with 64
## samples a pixel.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/render/edges_probe.gd 300 --dir=<an episode's folder> --graphics=1 \
##       --size=1920x1080 --times=40 --frames=40 --out=dist/edges/c [--ways=off,taa] [--only-time=1] [--fps=30]
##   python3 tests/render/edges_probe.py dist/edges
##
## Each way: `<way>_m<k>` are frames as the show runs, `<way>_h<k>` frames with it held. `--only-time=1` writes none.

## A way: the stage's settings, `fuzz` a scale drawn anew each frame, and `blend` a share of the last frame kept ([FrameBlend]).
const WAYS := {
	"off": {}, "ss15": {"scaling_3d_scale": 1.5}, "ss20": {"scaling_3d_scale": 2.0},
	"smaa": {"screen_space_aa": Viewport.SCREEN_SPACE_AA_SMAA},
	"taa": {"use_taa": true}, "taa_nomsaa": {"use_taa": true, "msaa_3d": Viewport.MSAA_DISABLED},
	"fsr2": {"scaling_3d_mode": Viewport.SCALING_3D_MODE_FSR2},
	"fsr2_nomsaa": {"scaling_3d_mode": Viewport.SCALING_3D_MODE_FSR2, "msaa_3d": Viewport.MSAA_DISABLED},
	"fsr2_77": {"scaling_3d_mode": Viewport.SCALING_3D_MODE_FSR2, "scaling_3d_scale": 0.77, "msaa_3d": Viewport.MSAA_DISABLED},
	"fuzz": {"fuzz": true},
	"b110": {"scaling_3d_scale": 1.1, "blend": true}, "b125": {"scaling_3d_scale": 1.25, "blend": true},
	"ss105": {"scaling_3d_scale": 1.05}, "ss110": {"scaling_3d_scale": 1.1},
	"ss125": {"scaling_3d_scale": 1.25},
		"ss125_smaa": {"scaling_3d_scale": 1.25, "screen_space_aa": Viewport.SCREEN_SPACE_AA_SMAA},
	"ss15_smaa": {"scaling_3d_scale": 1.5, "screen_space_aa": Viewport.SCREEN_SPACE_AA_SMAA},
}
const RUN := 20
const HELD := 16
const KEPT := 8


func _timed(stage: SubViewport, format: Format, n: int, at: float) -> void:
	_step = 1.0 / float(_arg("fps", "30"))
	FrameBlend.step_told = _step
	var rid := stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var base := {"scaling_3d_scale": 1.0, "scaling_3d_mode": Viewport.SCALING_3D_MODE_BILINEAR, "use_taa": false,
		"msaa_3d": stage.msaa_3d, "screen_space_aa": Viewport.SCREEN_SPACE_AA_DISABLED}
	var ways: Array = Array(_arg("ways", ",".join(PackedStringArray(WAYS.keys()))).split(","))
	var writes := _arg("only-time", "").is_empty()
	if not writes:
		await _turns(stage, ways, base, maxi(RUN, n))
		return
	var dice := RandomNumberGenerator.new()
	for way: String in ways:
		var how: Dictionary = WAYS[way]
		for k: String in base:
			stage.set(k, how.get(k, base[k]))
		Graphics._lay_blend(stage, how.has("blend"))
		dice.seed = 7
		var gpu := PackedFloat64Array()
		var wall := PackedFloat64Array()
		_at(format, at - _step)
		for i in maxi(RUN, n) + 1:
			_at(format, at + i * _step)
			if how.has("fuzz"):
				stage.scaling_3d_scale = clampf(1.01 + 0.02 * exp(dice.randfn(0.0, 0.8)), 1.01, 1.1)
			var t0 := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			wall.append((Time.get_ticks_usec() - t0) / 1000.0)
			if i > 6:
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			if writes and i > RUN - KEPT and i <= RUN:
				_keep(stage, "%s_m%02d" % [way, i])
			await get_tree().process_frame
		gpu.sort()
		wall.sort()
		print("edges_probe: %-12s gpu %.2f ms (median, %.2f worst)  frame %.2f ms"
			% [way, gpu[gpu.size() / 2], gpu[-1], wall[wall.size() / 2]])
		if not writes:
			continue
		for i in RUN + 1:
			_at(format, at + i * _step)
			await get_tree().process_frame
		for i in HELD:
			if how.has("fuzz"):
				stage.scaling_3d_scale = clampf(1.01 + 0.02 * exp(dice.randfn(0.0, 0.8)), 1.01, 1.1)
			format.advance(Spectrum.current, 0.0, 1.0)
			await RenderingServer.frame_post_draw
			if i >= HELD - KEPT:
				_keep(stage, "%s_h%02d" % [way, i])
			await get_tree().process_frame
	for k: String in base:
		stage.set(k, base[k])
	Graphics._lay_blend(stage, false)
	if not writes:
		return
	# the reference: each of the last moving frames, sixteen draws at 2x, each a part of a pixel aside - and sixteen at 1x, what
	# an export may draw
	for way: String in ["ref", "nudge"]:
		stage.scaling_3d_scale = 2.0 if way == "ref" else 1.0
		for i: int in ([RUN - 1, RUN] if way == "ref" else [RUN]):
			_at(format, at + i * _step)
			await get_tree().process_frame
			for j in 16:
				format.advance(Spectrum.current, 0.0, 1.0)
				_aside(stage, Vector2(_halton(j + 1, 2), _halton(j + 1, 3)) - Vector2(0.5, 0.5))
				await RenderingServer.frame_post_draw
				_keep(stage, "%s_%02d_%02d" % [way, i, j])
				await get_tree().process_frame
	stage.scaling_3d_scale = 1.0


## Each of [param ways] timed over [param n] frames of the moment held, three times round in turns, so what else the card is doing
## falls on all alike. The window is tiny and the show still: a card that idles between frames reads a pass at twice its cost.
func _turns(stage: SubViewport, ways: Array, base: Dictionary, n: int) -> void:
	get_window().size = Vector2i(64, 64)
	var rid := stage.get_viewport_rid()
	var took := {}
	for _round in 3:
		for way: String in ways:
			for k: String in base:
				stage.set(k, (WAYS[way] as Dictionary).get(k, base[k]))
			Graphics._lay_blend(stage, (WAYS[way] as Dictionary).has("blend"))
			for _i in 10:
				await get_tree().process_frame
			var gpu := PackedFloat64Array()
			for _i in n:
				await get_tree().process_frame
				gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
			gpu.sort()
			if not took.has(way):
				took[way] = []
			(took[way] as Array).append(snappedf(gpu[gpu.size() / 2], 0.01))
	for way: String in ways:
		print("edges_probe: %-12s gpu ms, each round's median %s" % [way, took[way]])
	for k: String in base:
		stage.set(k, base[k])
	Graphics._lay_blend(stage, false)


func _at(format: Format, t: float) -> void:
	Spectrum.virtual_clock = t
	Spectrum.current.time = t
	format.advance(Spectrum.current, _step, 1.0)


func _keep(stage: SubViewport, called: String) -> void:
	var img := stage.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var f := FileAccess.open(ProjectSettings.globalize_path(_out.get_base_dir().path_join(called + ".rgb")), FileAccess.WRITE)
	f.store_buffer(img.get_data())


## Every eye of [param stage] (and of a world it sees through another) moved [param by] pixels aside, what it sees otherwise the
## same.
func _aside(stage: SubViewport, by: Vector2) -> void:
	var views: Array[SubViewport] = [stage]
	for v in stage.find_children("*", "SubViewport", true, false):
		views.append(v as SubViewport)
	for v in views:
		var cam := v.get_camera_3d()
		if cam == null or cam.projection == Camera3D.PROJECTION_ORTHOGONAL:
			continue
		if cam.projection == Camera3D.PROJECTION_PERSPECTIVE:
			_eyes[cam] = [2.0 * cam.near * tan(deg_to_rad(cam.fov) * 0.5), Vector2.ZERO]
		elif not _eyes.has(cam):
			_eyes[cam] = [cam.size, cam.frustum_offset]
		var high := float(_eyes[cam][0])
		var px := high / float(v.size.y if cam.keep_aspect == Camera3D.KEEP_HEIGHT else v.size.x)
		cam.set_frustum(high, (_eyes[cam][1] as Vector2) + by * px, cam.near, cam.far)


var _step := DT
var _eyes := {}                  # an eye -> [the height of what it sees at its near plane, its offset there]


static func _halton(i: int, base: int) -> float:
	var f := 1.0
	var r := 0.0
	while i > 0:
		f /= base
		r += f * (i % base)
		i = i / base
	return r
