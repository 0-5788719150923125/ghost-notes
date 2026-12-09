extends RefCounted
class_name FigureStudio

## FigureStudio - a 3D figure photographed off screen in this process, for the agents that design and act it to see what they
## wrote (next/figures_3d.md): its TURNAROUND (front, three-quarter, profile and back side by side on one sheet, seen square-on
## as a model sheet is drawn), its FACES (a close of its head wearing each face asked for, on one sheet), and an ACTION as a strip
## of moments across one take ([FigureTake]). Each is one picture, so a look costs one.
##
## Built on a worker ([method FigureBuild.build]) and held while the spec stays the same, so a designer rendering pose after pose
## builds it once. Drawn in a viewport of its own, only while a picture is taken ([method PropStudio.render]); one picture at a
## time. A process with no renderer takes none ([method can_see]).

## A view's size on the turnaround (px), a face's close, and a moment's on an action's strip.
const BODY := Vector2i(400, 640)
const FACE := Vector2i(520, 520)
## A part framed close ([method turnaround]'s `frame` or `worn`): each side's picture, laid [constant CLOSE_ACROSS] to a row, and
## the one picture seen from an angle asked. A sheet's longest side stays within what an agent is shown whole
## ([constant TextGen.LOOK_EDGE]): a wider one reaches it smaller.
const CLOSE := Vector2i(784, 784)
const CLOSE_ACROSS := 2
const ANGLED := Vector2i(1568, 1568)
const MOMENT := Vector2i(260, 400)
## The sides a turnaround is seen from: a direction from its middle toward the camera.
const SIDES := {"front": Vector3(0, 0, 1), "three_quarter": Vector3(0.72, 0, 0.69), "profile": Vector3(1, 0, 0),
	"back": Vector3(0, 0, -1)}
## How many frames are drawn before a picture is read back.
const FRAMES := 3
## How many faces fit on one sheet, and how many moments on an action's strip, at most.
const FACES_MOST := 9
const MOMENTS := 6
## The ground's color under it, and the color behind.
const GROUND := Color(0.82, 0.8, 0.76)

static var _vp: SubViewport = null
static var _cam: Camera3D = null
static var _held: Node3D = null
static var _fig := {}
static var _fig_key := 0
static var _busy := false


## Whether this process can take a picture at all.
static func can_see() -> bool:
	return PropStudio.can_see()


## Figure [param spec] (its pictures in [param folder]) posed as [param how] says and photographed from each side in [param sides]
## ([constant SIDES]), side by side on one sheet written to [param path]: the path, "" where none can be taken. [param how]:
## `pose` (a pose's name, or a row written in place; standing where none), `side`, `hands` (`{l, r}`), `face` (a row of
## faces.json, or shapes weighed), `look` ([FigureLook]; the figure's own where none), `frame` (a joint whose part of the body
## fills the picture, [method framed]) or `worn` (a worn thing by its slot's key, [method worn_framed]), and `turn` and `tilt`
## (degrees: the camera turned round it toward the figure's left from the front, and raised over it, below zero from beneath) -
## an angle asked is one large picture instead of the sides.
static func turnaround(spec: Dictionary, folder: String, path: String, how := {}, sides: Array = ["front", "three_quarter",
		"profile", "back"]) -> String:
	if not can_see():
		return ""
	var fig := await _figure(spec, folder)
	if fig.is_empty():
		return ""
	_stand(fig, how)
	var shots: Array[Image] = []
	var box := whole_framed(fig)
	var size := BODY
	var across := sides.size()
	var frame := String(how.get("frame", ""))
	var worn := String(how.get("worn", ""))
	if not frame.is_empty() or not worn.is_empty():
		box = worn_framed(fig, worn) if not worn.is_empty() else framed(fig, frame)
		size = CLOSE
		across = CLOSE_ACROSS
		if box.size == Vector3.ZERO:
			_busy = false
			return ""
	if how.has("turn") or how.has("tilt"):
		var yaw := deg_to_rad(float(how.get("turn", 0.0)))
		var pitch := deg_to_rad(clampf(float(how.get("tilt", 0.0)), -89.0, 89.0))
		var img := await _shot(box, Vector3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)), ANGLED, false)
		_busy = false
		return _sheet([img] as Array[Image] if img != null else [] as Array[Image], path, 1)
	for s: Variant in sides:
		if SIDES.has(String(s)):
			var img := await _shot(box, SIDES[String(s)] as Vector3, size, true)
			if img != null:
				shots.append(img)
	_busy = false
	return _sheet(shots, path, across)


