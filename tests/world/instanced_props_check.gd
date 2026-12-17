extends "res://tests/check_case.gd"

## instanced_props_check - one built prop drawn many times by the real renderer ([InstancedProps], prop.gdshader's instanced
## path). Needs a GPU.
##
## - The MultiMesh holds what the buffer says: each copy's transform and its numbers read back as set.
## - The prop shader compiles with its instanced path, and each copy is tinted its own: of two white blocks side by side, one
##   tinted red is red and one tinted green is green (CONTROL: drawn untinted, both are grey-white).
## - A copy's glow lights it from inside: in the dark, the copy given glow is bright and its neighbor given none stays dark.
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
	print("instanced_props_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## [param node] photographed from the front, lit by a white sun when [param lit], else in the dark. [param node] is freed.
func _photo(node: Node3D, lit: bool) -> Image:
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
	cam.position = Vector3(0.0, 0.0, 1.6)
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
