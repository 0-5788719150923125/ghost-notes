extends SceneTree

## ghost_sides_check - the ghost beside a portrait picture ([GhostSides], shaders/ghost_sides.gdshader). Needs a GPU.
##
##   tests/run_quiet.sh ghost_sides_check
##   xvfb-run -a godot --path . --script tests/show/ghost_sides_check.gd -- --view=wide.png --out=look.png   (to look)
##
## - Views that change, a bright disc past the frame's left side among speckles drawn anew each time, draw white there, near the
##   frame (control: black views draw nothing there).
## - What moves drives it: the same disc in one view that never changes draws nothing (control: the changing views above).
## - Nothing is drawn on the picture itself.
## - Under a picture gone black it is black (control: the same views beside a lit one).
## - A second of the same movement is as strong seen sixty times a second, a render's way, as seen eight, the live viewer's
##   (control: half the movement is weaker).
## - What [GhostEye] sees is what the card holds after its first view, in one process as a render has it (control: the same views
##   put on the card as they are handed on are lost, so the holding matters).
## With --view, a wide still is shown as the view and the room written to --out, to be looked at.

const ROOM := Vector2i(960, 540)

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _arg(key: String) -> String:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % key):
			return a.substr(key.length() + 3)
	return ""


# A view the size GhostEye draws: black, or speckled with [param seed] above 0, a disc of light at [param at] (a share of it) when
# given.
func _view(at := Vector2(-1, -1), seed := 0) -> Image:
	var image := Image.create(GhostEye.SIZE.x, GhostEye.SIZE.y, false, Image.FORMAT_L8)
	if seed > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed
		for i in 3000:
			image.set_pixel(rng.randi_range(0, GhostEye.SIZE.x - 1), rng.randi_range(0, GhostEye.SIZE.y - 1),
				Color(0.5, 0.5, 0.5))
	if at.x >= 0.0:
		var c := at * Vector2(GhostEye.SIZE)
		for y in GhostEye.SIZE.y:
			for x in GhostEye.SIZE.x:
				if Vector2(x, y).distance_to(c) < 18.0:
					image.set_pixel(x, y, Color.WHITE)
	return image


# The room drawn with [param views] taken in turn as what lies past the sides.
func _room(views: Array[Image], light := 1.0) -> Image:
	var vp := SubViewport.new()
	vp.size = ROOM
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.size = Vector2(ROOM)
	vp.add_child(black)
	var sides := GhostSides.new()
	vp.add_child(sides)
	sides.light = light
	get_root().add_child(vp)
	var tall := float(ROOM.y)
	var wide := roundf(tall * 9.0 / 16.0)
	sides.place(Rect2(Vector2.ZERO, Vector2(ROOM)), Rect2(Vector2((ROOM.x - wide) * 0.5, 0.0), Vector2(wide, tall)))
	for i in 50:
		sides.take(views[i % views.size()])
		sides._process(GhostSides.APART_S)
		await process_frame
	var got := vp.get_texture().get_image()
	vp.queue_free()
	return got


# How strong a bar crossing the view is after two seconds: [param speed] of its width a second, a view every [param late] frames
# of sixty a second.
func _strength(speed: float, late: int) -> float:
	var sides := GhostSides.new()
	for i in 120:
		if i % late == 0:
			var image := Image.create(GhostEye.SIZE.x, GhostEye.SIZE.y, false, Image.FORMAT_L8)
			image.fill_rect(Rect2i(int(i / 60.0 * speed * GhostEye.SIZE.x), 0, 90, GhostEye.SIZE.y), Color.WHITE)
			sides.take(image)
		sides._process(1.0 / 60.0)
	var got := sides.strength
	sides.free()
	return got


