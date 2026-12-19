extends "res://tests/check_case.gd"

## ranges_check - the mountains along a ribbon's edges and the sea between them drawn by the real renderer ([Ranges],
## land.gdshader, land_water.gdshader). Needs a GPU.
##
## - Snow lies on the land's own heights: level, at the side of a loop and upside down at its top, the same mountains have it in
##   the same places, over their feet. CONTROL: painted by the world's up and height, it is elsewhere.
## - The sea ends at the mountains and at the wall: none of it is seen between a mountain that leans in and the edge, nor from
##   outside. CONTROLS: with the mountains away it is seen there; a sheet wider than the ribbon is seen from outside.
##
##   tests/run_quiet.sh -- res://tests/world/ranges_check.gd

const SIZE := Vector2i(320, 240)
const SQUARE := 10
const LAND := {"shape": "plain", "height": 0, "mounds": [{"at": [0, 0], "size": 9000, "height": -12, "top": 0.95}],
	"rims": {"height": 62, "wide": 82, "size": 62, "rough": 0.85, "wild": 0.0, "arch": 0.4}, "water": {"level": 3},
	"paint": {"rock": "#300000"}}
const STRAIGHT := {"width": 440, "thick": 14, "wall": 20, "ahead": [{"length": 12000}], "behind": [{"length": 300}]}
const LOOP := {"width": 440, "thick": 14, "wall": 20, "ahead": [{"length": 12000, "bend": 360, "aside": 1500}],
	"behind": [{"length": 300}]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var level := _world(Ribbon.of(STRAIGHT))
	var loop := _world(Ribbon.of(LOOP))
	for z: float in [400.0, 3000.0, 6000.0]:
		var flat := Transform3D(Basis.IDENTITY, Vector3(0.6, 0.7, z * 0.01)).looking_at(Vector3(2.0, 0.42, z * 0.01))
		var a := await _photo(level, flat)
		var b := await _photo(loop, flat)
		_painted(loop, false)
		var c := await _photo(loop, flat)
		_painted(loop, true)
		if not out.is_empty():
			a.save_png(out.path_join("snow_%d_level.png" % z))
			b.save_png(out.path_join("snow_%d.png" % z))
		var foot := SIZE.y * 4 / 5
		_ok(_share(b, _is_snow, 0, foot) > 0.002 and _share(b, _is_snow, foot, SIZE.y) == 0.0
			and _alike(a, b) > 0.8, "%d cm round the loop, snow lies high on them and where it does on the level (%.2f alike)"
			% [z, _alike(a, b)])
		if z > 1000.0:
			_ok(_alike(a, c) < 0.5, "CONTROL: by the world's own up it does not (%.2f alike)" % _alike(a, c))
		# from straight over the edge, then from outside it, level with the ground
		for side: float in [-1.0, 1.0]:
			var over := Transform3D(Basis.IDENTITY, Vector3(side * 2.11, 1.9, z * 0.01)).looking_at(
				Vector3(side * 2.11, 0.0, z * 0.01), Vector3.BACK)
			var leak := _share(await _photo(loop, over, 0.16), _is_sea, 0, SIZE.y)
			(loop.get_node("Mountains") as Node3D).visible = false
			var bare := _share(await _photo(loop, over, 0.16), _is_sea, 0, SIZE.y)
			(loop.get_node("Mountains") as Node3D).visible = true
			_ok(leak < 0.0005 and bare > 0.05, "no sea between the mountains and the edge (%.4f; CONTROL: %.2f without them)"
				% [leak, bare])
			var outside := Transform3D(Basis.IDENTITY, Vector3(side * 3.2, 0.5, z * 0.01)).looking_at(
				Vector3(side * 2.22, 0.03, z * 0.01))
			var seen := _share(await _photo(loop, outside, 0.5), _is_sea, 0, SIZE.y)
			(loop.get_node("Wide") as Node3D).visible = true
			var wide := _share(await _photo(loop, outside, 0.5), _is_sea, 0, SIZE.y)
			(loop.get_node("Wide") as Node3D).visible = false
			_ok(seen == 0.0 and wide > 0.0, "nor from outside (%.4f; CONTROL: %.4f of a wider sheet)" % [seen, wide])
	print("ranges_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## The strip of [param r]: its land, mountains, sea, hull and, hidden, a sheet of sea wider than it.
func _world(r: Ribbon) -> SubViewport:
	var land := Landform.of(LAND, 3, 100.0, 0.0, [], r.strip(), r.least())
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.set_meta("ribbon", r)
	var sky := Environment.new()
	sky.background_mode = Environment.BG_COLOR
	sky.background_color = Color.BLACK
	sky.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.ambient_light_color = Color.WHITE
	var round_it := WorldEnvironment.new()
	round_it.environment = sky
	vp.add_child(round_it)
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://shaders/land.gdshader")
	for k: String in {"ground": 0, "ground2": 0, "rock": 0}:
		paint.set_shader_parameter(k, Color("#402000"))
	paint.set_shader_parameter("high", Color.WHITE)
	paint.set_shader_parameter("high_from", 30.0)
	paint.set_shader_parameter("bent", true)
	_stood(vp, "Land", [r.wrapped(land.mesh())], paint)
	_stood(vp, "Mountains", land.ranges.meshes(land, r), paint)
	var sea := ShaderMaterial.new()
	sea.shader = preload("res://shaders/land_water.gdshader")
	var heights := Image.create_from_data(land.grid, land.rows, false, Image.FORMAT_RF, land.heights.to_byte_array())
	sea.set_shader_parameter("heights", ImageTexture.create_from_image(heights))
	sea.set_shader_parameter("bent", true)
	sea.set_shader_parameter("strip", Vector4(land.rect.position.x, land.rect.position.y, land.rect.size.x, land.rect.size.y)
		* 0.01)
	sea.set_shader_parameter("open", land.open)
	sea.set_shader_parameter("color", Color.BLUE)
	sea.set_shader_parameter("deep", Color.BLUE)
	sea.set_shader_parameter("sky", Color.BLUE)
	_stood(vp, "Sea", [r.wrapped(r.sheet(3.0))], sea)
	var sheet := r.sheet(3.0).surface_get_arrays(0)
	var verts: PackedVector3Array = sheet[Mesh.ARRAY_VERTEX]
	for i in verts.size():
		verts[i].x *= 1.03
	sheet[Mesh.ARRAY_VERTEX] = verts
	var wider := ArrayMesh.new()
	wider.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, sheet)
	_stood(vp, "Wide", [r.wrapped(wider)], sea).visible = false
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.1, 0.1, 0.1)
	var hull := r.hull()
	_stood(vp, "Hull", [hull["edges"] as Mesh, hull["back"] as Mesh], metal)
	var cam := Camera3D.new()
	cam.name = "Eye"
	cam.near = 0.02
	cam.fov = 32.0
	vp.add_child(cam)
	cam.current = true
	return vp


