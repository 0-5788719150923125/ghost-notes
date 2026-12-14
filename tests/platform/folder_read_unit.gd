extends "res://tests/unit_ok_case.gd"

## folder_read_unit - the files of a folder as they were read ([FolderRead]), in a folder of the test's own: what one says,
## whether it is still as it was read, and who is told when it changes.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=folder_read_unit`)
##
## Controls: a file read and left alone is not stale; a file of the folder left is told of no more.

var _told: Array[String] = []


func _init() -> void:
	print("folder_read_unit")
	var root := OS.get_cache_dir().path_join("ghost_folder_read_%d" % OS.get_process_id())
	var one := root.path_join("one")
	var two := root.path_join("two")
	for d: String in [one, two]:
		DirAccess.make_dir_recursive_absolute(d)
	var r := FolderRead.new()
	r.dir = one
	_ok(r.stale(["recipe.json"]), "a file nobody read is stale, there or not")
	_ok(r.json("recipe.json") == null and r.map("recipe.json").is_empty() and not r.stale(["recipe.json"]),
		"one that is not there says nothing, and is as it was read while it is not")
	_put(one, "recipe.json", "{\"eggs\": 3}")
	_ok(r.stale(["recipe.json"]), "it came: stale")
	_ok(r.map("recipe.json") == {"eggs": 3.0} and not r.stale(["recipe.json"]), "read, it is what it says and stale no more")
	_put(one, "recipe.json", "{\"eggs\": 12}")
	_ok(r.stale(["recipe.json"]), "written again within the second, it is told by its size")
	r.took("recipe.json")
	_put(one, "recipe.json", "{\"eggs\": 24}")
	_ok(r.stale(["recipe.json"]), "...or, as long as it was, by what is in it")
	_put(one, "recipe.json", "[1, 2")
	_ok(r.json("recipe.json") == null and r.map("recipe.json").is_empty(), "one that does not parse says nothing")
	_ok(r.took("photo.png") == one.path_join("photo.png") and not r.stale(["photo.png"]),
		"a file read by its owner is taken as it is")
	r.forget()
	_ok(r.stale(["photo.png"]), "forgotten, every file is stale")
	var watched := FileWatch.count()
	r.watch(one, ["recipe.json", "photo.png"], self, _heard)
	r.watch(two, ["recipe.json"], self, _heard)
	_ok(FileWatch.count() == watched + 1 and r.dir == two, "another folder watched lets go of the last")
	_put(one, "recipe.json", "{}")
	FileWatch.look()
	_ok(_told.is_empty(), "control: a file of the folder left is told of no more")
	_put(two, "recipe.json", "{\"milk\": true}")
	FileWatch.look()
	_ok(_told == [two.path_join("recipe.json")], "one of this folder's is told once (%s)" % str(_told))
	r.watch("", ["recipe.json"], self, _heard)
	_ok(FileWatch.count() == watched, "no folder, nothing watched")
	Files.remove_tree(root)
	print("folder_read_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)


func _heard(path: String) -> void:
	_told.append(path)


func _put(dir: String, name: String, text: String) -> void:
	var f := FileAccess.open(dir.path_join(name), FileAccess.WRITE)
	f.store_string(text)
	f.close()
