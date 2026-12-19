extends "res://tests/unit_ok_case.gd"

## CodeStamp (src/platform/code_stamp.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=code_stamp_unit`)
##
## - what a city is built by is in its stamp: the scripts, what the core and the geometry name in turn, a shader's includes, the
##   rows of data/ (control: what stands beside it is not, and it is no whole tree).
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
