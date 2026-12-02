extends SceneTree

## A sheet drawn off a pad leaves the pad's shade on the cloth where the pad is ([method Work._tick_shades]). A thing's shade is a
## contact decal and a shadow-only slab a few millimeters tall ([method SetLight.foot_shadow]); carried onto a sheet laid flat,
## the slab stands over the paper and the lamp's filtered shadow of it breaks the whole sheet into rings and stripes. The legal
## pad (`data/props/legal_pad.prop.json`) on a work of its own, its top sheet carried 23 cm to the left and laid down:
##
##   - The pad's shade stays under the pad, shown; the control, a thing that is one sheet and nothing else, carried the same way,
##     takes its shade with it (a moving part that is the thing's whole still carries it).
##   - Pixels, lit by the table's lamp (its shadow settings as [method CardsPart._build_world] sets them) on the stage as the
##     table sets it ([constant WorldStage.STAGE]): the laid sheet is smooth - its pixels' step to their neighbors under
##     [constant RIPPLE_MOST] of its light - and as bright as with the lamp casting nothing (over [constant LIT_LEAST] of it). THE
##     CONTROL: the slab under the sheet, where a part most of its thing seen from above alone would carry it, ripples past
##     [constant RIPPLE_LEAST] and darkens it.
##
##   tests/run_quiet.sh sheet_shade_check
##
## A real renderer (xvfb), no window on screen. Nothing moves and nothing reads TIME: each picture is the eighth frame drawn.

const W := 640
const H := 360
## Where the top sheet is carried (centimeters, the pad's space) and the moment read, after its carry.
const TO := [-23.0, 0.0, -3.0]
const AFTER := 20.0
## The table's lamp: where it stands over the cloth and what it aims at (meters), and its light and shadow
## (CardsPart._build_world).
const LAMP_AT := Vector3(0.4855, 0.773, -0.287)
const LAMP_ENERGY := 1.6
const LAMP_RANGE := 4.0
const LAMP_ANGLE := 38.0
const LAMP_ATTENUATION := 2.2
const LAMP_BLUR := 3.2
const LAMP_BIAS := 0.005
const LAMP_NORMAL_BIAS := 0.15
## The camera, as the episode's frames see the pad's left (meters, degrees).
const EYE := Vector3(0.05, 0.62, 0.55)
const LOOK := Vector3(-0.15, 0.0, -0.06)
const FOV := 45.0
## A share of the laid sheet's outline kept clear of its edges when it is read.
const INSET := 0.15
const RIPPLE_MOST := 0.03
const RIPPLE_LEAST := 0.1
const LIT_LEAST := 0.95
## The ink on a bent sheet ([method SheetWriting.conform]): its picture's head a band of ink, the sheet seen from straight above.
## How dark the band is at the least, and how dark the margin past the picture may be.
const INK_LEAST := 0.3
const MARGIN_MOST := 0.02

