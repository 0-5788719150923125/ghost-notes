extends SceneTree

## files_check - what is kept on the disk written whole or not at all, read back and measured ([Files]). No renderer.
##
##   godot --headless --path . --script res://tests/data/files_check.gd
##
## - A text kept in a folder that is not there yet: the folder made, the file whole, no `.part` left beside it; kept again, the new
##   text stands whole.
## - JSON kept indented reads back as it went; its size is its bytes.
## - A folder of kept entries lists each `.json` with its `file`, sorted by name whatever the case, leaving out what is not JSON and
##   an entry its reader cannot read.
## Controls: a file that is not there measures -1 and a missing folder lists nothing; a path that cannot be written (under a file)
## says why rather than "".
##
## Writes only under the repo's dist/ (a scratch folder, removed at the end).

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("files_check")
	var root := ProjectSettings.globalize_path("res://dist/files_check")
	_clear(root)
	var deep := root.path_join("a/b/note.txt")
	_ok(Files.write_text(deep, "first").is_empty() and FileAccess.get_file_as_string(deep) == "first"
		and not FileAccess.file_exists(deep + ".part"), "a text kept in a folder not there yet is whole, with no .part beside it")
	_ok(Files.write_text(deep, "second, longer").is_empty() and FileAccess.get_file_as_string(deep) == "second, longer",
		"kept again, the new text stands whole")

	var j := root.path_join("one.json")
	var v := {"name": "Zed", "n": 3, "list": [1, 2]}
	_ok(Files.write_json(j, v).is_empty(), "JSON is kept")
	var back: Variant = JSON.parse_string(FileAccess.get_file_as_string(j))
	_ok(back is Dictionary and String(back["name"]) == "Zed" and int(back["n"]) == 3, "JSON reads back as it went")
	_ok(FileAccess.get_file_as_string(j).contains("\n\t"), "JSON is kept indented")
	_ok(Files.size_of(j) == FileAccess.get_file_as_string(j).to_utf8_buffer().size(), "its size is its bytes")

	Files.write_json(root.path_join("two.json"), {"name": "alpha"})
	Files.write_json(root.path_join("bad.json"), {"other": true})
	Files.write_text(root.path_join("skip.txt"), "not json")
	var read := func(path: String) -> Dictionary:
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		return d if d is Dictionary and (d as Dictionary).has("name") else {}
	var listed := Files.entries(root, read)
	var names: Array = listed.map(func(e: Dictionary) -> String: return String(e["name"]))
	_ok(names == ["alpha", "Zed"], "a folder lists its readable JSON entries by name, case aside (%s)" % [names])
	_ok(listed.all(func(e: Dictionary) -> bool: return String(e["file"]).begins_with(root)), "each listed entry has its file")

	# controls
	_ok(Files.size_of(root.path_join("none.json")) == -1 and Files.size_of("") == -1, "control: a missing file measures -1")
	_ok(Files.entries(root.path_join("missing"), read).is_empty(), "control: a missing folder lists nothing")
	_ok(not Files.write_text(deep.path_join("under_a_file.txt"), "x").is_empty(), "control: a path under a file says why it failed")

	_clear(root)
	print("files_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


func _clear(dir: String) -> void:
	if not DirAccess.dir_exists_absolute(dir):
		return
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_clear(dir.path_join(d))
	DirAccess.remove_absolute(dir)
