extends RefCounted
class_name PropStudio

## PropStudio - a thing photographed alone, as it is built: every part at its real size on a ground ruled in centimeters (a
## brighter line every five), lit as [StudioLook] lights it, its flames lit. The set dresser's close looks ([method things],
## [method thing]) and a prop's picture on the Props card and its shelves ([method picture], [method cached]; one a scene builds
## by code, [method picture_made]) and the pictures an agent refining one is shown ([method views]) are taken here; a prop built
## whole to be turned in the hand is [method model].
##
## Rendered in this process, off screen: a SubViewport drawn only while a picture is being taken, then stopped ([method render]).
## A process with no renderer (headless) takes none ([method can_see]). A prop's picture is kept on the library's `pictures` shelf
## by the hash of what it is ([method ThingLibrary.hash_of]) with its size beside it, so a prop is pictured once wherever it
## stands.

## How wide the studio's lens is (degrees, vertical), and frames drawn before a picture is read back: its shadows settle in a few.
const FOV := StudioLook.FOV
const FRAMES := 3
## How many of the app's frames may run with nothing drawn before a picture draws its own: a window that cannot be seen draws
## none ([method render]); one that can draws every frame.
const UNDRAWN := 4
## A prop's picture on the Props card and the shelves (pixels), and the shelf it is kept on.
const TILE := Vector2i(320, 240)
const SHELF := "pictures"
## The pictures of a prop an agent is shown ([method views]): their size, and each side's name and the direction it is seen from.
const VIEW := Vector2i(768, 576)
## The air a prop's moving parts are posed in at a second of the video ([method views], [RidePart]): a light breeze from its left
## with a gust every few seconds, the same every time.
const WIND := {"from": "left", "strength": 0.35, "gusts": 0.6, "every": 8.0}
## The studio's four sides of one thing: a direction from its middle toward the camera, and its caption's words.
const SIDES := [["side_front", Vector3(0.0, 0.14, 1.0)], ["side_right", Vector3(1.0, 0.14, 0.0)],
	["side_above", Vector3(0.0, 1.0, 0.0)], ["side_camera", Vector3.ZERO]]
## A sheet of several pictures, and the ground between them.
const SHEET := Vector2i(1280, 720)
const SHEET_GROUND := Color(0.06, 0.06, 0.07)
const VIEWS := [["front", Vector3(0.0, 0.55, 1.0)], ["side", Vector3(1.0, 0.35, 0.0)], ["above", Vector3(0.0, 1.0, 0.0)]]

## A thing seen from round it ([method round_it]): the sheet's size, the lens, how far off as a share of what just fills the
## picture, and the ground it stands on.
const ROUND_SHEET := Vector2i(1280, 720)
const ROUND_FOV := 32.0
const ROUND_OFF := 0.8
const ROUND_GROUND := Color(0.62, 0.6, 0.57)

var _vp: SubViewport = null
var _cam: Camera3D
var _lights: Array[DirectionalLight3D] = []
var _label: Label
var _held: Node3D

## The studio a prop's picture is taken in ([method picture]): one for the app, built when first asked for.
static var _shared: PropStudio = null
static var _busy := false
static var _flame_mat: ShaderMaterial = null


## Whether this process can take a picture at all.
static func can_see() -> bool:
	return DisplayServer.get_name() != "headless"


static func tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


## The studio's viewport, built in the tree's root the first time it is asked for.
func ensure() -> void:
	if _vp != null and is_instance_valid(_vp):
		return
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = TILE
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	tree().root.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	_cam = Camera3D.new()
	_cam.fov = FOV
	_cam.near = 0.002
	_cam.far = 20.0
	_cam.environment = StudioLook.environment()
	root.add_child(_cam)
	root.add_child(StudioLook.ground())
	_lights = StudioLook.light(root)
	_held = Node3D.new()
	root.add_child(_held)
	_label = Label.new()
	_label.position = Vector2(10, 6)
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1.0, 0.98, 0.92))
	_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	_label.add_theme_constant_override("outline_size", 6)
	_vp.add_child(_label)


## Give back the viewport.
func release() -> void:
	if _vp != null and is_instance_valid(_vp):
		_vp.queue_free()
	_vp = null


## Thing [param t] built of [param materials] on [param seed] and standing in the studio alone, its flames lit: its bounds.
func hold(t: Dictionary, materials: Dictionary, seed: int) -> AABB:
	var b := Props.build(t, materials, seed)
	PropLiquids.of(b, materials)
	return hold_built(b)


