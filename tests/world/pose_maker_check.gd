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

	if _fails.is_empty():
		print("pose_maker_check: ALL OK")
		quit(0)
	else:
		print("pose_maker_check: %d FAILED" % _fails.size())
		quit(1)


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
