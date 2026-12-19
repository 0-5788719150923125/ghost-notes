extends "res://tests/check_case.gd"

## cumulus_band_check - clouds over a ribbon, and what falls from them, by the real renderer ([CumulusBand], cumulus.gdshader,
## cloud_fall.gdshader). Needs a GPU.
##
## - A cloud and its rain look the same from a camera laid on the band, on the level and upside down on a loop: the base flat
##   toward its own ground, the rain down to it. CONTROL: at another cloud's place they do not.
## - What falls reaches the ground from the base, below the cloud and not over it. CONTROL: told none, nothing is there.
## - An eye in a cloud sees through it. CONTROL: one a little way off does not.
##
##   tests/run_quiet.sh -- res://tests/world/cumulus_band_check.gd

const SIZE := Vector2i(240, 240)
const SQUARE := 12
const VALUES := {"count": 12, "height": 80.0, "size": 60.0, "heap": 0.5, "drift": 0.0, "falls": 1.0, "cold": 0.0}
const STRAIGHT := {"width": 240, "thick": 14, "ahead": [{"length": 12000}], "behind": [{"length": 300}]}
const LOOP := {"width": 240, "thick": 14, "ahead": [{"length": 12000, "bend": 360, "aside": 1500}],
	"behind": [{"length": 300}]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var level := _world(Ribbon.of(STRAIGHT), [400.0, 6000.0])
	var loop := _world(Ribbon.of(LOOP), [400.0, 6000.0])
	var shots := {}
	for z: float in [400.0, 6000.0]:
		var flat := Transform3D(Basis.IDENTITY, Vector3(-3.0, 0.7, z * 0.01)).looking_at(Vector3(0.0, 0.6, z * 0.01))
		var a := await _photo(level, flat)
		var b := await _photo(loop, flat)
		shots[z] = b
		if not out.is_empty():
			a.save_png(out.path_join("level_%d.png" % z))
			b.save_png(out.path_join("loop_%d.png" % z))
		_ok(_bright(a) > 4.0 and _alike(a, b) > 0.9,
			"%d cm round the loop, the same cloud over its own ground, raining down to it (%.2f alike)"
			% [z, _alike(a, b)])
		_shown(loop, "Rain", false)
		var dry := await _photo(loop, flat)
		_shown(loop, "Rain", true)
		var low := Rect2i(0, SIZE.y * 11 / 20, SIZE.x, SIZE.y * 5 / 20)
		_ok(_bright(b, low) > _bright(dry, low) + 2.0 and _bright(dry, low) < 0.5,
			"it falls from the base to the ground (%.1f; CONTROL: %.1f with none)" % [_bright(b, low), _bright(dry, low)])
		var within := Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.95, z * 0.01)).looking_at(Vector3(5.0, 0.95, z * 0.01))
		var off := Transform3D(Basis.IDENTITY, Vector3(-1.4, 0.95, z * 0.01)).looking_at(Vector3(5.0, 0.95, z * 0.01))
		var inside := _bright(await _photo(loop, within))
		var beside := _bright(await _photo(loop, off))
		_ok(inside < 1.0 and beside > 8.0, "an eye in it sees through (%.1f; CONTROL: %.1f from a little way off)"
			% [inside, beside])
	_ok(_alike(shots[400.0], shots[6000.0]) < 0.9, "CONTROL: another cloud is another (%.2f alike)"
		% _alike(shots[400.0], shots[6000.0]))
	print("cumulus_band_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A cloud raining over the middle of [param r] at each of [param zs] (cm), nothing else there.
func _world(r: Ribbon, zs: Array[float]) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = SIZE
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	vp.set_meta("ribbon", r)
	var dark := Environment.new()
	dark.background_mode = Environment.BG_COLOR
	dark.background_color = Color.BLACK
	var round_it := WorldEnvironment.new()
	round_it.environment = dark
	vp.add_child(round_it)
	var list: Array[CumulusBand.Place] = []
	for i in zs.size():
		var p := CumulusBand.Place.new()
		p.at = Vector3(0.0, 0.8, zs[i] * 0.01)
		p.shape = i * 3 + 1
		p.own = 0.5 - float(i) * 0.1
		p.falls = true
		list.append(p)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/cumulus.gdshader")
	mat.render_priority = CumulusPart.PRIORITY
	mat.set_shader_parameter("lattice", FogLayers.lattice())
	mat.set_shader_parameter("band", true)
	mat.set_shader_parameter("overhead", 1.0)
	mat.set_shader_parameter("light_color", Vector3.ONE)
	mat.set_shader_parameter("sky", Vector3.ONE * 0.4)
	mat.set_shader_parameter("soft_far", 0.0)
	var node := Node3D.new()
	vp.add_child(node)
	node.name = "Clouds"
	CumulusBand.stood(node, list, r, VALUES, 5, mat, CumulusBand.fall_material(Vector3.ONE, Vector4.ZERO, true), null, 0.0)
	var cam := Camera3D.new()
	cam.name = "Eye"
	cam.near = 0.02
	cam.fov = 34.0
	vp.add_child(cam)
	cam.current = true
	return vp


static func _shown(vp: SubViewport, named: String, on: bool) -> void:
	for n: Node3D in vp.get_node("Clouds").get_children():
		if n.name.contains(named) or (n as MeshInstance3D).material_override.get("shader") == CumulusBand.FALL_SHADER:
			n.visible = on


func _photo(vp: SubViewport, flat: Transform3D) -> Image:
	(vp.get_node("Eye") as Camera3D).global_transform = (vp.get_meta("ribbon") as Ribbon).bent(flat)
	for _i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	return vp.get_texture().get_image()


## How bright [param box] of [param a] is on the whole (0-100; all of it where the box is empty).
static func _bright(a: Image, box := Rect2i()) -> float:
	var of := box if box.has_area() else Rect2i(Vector2i.ZERO, a.get_size())
	var sum := 0.0
	for y in range(of.position.y, of.end.y):
		for x in range(of.position.x, of.end.x):
			sum += a.get_pixel(x, y).get_luminance()
	return sum * 100.0 / float(of.get_area())


## How alike two pictures are bright and dark, square by square (-1 to 1, 1 the same).
static func _alike(a: Image, b: Image) -> float:
	var p := PackedFloat64Array()
	var q := PackedFloat64Array()
	for y in range(0, a.get_height(), SQUARE):
		for x in range(0, a.get_width(), SQUARE):
			p.append(_bright(a, Rect2i(x, y, SQUARE, SQUARE)))
			q.append(_bright(b, Rect2i(x, y, SQUARE, SQUARE)))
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
