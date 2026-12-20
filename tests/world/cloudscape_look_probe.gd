extends "res://tests/probe_case.gd"

## What a sky of cloud looks like and costs ([Cloudscape]), under the sky of an episode's file and with nothing else standing.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/cloudscape_look_probe.gd 60 --dir=<an episode's folder> \
##       [--falls="rain,amount=0.8;snow"] --skies="towers;heaps,scale=0.5,cover=1.2" [--views="yaw,pitch;..."] [--share=0.5] [--size=540x960] [--out=dist/sky_look/a]


func _ready() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.trim_prefix("--%s=" % key)
	return fallback


func _run() -> void:
	var size := _arg("size", "540x960")
	var stage := SubViewport.new()
	stage.size = Vector2i(int(size.get_slice("x", 0)), int(size.get_slice("x", 1)))
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var file := TrueLengths.read(_arg("dir", "").path_join("distributions.json")) as Dictionary
	var look := SkyLook.of(SkyField.sanitize((file["seen"] as Dictionary)["sky"])).at(float(_arg("share", "0.5")))
	var behind := ShaderMaterial.new()
	stage.add_child(SkyLook.quad(behind))
	look.draw(behind, 5)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	stage.add_child(env)
	var took := Time.get_ticks_msec()
	Cloudscape.noise()
	print("cloudscape_look_probe: its noise %d ms" % (Time.get_ticks_msec() - took))
	var els: Array = []
	for said in _arg("skies", "broken").split(";", false):
		var el := {"kind": "cloudscape", "seed": 11 + els.size(), "shape": said.get_slice(",", 0)}
		for part in said.split(",").slice(1):
			el[part.get_slice("=", 0)] = float(part.get_slice("=", 1))
		els.append(el)
	var skies := Cloudscape.of(Surroundings.sanitize({"elements": els}))
	print("cloudscape_look_probe: %d skies" % skies.size())
	for k in skies.size():
		var mat := ShaderMaterial.new()
		mat.render_priority = CloudscapePart.PRIORITY + k
		mat.set_shader_parameter("billows", Cloudscape.noise())
		mat.set_shader_parameter("gather", Cloudscape.gather())
		Cloudscape.tell(mat, skies[k], 0.1)
		Cloudscape.light(mat, look)
		mat.set_shader_parameter("clock", float(_arg("time", "10")))
		stage.add_child(SkyLook.quad(mat, Cloudscape.SHADER))
	for said in _arg("falls", "").split(";", false):
		var v := {"kind": "falling", "seed": 21, "what": said.get_slice(",", 0)}
		for part in said.split(",").slice(1):
			v[part.get_slice("=", 0)] = float(part.get_slice("=", 1))
		var f := Falling.of(Surroundings.sanitize({"elements": [v]}))[0]
		var nodes: Array[GeometryInstance3D] = [Falling.curtains(f, 100.0)]
		for k in Falling.BOXES.size():
			nodes.append(Falling.drops(f, k, 100.0))
		for k in nodes.size():
			var m := nodes[k].material_override as ShaderMaterial
			m.render_priority = FallingPart.PRIORITY - int(k == 0)
			m.set_shader_parameter("clock", float(_arg("time", "10")))
			m.set_shader_parameter("eye", Vector3(0.0, 0.6, 0.0))
			m.set_shader_parameter("lit", FallingPart.light_of(look, 0.0))
			m.set_shader_parameter("shows", f.far * (0.3 + f.amount * 0.7) if k == 0 else 1.0)
			m.set_shader_parameter("wind", Vector2(0.012, 0.0))
			m.set_shader_parameter("lean", Vector2(0.15, 0.0))
			m.set_shader_parameter("share", f.share(maxi(k - 1, 0)))
			stage.add_child(nodes[k])
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(300.0, 300.0)
	ground.mesh = plane
	var dull := StandardMaterial3D.new()
	dull.albedo_color = Color(0.1, 0.13, 0.1)
	dull.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground.material_override = dull
	stage.add_child(ground)
	for k in 40:
		var block := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.3, 0.25 + 0.5 * float((k * 37) % 10) / 10.0, 0.3)
		block.mesh = box
		block.position = Vector3(float((k * 53) % 23) - 11.0, 0.2, float((k * 29) % 19) * -0.8 - 1.0) * 0.8
		block.material_override = dull
		stage.add_child(block)
	var cam := Camera3D.new()
	cam.fov = float(_arg("lens", "58"))
	cam.far = 400.0
	cam.position = Vector3(0.0, 0.6, 0.0)
	stage.add_child(cam)
	cam.make_current()
	RenderingServer.viewport_set_measure_render_time(stage.get_viewport_rid(), true)
	var out := _arg("out", "dist/sky_look/a")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out.get_base_dir()))
	var views := _arg("views", "0,12;90,12;180,12;270,12").split(";", false)
	for k in views.size():
		cam.rotation_degrees = Vector3(float(views[k].get_slice(",", 1)), float(views[k].get_slice(",", 0)), 0.0)
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("cloudscape_look_probe: %s drawn in %.1f ms" % [views[k], RenderingServer.viewport_get_measured_render_time_gpu(
			stage.get_viewport_rid())])
		stage.get_texture().get_image().save_png("res://%s_%d.png" % [out, k])
	get_tree().quit(0)
