extends "res://tests/unit_ok_case.gd"

## mirrored_room_unit - what a world's polished things reflect ([MirroredRoom]) and its contact shade ([ContactShade]), as they
## are set on its environment.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=mirrored_room_unit`)
##
## - A shape hung is the environment's reflections and leaves its background alone. Control: no shape hangs nothing.
## - It is as bright as the ambient light, in its color, in steps no coarser than an eighth, and never darker than its least.
## - A borrowed occlusion is given back as the world's own. Control: a world with none has none after.


func _initialize() -> void:
	print("mirrored_room_unit")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.5
	_ok(MirroredRoom.hang(env, "") == null and env.sky == null, "control: no shape hangs nothing")
	var room := MirroredRoom.hang(env, "room", 0.1)
	_ok(room != null and env.reflected_light_source == Environment.REFLECTION_SOURCE_SKY \
		and env.background_mode == Environment.BG_COLOR, "it is reflected, never seen")
	var mat := env.sky.sky_material as ShaderMaterial
	_ok(absf((mat.get_shader_parameter("light") as Vector3).x - 0.5) < 0.06, "as bright as the ambient light")
	env.ambient_light_energy = 0.0
	room.follow()
	_ok(absf((mat.get_shader_parameter("light") as Vector3).x - 0.1) < 0.012, "never darker than its least")
	env.ambient_light_color = Color("#0d0d0f")
	env.ambient_light_energy = 1.0
	room.follow()
	_ok(absf((mat.get_shader_parameter("light") as Vector3).z - 0.1) < 0.012, "under an ambient light nearly black too")
	_ok(MirroredRoom.stepped(Color.WHITE, 0.0) == Vector3.ZERO, "no light is none")
	var worst := 0.0
	for i in 200:
		var e := 0.01 * pow(1.03, i)
		worst = maxf(worst, absf(MirroredRoom.stepped(Color.WHITE, e).x / e - 1.0))
	_ok(worst < 0.125, "its steps are fine (%.3f)" % worst)
	_ok(MirroredRoom.stepped(Color.WHITE, 0.5) == MirroredRoom.stepped(Color.WHITE, 0.505), "a flicker under a step is none")
	var red := MirroredRoom.stepped(Color(1.0, 0.0, 0.0), 0.5)
	_ok(red.x > 0.4 and red.y == 0.0, "in the light's color")
	ContactShade.dress(env, 0.03, 3.0)
	_ok(env.ssao_enabled and is_equal_approx(env.ssao_radius, 0.03), "the shade is the world's")
	env.ssao_radius = 0.25
	env.ssao_intensity = 8.0
	ContactShade.give_back(env)
	_ok(env.ssao_enabled and is_equal_approx(env.ssao_radius, 0.03) and is_equal_approx(env.ssao_intensity, 3.0),
		"borrowed, it is given back")
	var bare := Environment.new()
	bare.ssao_enabled = true
	ContactShade.give_back(bare)
	_ok(not bare.ssao_enabled, "control: a world with none has none after")
	print("mirrored_room_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
