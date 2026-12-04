extends SceneTree

## A leaf turned from its light is dim, never black ([PaperLight]): some of the light on its other side comes through. Seen
## edge-on, a black side reads as a slit cut in the page behind it. A pop-up piece's card passes none ([constant
## PopupPart.THROUGH]): what came through would lay the shadows on its printed side over its blank back. Held for a pop-up
## book's piece ([constant PopupPart.PIECE_SHADER], one panel standing on a page, as a sheet passing [constant SHEET] would
## be lit) and a book's leaf ([constant BoundBookPart.LEAF_SHADER], standing mid-turn), each under one lamp and no other light:
##
##   - Seen from the side away from the lamp, it is lit (its middle over [constant LIT_LEAST]); the control, the same with
##     nothing passing through (`through` 0), is black (under [constant DARK_MOST]) - as a piece's own card is.
##   - Seen from the lamp's side, what passes through changes nothing: the same picture with and without it (each pixel
##     within [constant FACE_MOST] of 255).
##
## And the letters a page lights as they are said ([method BookPagePart.draw_glow], a leaf's `front_glow`), on a leaf facing its
## lamp:
##
##   - Under an orange lamp a lit letter keeps its hue (teal: more blue than red); the control, the same ink with no picture
##     of lit letters, is turned by the lamp (more red than blue).
##     A grey one is as bright as grey ink there, without the lamp's color.
##   - With no light at all it shines of its own, in its hue; the control, `glow` 0, is black.
##
##   tests/run_quiet.sh popup_light_check
##
## A real renderer (xvfb), no window on screen.

const W := 240
const H := 240
const LIT_LEAST := 0.05
## What a sheet of paper passes, for the piece's shader held as one.
const SHEET := 0.3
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
	await _hold("a pop-up piece", PopupPart._panel_mesh(PackedFloat32Array([0.0, 1.0])), _piece(), SHEET,
		Vector3(0.5, 0.3, 0.0), Vector3(0.0, 0.0, 1.0))
	var card := _piece()
	card.set_shader_parameter("through", PopupPart.THROUGH)
	var back := (await _shoot(PopupPart._panel_mesh(PackedFloat32Array([0.0, 1.0])), card, Vector3(0.5, 0.3, 0.0),
		Vector3(0.0, 0.0, 1.0), -1.0)).get_pixel(W / 2, H / 2).get_luminance()
	_ok(back < DARK_MOST, "a pop-up piece's own card passes none of its lamp to its back: %.4f there" % back)
	await _hold("a leaf mid-turn", BoundBookPart.leaf_mesh(1.0, 0.0), _leaf(), BoundBookPart.LEAF_THROUGH,
		Vector3(0.0, 0.5, 0.0), Vector3(1.0, 0.0, 0.0))
	await _lit_letters()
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


## A leaf printed all over in a lit letter's ink, facing its lamp: its hue kept under a colored lamp, and seen with no light.
func _lit_letters() -> void:
	var teal := Color(0.25, 0.45, 0.55)
	var orange := Color(1.0, 0.45, 0.15)
	var mid := Vector3(0.0, 0.5, 0.0)
	var out := Vector3(1.0, 0.0, 0.0)
	var mesh := BoundBookPart.leaf_mesh(1.0, 0.0)
	var plain := _leaf()
	plain.set_shader_parameter("front", _card(teal))
	plain.set_shader_parameter("back", _card(teal))
	plain.set_shader_parameter("glow", 0.0)
	var lit := plain.duplicate() as ShaderMaterial
	lit.set_shader_parameter("front_glow", _card(teal))
	lit.set_shader_parameter("back_glow", _card(teal))
	var kept := (await _shoot(mesh, lit, mid, out, 1.0, orange, 1.0)).get_pixel(W / 2, H / 2)
	var turned := (await _shoot(mesh, plain, mid, out, 1.0, orange, 1.0)).get_pixel(W / 2, H / 2)
	_ok(kept.b > kept.r * 1.5 and kept.get_luminance() > 0.05, "a lit letter under an orange lamp keeps its hue: %s" % kept)
	_ok(turned.r > turned.b, "control: the same ink with no lit letters is turned by the lamp: %s" % turned)
	# as bright as the lamp is: a grey letter is lit as grey ink is, less the lamp's color
	var grey := _card(Color(0.5, 0.5, 0.5))
	for m in [plain, lit]:
		(m as ShaderMaterial).set_shader_parameter("front", grey)
		(m as ShaderMaterial).set_shader_parameter("back", grey)
	var grey_kept := (await _shoot(mesh, lit, mid, out, 1.0, orange, 1.0)).get_pixel(W / 2, H / 2).srgb_to_linear()
	var grey_turned := (await _shoot(mesh, plain, mid, out, 1.0, orange, 1.0)).get_pixel(W / 2, H / 2).srgb_to_linear()
	_ok(absf(grey_kept.get_luminance() - grey_turned.get_luminance()) < 0.05 * grey_turned.get_luminance()
		and absf(grey_kept.r - grey_kept.b) < 0.01,
		"a grey lit letter is as bright as grey ink under the lamp, without its color (%.3f, %.3f)"
		% [grey_kept.get_luminance(), grey_turned.get_luminance()])
	for m in [plain, lit]:
		(m as ShaderMaterial).set_shader_parameter("front", _card(teal))
		(m as ShaderMaterial).set_shader_parameter("back", _card(teal))
	var none := (await _shoot(mesh, lit, mid, out, 1.0, orange, 0.0)).get_pixel(W / 2, H / 2)
	lit.set_shader_parameter("glow", 0.2)
	var shines := (await _shoot(mesh, lit, mid, out, 1.0, orange, 0.0)).get_pixel(W / 2, H / 2)
	_ok(shines.get_luminance() > 0.05 and shines.b > shines.r * 1.5, "with no light a lit letter shines in its hue: %s" % shines)
	_ok(none.get_luminance() < DARK_MOST, "control: with no glow it is black there: %.4f" % none.get_luminance())


## A plain pale card for a picture.
func _pale() -> Texture2D:
	return _card(Color(0.9, 0.88, 0.82))


## A plain card of [param color].
func _card(color: Color) -> Texture2D:
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(color)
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
## ([param cam] 1) or the other (-1): the picture. The lamp is white at [constant LAMP] unless [param color] and [param energy]
## say.
func _shoot(mesh: Mesh, mat: ShaderMaterial, mid: Vector3, out: Vector3, cam: float, color := Color.WHITE,
		energy := LAMP) -> Image:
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
	lamp.light_energy = energy
	lamp.light_color = color
	lamp.position = mid + out * 0.5 + Vector3(0.0, 0.3, 0.0)
	world.add_child(lamp)
	for i in 6:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	return img
