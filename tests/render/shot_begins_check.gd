extends "res://tests/probe_case.gd"

## shot_begins_check - a shot's first picture has the bounce light the rest of it has ([method Graphics.shot_begins]), read off
## the picture: bright balls over a gray floor, an eye that is somewhere else at once.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/render/shot_begins_check.gd 60
##
## - Told, the first picture shown after a cut is as bright as the tenth, and only one picture is shown a frame. Control: untold,
##   it is darker.
## - Told with bounce light off, nothing is drawn twice.
## - A view asked for once is still drawn for the frame that is shown.

const SIZE := Vector2i(270, 480)
const AWAY := 200.0

var _st := SubViewport.new()
var _eye := Camera3D.new()
var _drawn := 0          # pictures drawn, and of them the ones nobody is to see
var _unseen := 0


func _ready() -> void:
	_run.call_deferred()


func _at(x: float) -> void:
	_eye.look_at_from_position(Vector3(x, 3.0, 5.0), Vector3(x, 0.0, 0.0))


# The next picture that is shown.
func _shown() -> float:
	await RenderingServer.frame_post_draw
	while Graphics.unseen:
		await RenderingServer.frame_post_draw
	var img := _st.get_texture().get_image()
	img.resize(SIZE.x / 10, SIZE.y / 10, Image.INTERPOLATE_BILINEAR)
	var sum := 0.0
	for y in img.get_height():
		for x in img.get_width():
			sum += img.get_pixel(x, y).get_luminance()
	return sum / float(img.get_width() * img.get_height())


# The brightness of the first picture after a cut and of the tenth, [param told] of it or not.
func _cut(told: bool) -> Vector2:
	_at(0.0)
	for _i in 6:
		await _shown()
	_at(AWAY)
	if told:
		Graphics.shot_begins()
	var first := await _shown()
	for _i in 8:
		await _shown()
	return Vector2(first, await _shown())


func _stand() -> void:
	for x: float in [0.0, AWAY]:
		var floor_of := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(30.0, 30.0)
		floor_of.mesh = plane
		var gray := StandardMaterial3D.new()
		gray.albedo_color = Color(0.5, 0.45, 0.6)
		floor_of.material_override = gray
		floor_of.position.x = x
		_st.add_child(floor_of)
	for i in 12:
		var ball := MeshInstance3D.new()
		var round_one := SphereMesh.new()
		round_one.radius = 0.25
		round_one.height = 0.5
		ball.mesh = round_one
		var lit := StandardMaterial3D.new()
		lit.emission_enabled = true
		lit.emission = Color.from_hsv(float(i) / 12.0, 0.7, 1.0)
		lit.emission_energy_multiplier = 5.0
		ball.material_override = lit
		ball.position = Vector3(AWAY + float(i % 4) * 1.1 - 1.6, 0.25, float(i / 4) * 1.3 - 1.5)
		_st.add_child(ball)


func _run() -> void:
	_st.size = SIZE
	_st.own_world_3d = true
	_st.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_st)
	_stand()
	_st.add_child(_eye)
	_eye.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.01, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.15, 0.17, 0.3)
	_eye.environment = env
	Graphics.overrides = {"bounce": true, "supersample": 1.0, "nudge": false}
	Graphics.bind_stage(_st)
	Graphics.dress(env, 5.0)
	RenderingServer.frame_post_draw.connect(func() -> void:
		_drawn += 1
		_unseen += int(Graphics.unseen))

	var untold := await _cut(false)
	_ok(untold.x < untold.y * 0.97, "control: untold, a cut's first picture is darker (%.4f, then %.4f)" % [untold.x, untold.y])
	_ok(_unseen == 0, "control: ...and nothing is drawn unseen")
	var told := await _cut(true)
	_ok(absf(told.x - told.y) < told.y * 0.005, "told, it is as bright as the rest (%.4f, then %.4f)" % [told.x, told.y])
	_ok(_unseen == 1, "one picture was drawn unseen for it (%d)" % _unseen)

	_at(0.0)
	await _shown()
	_at(AWAY)
	_st.render_target_update_mode = SubViewport.UPDATE_ONCE
	Graphics.shot_begins()
	var once := await _shown()
	_ok(absf(once - told.y) < told.y * 0.005, "a view asked for once shows the second (%.4f)" % once)
	_st.render_target_update_mode = SubViewport.UPDATE_ALWAYS

	Graphics.overrides = {"bounce": false, "supersample": 1.0, "nudge": false}
	Graphics.apply()
	_unseen = 0
	await _cut(true)
	_ok(_unseen == 0, "with no bounce light nothing is drawn twice")
	Graphics.overrides = {}
	print("shot_begins_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)