## A thing already built ([method Props.build]'s answer) standing in the studio alone, its flames lit: its bounds.
func hold_built(b: Dictionary) -> AABB:
	ensure()
	clear()
	_held.add_child(lit(b))
	return bounds_of(b)


## A thing built ([method Props.build]'s answer) with its flames lit: its node, a flame over each wick and their light, under one
## node of its own, out of any tree.
static func lit(b: Dictionary) -> Node3D:
	var out := Node3D.new()
	out.add_child(b["node"] as Node3D)
	var flames: Array = b["wicks"]
	for g: Variant in b.get("glows", []):
		if g is ShaderMaterial:
			(g as ShaderMaterial).set_shader_parameter("flame", 1.0)
	var mid := Vector3.ZERO
	var sizes: Array = b.get("flames", [])
	var tall := 0.0
	for i in flames.size():
		var w: Vector3 = flames[i]
		# (as tall as its part says, [method Props.build]'s `flames`)
		var size := float(sizes[i]) if i < sizes.size() else 1.0
		# (a body standing in the world, as its scene burns it: [constant Flame.SOLID])
		var q := MeshInstance3D.new()
		q.mesh = Flame.body()
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.material_override = _flame()
		q.scale = Vector3.ONE * size
		q.position = w + Vector3(0.0, Flame.QUAD * 0.5 * size + 0.001, 0.0)
		out.add_child(q)
		mid += w
		tall += size
	if not flames.is_empty():
		tall /= float(flames.size())
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.7, 0.4)
		light.omni_range = 0.5 * sqrt(Flame.bright_of(tall))
		light.light_energy = 0.25 * float(flames.size()) * Flame.bright_of(tall)
		light.position = mid / float(flames.size()) + Vector3(0.0, 0.02 * tall, 0.0)
		out.add_child(light)
	return out


## The bounds of a thing built ([method Props.build]'s answer), a small cube where it has none.
static func bounds_of(b: Dictionary) -> AABB:
	var box: AABB = b["size"]
	return box if box.size != Vector3.ZERO else AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.04, 0.04))


## The flame's material, made once.
static func _flame() -> ShaderMaterial:
	if _flame_mat == null:
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = Flame.SOLID
		_flame_mat = m
	return _flame_mat


## Nothing left standing in the studio.
func clear() -> void:
	if _held == null or not is_instance_valid(_held):
		return
	_held.scale = Vector3.ONE
	for c in _held.get_children():
		c.queue_free()


## One picture of what the studio holds: framed to [param box], seen from [param side] (a direction from its middle toward the
## camera), at [param size], captioned.
func shot(box: AABB, side: Vector3, size: Vector2i, caption: String) -> Image:
	if _vp == null or not is_instance_valid(_vp):
		return null
	_vp.size = size
	var c := box.get_center()
	var r := maxf(box.size.length() * 0.5, 0.01)
	var half := deg_to_rad(FOV) * 0.5
	var across := atan(tan(half) * float(size.x) / float(maxi(size.y, 1)))
	var dist := r / sin(minf(half, across)) * 1.06
	var dir := side.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3(0.0, 0.0, -1.0)
	_cam.transform = Transform3D(Basis.looking_at(-dir, up), c + dir * dist)
	_cam.far = dist + r * 6.0 + 1.0
	StudioLook.fit(_lights, dist + r * 2.0)
	_label.text = caption
	_label.visible = not caption.is_empty()
	# a caption wraps within its tile: a long name would hide the size after it
	_label.size = Vector2(size.x - 20, 0)
	return await render(_vp, FRAMES)


# --- a prop's picture ----------------------------------------------------------------------------

## The file prop [param h]'s picture is kept in, its size in one beside it named `.txt` ([method cached]). Touches no tree.
static func kept_path(h: String) -> String:
	return Library.shelf(SHELF).path_join(h + ".png")


## The picture of the prop whose hash is [param h], once taken: `{image, size}` (size as [method size_text] says it),
## {} until then.
static func cached(h: String) -> Dictionary:
	var path := kept_path(h)
	if h.is_empty() or not FileAccess.file_exists(path):
		return {}
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return {}
	var size := FileAccess.get_file_as_string(path.get_basename() + ".txt").strip_edges()
	return {"image": img, "size": size}