var _fails := 0


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	await process_frame
	print("  (renderer: %s)" % RenderingServer.get_video_adapter_name())
	var pad := _laid("a legal pad", "sheet 1")
	var slab: MeshInstance3D = pad["slab"]
	var sheet_at: Vector3 = pad["sheet_at"]
	_ok(slab.position.length() < 0.001 and slab.visible and Vector2(sheet_at.x, sheet_at.z).length() > 0.2,
		"a sheet drawn off the pad and laid %.0f cm away leaves the pad's shade under the pad: %.1f cm off it, shown %s"
			% [Vector2(sheet_at.x, sheet_at.z).length() * 100.0, slab.position.length() * 100.0, slab.visible])
	var slip := _laid("a slip", "slip")
	var slip_slab: MeshInstance3D = slip["slab"]
	var slip_at: Vector3 = slip["sheet_at"]
	_ok(Vector2(slip_slab.position.x - slip_at.x, slip_slab.position.z - slip_at.z).length() < 0.01,
		"THE CONTROL: a thing that is one sheet takes its shade with it: %.1f cm from where it lies"
			% (Vector2(slip_slab.position.x - slip_at.x, slip_slab.position.z - slip_at.z).length() * 100.0))
	(slip["m"] as CardsPart)._root3.free()
	# ...and what the lamp makes of it
	var bare := await _shoot(pad, false)
	var now := await _shoot(pad, true)
	slab.position = Vector3(sheet_at.x, 0.0, sheet_at.z)
	var was := await _shoot(pad, true)
	(pad["m"] as CardsPart)._root3.free()
	var region: PackedVector2Array = pad["region"]
	var light := _read(bare, region)
	var fixed := _read(now, region)
	var control := _read(was, region)
	_ok(float(fixed["ripple"]) < RIPPLE_MOST and float(fixed["mean"]) > float(light["mean"]) * LIT_LEAST,
		"the laid sheet is smooth and lit: its pixels step %.3f of its light to their neighbors, %.3f as bright as unshadowed"
			% [float(fixed["ripple"]), float(fixed["mean"]) / maxf(float(light["mean"]), 1e-6)])
	_ok(float(control["ripple"]) > RIPPLE_LEAST,
		"THE CONTROL: the pad's slab under the sheet breaks it up: %.3f, %.3f as bright as unshadowed"
			% [float(control["ripple"]), float(control["mean"]) / maxf(float(light["mean"]), 1e-6)])
	# ...and its ink kept to its picture
	var edge := await _ink_edge(true)
	var edge_was := await _ink_edge(false)
	_ok(int(edge["laid"]) > 0 and float(edge["inside"]) > INK_LEAST and float(edge["margin"]) < MARGIN_MOST,
		"a bent sheet's ink stays on its picture: %.3f dark at the picture's inked head, %.3f in the margin past it (%d corners laid)"
			% [float(edge["inside"]), float(edge["margin"]), int(edge["laid"])])
	_ok(float(edge_was["margin"]) > INK_LEAST * 0.5,
		"THE CONTROL: unclipped, the picture's edge stretches across the margin: %.3f dark there" % float(edge_was["margin"]))
	print("sheet_shade_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Thing [param thing] stood at the cloth's middle on a work of its own, its shade's slab made as the table makes it, and its part
## [param part] carried to [constant TO] and laid down: `{m, slab, sheet_at (where the part's node lies), sheet (its mesh)}`.
func _laid(thing: String, part: String) -> Dictionary:
	var m := CardsPart.made()
	m._root3 = Node3D.new()
	m._props = Node3D.new()
	m._root3.add_child(m._props)
	m._wind = {}
	m._light_part.props = m._props
	var prop: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/props/legal_pad.prop.json"))
	var things: Array = [prop["thing"], {"name": "a slip", "parts": [{"name": "slip", "shape": "sheet", "outline": "rect",
		"size": [21.4, 29.0], "material": "canary paper", "joint": {"kind": "free"}, "loose": true}]}]
	var safe := Props.sanitize({"things": things, "materials": prop["materials"]}, [])
	var spec: Dictionary = {}
	for t in safe["things"]:
		if String((t as Dictionary)["name"]) == thing:
			spec = t
	var b := Props.build(spec, safe["materials"], 5)
	var node: Node3D = b["node"]
	m._props.add_child(node)
	var foot: PackedVector2Array = b.get("foot", PackedVector2Array())
	if foot.size() < 3:
		var box: AABB = b["size"]
		foot = PackedVector2Array([Vector2(box.position.x, box.position.z), Vector2(box.end.x, box.position.z),
			Vector2(box.end.x, box.end.z), Vector2(box.position.x, box.end.z)])
	var slab := m._light_part.foot_shadow(foot, CardsPart.THING_LAYER, 0.0)
	m._work.take(spec, b, node, [slab])
	m._work.build({"acts": [{"name": "slide", "beat": 1, "length": 4, "tracks": [
		{"thing": thing, "part": part, "law": "carry", "to": TO, "down": true, "lift": 3.0}]}]}, 1)
	m._work.runs = [{"i": 0, "t0": 10.0, "t1": 14.0}]
	m._work._timelines()
	m._work.tick(AFTER)
	m._work._tick_shades()
	var wi := m._work._work_named(thing + "/" + part)
	var part_node: Node3D = (m._work.works[wi] as Dictionary)["node"]
	var sheet: MeshInstance3D = null
	for n in part_node.find_children("*", "MeshInstance3D", true, false):
		sheet = n
	return {"m": m, "slab": slab, "sheet_at": m._work._world_of(part_node).origin, "sheet": sheet}


## [param laid]'s set photographed from [constant EYE] under the table's lamp ([param shadowed] false: casting nothing) on the
## stage as the table sets it; the laid sheet's top, inset by [constant INSET], kept in it as `region` (pixels).
func _shoot(laid: Dictionary, shadowed: bool) -> Image:
	var m: CardsPart = laid["m"]
	var vp := SubViewport.new()
	vp.size = Vector2i(W, H)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for key in WorldStage.STAGE:
		vp.set(key, WorldStage.STAGE[key])
	get_root().add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.5, 0.5, 0.5)
	env.ambient_light_energy = 0.3
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var cam := Camera3D.new()
	cam.fov = FOV
	cam.near = 0.05
	cam.far = 10.0
	cam.environment = env
	world.add_child(cam)
	cam.look_at_from_position(EYE, LOOK, Vector3.UP)
	var cloth := MeshInstance3D.new()
	var top := BoxMesh.new()
	top.size = Vector3(1.9, 0.05, 0.85)
	cloth.mesh = top
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color(0.45, 0.42, 0.4)
	felt.roughness = 1.0
	cloth.material_override = felt
	cloth.position = Vector3(0.0, -0.025, 0.0)
	world.add_child(cloth)
	var lamp := SpotLight3D.new()
	lamp.light_energy = LAMP_ENERGY
	lamp.spot_range = LAMP_RANGE
	lamp.spot_angle = LAMP_ANGLE
	lamp.spot_angle_attenuation = LAMP_ATTENUATION
	lamp.shadow_enabled = shadowed
	lamp.shadow_blur = ShadowFilter.blur(LAMP_BLUR)
	lamp.shadow_bias = LAMP_BIAS
	lamp.shadow_normal_bias = LAMP_NORMAL_BIAS
	world.add_child(lamp)
	lamp.look_at_from_position(LAMP_AT, Vector3.ZERO, Vector3.UP)
	world.add_child(m._root3)
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	# the laid sheet's top, as the camera sees it
	var sheet: MeshInstance3D = laid["sheet"]
	var box := sheet.global_transform * sheet.get_aabb()
	var corners := [Vector3(box.position.x, box.end.y, box.position.z), Vector3(box.end.x, box.end.y, box.position.z),
		Vector3(box.end.x, box.end.y, box.end.z), Vector3(box.position.x, box.end.y, box.end.z)]
	var mid := box.get_center()
	var region := PackedVector2Array()
	for c in corners:
		region.append(cam.unproject_position((c as Vector3).lerp(Vector3(mid.x, box.end.y, mid.z), INSET)))
	laid["region"] = region
	world.remove_child(m._root3)
	vp.queue_free()
	return img


