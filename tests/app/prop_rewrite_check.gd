extends "res://tests/check_case.gd"

## prop_rewrite_check - a prop file written once as a folder of its versions ([PropRewrite], [ThingLibrary], [KeptVersions]), on
## the library's own root, never the author's.
##
##   godot --headless --path . --script res://tests/app/prop_rewrite_check.gd
##
## - A prop refined, its file holding its versions, is a folder whose `versions.json` every kind's keeper reads: each version's
##   prop under `prop` without its name, its own name and line beside, the one used `used`.
## - Read again it is the prop it was: its name, line, former names, the version used and its thing, every version's hash, note,
##   maker, time, name and line; its former name still finds it, and the file it was is moved aside.
## - A prop never refined is one version, itself; a draft stays a draft.
## - A file that holds no prop is left and said (control: nothing is made of it), and so is one whose folder is there already; a
##   prop that would read otherwise is said (control: one changed is told apart).

const ROOT := "user://prop_rewrite_check"


func _initialize() -> void:
	Library.root = ROOT
	Files.remove_tree(ROOT)
	var dir := ThingLibrary.dir()
	var cup := {"name": "tin cup", "parts": [{"shape": "cylinder", "size": [8, 10, 8], "material": "tin"}]}
	var tall := {"name": "tin cup", "parts": [{"shape": "cylinder", "size": [8, 14, 8], "material": "tin"}]}
	var mats := {"tin": {"color": "#a0a0a8", "metal": 0.9}}
	Files.write_json(dir.path_join("pewter-mug.json"), {"name": "pewter mug", "line": "the host's mug", "aka": ["tin cup"],
		"thing": cup, "materials": mats, "hash": "0000000000000000", "at": 0, "versions": [
			{"thing": cup, "materials": mats, "note": "", "by": "", "made": 0},
			{"thing": tall, "materials": mats, "note": "taller, as a mug is", "by": "claude opus", "made": 1700000000,
				"name": "tall mug", "line": "a mug a hand fits round"}]})
	Files.write_json(dir.path_join("bare-block.json"), {"name": "bare block", "draft": true,
		"thing": {"parts": [{"shape": "box", "size": [5, 5, 5], "material": "oak"}]}, "materials": {"oak": {"color": "#806040"}}})
	Files.write_json(dir.path_join("no-prop.json"), {"name": "nothing", "parts": []})
	var was := PropRewrite.as_read(JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("pewter-mug.json"))))

	var said := PropRewrite.rewrite(dir.path_join("pewter-mug.json"))
	_ok(said.begins_with("rewritten"), "a prop refined is rewritten (%s)" % said)
	var folder := dir.path_join("pewter-mug")
	var vs := KeptVersions.versions(folder)
	_ok(vs.size() == 2 and KeptVersions.used(folder) == 0, "...a folder of its versions every kind's keeper reads (%d, %d)"
		% [vs.size(), KeptVersions.used(folder)])
	var v1: Dictionary = vs[1] if vs.size() == 2 else {}
	var p1: Dictionary = v1.get(ThingLibrary.PROP, {})
	_ok(p1.get("thing") is Dictionary and not (p1["thing"] as Dictionary).has("name") and p1.get("materials") is Dictionary
		and String(v1.get("name", "")) == "tall mug" and String(v1.get("note", "")) == "taller, as a mug is"
		and int(v1.get("at", 0)) == 1700000000, "...each version's prop under `prop` without its name, its own name beside (%s)"
		% str(v1.keys()))
	var now := ThingLibrary.read("pewter mug")
	_ok(PropRewrite._unlike(was, now).is_empty(), "read again it is the prop it was (%s)" % PropRewrite._unlike(was, now))
	_ok(String(now.get("hash", "")) == ThingLibrary.hash_of(cup, mats) and int(now.get("at", -1)) == 0
		and String(((now.get("versions", []) as Array)[1] as Dictionary)["hash"]) == ThingLibrary.hash_of(tall, mats),
		"...the version used plays, and each version's hash is what it is")
	_ok(String(ThingLibrary.read("tin cup").get("name", "")) == "pewter mug", "its former name still finds it")
	_ok(not FileAccess.file_exists(dir.path_join("pewter-mug.json"))
		and FileAccess.file_exists(ProjectSettings.globalize_path(ROOT).path_join("rewritten/things/pewter-mug.json")),
		"the file it was is moved aside")

	said = PropRewrite.rewrite(dir.path_join("bare-block.json"))
	var block := ThingLibrary.read("bare block")
	_ok(said.begins_with("rewritten") and (block.get("versions", []) as Array).size() == 1 and bool(block.get("draft", false))
		and not ThingLibrary.names().has("bare block"), "a prop never refined is one version, itself, and a draft stays one (%s)"
		% said)

	said = PropRewrite.rewrite(dir.path_join("no-prop.json"))
	_ok(said.begins_with("!") and FileAccess.file_exists(dir.path_join("no-prop.json"))
		and not DirAccess.dir_exists_absolute(dir.path_join("no-prop")), "CONTROL: a file that holds no prop is left (%s)" % said)
	Files.write_json(dir.path_join("pewter-mug.json"), {"name": "pewter mug", "thing": cup, "materials": mats})
	said = PropRewrite.rewrite(dir.path_join("pewter-mug.json"))
	_ok(said.begins_with("!") and FileAccess.file_exists(dir.path_join("pewter-mug.json")),
		"one whose folder is there already is left (%s)" % said)
	var off := now.duplicate(true)
	((off["versions"] as Array)[1] as Dictionary)["note"] = "shorter"
	_ok(not PropRewrite._unlike(was, off).is_empty(), "CONTROL: a prop that would read otherwise is told apart")

	Files.remove_tree(ROOT)
	Library.root = Library.ROOT
	print("prop_rewrite_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)