## Figure [param spec] standing as [param how] says ([method turnaround]'s `pose`, `face`, `look`), photographed square-on from
## each direction in [param dirs] (toward the camera from its middle), each picture [constant BODY] alone: `{images, cm_px}` -
## `cm_px` the centimeters of the figure a pixel spans in every one. {} where none can be taken.
static func shots(spec: Dictionary, folder: String, how: Dictionary, dirs: Array[Vector3]) -> Dictionary:
	if not can_see():
		return {}
	var fig := await _figure(spec, folder)
	if fig.is_empty():
		return {}
	_stand(fig, how)
	var box := whole_framed(fig)
	var images: Array[Image] = []
	for d in dirs:
		var img := await _shot(box, d, BODY, true)
		if img != null:
			img.convert(Image.FORMAT_RGB8)
			images.append(img)
	_busy = false
	return {"images": images, "cm_px": _cam.size * 100.0 / float(BODY.y)}


## The box (meters, in the studio) that frames figure [param fig] whole as it stands, from its soles: its body with room round
## it, grown to hold everything it is built of (a halo, a weapon on its back over its head), and as deep as it is wide, round
## its middle, so one box frames it from every side at one scale.
static func whole_framed(fig: Dictionary) -> AABB:
	var tall := FigureBody.tall_of(fig["rest"] as Dictionary) / 100.0
	var box := AABB(Vector3(-tall * 0.32, 0.0, -tall * 0.32), Vector3(tall * 0.64, tall * 1.04, tall * 0.64))
	# (each thing in the figure's own space, its node's place: it stands there in the studio, and a test holds it out of a tree)
	var todo: Array = [[fig["node"] as Node, Transform3D.IDENTITY]]
	while not todo.is_empty():
		var at: Array = todo.pop_back()
		for c: Node in (at[0] as Node).get_children():
			var n := c as Node3D
			if n == null or not n.visible:
				continue
			var t: Transform3D = at[1] * n.transform
			todo.append([n, t])
			if n is VisualInstance3D:
				box = box.merge(t * (n as VisualInstance3D).get_aabb())
	var r := maxf(maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z))
	return AABB(Vector3(-r, minf(box.position.y, 0.0), -r), Vector3(r * 2.0, box.end.y - minf(box.position.y, 0.0), r * 2.0))


## The box (meters, in the studio) that frames joint [param joint]'s part of figure [param fig] standing as it is: round the
## middle of its bone (the joint to the next along it, or to its tip: the head whole, a forearm, a hand), as far as the bone is
## long and the joints hung from it lie (a chest out to its shoulders, hips to the thighs). An empty box for no joint it has.
static func framed(fig: Dictionary, joint: String) -> AABB:
	var sk: Skeleton3D = fig["skeleton"]
	var bi := sk.find_bone(joint)
	var rest: Dictionary = fig["rest"]
	if bi < 0 or not rest.has(joint):
		return AABB()
	var here: Vector3 = rest[joint]
	var nxt := FigureBody.next_in(joint, rest)
	var to: Vector3 = rest.get(nxt, rest.get(joint + "_tip", here))
	var mid := (here + to) * 0.5
	var reach := here.distance_to(to) * 0.65
	for j: Variant in rest:
		if sk.find_bone(String(j)) >= 0 and FigureBody.parent_in(String(j), rest) == joint:
			reach = maxf(reach, mid.distance_to(rest[j]) * 1.15)
	# (a joint at rest is turned as the figure's axes are: a place by its bone at rest is that far from it as it is posed)
	var at := sk.global_transform * (sk.get_bone_global_pose(bi) * ((mid - here) / 100.0))
	var r := clampf(reach / 100.0, 0.06, 0.45)
	return AABB(at - Vector3.ONE * r, Vector3.ONE * r * 2.0)


## The box (meters, in the studio) that frames what figure [param fig] wears on [param key] ([method FigureWear.key_of]:
## `shoulder_r`, `torso`, `head`), a margin round it; an empty box where it wears nothing there.
static func worn_framed(fig: Dictionary, key: String) -> AABB:
	var mi := (fig.get("wears", {}) as Dictionary).get(key) as MeshInstance3D
	if mi == null:
		return AABB()
	var b := mi.global_transform * mi.get_aabb()
	return b.grow(maxf(b.size.length() * 0.08, 0.01))


