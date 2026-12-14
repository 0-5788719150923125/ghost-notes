extends RefCounted
class_name StoodAside

## StoodAside - a format's show stood to one side of the app, held still and photographed: the format made from its definition in
## a stage of its own ([method stand]), told what it shows by the document it is bound to, so what is seen is what plays. Whoever
## asked for it poses it through its parts and takes a picture through the show's own eye ([method shot]), several of them as one
## sheet ([method sheet]), from another place ([method shot_from]), or from straight above ([method shot_above]).
##
## A LOOK IS ASKED FOR BY NAME ([method look]): `whole`, `above` and `moving` are any format's, taken here of what its parts say;
## any other is the part's that has it (`seen_<name>`, handed this and the look's arguments, waited for). What a part may answer,
## none of it needed:
##   pose_aside(t, light_at)   itself as it is held still at t, its light at light_at (below 0: as it mostly is)
##   told_aside()              what is so of it, for the report beside a picture
##   boxes_aside()             what stands in it: [{name, box}]
##   ground_aside()            what it stands on: {bounds, y}
##   moment_aside(name, from) when what is called name is seen to move, from `from` on: {times, light, pose, said}, {error}, {}
##   for not its
## A look is not cut short: whoever opened this gives it back ([method release]) once the one in hand is over.
##
## Built on a worker, out of the tree, and swapped in for the one before once built: nothing the app's thread touches is shared
## with the build while it runs. Work done again on the one standing goes out of the tree with it the same way ([method again]).
## Its parts are told as it goes aside (`went_aside`, handed the format that stood before it, whose pictures and bakes a part may
## take up), as it is built (`build_aside`) and once it stands (`stood_aside`, handed the same).
##
## Drawn only while a picture is taken. A process with no renderer, or without the app's own nodes, stands nothing ([method
## can_stand]).
##
## Test: tests/world/table_thread_check.gd (a build aside is the build in place, pixel for pixel).

const WORDS := "table/table_preview."
const SIZE := Vector2i(1280, 720)
## The moment a show held still is shown at: some way in, what drifts and smokes in it about.
const STILL_AT := 40.0
## How many frames are drawn before a picture is read back: reflections settle in a few.
const FRAMES := 6
## The ground between a sheet's tiles.
const GROUND := Color(0.06, 0.06, 0.07)

## What its document says, as a format is bound to it.
class Told extends RefCounted:
	var document := {}


## The show's clock where nothing plays: [member at], the voice [member held] seconds off.
class Still extends ShowFeed:
	var at := 0.0
	var held := 0.0

	func session_seed() -> int:
		return 1

	func show_time() -> float:
		return at

	func lead() -> float:
		return held


## The format standing; null before one is.
var format: Format = null
var _stage: SubViewport = null
var _given_back := 0             # how many times it was given back: what is built across one is dropped
var _again := -1                 # the worker doing something again to the one standing, -1 for none
var _halted := false


## Whether a format can be stood here and photographed.
static func can_stand() -> bool:
	return PropStudio.can_see() and PropStudio.tree().root.has_node("Director")


## All it holds given back; a build in hand drops what it built.
func release() -> void:
	_given_back += 1
	if _again >= 0:
		WorkerThreadPool.wait_for_task_completion(_again)
		_again = -1
	if _stage != null and is_instance_valid(_stage):
		_stage.queue_free()
	_stage = null
	format = null


## What is baked in the one standing given up: whoever waits for it is told so, and nothing is baked after.
func halt() -> void:
	_halted = true
	if stands():
		format.parts_do(&"halt_aside")


func halted() -> bool:
	return _halted


func stands() -> bool:
	return format != null and is_instance_valid(format)


## Format [param of] (its key, or a definition) stood over [param doc] (what its parts are bound to: an object with a `document`)
## at [param size], in place of the one before, its show [param feed] (the one up, for none); "" once it stands, else why not.
func stand(of: Variant, doc: Object, size := SIZE, feed: ShowFeed = null) -> String:
	if not can_stand():
		return Rules.say(WORDS + "fault_unstood", {"see": PropStudio.can_see()})
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.size = size
	stage.render_target_update_mode = SubViewport.UPDATE_DISABLED
	var made := Format.make(of) if of is String else Format.assemble(of as Dictionary)
	var before := format if stands() else null
	made.aside = true
	if feed != null:
		made.feed = feed
	made.parts_do(&"went_aside", [before])
	var since := _given_back
	await Workers.away(func() -> void:
		made.mount(stage)
		made.bind_captions(doc)
		made.parts_do(&"build_aside"), "a show stood aside")
	if _given_back != since:
		stage.free()
		return Rules.say(WORDS + "fault_given_back")
	made.parts_do(&"stood_aside", [before if before != null and is_instance_valid(before) else null])
	PropStudio.tree().root.add_child(stage)
	if _stage != null and is_instance_valid(_stage):
		_stage.queue_free()
	_stage = stage
	format = made
	return ""