## [param img] inside [param region]: its mean light, and the mean step between neighboring pixels against it.
func _read(img: Image, region: PackedVector2Array) -> Dictionary:
	var total := 0.0
	var step := 0.0
	var n := 0
	for y in range(1, img.get_height() - 1):
		for x in range(1, img.get_width() - 1):
			if not Geometry2D.is_point_in_polygon(Vector2(x, y), region):
				continue
			var l := img.get_pixel(x, y).get_luminance()
			total += l
			step += (absf(l - img.get_pixel(x + 1, y).get_luminance()) + absf(l - img.get_pixel(x, y + 1).get_luminance())) * 0.5
			n += 1
	var mean := total / maxf(float(n), 1.0)
	return {"mean": mean, "ripple": step / maxf(float(n), 1.0) / maxf(mean, 1e-6), "pixels": n}


## A slip with ink laid on its whole top ([method SheetWriting.conform]) - its picture a band of ink along its head, written -
## seen from straight above, the sheet shader as it is or ([param clip] false) with its alpha unclipped: how dark the band is
## (`inside`), how dark the margin past the picture's head (`margin`), and how many corners the skin laid (`laid`).
func _ink_edge(clip: bool) -> Dictionary:
	var laid := _laid("a slip", "slip")
	var m: CardsPart = laid["m"]
	var wi := m._work._work_named("a slip/slip")
	var wk: Dictionary = m._work.works[wi]
	var sheet: Dictionary = (wk["w"] as Dictionary)["sheet"]
	var node: Node3D = wk["node"]
	var paper: MeshInstance3D = laid["sheet"]
	var ink := SheetWriting.node(sheet, "x", "typed", Color.BLACK)
	node.add_child(ink)
	var to_node := Transform3D.IDENTITY
	var n: Node = paper
	while n != node and n is Node3D:
		to_node = (n as Node3D).transform * to_node
		n = n.get_parent()
	var faces := paper.mesh.get_faces()
	var tris := PackedInt32Array()
	for i in faces.size():
		tris.append(i)
	SheetWriting.conform(ink, sheet, faces, tris, to_node)
	var head_ink := InkPicture.new(64, 64)
	for y in 6:
		for x in 64:
			head_ink.put(x, y, 1.0, 0.0)
	var pic := head_ink.image(true)
	var mat := ink.material_override as ShaderMaterial
	if not clip:
		var bare := Shader.new()
		bare.code = mat.shader.code.replace("ALPHA = ink_shown(p, written * count, sharp) * inside.x * inside.y;",
			"ALPHA = ink_shown(p, written * count, sharp);")
		_ok(bare.code != mat.shader.code, "the control's shader is the sheet's own, unclipped")
		mat.shader = bare
	mat.set_shader_parameter("words", ImageTexture.create_from_image(pic))
	mat.set_shader_parameter("written", 1.0)
	# seen from straight above, lit from above
	var vp := SubViewport.new()
	vp.size = Vector2i(W, W)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.msaa_3d = Viewport.MSAA_4X
	get_root().add_child(vp)
	var world := Node3D.new()
	vp.add_child(world)
	world.add_child(m._root3)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.2, 0.2)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var sun := DirectionalLight3D.new()
	world.add_child(sun)
	sun.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	var box := paper.global_transform * paper.get_aabb()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = maxf(box.size.x, box.size.z) * 1.1
	cam.environment = env
	world.add_child(cam)
	cam.look_at_from_position(box.get_center() + Vector3.UP, box.get_center(), Vector3(0.0, 0.0, -1.0))
	for i in 8:
		await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	# where the picture's head is, and the margin past it, on the sheet as it lies (its flat's space, [method Props.sheet_top])
	var place: Transform3D = (node.global_transform * (sheet["place"] as Transform3D))
	var room := SheetWriting.room_of(sheet)
	var w := float(sheet["w"])
	var l := float(sheet["l"])
	var x0 := float(sheet["x0"])
	var head := float(sheet["z0"]) + l * 0.5 - room.y * 0.5
	var y_top := float(sheet["thick"])
	var px := func(x: float, z: float) -> Vector2:
		return cam.unproject_position(place * Vector3(x, y_top, z))
	var paper_l := _mean(img, PackedVector2Array([px.call(x0 - w * 0.4, float(sheet["z0"]) + l * 0.6),
		px.call(x0 + w * 0.4, float(sheet["z0"]) + l * 0.6), px.call(x0 + w * 0.4, float(sheet["z0"]) + l * 0.8),
		px.call(x0 - w * 0.4, float(sheet["z0"]) + l * 0.8)]))
	var band := room.y * 6.0 / 64.0
	var inside := _mean(img, PackedVector2Array([px.call(x0 - room.x * 0.4, head + band * 0.2),
		px.call(x0 + room.x * 0.4, head + band * 0.2), px.call(x0 + room.x * 0.4, head + band * 0.8),
		px.call(x0 - room.x * 0.4, head + band * 0.8)]))
	var margin := _mean(img, PackedVector2Array([px.call(x0 - room.x * 0.4, float(sheet["z0"]) + l * 0.02),
		px.call(x0 + room.x * 0.4, float(sheet["z0"]) + l * 0.02), px.call(x0 + room.x * 0.4, head - l * 0.02),
		px.call(x0 - room.x * 0.4, head - l * 0.02)]))
	var corners := (ink.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	world.remove_child(m._root3)
	m._root3.free()
	vp.queue_free()
	return {"inside": 1.0 - inside / maxf(paper_l, 1e-6), "margin": 1.0 - margin / maxf(paper_l, 1e-6), "laid": corners}


## [param img]'s mean light inside [param region].
func _mean(img: Image, region: PackedVector2Array) -> float:
	return float(_read(img, region)["mean"])
