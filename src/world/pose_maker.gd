extends RefCounted
class_name PoseMaker

## PoseMaker - a character's key poses painted as they are wanted and kept in its bank ([PoseBank]) for every later show
## (next/animation_study.md), as a TV cartoon holds a drawing until the next: a plain stand-in, a construction figure
## (data/figures/mannequin.json), fitted to its build ([FigureFit]) takes each pose wanted ([member wanted], rows of
## data/figures/poses.json, [FigureBody]) that its guides do not hold yet, and is drawn as guides, up to [constant PER_SHEET] to a
## sheet, each from its view (a pose's key names it after an `@`, [method FigureBody.key_of]; data/figures/views.json), standing
## on the lowest of its knees and feet ([method FigureBody.grounded]), with a plain block under one that sits. The painter paints
## the character over them (rules/cartoon/poses.yaml): its first sheet ever alone, then every later sheet and its head four times
## over a guide of the stand-in's head - its mouth shut, open, wide, its eyes shut - each with the first sheet in hand, so all are
## in one sheet's colors; the puppet host cuts every sheet (rig.py `poses`) into the bank. The guides (`sheets/guides.json`) grow
## a sheet at a time, so the bank grows only by what a show asks of it; a sheet painted is kept unless it is made [member again],
## which paints the poses wanted anew.
##
## A bank is painted from one drawing of its character ([member front], its sha kept with the guides): poses asked for from
## another drawing begin another bank, the last one kept beside it as a version (`poses_versions/` and the first letters of its
## drawing's sha) and brought back whenever that drawing is painted from again.
##
## ITS MOUTHS ARE PAINTED ON ITS OWN HEAD ([constant PoseBank.MOUTHS]): once its poses are cut, every view its cels are seen from
## that no mouth sheet has yet ([method mouths_lack]) gets a row of one sheet - that view's head as cut, repeated across
## [constant MOUTH_COLUMNS], each copy painted with one mouth or its eyes shut (rules/cartoon/poses.yaml `mouths`) - and the bank
## is cut again with them (rig.py `poses`), each view's stickers laid on its cels.
##
## EVERY SHEET IS LOOKED AT BEFORE IT IS USED: where it has a [member looker], each sheet painted goes to that writer beside its
## painter's brief word for word and what the painter was given (rules/cartoon/poses.yaml `look`), at
## [constant TextGen.LOOK_EDGE]; one sent back is kept beside the sheet (`sheet_K_sent_N.png`) and painted again told every
## fault, at most [constant REPAINTS] times, and nothing is painted with it in hand or cut from it until it passes.
##
## The guides are drawn on the graphics card, in a viewport of its own in the tree (never headless); the stand-in is built and
## the guides are written on a worker. Start it with [method start] and call [method pump] each frame until [method busy] is
## false; [member error] says why it stopped, or is "".

const DIR := "poses"
const SHEETS := "sheets"
const LAYOUT := "guides.json"
## The poses wanted where none are named: a paper doll's stances, rests, habits and gestures ([CartoonMotion]).
const POSES := ["stand", "easy", "crossed", "behind", "hip", "belt", "clasp", "hips", "chin", "explain", "explain_both", "fist",
	"point", "shrug", "recoil"]
## The pose every character's bank holds, whatever is wanted: how it stands.
const FIRST := "stand"
const PER_SHEET := 3
## A figure's picture on a sheet, and a head's (px).
const CELL := Vector2i(512, 1024)
const HEAD_CELL := Vector2i(384, 1024)
## A sheet of one figure: as wide as 2:3 is at a cell's height, the figure in its middle.
const ONE_WIDE := 683
const HEADS := 4
## The camera's field of view, and how much more than the figure's height a picture holds at the distance every view is seen
## from ([method FigureBody.view_camera]).
const FOV := 30.0
const HELD := 1.16
## The height a head's picture holds (m).
const HEAD_HELD := 0.92
## The room a figure's outline is given past its joints, as a share of its height.
const GIRTH_PAD := 0.05
## The most of its cell a figure fills: one that would fill more is seen from farther back, drawn smaller (its cell's `scale`).
const FILL := 0.96
## The block under a figure that sits: how far below its hip joints its top is, how wide and deep it is (shares of its height),
## and its shade.
const SEAT_BELOW := 0.05
const SEAT_SIZE := Vector2(0.27, 0.24)
const SEAT_SHADE := Color(0.62, 0.62, 0.64)
## Where a bank's earlier drawings' banks are kept, beside it, and how many letters of a drawing's sha name one.
const VERSIONS := "poses_versions"
const VERSION_NAME := 10
const MAGENTA := Color(1, 0, 1)
## The most times one sheet is sent back and painted again; after that it stands with what was found.
const REPAINTS := 2
## How much longer than [constant RiggerTools.RUN_MOST] cutting the bank may take for each sheet it is cut from (s).
const CUT_PER_SHEET := 20.0
## A mouth sheet: what each copy across a row is painted with, in order (a mouth of [constant PoseBank.MOUTHS], or the eyes
## shut); the most views down one sheet and its size (px); how much round a head a copy holds (shares of its size: beside it,
## above it for what crowns it, below it to the shoulders) and how much of its place it fills; the views whose face is not seen.
const MOUTH_COLUMNS := ["rest", "closed", "teeth", "open", "wide", "round", "fv", "eyes_shut"]
const MOUTH_ROWS := 4
const MOUTH_SHEET := Vector2i(1536, 1024)
const MOUTH_HOLD := Vector3(1.25, 1.15, 0.85)
const MOUTH_FILL := 0.92
const FACELESS := ["back"]
## The poses whose painting a view's mouths are painted on, the first the bank has (else any of that view).
const MOUTH_ON := ["stand", "easy", "clasp", "hip", "crossed", "belt", "behind"]

