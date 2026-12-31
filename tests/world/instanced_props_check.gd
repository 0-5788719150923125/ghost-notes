extends "res://tests/check_case.gd"

## instanced_props_check - one built prop drawn many times by the real renderer ([InstancedProps], prop.gdshader's instanced
## path). Needs a GPU.
##
## - The MultiMesh holds what the buffer says: each copy's transform and its numbers read back as set.
## - The prop shader compiles with its instanced path, and each copy is tinted its own: of two white blocks side by side, one
##   tinted red is red and one tinted green is green (CONTROL: drawn untinted, both are grey-white).
## - A copy's glow lights it from inside: in the dark, the copy given glow is bright and its neighbor given none stays dark.
## - A `struck` coin's face is drawn by its copy's own number: two of one coin are nothing alike (CONTROL: two of one number are
##   the same, and one with no texture is the same whatever its number).
##
##   tests/run_quiet.sh -- res://tests/world/instanced_props_check.gd

const SIZE := Vector2i(160, 90)
const STUFF := {"white": {"kind": "painted", "color": "#ffffff", "polish": 0.0}}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var safe := Props.sanitize({"things": [{"name": "block", "parts": [
		{"shape": "box", "size": [40, 40, 40], "material": "white"}]}], "materials": STUFF}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 1)
	var two := InstancedProps.Copies.new()
	two.add(Transform3D(Basis.IDENTITY, Vector3(-0.35, -0.2, 0.0)), Color("#ff2020"), 0.0, 0.1)
	two.add(Transform3D(Basis.IDENTITY, Vector3(0.35, -0.2, 0.0)), Color("#20ff20"), 0.0, 0.7)
	var node := InstancedProps.drawn(built, two, false)
	var mm := (node.get_child(0) as MultiMeshInstance3D).multimesh
	_ok(mm.get_instance_transform(1).origin.is_equal_approx(Vector3(0.35, -0.2, 0.0))
		and int(mm.get_instance_custom_data(0).r) == 0xff2020 and is_equal_approx(mm.get_instance_custom_data(1).b, 0.7),
		"the MultiMesh holds each copy's transform and numbers as set")
	var lit := await _photo(node, true)
	var left := _mean(lit, 0.3)
	var right := _mean(lit, 0.7)
	_ok(left.r > left.g * 2.0 and right.g > right.r * 2.0, "each copy is its own tint (left %s, right %s)" % [left, right])
	var plain := InstancedProps.Copies.new()
	plain.add(Transform3D(Basis.IDENTITY, Vector3(-0.35, -0.2, 0.0)))
	plain.add(Transform3D(Basis.IDENTITY, Vector3(0.35, -0.2, 0.0)))
	var grey := await _photo(InstancedProps.drawn(built, plain, false), true)
	var gl := _mean(grey, 0.3)
	_ok(absf(gl.r - gl.g) < 0.05 and gl.r > 0.2, "CONTROL: untinted, a copy is grey-white (%s)" % gl)
	var glowing := InstancedProps.Copies.new()
	glowing.add(Transform3D(Basis.IDENTITY, Vector3(-0.35, -0.2, 0.0)), Color("#ff40c0"), 2.0)
	glowing.add(Transform3D(Basis.IDENTITY, Vector3(0.35, -0.2, 0.0)), Color("#ff40c0"), 0.0)
	var dark := await _photo(InstancedProps.drawn(built, glowing, false), false)
	var shining := _mean(dark, 0.3)
	var unlit := _mean(dark, 0.7)
	_ok(shining.r > 0.5 and unlit.r < 0.1, "in the dark the copy given glow shines and the other does not (%s, %s)" % [shining,
		unlit])
	(built["node"] as Node).free()
	var apart := await _coins("struck", 0.1, 0.7)
	var same := await _coins("struck", 0.1, 0.1)
	var plain_coins := await _coins("", 0.1, 0.7)
	_ok(apart > 0.05 and same < 0.01 and plain_coins < apart * 0.3,
		"two of one coin are struck each its own way (%.3f; CONTROLS: of one number %.3f, with no texture %.3f)"
			% [apart, same, plain_coins])
	print("instanced_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## How unlike two coins of texture [param texture] are, each seen face on, numbered [param a] and [param b]: the mean difference
## of their pixels' light.
func _coins(texture: String, a: float, b: float) -> float:
	var gold := {"kind": "metal", "color": "#e0b060", "color2": "#201008", "polish": 0.4, "wear": 0.0}
	if not texture.is_empty():
		gold.merge({"texture": texture, "texture_size": 30.0, "bumps": 0.8})
	var safe := Props.sanitize({"things": [{"name": "coin", "parts": [{"shape": "lathe", "material": "gold",
		"profile": [[0, 0], [15, 0], [15, 3], [0, 3]]}]}], "materials": {"gold": gold}}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 1)
	var seen: Array[Image] = []
	for own: float in [a, b]:
		var one := InstancedProps.Copies.new()
		one.add(Transform3D(Basis(Vector3.RIGHT, PI * 0.5)), Color.WHITE, 0.0, own)
		seen.append(await _photo(InstancedProps.drawn(built, one, false), true, 0.5))
	(built["node"] as Node).free()
	var off := 0.0
	var many := 0
	for y in range(SIZE.y / 2 - 22, SIZE.y / 2 + 22):
		for x in range(SIZE.x / 2 - 22, SIZE.x / 2 + 22):
			off += absf(seen[0].get_pixel(x, y).get_luminance() - seen[1].get_pixel(x, y).get_luminance())
			many += 1
	return off / many


## [param node] photographed from the front, [param far] (m) off, lit by a white sun when [param lit], else in the dark. [param
## node] is freed.
func _photo(node: Node3D, lit: bool, far := 1.6) -> Image:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE if lit else Color.BLACK
	env.environment.ambient_light_energy = 0.6 if lit else 0.0
	vp.add_child(env)
	if lit:
		var sun := DirectionalLight3D.new()
		sun.rotation = Vector3(-0.6, 0.3, 0.0)
		vp.add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.0, far)
	cam.fov = 45.0
	vp.add_child(cam)
	vp.add_child(node)
	for _i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	vp.queue_free()
	await process_frame
	return img


## The mean color of a small square at [param x] across the picture (0..1), a third of the way up from its middle.
static func _mean(img: Image, x: float) -> Color:
	if img == null:
		return Color.BLACK
	var cx := int(x * img.get_width())
	var cy := int(img.get_height() * 0.62)
	var sum := Color(0, 0, 0, 0)
	var n := 0
	for dy in range(-4, 5):
		for dx in range(-4, 5):
			sum += img.get_pixel(clampi(cx + dx, 0, img.get_width() - 1), clampi(cy + dy, 0, img.get_height() - 1))
			n += 1
	return Color(sum.r / n, sum.g / n, sum.b / n)
