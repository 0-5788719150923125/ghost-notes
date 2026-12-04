extends SceneTree

## A card or a leaf turned from its light is dim, never black ([PaperLight]): some of the light on its other side comes through.
## Seen edge-on, a black side reads as a slit cut in the page behind it. Held for a pop-up book's piece ([constant
## PopupPart.PIECE_SHADER], one panel standing on a page) and a book's leaf ([constant BoundBookPart.LEAF_SHADER], standing
## mid-turn), each under one lamp and no other light:
##
##   - Seen from the side away from the lamp, it is lit (its middle over [constant LIT_LEAST]); the control, the same with
##     nothing passing through (`through` 0), is black (under [constant DARK_MOST]).
##   - Seen from the lamp's side, what passes through changes nothing: the same picture with and without it (each pixel
##     within [constant FACE_MOST] of 255).
##
##   tests/run_quiet.sh popup_light_check
##
## A real renderer (xvfb), no window on screen.

const W := 240
const H := 240
const LIT_LEAST := 0.05
const DARK_MOST := 0.002
const FACE_MOST := 2.0
## The lamp's energy: low enough that the side it lights is short of white, where two pictures can be told apart.
const LAMP := 0.3

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	print("  (renderer: %s)" % RenderingServer.get_video_adapter_name())
	# a piece: one panel standing on the right page, across z = 0; a leaf: standing on the spine, across x = 0
	await _hold("a pop-up piece", PopupPart._panel_mesh(PackedFloat32Array([0.0, 1.0])), _piece(), PopupPart.THROUGH,
		Vector3(0.5, 0.3, 0.0), Vector3(0.0, 0.0, 1.0))
	await _hold("a leaf mid-turn", BoundBookPart.leaf_mesh(1.0, 0.0), _leaf(), BoundBookPart.LEAF_THROUGH,
		Vector3(0.0, 0.5, 0.0), Vector3(1.0, 0.0, 0.0))
	print("popup_light_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## [param what] ([param mesh] in [param mat], its middle at [param mid], facing along [param out]) with the lamp on one side:
## lit through from the other, black there with nothing passing, and the same on the lamp's side either way.
func _hold(what: String, mesh: Mesh, mat: ShaderMaterial, through: float, mid: Vector3, out: Vector3) -> void:
	mat.set_shader_parameter("through", through)
	var away := await _shoot(mesh, mat, mid, out, -1.0)
	var face := await _shoot(mesh, mat, mid, out, 1.0)
	mat.set_shader_parameter("through", 0.0)
	var away_none := await _shoot(mesh, mat, mid, out, -1.0)
	var face_none := await _shoot(mesh, mat, mid, out, 1.0)
	var lit := away.get_pixel(W / 2, H / 2).get_luminance()
	var dark := away_none.get_pixel(W / 2, H / 2).get_luminance()
	_ok(lit > LIT_LEAST, "%s turned from its lamp is lit through: %.4f at its middle" % [what, lit])
	_ok(dark < DARK_MOST, "the control (nothing passing through it) is black there: %.4f" % dark)
	var most := 0.0
	for y in range(0, H, 2):
		for x in range(0, W, 2):
			var ca := face.get_pixel(x, y)
			var cb := face_none.get_pixel(x, y)
			most = maxf(most, maxf(absf(ca.r - cb.r), maxf(absf(ca.g - cb.g), absf(ca.b - cb.b))) * 255.0)
	var mid_lit := face.get_pixel(W / 2, H / 2).get_luminance()
	_ok(most <= FACE_MOST and mid_lit > 0.1 and mid_lit < 0.95,
		"%s on its lamp's side is the same with and without it: at most %.1f of 255 apart (its middle %.2f)"
		% [what, most, mid_lit])


## A plain pale card for a picture.
func _pale() -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.9, 0.88, 0.82))
	return ImageTexture.create_from_image(img)


## One panel of a piece standing straight up on the right page, 0.2 to 0.8 from the spine, as [method PopupPart._stand] hands it.
func _piece() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = PopupPart.PIECE_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var feet := PackedVector3Array([Vector3(0.2, 0.0, 1.0), Vector3(0.8, 0.0, 1.0)])
	while feet.size() < 12:
		feet.append(Vector3.ZERO)
	mat.set_shader_parameter("tex", _pale())
	mat.set_shader_parameter("foot", feet)
	mat.set_shader_parameter("page_l", Vector3(-1.0, 0.0, 0.0))
	mat.set_shader_parameter("org_l", Vector3.ZERO)
	mat.set_shader_parameter("page_r", Vector3(1.0, 0.0, 0.0))
	mat.set_shader_parameter("org_r", Vector3.ZERO)
	mat.set_shader_parameter("dip_l", Vector3.ZERO)
	mat.set_shader_parameter("dip_r", Vector3.ZERO)
	mat.set_shader_parameter("crease", Vector3(0.0, 1.0, 0.0))
	mat.set_shader_parameter("height", 0.6)
	mat.set_shader_parameter("whole", 1.0)
	return mat


## A leaf standing upright on the spine, half way through its turn, plain paper on both sides.
func _leaf() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = BoundBookPart.LEAF_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("front", _pale())
	mat.set_shader_parameter("back", _pale())
	mat.set_shader_parameter("has_back", 1.0)
	mat.set_shader_parameter("angle", PI * 0.5)
	mat.set_shader_parameter("lift", 0.0)
	mat.set_shader_parameter("page_h", 1.0)
	return mat


## [param mesh] in [param mat] under one lamp out along [param out] from its middle [param mid], seen from the lamp's side
## ([param cam] 1) or the other (-1): the picture.
func _shoot(mesh: Mesh, mat: ShaderMaterial, mid: Vector3, out: Vector3, cam: float) -> Image:
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_root().add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.BLACK
	env.ambient_light_energy = 0.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var c := Camera3D.new()
	c.fov = 40.0
	c.environment = env
	world.add_child(c)
	c.look_at_from_position(mid + out * 1.6 * cam, mid, Vector3.UP)
	var thing := MeshInstance3D.new()
	thing.mesh = mesh
	thing.material_override = mat
	thing.custom_aabb = AABB(Vector3(-2.0, -2.0, -2.0), Vector3(4.0, 4.0, 4.0))
	world.add_child(thing)
	var lamp := OmniLight3D.new()
	lamp.omni_range = 4.0
	lamp.light_energy = LAMP
	lamp.position = mid + out * 0.5 + Vector3(0.0, 0.3, 0.0)
	world.add_child(lamp)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img
