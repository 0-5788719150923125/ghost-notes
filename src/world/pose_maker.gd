extends RefCounted
class_name PoseMaker

## PoseMaker - a character's key poses painted as they are wanted and kept in its bank ([PoseBank]) for every later show
## (next/animation_study.md), as a TV cartoon holds a drawing until the next: a plain stand-in, a construction figure
## (data/figures/mannequin.json), fitted to its build ([FigureFit]) takes each pose wanted ([member wanted], rows of
## data/figures/poses.json, [FigureBody]) that its guides do not hold yet, and is drawn as guides, up to [constant PER_SHEET] to a
## sheet, each from its view (a pose's key names it after an `@`, [method FigureBody.key_of]; data/figures/views.json), standing
## on the lowest of its knees and feet ([method FigureBody.grounded]), with a plain block under one that sits. The painter paints
## the character over them (rules/cartoon/poses.md): its first sheet ever alone, then every later sheet and its head four times
## over a guide of the stand-in's head - its mouth shut, open, wide, its eyes shut - each with the first sheet in hand, so all are
## in one sheet's colors; the puppet host cuts every sheet (rig.py `poses`) into the bank. The guides (`sheets/guides.json`) grow
## a sheet at a time, so the bank grows only by what a show asks of it; a sheet painted is kept unless it is made [member again],
## which paints the poses wanted anew.
##
## A bank is painted from one drawing of its character ([member front], its sha kept with the guides): poses asked for from
## another drawing begin another bank, the last one kept beside it as a version (`poses_versions/` and the first letters of its
## drawing's sha) and brought back whenever that drawing is painted from again.
##
## ITS KIT IS WHAT IT PAINTS ([method kit_of], data/figures/kit.json): every drawing a show may stand it in, painted the first
## time it is asked for and kept for every show after, so a show never paints its cast again. A CLOSE ([method
## FigureBody.frame_of] `waist`) is drawn alone on a tall sheet ([constant BUST_CELL]) from its head to its hips, as near as fills
## it, and painted that size: drawn where its body stands, its head lands where the body's is.
##
## ITS MOUTHS ARE PAINTED ON ITS OWN HEAD ([constant PoseBank.MOUTHS]): once its poses are cut, every view its cels are seen from
## lacks what no face sheet has yet ([method faces_lack]): its mouths, and where a close is painted in that view its expressions
## and looks too ([constant PoseBank.FACES], [constant PoseBank.LOOKS]). A view with no close gets a row of a mouth sheet - its
## head as cut, repeated across [constant MOUTH_COLUMNS], each copy painted with one mouth or its eyes shut
## (rules/cartoon/poses.md `mouths`); a view with one gets sheets of its own ([constant FACE_GRID]), its close's head large and
## repeated, the first copy as it is and each other painted with one mouth, expression or look (rules/cartoon/poses.md `faces`).
## Then the bank is cut again with them (rig.py `poses`), each view's stickers laid on its cels.
##
## EVERY SHEET IS LOOKED AT BEFORE IT IS USED: where it has a [member looker], each sheet painted goes to that writer beside its
## painter's brief word for word and what the painter was given (rules/cartoon/poses.md `look`), at
## [constant TextGen.LOOK_EDGE]; one sent back is kept beside the sheet (`sheet_K_sent_N.png`) and painted again told every
## fault, at most [constant REPAINTS] times, and nothing is painted with it in hand or cut from it until it passes.
##
## The guides are drawn on the graphics card, in a viewport of its own in the tree (never headless); the stand-in is built and
## the guides are written on a worker. Start it with [method start] and call [method pump] each frame until [method busy] is
## false; [member error] says why it stopped, or is "".

const DIR := "poses"
const SHEETS := "sheets"
const LAYOUT := "guides.json"
## What a character's kit is: every drawing a show may stand it in ([method kit_of]).
## What data/figures/kit.json holds ([Data]): each drawing a pose in a view.
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text"}, "blurb": {"type": "text"},
	"bodies": {"type": "list", "of": DRAWING, "blurb": "Its whole figure."},
	"busts": {"type": "list", "of": DRAWING, "blurb": "Its head to its hips, painted at the size a close shows them."},
	"asked_most": {"type": "count", "max": 8,
		"blurb": "The most new drawings one character may gain in one episode beyond what its pages stand it in."}}}
## A drawing of a kit: a pose of data/figures/poses.json seen from a view of data/figures/views.json (the first where it names
## none).
const DRAWING := {"type": "record", "fields": {"pose": {"type": "key", "required": true}, "view": {"type": "key"}}}
static var KIT: Dictionary = Data.read("kit", "", SCHEMA)
## The pose every character's bank holds, whatever is wanted: how it stands.
const FIRST := "stand"
## The drawings a page that travels walks its people through, in order ([CutoutBook]).
const WALK := ["walk_1", "walk_2", "walk_3", "walk_4"]
## The close of a pose with no close of its own, and the mark a pose's close is named with (`bust_point`).
const CLOSE := "bust"
const CLOSE_OF := "bust_"
const PER_SHEET := 3
## A figure's picture on a sheet, a close's (alone on its sheet, the painter's tall size), and a head's (px).
const CELL := Vector2i(512, 1024)
const BUST_CELL := Vector2i(1024, 1536)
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
## The poses whose painting a view's mouths are painted on, the first the bank has (else any of that view): its close at rest
## first, the largest head it has.
const MOUTH_ON := ["bust", "stand", "easy", "clasp", "hip", "crossed", "belt", "behind"]
## A face sheet of one view with a close: copies across and down (the first its head as it is), and its size (px).
const FACE_GRID := Vector2i(4, 2)
const FACE_SHEET := Vector2i(1536, 1024)
## How far below its hip joints a close reaches, a share of the figure's height.
const BUST_BELOW := 0.05

