extends "res://tests/check_case.gd"

## world_look_check - the look a 3D world is drawn in ([WorldLook]), in pixels: its ink ([InkSheet]) and its lens's flare
## ([LensFlare]).
##
##   tests/run_quiet.sh world_look_check
##
## `tests/run_quiet.sh -- res://tests/render/world_look_check.gd --keep` keeps its pictures as dist/world_look_*.png, to look at.
##
## Not `--headless`: every claim measures a rendered frame. A world of its own: a floor, a wall with its back to the sun, a box
## before the sky, blades a pixel or two across, and a bright sun hung over it.
##
## - As made the picture is the one with no sheets, bit for bit. Control: each dial up changes it.
## - Contours lie along the box against the sky, and leave the sky and the open floor as they were; blades are left almost bare.
## - A frame twice as large has as much ink in it, for its size.
## - Hatching lies in the shade and leaves what the sun lights; it stands on the wall: the eye moved by whole pixels, the picture
##   moves with it (control: held still over it, it does not match).
## - A flare is thrown clear across the frame from the sun, in its color; half of it with the sun half behind a wall, none with it
##   wholly behind, out of the frame or put out, and none in another view of the same world that looks away.

const SIZE := Vector2i(540, 960)
const WALL_Z := -4.0

var _stage: SubViewport
var _world: Node3D
var _cam: Camera3D
var _env := Environment.new()
var _sun: Node3D
var _screen: MeshInstance3D


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	_stand()
	var bare := await _seen()
	WorldLook.choose({})
	WorldLook.hang(_world, _env)
	var off := await _seen()
	_ok(bare.get_data() == off.get_data(), "as made the picture is the one with no sheets, bit for bit")
	await _check_contours(off)
	await _check_hatching(off)
	await _check_flare(off)
	WorldLook.choose({})
	_ok((await _seen()).get_data() == bare.get_data(), "back at none, the picture is as it was")
	print("world_look_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _stand() -> void:
	_stage = SubViewport.new()
	_stage.size = SIZE
	_stage.own_world_3d = true
	_stage.msaa_3d = Viewport.MSAA_4X
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_stage)
	_world = Node3D.new()
	_stage.add_child(_world)
	_env.background_mode = Environment.BG_COLOR
	_env.background_color = Color(0.45, 0.55, 0.7)
	_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env.ambient_light_color = Color.WHITE
	_env.ambient_light_energy = 0.4
	_cam = Camera3D.new()
	_cam.environment = _env
	_cam.position = Vector3(0.0, 1.0, 0.0)
	_cam.fov = 60.0
	_world.add_child(_cam)
	_cam.current = true
	var light := DirectionalLight3D.new()
	light.shadow_enabled = true
	light.directional_shadow_max_distance = 12.0
	_world.add_child(light)
	# (from behind the wall and over it: the wall's face is in its own shade)
	light.look_at_from_position(Vector3(0.0, 3.0, -3.0), Vector3.ZERO)
	_box(Vector3(0.0, -0.05, -5.0), Vector3(20.0, 0.1, 20.0))
	_box(Vector3(-0.7, 0.75, WALL_Z - 0.1), Vector3(1.2, 1.5, 0.2))
	_box(Vector3(0.75, 1.0, WALL_Z - 0.1), Vector3(0.5, 2.0, 0.2))
	for i in 12:
		_box(Vector3(-0.55 + 0.02 * i, 2.35, WALL_Z), Vector3(0.006, 0.5, 0.006))
	_sun = Node3D.new()
	_sun.add_to_group(LensFlare.SUNS)
	_sun.set_meta(&"color", Color(1.0, 0.5, 0.15))
	_sun.set_meta(&"radius", 0.25)
	_sun.set_meta(&"bright", 0.0)
	_sun.position = Vector3(0.7, 3.2, -6.0)
	_world.add_child(_sun)
	_screen = _box(Vector3(0.0, 0.0, 50.0), Vector3(3.0, 1.0, 0.02))


func _box(at: Vector3, size: Vector3) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	_world.add_child(m)
	return m


func _seen(of: SubViewport = null) -> Image:
	for _i in 3:
		await process_frame
	var img := (of if of != null else _stage).get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	return img


## Where world point [param p] is in the frame.
func _at(p: Vector3) -> Vector2i:
	return Vector2i(_cam.unproject_position(p))


## How much darker [param b] is than [param a] over [param r], on the mean (0 to 1; under 0 lighter).
func _darker(a: Image, b: Image, r: Rect2i) -> float:
	var sum := 0.0
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			sum += a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()
	return sum / float(r.get_area())


## [param img] kept to look at, where the run asks.
func _keep(img: Image, what: String) -> void:
	if OS.get_cmdline_user_args().has("--keep"):
		img.save_png("res://dist/world_look_%s.png" % what)


func _about(p: Vector3, reach: int) -> Rect2i:
	return Rect2i(_at(p) - Vector2i.ONE * reach, Vector2i.ONE * reach * 2)


