extends "res://tests/check_case.gd"

## world_polish_check - what a 3D world's polished things reflect ([MirroredRoom]) and the shade where things meet
## ([ContactShade]), in pixels.
##
##   tests/run_quiet.sh world_polish_check
##
## `tests/run_quiet.sh -- res://tests/render/world_polish_check.gd --keep` keeps its pictures as dist/world_polish_*.png; `--cost`
## says what each costs the graphics card a frame instead, at two sizes and two qualities.
##
## Not `--headless`: every claim measures a rendered frame. A chrome ball on a matte floor under a flat background, lit by
## ambient light alone.
##
## - Control: with no room the ball is black. With one it is lit, and neither the background nor the matte floor changes.
## - The room goes dark as the ambient light does.
## - The floor is darker under the ball with contact shade, and the same out in the open.

const SIZE := Vector2i(480, 480)

var _stage: SubViewport
var _cam: Camera3D
var _env := Environment.new()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_stand()
	if OS.get_cmdline_user_args().has("--cost"):
		await _cost()
		quit(0)
		return
	var ball := _about(Vector3(0.0, 0.5, 0.5), 30)
	var open := _about(Vector3(1.3, 0.0, 0.6), 12)
	var under := _about(Vector3(0.0, 0.0, 0.42), 6)
	var sky := Rect2i(10, 10, 60, 20)
	var bare := await _seen("bare")
	_ok(_mean(bare, ball) < 0.02, "control: with nothing to reflect the ball is black (%.3f)" % _mean(bare, ball))
	var room := MirroredRoom.hang(_env, "room")
	var lit := await _seen("room")
	_ok(_mean(lit, ball) > 0.2, "with a room it is lit (%.3f)" % _mean(lit, ball))
	_ok(absf(_mean(lit, sky) - _mean(bare, sky)) < 0.004, "the background is the world's own")
	_ok(absf(_mean(lit, open) - _mean(bare, open)) < 0.02, "a matte floor is as it was (%.3f, %.3f)" \
		% [_mean(bare, open), _mean(lit, open)])
	_env.ambient_light_energy = 0.02
	room.follow()
	var dim := await _seen("dim")
	_ok(_mean(dim, ball) < _mean(lit, ball) * 0.5, "it goes dark with the ambient light (%.3f)" % _mean(dim, ball))
	_env.ambient_light_energy = 0.6
	room.follow()
	await _seen()
	ContactShade.dress(_env, 0.5, 3.0)
	var shaded := await _seen("contact")
	_ok(_mean(shaded, under) < _mean(lit, under) * 0.93, "the floor is shaded under the ball (%.3f, %.3f)" \
		% [_mean(lit, under), _mean(shaded, under)])
	_ok(absf(_mean(shaded, open) - _mean(lit, open)) < 0.03, "and not in the open (%.3f, %.3f)" \
		% [_mean(lit, open), _mean(shaded, open)])
	print("world_polish_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _cost() -> void:
	var rid := _stage.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	for size: Vector2i in [Vector2i(1920, 1080), Vector2i(3840, 2160)]:
		_stage.size = size
		print("world_polish_check: %s bare %.2f ms" % [size, await _gpu(rid)])
		var room := MirroredRoom.hang(_env, "room")
		print("world_polish_check: %s room %.2f ms" % [size, await _gpu(rid)])
		for quality: int in [RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_ULTRA]:
			RenderingServer.environment_set_ssao_quality(quality as RenderingServer.EnvironmentSSAOQuality,
				quality == RenderingServer.ENV_SSAO_QUALITY_MEDIUM, 0.5, 2, 50.0, 300.0)
			ContactShade.dress(_env, 0.5, 3.0)
			print("world_polish_check: %s room and contact at quality %d %.2f ms" % [size, quality, await _gpu(rid)])
		ContactShade.dress(_env, 0.0, 0.0)
		# (its light moved a step each frame: what following one costs)
		var strong := _env.ambient_light_energy
		var sum := 0.0
		for i in 40:
			_env.ambient_light_energy = strong * (0.5 if i % 2 == 0 else 1.0)
			room.follow()
			await process_frame
			sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		print("world_polish_check: %s room followed each frame %.2f ms" % [size, sum / 40.0])
		_env.ambient_light_energy = strong
		_env.sky = null
		_env.reflected_light_source = Environment.REFLECTION_SOURCE_BG


func _gpu(rid: RID) -> float:
	for _i in 15:
		await process_frame
	var sum := 0.0
	for _i in 60:
		await process_frame
		sum += RenderingServer.viewport_get_measured_render_time_gpu(rid)
	return sum / 60.0


func _stand() -> void:
	_stage = SubViewport.new()
	_stage.size = SIZE
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_stage)
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.02, 0.02, 0.02)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color.WHITE
	_env.ambient_light_energy = 0.6
	_cam = Camera3D.new()
	_cam.environment = _env
	_cam.fov = 45.0
	_stage.add_child(_cam)
	_cam.look_at_from_position(Vector3(0.0, 1.2, 4.0), Vector3(0.0, 0.5, 0.0))
	_cam.current = true
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color(0.6, 0.6, 0.6)
	matte.metallic_specular = 0.0
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(6.0, 6.0)
	_thing(floor_mesh, Vector3.ZERO, matte)
	var chrome := StandardMaterial3D.new()
	chrome.metallic = 1.0
	chrome.roughness = 0.1
	_thing(SphereMesh.new(), Vector3(0.0, 0.5, 0.0), chrome)


func _thing(mesh: Mesh, at: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.position = at
	m.material_override = mat
	_stage.add_child(m)


func _seen(keep := "") -> Image:
	for _i in 12:
		await process_frame
	var img := _stage.get_texture().get_image()
	if keep != "" and OS.get_cmdline_user_args().has("--keep"):
		img.save_png("res://dist/world_polish_%s.png" % keep)
	return img


func _about(p: Vector3, reach: int) -> Rect2i:
	return Rect2i(Vector2i(_cam.unproject_position(p)) - Vector2i.ONE * reach, Vector2i.ONE * reach * 2)


func _mean(img: Image, r: Rect2i) -> float:
	var sum := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			sum += img.get_pixel(x, y).get_luminance()
	return sum / float(r.get_area())