var name := ""
var painter := {}
## Who looks at each sheet as it is painted (`{agent, model, effort}`, a writer); none, and a sheet is cut as it is painted.
var looker := {}
var again := false
## The poses to have (rows of [member FigureBody.POSES]); [constant POSES] where none are named. [constant FIRST] is always among
## them.
var wanted: PackedStringArray = PackedStringArray(POSES)
## The drawing of it the painter paints from, and that drawing cut off its paper (measured for its build) with how far down its
## eyes are in it (-1 unknown): its puppet's where none is given.
var front := ""
var cut := ""
var eye_y := -1.0
## Where its bank is kept: its puppet's ([method PoseBank.folder_of]) where none is given.
var where := ""
## What it carries or wears on its body ([CarriedKit]): drawn on its stand-in in every guide, darker than it, and its painter told
## what each shape is.
var carries: Array = []
## How its words build it ([method FigureFit.written]): its stand-in's legs as long as they have them, its head and width as its
## drawing measures them, the words' where it cannot be measured.
var body := {}
## Stop once the guides are drawn, painting nothing.
var guides_only := false
var error := ""
## "", "building", "drawing", "writing", "painting", "cutting", "done".
var state := ""
## Each sheet's state: "", "painting", "painted" or "failed" (`heads` among them).
var sheets := {}

var _box := {}                   # what the worker built: {fig, rest, spec}
var _wrote := {}                 # what the worker that writes the guides said: {error}
var _task := -1
var _jobs := {}                  # sheet -> job id
var _layout := {}
var _new: Array = []              # the poses to draw, a sheet's each: [[pose...]]
var _heads := false               # whether the heads are drawn this time
var _mouthed := false             # its mouths have been seen to once this time
var _mouth_box := {}              # what the worker that lays out a mouth sheet said: {entry, error}
var _briefs := {}                 # sheet -> what its painter was told and given this time: {prompt, refs}
var _looks := {}                  # sheet -> the job id of the look at it
var _sent := {}                   # sheet -> every fault it was sent back for, each once
var _rounds := {}                 # sheet -> how many times it was sent back


func _init(who: String, paints: Dictionary, anew := false) -> void:
	name = who
	painter = paints
	again = anew


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		Workers.release(_task)


## Where character [param who]'s key poses are kept where nothing else is said: its puppet's.
static func folder_of(who: String) -> String:
	return PoseBank.folder_of(who)


## Where sheet [param key] of the bank at [param bank] is kept as painted (`0`, `1`... or `heads`), and its guide.
static func painted_file(bank: String, key: String) -> String:
	return bank.path_join(SHEETS).path_join("sheet_%s.png" % key)


static func guide_file(bank: String, key: String) -> String:
	return bank.path_join(SHEETS).path_join("guide_%s.png" % key)


## The poses of [param poses] the bank at [param bank] has not cut ([constant FIRST] wanted in every bank): what painting it
## would paint. Reads its `bank.json`.
static func lacks(bank: String, poses: Array) -> PackedStringArray:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(bank.path_join(PoseBank.FILE))) \
		if FileAccess.file_exists(bank.path_join(PoseBank.FILE)) else null
	var cels: Dictionary = (got as Dictionary).get("cels", {}) if got is Dictionary else {}
	var out := PackedStringArray()
	for q: Variant in [FIRST] + poses:
		if not cels.has(String(q)) and not out.has(String(q)):
			out.append(String(q))
	return out


## The views the bank at [param bank] has cels seen from, its face seen, that no mouth sheet paints yet: what mouths it would
## paint. Reads its `bank.json` and its guides.
static func mouths_lack(bank: String) -> PackedStringArray:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(bank.path_join(PoseBank.FILE))) \
		if FileAccess.file_exists(bank.path_join(PoseBank.FILE)) else null
	var cels: Dictionary = (got as Dictionary).get("cels", {}) if got is Dictionary else {}
	var at := bank.path_join(SHEETS).path_join(LAYOUT)
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	var have := {}
	for sh: Variant in ((layout as Dictionary).get("mouths", []) if layout is Dictionary else []):
		for c: Variant in ((sh as Dictionary).get("cells", []) as Array):
			have[String((c as Dictionary).get("view", ""))] = true
	var out := PackedStringArray()
	for q: Variant in cels:
		var v := FigureBody.view_of(String(q))
		if not FACELESS.has(v) and not have.has(v) and not out.has(v):
			out.append(v)
	return out


