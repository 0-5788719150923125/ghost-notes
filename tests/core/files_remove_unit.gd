extends "res://tests/unit_case.gd"

## files_remove_unit - what is taken away goes through one guard ([method Files.unremovable]): never the root of anything, and in
## a test's launch only the test's own.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=files_remove_unit`)
##
## - The roots are refused, in the app as in a test: an empty path, `/` and a folder right under it, home, `user://` itself, the
##   repo, its `dist/` and the system's temp folder; and a folder directly in `user://` (all of one kind of thing) in the app.
## - In a test's launch an author's note is refused, which the app may take away (the control); a folder in `user://` named for a
##   test, a folder in `dist/` and one in the temp folder are a test's own, and so is a render's `override.cfg` (control: the
##   project's file beside it is not).
## - A scratch folder is taken away whole - a file, a hidden one, a folder in it, a link to a folder elsewhere taken as a link -
##   and what the link pointed at stays; taken away again, nothing there, it says "". Control: a path one level outside the
##   scratch (the temp folder holding it) is refused, and `dist/` itself, while a folder in it is not.
## - A test's launch is told off the command line; in one, the author's trash is never filled.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _init() -> void:
	print("files_remove_unit")
	var user := OS.get_user_data_dir()
	var temp := OS.get_temp_dir()
	var roots := ["", "/", "/home", OS.get_environment("HOME"), "user://", user, "res://", "res://dist", temp]
	var kept: Array = []
	for p: String in roots:
		if Files.unremovable(p, false).is_empty() or Files.unremovable(p, true).is_empty():
			kept.append(p)
	_ok(kept.is_empty(), "every root is refused, in the app and in a test (not: %s)" % str(kept))
	var kind := user.path_join("files_remove_unit")
	DirAccess.make_dir_recursive_absolute(kind)
	_ok(not Files.unremovable(kind, false).is_empty() and Files.unremovable(kind, true).is_empty(),
		"a folder directly in user:// is refused in the app, and is a test's own where it is named for one")
	var note := "user://notes/Groceries.md"
	_ok(not Files.unremovable(note, true).is_empty() and Files.unremovable(note, false).is_empty(),
		"an author's note is refused in a test's launch (control: the app may take it away)")
	_ok(Files.unremovable(Files.RENDER_OVERRIDE, true).is_empty()
		and not Files.unremovable("res://project.godot", true).is_empty(),
		"a render's override.cfg is a test's to take away, as the export does (control: the project's file beside it is not)")
	_ok(Files.unremovable("res://dist/files_remove_unit/a", true).is_empty()
		and Files.unremovable(temp.path_join("files_remove_unit/a"), true).is_empty(),
		"in dist/ and in the temp folder: a test's own")

	var scratch := DirAccess.create_temp("ghost-files-remove-unit", true).get_current_dir()
	var elsewhere := DirAccess.create_temp("ghost-files-remove-unit-target", true).get_current_dir()
	Files.write_text(elsewhere.path_join("kept.txt"), "kept")
	Files.write_text(scratch.path_join("a.txt"), "a")
	Files.write_text(scratch.path_join(".hidden"), "h")
	Files.write_text(scratch.path_join("in/deeper/b.txt"), "b")
	DirAccess.open(scratch).create_link(elsewhere, scratch.path_join("link"))
	_ok(Files.remove_tree(scratch).is_empty() and not DirAccess.dir_exists_absolute(scratch),
		"a scratch folder is taken away whole: files, a hidden one, folders in it and a link")
	_ok(FileAccess.file_exists(elsewhere.path_join("kept.txt")), "what the link pointed at stays")
	_ok(Files.remove_tree(scratch).is_empty() and Files.remove(scratch.path_join("a.txt")).is_empty(),
		"taken away again, nothing there: \"\"")
	_ok(not Files.unremovable(scratch.get_base_dir(), true).is_empty() and Files.unremovable(scratch, true).is_empty(),
		"the control: one level outside the scratch is refused")
	_ok(not Files.unremovable("res://dist", true).is_empty() and Files.unremovable("res://dist/x", true).is_empty(),
		"the control: dist/ itself is refused, a folder in it is not")

	_ok(Files.is_probe_launch(PackedStringArray(["--script", "tests/core/core_units_check.gd"]))
		and Files.is_probe_launch(PackedStringArray(["--path", ".", "res://tests/_probe_7.tscn"]))
		and not Files.is_probe_launch(PackedStringArray(["--path", "."])), "a test's launch is told off the command line")
	var trashed := elsewhere.path_join("kept.txt")
	_ok(not Files.trash(trashed).is_empty() and FileAccess.file_exists(trashed), "in a test, the author's trash is never filled")
	Files.remove_tree(elsewhere)
	Files.remove_tree(kind)
	print("files_remove_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