## Thing [param thing] built of [param materials], pictured from a little above its front and kept by [param h] ([method cached])
## where [param store] (a session that may write the library): `{image, size}`, {} where no picture can be taken. Built on a
## worker; pictures are taken one at a time.
static func picture(thing: Dictionary, materials: Dictionary, h: String, store := true) -> Dictionary:
	var have := cached(h)
	if not have.is_empty() or not can_see():
		return have
	while _busy:
		await tree().process_frame
	have = cached(h)
	if not have.is_empty():
		return have
	_busy = true
	var out := {}
	var got := await _built(thing, materials, h)
	if not got.is_empty() and (got["built"] as Dictionary).get("node") is Node3D:
		out = await _shoot(got["built"], float(got["scale"]), h, store)
	_busy = false
	return out


## A thing built some other way than from a spec - by code, as a scene builds what it works - pictured as [method picture]
## pictures one and kept by [param h] where [param store]: [param b] is `{node, size}` (its node out of any tree, its bounds in
## the node's own space), and the node is the studio's from here.
static func picture_made(b: Dictionary, h: String, store := true) -> Dictionary:
	var have := cached(h)
	if not have.is_empty() or not can_see():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return have
	while _busy:
		await tree().process_frame
	_busy = true
	var out: Dictionary = await _shoot({"node": b["node"], "size": b["size"], "wicks": []}, 1.0, h, store)
	_busy = false
	return out


## Built thing [param b] ([method Props.build]'s answer) photographed at scale [param k] and kept by [param h] where
## [param store]: `{image, size}`, {} where the picture went.
static func _shoot(b: Dictionary, k: float, h: String, store: bool) -> Dictionary:
	if _shared == null:
		_shared = PropStudio.new()
	var box: AABB = _shared.hold_built(b)
	_shared._held.scale = Vector3(k, k, k)
	box = AABB(box.position * k, box.size * k)
	var img: Image = await _shared.shot(box, Vector3(0.0, 0.55, 1.0), TILE, "")
	_shared.clear()
	if img == null:
		return {}
	var size := size_text(box)
	if store:
		keep(img, size, h)
	return {"image": img, "size": size}


## Picture [param img] of the prop whose hash is [param h], [param size] as [method size_text] says it, kept ([method cached]).
static func keep(img: Image, size: String, h: String) -> void:
	DirAccess.make_dir_recursive_absolute(Library.shelf(SHELF))
	var path := kept_path(h)
	Files.save_image(img, path)
	Files.write_text(path.get_basename() + ".txt", size)


## Thing [param thing] built of [param materials] (made safe first, [method Props.sanitize]) on a worker, seeded by [param h]:
## `{built: Props.build's answer, scale}`, {} where nothing is left to build.
static func _built(thing: Dictionary, materials: Dictionary, h: String) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": materials}, [])
	if (safe["things"] as Array).is_empty():
		return {}
	var t: Dictionary = (safe["things"] as Array)[0]
	var none := {"built": {}, "adrift": PackedStringArray()}
	var got: Dictionary = await Workers.away(func() -> Dictionary:
		var built := Props.build(t, safe["materials"], hash(h))
		var adrift := Props.adrift(built)
		# what is in it drawn as a liquid, as its scene draws it ([PropLiquids])
		PropLiquids.of(built, safe["materials"])
		return {"built": built, "adrift": adrift}, "a thing built to picture", none)
	got["scale"] = float(t.get("scale", 1.0))
	return got


## Thing [param thing] of [param materials] built as its picture is (seeded by [param h]) and measured: each part that touches
## nothing, in words ([method Props.adrift]). With no renderer too.
static func adrift(thing: Dictionary, materials: Dictionary, h: String) -> PackedStringArray:
	var got := await _built(thing, materials, h)
	if got.is_empty():
		return PackedStringArray()
	if (got["built"] as Dictionary).get("node") is Node3D:
		((got["built"] as Dictionary)["node"] as Node3D).free()
	return got["adrift"]


## The thing being built to be pictured waited for, if one is: before the process quits (a worker still running as it does
## brings it down).
static func settle() -> void:
	Workers.settle()


