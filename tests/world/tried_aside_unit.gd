extends "res://tests/unit_ok_case.gd"

## tried_aside_unit - files tried before they are kept, as far as a run with no renderer goes ([TriedAside]): what it writes and
## copies, and what a plain format's parts answer it. What is stood and photographed is tests/world/table_thread_check.gd's.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=tried_aside_unit`)
##
## - A file is written as it is handed, one handed as null is taken away, and what is shared is copied beside it and goes when it
##   goes.
## - The fixture's format answers where each thing is and what it stands on (control: one a generator stands leaves it to its
##   format).

const ROOT := "user://tried_aside_unit"


func _init() -> void:
	var of: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/formats/shelf_tried.json"))
	var from := ProjectSettings.globalize_path(ROOT.path_join("from"))
	var dir := ProjectSettings.globalize_path(ROOT.path_join("tried"))
	DirAccess.make_dir_recursive_absolute(from)
	Files.write_text(from.path_join("beside.txt"), "one")
	var t := TriedAside.new(of["format"], func(_dir: String) -> Dictionary: return {}, dir, {"from": from, "files": ["beside.txt", "none.txt"]})
	var texts := {}
	_ok(t.write((of["files"] as Dictionary).merged({"gone.json": [1]}), texts).is_empty() and texts.keys()
		== ["shelf.json", "gone.json"], "both are written")
	_ok(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("shelf.json"))) == of["files"]["shelf.json"],
		"as they were handed")
	_ok(FileAccess.get_file_as_string(dir.path_join("beside.txt")) == "one"
		and not FileAccess.file_exists(dir.path_join("none.txt")), "what is shared beside them")
	Files.remove(from.path_join("beside.txt"))
	_ok(t.write({"gone.json": null}).is_empty() and not FileAccess.file_exists(dir.path_join("gone.json"))
		and not FileAccess.file_exists(dir.path_join("beside.txt"))
		and FileAccess.file_exists(dir.path_join("shelf.json")), "one handed as null goes, as does what is shared no more")
	Files.remove_tree(ROOT)

	var vp := SubViewport.new()
	vp.own_world_3d = true
	var f := Format.assemble(of["format"] as Dictionary)
	f.aside = true
	f.mount(vp)
	f.parts_do(&"build_aside")
	var set := f.part_by("set") as SetPart
	var boxes: Array = set.boxes_aside()
	_ok(boxes.map(func(b: Dictionary) -> String: return b["name"]) == ["tin", "mug"] and (boxes[0]["box"] as AABB).get_center().x > 0.1, "what stands in it: %s" % [boxes])
	var ground: Dictionary = set.ground_aside()
	_ok(absf(float(ground["y"]) - 0.75) < 0.01 and (ground["bounds"] as AABB).size.x > 0.4, "and on what: %s" % [ground])
	_ok((Format.make("table").part_by("set") as SetPart).boxes_aside() == null,
		"control: a generated set's format answers for it")
	f.release()
	vp.free()
	print("tried_aside_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)