var name := ""
var painter := {}
## Who looks at each sheet as it is painted (`{agent, model, effort}`, a writer); none, and a sheet is cut as it is painted.
var looker := {}
var again := false
## The poses to have (rows of [member FigureBody.POSES], each in a view after an `@`): its kit ([method kit_of]) where none are
## named. [constant FIRST] is always among them.
var wanted: PackedStringArray = PackedStringArray()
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
## The moment each pose an acting beat asked for is wanted at ({pose: one line of what is happening}): its painter is told it.
var moments := {}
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
var _mouthed := false             # its faces have been seen to once this time
var _mouth_box := {}              # what the worker that lays out its face sheets said: {entries, error}
var _briefs := {}                 # sheet -> what its painter was told and given this time: {prompt, refs}
var _looks := {}                  # sheet -> the job id of the look at it
var _sent := {}                   # sheet -> every fault it was sent back for, each once
var _rounds := {}                 # sheet -> how many times it was sent back


func _init(who: String, paints: Dictionary, anew := false) -> void:
	name = who
	painter = paints
	again = anew
	wanted = kit_of(who)


## What every character is painted with before its first episode (data/figures/kit.json): its starter's bodies, then its closes -
## [constant FIRST] first. Nobody's ("") is the same.
static func kit_of(_who := "") -> PackedStringArray:
	var out := PackedStringArray([FIRST])
	var drawn := (KIT.get("bodies", []) as Array).map(_key_of) + (KIT.get("busts", []) as Array).map(_key_of)
	for q: Variant in drawn:
		if not String(q).is_empty() and not out.has(String(q)):
			out.append(String(q))
	return out


## The most new drawings one character may gain in one episode beyond what its pages stand it in (kit.json `asked_most`).
static func asked_most() -> int:
	return int(KIT.get("asked_most", 1))


## Every pose a show may name for a whole figure: the rows of data/figures/poses.json that are not closes.
static func vocabulary() -> PackedStringArray:
	var out := PackedStringArray()
	for k: String in FigureBody.POSES:
		if FigureBody.frame_of(k).is_empty():
			out.append(k)
	return out


## The poses the bank at [param bank] holds a whole figure in, from any view, each once: what a show names of it for free.
static func held(bank: String) -> PackedStringArray:
	var out := PackedStringArray()
	for q: String in _cels(bank):
		var pose := FigureBody.pose_of(q)
		if FigureBody.frame_of(q).is_empty() and not out.has(pose):
			out.append(pose)
	return out


## The close of pose [param pose] seen from [param view] ([method FigureBody.key_of]): its own (`bust_<pose>`) where
## data/figures/poses.json has one, else [constant CLOSE].
static func close_for(pose: String, view: String) -> String:
	var own := CLOSE_OF + FigureBody.pose_of(pose)
	return FigureBody.key_of(own if FigureBody.POSES.has(own) else CLOSE, view)


## The view a page of angle row [param row] shows someone from: the angle's own where it brings one, else what the page says
## ([param said]) where it is a view, else the first.
static func view_on(row: Dictionary, said: Variant) -> String:
	var brought := String(row.get("view", ""))
	if not brought.is_empty():
		return brought
	var k := String(said).strip_edges().to_lower() if said is String else ""
	return k if FigureBody.VIEWS.has(k) else FigureBody.FIRST_VIEW


## What character [param k] (1 first) of sticker book [param book] needs drawn this episode, each once, in this order: the
## starter ([method kit_of]); what its pages stand it in, in the view each shows it from (a page that travels, its walk); the
## close of the pose of each page whose angle stands its cast apart ([method close_for]); then what its acting beats ask -
## a pose, or its close on a page that stands them apart (a beat's `page`, its page's index, where the book found it).
## [param angles] are the book's angle rows ([member CutoutWords.ANGLES]): `travel`, `apart`, `view`.
static func wanted_in(book: Dictionary, k: int, angles: Dictionary) -> PackedStringArray:
	var out := kit_of()
	var cast: Array = book.get("cast", []) if book.get("cast") is Array else []
	if k < 1 or k > cast.size():
		return out
	var nm := String((cast[k - 1] as Dictionary).get("name", "")).to_lower()
	var pages: Array = book.get("pages", []) if book.get("pages") is Array else []
	var closes := PackedStringArray()
	for pg: Variant in pages:
		var row := _angle_row(angles, (pg as Dictionary).get("angle"))
		for d: Dictionary in (pg as Dictionary).get("cast", []) if (pg as Dictionary).get("cast") is Array else []:
			if d.has("thing") or String(d.get("who", "")).to_lower() != nm:
				continue
			var view := view_on(row, d.get("view"))
			var q := String(d.get("pose", FIRST))
			for w: Variant in (WALK if bool(row.get("travel", false)) else [q]):
				_add(out, FigureBody.key_of(String(w), view))
			if bool(row.get("apart", false)):
				_add(closes, close_for(q, view))
	for q: String in closes:
		_add(out, q)
	for b: Variant in book.get("acting", []) if book.get("acting") is Array else []:
		var beat: Dictionary = b if b is Dictionary else {}
		var pose := String(beat.get("pose", "")).strip_edges().to_lower()
		if String(beat.get("who", "")).to_lower() != nm or not FigureBody.POSES.has(pose):
			continue
		var at := int(beat.get("page", -1))
		var row := _angle_row(angles, (pages[at] as Dictionary).get("angle")) if at >= 0 and at < pages.size() else {}
		_add(out, close_for(pose, view_on(row, null)) if bool(row.get("apart", false)) else FigureBody.key_of(pose,
			view_on(row, null)))
	return out