## Why [param poses] cannot be painted, "" when they can: a pose that is no row of [member FigureBody.POSES], the stand-in having
## no way to take it, or a view that is no row of [member FigureBody.VIEWS].
static func unknown(poses: Array) -> String:
	var bad := PackedStringArray()
	var views := PackedStringArray()
	for q: Variant in poses:
		if not FigureBody.POSES.has(FigureBody.pose_of(String(q))):
			bad.append(String(q))
		elif not FigureBody.VIEWS.has(FigureBody.view_of(String(q))):
			views.append(String(q))
	if not bad.is_empty():
		return "no stand-in pose is written for %s (data/figures/poses.json has %s)" % [", ".join(bad),
			", ".join(PackedStringArray(FigureBody.POSES.keys()))]
	if not views.is_empty():
		return "no view is written for %s (data/figures/views.json has %s)" % [", ".join(views),
			", ".join(PackedStringArray(FigureBody.VIEWS.keys()))]
	return ""


## Where the bank at [param bank] keeps the bank its drawing of sha [param sha] was painted into, once another drawing is.
static func version_of(bank: String, sha: String) -> String:
	return bank.get_base_dir().path_join(VERSIONS).path_join(sha.left(VERSION_NAME))


func _bank() -> String:
	return where if not where.is_empty() else folder_of(name)


## Its making begun: "" or why not.
func start() -> String:
	if front.is_empty():
		front = DollMaker.source_of(name)
		cut = PuppetRig.folder_of(name).path_join("front").path_join("cut.png")
		var rig: Variant = JSON.parse_string(FileAccess.get_file_as_string(PuppetRig.folder_of(name).path_join("front")
			.path_join("rig.json")))
		if rig is Dictionary:
			for b: Variant in ((rig as Dictionary).get("bones", []) as Array):
				if b is Dictionary and String((b as Dictionary).get("name", "")).begins_with("eye"):
					eye_y = float(((b as Dictionary)["head"] as Array)[1])
	if not FileAccess.file_exists(front):
		return _stop("%s has no drawing to paint its poses from (%s)" % [name, front])
	var bad := unknown(Array(wanted))
	if not bad.is_empty():
		return _stop(bad)
	if not wanted.has(FIRST):
		wanted.insert(0, FIRST)
	var bank := _bank()
	var layout_path := bank.path_join(SHEETS).path_join(LAYOUT)
	var had: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path)) \
		if not again and FileAccess.file_exists(layout_path) else null
	var drawn := PackedStringArray()
	var sha := StickerLibrary.sha(front)
	if had is Dictionary:
		var was := String((had as Dictionary).get("front", ""))
		if not was.is_empty() and was != sha:
			# ...another drawing: this one's bank kept as a version, and the bank this drawing had brought back, else begun
			var why := Files.move(bank, version_of(bank, was))
			if not why.is_empty():
				return _stop("%s's poses from its last drawing could not be kept: %s" % [name, why])
			had = null
	if had == null and not again and DirAccess.dir_exists_absolute(version_of(bank, sha)):
		var why := Files.move(version_of(bank, sha), bank)
		if not why.is_empty():
			return _stop("%s's poses from this drawing could not be brought back: %s" % [name, why])
		had = JSON.parse_string(FileAccess.get_file_as_string(layout_path)) if FileAccess.file_exists(layout_path) else null
	if had is Dictionary:
		_layout = had
		for sh: Variant in ((had as Dictionary).get("sheets", []) as Array):
			for c: Variant in ((sh as Dictionary).get("cells", []) as Array):
				drawn.append(String((c as Dictionary).get("pose", "")))
	_layout["front"] = sha
	var todo := PackedStringArray()
	for q: String in wanted:
		if not drawn.has(q):
			todo.append(q)
	_new = []
	for i in range(0, todo.size(), PER_SHEET):
		_new.append(Array(todo.slice(i, i + PER_SHEET)))
	_heads = not (_layout.get("heads") is Dictionary) or ((_layout["heads"] as Dictionary).get("cells", []) as Array).is_empty()
	for k: String in _keys():
		sheets[k] = "painted" if not again and FileAccess.file_exists(painted_file(bank, k)) else ""
	if _new.is_empty() and not _heads and not guides_only:
		if sheets.values().all(func(st: String) -> bool: return st == "painted"):
			_cut()
		else:
			state = "painting"
			_paint_due()
		return ""
	if DisplayServer.get_name() == "headless":
		return _stop("its guides are drawn on the graphics card: run it with a display (xvfb-run), never headless")
	var box := _box
	var at := cut
	var eye := eye_y
	var kit := CarriedKit.sanitized(carries)
	var built := FigureFit.written(body)
	state = "building"
	_task = WorkerThreadPool.add_task(func() -> void: PoseMaker._build(box, at, eye, kit, built), false, "stand-in")
	return ""


## Whether it is still working.
func busy() -> bool:
	return error.is_empty() and state != "done"