## [param work] done on a worker to the one standing, out of the tree meanwhile; "" once it is back, else why not.
func again(work: Callable, what: String) -> String:
	var stage := _stage
	var parent := stage.get_parent()
	var at := stage.get_index()
	var held := format
	held.away = true
	parent.remove_child(stage)
	var since := _given_back
	_again = WorkerThreadPool.add_task(work, false, what)
	while _again >= 0 and not WorkerThreadPool.is_task_completed(_again):
		await PropStudio.tree().process_frame
	if _again >= 0:
		WorkerThreadPool.wait_for_task_completion(_again)
		_again = -1
	held.away = false
	if _given_back != since or not is_instance_valid(stage):
		return Rules.say(WORDS + "fault_given_back_acts")
	if is_instance_valid(parent):
		parent.add_child(stage)
		parent.move_child(stage, mini(at, parent.get_child_count() - 1))
	return ""


## A picture through the show's own eye as it is posed; null where none can be taken.
func shot(frames := FRAMES) -> Image:
	return await PropStudio.render(_stage, frames)


## [param n] pictures as one sheet, [param across] to a row: [param pose] called with each one's number before it is taken. null
## where one could not be.
func sheet(n: int, across: int, pose: Callable) -> Image:
	var size := _stage.size
	var down := ceili(float(n) / float(across))
	var out := Image.create(size.x, size.y, false, Image.FORMAT_RGB8)
	out.fill(GROUND)
	for i in n:
		pose.call(i)
		var img := await shot()
		if img == null:
			return null
		img.resize(size.x / across - 2, size.y / down - 2, Image.INTERPOLATE_LANCZOS)
		out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()),
			Vector2i((i % across) * (size.x / across) + 1, (i / across) * (size.y / down) + 1))
	return out


## A picture from [param xf] through the show's own lens, its eye put back after.
func shot_from(xf: Transform3D) -> Image:
	var cam := format.world_camera
	var was := cam.transform
	cam.transform = xf
	var img := await shot()
	if is_instance_valid(cam):
		cam.transform = was
	return img


## A plan: all of [param bounds] from straight above, the near side at the bottom, with [param outline] (points x, z) drawn on it
## [param y] up.
func shot_above(bounds: AABB, outline := PackedVector2Array(), y := 0.0) -> Image:
	var mid := bounds.get_center()
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.size = maxf(bounds.size.z, bounds.size.x * float(_stage.size.y) / float(_stage.size.x)) * 1.08
	cam.near = 0.05
	cam.far = 6.0
	cam.environment = format.world_camera.environment
	format.world_root.add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(mid.x, y + 2.0, mid.z))
	var line := _line(outline) if outline.size() > 1 else null
	if line != null:
		line.position.y = y
		format.world_root.add_child(line)
	cam.make_current()
	var img := await shot()
	if stands():
		format.world_camera.make_current()
		cam.queue_free()
		if line != null:
			line.queue_free()
	return img


static func _line(points: PackedVector2Array) -> MeshInstance3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color(1.0, 0.85, 0.2)
	var mesh := ImmediateMesh.new()
	mesh.surface_begin(Mesh.PRIMITIVE_LINE_STRIP, mat)
	for i in points.size() + 1:
		var p := points[i % points.size()]
		mesh.surface_add_vertex(Vector3(p.x, 0.002, p.y))
	mesh.surface_end()
	var out := MeshInstance3D.new()
	out.mesh = mesh
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


# --- looked at by name --------------------------------------------------------------------------------------

## Look [param name] at what stands, with [param args]: `{image}` and what is told beside it, or `{error}`.
func look(name: String, args := {}) -> Dictionary:
	match name:
		"whole":
			return await _whole(args)
		"above":
			return await _above()
		"moving":
			return await _moving(args)
	for p in format.parts:
		if p.has_method("seen_" + name):
			return await p.call("seen_" + name, self, args)
	return {"error": Rules.say(WORDS + "fault_no_look", {"name": name})}


## What stands held still at [param t], its light at [param light_at] (below 0: as it mostly is).
func hold(t := STILL_AT, light_at := -1.0) -> void:
	format.parts_do(&"pose_aside", [t, light_at])