## What painting character [param k] of [param book] for this episode would ask of the bank at [param bank]: `{poses, faces}`,
## the drawings of [method wanted_in] it lacks and, with those painted, each view's faces it would lack ([method faces_lack]).
static func to_paint(book: Dictionary, k: int, bank: String, angles: Dictionary) -> Dictionary:
	var poses := lacks(bank, Array(wanted_in(book, k, angles)))
	return {"poses": poses, "faces": faces_lack(bank, poses)}


## The drawings of [param wanted] (keys) that are new this episode beyond its pages' own - asked for by the host's pictures and
## the acting - that the bank at [param bank] lacks, counted against [method asked_most]: those whose pose is not among
## [param paged] (what the pages stood it in before anyone asked) and not held.
static func asked(bank: String, wanted: PackedStringArray, paged: PackedStringArray) -> PackedStringArray:
	var have := held(bank)
	var out := PackedStringArray()
	for q: String in wanted:
		var pose := FigureBody.pose_of(q)
		if FigureBody.frame_of(q).is_empty() and not have.has(pose) and not paged.has(pose) and not out.has(pose):
			out.append(pose)
	return out


static func _add(list: PackedStringArray, key: String) -> void:
	if not key.is_empty() and not list.has(key):
		list.append(key)


static func _angle_row(angles: Dictionary, said: Variant) -> Dictionary:
	var k := String(said).strip_edges().to_lower() if said is String else ""
	return angles.get(k if angles.has(k) else "wide", {})


# The cels of the bank at [param bank] (`bank.json`), {} where it has none.
static func _cels(bank: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(bank.path_join(PoseBank.FILE))) \
		if FileAccess.file_exists(bank.path_join(PoseBank.FILE)) else null
	return (got as Dictionary).get("cels", {}) if got is Dictionary else {}


## The poses character [param who] is shown in without a painting, as a show names them: its starter's bodies and every whole
## figure its bank holds ([method held]), each once, closes left out (the camera's, never a page's). Nobody's ("") is the
## starter's.
static func kit_poses(who: String) -> PackedStringArray:
	var out := PackedStringArray()
	for q: String in kit_of(who):
		var pose := FigureBody.pose_of(q)
		if FigureBody.frame_of(q).is_empty() and not out.has(pose):
			out.append(pose)
	if not who.is_empty():
		for pose: String in held(PoseBank.folder_of(who)):
			if not out.has(pose):
				out.append(pose)
	return out


## Why none of [param cast] (a page's, `{who, pose}` each) may be shown as it is asked: a pose nobody can be drawn in, or a
## drawing one has not got, past the [method asked_most] its pages in [param events] have asked for already - `{refused, ...}`,
## the reply it is; {} where each may.
static func unshown(cast: Variant, events: Array) -> Dictionary:
	for c: Variant in cast if cast is Array else []:
		if not c is Dictionary or (c as Dictionary).has("thing") or not (c as Dictionary).has("pose"):
			continue
		var who := DataPath.text((c as Dictionary).get("who"))
		var said := DataPath.text((c as Dictionary)["pose"])
		var key := CutoutWords.key_of(said)
		if key.is_empty() or not vocabulary().has(key):
			return {"refused": "no_pose", "pose": said, "poses": ", ".join(vocabulary())}
		var kit := kit_poses(who)
		var new := PackedStringArray()
		for e: Dictionary in events:
			for m: Variant in e.get("cast", []) if String(e.get("kind", "")) == "picture" and e.get("cast") is Array else []:
				var pose := String((m as Dictionary).get("pose", ""))
				if String((m as Dictionary).get("who", "")).to_lower() == who.to_lower() and not pose.is_empty() \
					and not kit.has(pose) and not new.has(pose):
					new.append(pose)
		if not kit.has(key) and not new.has(key) and new.size() >= asked_most():
			return {"refused": "no_new_pose", "name": who, "pose": key, "poses": ", ".join(kit), "asked": ", ".join(new),
				"most": asked_most()}
	return {}


## The digest of the drawing the bank at [param bank] was painted from ([method StickerLibrary.sha]); "" for a bank with none.
static func drawn_from(bank: String) -> String:
	var at := bank.path_join(SHEETS).path_join(LAYOUT)
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	return String((got as Dictionary).get("front", "")) if got is Dictionary else ""


## The key drawing [param d] of the kit is painted under ([method FigureBody.key_of]).
static func _key_of(d: Dictionary) -> String:
	return FigureBody.key_of(String(d["pose"]), String(d.get("view", "")))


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
	var cels := _cels(bank)
	var out := PackedStringArray()
	for q: Variant in [FIRST] + poses:
		if not cels.has(String(q)) and not out.has(String(q)):
			out.append(String(q))
	return out


