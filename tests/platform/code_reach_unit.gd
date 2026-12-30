extends "res://tests/unit_ok_case.gd"

## CodeReach (src/platform/code_reach.gd): a unit of tests/platform/platform_units_check.gd (`-- --only=code_reach_unit`)
##
## Small scripts written to a folder of its own, a stamp of what one function comes to, and each thing said in them changed in
## turn:
## - all it can come to changes it, however it is named: by a class, a value, a base, an override, a word in quotes, a preload, a
##   table of constants, a shader and what that includes.
## - what it cannot come to leaves it (the control: a stamp of the whole files changes for every one).
## - a local of a function's name, a key of a dictionary and a word in a comment are not the function.
## - a root that is not there answers nothing at all.

const ROOT := "user://code_reach_unit"
## Each known by a class there is, for a class is looked for among the project's.
const FILES := {
	"maker.gd": """extends RefCounted
class_name CityStages
const SIZES := [1, 2]
const Other := preload("res://src/geometry/landform.gd")
static func make(v: Dictionary) -> int:
	var spare := 3
	var land: Landform = v["land"]
	for s in SIZES:
		spare += s
	# unnamed_one()
	return spare + land.height(2) + Courses.wide(1) + _way("_by_name") + {"keyed": 1}.size()
static func _way(which: String) -> int:
	return Callable(CityStages, which).call()
static func _by_name() -> int:
	return 5
static func spare() -> int:
	return 6
static func keyed() -> int:
	return 7
static func unnamed_one() -> int:
	return 8
""",
	"landform.gd": """extends Ribbon
class_name Landform
var deep := 4
func _init() -> void:
	deep = 5
func height(by: int) -> int:
	return by * deep + base_of()
func _hook() -> int:
	return 9
func left_alone() -> int:
	return 10
static func height_of() -> int:
	return 11
""",
	"ribbon.gd": """extends RefCounted
class_name Ribbon
func base_of() -> int:
	return _hook()
func _hook() -> int:
	return 12
""",
	"courses.gd": """extends RefCounted
class_name Courses
const SHADER := "res://shaders/land.gdshader"
static func wide(n: int) -> int:
	return n + 13 + SHADER.length()
static func narrow(n: int) -> int:
	return n + 14
"""}
const REACHED := {"maker.gd": ["[1, 2]", "spare + land", "return 5"],
	"landform.gd": ["deep := 4", "deep = 5", "by * deep", "return 9"],
	"ribbon.gd": ["return _hook()"], "courses.gd": ["n + 13", "land.gdshader"]}
const LEFT := {"maker.gd": ["return 6", "return 7", "return 8"], "landform.gd": ["return 10", "return 11"],
	"courses.gd": ["n + 14"]}


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT))
	var was := _parts({})
	_ok(was.size() > 8, "what one function comes to is known (%d parts)" % was.size())
	var whole := _whole({})
	for file: String in REACHED:
		for text: String in REACHED[file]:
			_ok(_parts({file: text}) != was, "%s: \"%s\" changed is another" % [file, text])
	var control := 0
	for file: String in LEFT:
		for text: String in LEFT[file]:
			_ok(_parts({file: text}) == was, "%s: \"%s\" changed is no change" % [file, text])
			control += int(_whole({file: text}) != whole)
	_ok(control == 6, "CONTROL: to a stamp of the whole files each is (%d of 6)" % control)
	_write({})
	_ok(CodeReach.of([["CityStages", "no_such"]], _paths()).is_empty(), "a root that is not there answers nothing")
	var land := CodeReach.of([["CityStages", "make"]], _paths() + PackedStringArray(["res://shaders/land.gdshader",
		"res://shaders/climes.gdshaderinc"]))
	_ok((land["files"] as PackedStringArray).has("res://shaders/land.gdshader"), "a shader it names is with it")
	_every_maker()
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)


func _paths() -> PackedStringArray:
	return PackedStringArray(FILES.keys().map(func(f: String) -> String: return ROOT.path_join(f)))


# The files, with "changed" put before each text of [param changed] (file -> text).
func _write(changed: Dictionary) -> void:
	for f: String in FILES:
		var text: String = FILES[f]
		if changed.has(f):
			text = text.replace(changed[f], String(changed[f]).insert(String(changed[f]).length() - 1, "0"))
		FileAccess.open(ROOT.path_join(f), FileAccess.WRITE).store_string(text)
	CodeReach.forget()


func _parts(changed: Dictionary) -> Dictionary:
	_write(changed)
	return CodeReach.of([["CityStages", "make"]], _paths()).get("parts", {})


func _whole(changed: Dictionary) -> String:
	_write(changed)
	return CodeStamp.digest_of(_paths())


## Every stage of a city is made by a function its kind's stamp begins at.
func _every_maker() -> void:
	var text := FileAccess.get_file_as_string(CityStages.FROM)
	var begins := {}
	for m in RegEx.create_from_string("_by_code\\(\\[\"(\\w+)\"").search_all(text):
		var rest := text.substr(m.get_end(), 700)
		var by := RegEx.create_from_string("(_\\w+)\\.bind\\(").search(rest)
		begins[m.get_string(1)] = by.get_string(1) if by != null else ""
	var off := begins.keys().filter(func(k: String) -> bool:
		return not CityStages.BEGINS.has(k) or (CityStages.BEGINS[k] as Array)[0] != begins[k])
	_ok(begins.size() == CityStages.BEGINS.size() and off.is_empty(), "each kind of stage begins at its maker (%s; off %s)"
		% [begins, off])
	for kind: String in CityStages.BEGINS:
		_ok(CityStages.code_of(kind).parts().size() > 5, "%s's code is found" % kind)
