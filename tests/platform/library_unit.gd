extends "res://tests/unit_ok_case.gd"

## library_unit - one library over every kind ([Library]): a kind's entries listed, found, written, renamed and taken to the
## trash one way, and a kind named by version.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=library_unit`)
##
## - A kind of files: entries sorted by name, found in any case; written over under its name; renamed, its file and what it keeps
##   beside it moving, the old name still finding it; removed, its file and what is beside it go to the test's own trash and the
##   version moves. Controls: a name another entry has is refused; a name it once had removes nothing; an entry not kept is
##   said.
## - A kind of folders: an entry a folder, written, renamed (its folder moved) and removed whole.
## - Named by version: a value kept once it has held still (control: not yet, nothing is named), each value a version of its own
##   and the same value the same version; a reference reads back what was kept. Controls: a version not kept is said; a library
##   this session cannot write names nothing. A version named before its shelf left a field out is still found by that name.

const HOME := "user://library_unit"


func _read(path: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null
	return d if d is Dictionary and (d as Dictionary).has("name") else {}


func _init() -> void:
	print("library_unit")
	var keep_root := Library.root
	var keep_aside := KeptVersions.root_aside
	var keep_discard := Library.discard
	Files.remove_tree(HOME)
	Library.root = HOME.path_join("library")
	KeptVersions.root_aside = HOME
	var trashed: Array = []
	Library.discard = func(p: String) -> String:
		trashed.append(p)
		return Files.remove_tree(p)

	var files := Library.new("files", _read, PackedStringArray([".wav"])).known_by("was")
	var v0 := files.version
	_ok(files.write("Zither", {"name": "Zither", "n": 1}).is_empty()
		and files.write("anvil", {"name": "anvil", "n": 2}).is_empty(), "two entries written")
	Files.write_text(files.path_of("Zither").get_basename() + ".wav", "RIFF")
	_ok(files.names() == ["anvil", "Zither"] and int(files.find("zither").get("n", 0)) == 1 and files.version > v0,
		"listed by name, found in any case, and the version moved: %s" % str(files.names()))
	files.write("zither", {"name": "Zither", "n": 3})
	_ok(files.entries().size() == 2 and int(files.find("Zither")["n"]) == 3, "written again under its name, it is written over")
	_ok(not files.rename("Zither", "anvil", {"name": "anvil"}).is_empty(), "the control: a name another entry has is refused")
	var err := files.rename("Zither", "Harp", {"name": "Harp", "n": 3})
	_ok(err.is_empty() and FileAccess.file_exists(files.path_of("Harp").get_basename() + ".wav")
		and not FileAccess.file_exists(files.path_of("Zither")) and String(files.find("Zither").get("name", "")) == "Harp",
		"renamed, its file and what is beside it move, and its old name still finds it (%s)" % err)
	_ok(not files.remove("Zither").is_empty() and not files.find("Harp").is_empty(),
		"the control: a name it once had removes nothing")
	_ok(files.remove("Harp").is_empty() and files.find("Harp").is_empty() and trashed.size() == 2
		and not FileAccess.file_exists(files.path_of("Harp").get_basename() + ".wav"),
		"removed, its file and what is beside it go to the test's trash: %s" % str(trashed))
	_ok(not files.remove("Harp").is_empty(), "the control: an entry not kept is said")

	var folders := Library.new("folders", func(at: String) -> Dictionary: return _read(at.path_join("it.json")),
		PackedStringArray(), "it.json")
	folders.write("Lamp", {"name": "Lamp"})
	var was := folders.where(folders.find("lamp"))
	_ok(folders.rename("Lamp", "Lantern", {"name": "Lantern"}).is_empty() and not DirAccess.dir_exists_absolute(was)
		and DirAccess.dir_exists_absolute(folders.path_of("Lantern")) and folders.names() == ["Lantern"],
		"a folder kind: renamed, its folder moves")
	_ok(folders.remove("Lantern").is_empty() and folders.entries().is_empty(), "and removed whole")

	var kind := Library.versioned("profiles")
	var kept := KeptVersions.new("value", "")
	Library.hold_ms = 60000
	var early := kind.refer("Mine", {"a": 1}, kept)
	Library.hold_ms = 0
	var one := kind.refer("Mine", {"a": 1}, kept)
	var two := kind.refer("Mine", {"a": 2}, kept)
	_ok(early.is_empty() and Library.is_ref(one) and Library.is_ref(two) and one != two
		and kind.refer("Mine", {"a": 1}, kept) == one and kind.names() == ["Mine"],
		"a value named once it holds still (the control: not yet, nothing), a version each, the same value the same one")
	var why: Array = []
	# read back from its file, where a number is a float
	_ok(kind.referred(one, kept) == {"a": 1.0} and kind.referred(two, kept) == {"a": 2.0}
		and kind.referred({"kept": "Mine", "v": "0000000000000000"}, kept, why).is_empty() and why.size() == 1,
		"a reference reads back what was kept (the control: a version not kept is said: %s)" % str(why))
	# ...and once what the shelf leaves out of a version grows (a field moved to each note's own), by the hash it was named by
	var wide := kind.refer("Wide", {"a": 1, "own": "x"}, kept)
	var narrower := KeptVersions.new("value", "", func(v: Dictionary) -> Dictionary:
		var o := v.duplicate()
		o.erase("own")
		return o)
	_ok(kind.referred(wide, narrower) == {"a": 1.0} and KeptVersions.hash_of({"a": 1}) != String(wide["v"]),
		"a version named before its shelf left a field out is found by the name it was given, read as the shelf reads it now")
	Library.root = Library.ROOT
	_ok(kind.refer("Mine", {"a": 3}, kept).is_empty(), "the control: a library this session cannot write names nothing")
	Library.hold_ms = Library.HOLD_MS
	Library.root = keep_root
	KeptVersions.root_aside = keep_aside
	Library.discard = keep_discard
	Files.remove_tree(HOME)
	print("library_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
