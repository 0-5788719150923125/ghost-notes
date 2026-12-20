extends "res://tests/unit_ok_case.gd"

## CodeStamp (src/platform/code_stamp.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=code_stamp_unit`)
##
## - what a city is built by is in its stamp: the scripts, what the core and the geometry name in turn, a shader's includes, the
##   rows of data/ (control: what stands beside it is not, and it is no whole tree).
## - each kind of a city's stages is stamped by what makes it: how copies are drawn is in what draws them alone, how props are
##   built in all but the land (control: how rows are placed is in every one).
## - a script this process has loaded is what it runs whatever is saved over it, and is watched no more; a row of data/ and a
##   script not loaded still are (control: all of them were, before any was loaded).
## - a byte changed in one file is another stamp; a file changed since a moment is known from one that is not.

const ROOT := "user://code_stamp_unit"


func _init() -> void:
	var files := CodeStamp.files_of(CityStages.FROM, CityStages.MAKERS, CityStages.BESIDE)
	for f: String in ["res://src/world/city_stages.gd", "res://src/world/distributed_part.gd", "res://src/world/distribution.gd",
			"res://src/world/props.gd", "res://src/geometry/landform.gd", "res://src/geometry/street_growth.gd",
			"res://src/geometry/crown.gd", "res://src/core/terms.gd", "res://src/render/made_of.gd",
				"res://shaders/land.gdshader",
			"res://data/tiers/land.json"]:
		_ok(files.has(f), "%s is in a city's stamp" % f)
	_ok(not files.has("res://src/app/main.gd") and files.size() < 400, "control: the app is not (%d files)" % files.size())
	_kinds()
	_held(files)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var path := ROOT.path_join("a.gd")
	var list := PackedStringArray([path, "res://src/core/terms.gd"])
	FileAccess.open(path, FileAccess.WRITE).store_string("var a := 1")
	var was := CodeStamp.digest_of(list)
	_ok(CodeStamp.digest_of(list) == was, "the same files are the same stamp")
	FileAccess.open(path, FileAccess.WRITE).store_string("var a := 2")
	_ok(CodeStamp.digest_of(list) != was, "control: one byte changed is another")
	var now := Time.get_unix_time_from_system()
	_ok(CodeStamp.changed_since(list, now - 60.0), "a file changed since is known")
	_ok(not CodeStamp.changed_since(list, now + 60.0), "control: one changed before is not")
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)


func _held(files: PackedStringArray) -> void:
	var loose := CodeStamp.loose_of(files)
	_ok(not loose.has("res://src/world/city_stages.gd"), "a script that is loaded is not watched")
	_ok(loose.has("res://data/tiers/land.json"), "a row of data/ is")
	_ok(CodeStamp.loose_of(PackedStringArray(["res://src/app/phone_shell.gd"])).size() == 1,
		"CONTROL: so is a script nothing loaded")


func _kinds() -> void:
	var held := func(path: String) -> Array:
		return CityStages.CALLS_NONE.keys().filter(func(kind: String) -> bool:
			return CodeStamp.files_of(CityStages.FROM, CityStages.makers_of(kind), CityStages.beside_of(kind)).has(path))
	_ok(held.call("res://src/world/tiered_props.gd") == ["drawn"], "how copies are drawn is in what draws them alone")
	_ok(held.call("res://src/world/living_figures.gd") == ["drawn"], "...and so are the figures that act")
	var props: Array = held.call("res://src/world/props.gd")
	_ok(props.has("member") and props.has("drawn") and not props.has("land") and not props.has("crags"),
		"how a prop is built is in it and not in the land (%s)" % [props])
	_ok((held.call("res://src/geometry/landform.gd") as Array).has("land"), "the land's own is in the land")
	_ok((held.call("res://src/world/distribution.gd") as Array).size() == CityStages.CALLS_NONE.size(),
		"CONTROL: how rows are placed is in every one")
	var known := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		known[String(c["class"])] = true
	var strange: Array = (CityStages.DRAW + CityStages.UNDER + CityStages.BUILD).filter(func(c: String) -> bool: return not known.has(c))
	_ok(strange.is_empty(), "every class left out is one there is (%s)" % [strange])
