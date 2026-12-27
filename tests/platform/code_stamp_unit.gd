extends "res://tests/unit_ok_case.gd"

## CodeStamp (src/platform/code_stamp.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=code_stamp_unit`)
##
## - what a city is built by is in its stamp: the scripts, what the core and the geometry name in turn, a shader's includes, the
##   rows of data/ (control: what stands beside it is not, and it is no whole tree).
## - each kind of a city's stages is stamped by what makes it: how copies are drawn is in what draws them alone, how props are
##   built in all but the land (control: how rows are placed is in every one).
## - what plays live is in no slow kind's stamp, and nothing that makes one calls it (control: what is worked from all that stands
##   does).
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
	_ok(held.call("res://src/world/tiered_props.gd") == ["drawn", "traffic"],
		"how copies are drawn is in what draws and moves them alone")
	_ok(held.call("res://src/world/living_figures.gd") == ["drawn", "traffic"], "...and so are the figures that act")
	var props: Array = held.call("res://src/world/props.gd")
	_ok(props.has("member") and props.has("drawn") and not props.has("land") and not props.has("crags"),
		"how a prop is built is in it and not in the land (%s)" % [props])
	_ok((held.call("res://src/geometry/landform.gd") as Array).has("land"), "the land's own is in the land")
	for live: String in ["res://src/world/distributed_part.gd", "res://src/world/passes.gd"]:
		var by: Array = held.call(live)
		_ok(["member", "row", "land", "drawn", "traffic"].all(func(kind: String) -> bool: return not by.has(kind)),
			"%s, the show as it plays, is in nothing slow to make (%s)" % [live.get_file(), by])
	_uncalled()
	_said()
	_ok((held.call("res://src/world/distribution.gd") as Array).size() == CityStages.CALLS_NONE.size(),
		"CONTROL: how rows are placed is in every one")
	var known := {}
	for c: Dictionary in ProjectSettings.get_global_class_list():
		known[String(c["class"])] = true
	var strange: Array = (CityStages.DRAW + CityStages.UNDER + CityStages.BUILD).filter(func(c: String) -> bool: return not known.has(c))
	_ok(strange.is_empty(), "every class left out is one there is (%s)" % [strange])


## What a kind of stage leaves out is named by nothing that makes it: the functions of [CityStages] its maker comes to.
func _uncalled() -> void:
	var whole := FileAccess.get_file_as_string(CityStages.FROM)
	var comments := RegEx.create_from_string("(?m)#.*$")
	var bodies := {}
	for piece in comments.sub(whole, "", true).split("\nstatic func "):
		bodies[piece.get_slice("(", 0)] = piece.get_slice("\n\n\n", 0)
	var makers := {"member": "_member", "row": "_place", "land": "_land", "drawn": "_drawn", "traffic": "_traffic"}
	var own := RegEx.create_from_string("(?<![\\w.])(\\w+)(?:\\(|\\.bind)")
	var names := func(from: String, what: String) -> bool:
		var seen := {}
		var left := PackedStringArray([from])
		while not left.is_empty():
			var at := left[-1]
			left.remove_at(left.size() - 1)
			if seen.has(at):
				continue
			seen[at] = true
			if RegEx.create_from_string("\\b%s\\b" % what).search(bodies[at]) != null:
				return true
			for m in own.search_all(bodies[at]):
				if bodies.has(m.get_string(1)):
					left.append(m.get_string(1))
		return false
	for kind: String in makers:
		for c: String in CityStages.LIVE:
			_ok(not names.call(makers[kind], c), "%s's maker calls nothing of %s" % [kind, c])
	_ok(names.call("_seen", "DistributedPart"), "CONTROL: what is worked from all that stands does")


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