## The views the bank at [param bank] has cels seen from, its face seen, that lack some of their faces: what face sheets it would
## paint ([method faces_lack]'s views). Reads its `bank.json` and its guides.
static func mouths_lack(bank: String) -> PackedStringArray:
	return PackedStringArray(faces_lack(bank).keys())


## What each view the bank at [param bank] has cels seen from, its face seen, lacks of its faces: {view: [column]} - the columns
## of [method face_columns] no face sheet has painted in that view yet; with [param also] (keys) painted too, where given. Reads
## its `bank.json` and its guides.
static func faces_lack(bank: String, also := PackedStringArray()) -> Dictionary:
	var cels := _cels(bank)
	for q: String in also:
		cels[q] = {}
	var at := bank.path_join(SHEETS).path_join(LAYOUT)
	var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(at)) if FileAccess.file_exists(at) else null
	var have := {}
	for sh: Variant in ((layout as Dictionary).get("mouths", []) if layout is Dictionary else []):
		for c: Variant in ((sh as Dictionary).get("cells", []) as Array):
			have["%s|%s" % [String((c as Dictionary).get("view", "")), String((c as Dictionary).get("shape", ""))]] = true
	var out := {}
	for q: Variant in cels:
		var v := FigureBody.view_of(String(q))
		if FACELESS.has(v) or out.has(v):
			continue
		var lack := PackedStringArray()
		for col: String in face_columns(cels.has(FigureBody.key_of("bust", v))):
			if col != "rest" and not have.has("%s|%s" % [v, col]):
				lack.append(col)
		if not lack.is_empty():
			out[v] = lack
	return out


## The columns a view's faces are painted in, `rest` first: its mouths and its eyes shut ([constant MOUTH_COLUMNS]), and where a
## close is painted in it ([param close]) its expressions and looks (`face_<key>`, `look_<key>`).
static func face_columns(close: bool) -> PackedStringArray:
	var out := PackedStringArray(MOUTH_COLUMNS)
	if close:
		for k: String in PoseBank.FACES:
			if k != "rest":
				out.append("face_" + k)
		for k: String in PoseBank.LOOKS:
			out.append("look_" + k)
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
	var bodies := PackedStringArray()
	for q: String in todo:
		if FigureBody.frame_of(q).is_empty():
			bodies.append(q)
	for i in range(0, bodies.size(), PER_SHEET):
		_new.append(Array(bodies.slice(i, i + PER_SHEET)))
	# ...each close alone on its sheet, the painter's tall one
	for q: String in todo:
		if not FigureBody.frame_of(q).is_empty():
			_new.append([q])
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
			return "laying out its faces"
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
		if not (_mouth_box.get("entries") is Array) or (_mouth_box["entries"] as Array).is_empty():
			_stop(String(_mouth_box.get("error", "its face sheets were not laid out")))
			return
		state = "painting"
		for e: Variant in (_mouth_box["entries"] as Array):
			_paint(String((e as Dictionary)["key"]))
			if state != "painting":
				return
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
		# ...a close alone on a sheet of its own size; one figure on a sheet as tall as the painter paints one (2:3), the rest a
		# cell each side by side
		var frame := FigureBody.frame_of(String(poses[0]))
		var cell := BUST_CELL if not frame.is_empty() else CELL
		vp.size = cell
		var px_m := 2.0 * dist * tan(deg_to_rad(FOV * 0.5)) / float(cell.y)
		var wide := cell.x * poses.size() if poses.size() > 1 or not frame.is_empty() else ONE_WIDE
		var pad := (wide - cell.x * poses.size()) / 2
		var sheet := Image.create_empty(wide, cell.y, false, Image.FORMAT_RGBA8)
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
			# drawn kept with it; a close seen from as near as its head to its hips fills its cell
			var back := 1.0
			var box := Rect2()
			for _i in 4:
				cam.look_at_from_position(seen[1] + ((seen[0] as Vector3) - (seen[1] as Vector3)) * back, seen[1], Vector3.UP)
				holder.position = Vector3(0, lift, 0)
				box = StandInGuide.projected(cam, f, holder.position, tall * GIRTH_PAD, things)
				if not frame.is_empty():
					box = _to_hips(cam, box, f, holder.position, tall)
				var need := maxf(box.size.x / (float(cell.x) * FILL), box.size.y / (float(cell.y) * FILL))
				if (frame.is_empty() and need <= 1.0) or (not frame.is_empty() and absf(need - 1.0) < 0.02):
					break
				back *= need * (1.02 if frame.is_empty() else 1.0)
			var shift := Vector2(float(cell.x) * 0.5 - box.get_center().x, 0.0)
			var room := float(cell.y) * (1.0 - FILL) * 0.5
			if not frame.is_empty():
				# ...its head at the top of its cell, its hips at the bottom edge
				shift.y = room - box.position.y
			elif box.position.y < room or box.end.y > float(cell.y) - room:
				shift.y = float(cell.y) * 0.5 - box.get_center().y
			var basis := cam.global_transform.basis
			holder.position = (basis.x * shift.x - basis.y * shift.y) * px_m * back + Vector3(0, lift, 0)
			var seat := _seat(vp, FigureBody.row(pose), f, holder.position, tall)
			var img := await StandInGuide.shot(vp)
			if seat != null:
				seat.queue_free()
			var at := Vector2i(cell.x * j + pad, 0)
			sheet.blend_rect(img, Rect2i(Vector2i.ZERO, cell), at)
			var g := cam.unproject_position(Vector3(holder.position.x, 0.0, holder.position.z))
			# ...how much smaller than a standing figure in a body's cell at the first distance it is drawn: a close, larger
			cells.append({"pose": cel, "scale": snappedf(float(cell.y) / float(CELL.y) / back, 0.0001),
				"rect": [at.x - pad, at.y, cell.x + 2 * pad, cell.y],
				"ground": [snappedf(g.x + at.x, 0.1),
				snappedf(g.y, 0.1)], "head": _head(cam, f, holder.position, Vector2(at)),
				"width": snappedf(box.size.x, 0.1)})
		vp.size = CELL
		writes[guide_file(bank, key)] = sheet
		var entry := {"key": key, "guide": guide_file(bank, key), "painted": painted_file(bank, key), "cells": cells}
		if not frame.is_empty():
			entry["frame"] = frame
		all_sheets.append(entry)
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


