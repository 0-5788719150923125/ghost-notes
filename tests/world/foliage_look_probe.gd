extends SceneTree

## Not a test. Masses of leaves ([Crown]) side by side under an evening sky, drawn every way [TieredProps] draws one and at the
## size it is drawn that way: near (whole, 620 pixels tall), whole at 200, plain at 110, its shape at 44. For judging leaves
## without a city round them.
##
##   tests/run_quiet.sh -- res://tests/world/foliage_look_probe.gd --out dist/foliage.png [--things a,b (the library's or
##       data/props/common's names)] [--turn D] [--noon 1] [--only near,whole,plain,shape]

const WIDE := 1800
const ROWS := {"near": ["whole", 620], "whole": ["whole", 200], "plain": ["plain", 110], "shape": ["shape", 44]}
const GREENS := ["#3d5a34", "#4a6340", "#5a6b3c", "#4d6638"]


func _init() -> void:
	_run.call_deferred()


func _arg(key: String, fallback: String) -> String:
	var args := OS.get_cmdline_user_args()
	var i := args.find(key)
	return args[i + 1] if i >= 0 and i + 1 < args.size() else fallback


func _run() -> void:
	var names := _arg("--things", "tall ragged high-forest fir,broad old tree with leafy spray crowns,narrow upright poplar tree,"
		+ "low ragged bramble and nettle undergrowth heap").split(",")
	var built: Array[Dictionary] = []
	for name in names:
		var common: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/common/%s.prop.json" % name)) \
			if FileAccess.file_exists("res://data/props/common/%s.prop.json" % name) else null
		var e: Dictionary = common if common is Dictionary else ThingLibrary.read(name)
		if e.is_empty():
			print("foliage_look_probe: no thing called %s" % name)
			continue
		var safe := Props.sanitize({"things": [e["thing"]], "materials": e["materials"]}, ["#ffffff"])
		built.append(Props.build((safe["things"] as Array)[0], safe["materials"], 7, false, true))
	var only := _arg("--only", ",".join(PackedStringArray(ROWS.keys()))).split(",")
	var shots: Array[Image] = []
	for k in only:
		shots.append(await _row(built, String(ROWS[k][0]), int(ROWS[k][1])))
	var tall := 0
	for s in shots:
		tall += s.get_height()
	var all := Image.create(WIDE, tall, false, Image.FORMAT_RGB8)
	var y := 0
	for s in shots:
		s.convert(Image.FORMAT_RGB8)
		all.blit_rect(s, Rect2i(Vector2i.ZERO, s.get_size()), Vector2i(0, y))
		y += s.get_height()
	var out := _arg("--out", "dist/foliage.png")
	all.save_png(out)
	print("foliage_look_probe: %s" % out)
	for b in built:
		(b["node"] as Node).free()
	quit(0)


## The things [param built] in a row drawn as [param draw], the tallest [param px] pixels tall.
func _row(built: Array[Dictionary], draw: String, px: int) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(WIDE, int(px * 1.25))
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.positional_shadow_atlas_size = 4096
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var noon := _arg("--noon", "0") == "1"
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.45, 0.5) if not noon else Color(0.66, 0.76, 0.88)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.55, 0.8) if not noon else Color(0.75, 0.85, 1.0)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.light_color = Color(1.0, 0.72, 0.5) if not noon else Color(1.0, 0.96, 0.9)
	sun.light_energy = 1.6 if not noon else 2.2
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 400.0
	sun.rotation_degrees = Vector3(-24.0 if not noon else -55.0, 60.0, 0.0)
	vp.add_child(sun)
	var tallest := 0.0
	for b in built:
		tallest = maxf(tallest, (b["size"] as AABB).size.y)
	var tiers := WorldTiers.of("land").duplicate(true)
	tiers["draws"] = [{"draw": draw, "until": 0.0001, "shadows": true, "casts": "plain" if draw == "whole" else "shape"}]
	var x := 0.0
	var step := tallest * float(WIDE) / float(px) / float(maxi(built.size() * maxi(1, 620 / px), 1))
	var many := built.size() * maxi(1, 620 / px)
	var by: Array[InstancedProps.Copies] = []
	for b in built:
		by.append(InstancedProps.Copies.new())
	for i in many:
		var c := by[i % built.size()]
		c.add(Transform3D(Basis(Vector3.UP, deg_to_rad(float(_arg("--turn", "0"))) + float(i) * 0.7),
			Vector3(x - step * float(many - 1) * 0.5, 0.0, 0.0)), Color(GREENS[i % GREENS.size()]), 0.0,
				fposmod(float(i) * 0.618 + 0.1, 1.0))
		x += step
	for i in built.size():
		var faces := TieredProps.faces_of(built[i])
		if px == 110:
			print("foliage_look_probe: thing %d, %d faces" % [i, (faces["verts"] as PackedVector3Array).size() / 3])
		vp.add_child(TieredProps.drawn(built[i], faces, by[i], tiers))
	var cam := Camera3D.new()
	cam.fov = 20.0 * float(px) / 620.0
	cam.near = 0.01
	cam.far = 400.0
	vp.add_child(cam)
	var off := tallest * 1.25 * 0.5 / tan(deg_to_rad(cam.fov * 0.5))
	cam.look_at_from_position(Vector3(0.0, tallest * 0.5 + off * 0.2, off), Vector3(0.0, tallest * 0.5, 0.0))
	cam.current = true
	for _f in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img
