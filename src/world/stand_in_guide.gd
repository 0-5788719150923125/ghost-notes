extends RefCounted
class_name StandInGuide

## StandInGuide - a character's stand-in (data/figures/mannequin.json) carrying what it carries ([CarriedKit]), as a guide a
## painter paints over and as a model to turn in the hand: a TURNAROUND, the stand-in standing as it stands in its first pose
## drawn five times in a row at one size on one level line, seen from the front round to the back ([constant TURNAROUND],
## degrees toward its own left as data/figures/views.json counts them, so its side is the profile view's side), each drawing
## centered in its fifth of a model sheet ([constant SHEET]) on a pale ground the white figure and its gray things read on. The
## figure is turned, never the camera, so every drawing is lit from the front.
##
## [method built] makes the stand-in on a worker (nothing in it needs the tree); [method turnaround] draws it on the graphics card
## in a viewport of its own in the tree, never headless; [method model] is it whole for [PropViewer]. [method projected] and
## [method shot] are every stand-in guide's framing and picture ([PoseMaker]'s too).
##
## Probe: tests/world/stand_in_guide_probe.gd.

## The turns of a turnaround, front to back: degrees toward the figure's own left.
const TURNAROUND := [0.0, -45.0, -90.0, -135.0, 180.0]
## A turnaround's picture: a model sheet's (rules/pictures/painter.yaml `format` sheet).
const SHEET := Vector2i(1536, 1024)
## The ground it is drawn on.
const GROUND := Color("#d9dade")
## The camera's field of view, and how much more than the figure's height a picture holds at the distance it is seen from.
const FOV := 30.0
const HELD := 1.16
## The room a figure's outline is given past its joints and its things, as a share of its height.
const PAD := 0.05
## The most of its cell a figure fills, across and down.
const FILL := Vector2(0.92, 0.9)
## The pose it stands in.
const STANDS := "stand"


## The stand-in carrying [param kit], fitted to build [param build] ([method FigureFit.measured]; {} its own) and built: `{fig,
## rest, spec}`, or `{error}` where the stand-in does not read. A worker's.
static func built(kit: Array, build := {}) -> Dictionary:
	var spec := FigureFit.mannequin()
	if spec.is_empty():
		return {"error": "the stand-in does not read (%s)" % FigureFit.MANNEQUIN}
	var fitted := FigureFit.fitted(CarriedKit.worn(spec, kit), build)
	var fig := FigureBuild.build(fitted, "")
	return {"fig": fig, "rest": fig["rest"], "spec": fitted}


## The build the stand-in was fitted to as [param fitted] says (`{girth, head}`, how much wider and how much bigger-headed than
## the stand-in as written, [method FigureFit.fitted]'s `fitted`), as [method FigureFit.measured] gives a build; {} for its own.
static func build_of(fitted: Dictionary) -> Dictionary:
	if fitted.is_empty():
		return {}
	var at: Dictionary = FigureFit.mannequin().get("measured", {})
	return {"girth": float(at.get("girth", 1.0)) * float(fitted.get("girth", 1.0)),
		"eye": float(at.get("eye", 1.0)) * float(fitted.get("head", 1.0))}


## The stand-in carrying [param kit] whole, plain and standing, to be turned in the hand ([method PropViewer.hold]): `{node, box,
## size}`, or `{}` where it does not read. A worker's.
static func model(kit: Array, build := {}) -> Dictionary:
	var b := built(kit, build)
	if not b.has("fig"):
		return {}
	var fig: Dictionary = b["fig"]
	var rest: Dictionary = b["rest"]
	FigureBuild.plain(fig)
	var turns := FigureBody.pose(STANDS, "l", rest)
	FigureBuild.pose(fig, turns, FigureBody.hands(STANDS, "l"))
	var f := FigureBody.frames(rest, turns)
	var box := AABB()
	var first := true
	for p: Vector3 in _points(b["spec"], rest, f):
		if first:
			box = AABB(p / 100.0, Vector3.ZERO)
			first = false
		else:
			box = box.expand(p / 100.0)
	var pad := FigureBody.tall_of(rest) / 100.0 * PAD
	box = box.grow(pad)
	return {"node": fig["node"], "box": box, "size": "%d cm tall" % roundi(FigureBody.tall_of(rest))}


