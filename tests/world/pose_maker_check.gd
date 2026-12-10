extends SceneTree

## pose_maker_check - a character's poses painted as they are wanted into its bank ([PoseMaker]), on made guides and sheets in a
## scratch bank, headless (so nothing is drawn: what it would draw is read before it stops for want of a graphics card):
##
## - ONLY WHAT THE BANK LACKS IS DRAWN: guides holding standing and pointing, painted, asked for pointing, shrugging and waving,
##   draw one new sheet of shrugging and waving, after the one there; the heads, drawn already, are not drawn again (control: a
##   bank with no guides draws standing first, three to a sheet, and its heads).
## - WHAT IS CUT IS WHAT IT HAS: [method PoseMaker.lacks] names the poses its `bank.json` has not cut, standing among them
##   (control: none where it has them all).
## - A POSE THE STAND-IN CANNOT TAKE IS REFUSED, naming the poses there are (control: every row of data/figures/poses.json is
##   one).
## - A POSE IN A VIEW IS ITS KEY: `walk_1@profile` is wanted as it is, an unknown view refused naming the views there are
##   (control: every row of data/figures/views.json is one).
## - A NEW DRAWING BEGINS A NEW BANK: poses asked for from another drawing set the bank aside as a version and begin afresh;
##   asked for from the first drawing again, its bank comes back whole (control: the same drawing keeps its bank where it is).
## - ITS MOUTHS ARE PAINTED ON EACH VIEW'S OWN HEAD: a bank with cels seen three-quarter, in profile and from behind lacks the
##   first two's mouths, never the back's (control: none once a mouth sheet has those views); its mouth sheet is a row each,
##   that view's head as cut repeated across [constant PoseMaker.MOUTH_COLUMNS], each copy's head inside its own place on a
##   sheet the painter's size.
## - A CLOSE HAS ITS FACES: once a close is cut three-quarter, that view lacks every expression and look, never the mouths it has,
##   and no other view lacks them (control: before, it lacked nothing); they are laid on the close's own head, larger than a
##   body's, [constant PoseMaker.FACE_GRID] to a sheet, the head as it is first on each, every copy inside its place on a sheet
##   the painter's size.
## - A CLOSE IS PAINTED ALONE: a kit's closes each on a sheet of their own, after its bodies three to a sheet (control: its
##   bodies alone, no sheet of one).
## - WHAT AN EPISODE NEEDS ([method PoseMaker.to_paint]): a character whose bank holds standing and its mouths, in an episode of
##   one wide page and one waist page, lacks its close and that view's expressions and looks, nothing else; one with no bank
##   lacks the starter and every face of its view (control: a page standing the first in `sit` lacks sitting too). A pose at a
##   waist page wants its own close where there is a row of it (control: one with none wants the close at rest); an acting beat
##   on a waist page wants its pose's close (control: on the wide, the whole figure).
## - A CLOSE FOR A GESTURE ([method PoseBank.close_of]): a pose with a close of its own painted shows it, a gesture without
##   one its close explaining, anything else its close at rest (control: a close of its own not painted is passed over).
## - EVERY SHEET IS LOOKED AT BEFORE IT IS USED ([member PoseMaker.looker]): one sent back is kept beside it, never used, and
##   painted again told every fault; one sent back [constant PoseMaker.REPAINTS] times stands (control: one kept is used as it is;
##   a look with no verdict stops the making).
## - WHAT IT CARRIES IS TOLD WITH ITS GUIDES ([member PoseMaker.carries], [CarriedKit]): a sheet's painter is told what each
##   darker shape is, on its side; the heads' painter only what is worn on the head (control: guides drawn carrying nothing tell
##   nothing).
##
##     godot --headless --path . --script tests/world/pose_maker_check.gd

var _fails: Array = []