# Box [param box] (a figure's, projected by [param cam]) cut off below its hips: from its top to [constant BUST_BELOW] of its
# height [param tall] below its hip joints in frames [param f] (centimeters), moved by [param moved] (meters).
func _to_hips(cam: Camera3D, box: Rect2, f: Dictionary, moved: Vector3, tall: float) -> Rect2:
	if not (f.has("thigh_l") and f.has("thigh_r")):
		return box
	var hips := ((f["thigh_l"] as Transform3D).origin + (f["thigh_r"] as Transform3D).origin) * 0.005 + moved
	var low := cam.unproject_position(hips - Vector3(0.0, BUST_BELOW * tall, 0.0)).y
	return Rect2(box.position, Vector2(box.size.x, clampf(low - box.position.y, 1.0, box.size.y)))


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
		var entry := _face_entry(key)
		var rows := PackedStringArray()
		var cols: Array = []
		for c: Variant in (entry.get("cells", []) as Array):
			var view := String((c as Dictionary)["view"])
			if not rows.has(view):
				rows.append(view)
		var named := PackedStringArray()
		for v: String in rows:
			named.append(String((FigureBody.VIEWS.get(v, {}) as Dictionary).get("label", v)).to_lower())
		if entry.has("grid"):
			# ...a view's own sheet: every copy told what it is painted with, across and down
			for c: Variant in (entry["cells"] as Array):
				cols.append({"n": cols.size() + 1,
					"says": Rules.say("cartoon/poses." + column_rule(String((c as Dictionary)["shape"])), {})})
			var grid: Array = entry["grid"]
			prompt = Rules.say("cartoon/poses.faces", {"file": "image.png", "across": int(grid[0]), "down": int(grid[1]),
				"count": cols.size(), "view": ", ".join(named), "columns": cols})
		else:
			for i in MOUTH_COLUMNS.size():
				cols.append({"n": i + 1, "says": Rules.say("cartoon/poses." + column_rule(MOUTH_COLUMNS[i]), {})})
			prompt = Rules.say("cartoon/poses.mouths", {"file": "image.png", "rows": rows.size(),
				"views": ", ".join(named), "columns": cols})
	else:
		var n := _cells_of(key)
		prompt = Rules.say("cartoon/poses.sheet" if key == "0" else "cartoon/poses.sheet_more", {"file": "image.png",
			"count": n, "many": n > 1, "one": n == 1, "two": n == 2, "three": n >= 3, "close": _closes(key)})
		# ...a drawing asked for after the bank began: handed its nearest drawing there, and told the moment it is for
		var near := _nearest(key)
		if not near.is_empty():
			refs.append(near)
			prompt += "\n\n" + Rules.say("cartoon/poses.nearest", {"n": refs.size(), "close": _closes(key)})
		var moment := PackedStringArray()
		for q: String in _sheet_poses(key):
			var said := String(moments.get(FigureBody.pose_of(q).trim_prefix(CLOSE_OF), ""))
			if not said.is_empty():
				moment.append(said)
		if not moment.is_empty():
			prompt += "\n\n" + Rules.say("cartoon/poses.moment", {"moment": " ".join(moment)})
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


# Sheet [param key] passed: what is painted with it in hand painted next, and a face sheet set in the guides the bank is cut
# from. "" or why not.
func _painted(key: String) -> String:
	sheets[key] = "painted"
	if key == "0":
		_paint_due()
	var entry := _face_entry(key)
	if not entry.is_empty():
		var mouths: Array = _layout.get("mouths", [])
		mouths.append(entry)
		_layout["mouths"] = mouths
		return Files.write_json(_bank().path_join(SHEETS).path_join(LAYOUT), _layout)
	return ""


# The face sheet keyed [param key] as it was laid out this time, {} for none.
func _face_entry(key: String) -> Dictionary:
	for e: Variant in (_mouth_box.get("entries", []) as Array):
		if String((e as Dictionary).get("key", "")) == key:
			return e
	return {}


## The rule of rules/cartoon/poses.md that tells a face sheet's painter what column [param col] is painted with: an expression's
## or a look's by its own name, a mouth's (or the eyes shut) as `mouth_<col>`.
static func column_rule(col: String) -> String:
	return col if col.begins_with("face_") or col.begins_with("look_") else "mouth_" + col