## What it is doing, in a few words.
func activity() -> String:
	if not error.is_empty():
		return "stopped: " + error
	match state:
		"building":
			return "building its stand-in"
		"drawing":
			return "drawing its guides"
		"writing":
			return "keeping its guides"
		"cutting":
			return "cutting its poses"
		"mouthing":
			return "laying out its mouths"
	var painting := PackedStringArray()
	var looking := PackedStringArray()
	for k: Variant in sheets:
		if String(sheets[k]) == "painting":
			painting.append(String(k))
		elif String(sheets[k]) == "looking":
			looking.append(String(k))
	var doing := PackedStringArray()
	if not painting.is_empty():
		doing.append("painting sheets %s" % ", ".join(painting))
	if not looking.is_empty():
		doing.append("looking at sheets %s" % ", ".join(looking))
	return ", ".join(doing) if not doing.is_empty() else state


## What ended, landed. Call each frame.
func pump() -> void:
	if state == "mouthing" and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if not _mouth_box.has("entry"):
			_stop(String(_mouth_box.get("error", "its mouth sheet was not laid out")))
			return
		state = "painting"
		_paint(String((_mouth_box["entry"] as Dictionary)["key"]))
		return
	if state == "building" and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if not _box.has("fig"):
			_stop(String(_box.get("error", "its stand-in was not built")))
			return
		state = "drawing"
		_draw()
		return
	if state == "writing" and _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		if not String(_wrote.get("error", "")).is_empty():
			_stop(String(_wrote["error"]))
			return
		if guides_only:
			state = "done"
			return
		state = "painting"
		_paint_due()
		if sheets.values().all(func(s: String) -> bool: return s == "painted"):
			_cut()
		return
	if state != "painting":
		return
	AgentJobs.pump()
	for k: Variant in _jobs.keys():
		var id := String(_jobs[k])
		if AgentJobs.state(id) in ["queued", "running"]:
			continue
		_jobs.erase(k)
		var res := AgentJobs.result(id)
		AgentJobs.forget(id)
		if not bool(res.get("ok", false)) or not FileAccess.file_exists(painted_file(_bank(), String(k))):
			sheets[k] = "failed"
			_stop("the painter made no sheet %s: %s" % [k, String(res.get("error", "")).left(200)])
			return
		var why := _look(String(k)) if not looker.is_empty() and _briefs.has(k) else _painted(String(k))
		if not why.is_empty():
			_stop(why)
			return
	for k: Variant in _looks.keys():
		var id := String(_looks[k])
		if AgentJobs.state(id) in ["queued", "running"]:
			continue
		_looks.erase(k)
		var res := AgentJobs.result(id)
		AgentJobs.forget(id)
		var why := _looked(String(k), res)
		if not why.is_empty():
			_stop(why)
			return
	if sheets.values().all(func(s: String) -> bool: return s == "painted"):
		_cut()


# Every sheet's key: the pose sheets drawn before and those to draw now, then the heads'.
func _keys() -> PackedStringArray:
	var out := PackedStringArray()
	for i in (_layout.get("sheets", []) as Array).size() + _new.size():
		out.append(str(i))
	out.append("heads")
	return out


# The stand-in carrying [param kit], fitted to the build its drawing measures over what [param written] (its words' build) says,
# and built into [param box] (a worker's).
static func _build(box: Dictionary, cut_png: String, eye_y: float, kit: Array, written: Dictionary) -> void:
	var cut := Image.load_from_file(cut_png) if FileAccess.file_exists(cut_png) else null
	var build := written.duplicate()
	build.merge(FigureFit.measured(cut, eye_y) if cut != null else {}, true)
	var b := StandInGuide.built(kit, build)
	if not b.has("fig"):
		box["error"] = String(b.get("error", "the stand-in was not built"))
		return
	box.merge(b, true)