static func _stood(vp: SubViewport, named: String, meshes: Array[Mesh], paint: Material) -> Node3D:
	var node := Node3D.new()
	node.name = named
	for m in meshes:
		var part := MeshInstance3D.new()
		part.mesh = m
		part.material_override = paint
		node.add_child(part)
	vp.add_child(node)
	return node


## Whether the land of [param vp] is painted by its own level place ([param own]) or the world's.
static func _painted(vp: SubViewport, own: bool) -> void:
	((vp.get_node("Land").get_child(0) as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("bent", own)


## [param vp] from [param flat] over the level ground, bent with it; [param tall] (m) of it seen square on, 0 as an eye sees.
func _photo(vp: SubViewport, flat: Transform3D, tall := 0.0) -> Image:
	var cam := vp.get_node("Eye") as Camera3D
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if tall > 0.0 else Camera3D.PROJECTION_PERSPECTIVE
	cam.size = tall if tall > 0.0 else 1.0
	cam.global_transform = (vp.get_meta("ribbon") as Ribbon).bent(flat)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


static func _is_snow(c: Color) -> bool:
	return minf(c.r, c.b) > 0.45


static func _is_sea(c: Color) -> bool:
	return c.b > 0.25 and c.b > c.r * 2.0


static func _share(a: Image, is_it: Callable, from: int, to: int) -> float:
	var n := 0
	for y in range(from, to):
		for x in a.get_width():
			n += int(is_it.call(a.get_pixel(x, y)) as bool)
	return float(n) / float(a.get_width() * (to - from))


## How alike two pictures' snow is, square by square (-1 to 1, 1 the same).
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
				n += int(_is_snow(a.get_pixel(x + k % SQUARE, y + k / SQUARE)))
			out.append(float(n))
	return out
