extends "res://tests/check_case.gd"

## ribbon_check - a ribbon's back drawn by the real renderer ([Ribbon], ribbon_back.gdshader): the grate another world is seen
## through. Needs a GPU.
##
## - Through it is the picture it is handed, as bright as it is, where this eye has it: red on the left of the picture is red on
##   the left of the frame, whichever way the face turns.
## - Its bars are in front of that: a grate hides some of it and not the rest.
## - CONTROL: handed no picture it is dark behind.
##
##   tests/run_quiet.sh -- res://tests/world/ribbon_check.gd

const SIZE := Vector2i(200, 160)
const BAND := {"width": 400, "thick": 4, "ahead": [{"length": 600, "bend": 60}], "behind": [{"length": 600, "bend": 60}]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var halves := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	halves.fill(Color.BLUE)
	halves.fill_rect(Rect2i(0, 0, 32, 64), Color.RED)
	var picture := ImageTexture.create_from_image(halves)
	var open := await _photo(picture, 0.0)
	_ok(_share(open, 0.25, true) > 0.9 and _share(open, 0.75, false) > 0.9,
		"through it is what it is handed, each side on its own (%.2f, %.2f)"
			% [_share(open, 0.25, true), _share(open, 0.75, false)])
	var barred := await _photo(picture, 3.0)
	var through := _share(barred, 0.25, true)
	_ok(through > 0.2 and through < 0.85, "its bars stand before it, and it is seen between them (%.2f of it)" % through)
	var dark := await _photo(null, 0.0)
	_ok(_share(dark, 0.25, true) < 0.02, "CONTROL: handed nothing, it is dark behind (%.2f)" % _share(dark, 0.25, true))
	print("ribbon_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## The back of a ribbon whose bars are [param bar] cm wide, seen from below with [param picture] behind it (null: none).
func _photo(picture: Texture2D, bar: float) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var face := MeshInstance3D.new()
	face.mesh = Ribbon.of(BAND).hull()["back"]
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/ribbon_back.gdshader")
	mat.set_shader_parameter("bar", bar)
	if picture != null:
		mat.set_shader_parameter("through", picture)
		mat.set_shader_parameter("seen", true)
	face.material_override = mat
	vp.add_child(face)
	var cam := Camera3D.new()
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0.0, -2.0, 0.0), Vector3.ZERO, Vector3.BACK)
	cam.current = true
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return img


## How much of a square about [param x] across the picture is red, or blue where not [param red].
static func _share(img: Image, x: float, red: bool) -> float:
	var cx := int(x * img.get_width())
	var cy := img.get_height() / 2
	var n := 0
	for dy in range(-24, 24):
		for dx in range(-24, 24):
			var c := img.get_pixel(cx + dx, cy + dy)
			if (c.r > 0.6 and c.b < 0.4) if red else (c.b > 0.6 and c.r < 0.4):
				n += 1
	return float(n) / float(48 * 48)