# The guides drawn, kept with where each figure's feet and head are, then the sheets not painted yet sent to the painter.
func _draw() -> void:
	var fig: Dictionary = _box["fig"]
	var rest: Dictionary = _box["rest"]
	var tree := Engine.get_main_loop() as SceneTree
	var vp := SubViewport.new()
	vp.size = CELL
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
	tree.root.add_child(vp)
	cam.current = true
	FigureBuild.plain(fig)
	var tall := FigureBody.tall_of(rest) / 100.0
	var dist := tall * HELD * 0.5 / tan(deg_to_rad(FOV * 0.5))
	var first: Array = FigureBody.view_camera(FigureBody.FIRST_VIEW, tall, dist)
	var eye: Vector3 = first[0]
	cam.look_at_from_position(eye, first[1], Vector3.UP)
	var m_per_px := 2.0 * dist * tan(deg_to_rad(FOV * 0.5)) / float(CELL.y)
	var tall_px := cam.unproject_position(Vector3(0, 0, 0)).y - cam.unproject_position(Vector3(0, tall, 0)).y
	var bank := _bank()
	var layout := _layout.duplicate()
	layout.merge({"who": name, "fitted": (_box["spec"] as Dictionary).get("fitted", {}), "tall_px": snappedf(tall_px, 0.1),
		"carries": (_box["spec"] as Dictionary).get("carries", []),
		"cell": [CELL.x, CELL.y], "yaw": float((FigureBody.VIEWS[FigureBody.FIRST_VIEW] as Dictionary)["yaw"])}, true)
	var all_sheets: Array = (layout.get("sheets", []) as Array).duplicate()
	var writes := {}
	for poses: Array in _new:
		var key := str(all_sheets.size())
		# ...one figure on a sheet as tall as the painter paints one (2:3), the rest a cell each side by side
		var wide := CELL.x * poses.size() if poses.size() > 1 else ONE_WIDE
		var pad := (wide - CELL.x * poses.size()) / 2
		var sheet := Image.create_empty(wide, CELL.y, false, Image.FORMAT_RGBA8)
		sheet.fill(MAGENTA)
		var cells: Array = []
		for j in poses.size():
			var cel := String(poses[j])
			var pose := FigureBody.pose_of(cel)
			var seen: Array = FigureBody.view_camera(FigureBody.view_of(cel), tall, dist)
			cam.look_at_from_position(seen[0], seen[1], Vector3.UP)
			var turns := FigureBody.pose(pose, "l", rest)
			FigureBuild.pose(fig, turns, FigureBody.hands(pose, "l"))
			var lift := FigureBody.grounded(rest, turns) / 100.0
			var f := FigureBody.frames(rest, turns)
			var things := CarriedKit.posed_points(_box["spec"], rest, f)
			# ...a figure that would not fit its cell, what it carries counted, seen from farther back, and how much smaller it is
			# drawn kept with it
			var back := 1.0
			var box := Rect2()
			for _i in 3:
				cam.look_at_from_position(seen[1] + ((seen[0] as Vector3) - (seen[1] as Vector3)) * back, seen[1], Vector3.UP)
				holder.position = Vector3(0, lift, 0)
				box = StandInGuide.projected(cam, f, holder.position, tall * GIRTH_PAD, things)
				var need := maxf(box.size.x / (float(CELL.x) * FILL), box.size.y / (float(CELL.y) * FILL))
				if need <= 1.0:
					break
				back *= need * 1.02
			var shift := Vector2(float(CELL.x) * 0.5 - box.get_center().x, 0.0)
			var room := float(CELL.y) * (1.0 - FILL) * 0.5
			if box.position.y < room or box.end.y > float(CELL.y) - room:
				shift.y = float(CELL.y) * 0.5 - box.get_center().y
			var basis := cam.global_transform.basis
			holder.position = (basis.x * shift.x - basis.y * shift.y) * m_per_px * back + Vector3(0, lift, 0)
			var seat := _seat(vp, FigureBody.row(pose), f, holder.position, tall)
			var img := await StandInGuide.shot(vp)
			if seat != null:
				seat.queue_free()
			var at := Vector2i(CELL.x * j + pad, 0)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, CELL), at)
			var g := cam.unproject_position(Vector3(holder.position.x, 0.0, holder.position.z))
			cells.append({"pose": cel, "scale": snappedf(1.0 / back, 0.0001),
				"rect": [at.x - pad, at.y, CELL.x + 2 * pad, CELL.y],
				"ground": [snappedf(g.x + at.x, 0.1),
				snappedf(g.y, 0.1)], "head": _head(cam, f, holder.position, Vector2(at)),
				"width": snappedf(box.size.x, 0.1)})
		writes[guide_file(bank, key)] = sheet
		all_sheets.append({"key": key, "guide": guide_file(bank, key), "painted": painted_file(bank, key), "cells": cells})
	layout["sheets"] = all_sheets
	if not _heads:
		vp.queue_free()
		_written(layout, writes)
		return
	# the heads: the head alone, seen from where a figure's camera sees it in the first view, closer
	cam.look_at_from_position(eye, first[1], Vector3.UP)
	FigureBuild.plain(fig, PackedStringArray(["head"]) + CarriedKit.on_head(_box["spec"]))
	FigureBuild.pose(fig, FigureBody.pose("stand", "l", rest), FigureBody.hands("stand", "l"))
	holder.position = Vector3.ZERO
	var f0 := FigureBody.frames(rest, {})
	var hj: Vector3 = (f0["head"] as Transform3D).origin / 100.0
	var ht: Vector3 = (f0["head_tip"] as Transform3D).origin / 100.0
	var mid := (hj + ht) * 0.5
	var near := HEAD_HELD * 0.5 / tan(deg_to_rad(FOV * 0.5))
	vp.size = HEAD_CELL
	cam.look_at_from_position(mid + (eye - mid).normalized() * near, mid, Vector3.UP)
	var heads := Image.create_empty(HEAD_CELL.x * HEADS, HEAD_CELL.y, false, Image.FORMAT_RGBA8)
	heads.fill(MAGENTA)
	var img := await StandInGuide.shot(vp)
	var head_cells: Array = []
	for j in HEADS:
		var at := Vector2i(HEAD_CELL.x * j, 0)
		heads.blend_rect(img, Rect2i(Vector2i.ZERO, HEAD_CELL), at)
		head_cells.append({"rect": [at.x, at.y, HEAD_CELL.x, HEAD_CELL.y], "head": _head(cam, f0, Vector3.ZERO, Vector2(at))})
	vp.queue_free()
	writes[guide_file(bank, "heads")] = heads
	layout["heads"] = {"key": "heads", "guide": guide_file(bank, "heads"), "painted": painted_file(bank, "heads"),
		"cells": head_cells}
	_written(layout, writes)