# Whether sheet [param key] is a close's, drawn from its head to its hips.
# The poses sheet [param key] holds, as its guides laid them.
func _sheet_poses(key: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sh: Variant in (_layout.get("sheets", []) as Array):
		if String((sh as Dictionary).get("key", "")) == key:
			for c: Variant in ((sh as Dictionary).get("cells", []) as Array):
				out.append(String((c as Dictionary).get("pose", "")))
	return out


# The cel the bank already held, before this making, nearest what sheet [param key] draws: for a close the bank's close at rest
# in its view, else its standing in that view, else its standing; "" for a sheet of a bank that held nothing, or its first.
func _nearest(key: String) -> String:
	var poses := _sheet_poses(key)
	if key == "0" or poses.is_empty():
		return ""
	var view := FigureBody.view_of(poses[0])
	var cels := _cels(_bank())
	var tries := [FigureBody.key_of(CLOSE, view)] if _closes(key) else []
	tries.append_array([FigureBody.key_of(FIRST, view), FIRST])
	for q: String in tries:
		if cels.has(q) and not poses.has(q):
			var file := _bank().path_join(String((cels[q] as Dictionary).get("image", "")))
			if FileAccess.file_exists(file):
				return file
	return ""


func _closes(key: String) -> bool:
	for sh: Variant in (_layout.get("sheets", []) as Array):
		if String((sh as Dictionary).get("key", "")) == key:
			return not String((sh as Dictionary).get("frame", "")).is_empty()
	return false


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
	var lack := faces_lack(dir) if not _mouthed and not guides_only else {}
	if lack.is_empty():
		state = "done"
		return
	# ...its faces painted on each view's own head, then cut again
	_mouthed = true
	var box := {}
	_mouth_box = box
	var first := (_layout.get("mouths", []) as Array).size()
	state = "mouthing"
	_task = WorkerThreadPool.add_task(func() -> void: PoseMaker._lay_faces(box, dir, lack, first), false, "face sheets")


# The face sheets the bank at [param bank] lacks ([param lack], [method faces_lack]) laid out and kept (a worker's), keyed on from
# `mouths_<first>`: for each view with a close sheets of its own ([method _lay_view]), and a mouth sheet of a row for each view
# with none, up to [constant MOUTH_ROWS] to a sheet ([method _lay_mouths]). Says in [param box] their guides' `entries`, or its
# `error`.
static func _lay_faces(box: Dictionary, bank: String, lack: Dictionary, first: int) -> void:
	var entries: Array = []
	var small := PackedStringArray()
	for v: Variant in lack:
		var cols: PackedStringArray = lack[v]
		if not Array(cols).any(func(c: String) -> bool: return not MOUTH_COLUMNS.has(c)):
			small.append(String(v))
			continue
		var per := FACE_GRID.x * FACE_GRID.y - 1
		for i in range(0, cols.size(), per):
			var key := "mouths_%d" % (first + entries.size())
			var one := {}
			_lay_view(one, bank, String(v), PackedStringArray(["rest"]) + cols.slice(i, i + per), key,
				painted_file(bank, key), guide_file(bank, key))
			if not one.has("entry"):
				box["error"] = String(one.get("error", "its %s face sheet was not laid out" % v))
				return
			entries.append(one["entry"])
	for i in range(0, small.size(), MOUTH_ROWS):
		var key := "mouths_%d" % (first + entries.size())
		var one := {}
		_lay_mouths(one, bank, small.slice(i, i + MOUTH_ROWS), key, painted_file(bank, key), guide_file(bank, key))
		if not one.has("entry"):
			box["error"] = String(one.get("error", "its mouth sheet was not laid out"))
			return
		entries.append(one["entry"])
	box["entries"] = entries


# The painting of the bank whose head view [param view]'s faces are painted on: `[image, head at, head size, head up]` - its first
# of [constant MOUTH_ON] in that view (else any of it), [] where it has none with a head.
static func _face_source(bank: String, cels: Dictionary, view: String) -> Array:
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
		return []
	cel.convert(Image.FORMAT_RGBA8)
	return [cel, Vector2(float((head["at"] as Array)[0]), float((head["at"] as Array)[1])), float(head.get("size", 1.0)),
		head.get("up", [0.0, -1.0])]


# Its head and what is round it on [param cel] (its head's middle at [param at], [param size] across): what is drawn there, never
# more than [constant MOUTH_HOLD] of its size from it - `[crop, its corner on the painting]`, or [] where nothing is drawn there.
static func _head_crop(cel: Image, at: Vector2, size: float) -> Array:
	var near := Rect2i(Vector2i(at - Vector2(size * MOUTH_HOLD.x, size * MOUTH_HOLD.y)),
		Vector2i(Vector2(size * MOUTH_HOLD.x * 2.0, size * (MOUTH_HOLD.y + MOUTH_HOLD.z)))) \
		.intersection(Rect2i(Vector2i.ZERO, cel.get_size()))
	var used := cel.get_region(near).get_used_rect()
	if used.size.x < 2 or used.size.y < 2:
		return []
	var from := near.position + used.position
	return [cel.get_region(Rect2i(from, used.size)), from]


# A face sheet of view [param view] alone for the bank at [param bank] laid out and kept at [param guide] (a worker's): its head
# as cut from its first painting of [constant MOUTH_ON] (its close, the largest) repeated [constant FACE_GRID] across and down,
# one copy for each of [param cols] in turn (`rest` first), on magenta, as large as its place holds. Says in [param box] its
# guides' `entry` (sheet [param key], painted at [param painted]), or its `error`.
static func _lay_view(box: Dictionary, bank: String, view: String, cols: PackedStringArray, key: String, painted: String,
		guide: String) -> void:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(bank.path_join(PoseBank.FILE)))
	var cels: Dictionary = (got as Dictionary).get("cels", {}) if got is Dictionary else {}
	var src := _face_source(bank, cels, view)
	if src.is_empty():
		box["error"] = "its %s painting has no head to paint faces on" % view
		return
	var at: Vector2 = src[1]
	var size := float(src[2])
	var cropped := _head_crop(src[0] as Image, at, size)
	if cropped.is_empty():
		box["error"] = "its %s painting has nothing drawn round its head" % view
		return
	var img := Image.create(FACE_SHEET.x, FACE_SHEET.y, false, Image.FORMAT_RGBA8)
	img.fill(MAGENTA)
	var cw := FACE_SHEET.x / FACE_GRID.x
	var ch := FACE_SHEET.y / FACE_GRID.y
	var crop: Image = cropped[0]
	var from: Vector2i = cropped[1]
	var m := minf(cw * MOUTH_FILL / crop.get_width(), ch * MOUTH_FILL / crop.get_height())
	crop.resize(maxi(1, roundi(crop.get_width() * m)), maxi(1, roundi(crop.get_height() * m)), Image.INTERPOLATE_LANCZOS)
	var cells: Array = []
	for i in cols.size():
		var col := i % FACE_GRID.x
		var row := i / FACE_GRID.x
		var o := Vector2i(col * cw + (cw - crop.get_width()) / 2, row * ch + (ch - crop.get_height()) / 2)
		img.blend_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), o)
		var hat := Vector2(o) + (at - Vector2(from)) * m
		cells.append({"view": view, "shape": cols[i], "rect": [col * cw, row * ch, cw, ch],
			"head": {"at": [hat.x, hat.y], "size": size * m, "up": src[3]}})
	img.convert(Image.FORMAT_RGB8)
	var why := Files.save_image(img, guide)
	if not why.is_empty():
		box["error"] = why
		return
	box["entry"] = {"key": key, "painted": painted, "guide": guide, "first_view": FigureBody.FIRST_VIEW, "cells": cells,
		"grid": [FACE_GRID.x, FACE_GRID.y]}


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
		var src := _face_source(bank, cels, view)
		if src.is_empty():
			box["error"] = "its %s painting has no head to paint mouths on" % view
			return
		var at: Vector2 = src[1]
		var size := float(src[2])
		var cropped := _head_crop(src[0] as Image, at, size)
		if cropped.is_empty():
			box["error"] = "its %s painting has nothing drawn round its head" % view
			return
		var crop: Image = cropped[0]
		var from: Vector2i = cropped[1]
		var m := minf(cw * MOUTH_FILL / crop.get_width(), ch * MOUTH_FILL / crop.get_height())
		crop.resize(maxi(1, roundi(crop.get_width() * m)), maxi(1, roundi(crop.get_height() * m)), Image.INTERPOLATE_LANCZOS)
		for col in MOUTH_COLUMNS.size():
			var o := Vector2i(col * cw + (cw - crop.get_width()) / 2, r * ch + (ch - crop.get_height()) / 2)
			img.blend_rect(crop, Rect2i(Vector2i.ZERO, crop.get_size()), o)
			var hat := Vector2(o) + (at - Vector2(from)) * m
			cells.append({"view": view, "shape": MOUTH_COLUMNS[col], "rect": [col * cw, r * ch, cw, ch],
				"head": {"at": [hat.x, hat.y], "size": size * m, "up": src[3]}})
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


