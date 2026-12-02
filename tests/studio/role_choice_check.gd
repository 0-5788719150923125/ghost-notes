extends Node

## role_choice_check - a prop refined and chosen again for the part it plays ([method PropMakes.choose_kept]), from the Studio's
## and the Dispatch desk's Props cards ([WorldProps], [DispatchProps]), and the pictures every props section takes the one way
## ([method ShelfSection.pictures_from], [method PropSection.pictured]), on a library of the test's own:
##
##   tests/run_boot_probe.sh tests/studio/role_choice_check.gd 120
##
## - A make that fits is chosen and persists in the format's block, with the version used (control for what follows); the same
##   version again changes nothing.
## - A version used that lacks what the part works keeps the old choice, version and all, and says what it lacks: the studio's
##   camera without its lens point, the desk's terminal without its screen face ([method PropMakes.missing], which names a role's
##   faces as well as its needs). The control: the fitting version used again is chosen again.
## - A thing played through no role: any make plays it ([method PropMakes.choose_kept] with no role).
## - Each section asks for its props' pictures from its library's pictures, each prop as its `prop_of` says it is (control: a key
##   with no prop asks for nothing); one with no pictures of its own asks for none.

const ROOT := "user://role_choice_check"
const CAM := {"name": "boxy camera", "parts": [{"shape": "box", "size": [12, 8, 6], "material": "body",
	"points": {"lens": [0, 4, 6], "body": [0, 8, 0]}},
		{"shape": "face", "name": "screen", "size": [6, 4], "at": [9, 4, 3], "material": "glass"}]}
