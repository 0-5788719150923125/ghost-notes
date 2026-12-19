extends "res://tests/check_case.gd"

## shaders_ahead_check - what a show is drawn with is made ready as it is built ([ShadersAhead]): on a graphics card, since the
## headless driver makes no pipelines.
##
## - A thing made while the stage draws no 3D has its pipelines made before the stage ever draws it (CONTROL: with no
##   [ShadersAhead], none are, however long it waits).
## - It loads the app's shaders while the app rests and nobody touches it (CONTROL: with keys pressed all the while, none).
## - It is drawn only while the stage it is for draws none: the stage's own camera turns it off, and that camera gone, on again.
##
##   tests/run_quiet.sh shaders_ahead_check

## How long nobody touches it here before it loads (s).
const STILL := 0.6
const WAIT := 12   # frames given the engine to make what it will


func _init() -> void:
	_run.call_deferred()


## Pipelines made so far for the meshes there are.
static func _made() -> int:
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE)


## A thing made as a show's is, in no view yet, and how many pipelines the engine makes for it within [constant WAIT] frames: a
## material nothing else here is drawn with, told apart by [param n].
func _made_for(n: int, kept: Array) -> int:
	var thing := MeshInstance3D.new()
	thing.mesh = SphereMesh.new()
	var look := ShaderMaterial.new()
	look.shader = Shader.new()
	look.shader.code = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(%f, 0.5, 0.5); }\n" % (0.1 * n)
	thing.material_override = look
	kept.append(thing)
	var before := _made()
	for i in WAIT:
		await process_frame
	return _made() - before


func _run() -> void:
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(stage)
	var kept: Array = []
	for i in WAIT:
		await process_frame
	var none := await _made_for(1, kept)
	_ok(none == 0, "CONTROL: with none, a thing made while no 3D is drawn waits for the stage's first frame (%d made)" % none)

	LooksSeen.path = "user://shaders_ahead_test.json"   # (none kept)
	var ahead := ShadersAhead.new()
	ahead.still_for = STILL
	ahead.away_for = STILL
	root.add_child(ahead)
	for i in WAIT:
		await process_frame
	_ok(ahead.render_target_update_mode == SubViewport.UPDATE_DISABLED,
		"with no stage yet it is drawn a few frames, then no more")
	ahead.stage = stage
	await process_frame
	await process_frame
	var made := await _made_for(2, kept)
	_ok(made > 0, "with one, its pipelines are made as it is (%d made)" % made)

	var eye := Camera3D.new()
	stage.add_child(eye)
	await process_frame
	await process_frame
	_ok(ahead.render_target_update_mode == SubViewport.UPDATE_DISABLED, "it is not drawn while the stage draws a 3D show")
	stage.remove_child(eye)
	await process_frame
	await process_frame
	_ok(ahead.render_target_update_mode == SubViewport.UPDATE_ALWAYS, "and is again once the stage draws none")

	var all := ahead._left.size()
	var until := Time.get_ticks_msec() + int(STILL * 3000.0)
	var typed := 0
	while Time.get_ticks_msec() < until:
		var key := InputEventKey.new()
		key.keycode = KEY_SHIFT
		key.pressed = typed % 2 == 0
		Input.parse_input_event(key)
		typed += 1
		await process_frame
		# (a key is heard the frame after it is pressed)
		ahead.resting = typed > 2
	_ok(ahead._left.size() == all, "CONTROL: while somebody types it loads no shader (%d left)" % ahead._left.size())
	until = Time.get_ticks_msec() + 60000
	while not ahead.all_loaded() and Time.get_ticks_msec() < until:
		await process_frame
	_ok(all > 0 and ahead.all_loaded(), "left alone, it loads them all (%d)" % all)

	eye.free()
	for thing: MeshInstance3D in kept:
		thing.free()
	print("shaders_ahead_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