func _initialize() -> void:
	var scratch := DirAccess.create_temp("ghost-pose-maker-check")
	var dir := scratch.get_current_dir()
	var front := dir.path_join("front.png")
	_picture(front, Color(0.6, 0.4, 0.3))
	var other := dir.path_join("other.png")
	_picture(other, Color(0.2, 0.5, 0.7))

	# ONLY WHAT THE BANK LACKS IS DRAWN
	var bank := dir.path_join("Ann").path_join(PoseMaker.DIR)
	_guides(bank, front, [["stand", "point"]], true)
	var m := _maker(bank, front, ["point", "shrug", "wave"])
	var said := m.start()
	_check("graphics card" in said, "headless, it stops before drawing: %s" % said)
	_check(m._new == [["shrug", "wave"]], "only shrugging and waving are drawn, on one sheet: %s" % str(m._new))
	_check(Array(m._keys()) == ["0", "1", "heads"] and m.sheets["0"] == "painted" and m.sheets["1"] == "",
		"after the sheet painted already (%s, %s)" % [str(m._keys()), str(m.sheets)])
	_check(not m._heads, "its heads, drawn already, are not drawn again")
	var fresh := _maker(dir.path_join("Bo").path_join(PoseMaker.DIR), front, ["point", "shrug", "wave", "hips"])
	fresh.start()
	_check(fresh._new == [["stand", "point", "shrug"], ["wave", "hips"]] and fresh._heads,
		"control: a bank with no guides draws standing first, three to a sheet, and its heads: %s" % str(fresh._new))

	# WHAT IS CUT IS WHAT IT HAS
	DirAccess.make_dir_recursive_absolute(bank)
	var w := FileAccess.open(bank.path_join(PoseBank.FILE), FileAccess.WRITE)
	w.store_string(JSON.stringify({"tall": 90, "cels": {"stand": {}, "point": {}}}))
	w.close()
	_check(Array(PoseMaker.lacks(bank, ["point", "shrug"])) == ["shrug"], "a bank that has standing and pointing lacks shrugging")
	_check(Array(PoseMaker.lacks(dir.path_join("nowhere"), ["point"])) == ["stand", "point"],
		"one with nothing cut lacks standing too")
	_check(PoseMaker.lacks(bank, ["point"]).is_empty(), "control: none where it has them all")

	# A POSE THE STAND-IN CANNOT TAKE IS REFUSED
	var bad := _maker(bank, front, ["point", "cartwheel"])
	var why := bad.start()
	_check("cartwheel" in why and "explain_both" in why, "a pose the stand-in cannot take is refused, naming those there are: %s"
		% why)
	_check(PoseMaker.unknown(FigureBody.POSES.keys()).is_empty(), "control: every row of data/figures/poses.json is one")

	# A POSE IN A VIEW IS ITS KEY
	var viewed := _maker(dir.path_join("Cy").path_join(PoseMaker.DIR), front, ["walk_1@profile", "point@low"])
	viewed.start()
	_check(viewed._new == [["stand", "walk_1@profile", "point@low"]], "a pose in a view is wanted as its key: %s"
		% str(viewed._new))
	var askew := _maker(bank, front, ["point@sideways"])
	var nowhere := askew.start()
	_check("sideways" in nowhere and "profile" in nowhere, "an unknown view is refused, naming the views there are: %s" % nowhere)
	_check(PoseMaker.unknown(FigureBody.VIEWS.keys().map(func(v: String) -> String: return "stand@" + v)).is_empty(),
		"control: every row of data/figures/views.json is one")

	# A NEW DRAWING BEGINS A NEW BANK
	var same := _maker(bank, front, ["point"])
	same.start()
	_check(FileAccess.file_exists(bank.path_join(PoseBank.FILE)), "control: the same drawing keeps its bank where it is")
	var elsewhere := _maker(bank, other, ["point"])
	elsewhere.start()
	var kept := PoseMaker.version_of(bank, StickerLibrary.sha(front))
	_check(FileAccess.file_exists(kept.path_join(PoseBank.FILE)) and not FileAccess.file_exists(bank.path_join(PoseBank.FILE))
		and elsewhere._new == [["stand", "point"]], "another drawing sets the bank aside as a version and begins afresh: %s"
			% str(
		elsewhere._new))
	var back := _maker(bank, front, ["point"])
	back.start()
	_check(FileAccess.file_exists(bank.path_join(PoseBank.FILE)) and not DirAccess.dir_exists_absolute(kept)
		and back._new.is_empty(), "the first drawing again brings its bank back whole: %s" % str(back._new))

	# ITS MOUTHS ARE PAINTED ON EACH VIEW'S OWN HEAD
	var faces := dir.path_join("Di").path_join(PoseMaker.DIR)
	DirAccess.make_dir_recursive_absolute(faces.path_join("cels"))
	DirAccess.make_dir_recursive_absolute(faces.path_join(PoseMaker.SHEETS))
	var cels := {}
	for q: String in ["stand", "walk_1@profile", "walk_1@back"]:
		var img := Image.create_empty(60, 200, false, Image.FORMAT_RGBA8)
		img.fill_rect(Rect2i(20, 10, 20, 20), Color(0.9, 0.8, 0.7))
		img.fill_rect(Rect2i(15, 30, 30, 160), Color(0.3, 0.3, 0.6))
		img.save_png(faces.path_join("cels/%s.png" % q))
		cels[q] = {"image": "cels/%s.png" % q, "ground": [30, 190], "head": {"at": [30, 20], "up": [0, -1], "size": 22}}
	var fw := FileAccess.open(faces.path_join(PoseBank.FILE), FileAccess.WRITE)
	fw.store_string(JSON.stringify({"tall": 180, "cels": cels}))
	fw.close()
	var lacking := PoseMaker.mouths_lack(faces)
	_check(Array(lacking) == ["three_quarter", "profile"], "it lacks the mouths of the views its faces are seen from: %s"
		% str(lacking))
	var box := {}
	var guide := PoseMaker.guide_file(faces, "mouths_0")
	PoseMaker._lay_mouths(box, faces, lacking, "mouths_0", PoseMaker.painted_file(faces, "mouths_0"), guide)
	var entry: Dictionary = box.get("entry", {})
	var laid := Image.load_from_file(guide) if FileAccess.file_exists(guide) else null
	var inside := not entry.is_empty()
	for c: Variant in entry.get("cells", []):
		var r: Array = (c as Dictionary)["rect"]
		var h: Array = ((c as Dictionary)["head"] as Dictionary)["at"]
		inside = inside and Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).has_point(Vector2(float(h[0]), float(h[1])))
	_check(laid != null and laid.get_size() == PoseMaker.MOUTH_SHEET
		and (entry.get("cells", []) as Array).size() == 2 * PoseMaker.MOUTH_COLUMNS.size() and inside,
		"its mouth sheet is a row a view, its head across every column, each inside its place: %s" % String(box.get("error", "")))
	var lw := FileAccess.open(faces.path_join(PoseMaker.SHEETS).path_join(PoseMaker.LAYOUT), FileAccess.WRITE)
	lw.store_string(JSON.stringify({"mouths": [entry]}))
	lw.close()
	_check(PoseMaker.mouths_lack(faces).is_empty(), "control: none lacked once a mouth sheet has those views")

	# A CLOSE HAS ITS FACES
	var bust := Image.create_empty(120, 180, false, Image.FORMAT_RGBA8)
	bust.fill_rect(Rect2i(30, 10, 60, 60), Color(0.9, 0.8, 0.7))
	bust.fill_rect(Rect2i(20, 70, 80, 110), Color(0.3, 0.3, 0.6))
	bust.save_png(faces.path_join("cels/bust.png"))
	cels["bust"] = {"image": "cels/bust.png", "ground": [60, 180], "head": {"at": [60, 40], "up": [0, -1], "size": 66},
		"frame": "waist"}
	fw = FileAccess.open(faces.path_join(PoseBank.FILE), FileAccess.WRITE)
	fw.store_string(JSON.stringify({"tall": 180, "cels": cels}))
	fw.close()
	var face_lack := PoseMaker.faces_lack(faces)
	var wants := PackedStringArray()
	for k: String in PoseBank.FACES:
		if k != "rest":
			wants.append("face_" + k)
	for k: String in PoseBank.LOOKS:
		wants.append("look_" + k)
	_check(face_lack.keys() == ["three_quarter"] and face_lack["three_quarter"] == wants,
		"a close cut three-quarter lacks its expressions and looks there, never its mouths or another view's: %s"
			% str(face_lack))
	var fbox := {}
	PoseMaker._lay_faces(fbox, faces, face_lack, 1)
	var sheets: Array = fbox.get("entries", [])
	var per := PoseMaker.FACE_GRID.x * PoseMaker.FACE_GRID.y
	var grid_ok := sheets.size() == ceili(float(wants.size()) / (per - 1))
	var shapes := PackedStringArray()
	for e: Variant in sheets:
		var cs: Array = (e as Dictionary).get("cells", [])
		var g := Image.load_from_file(String((e as Dictionary)["guide"]))
		grid_ok = grid_ok and g != null and g.get_size() == PoseMaker.FACE_SHEET and cs.size() <= per \
			and String((cs[0] as Dictionary)["shape"]) == "rest"
		for c: Variant in cs:
			var r: Array = (c as Dictionary)["rect"]
			var hd: Dictionary = (c as Dictionary)["head"]
			grid_ok = grid_ok and Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])).has_point(
				Vector2(float((hd["at"] as Array)[0]), float((hd["at"] as Array)[1])))
			if String((c as Dictionary)["shape"]) != "rest":
				shapes.append(String((c as Dictionary)["shape"]))
	_check(grid_ok and shapes == wants, "laid %d to a sheet, the head at rest first on each, every copy inside its place: %s %s"
		% [per, str(shapes), String(fbox.get("error", ""))])
	var body_head := float(((entry["cells"] as Array)[0] as Dictionary)["head"]["size"])
	var close_head := float((((sheets[0] as Dictionary)["cells"] as Array)[0] as Dictionary)["head"]["size"]) \
		if not sheets.is_empty() \
		else 0.0
	_check(close_head > body_head, "on the close's own head, larger than a body's (%.0f against %.0f)" % [close_head, body_head])

	_needs(dir)

	# A CLOSE IS PAINTED ALONE
	var kit := _maker(dir.path_join("Ed").path_join(PoseMaker.DIR), front, ["point", "shrug", "bust", "hips", "bust_talk"])
	kit.start()
	_check(kit._new == [["stand", "point", "shrug"], ["hips"], ["bust"], ["bust_talk"]],
		"its closes each on a sheet of their own, after its bodies three to a sheet: %s" % str(kit._new))
	var bodies := _maker(dir.path_join("Fy").path_join(PoseMaker.DIR), front, ["point", "shrug", "hips"])
	bodies.start()
	_check(bodies._new == [["stand", "point", "shrug"], ["hips"]], "control: its bodies alone: %s" % str(bodies._new))

	# EVERY SHEET IS LOOKED AT BEFORE IT IS USED
	var looked := dir.path_join("looked")
	_guides(looked, front, [["stand"]], true)
	var lm := _maker(looked, front, ["stand", "point"])
	lm.looker = {"agent": "claude"}
	var sheet := PoseMaker.painted_file(looked, "1")
	_picture(sheet, Color.WHITE)
	lm.sheets = {"0": "painted", "1": "looking"}
	lm._briefs["1"] = {"prompt": "Paint the sheet.", "refs": PackedStringArray([front])}
	_check(lm._looked("1", {"ok": true, "text": "{\"verdict\": \"keep\", \"faults\": []}"}).is_empty()
		and String(lm.sheets["1"]) == "painted" and FileAccess.file_exists(sheet), "control: a sheet kept is used as painted")
	lm.sheets["1"] = "looking"
	var sent := lm._looked("1", {"ok": true, "text": "{\"verdict\": \"repaint\", \"faults\": [\"the halo is cut off\"]}"})
	_check(sent.is_empty() and not FileAccess.file_exists(sheet) and FileAccess.file_exists(sheet.get_basename() + "_sent_1.png")
		and String(lm.sheets["1"]) != "painted", "a sheet sent back is kept beside it and never used")
	_check(String((lm._briefs["1"] as Dictionary)["prompt"]).contains("the halo is cut off") and lm.error.contains("read-only"),
		"and painted again, its painter told what was wrong (here, read-only, it stops at the asking): %s" % lm.error)
	lm.error = ""
	lm._rounds["1"] = PoseMaker.REPAINTS
	_picture(sheet, Color.WHITE)
	lm.sheets["1"] = "looking"
	_check(lm._looked("1", {"ok": true, "text": "{\"verdict\": \"repaint\", \"faults\": [\"still cut off\"]}"}).is_empty()
		and String(lm.sheets["1"]) == "painted" and FileAccess.file_exists(sheet),
		"one sent back %d times stands with what was found" % PoseMaker.REPAINTS)
	_check(not lm._looked("1", {"ok": false, "error": "no reply"}).is_empty(), "control: a look with no verdict stops it")

	# WHAT IT CARRIES IS TOLD WITH ITS GUIDES
	var km := _maker(looked, front, ["stand"])
	km.carries = [{"thing": "sword_hip", "side": "left"}, {"thing": "earring", "side": "right"}]
	km.start()
	km._paint("0")
	var told := String((km._briefs.get("0", {"prompt": ""}) as Dictionary)["prompt"])
	_check(told.contains("WHAT IT CARRIES") and told.contains("left hip") and told.contains("right ear"),
		"a sheet's painter is told what each darker shape is, on its side")
	km._paint("heads")
	var heads_told := String((km._briefs.get("heads", {"prompt": ""}) as Dictionary)["prompt"])
	_check(heads_told.contains("right ear") and not heads_told.contains("left hip"),
		"the heads' painter is told only what is worn on the head")
	km._layout["carries"] = []
	km._paint("0")
	_check(not String((km._briefs["0"] as Dictionary)["prompt"]).contains("WHAT IT CARRIES"),
		"control: guides drawn carrying nothing tell nothing")

	if _fails.is_empty():
		print("pose_maker_check: ALL OK")
		quit(0)
	else:
		print("pose_maker_check: %d FAILED" % _fails.size())
		quit(1)