## Thing [param thing] built of [param materials] photographed from three sides for an agent to look at ([constant VIEWS]: from a
## little above its front, its right side and above, each [constant VIEW]), written into [param dir] as `prop_<side>.png`: their
## paths, [] where no picture can be taken. Seeded by [param h] as its picture is; one studio, one picture at a time. Played as
## its scene plays it at rest ([PropRig]: its lights lit), as a prop's card picture never is, and wearing what [param dress]
## lays on it as built (`(built) -> void`: a book's painted cover). [param under]: one picture in their place, `prop_under.png` -
## the thing turned over about its depth (what read toward its far edge still does) and seen from above, for a thing whose
## scene shows its underside (an open book's cover).
##
## [param at] (seconds of the video) adds, for each, a picture from its front with every part that runs posed as the video has it
## then ([method PropRig.pose]), and what sways, trembles or swings in [constant WIND], named `prop_at_<seconds>.png`: what a
## moving part does is seen, never only how it starts.
static func views(thing: Dictionary, materials: Dictionary, h: String, dir: String, dress := Callable(), under := false,
		at: Array = []) -> Array:
	if not can_see():
		return []
	while _busy:
		await tree().process_frame
	_busy = true
	var out: Array = []
	var got := await _built(thing, materials, h)
	if not got.is_empty() and (got["built"] as Dictionary).get("node") is Node3D:
		if _shared == null:
			_shared = PropStudio.new()
		var k := float(got["scale"])
		if dress.is_valid():
			dress.call(got["built"])
		if under:
			var lies: AABB = bounds_of(got["built"])
			var node: Node3D = got["built"]["node"]
			node.transform = Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, 2.0 * lies.position.y + lies.size.y, 0.0)) \
				* node.transform
			got["built"]["size"] = AABB(Vector3(-lies.position.x - lies.size.x, lies.position.y, lies.position.z), lies.size)
		var box: AABB = _shared.hold_built(got["built"])
		# as its scene plays it at rest: its lights lit, its parts as they start - an agent changing a light sees what it changed
		var rig := PropRig.new(got["built"])
		_shared._held.scale = Vector3(k, k, k)
		box = AABB(box.position * k, box.size * k)
		DirAccess.make_dir_recursive_absolute(dir)
		for v: Variant in VIEWS:
			if under and String(v[0]) != "above":
				continue
			var img: Image = await _shared.shot(box, v[1] as Vector3, VIEW, "")
			if img != null:
				var path := dir.path_join("prop_under.png" if under else "prop_%s.png" % String(v[0]))
				Files.save_image(img, path)
				out.append(path)
		var air: RidePart = null
		if not at.is_empty() and not ((got["built"] as Dictionary).get("movers", []) as Array).is_empty():
			air = RidePart.new()
			air.wind = Winds.plan(Winds.sanitize(WIND), 1)
			air.take_movers(got["built"], got["built"]["node"])
		for t: Variant in at:
			rig.pose(float(t))
			if air != null:
				air.tick(float(t))
			var still: Image = await _shared.shot(box, VIEWS[0][1] as Vector3, VIEW, "")
			if still != null:
				var path := dir.path_join("prop_at_%s.png" % str(snappedf(float(t), 0.1)))
				Files.save_image(still, path)
				out.append(path)
		if air != null:
			air.free()
		_shared.clear()
	_busy = false
	return out


## Thing [param thing] built of [param materials] whole, to be looked at and turned ([PropViewer]): `{node, box, size, rig}` - its
## node with its flames and its lights lit ([PropRig], as its scene plays it at rest) and what is in it a liquid, level and
## sloshing as it is turned ([PropLiquids]), at its own scale, out of any tree; its bounds there; its true size as a person is
## shown it ([method ThingLibrary.size_said]). {} where nothing can be built. Built on a worker, seeded by [param h] as its picture is. `rig` works its parts
## ([PropRig]): posed at a second of the video, each part that runs is where the video has it.
static func model(thing: Dictionary, materials: Dictionary, h: String, dress := Callable()) -> Dictionary:
	var got := await _built(thing, materials, h)
	if got.is_empty() or not ((got["built"] as Dictionary).get("node") is Node3D):
		return {}
	var b: Dictionary = got["built"]
	var k := float(got["scale"])
	# (what its scene lays on it, where it is shown as the scene has it: a book's painted cover)
	if dress.is_valid():
		dress.call(b)
	var node := lit(b)
	var rig := PropRig.new(b)
	node.scale = Vector3(k, k, k)
	var box := bounds_of(b)
	box = AABB(box.position * k, box.size * k)
	return {"node": node, "box": box, "size": ThingLibrary.size_said(h, size_text(box)), "rig": rig}