## Figure [param spec]'s head close, wearing each face of [param faces] (rows of faces.json, or shapes weighed) in turn, on one
## sheet written to [param path] (three across): the path, "" where none can be taken. Seen from [param side] ([constant SIDES]).
static func faces(spec: Dictionary, folder: String, path: String, faces: Array, side := "front", how := {}) -> String:
	if not can_see():
		return ""
	var fig := await _figure(spec, folder)
	if fig.is_empty():
		return ""
	var shots: Array[Image] = []
	for f: Variant in faces.slice(0, FACES_MOST):
		var h := how.duplicate()
		h["face"] = f
		_stand(fig, h)
		var frames := FigureBody.frames(fig["rest"] as Dictionary, {})
		var head: Vector3 = (frames["head"] as Transform3D).origin / 100.0 if frames.has("head") else Vector3(0, 1.5, 0)
		var top: Vector3 = (frames.get("head_tip", frames["head"]) as Transform3D).origin / 100.0 if frames.has("head") else head
		# the box's half-width: a lens frames a box by its whole diagonal, so a cube a little over half the skull's height holds
		# the face from brow to chin, centered a third of the way up from the head's joint
		var r := maxf(top.y - head.y, 0.08) * 0.42
		var at := (fig["node"] as Node3D).position + Vector3(0, head.y + (top.y - head.y) * 0.3, 0)
		var img := await _shot(AABB(at - Vector3(r, r, r), Vector3(r, r, r) * 2.0), SIDES.get(side, SIDES["front"]) as Vector3,
			FACE,
			false)
		if img != null:
			shots.append(img)
	_busy = false
	return _sheet(shots, path, 3)


## Action [param action]'s take on seed [param seed] by figure [param spec], as [constant MOMENTS] moments across its length seen
## from [param side], on one strip written to [param path], its mouth saying [param words] from its start ([method
## FigureFace.spoken]): the path, "" where none can be taken.
static func action(spec: Dictionary, folder: String, path: String, action: Dictionary, seed: int,
		side := "three_quarter", words := "") -> String:
	if not can_see():
		return ""
	var fig := await _figure(spec, folder)
	if fig.is_empty():
		return ""
	var take := FigureTake.make(action, seed, fig["rest"] as Dictionary)
	if take.frames == 0:
		_busy = false
		return ""
	var tall := FigureBody.tall_of(fig["rest"] as Dictionary) / 100.0
	var line := Visemes.timeline(FigureFace.phones_of(words)) if not words.strip_edges().is_empty() else []
	var shots: Array[Image] = []
	for i in MOMENTS:
		var t := take.length * float(i) / float(MOMENTS - 1)
		FigureBuild.stand(fig, take.turns_at(t), {}, FigureFace.spoken(take.face_at(t), t, line), take.root_at(t))
		var mid := Vector3(take.root_at(t).x, 0.0, take.root_at(t).z) / 100.0
		var box := AABB(mid + Vector3(-tall * 0.34, 0.0, -tall * 0.34), Vector3(tall * 0.68, tall * 1.04, tall * 0.68))
		var img := await _shot(box, SIDES.get(side, SIDES["three_quarter"]) as Vector3, MOMENT, true)
		if img != null:
			shots.append(img)
	_busy = false
	return _sheet(shots, path, MOMENTS)


## What it holds let go: the figure built and its viewport.
static func release() -> void:
	if not _fig.is_empty() and (_fig["node"] as Node) != null and is_instance_valid(_fig["node"]):
		(_fig["node"] as Node).queue_free()
	_fig = {}
	_fig_key = 0
	if _vp != null and is_instance_valid(_vp):
		_vp.queue_free()
	_vp = null