# The plain block a figure sitting in pose row [param row] sits on, in viewport [param vp] (null where it does not sit): under its
# hip joints in frames [param f] (centimeters) moved by [param moved] (meters), its top a little below them, on the ground.
func _seat(vp: SubViewport, row: Dictionary, f: Dictionary, moved: Vector3, tall: float) -> MeshInstance3D:
	if not bool(row.get("seat", false)) or not (f.has("thigh_l") and f.has("thigh_r")):
		return null
	var hips := ((f["thigh_l"] as Transform3D).origin + (f["thigh_r"] as Transform3D).origin) * 0.005 + moved
	var top := hips.y - SEAT_BELOW * tall
	if top <= 0.0:
		return null
	var box := BoxMesh.new()
	box.size = Vector3(SEAT_SIZE.x * tall, top, SEAT_SIZE.y * tall)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = SEAT_SHADE
	box.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = box
	mi.position = Vector3(hips.x, top * 0.5, hips.z)
	vp.add_child(mi)
	return mi


# The guides drawn ([param writes]: path -> Image) and [param layout] kept, on a worker.
func _written(layout: Dictionary, writes: Dictionary) -> void:
	_layout = layout
	_new = []
	var wrote := {}
	_wrote = wrote
	var at := _bank().path_join(SHEETS).path_join(LAYOUT)
	state = "writing"
	_task = WorkerThreadPool.add_task(func() -> void: PoseMaker._write(wrote, writes, at, layout), false, "pose guides")


# The guides' pictures ([param writes]: path -> Image) and their [param layout] kept at [param at] (a worker's); what fails said
# in [param box]'s `error`.
static func _write(box: Dictionary, writes: Dictionary, at: String, layout: Dictionary) -> void:
	for path: String in writes:
		var why := Files.save_image(writes[path], path)
		if not why.is_empty():
			box["error"] = why
			return
	var why := Files.write_json(at, layout)
	if not why.is_empty():
		box["error"] = why


# Where a figure's head is in the picture ([param f] its frames, moved by [param moved], its cell at [param at]): `{at, up, size}`
# - the middle of its head, the way its top is, and how long from where it turns to its top (px).
func _head(cam: Camera3D, f: Dictionary, moved: Vector3, at: Vector2) -> Dictionary:
	var hj := cam.unproject_position((f["head"] as Transform3D).origin / 100.0 + moved)
	var ht := cam.unproject_position((f["head_tip"] as Transform3D).origin / 100.0 + moved)
	var mid := (hj + ht) * 0.5 + at
	var up := (ht - hj).normalized()
	return {"at": [snappedf(mid.x, 0.1), snappedf(mid.y, 0.1)], "up": [snappedf(up.x, 0.0001), snappedf(up.y, 0.0001)],
		"size": snappedf(hj.distance_to(ht), 0.1)}


# The sheets not painted yet sent to the painter: the first alone, and once it is painted every other, each with it in hand.
func _paint_due() -> void:
	for k: String in _keys():
		if String(sheets[k]) == "" and (k == "0" or String(sheets["0"]) == "painted"):
			_paint(k)
			if state != "painting":
				return


func _paint(key: String) -> void:
	var bank := _bank()
	var dir := bank.path_join(SHEETS).path_join("paint_" + key)
	var refs := PackedStringArray([guide_file(bank, key), front])
	var prompt := ""
	if key != "0":
		refs.append(painted_file(bank, "0"))
	# ...what its guides were drawn carrying, the kit as it is where they say none
	var kit := CarriedKit.sanitized(_layout["carries"] if _layout.get("carries") is Array else carries)
	if key == "heads":
		prompt = Rules.say("cartoon/poses.heads", {"file": "image.png"})
		kit = CarriedKit.on_head_of(kit)
	elif key.begins_with("mouths"):
		var rows := PackedStringArray()
		var cols: Array = []
		for c: Variant in ((_mouth_box["entry"] as Dictionary)["cells"] as Array):
			var view := String((c as Dictionary)["view"])
			if not rows.has(view):
				rows.append(view)
		for i in MOUTH_COLUMNS.size():
			cols.append({"n": i + 1, "says": Rules.say("cartoon/poses.mouth_%s" % MOUTH_COLUMNS[i], {})})
		var named := PackedStringArray()
		for v: String in rows:
			named.append(String((FigureBody.VIEWS.get(v, {}) as Dictionary).get("label", v)).to_lower())
		prompt = Rules.say("cartoon/poses.mouths", {"file": "image.png", "rows": rows.size(),
			"views": ", ".join(named), "columns": cols})
	else:
		var n := _cells_of(key)
		prompt = Rules.say("cartoon/poses.sheet" if key == "0" else "cartoon/poses.sheet_more", {"file": "image.png",
			"count": n, "many": n > 1, "one": n == 1, "two": n == 2, "three": n >= 3})
	# ...told what the darker shapes on its guide are, but on a mouth sheet (its guide is its own head as painted)
	if not kit.is_empty() and not key.begins_with("mouths"):
		prompt += "\n\n" + Rules.say("cartoon/carried.guide", {"carried": CarriedKit.told(kit)})
	# ...told every fault its earlier paintings were sent back for
	if _sent.has(key):
		prompt += "\n\n" + Rules.say("cartoon/poses.sent_back", {"sent_back": Array(_sent[key])})
	_briefs[key] = {"prompt": prompt, "refs": refs}
	var id := AgentJobs.submit({"kind": "image", "backend": String(painter.get("agent", "")), "dir": dir, "prompt": prompt,
		"refs": refs, "target": painted_file(bank, key), "lane": "poses:%s:%s" % [name, key],
		"label": "poses %s %s" % [name, key], "model": String(painter.get("model", "")),
		"effort": String(painter.get("effort", ""))})
	if id.is_empty():
		_stop("this session cannot start agents (read-only)")
		return
	_jobs[key] = id
	sheets[key] = "painting"


