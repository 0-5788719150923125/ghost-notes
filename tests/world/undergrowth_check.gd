extends "res://tests/check_case.gd"

## undergrowth_check - what grows close to the ground drawn by the real renderer ([Undergrowth], undergrowth.gdshader). Needs a
## GPU.
##
## - On a ribbon a plant stands where it would on the level ground that was bent: from a camera laid on it as it is, by a level
##   stretch and upside down on a loop, it is thick and thin in the same places. The dissolve's second camera sees its own.
## - What is placed is what the camera sees: with every plant round it placed, seen or not, the picture is the same one, on level
##   hills and on a loop, at far fewer plants. CONTROL: with half of what it sees, it is another. High over the land none is
##   drawn.
## - CONTROL: the two places' plants are not each other's, and a camera far from any ground sees none.
##
##   tests/run_quiet.sh -- res://tests/world/undergrowth_check.gd

const SIZE := Vector2i(320, 240)
const SQUARE := 10
const LAND := {"shape": "plain", "height": 0, "paint": {"lush": 1.0}}
const STRAIGHT := {"width": 300, "thick": 8, "ahead": [{"length": 3000}], "behind": [{"length": 3000}]}
const LOOP := {"width": 300, "thick": 8, "ahead": [{"length": 3000, "bend": 360, "aside": 500}], "behind": [{"length": 3000}]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var shots := {}
	for k: String in ["straight", "loop"]:
		var r := Ribbon.of(STRAIGHT if k == "straight" else LOOP)
		for z: float in [40.0, 1500.0]:
			# (the loop bends little over what is in the frame)
			var flat := Transform3D(Basis.IDENTITY, Vector3(0.1, 0.09, z * 0.01)).looking_at(Vector3(0.1, 0.0, z * 0.01 + 0.08))
			var two := await _photos(r, r.bent(flat), r.bent(flat.translated(Vector3(0.0, 2.0, 0.0))))
			shots["%s %d" % [k, z]] = two
			if not out.is_empty():
				two[0].save_png(out.path_join("%s_%d.png" % [k, z]))
	for z: int in [40, 1500]:
		var a: Image = shots["straight %d" % z][0]
		var b: Image = shots["loop %d" % z][0]
		_ok(_covered(a) > 0.1 and _alike(a, b) > 0.8, "%d cm along, the same plants in the same places (%.2f covered, %.2f alike)"
			% [z, _covered(a), _alike(a, b)])
		_ok(_alike(b, shots["loop %d" % z][2]) > 0.98, "...and by the second camera (%.2f)" % _alike(b, shots["loop %d" % z][2]))
	var other := _alike(shots["loop 40"][0], shots["loop 1500"][0])
	_ok(other < 0.5, "CONTROL: another place has others (%.2f alike)" % other)
	_ok(_covered(shots["loop 1500"][1]) == 0.0, "CONTROL: far over it none are drawn")
	for k: String in ["hills", "loop"]:
		await _whole(k, out)
	print("undergrowth_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## What grows on [param r] alone, seen from [param near], then from [param far], then from [param near] by a second camera of the
## same world.
func _photos(r: Ribbon, near: Transform3D, far: Transform3D) -> Array[Image]:
	var land := Landform.of(LAND, 3, 100.0, 0.0, [], r.strip(), r.least())
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/land.gdshader")
	paint.set_shader_parameter("lush", 1.0)
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.add_child(Undergrowth.node(land, paint, 0.25, r))
	var cam := Camera3D.new()
	cam.near = 0.002
	vp.add_child(cam)
	cam.current = true
	var away := SubViewport.new()
	away.size = SIZE
	away.transparent_bg = true
	away.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.add_child(away)
	var second := Camera3D.new()
	second.near = 0.002
	away.add_child(second)
	second.current = true
	second.global_transform = near
	var out: Array[Image] = []
	for at: Transform3D in [near, far]:
		cam.global_transform = at
		for _i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		out.append(vp.get_texture().get_image())
	out.append(away.get_texture().get_image())
	vp.queue_free()
	await process_frame
	return out


static func _covered(a: Image) -> float:
	var n := 0
	for y in a.get_height():
		for x in a.get_width():
			n += int(a.get_pixel(x, y).a > 0.5)
	return float(n) / float(a.get_width() * a.get_height())


## How alike two pictures are thick and thin with plants, square by square (-1 to 1, 1 the same): a blade a pixel wide is never in
## the same pixel twice on ground that bends.
static func _alike(a: Image, b: Image) -> float:
	var p := _thick(a)
	var q := _thick(b)
	var pm := 0.0
	var qm := 0.0
	for i in p.size():
		pm += p[i] / p.size()
		qm += q[i] / q.size()
	var pq := 0.0
	var pp := 0.0
	var qq := 0.0
	for i in p.size():
		pq += (p[i] - pm) * (q[i] - qm)
		pp += (p[i] - pm) * (p[i] - pm)
		qq += (q[i] - qm) * (q[i] - qm)
	return pq / maxf(sqrt(pp * qq), 1e-6)


static func _thick(a: Image) -> PackedFloat64Array:
	var out := PackedFloat64Array()
	for y in range(0, a.get_height(), SQUARE):
		for x in range(0, a.get_width(), SQUARE):
			var n := 0
			for k in SQUARE * SQUARE:
				n += int(a.get_pixel(x + k % SQUARE, y + k / SQUARE).a > 0.5)
			out.append(float(n))
	return out


## What grows on hills or on a loop, its windows as they are and opened to all there is round the camera.
func _whole(named: String, out: String) -> void:
	var r: Ribbon = Ribbon.of(LOOP) if named == "loop" else null
	var land := Landform.of(LAND if r != null else {"shape": "hills", "height": 14, "size": 90, "paint": {"lush": 1.0}}, 3, 100.0,
		0.0,
		[], r.strip() if r != null else Rect2(), r.least() if r != null else -INF)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/land.gdshader")
	paint.set_shader_parameter("lush", 1.0)
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35.0, 60.0, 0.0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 3.0
	vp.add_child(sun)
	var eyes := Undergrowth.node(land, paint, 0.25, r) as GroundEyes
	vp.add_child(eyes)
	var cam := Camera3D.new()
	cam.near = 0.002
	vp.add_child(cam)
	var y := land.height_at(6.0, 30.0) * 0.01 if r == null else 0.0
	for pitch: float in [-8.0, -50.0]:
		var flat := Transform3D(Basis.from_euler(Vector3(deg_to_rad(pitch), 0.7, 0.0)), Vector3(0.06, y + 0.03, 0.3))
		cam.global_transform = r.bent(flat) if r != null else flat
		var seen := await _photo(vp)
		var placed := 0
		var there := 0
		eyes.set_process(false)
		for child: MultiMeshInstance3D in eyes.get_children():
			placed += child.multimesh.visible_instance_count if child.visible else 0
			there += child.multimesh.instance_count
		var halved := {}
		for how: String in ["half", "all"]:
			for child: MultiMeshInstance3D in eyes.get_children():
				var mat := child.material_override as ShaderMaterial
				var w: PackedVector4Array = (mat.get_shader_parameter("window") as PackedVector4Array).duplicate()
				var across := int(mat.get_shader_parameter("across"))
				var step := float(mat.get_shader_parameter("step_cm"))
				var over: Vector3 = (mat.get_shader_parameter("eye_over") as PackedVector3Array)[0]
				w[0] = Vector4(w[0].x, w[0].y, w[0].z, floorf(w[0].w * 0.5)) if how == "half" else Vector4(
					floorf(over.x / step) - across / 2, floorf(over.z / step) - across / 2, across, across)
				mat.set_shader_parameter("window", w)
				child.visible = true
				child.multimesh.visible_instance_count = -1
			halved[how] = await _photo(vp)
		if not out.is_empty():
			seen.save_png(out.path_join("%s_%d.png" % [named, int(-pitch)]))
			(halved["all"] as Image).save_png(out.path_join("%s_%d_all.png" % [named, int(-pitch)]))
		var off := _apart(seen, halved["all"])
		_ok(_covered(seen) > 0.1 and off < 0.0005 and placed < there / (2 if pitch > -20.0 else 1),
			"%s, looking %d down: all of them placed is the same picture (%.5f apart), with %d of %d" % [named, int(-pitch), off,
			placed, there])
		_ok(_apart(seen, halved["half"]) > 0.01, "CONTROL: half of what is seen is another (%.3f apart)"
			% _apart(seen, halved["half"]))
		eyes.set_process(true)
		eyes.notification(Node.NOTIFICATION_CHILD_ORDER_CHANGED)
	cam.global_transform = Transform3D(Basis.from_euler(Vector3(-0.8, 0.0, 0.0)), Vector3(0.0, 4.0, 0.0))
	await _photo(vp)
	_ok(not eyes.visible, "...and from high over it none is drawn")
	vp.queue_free()
	await process_frame


func _photo(vp: SubViewport) -> Image:
	for _i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


## How many of two pictures' pixels are not alike, a share.
func _apart(a: Image, b: Image) -> float:
	var out := 0
	for y in a.get_height():
		for x in a.get_width():
			var p := a.get_pixel(x, y)
			var q := b.get_pixel(x, y)
			out += int(absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) + absf(p.a - q.a) > 0.06)
	return float(out) / float(a.get_width() * a.get_height())