# A stage with a white box crossing it, seen by a GhostEye every frame: how far what the card holds at the end is from the last
# view taken ([0]), and from the first ([1]) - by [GhostSides], or, [param at_once], put on the card as each is handed on.
func _followed(at_once: bool) -> Vector2:
	var stage := SubViewport.new()
	stage.size = Vector2i(270, 480)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0, 5)
	stage.add_child(cam)
	var box := MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	stage.add_child(box)
	get_root().add_child(stage)
	cam.make_current()
	Graphics.bind_stage(stage)
	var sides := GhostSides.new()
	get_root().add_child(sides)
	var views: Array[Image] = []
	var plain: Array[ImageTexture] = []
	var eye := GhostEye.new(func(image: Image) -> void:
		views.append(image)
		if not at_once:
			sides.take(image)
		elif plain.is_empty():
			plain.append(ImageTexture.create_from_image(image))
		else:
			plain[0].update(image), func() -> bool: return true)
	eye.every = 0.0
	get_root().add_child(eye)
	for i in 60:
		box.position.x = -3.0 + 6.0 * i / 60.0
		await process_frame
	for i in 8:
		await process_frame
	var held: ImageTexture = plain[0] if at_once else sides.get("_texture")
	var on_card := held.get_image().get_data()
	var got := Vector2(GhostSides.changed(on_card, views[-1].get_data()), GhostSides.changed(on_card, views[0].get_data()))
	for node: Node in [eye, sides, stage]:
		node.queue_free()
	await process_frame
	return got


func _brightest(image: Image, rect: Rect2i) -> float:
	var most := 0.0
	for y in range(rect.position.y, rect.end.y, 2):
		for x in range(rect.position.x, rect.end.x, 2):
			most = maxf(most, image.get_pixel(x, y).get_luminance())
	return most


func _run() -> void:
	var view_path := _arg("view")
	if not view_path.is_empty():
		var still := Image.load_from_file(view_path)
		still.resize(GhostEye.SIZE.x, GhostEye.SIZE.y, Image.INTERPOLATE_BILINEAR)
		still.convert(Image.FORMAT_L8)
		var shifted := still.duplicate() as Image
		shifted.blit_rect(still, Rect2i(Vector2i.ZERO, still.get_size() - Vector2i(3, 2)), Vector2i(3, 2))
		var looked := await _room([still, shifted] as Array[Image])
		looked.save_png(_arg("out"))
		print("  wrote " + _arg("out"))
	var wide := roundf(ROOM.y * 9.0 / 16.0)
	var left := int((ROOM.x - wide) * 0.5)
	# the frame's left edge in the view is at 0.5 - (9/16)/(16/9)/2 of its width; the disc a little past it
	var edge := 0.5 - (9.0 / 16.0) / (16.0 / 9.0) * 0.5
	var at := Vector2(edge - 0.05, 0.3)
	var lit := await _room([_view(at, 1), _view(at, 2), _view(at, 3)] as Array[Image])
	var dark := await _room([_view()] as Array[Image])
	var still := await _room([_view(at)] as Array[Image])
	var gone := await _room([_view(at, 1), _view(at, 2), _view(at, 3)] as Array[Image], 0.0)
	var near := Rect2i(left - 80, 100, 80, 120)
	_ok(_brightest(lit, near) > 0.15, "a disc past the left side draws white beside the frame (%.2f)" % _brightest(lit, near))
	_ok(_brightest(dark, near) < 0.02, "control: a black view draws nothing there (%.2f)" % _brightest(dark, near))
	_ok(_brightest(gone, near) < 0.02, "beside a picture gone black it is black (%.2f)" % _brightest(gone, near))
	_ok(_brightest(still, near) < 0.02, "a view that never changes draws nothing (%.2f)" % _brightest(still, near))
	_ok(_brightest(lit, Rect2i(left, 0, int(wide), ROOM.y)) < 0.02, "nothing is drawn on the picture")
	var often := _strength(0.3, 1)
	var seldom := _strength(0.3, 8)
	var slower := _strength(0.15, 1)
	_ok(absf(often - seldom) < 0.08 and often > 0.2,
		"as strong seen every frame as eight times a second (%.2f, %.2f)" % [often, seldom])
	_ok(slower < often - 0.08, "control: half the movement is weaker (%.2f)" % slower)
	var kept := await _followed(false)
	_ok(kept.x < 0.001 and kept.y > 0.005, "the card holds the last view, not the first (%.4f from the last, %.4f from the first)"
		% [kept.x, kept.y])
	var lost := await _followed(true)
	_ok(lost.x > 0.005, "control: put there as it is handed on, a view is lost (%.4f from the last)" % lost.x)
	print("ghost_sides_check: %s" % ("PASS" if _fails == 0 else "FAIL (%d)" % _fails))
	quit(1 if _fails > 0 else 0)