## What was built for [param made] (`{node, size}`, its box) as [method model] hands one back; {} for nothing.
static func model_made(made: Dictionary) -> Dictionary:
	return {} if made.is_empty() else {"node": made["node"], "box": made["size"], "size": size_text(made["size"])}


## A thing's size as it is kept and as agents are told it: width x height x depth, centimeters.
static func size_text(box: AABB) -> String:
	return "%s x %s x %s cm" % [cm(box.size.x), cm(box.size.y), cm(box.size.z)]


## [param m] meters as centimeters are written: whole, or to a tenth below 10.
static func cm(m: float) -> String:
	var c := snappedf(m * 100.0, 0.1) if m < 0.1 else float(roundi(m * 100.0))
	return str(roundi(c)) if is_equal_approx(c, roundf(c)) else str(c)


# --- drawing off screen --------------------------------------------------------------------------

## [param thing], standing on the ground and taken over here, from four sides round [param aim] by a plain, even light, [param
## reach] of it filling a picture's height: `{image}` (a sheet of the four) or `{error}`. A shape is judged on it, before anything
## stands round it.
static func round_it(thing: Node3D, aim: Vector3, reach: float) -> Dictionary:
	if tree() == null or not can_see():
		thing.free()
		return {"error": Rules.say("table/table_preview.fault_no_picture")}
	var vp := SubViewport.new()
	vp.size = ROUND_SHEET / 2
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	tree().root.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	root.add_child(thing)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = ROUND_GROUND
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.96, 1.0)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52.0, -35.0, 0.0)
	sun.light_energy = 0.95
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 3.0
	sun.shadow_blur = ShadowFilter.blur(StudioLook.SHADOW_TEXELS)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 6.0)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = ROUND_GROUND
	gm.roughness = 0.95
	ground.material_override = gm
	root.add_child(ground)
	var cam := Camera3D.new()
	cam.fov = ROUND_FOV
	cam.near = 0.02
	cam.far = 20.0
	root.add_child(cam)
	var far := reach / tan(deg_to_rad(ROUND_FOV * 0.5)) * ROUND_OFF
	var sheet := Image.create(ROUND_SHEET.x, ROUND_SHEET.y, false, Image.FORMAT_RGB8)
	for i in 4:
		var dir := (Basis(Vector3.UP, TAU * float(i) / 4.0 + deg_to_rad(25.0)) * Vector3(0.0, 0.55, 0.83)).normalized()
		cam.transform = Transform3D(Basis.looking_at(-dir, Vector3.UP), aim + dir * far)
		var img: Image = await render(vp, FRAMES + 1)
		if img == null or img.is_empty():
			vp.queue_free()
			return {"error": Rules.say("table/table_preview.fault_no_picture")}
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % 2) * (ROUND_SHEET.x / 2), (i / 2) * (ROUND_SHEET.y / 2)))
	vp.queue_free()
	return {"image": sheet}


## [param vp] drawn [param frames] times and read back: its picture, null when it went. Drawn only while the picture is taken. A
## picture that waited for frames to be drawn waited until the window came back (measured in a virtual KWin, on X11 and on
## Wayland: 435 frames run in 3 s, none drawn). So once [constant UNDRAWN] frames pass with nothing drawn, the picture draws its
## own ([method draw_unseen]).
static func render(vp: SubViewport, frames: int) -> Image:
	if vp == null or not is_instance_valid(vp):
		return null
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var drawn := [0]
	var count := func() -> void: drawn[0] += 1
	RenderingServer.frame_post_draw.connect(count)
	var seen := 0
	var idle := 0
	while int(drawn[0]) < frames and is_instance_valid(vp):
		await tree().process_frame
		idle = idle + 1 if int(drawn[0]) == seen else 0
		seen = int(drawn[0])
		if idle >= UNDRAWN and is_instance_valid(vp):
			draw_unseen(frames - seen)
	RenderingServer.frame_post_draw.disconnect(count)
	if not is_instance_valid(vp):
		return null
	var img := vp.get_texture().get_image()
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGB8)
	return img


## [param n] frames drawn now, for a window that draws none ([method render]): every viewport but the window's own, which is set
## aside for them - its picture would go to a screen that takes none, and on Wayland a hidden window's screen can keep the draw
## waiting. Set inactive instead, it takes the viewports under it out of the draw too (measured: the picture came back stale).
static func draw_unseen(n: int) -> void:
	var root := tree().root.get_viewport_rid()
	var was := RenderingServer.viewport_get_update_mode(root)
	RenderingServer.viewport_set_update_mode(root, RenderingServer.VIEWPORT_UPDATE_DISABLED)
	for i in n:
		RenderingServer.force_draw(false, 1.0 / 60.0)
	RenderingServer.viewport_set_update_mode(root, was)


