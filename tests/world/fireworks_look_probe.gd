extends Node

## Not a test. One shell of each kind a show of fireworks sends up (data/fireworks/, its shells data/shells/) side by side over a
## dark floor and photographed at moments, the sprites built and posed as FireworksPart builds and poses them, to look at.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/fireworks_look_probe.gd 120 [--out=dist/fireworks_look/p]
##       [--times=1,2.1,2.6,3.3,4.5] [--size=640x360] [--glow=1.8] [--size_cm=26] [--show=festive]
##
## Every shell is sent up at 0 s and bursts at about 2 s, 60 cm over the floor; each frame prints how many of its pixels are
## near white.

const DT := 1.0 / 30.0

var _args := {}


func _arg(key: String, otherwise: String) -> String:
	return String(_args.get(key, otherwise))


func _ready() -> void:
	for a in OS.get_cmdline_user_args() + OS.get_cmdline_args():
		if a.begins_with("--") and a.contains("="):
			_args[a.substr(2).get_slice("=", 0)] = a.get_slice("=", 1)
	_run.call_deferred()


func _run() -> void:
	var size := Vector2i(int(_arg("size", "640x360").get_slice("x", 0)), int(_arg("size", "640x360").get_slice("x", 1)))
	var stage := SubViewport.new()
	stage.size = size
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#010205")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#26325c")
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 1.1
	env.glow_strength = 1.05
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.85
	env.glow_hdr_scale = 2.2
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	var we := WorldEnvironment.new()
	we.environment = env
	stage.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 30.0
	cam.near = 0.02
	stage.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, 1.6, 3.4), Vector3(0.0, 0.55, 0.0))
	var floor := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(6.0, 6.0)
	floor.mesh = plane
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#30343e")
	floor.material_override = m
	stage.add_child(floor)
	var node := FireworksPart.sprites()
	stage.add_child(node)
	var light := OmniLight3D.new()
	stage.add_child(light)
	var values := Surroundings.values_of(Surroundings.element({"kind": "fireworks", "seed": 3}))
	values["glow"] = float(_arg("glow", "1.8"))
	values["show"] = _arg("show", Fireworks.SHOW)
	var show := Fireworks.show_of(values)
	(node.material_override as ShaderMaterial).set_shader_parameter("glow", float(values["glow"]))
	FireworksPart.told(node.material_override as ShaderMaterial, show)
	var shells: Array[Fireworks.Rocket] = []
	var colors := ["#ff3b3b", "#3bff6e", "#ffd23b", "#3b8cff", "#c05bff"]
	var kinds := Fireworks.shells_of(show)
	for k in kinds.size():
		var s := Fireworks.Rocket.new()
		s.shape = String((kinds[k] as Dictionary)["shell"])
		s.look = Fireworks.shell(s.shape)
		s.show = show
		s.form = k
		s.number = 0.137 * float(k + 1)
		s.radius = float(_arg("size_cm", "26")) * 0.005
		s.site = Vector3(-1.0 + 0.5 * float(k), 0.0, 0.0)
		s.at = s.site + Vector3(0.02, 0.6, 0.0)
		s.launch = 0.0
		s.burst = float(show["bursts"]["rise"]) * sqrt(0.6 / float(show["bursts"]["rise_to"]))
		s.life = float(s.look["life"])
		var both := Fireworks.colored(s.look, Color(colors[k % colors.size()]), Color(colors[(k + 2) % colors.size()]))
		s.color = both[0]
		s.color_2 = both[1]
		shells.append(s)
	print("fireworks_look_probe: they burst at %.2f s" % shells[0].burst)
	var out := _arg("out", "dist/fireworks_look/p")
	for want: String in _arg("times", "1,2.1,2.6,3.3,4.5").split(","):
		var t := float(want)
		var live := Fireworks.live(shells, t)
		FireworksPart.set_sprites(node, live, t)
		var lit := 0.0
		for s in live:
			if Fireworks.light_of(s, t) > lit:
				lit = Fireworks.light_of(s, t)
				light.position = s.at
				light.light_color = s.color
		light.light_energy = float(show["light"]["energy"]) * lit
		light.omni_range = 0.6 * float(show["light"]["reach"])
		for _i in 3:
			await get_tree().process_frame
		var img := stage.get_texture().get_image()
		var bright := 0
		for y in img.get_height():
			for x in img.get_width():
				var c := img.get_pixel(x, y)
				if minf(c.r, minf(c.g, c.b)) > 0.85:
					bright += 1
		var path := ProjectSettings.globalize_path("%s_t%04.1f.png" % [out, t])
		img.save_png(path)
		print("fireworks_look_probe: %d live, %d near-white pixels, wrote %s" % [live.size(), bright, path])
	get_tree().quit(0)