## Stand-in [param b] ([method built]) drawn as a turnaround, [constant SHEET] big; null where it is not built. In the tree.
static func turnaround(b: Dictionary) -> Image:
	if not b.has("fig"):
		return null
	var fig: Dictionary = b["fig"]
	var rest: Dictionary = b["rest"]
	var cell := Vector2i(SHEET.x / TURNAROUND.size(), SHEET.y)
	var vp := SubViewport.new()
	vp.size = cell
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var holder := Node3D.new()
	vp.add_child(holder)
	holder.add_child(fig["node"] as Node)
	var cam := Camera3D.new()
	cam.fov = FOV
	vp.add_child(cam)
	(Engine.get_main_loop() as SceneTree).root.add_child(vp)
	cam.current = true
	FigureBuild.plain(fig)
	var turns := FigureBody.pose(STANDS, "l", rest)
	FigureBuild.pose(fig, turns, FigureBody.hands(STANDS, "l"))
	var f := FigureBody.frames(rest, turns)
	var extra := CarriedKit.posed_points(b["spec"], rest, f)
	var tall := FigureBody.tall_of(rest) / 100.0
	var dist := tall * HELD * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var front: Dictionary = FigureBody.VIEWS.get("front", {})
	var pitch := float(front.get("pitch", 0.0))
	var look := float(front.get("look", 0.52))
	# ...one size for every turn: seen from as far back as the widest needs, so all stand on one level line
	var at: Array = FigureBody.turned_camera(0.0, pitch, look, tall, dist)
	cam.look_at_from_position(at[0], at[1], Vector3.UP)
	var back := 1.0
	for yaw: float in TURNAROUND:
		var box := projected(cam, f, Vector3.ZERO, tall * PAD, extra, _turned(yaw))
		back = maxf(back, maxf(box.size.x / (float(cell.x) * FILL.x), box.size.y / (float(cell.y) * FILL.y)) * 1.02)
	at = FigureBody.turned_camera(0.0, pitch, look, tall, dist * back)
	cam.look_at_from_position(at[0], at[1], Vector3.UP)
	var m_per_px := 2.0 * dist * back * tan(deg_to_rad(FOV * 0.5)) / float(cell.y)
	var sheet := Image.create_empty(SHEET.x, SHEET.y, false, Image.FORMAT_RGBA8)
	sheet.fill(GROUND)
	for i in TURNAROUND.size():
		var turn := _turned(float(TURNAROUND[i]))
		var box := projected(cam, f, Vector3.ZERO, tall * PAD, extra, turn)
		# ...each centered across its cell, its height where the camera holds it
		holder.transform = Transform3D(turn, cam.global_transform.basis.x * (float(cell.x) * 0.5 - box.get_center().x) * m_per_px)
		var img := await shot(vp)
		sheet.blend_rect(img, Rect2i(Vector2i.ZERO, cell), Vector2i(cell.x * i + (SHEET.x - cell.x * TURNAROUND.size()) / 2, 0))
	holder.remove_child(fig["node"] as Node)
	vp.queue_free()
	return sheet


## The box round frames [param f] (centimeters, a figure turned by [param turn] and moved by [param moved] meters) and the points
## [param extra] (centimeters, turned and moved with it) in the picture [param cam] takes, each grown by [param pad] (m).
static func projected(cam: Camera3D, f: Dictionary, moved: Vector3, pad: float,
		extra := PackedVector3Array(), turn := Basis()) -> Rect2:
	var box := Rect2()
	var first := true
	var at := PackedVector3Array()
	for k: Variant in f:
		at.append((f[k] as Transform3D).origin)
	at.append_array(extra)
	for c: Vector3 in at:
		var p := turn * (c / 100.0) + moved
		for d: Vector3 in [Vector3(pad, 0, 0), Vector3(-pad, 0, 0), Vector3(0, pad, 0), Vector3(0, 0, pad), Vector3(0, 0, -pad)]:
			var q := cam.unproject_position(p + d)
			if first:
				box = Rect2(q, Vector2.ZERO)
				first = false
			else:
				box = box.expand(q)
	return box


## What viewport [param vp] shows once it has drawn it.
static func shot(vp: SubViewport) -> Image:
	var tree := Engine.get_main_loop() as SceneTree
	for i in 3:
		await tree.process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	return img


# The figure turned so a camera in front of it sees it as one [param yaw] degrees round toward its own left does.
static func _turned(yaw: float) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(-yaw))


# Every joint of frames [param f] and the outermost points of what [param spec] carries in them (centimeters).
static func _points(spec: Dictionary, rest: Dictionary, f: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k: Variant in f:
		out.append((f[k] as Transform3D).origin)
	out.append_array(CarriedKit.posed_points(spec, rest, f))
	return out
