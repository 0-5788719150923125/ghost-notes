extends SceneTree

## Not a test (asserts nothing): a character's painting in the wind ([CelPuppet], shaders/cel_sway.gdshader), written as one
## picture to judge by looking - the painting as it is, the painting with its wind mask laid over it in red, and four frames
## across a gust of a set's air (data/figures/sticker_book.json `airs`, [SetAir]). The bank is read where it lies; nothing is
## written but the picture. Look at it on a copy of a bank cut again with masks, never by cutting the kept one.
##
##   env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 1280x1024x24" nice -n 19 godot --path . \
##       --log-file /scratch/sway.log --audio-driver Dummy --script tests/stage/cel_sway_probe.gd -- --bank /scratch/NAME/poses \
##       --out /scratch/sway.png [--pose stand] [--air windy] [--face left]

const TALL := 900.0
const MARGIN := 40.0
const MASK_RED := 0.75


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := _args()
	var bank := PoseBank.read_now(String(args.get("bank", "")))
	if not bank.ok():
		print("cel_sway_probe: ", bank.error)
		quit(1)
		return
	var key := bank.shown(String(args.get("pose", "stand")))
	var c: Dictionary = bank.cels[key]
	if String(c.get("sway", "")).is_empty():
		print("cel_sway_probe: %s has no wind mask: cut its bank again" % key)
		quit(1)
		return
	var air := SetAir.of(CutoutWords.AIRS[Registry.key_in(CutoutWords.AIRS, args.get("air", "windy"), CutoutWords.AIR)], 1, 0)
	# ...four moments across its first gust: rising, at its peak, falling, nearly gone
	var starts: PackedFloat32Array = air.plan["starts"]
	var t0 := float(starts[0]) if not starts.is_empty() else 0.0
	var rise := float((air.plan["rises"] as PackedFloat32Array)[0]) if not starts.is_empty() else 1.0
	var fall := float((air.plan["falls"] as PackedFloat32Array)[0]) if not starts.is_empty() else 1.0
	var times := [t0 + rise * 0.5, t0 + rise, t0 + rise + fall * 0.35, t0 + rise + fall * 0.8]
	var img: Image = bank.images[String(c["image"])]
	var k := TALL / bank.tall / float(c.get("scale", 1.0))
	var cell := Vector2(img.get_width() * k + MARGIN * 2.0, img.get_height() * k + MARGIN * 2.0 + 30.0).ceil()
	var vp := SubViewport.new()
	vp.size = Vector2i(int(cell.x * 6.0), int(cell.y))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color(0.9, 0.88, 0.84)
	bg.size = Vector2(vp.size)
	vp.add_child(bg)
	var ground: Vector2 = c["ground"]
	for i in 6:
		var corner := Vector2(cell.x * i, 0.0)
		var feet := corner + Vector2(MARGIN + ground.x * k, MARGIN + ground.y * k)
		var label := Label.new()
		label.position = corner + Vector2(10, cell.y - 28.0)
		label.add_theme_color_override("font_color", Color(0.15, 0.12, 0.1))
		vp.add_child(label)
		if i == 1:
			var over := Sprite2D.new()
			over.centered = false
			over.texture = ImageTexture.create_from_image(_masked(img, bank.images[String(c["sway"])]))
			over.scale = Vector2(k, k)
			over.position = corner + Vector2(MARGIN, MARGIN)
			vp.add_child(over)
			label.text = "%s: its wind mask in red" % key
			continue
		var puppet := CelPuppet.new(bank)
		vp.add_child(puppet.build())
		var p := CartoonKeys.Pose.new()
		p.pose = key
		p.facing = String(args.get("face", "right"))
		if i >= 2:
			var t := float(times[i - 2])
			air.blow(puppet, t)
			label.text = "t %.1f s, wind %.2f" % [t, puppet.wind]
		else:
			label.text = "%s as painted" % key
		if p.facing == "left":
			feet.x = corner.x + MARGIN + (img.get_width() - ground.x) * k
		puppet.pose(p, feet, TALL)
	for n in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var out := String(args.get("out", OS.get_cache_dir().path_join("cel_sway.png")))
	vp.get_texture().get_image().save_png(out)
	print("cel_sway_probe: wrote ", out)
	quit(0)


# Painting [param img] with wind mask [param mask] laid over it in red, as much as the mask gives.
func _masked(img: Image, mask: Image) -> Image:
	var out := img.duplicate() as Image
	if out.is_compressed():
		out.decompress()
	out.clear_mipmaps()
	out.convert(Image.FORMAT_RGBA8)
	var m := mask.duplicate() as Image
	m.clear_mipmaps()
	for y in out.get_height():
		for x in out.get_width():
			var a := m.get_pixel(x, y).r * MASK_RED
			var px := out.get_pixel(x, y)
			out.set_pixel(x, y, Color(lerpf(px.r, 1.0, a), lerpf(px.g, 0.0, a), lerpf(px.b, 0.0, a), px.a))
	return out


func _args() -> Dictionary:
	var out := {}
	var a := OS.get_cmdline_user_args()
	var i := 0
	while i < a.size():
		if a[i].begins_with("--") and i + 1 < a.size():
			out[a[i].trim_prefix("--")] = a[i + 1]
			i += 2
		else:
			i += 1
	return out
