extends "res://tests/unit_ok_case.gd"

## picture_facet_unit - what a note sets on a picture is one value, the `picture` facet in its store of things
## ([Illustrations.set_value], data/facets/picture.json), whichever card sets it: the Pictures card's form and a pop-up's
## entry on the Props card write it, and the request painted, the Pipeline row and the version shown all read it.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=picture_facet_unit`)
##
## - Unset, a picture is what its mark says: its words, the style of where it stands, the note's painter. Set, the words are
##   the store's, the request is painted from them and the Pipeline row is named by them (control: the mark's words are not).
## - A style set paints it in that style (control: unset, back to its place's); a style no picture has is refused.
## - The version shown is the note's choice by its file (control: unset, the library's own); a version landing is shown at
##   once, the note's choice stepping aside.
## - With no note open nothing is kept, and says why (control: the store's value is untouched).

const ROOT := "user://picture_facet_unit"


func _init() -> void:
	_run()


func _run() -> void:
	Illustrations.use_for_test({})
	var store := Things.new()
	Illustrations.use_store(store)
	var im := {"key": "barn", "prompt": "a red barn at dusk", "placement": "inline"}
	_words(store, im)
	_style(im)
	_shown(store)
	_no_note(store, im)
	Illustrations.use_store(null)
	Files.remove_tree(ProjectSettings.globalize_path(ROOT))
	print("picture_facet_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _words(store: Things, im: Dictionary) -> void:
	var unset := Illustrations.as_set(im)
	_ok(String(unset["prompt"]) == "a red barn at dusk" and not unset.has("style") and not unset.has("painter")
		and Illustrations.kind_for("barn", "inline") == Illustrations.kind_of("inline"),
		"unset, the picture is its mark's: %s" % str(unset))
	_ok(Illustrations.set_value("barn", "words", "a blue barn at noon").is_empty(), "the words are set")
	var r := PipelineRow.new("picture:barn", "Picture")
	Illustrations.fill_row(im, r)
	var req := Illustrations.request_of(im)
	_ok(store.value("barn", Illustrations.FACET, "words") == "a blue barn at noon"
		and String(Illustrations.as_set(im)["prompt"]) == "a blue barn at noon"
		and String(req["prompt"]) == "a blue barn at noon" and r.label == "a blue barn at noon",
		"one value: the store's words are the request's and the Pipeline row's (%s / %s)" % [req.get("prompt"), r.label])
	_ok(not String(req["prompt"]).contains("red"), "control: the mark's words are not painted once the note sets others")
	Illustrations.set_value("barn", "words", null)
	_ok(String(Illustrations.request_of(im)["prompt"]) == "a red barn at dusk", "unset, the mark's words again")


func _style(im: Dictionary) -> void:
	_ok(Illustrations.set_value("barn", "style", "sketch").is_empty() and Illustrations.kind_for("barn", "inline") == "sketch"
		and String(Illustrations.request_of(im).get("style", "")) == "sketch", "a style set paints it in that style")
	Illustrations.set_value("barn", "style", null)
	_ok(Illustrations.kind_for("barn", "inline") == Illustrations.kind_of("inline"), "control: unset, its place's style")
	_ok(not Illustrations.set_value("barn", "style", "no such style").is_empty()
		and Illustrations.kind_for("barn", "inline") == Illustrations.kind_of("inline"), "a style no picture has is refused")


func _shown(_store: Things) -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(4, 4, false, Image.FORMAT_RGB8)
	var files: Array = []
	for n in 3:
		var f := dir.path_join("v%d.png" % n)
		img.fill(Color(n * 0.4, 0, 0))
		img.save_png(f)
		files.append(f)
	Illustrations._put_entry("barn", {"prompt": "a red barn at dusk", "placement": "inline", "current": 1, "versions": [
		{"file": files[0], "sig": Illustrations.current_signature()},
		{"file": files[1], "sig": Illustrations.current_signature()}]})
	_ok(Illustrations.path_for("barn") == files[1], "control: no choice of the note's, the library's own is shown")
	Illustrations.select_version("barn", 0)
	_ok(Illustrations.set_of("barn", "file") == String(files[0]).get_file() and Illustrations.path_for("barn") == files[0]
		and int(Illustrations.entry("barn")["current"]) == 1,
		"a version chosen is the note's, by its file, and the library's own choice stands")
	Illustrations._keep_version("barn", {"file": files[2], "sig": Illustrations.current_signature()}, "a red barn at dusk",
		"inline")
	_ok(Illustrations.set_of("barn", "file") == null and Illustrations.path_for("barn") == files[2],
		"a version landing is shown at once, the note's choice stepping aside")


func _no_note(store: Things, im: Dictionary) -> void:
	Illustrations.set_value("barn", "words", "kept words")
	Illustrations.use_store(null)
	var why := Illustrations.set_value("barn", "words", "lost words")
	_ok(not why.is_empty() and String(Illustrations.as_set(im)["prompt"]) == "a red barn at dusk",
		"with no note open nothing is kept, and it says why: %s" % why)
	_ok(store.value("barn", Illustrations.FACET, "words") == "kept words", "control: the store's value is untouched")
	Illustrations.use_store(store)