## Each character of [param game]'s cast and the poses it can be shown in: `{name: [pose]}` - what its bank holds and its pages
## already asked ([method kit_poses]); with [param beats], also the new poses they name, in order, while it has asked for fewer
## new drawings this episode than [method asked_most].
static func kits_for(game: Dictionary, beats := []) -> Dictionary:
	var out := {}
	var pages: Array = game.get("pages", []) if game.get("pages") is Array else []
	for c: Variant in game.get("cast", []):
		var name := String((c as Dictionary).get("name", "")) if c is Dictionary else ""
		if name.is_empty():
			continue
		var kit := kit_poses(name)
		var asked := 0
		for pg: Variant in pages:
			for m: Variant in (pg as Dictionary).get("cast", []) if (pg as Dictionary).get("cast") is Array else []:
				var pose := String((m as Dictionary).get("pose", ""))
				if String((m as Dictionary).get("who", "")).to_lower() == name.to_lower() and not pose.is_empty() \
						and not kit.has(pose):
					kit.append(pose)
					asked += 1
		for b: Variant in beats:
			var pose := String((b as Dictionary).get("pose", "")).strip_edges().to_lower() if b is Dictionary else ""
			if String((b as Dictionary).get("who", "") if b is Dictionary else "").to_lower() == name.to_lower() \
					and vocabulary().has(pose) and not kit.has(pose) and asked < asked_most():
				kit.append(pose)
				asked += 1
		out[name] = kit
	return out


# --- a session acted: as its writer is told it, and as it lands ----------------------------------------------