## What its parts say is so of it.
func told() -> Dictionary:
	var out := {}
	for p in format.parts:
		if p.has_method(&"told_aside"):
			out.merge(p.call(&"told_aside") as Dictionary)
	return out


## Look [param name] with [param args] at format [param of] stood over [param document] at moment [param at], its voice [param
## held] seconds off, and given back.
static func seen_once(of: Variant, document: Dictionary, name: String, args := {}, at := STILL_AT, held := 0.0) -> Dictionary:
	var aside := StoodAside.new()
	var told_of := Told.new()
	told_of.document = document
	var feed := Still.new()
	feed.at = at
	feed.held = held
	var err := await aside.stand(of, told_of, SIZE, feed)
	var got: Dictionary = await aside.look(name, args) if err.is_empty() else {"error": err}
	aside.release()
	return got


## A picture as it is handed on, or that none could be taken.
static func shown(img: Image) -> Dictionary:
	return {"image": img} if img != null else {"error": Rules.say(WORDS + "fault_no_picture")}


## [param work] done on a worker, the app drawing on meanwhile; false where what it was for was given up or given back.
func worked_out(work: Callable, what: String) -> bool:
	if halted():
		return false
	var since := _given_back
	await Workers.away(work, what)
	return not halted() and _given_back == since and stands()


# The first answer a part gives to [param what], null for none.
func _first(what: StringName) -> Variant:
	for p in format.parts:
		if p.has_method(what):
			var got: Variant = p.call(what)
			if got != null:
				return got
	return null


# From the show's own eye, with what is told of it; with `numbers` (name -> number) what stands carries its number.
func _whole(args: Dictionary) -> Dictionary:
	hold()
	var out := told()
	var numbers: Dictionary = args.get("numbers", {})
	var tags: Tags = null
	if not numbers.is_empty():
		tags = Tags.new()
		var boxes: Variant = _first(&"boxes_aside")
		for th: Dictionary in boxes if boxes is Array else []:
			var box: AABB = th["box"]
			var mid := box.get_center()
			var at: Variant = Cameras.project(format.world_camera.transform, format.world_camera.fov,
				Vector3(mid.x, box.end.y, mid.z))
			if at != null and numbers.has(String(th["name"])):
				tags.marks.append({"at": (at as Vector2) * Vector2(_stage.size) - Vector2(0.0, 14.0),
					"text": str(numbers[String(th["name"])])})
		_stage.add_child(tags)
	out.merge(shown(await shot()))
	if tags != null and is_instance_valid(tags):
		tags.queue_free()
	return out


# From straight above, the stretch the show's eye takes in outlined.
func _above() -> Dictionary:
	hold()
	var ground: Variant = _first(&"ground_aside")
	if ground == null:
		return {"error": Rules.say(WORDS + "fault_no_look", {"name": "above"})}
	var y := float((ground as Dictionary)["y"])
	var eye := format.world_camera.transform
	eye.origin.y -= y
	return shown(await shot_above((ground as Dictionary)["bounds"], TopView.frame_on(eye, format.world_camera.fov), y))


# What is called `name` in it as it moves, a picture at each of its times.
func _moving(args: Dictionary) -> Dictionary:
	var name := String(args.get("name", ""))
	var moment := {"error": Rules.say(WORDS + "fault_no_look", {"name": name})}
	for p in format.parts:
		if p.has_method(&"moment_aside"):
			var got: Dictionary = p.call(&"moment_aside", name, STILL_AT)
			if not got.is_empty():
				moment = got
			if got.has("times"):
				break
	if moment.has("error"):
		return moment
	var times: Array = moment["times"]
	var pose: Callable = moment.get("pose", Callable())
	return shown(await sheet(times.size(), 2, func(i: int) -> void:
		hold(float(times[i]), float(times[i]) if bool(moment.get("light", false)) else -1.0)
		if pose.is_valid():
			pose.call(float(times[i])))).merged(moment.get("said", {}))


## The numbers over what stands ([method _whole]): each a small tag just over the top of one.
class Tags:
	extends Node2D
	var marks: Array = []

	func _draw() -> void:
		var font := ThemeDB.fallback_font
		for m: Variant in marks:
			var at: Vector2 = (m as Dictionary)["at"]
			var text := String((m as Dictionary)["text"])
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
			var r := Rect2(at - Vector2(w * 0.5 + 5.0, 10.0), Vector2(w + 10.0, 19.0))
			draw_rect(r, Color(0.98, 0.98, 0.96, 0.85))
			draw_rect(r, Color(0.08, 0.08, 0.08), false, 1.5)
			draw_string(font, Vector2(at.x - w * 0.5, at.y + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15,
				Color(0.08, 0.08, 0.08))
