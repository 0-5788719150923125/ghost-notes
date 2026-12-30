extends "res://tests/unit_ok_case.gd"

## CodeStamp (src/platform/code_stamp.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=code_stamp_unit`)
##
## - what a city is built by is in its stamp: the scripts, what the core and the geometry name in turn, a shader's includes, the
##   rows of data/ (control: what stands beside it is not, and it is no whole tree).
## - each kind of a city's stages is stamped by what its making comes to ([CodeReach]): how an episode keeps its own and the show
##   as it plays are in none, how copies are drawn in what draws them (control: how a stage is kept is in every one).
## - comments and how lines are broken are no part of a script's (control: an indent, a number, an order are).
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
	_said()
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
	_in_doubt()
	_ok(CodeStamp.loose_of(PackedStringArray(["res://src/app/phone_shell.gd"])).size() == 1,
		"CONTROL: so is a script nothing loaded")


## One not loaded when first asked: saved again as it was, or only wrapped, it is no doubt; saying another thing, it is.
func _in_doubt() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var path := ROOT.path_join("late.gd")
	var write := func(text: String, ago: int) -> void:
		FileAccess.open(path, FileAccess.WRITE).store_string(text)
		OS.execute("touch", ["-d", "@%d" % (int(Time.get_unix_time_from_system()) - ago), ProjectSettings.globalize_path(path)])
	write.call("var a := 1\n", 900)
	var stamp := CodeStamp.new(path, [], [])
	var was := stamp.now()
	write.call("## What it is.\nvar a := 1\n", 600)
	_ok(not was.is_empty() and stamp.now() == was, "a file wrapped or saved as it was since is no doubt")
	write.call("var a := 2\n", 300)
	_ok(stamp.now().is_empty(), "CONTROL: one that says another thing is")


## Each kind of a city's stages holds what its making comes to, and nothing beside.
func _kinds() -> void:
	var held := func(begins: String) -> Array:
		var out: Array = []
		for kind: String in CityStages.BEGINS:
			for part: String in CityStages.code_of(kind).parts():
				if part.begins_with(begins):
					out.append(kind)
					break
		return out
	_ok(held.call("EpisodeOwn.") == [], "how an episode keeps its own is in no stage (%s)" % [held.call("EpisodeOwn.")])
	_ok(held.call("DistributedPart._restand") == [] and held.call("DistributedPart._build") == [],
		"nor is the show as it plays")
	_ok(held.call("DistributedPart.city_reach") == ["reach"], "how far a city reaches is in that alone (%s)"
		% [held.call("DistributedPart.city_reach")])
	_ok(not (held.call("TieredProps.") as Array).any(func(k: String) -> bool: return k in ["land", "crags", "member", "row", "seen"]),
		"how copies are drawn is in nothing that only stands them (%s)" % [held.call("TieredProps.")])
	var props: Array = held.call("Props.build")
	_ok(props.has("member") and props.has("drawn") and not props.has("crags") and not props.has("pour"),
		"how a prop is built is in it, not in the cliffs (%s)" % [props])
	_ok((held.call("Landform.height_at") as Array).has("land") and (held.call("res://data/") as Array).size() > 0,
		"CONTROL: the land's own is in the land, and rows of data/ in what reads them")
	_ok((held.call("ScenePack.made_of") as Array).size() == CityStages.BEGINS.size(),
		"CONTROL: how a stage is kept is in every one")


## A script says the same however it is commented and broken over lines; and another thing where anything it does differs.
func _said() -> void:
	var one := "func f(a: int, b: int) -> int:\n\tif a > 1 and b > 1:\n\t\treturn g(a, b)\n\treturn 0\n"
	var wrapped := "## What it is.\n#\nfunc f(a: int,\n\t\tb: int) -> int:\n\n\t# (why)\n\tif a > 1 \\\n\t\t\tand b > 1:\n" \
		+ "\t\treturn g(\n\t\t\ta, b)\n\treturn 0\n"
	_ok(CodeStamp.said(wrapped) == CodeStamp.said(one), "comments and broken lines are no change")
	for other: String in [one.replace("> 1:", "> 2:"), one.replace("\t\treturn g", "\treturn g"),
		one.replace("(a, b)\n", "(b, a)\n"),
			one.replace("\treturn 0\n", "\t\treturn 0\n"), one.replace("return 0", "return 0 # 1\n\tprint()")]:
		_ok(CodeStamp.said(other) != CodeStamp.said(one), "CONTROL: what it does differs, and so does what it says")