# Sheet [param key] passed: what is painted with it in hand painted next, and a mouth sheet set in the guides the bank is cut
# from. "" or why not.
func _painted(key: String) -> String:
	sheets[key] = "painted"
	if key == "0":
		_paint_due()
	if _mouth_box.get("entry") is Dictionary and String((_mouth_box["entry"] as Dictionary)["key"]) == key:
		var mouths: Array = _layout.get("mouths", [])
		mouths.append(_mouth_box["entry"])
		_layout["mouths"] = mouths
		return Files.write_json(_bank().path_join(SHEETS).path_join(LAYOUT), _layout)
	return ""


# Sheet [param key], just painted, shown to [member looker] beside its painter's brief and what the painter was given. "" or why
# not.
func _look(key: String) -> String:
	var brief: Dictionary = _briefs[key]
	var refs: PackedStringArray = brief["refs"]
	var images: Array = [{"path": painted_file(_bank(), key), "label": Rules.say("cartoon/poses.look_painting"), "flip": false,
		"edge": TextGen.LOOK_EDGE}]
	for i in refs.size():
		images.append({"path": refs[i], "label": Rules.say("cartoon/poses.look_given", {"n": i + 1}), "flip": false,
			"edge": TextGen.LOOK_EDGE})
	var id := AgentJobs.submit({"kind": "text", "backend": String(looker.get("agent", "")), "tier": "best",
		"dir": _bank().path_join(SHEETS).path_join("look_%s_%d" % [key, int(_rounds.get(key, 0))]),
		"system": Rules.say("cartoon/poses.look_who"),
		"prompt": Rules.say("cartoon/poses.look",
			{"brief": String(brief["prompt"]), "given": refs.size(), "many": refs.size() > 1}),
		"images": images, "label": "poses %s look %s" % [name, key], "model": String(looker.get("model", "")),
		"effort": String(looker.get("effort", ""))})
	if id.is_empty():
		return "this session cannot start agents (read-only)"
	_looks[key] = id
	sheets[key] = "looking"
	return ""


# What the look at sheet [param key] said ([param res], its job's result): kept, or sent back - the painting kept beside the sheet
# and painted again, told every fault - until [constant REPAINTS], when it stands with what was found. "" or why not.
func _looked(key: String, res: Dictionary) -> String:
	var d: Variant = TextGen.extract_json(String(res.get("text", ""))) if bool(res.get("ok", false)) else null
	if not (d is Dictionary) or not (String((d as Dictionary).get("verdict", "")) in ["keep", "repaint"]):
		return "the look at sheet %s gave no verdict: %s" % [key, String(res.get("error", "")).left(200)]
	var faults := DataPath.strings((d as Dictionary).get("faults", []))
	if String((d as Dictionary)["verdict"]) == "keep" or faults.is_empty():
		return _painted(key)
	var rounds := int(_rounds.get(key, 0))
	if rounds >= REPAINTS:
		print("ghost: poses %s sheet %s - painted %d times; it stands with: %s" % [name, key, rounds + 1, "; ".join(faults)])
		return _painted(key)
	_rounds[key] = rounds + 1
	var sent: PackedStringArray = _sent.get(key, PackedStringArray())
	for f in faults:
		if not sent.has(f):
			sent.append(f)
	_sent[key] = sent
	print("ghost: poses %s sheet %s - sent back: %s" % [name, key, "; ".join(faults)])
	var painted := painted_file(_bank(), key)
	var kept := Files.move(painted, painted.get_basename() + "_sent_%d.png" % (rounds + 1))
	if not kept.is_empty():
		return kept
	_paint(key)
	return ""


# How many figures sheet [param key] holds.
func _cells_of(key: String) -> int:
	for sh: Variant in (_layout.get("sheets", []) as Array):
		if String((sh as Dictionary).get("key", "")) == key:
			return ((sh as Dictionary).get("cells", []) as Array).size()
	return PER_SHEET


