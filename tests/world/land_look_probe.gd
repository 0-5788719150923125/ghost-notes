extends "res://tests/probe_case.gd"

## land_look_probe - an episode's bare land and water photographed from given places, none of what stands on them built: for
## looking at rock, shores and waves in seconds where the whole city takes minutes.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/land_look_probe.gd 120 --dir=<an episode's folder> \
##       --from=x,y,z;x,y,z --to=x,y,z;x,y,z [--out=dist/land_look/a] [--size=720x960] [--seed=N] [--lens=58] [--sun=height,turn]
##       [--undergrowth=1] [--wrap=<a shader line the water ends with, to see one of its numbers>]
##
## Places are the world's own lengths (an episode's true meters).


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	var said := fallback
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			said = a.trim_prefix("--%s=" % key)
	return said


func _places(key: String) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for p in _arg(key, "0,100,0").split(";"):
		var n := p.split_floats(",")
		out.append(Vector3(n[0], n[1], n[2]) * 0.01)
	return out


func _run() -> void:
	var seed := int(_arg("seed", "130507"))
	var path := _arg("dir", "").path_join("distributions.json")
	var file := TrueLengths.read(path) as Dictionary
	var notes := PackedStringArray()
	var spec := AirField.land_of(file, seed, DistributedPart.LAND_COLOR, notes)
	var courses := Courses.of(file.get("courses", []), seed)
	var took := Time.get_ticks_msec()
	var land := Landform.of(spec, seed, 700.0, Tiles.reach(10), courses)
	print("land_look_probe: the land %d ms" % (Time.get_ticks_msec() - took))
	took = Time.get_ticks_msec()
	var size := Vector2i(int(_arg("size", "720x960").get_slice("x", 0)), int(_arg("size", "720x960").get_slice("x", 1)))
	var stage := SubViewport.new()
	stage.size = size
	stage.own_world_3d = true
	stage.msaa_3d = Viewport.MSAA_4X
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var none: Array[Distribution.Placed] = []
	var ground := DistributedPart.land_node(land, none, seed, courses)
	stage.add_child(ground)
	print("land_look_probe: its mesh %d ms" % (Time.get_ticks_msec() - took))
	var sky: Dictionary = SkyField.sky_of(file, seed, notes)
	var water := DistributedPart.water_node(land, sky, null, courses)
	stage.add_child(water)
	var wrap := _arg("wrap", "")
	if not wrap.is_empty():
		var mat := water.material_override as ShaderMaterial
		var sh := Shader.new()
		sh.code = mat.shader.code.substr(0, mat.shader.code.rfind("}")) + wrap + "\n}\n"
		mat.shader = sh
	if not _arg("undergrowth", "").is_empty():
		stage.add_child(Undergrowth.node(land, ground.material_override as ShaderMaterial, 0.25))
	var sun := DirectionalLight3D.new()
	var at := _arg("sun", "14,112").split_floats(",")
	sun.rotation_degrees = Vector3(-at[0], at[1], 0.0)
	sun.light_color = Color.html(String(sky["sun"]))
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 14.0
	stage.add_child(sun)
	var state := ShowState.of(sky, seed, float((spec["water"] as Dictionary)["level"]) * 0.01 if spec.has("water") else 0.0)
	state.stands = FarShade.picture(FarShade.of(land, none))
	state.wear(stage)
	state.cast_by(sun)
	state.tick(float(_arg("time", "10")))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.html(String(sky["horizon"]))
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.html(String(sky["fill"]))
	env.environment.ambient_light_energy = 0.8
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(env)
	var cam := Camera3D.new()
	cam.fov = float(_arg("lens", "58"))
	cam.near = 0.01
	cam.far = 200.0
	stage.add_child(cam)
	cam.make_current()
	var from := _places("from")
	var to := _places("to")
	var out := _arg("out", "dist/land_look/a")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	for k in from.size():
		cam.look_at_from_position(from[k], to[mini(k, to.size() - 1)])
		state.tick(float(_arg("time", "10")) + float(_arg("step", "0")) * k)
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		stage.get_texture().get_image().save_png("res://%s_%d.png" % [out, k])
	print("land_look_probe: wrote %d pictures to %s" % [from.size(), out])
	get_tree().quit(0)