## Thing [param thing], as written with [param materials], from three sides ([method views]), its pictures kept at [param at]:
## `{images}`.
static func viewed(thing: Dictionary, materials: Dictionary, at: String) -> Dictionary:
	var safe := Props.sanitize({"things": [thing], "materials": materials}, [])
	var t: Dictionary = (safe["things"] as Array)[0]
	var paths: Array = await views(t, safe["materials"], ThingLibrary.hash_of(t, safe["materials"]), at)
	return {"images": paths.map(func(p: Variant) -> Image: return Image.load_from_file(String(p))).filter(func(i: Variant) -> bool: return i != null)}


# --- several of them, and one all round --------------------------------------------------------------------

# --- one thing of it alone --------------------------------------------------------------------------------

## The things in [param spec] (a sanitized table: `things`, `materials`) named in [param names] - or all of them - side by side, a
## tile each, built by [param seed] and seen from [param eye] (a direction toward it), each captioned with its number ([param
## numbers]: name -> number, the caller's; else its place here), name and size. null when no picture can be taken.
func things(spec: Dictionary, seed: int, eye: Vector3, names: Array = [], numbers: Dictionary = {}) -> Image:
	if not can_see():
		return null
	var list: Array = []
	for t: Variant in spec.get("things", []):
		if names.is_empty() or names.has(String((t as Dictionary).get("name", ""))):
			list.append(t)
	if list.is_empty():
		return null
	ensure()
	var cols := clampi(ceili(sqrt(float(list.size()) * 1.6)), 1, list.size())
	var rows := ceili(float(list.size()) / float(cols))
	var tile := Vector2i(SHEET.x / cols, SHEET.y / rows)
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(SHEET_GROUND)
	for i in list.size():
		var t: Dictionary = list[i]
		var box := hold(t, spec.get("materials", {}), hash([seed, i, "preview"]))
		var cap := "%d. %s\n%s" \
			% [int(numbers.get(String(t.get("name", "")), i + 1)), String(t.get("name", "")), size_text(box)]
		var img := await shot(box, eye, tile - Vector2i(2, 2), cap)
		if img != null:
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
				Vector2i((i % cols) * tile.x + 1, (i / cols) * tile.y + 1))
	clear()
	return sheet


## One thing from four sides ([constant SIDES]), in a sheet of four. null when no picture can be taken.
func thing(spec: Dictionary, seed: int, eye: Vector3, name: String) -> Image:
	if not can_see():
		return null
	var t := {}
	for x: Variant in spec.get("things", []):
		if String((x as Dictionary).get("name", "")) == name:
			t = x
			break
	if t.is_empty():
		return null
	ensure()
	var box := hold(t, spec.get("materials", {}), hash([seed, 0, "preview"]))
	var tile := Vector2i(SHEET.x / 2, SHEET.y / 2)
	var sheet := Image.create(SHEET.x, SHEET.y, false, Image.FORMAT_RGB8)
	sheet.fill(SHEET_GROUND)
	for i in SIDES.size():
		var side: Vector3 = SIDES[i][1]
		if side == Vector3.ZERO:
			side = eye
		var side_words := Rules.say("table/table_preview." + String(SIDES[i][0]))
		var cap := "%s\n%s - %s" % [String(t.get("name", "")), size_text(box), side_words] if i == 0 else side_words
		var img := await shot(box, side, tile - Vector2i(2, 2), cap)
		if img != null:
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 2) * tile.x + 1, (i / 2) * tile.y + 1))
	clear()
	return sheet


## The things of [param spec] (made safe) called [param names], each shot by itself as built from set number [param seed], seen
## from [param eye] and numbered by [param numbers] - or, [param alone], the one of them from four sides: `{image}`; null where no
## picture can be taken or none of them is built. Its studio is given back.
static func sheet(spec: Dictionary, seed: int, eye: Vector3, names: Array, numbers := {}, alone := false) -> Variant:
	if not can_see() or names.is_empty():
		return null
	var studio := PropStudio.new()
	var img: Image = await studio.thing(spec, seed, eye, String(names[0])) if alone \
		else await studio.things(spec, seed, eye, names, numbers)
	studio.release()
	return {"image": img} if img != null else null