## What the writer who acts [param game]'s cast on the words of [param script] is told (rules/table/acting.md), its slots; [param
## sent_back], what was wrong with the beats written before.
static func acting_told(script: String, game: Dictionary, sent_back: String) -> Dictionary:
	var kits := kits_for(game)
	var cast := PackedStringArray()
	for n: Variant in kits:
		cast.append("%s: %s" % [String(n), ", ".join(PackedStringArray(kits[n]))])
	return {"script": script.strip_edges(),
		"cast": "\n".join(cast), "poses": _rows_told(Array(vocabulary()), FigureBody.POSES),
		"most": asked_most(),
		"faces": _rows_told(PoseBank.FACES.keys(), PoseBank.FACES), "looks": _rows_told(PoseBank.LOOKS.keys(), PoseBank.LOOKS),
		"ahead": Acting.AHEAD, "sent_back": sent_back.strip_edges()}


static func _rows_told(keys: Array, rows: Dictionary) -> String:
	var out := PackedStringArray()
	for k: Variant in keys:
		var row: Dictionary = rows.get(k, {})
		out.append("%s: %s - %s" % [String(k), String(row.get("label", k)), String(row.get("blurb", ""))])
	return "\n".join(out)


## The beats [param reply] gives, held to the words of [param script] and the drawings there are: `{beats}` - those that cannot be
## acted left out on the [param last] try, and before it sent back (`{error, again}`).
static func acted(reply: String, script: String, game: Dictionary, last: bool) -> Dictionary:
	var got: Variant = TextGen.extract_json(reply)
	if not (got is Dictionary) or not ((got as Dictionary).get("beats") is Array):
		return {"error": "the reply held no object with its beats"}
	var beats: Array = (got as Dictionary)["beats"]
	var found := Acting.resolved(beats, Acting.script_words(script), kits_for(game, beats))
	var wrong: PackedStringArray = found["errors"]
	if not wrong.is_empty() and not last:
		return {"error": "%d of its beats cannot be acted: %s" % [wrong.size(), "; ".join(wrong)], "again": "\n".join(wrong)}
	for why: String in wrong:
		push_warning("ghost: table acting - left out: %s" % why)
	var kept: Array = []
	for i in beats.size():
		if not Array(wrong).any(func(w: String) -> bool: return w.begins_with("beat %d:" % (i + 1))):
			kept.append(beats[i])
	return {"beats": kept}


# --- a character's poses, as an episode has them made ------------------------------------------------

## What character [param k] (1 up) of session [param game] needs drawn ([method wanted_in]).
static func wanted_of(game: Dictionary, k: int) -> Array:
	return Array(wanted_in(game, k, CutoutWords.ANGLES))


## The step's file where the bank of [param name] has all [param wanted] already, painted from model [param front] with its faces
## on every view's head: which bank and which poses. null where it lacks any of it, `{"error": why}` where one is no pose.
static func standing(name: String, wanted: Array, front: String) -> Variant:
	var bad := unknown(wanted)
	if not bad.is_empty():
		return {"error": "%s's poses: %s" % [name, bad]}
	var bank := PoseBank.folder_of(name)
	return {"bank": bank, "poses": wanted} if drawn_from(bank) == StickerLibrary.sha(front) and lacks(bank, wanted).is_empty() \
		and faces_lack(bank).is_empty() else null


## The making of what the bank lacks, begun: [param wanted] of [param name], painted by [param painter_is] ({agent, model,
## effort}) over its stand-in from model [param front] as painted ([param cut_file], cut), each sheet looked at by [param
## looker_is] before it is cut; carrying and built as was [param read] of it, each pose an [param acting] beat asks for told that
## beat's moment. `{"error": why}` where it cannot begin. Never painted anew: the bank is every episode's, and a pose another one
## stands in is kept.
static func begun(name: String, wanted: Array, front: String, cut_file: String, read: Variant, acting: Variant,
	painter_is: Dictionary, looker_is: Dictionary) -> Variant:
	var m := PoseMaker.new(name, painter_is, false)
	m.wanted = PackedStringArray(wanted)
	m.where = PoseBank.folder_of(name)
	m.looker = looker_is
	m.front = front
	m.cut = cut_file
	m.carries = CarriedKit.sanitized(DataPath.record(read).get("carries", []))
	m.body = FigureFit.written(DataPath.record(read).get("build")) if read is Dictionary else {}
	for b: Variant in acting if acting is Array else []:
		var beat := DataPath.record(b)
		var moment := String(beat.get("moment", "")).strip_edges()
		if String(beat.get("who", "")).to_lower() == name.to_lower() and beat.has("pose") and not moment.is_empty():
			m.moments[String(beat["pose"]).strip_edges().to_lower()] = moment
	var err := m.start()
	return {"error": "%s's poses: %s" % [name, err]} if not err.is_empty() else m


## The steps (row [param row]) of each of the cast of [param game] whose bank lacks what the session now needs of it, to be made
## `again`.
static func lacking(row: String, game: Dictionary) -> Dictionary:
	var cast: Array = game.get("cast", [])
	return {"again": range(1, cast.size() + 1).filter(func(k: int) -> bool:
		return not lacks(PoseBank.folder_of(String((cast[k - 1] as Dictionary).get("name", ""))),
			wanted_of(game, k)).is_empty()).map(
			func(k: int) -> String: return StepPlan.filled(row, k))}