func _cut() -> void:
	if state == "cutting":
		return
	state = "cutting"
	var dir := _bank()
	var sheets := (_layout.get("sheets", []) as Array).size() + (_layout.get("mouths", []) as Array).size() + 1
	var got := await RiggerTools.host("poses", {"dir": dir, "layout": dir.path_join(SHEETS).path_join(LAYOUT)},
		dir.path_join("job"), RiggerTools.RUN_MOST + CUT_PER_SHEET * sheets)
	if not bool(got.get("ok", false)):
		_stop("its poses were not cut: %s" % String(got.get("error", "")))
		return
	var lack := mouths_lack(dir) if not _mouthed and not guides_only else PackedStringArray()
	if lack.is_empty():
		state = "done"
		return
	# ...its mouths painted on each view's own head, then cut again
	_mouthed = true
	var key := "mouths_%d" % (_layout.get("mouths", []) as Array).size()
	var box := {}
	_mouth_box = box
	var views := lack.slice(0, MOUTH_ROWS)
	var at := painted_file(dir, key)
	var guide := guide_file(dir, key)
	state = "mouthing"
	_task = WorkerThreadPool.add_task(func() -> void: PoseMaker._lay_mouths(box, dir, views, key, at, guide), false,
		"mouth sheet")


# A mouth sheet for the bank at [param bank] laid out and kept at [param guide] (a worker's): a row for each of [param views], its
# head as cut from its first painting of [constant MOUTH_ON] repeated across [constant MOUTH_COLUMNS], on magenta. Says in
# [param box] its guides' `entry` (sheet [param key], painted at [param painted]), or its `error`.
static func _lay_mouths(box: Dictionary, bank: String, views: PackedStringArray, key: String, painted: String,
		guide: String) -> void:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(bank.path_join(PoseBank.FILE)))
	var cels: Dictionary = (got as Dictionary).get("cels", {}) if got is Dictionary else {}
	var img := Image.create(MOUTH_SHEET.x, MOUTH_SHEET.y, false, Image.FORMAT_RGBA8)
	img.fill(MAGENTA)
	var cw := MOUTH_SHEET.x / MOUTH_COLUMNS.size()
	var ch := MOUTH_SHEET.y / views.size()
	var cells: Array = []
	for r in views.size():
		var view := views[r]
		var pick := ""
		for q: String in MOUTH_ON:
			if pick.is_empty() and cels.has(FigureBody.key_of(q, view)):
				pick = FigureBody.key_of(q, view)
		for q: Variant in cels:
			if pick.is_empty() and FigureBody.view_of(String(q)) == view:
				pick = String(q)
		var c: Dictionary = cels.get(pick, {})
		var head: Dictionary = c.get("head", {})
		var cel := Image.load_from_file(bank.path_join(String(c.get("image", "")))) \
			if FileAccess.file_exists(bank.path_join(String(c.get("image", "")))) else null
		if cel == null or not (head.get("at") is Array):
			box["error"] = "its %s painting has no head to paint mouths on" % view
			return
		cel.convert(Image.FORMAT_RGBA8)
		var at := Vector2(float((head["at"] as Array)[0]), float((head["at"] as Array)[1]))
		var size := float(head.get("size", 1.0))
		# ...its head and what is round it: what is drawn there, never more than MOUTH_HOLD of its size from it
		var near := Rect2i(Vector2i(at - Vector2(size * MOUTH_HOLD.x, size * MOUTH_HOLD.y)),
			Vector2i(Vector2(size * MOUTH_HOLD.x * 2.0, size * (MOUTH_HOLD.y + MOUTH_HOLD.z)))) \
			.intersection(Rect2i(Vector2i.ZERO, cel.get_size()))
		var used := cel.get_region(near).get_used_rect()
		if used.size.x < 2 or used.size.y < 2:
			box["error"] = "its %s painting has nothing drawn round its head" % view
			return
		var from := near.position + used.position
		var crop := cel.get_region(Rect2i(from, used.size))
		var m := minf(cw * MOUTH_FILL / crop.get_width(), ch * MOUTH_FILL / crop.get_height())
		crop.resize(maxi(1, roundi(crop.get_width() * m)), maxi(1, roundi(crop.get_height() * m)), Image.INTERPOLATE_LANCZOS)
		for col in MOUTH_COLUMNS.size():
			var o := Vector2i(col * cw + (cw - crop.get_width()) / 2, r * ch + (ch - crop.get_height()) / 2)
			img.blend_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), o)
			var hat := Vector2(o) + (at - Vector2(from)) * m
			cells.append({"view": view, "shape": MOUTH_COLUMNS[col], "rect": [col * cw, r * ch, cw, ch],
				"head": {"at": [hat.x, hat.y], "size": size * m, "up": head.get("up", [0.0, -1.0])}})
	img.convert(Image.FORMAT_RGB8)
	var why := Files.save_image(img, guide)
	if not why.is_empty():
		box["error"] = why
		return
	box["entry"] = {"key": key, "painted": painted, "guide": guide, "first_view": FigureBody.FIRST_VIEW, "cells": cells}


## Its painting stopped where it stands, as a run stops: what is painted is kept, a sheet half painted is not.
func stop() -> void:
	for k: Variant in _jobs:
		AgentJobs.cancel(String(_jobs[k]))
		AgentJobs.forget(String(_jobs[k]))
		sheets[k] = ""
	_jobs.clear()
	if busy():
		_stop("stopped")


func _stop(why: String) -> String:
	error = why
	return why