func _check_contours(off: Image) -> void:
	WorldLook.choose({"contours": 0.6})
	var got := await _seen()
	_keep(got, "ink")
	var edge := _about(Vector3(0.5, 1.7, WALL_Z - 0.2), 4)
	# (across the edge, at every height of it: a pixel as dark as ink)
	var rows := 0
	for y in range(edge.position.y, edge.end.y):
		for x in range(edge.position.x, edge.end.x):
			if got.get_pixel(x, y).get_luminance() < 0.12:
				rows += 1
				break
	_ok(rows == edge.size.y, "a line of ink runs unbroken along a box against the sky (%d of %d)" % [rows, edge.size.y])
	var sky := _darker(off, got, Rect2i(20, 20, 200, 120))
	var ground := _darker(off, got, _about(Vector3(0.0, 0.0, -2.6), 20))
	_ok(sky == 0.0 and absf(ground) < 0.002, "the sky and the open floor are bare (%.4f, %.4f)" % [sky, ground])
	var blades := _darker(off, got, _about(Vector3(-0.44, 2.35, WALL_Z), 20))
	_ok(blades < 0.12, "blades are left nearly bare (%.3f)" % blades)
	var small := _darker(off, got, Rect2i(Vector2i.ZERO, SIZE))
	_stage.size = SIZE * 2
	var large := await _seen()
	WorldLook.choose({})
	var large_off := await _seen()
	var much := _darker(large_off, large, Rect2i(Vector2i.ZERO, SIZE * 2))
	_stage.size = SIZE
	_ok(small > 0.001 and absf(much / small - 1.0) < 0.25, "a frame twice the size has as much ink for its size (%.4f, %.4f)" % [
		small, much])


func _check_hatching(off: Image) -> void:
	WorldLook.choose({"hatching": 0.7})
	var got := await _seen()
	var wall := _about(Vector3(-0.7, 0.9, WALL_Z), 50)
	var lit := _about(Vector3(-0.35, 0.0, -1.95), 8)
	_ok(_darker(off, got, wall) > 0.04, "the wall in its own shade is hatched (%.3f)" % _darker(off, got, wall))
	_ok(absf(_darker(off, got, lit)) < 0.004, "the floor in the sun is not (%.4f)" % _darker(off, got, lit))
	var by := 7
	_cam.position.x += by * 2.0 * tan(deg_to_rad(30.0)) * -WALL_Z / SIZE.y
	var moved := await _seen()
	_cam.position.x = 0.0
	var with := 0.0
	var still := 0.0
	for y in range(wall.position.y, wall.end.y):
		for x in range(wall.position.x, wall.end.x):
			with += absf(got.get_pixel(x, y).get_luminance() - moved.get_pixel(x - by, y).get_luminance())
			still += absf(got.get_pixel(x, y).get_luminance() - moved.get_pixel(x, y).get_luminance())
	_ok(with < still * 0.25, "its strokes stand on the wall as the eye moves (%.1f off it, %.1f on the frame)" % [with, still])


func _check_flare(off: Image) -> void:
	WorldLook.choose({"flare": 0.8})
	_ok((await _seen()).get_data() == off.get_data(), "a sun put out throws nothing")
	_sun.set_meta(&"bright", 1.0)
	var got := await _seen()
	# (the far side of the middle from the sun, where the ghosts are)
	var s := _at(_sun.position)
	_keep(got, "flare")
	var far := Rect2i(SIZE - s - Vector2i.ONE * 90, Vector2i.ONE * 180).intersection(Rect2i(Vector2i.ZERO, SIZE))
	var whole := -_darker(off, got, far)
	_ok(whole > 0.004, "a sun in view throws its flare clear across the frame (%.4f)" % whole)
	var near := got.get_pixelv(s)
	_ok(near.r > near.b + 0.1, "in its own color (%s)" % near)
	_screen.position = Vector3(_sun.position.x + 1.5, _sun.position.y, -5.5)
	_screen.mesh.set(&"size", Vector3(3.0, 1.5, 0.02))
	# (the screen's near edge comes through the sun's middle as the eye sees it)
	_screen.position.x = _sun.position.x * (5.5 / 6.0) + 1.5
	_screen.position.y = 1.0 + (_sun.position.y - 1.0) * 5.5 / 6.0
	WorldLook.choose({})
	var half_off := await _seen()
	WorldLook.choose({"flare": 0.8})
	var half := -_darker(half_off, await _seen(), far)
	_ok(half > whole * 0.25 and half < whole * 0.75, "half behind a wall, about half (%.4f of %.4f)" % [half, whole])
	_screen.position.x = _sun.position.x * 5.5 / 6.0
	WorldLook.choose({})
	var behind_off := await _seen()
	WorldLook.choose({"flare": 0.8})
	_ok((await _seen()).get_data() == behind_off.get_data(), "wholly behind it, none")
	_screen.position = Vector3(0.0, 0.0, 50.0)
	var other := SubViewport.new()
	other.size = SIZE
	other.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	other.world_3d = _stage.find_world_3d()
	var away := Camera3D.new()
	away.environment = _env
	other.add_child(away)
	root.add_child(other)
	away.current = true
	away.rotation.y = PI
	var other_on := await _seen(other)
	var main_on := await _seen()
	WorldLook.choose({})
	_ok((await _seen(other)).get_data() == other_on.get_data() and main_on.get_data() == got.get_data(),
		"a second view that looks away has none, and the first keeps its own")
	other.queue_free()
	WorldLook.choose({"flare": 0.8})
	_sun.position.x += 6.0
	_ok((await _seen()).get_data() == off.get_data(), "out of the frame, none")
	_sun.set_meta(&"bright", 0.0)
