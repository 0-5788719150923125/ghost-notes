extends "res://tests/probe_case.gd"

## small_life_check - what the graphics card places of a note's small agents, seen from over it: the ground's creatures
## ([GroundLife], shaders/ground_ways.gdshaderinc) on a made land with a road down it, a lake beyond and a wall, and a flock
## ([FlockBody]) along a straight track. It holds:
##
## - squirrels, beetles and static are drawn, move as the clock does, and at one moment are the same picture whenever it is come
##   to (control: another moment is another picture);
## - at no moment looked at is any of a squirrel or a beetle on the road, in the lake or under the wall (control: told of no road,
##   no lake and no wall, they are on each);
## - static is nearly all along the road and never out on the lake (control: told to keep off the lanes, it is not);
## - static never flashes: between two frames what it lights changes by a little;
## - a high camera sees no squirrel;
## - a flock is the same picture at one moment whenever it is come to, more of them cover more, and one that splits is at times
##   far wider than one that never does;
## - on a ribbon, from a camera laid on it as it is, a squirrel, a beetle and static are where they would be on the level ground
##   it was bent from, upside down on a loop too, and none is past its edge (control: another stretch has others);
## - on a slab with no land they stand at its top and none is past its end (control: told of no end, there are).
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/small_life_check.gd 120 [--look: its pictures into dist/small_life/]

const PX := 640
## How wide the picture is on the land (cm), and half the road (cm).
const SEEN := 64.0
const ROAD := 4.0
## Where the lake begins down the land, and the wall's box (cm).
const LAKE := 16.0
const WALL := Rect2(10.0, -22.0, 12.0, 14.0)
const PICTURE := 1024
## How long each ground creature is and how fast (cm: the land is drawn at its own size).
const LIFE := {"squirrel": {"length": 0.91, "speed": 10.3}, "beetle": {"length": 0.71, "speed": 2.0},
	"static": {"length": 0.7, "speed": 13.5}}

var _view: SubViewport
var _eye: Camera3D
var _land: Landform


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(PX, PX)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color.BLACK
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 2.0
	_view.add_child(env)
	_eye = Camera3D.new()
	_eye.projection = Camera3D.PROJECTION_ORTHOGONAL
	_eye.size = SEEN * 0.01
	_eye.near = 0.01
	_eye.far = 20.0
	_eye.position = Vector3(0.0, 0.2, 0.0)
	_eye.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_view.add_child(_eye)
	_eye.make_current()
	_land = Landform.of({"shape": "plain", "height": 0}, 5, 100.0, 0.0)
	for kind: String in ["squirrel", "beetle"]:
		await _creatures(kind)
	await _static()
	await _flock()
	await _ribbon()
	await _slab()
	print("small_life_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The land's pictures as its own material has them: how far from the road, what the wall covers, the lake's level; none of them
## where [param bare].
func _stood(bare: bool) -> Node3D:
	var root := Node3D.new()
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/land.gdshader")
	var wide := _land.rect.size.x
	if not bare:
		var road := Image.create(PICTURE, 4, false, Image.FORMAT_RF)
		for x in PICTURE:
			var at := ((float(x) + 0.5) / PICTURE - 0.5) * 102.4
			for y in 4:
				road.set_pixel(x, y, Color(minf(absf(at) - ROAD, 3.0), 0, 0))
		mat.set_shader_parameter("lanes", ImageTexture.create_from_image(road))
		mat.set_shader_parameter("lanes_rect", Vector4(-0.512, -wide, 1.024, wide * 2.0))
		var cover := Image.create(256, 256, false, Image.FORMAT_L8)
		for y in 256:
			for x in 256:
				if WALL.has_point((Vector2(x, y) + Vector2(0.5, 0.5)) / 256.0 * 102.4 - Vector2(51.2, 51.2)):
					cover.set_pixel(x, y, Color.WHITE)
		mat.set_shader_parameter("cover", ImageTexture.create_from_image(cover))
		mat.set_shader_parameter("cover_rect", Vector4(-0.512, -0.512, 1.024, 1.024))
		mat.set_shader_parameter("wet", true)
		mat.set_shader_parameter("show_state", ImageTexture.create_from_image(Image.create_from_data(3, 1, false,
			Image.FORMAT_RGBAF, PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0, 1, 0, -0.04, 0]).to_byte_array())))
	var ground := MeshInstance3D.new()
	ground.name = "Land"
	ground.material_override = mat
	root.add_child(ground)
	# the lake's bed, told by what grows as the heights are
	var grown := Node3D.new()
	grown.name = "Undergrowth"
	var told := ShaderMaterial.new()
	told.shader = preload("res://shaders/undergrowth.gdshader")
	var n := _land.grid
	var high := PackedFloat32Array()
	high.resize(n * n)
	var probe := _land.lines_along()
	for j in n:
		for i in n:
			high[j * n + i] = -12.0 if not bare and probe[j] > LAKE else 0.0
	told.set_shader_parameter("heights", ImageTexture.create_from_image(Image.create_from_data(n, n, false, Image.FORMAT_RF,
		high.to_byte_array())))
	told.set_shader_parameter("verge", 0.5)
	var blade := MeshInstance3D.new()
	blade.material_override = told
	grown.add_child(blade)
	root.add_child(grown)
	return root