# Figure [param spec] built and standing in the studio, the one held where it is the same: one picture at a time, so this waits
# for one being taken (and holds the studio until the caller lets [member _busy] go).
static func _figure(spec: Dictionary, folder: String) -> Dictionary:
	var tree := PropStudio.tree()
	while _busy:
		await tree.process_frame
	_busy = true
	_ensure()
	var key := hash([spec, folder])
	if key != _fig_key or _fig.is_empty() or not is_instance_valid(_fig["node"]):
		if not _fig.is_empty() and is_instance_valid(_fig["node"]):
			(_fig["node"] as Node).queue_free()
		var got: Dictionary = await Workers.away(func() -> Dictionary: return FigureBuild.build(spec, folder), "figure studio", {})
		if not (got.get("node") is Node3D):
			_busy = false
			return {}
		_fig = got
		_fig_key = key
		_held.add_child(got["node"] as Node3D)
		_fig["look_own"] = String(spec.get("look", FigureLook.FIRST))
	return _fig


# Figure [param fig] standing as [param how] says (a pose, its hands, a face, a look).
static func _stand(fig: Dictionary, how: Dictionary) -> void:
	var rest: Dictionary = fig["rest"]
	var side := "r" if String(how.get("side", "l")) == "r" else "l"
	var p: Variant = how.get("pose", "stand")
	var row := FigureBody.row_in(p, side) if FigureActions.pose_known(p) else {}
	var turns := FigureBody.turns_of(row, rest)
	var written: Dictionary = row.get("hands", {}) if row.get("hands") is Dictionary else {}
	var asked: Dictionary = how.get("hands", {}) if how.get("hands") is Dictionary else {}
	var hands := {"hand_l": String(asked.get("l", written.get("l", "relaxed"))),
		"hand_r": String(asked.get("r", written.get("r", "relaxed")))}
	var root := FigureBody.v3(row.get("root")) * (FigureBody.tall_of(rest) / FigureBody.WRITTEN_TALL)
	root.y += FigureBody.grounded(rest, turns)
	FigureBuild.stand(fig, turns, hands, FigureTake.face_of(how.get("face", "rest")), root)
	var look := String(how.get("look", fig.get("look_own", FigureLook.FIRST)))
	FigureLook.apply(fig, look if FigureLook.LOOKS.has(look) else FigureLook.FIRST)


# One picture of what the studio holds, framed to [param box] from [param side] at [param size]: square-on ([param flat], as a
# model sheet is drawn) or through a lens.
static func _shot(box: AABB, side: Vector3, size: Vector2i, flat: bool) -> Image:
	_vp.size = size
	var c := box.get_center()
	var dir := side.normalized()
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3(0, 0, -1)
	var aspect := float(size.x) / float(maxi(size.y, 1))
	var r := maxf(box.size.length() * 0.5, 0.01)
	if flat:
		_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		_cam.size = maxf(box.size.y, maxf(box.size.x, box.size.z) / aspect) * 1.02
		_cam.transform = Transform3D(Basis.looking_at(-dir, up), c + dir * (r * 4.0))
	else:
		_cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		_cam.fov = 28.0
		var dist := r / sin(deg_to_rad(_cam.fov) * 0.5 * minf(1.0, aspect))
		_cam.transform = Transform3D(Basis.looking_at(-dir, up), c + dir * dist)
	_cam.far = r * 12.0 + 2.0
	return await PropStudio.render(_vp, FRAMES)


# Pictures [param shots] laid in rows of [param across] on one sheet, written to [param path]: the path, "" for none.
static func _sheet(shots: Array[Image], path: String, across: int) -> String:
	if shots.is_empty():
		return ""
	var w := shots[0].get_width()
	var h := shots[0].get_height()
	var cols := clampi(across, 1, shots.size())
	var rows := ceili(float(shots.size()) / float(cols))
	var sheet := Image.create(w * cols, h * rows, false, Image.FORMAT_RGB8)
	sheet.fill(GROUND)
	for i in shots.size():
		var img := shots[i]
		img.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % cols) * w, (i / cols) * h))
	return path if Files.save_image(sheet, path).is_empty() else ""


static func _ensure() -> void:
	if _vp != null and is_instance_valid(_vp):
		return
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_4X
	_vp.size = BODY
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	PropStudio.tree().root.add_child(_vp)
	var root := Node3D.new()
	_vp.add_child(root)
	_cam = Camera3D.new()
	_cam.near = 0.01
	# (lit as the figure's view and the props' studio are: a look that draws things as they are needs it; the drawn ones light
	# themselves)
	var env := StudioLook.environment()
	env.background_mode = Environment.BG_COLOR
	env.background_color = GROUND
	_cam.environment = env
	root.add_child(_cam)
	StudioLook.light(root)
	_held = Node3D.new()
	root.add_child(_held)