# WHAT AN EPISODE NEEDS and A CLOSE FOR A GESTURE, in [param dir].
func _needs(dir: String) -> void:
	var bank := dir.path_join("Jo").path_join(PoseMaker.DIR)
	DirAccess.make_dir_recursive_absolute(bank.path_join(PoseMaker.SHEETS))
	var fw := FileAccess.open(bank.path_join(PoseBank.FILE), FileAccess.WRITE)
	fw.store_string(JSON.stringify({"tall": 180, "cels": {"stand": {"image": "cels/stand.png", "ground": [30, 190]}}}))
	fw.close()
	var mouths: Array = []
	for col: String in PoseMaker.face_columns(false):
		mouths.append({"view": FigureBody.FIRST_VIEW, "shape": col})
	var lw := FileAccess.open(bank.path_join(PoseMaker.SHEETS).path_join(PoseMaker.LAYOUT), FileAccess.WRITE)
	lw.store_string(JSON.stringify({"mouths": [{"cells": mouths}]}))
	lw.close()
	var angles := {"wide": {}, "waist": {"apart": true}}
	var book := {"cast": [{"name": "Jo"}, {"name": "Kit"}], "pages": [
		{"cast": [{"who": "Jo", "pose": "stand"}, {"who": "Kit", "pose": "stand"}]},
		{"angle": "waist", "cast": [{"who": "Jo", "pose": "stand"}, {"who": "Kit", "pose": "stand"}]}]}
	var closes := PackedStringArray()
	for col: String in PoseMaker.face_columns(true):
		if col != "rest" and not PoseMaker.face_columns(false).has(col):
			closes.append(col)
	var jo := PoseMaker.to_paint(book, 1, bank, angles)
	_check(Array(jo["poses"]) == ["bust"] and (jo["faces"] as Dictionary).keys() == [FigureBody.FIRST_VIEW]
		and jo["faces"][FigureBody.FIRST_VIEW] == closes,
		"a bank holding standing lacks its close and that view's faces: %s" % str(jo))
	var kit := PoseMaker.to_paint(book, 2, dir.path_join("Kit").path_join(PoseMaker.DIR), angles)
	var every := PackedStringArray()
	for col: String in PoseMaker.face_columns(true):
		if col != "rest":
			every.append(col)
	_check(Array(kit["poses"]) == ["stand", "bust"] and kit["faces"][FigureBody.FIRST_VIEW] == every,
		"one with no bank lacks the starter and every face of its view: %s" % str(kit))
	var sits := book.duplicate(true)
	sits["pages"][0]["cast"][0]["pose"] = "sit"
	_check(Array(PoseMaker.to_paint(sits, 1, bank, angles)["poses"]) == ["bust", "sit"],
		"control: standing in `sit`, sitting too")
	var points := book.duplicate(true)
	points["pages"][1]["cast"][0]["pose"] = "point"
	_check(PoseMaker.wanted_in(points, 1, angles).has("bust_point"), "a pose at a waist page wants its own close")
	points["pages"][1]["cast"][0]["pose"] = "sit"
	_check(not PoseMaker.wanted_in(points, 1, angles).has("bust_sit") and PoseMaker.close_for("sit", "") == "bust",
		"control: one with no close of its own wants the close at rest")
	var acts := book.duplicate(true)
	acts["acting"] = [{"who": "Jo", "pose": "swear", "page": 1}]
	var on_waist := PoseMaker.wanted_in(acts, 1, angles)
	acts["acting"] = [{"who": "Jo", "pose": "swear", "page": 0}]
	var on_wide := PoseMaker.wanted_in(acts, 1, angles)
	_check(on_waist.has("bust_swear") and not on_waist.has("swear"), "an acting beat on a waist page wants its pose's close")
	_check(on_wide.has("swear") and not on_wide.has("bust_swear"), "control: on the wide, the whole figure")

	# A CLOSE FOR A GESTURE
	var pb := PoseBank.new()
	pb.cels = {"stand": {}, "bust": {}, "bust_talk": {}, "bust_point": {}}
	_check(pb.close_of("point") == "bust_point", "a pose with a close of its own painted shows it")
	_check(pb.close_of("explain") == "bust_talk" and pb.close_of("hip") == "bust",
		"a gesture without one its close explaining, anything else its close at rest")
	_check(pb.close_of("crossed") == "bust", "control: a close of its own not painted is passed over")