func _drawn(kind: String, bare: bool, more := {}) -> Node3D:
	var stood := _stood(bare)
	var node := _put(GroundLife.on_land(_land, stood), kind, more)
	stood.free()
	node.name = "%s%s" % [kind, " bare" if bare else ""]
	return node


## Many of [param kind] put about [param ground], in the world looked at.
func _put(ground: GroundLife.Ground, kind: String, more := {}) -> Node3D:
	var v := SmallAgent.values_of(SmallAgent.clean({"seed": 4, "maker": kind, "many": 80.0, "out": 1.0, "color": "#ffffff",
		"mane_color": "#ffffff"}.merged(LIFE[kind] as Dictionary).merged(more, true)))
	GroundLife.put(ground, SmallAgent.maker_of(v), v.merged({"seed": 4}), SmallAgent.kind_of(v)["proportions"])
	_view.add_child(ground.holds)
	return ground.holds


## The picture at moment [param t].
func _at(node: Node3D, t: float) -> Image:
	for g: Node in [node] + node.get_children():
		if g is GeometryInstance3D:
			((g as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("clock", t)
	for _i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	if OS.get_cmdline_user_args().has("--look") and is_equal_approx(fposmod(t, 20.0), 0.0):
		img.save_png("res://dist/small_life/%s_%d.png" % [node.name.validate_filename(), int(t)])
	return img


## How many pixels of [param img] are lit: all, on the road, in the lake, under the wall (each in from its edge by [param give]
## cm).
func _where(img: Image, give := 0.3) -> Vector4i:
	var out := Vector4i.ZERO
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).get_luminance() < 0.06:
				continue
			var p := (Vector2(x, y) / float(PX) - Vector2(0.5, 0.5)) * SEEN
			out.x += 1
			out.y += int(absf(p.x) < ROAD - give)
			out.z += int(p.y > LAKE + give)
			out.w += int(WALL.grow(-2.0).has_point(p))
	return out


func _creatures(kind: String) -> void:
	var node := _drawn(kind, false)
	var sum := Vector4i.ZERO
	var first := await _at(node, 40.0)
	for k in 14:
		sum += _where(await _at(node, 40.0 + float(k) * 1.37))
	_ok(sum.x > 400 and sum.y == 0 and sum.z == 0 and sum.w == 0,
		"%s: none on the road, in the lake or under the wall at 14 moments (%s lit)" % [kind, str(sum)])
	var other := await _at(node, 52.0)
	var again := await _at(node, 40.0)
	_ok(again.get_data() == first.get_data() and other.get_data() != first.get_data(),
		"%s: one moment is one picture whenever it is come to; control: another moment is another" % kind)
	_eye.position.y = 3.0
	var high := _where(await _at(node, 40.0))
	_eye.position.y = 0.2
	_ok(high.x == 0, "%s: a camera three meters up sees none (%d)" % [kind, high.x])
	node.free()
	var bare := _drawn(kind, true)
	var on := Vector4i.ZERO
	for k in 14:
		on += _where(await _at(bare, 40.0 + float(k) * 1.37))
	_ok(on.y > 0 and on.z > 0 and on.w > 0, "control: %s told of none of them are on each (%s)" % [kind, str(on)])
	bare.free()


func _static() -> void:
	var more := {"many": 150.0, "pooled": 0.0}
	var node := _drawn("static", false, more)
	var near_road := 0
	var all := 0
	var wet := 0
	var one := await _at(node, 40.0)
	for k in 10:
		var img := await _at(node, 40.0 + float(k) * 1.37)
		for y in range(0, PX, 2):
			for x in range(0, PX, 2):
				if img.get_pixel(x, y).get_luminance() > 0.15:
					var p := (Vector2(x, y) / float(PX) - Vector2(0.5, 0.5)) * SEEN
					all += 1
					near_road += int(absf(absf(p.x) - ROAD) < 2.2)
					wet += int(p.y > LAKE + 2.5)
	_ok(all > 100 and near_road > all * 0.95 and wet == 0, "static is along the road and off the lake (%d of %d, %d wet)"
		% [near_road, all, wet])
	_ok((await _at(node, 40.0)).get_data() == one.get_data(), "static: one moment is one picture whenever it is come to")
	var last := -1.0
	var most := 0.0
	for k in 40:
		var img := await _at(node, 60.0 + float(k) / 30.0)
		img.convert(Image.FORMAT_L8)
		var lit := 0.0
		for b in img.get_data():
			lit += float(b)
		if last > 0.0:
			most = maxf(most, absf(lit - last) / maxf(last, 0.0001))
		last = lit
	_ok(last > 0.0 and most > 0.0 and most < 0.25,
		"static never flashes: from frame to frame its light changes by %.3f of itself at the most" % most)
	node.free()
	var off := _drawn("static", false, more.merged({"keeps": "off the lanes"}))
	var on_it := _where(await _at(off, 40.0), 1.5)
	_ok(on_it.x > 50 and on_it.y < on_it.x / 10, "control: told to keep off the lanes it does (%s)" % str(on_it))
	off.free()


func _flock() -> void:
	var lit := {}
	var wide := {}
	for row: Array in [["few", 40, 0.0], ["many", 400, 0.0], ["splits", 400, 1.0]]:
		var v := SmallAgent.values_of(SmallAgent.clean({"seed": 9, "maker": "flock", "many": row[1], "length": 1.0, "apart": 1.6,
			"splits": row[2], "color": "#ffffff", "mane_color": "#ffffff"}))
		var node := FlockBody.coat(v.merged({"seed": 9}), SmallAgent.kind_of(v)["proportions"], 0.3)[0]
		var spine := PackedVector4Array()
		for i in Flights.POINTS:
			spine.append(Vector4(0.0, 0.0, -0.15 + 0.3 * float(i) / float(Flights.POINTS - 1), 0.0))
		var mat := node.material_override as ShaderMaterial
		mat.set_shader_parameter("spine", spine)
		mat.set_shader_parameter("size", 0.3)
		_view.add_child(node)
		var first := await _at(node, 20.0)
		lit[row[0]] = _where(first).x
		var most := 0.0
		for k in 12:
			var img := await _at(node, 20.0 + float(k))
			var lo := INF
			var hi := -INF
			for y in range(0, PX, 2):
				for x in PX:
					if img.get_pixel(x, y).get_luminance() > 0.1:
						lo = minf(lo, float(x))
						hi = maxf(hi, float(x))
			most = maxf(most, (hi - lo) / float(PX) * SEEN)
		wide[row[0]] = most
		_ok((await _at(node, 20.0)).get_data() == first.get_data(), "a flock (%s): one moment is one picture" % row[0])
		node.free()
	_ok(int(lit["many"]) > int(lit["few"]) * 3, "more of them cover more (%d, %d)" % [lit["few"], lit["many"]])
	_ok(float(wide["splits"]) > float(wide["many"]) * 1.15, "one that splits is at times far wider (%.1f cm; control: %.1f)"
		% [wide["splits"], wide["many"]])


const STRAIGHT := {"width": 120, "thick": 8, "ahead": [{"length": 3000}], "behind": [{"length": 3000}]}
const LOOP := {"width": 120, "thick": 8, "ahead": [{"length": 3000, "bend": 360, "aside": 500}], "behind": [{"length": 3000}]}


## How many of the pixels lit in the middle of [param a] have one lit in [param b] within [param give] of them, a share: a ribbon
## that bends spreads what is far from the middle a little.
func _alike(a: Image, b: Image, give := 12) -> float:
	var all := 0
	var met := 0
	for y in range(PX / 4, PX * 3 / 4):
		for x in range(PX / 4, PX * 3 / 4):
			if a.get_pixel(x, y).get_luminance() < 0.12:
				continue
			all += 1
			var found := false
			for dy in range(-give, give + 1):
				for dx in range(-give, give + 1):
					found = found or b.get_pixel(x + dx, y + dy).get_luminance() > 0.12
				if found:
					break
			met += int(found)
	return float(met) / float(maxi(all, 1))


func _ribbon() -> void:
	var was := _eye.transform
	for kind: String in ["squirrel", "beetle", "static"]:
		var shots := {}
		for k: String in ["straight", "loop"]:
			var r := Ribbon.of(STRAIGHT if k == "straight" else LOOP)
			var land := Landform.of({"shape": "plain", "height": 0}, 3, 100.0, 0.0, [], r.strip(), r.least())
			var stood := _stood(false)
			stood.get_node("Undergrowth").free()
			((stood.get_node("Land") as GeometryInstance3D).material_override as ShaderMaterial).set_shader_parameter("cover_rect",
				Vector4())
			var node := _put(GroundLife.on_land(land, stood, r, r.box(r.from, r.to)), kind,
				{"many": 200.0 if kind != "static" else 60.0, "pooled": 0.0}
				.merged({"keeps": "anywhere"} if kind == "static" else {}))
			node.name = "%s %s" % [kind, k]
			stood.free()
			for z: float in [40.0, 1500.0]:
				_eye.transform = r.bent(Transform3D(was.basis, Vector3(0.4, 0.2, z * 0.01)))
				shots["%s %d" % [k, z]] = await _at(node, 40.0)
			node.free()
		for z: int in [40, 1500]:
			var like := _alike(shots["straight %d" % z], shots["loop %d" % z])
			_ok(_where(shots["loop %d" % z]).x > 60 and like > 0.9,
				"%s on a ribbon, %d cm along: where they are on level ground (%.2f alike)"
				% [kind, z, like])
			# (its edge is 60 cm out, the middle of the picture 40)
			_ok(_past(shots["loop %d" % z], 20.0) == 0, "...and none past its edge")
		var other := _alike(shots["loop 40"], shots["loop 1500"])
		_ok(other < 0.6, "control: another stretch has others (%.2f)" % other)
	_eye.transform = was


## How many pixels of [param img] are lit farther right than [param x] cm.
func _past(img: Image, x: float) -> int:
	var out := 0
	for py in PX:
		for px in range(int((x / SEEN + 0.5) * PX) + 2, PX):
			out += int(img.get_pixel(px, py).get_luminance() > 0.1)
	return out


func _slab() -> void:
	const TOP := 5.0
	const END := 10.0
	var was := _eye.transform
	for kind: String in ["squirrel", "static"]:
		var lit := {}
		for ended: bool in [true, false]:
			var ground := GroundLife.on_slab({"top": TOP, "ends": Vector4(-60.0, -60.0, END if ended else 60.0, 60.0)})
			var node := _put(ground, kind, {"many": 150.0, "pooled": 0.0, "keeps": "anywhere"})
			node.name = "%s slab%s" % [kind, "" if ended else " wide"]
			var down := await _at(node, 40.0)
			lit[ended] = Vector2i(_where(down).x, _past(down, END))
			if ended:
				# from its side: the lowest of them is at its top
				_eye.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, TOP * 0.01, 0.4))
				var side := await _at(node, 40.0)
				var lowest := 0
				for y in PX:
					for x in PX:
						if side.get_pixel(x, y).get_luminance() > 0.12:
							lowest = maxi(lowest, y)
				var under := (float(lowest + 1) / float(PX) - 0.5) * SEEN
				_ok(absf(under) < 0.35, "%s on a slab: the lowest is at its top (%.2f cm under it)" % [kind, under])
				_eye.transform = was
			node.free()
		_ok((lit[true] as Vector2i).x > 60 and (lit[true] as Vector2i).y == 0, "%s on a slab: none past its end (%s)"
			% [kind, lit[true]])
		_ok((lit[false] as Vector2i).y > 0, "control: where it goes on they are there (%d)" % (lit[false] as Vector2i).y)