const CAM_MATS := {"body": {"kind": "plastic", "color": "#222222"}, "glass": {"kind": "glass", "color": "#88aacc"}}

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	var was_library := Library.root
	var was_root := TableEpisode.root
	_clean(ProjectSettings.globalize_path(ROOT))
	Library.root = ROOT.path_join("library")
	Library.discard = func(path: String) -> int: return DirAccess.remove_absolute(path)
	TableEpisode.root = ROOT.path_join("table")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT.path_join("table")))
	_studio()
	_dispatch()
	_desk_thing()
	_pictures()
	Library.root = was_library
	Library.discard = Callable()
	TableEpisode.root = was_root
	_clean(ProjectSettings.globalize_path(ROOT))
	print("role_choice_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The studio's camera refined: a version with its lens point, then one without.
func _studio() -> void:
	var card := WorldRows.for_note({})
	var sp := WorldProps.new(card)
	_ok(ThingLibrary.keep(CAM, CAM_MATS, "a camera").is_empty(), "the camera is kept")
	var name := String(ThingLibrary.read("boxy camera").get("name", ""))
	var told := sp.refined("role:camera", name)
	var chosen := card.make_of("camera")
	var first_v := String(chosen.get("v", ""))
	_ok(told.is_empty() and String(chosen.get("kept", "")) == name and not first_v.is_empty()
		and (card.capture().get("makes", {}) as Dictionary).get("camera") == chosen,
		"control: a camera that fits is chosen and kept in the block, with its version (%s, %s)" % [told, str(chosen)])
	var same := PropMakes.choose_kept("camera", name, chosen)
	_ok(not bool(same["changed"]) and sp.refined("role:camera", name).is_empty() and card.make_of("camera") == chosen,
		"the same version again changes nothing")
	# refined into a version with no lens point, and that version used
	var blind: Dictionary = CAM.duplicate(true)
	((blind["parts"] as Array)[0] as Dictionary)["points"] = {"body": [0, 8, 0]}
	var vi := ThingLibrary.add_version(name, blind, CAM_MATS, "no lens", "the gate")
	ThingLibrary.use_version(name, vi)
	told = sp.refined("role:camera", name)
	_ok(told.contains("point lens") and card.make_of("camera") == chosen and String(card.make_of("camera").get("v", ""))
		== first_v,
		"a camera version with no lens point keeps the old choice and says what it lacks (%s, %s)"
			% [told, str(card.make_of("camera"))])
	# the fitting version used again
	ThingLibrary.use_version(name, 0)
	told = sp.refined("role:camera", name)
	_ok(told.is_empty() and String(card.make_of("camera").get("v", "")) == first_v,
		"control: the fitting version used again is chosen (%s, %s)" % [told, str(card.make_of("camera"))])
	sp.settle()
	card.free()


## The Dispatch desk's terminal refined: its own make kept, then a version of it with no screen.
func _dispatch() -> void:
	var fmt := DispatchRows.for_note({})
	var dp := DispatchProps.new(fmt)
	var own := PropMakes.own_of("terminal")
	var thing: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	thing["name"] = "old terminal"
	_ok(ThingLibrary.keep(thing, own["materials"], "a terminal").is_empty(), "the terminal is kept")
	var name := String(ThingLibrary.read("old terminal").get("name", ""))
	var told := dp.refined("role:terminal", name)
	var chosen: Dictionary = (fmt.things().get("terminal", {}) as Dictionary).duplicate(true)
	_ok(told.is_empty() and String(chosen.get("kept", "")) == name and not String(chosen.get("v", "")).is_empty()
		and (fmt.capture().get("things", {}) as Dictionary).get("terminal") == chosen,
		"control: a terminal that fits is chosen and kept in the block, with its version (%s, %s)" % [told, str(chosen)])
	var screenless := thing.duplicate(true)
	screenless["parts"] = _without_faces(screenless["parts"])
	_ok(not PropMakes.fits("terminal", screenless) and PropMakes.missing("terminal", screenless).has("face screen"),
		"a terminal with no screen face lacks it (%s)" % str(PropMakes.missing("terminal", screenless)))
	var vi := ThingLibrary.add_version(name, screenless, own["materials"], "no screen", "the gate")
	ThingLibrary.use_version(name, vi)
	told = dp.refined("role:terminal", name)
	_ok(told.contains("face screen") and fmt.things().get("terminal") == chosen,
		"a terminal version with no screen keeps the old choice and says what it lacks (%s, %s)"
			% [told, str(fmt.things().get("terminal"))])
	ThingLibrary.use_version(name, 0)
	_ok(dp.refined("role:terminal", name).is_empty() and fmt.things().get("terminal") == chosen,
		"control: the fitting version used again is chosen (%s)" % str(fmt.things().get("terminal")))
	dp.settle()
	fmt.free()


## A thing played through no role: whatever a kept prop is, it plays it.
func _desk_thing() -> void:
	var r := PropMakes.choose_kept("", "boxy camera", {})
	_ok(String(r["why"]).is_empty() and bool(r["changed"]) and String((r["choice"] as Dictionary).get("kept", ""))
		== "boxy camera",
		"a thing played through no role takes any make (%s)" % str(r))
	var gone := PropMakes.choose_kept("camera", "no such prop", {"kept": "boxy camera"})
	_ok(String(gone["why"]).is_empty() and (gone["choice"] as Dictionary) == {"kept": "no such prop", "v": ""},
		"a name the library lacks is chosen as written, to be the role's own until it is kept (%s)" % str(gone))


## Every section asks for its props' pictures the one way.
func _pictures() -> void:
	var lib := LibraryProps.seeing(TableEpisode.root)
	var shelf := MakeShelf.new("mug", 3, lib, func(_c: Dictionary) -> String: return "", func() -> Dictionary: return {})
	var desk_things := DeskThings.new()
	var desk := DispatchProps.new()
	var sections := {"the library": [lib, "kept:boxy camera"], "a part's makes": [shelf, "own"],
		"a desk's things": [desk_things, "desk:mug"],
		"the Dispatch desk's shelf": [desk, "role:mug"]}
	for what in sections:
		var sec: PropSection = sections[what][0]
		var key := String(sections[what][1])
		var p := sec.prop_of(key)
		var asked := sec.pictured([key, "no such key"])
		_ok(sec.pictures_from() != null and not p.is_empty() and asked.size() == 1 and String(asked[0][0]) == String(p["hash"])
			and asked[0][1] == p["thing"], "%s asks for its prop's picture as its prop is (%s)" % [what, str(asked.size())])
	_ok(DispatchProps.DeskDraws.new(desk).pictures_from() == null, "control: a section with no pictures of its own asks for none")
	for sec in [lib, desk_things, desk]:
		(sec as Object).call("settle")


## [param parts] with every face taken out, their groups' too.
func _without_faces(parts: Array) -> Array:
	var out: Array = []
	for p in parts:
		if p is Dictionary and String((p as Dictionary).get("shape", "")) == "face":
			continue
		if p is Dictionary and (p as Dictionary).get("parts") is Array:
			var g: Dictionary = (p as Dictionary).duplicate(true)
			g["parts"] = _without_faces(g["parts"])
			out.append(g)
		else:
			out.append(p)
	return out


func _clean(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		_clean(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)