func _maker(bank: String, front: String, wanted: Array) -> PoseMaker:
	var m := PoseMaker.new("Ann", {}, false)
	m.where = bank
	m.front = front
	m.cut = front
	m.wanted = PackedStringArray(wanted)
	return m


# Guides at [param bank] holding [param sheets] (each a list of poses), drawn from [param front], each sheet and the heads painted
# where [param painted].
func _guides(bank: String, front: String, sheets: Array, painted: bool) -> void:
	var at := bank.path_join(PoseMaker.SHEETS)
	DirAccess.make_dir_recursive_absolute(at)
	var listed: Array = []
	for i in sheets.size():
		var cells: Array = []
		for q: Variant in sheets[i]:
			cells.append({"pose": String(q)})
		listed.append({"key": str(i), "cells": cells})
		if painted:
			_picture(PoseMaker.painted_file(bank, str(i)), Color.WHITE)
	if painted:
		_picture(PoseMaker.painted_file(bank, "heads"), Color.WHITE)
	var w := FileAccess.open(at.path_join(PoseMaker.LAYOUT), FileAccess.WRITE)
	w.store_string(JSON.stringify({"front": StickerLibrary.sha(front), "sheets": listed,
		"heads": {"key": "heads", "cells": [{}, {}, {}, {}]}}))
	w.close()


func _picture(path: String, c: Color) -> void:
	var img := Image.create_empty(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(c)
	img.save_png(path)


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails.append(what)
