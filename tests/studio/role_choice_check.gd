extends Node

## role_choice_check - a prop refined and chosen again for the part it plays ([method PropMakes.choose_kept]), from the Studio's
## and the Dispatch desk's Props cards ([SetRoles], [LaidTopProps]), and the pictures every props section takes the one way
## ([method ShelfSection.pictures_from], [method PropSection.pictured]), on a library of the test's own:
##
##   tests/run_boot_probe.sh tests/studio/role_choice_check.gd 120
##
## - A make that fits is chosen and persists in the format's block, with the version used (control for what follows); the same
##   version again changes nothing.
## - A version used that lacks what the part works keeps the old choice, version and all, and says what it lacks: the studio's
##   camera without its lens point, the desk's terminal without its screen face ([method PropMakes.missing], which names a role's
##   faces as well as its needs). The control: the fitting version used again is chosen again.
## - A scene looked at while a prop is refined stands the prop as its designer's text has it ([PropTools]' `scene`): the report is
##   the one the same version used gives (control: the version kept gives another); a text that builds nothing, or lacks what the
##   studio works, is said to, the version kept standing in its place; nothing looked at is chosen; a thing placed is told where
##   it stands since, though the scene was handed before.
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


## What [param block] (rows built alone) keeps of part [param part]: under its generic rows' `parts`.
static func _kept(block: Dictionary, part: String) -> Dictionary:
	return (block.get("parts", {}) as Dictionary).get(part, {})


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	var was_library := Library.root
	var was_root := Episode.root
	Files.remove_tree(ROOT)
	Library.root = ROOT.path_join("library")
	Library.discard = Files.remove_tree
	Episode.root = ROOT.path_join("table")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(ROOT.path_join("table")))
	_studio()
	await _scene()
	_dispatch()
	_desk_thing()
	_pictures()
	Library.root = was_library
	Library.discard = Callable()
	Episode.root = was_root
	Files.remove_tree(ROOT)
	print("role_choice_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## The studio's camera refined: a version with its lens point, then one without.
func _studio() -> void:
	var card := SetRows.for_note({})
	var sp := card.props
	_ok(ThingLibrary.keep(CAM, CAM_MATS, "a camera").is_empty(), "the camera is kept")
	var name := String(ThingLibrary.read("boxy camera").get("name", ""))
	var told := sp.refined("role:camera", name)
	var chosen := card.makes.make_of("camera")
	var first_v := String(chosen.get("v", ""))
	_ok(told.is_empty() and String(chosen.get("kept", "")) == name and not first_v.is_empty()
		and (_kept(card.capture(), "set").get("makes", {}) as Dictionary).get("camera") == chosen,
		"control: a camera that fits is chosen and kept in the block, with its version (%s, %s)" % [told, str(chosen)])
	var same := PropMakes.choose_kept("camera", name, chosen)
	_ok(not bool(same["changed"]) and sp.refined("role:camera", name).is_empty() and card.makes.make_of("camera") == chosen,
		"the same version again changes nothing")
	# refined into a version with no lens point, and that version used
	var blind: Dictionary = CAM.duplicate(true)
	((blind["parts"] as Array)[0] as Dictionary)["points"] = {"body": [0, 8, 0]}
	var vi := ThingLibrary.add_version(name, blind, CAM_MATS, "no lens", "the gate")
	ThingLibrary.use_version(name, vi)
	told = sp.refined("role:camera", name)
	_ok(told.contains("point lens") and card.makes.make_of("camera") == chosen
		and String(card.makes.make_of("camera").get("v", ""))
		== first_v,
		"a camera version with no lens point keeps the old choice and says what it lacks (%s, %s)"
			% [told, str(card.makes.make_of("camera"))])
	# the fitting version used again
	ThingLibrary.use_version(name, 0)
	told = sp.refined("role:camera", name)
	_ok(told.is_empty() and String(card.makes.make_of("camera").get("v", "")) == first_v,
		"control: the fitting version used again is chosen (%s, %s)" % [told, str(card.makes.make_of("camera"))])
	sp.settle()
	card.free()


## The studio looked at by the camera's designer, its text changed and not kept yet.
func _scene() -> void:
	var card := SetRows.for_note({})
	var sp := card.props
	var name := "boxy camera"
	_ok(sp.refined("role:camera", name).is_empty(), "the studio plays the camera")
	var chosen := card.makes.make_of("camera")
	var handed := sp.scene_of("role:camera")
	var draft := {"text": ""}
	var tools := PropTools.new()
	tools.text = TextTools.new()
	tools.text.read_text = func() -> Variant: return draft["text"]
	tools.name = name
	tools.dir = ProjectSettings.globalize_path(ROOT.path_join("looks"))
	tools.scene = func() -> Dictionary: return handed
	var text_of := func(thing: Dictionary) -> String: return JSON.stringify({"thing": thing, "materials": CAM_MATS})
	var measured := func(seen: Dictionary) -> String: return String(seen.get("text", "")).get_slice("measured:", 1)
	Rules.missing.clear()
	draft["text"] = text_of.call(CAM)
	var kept_seen: Dictionary = await tools.call_tool("scene", {})
	var wide: Dictionary = CAM.duplicate(true)
	((wide["parts"] as Array)[0] as Dictionary)["size"] = [24, 8, 6]
	draft["text"] = text_of.call(wide)
	var wide_seen: Dictionary = await tools.call_tool("scene", {})
	_ok(String(wide_seen.get("text", "")).contains("as your text has it now") and card.makes.make_of("camera") == chosen,
		"the scene says it stands the prop as the text has it, and chooses nothing (%s)" % str(wide_seen).left(200))
	var lensless: Dictionary = wide.duplicate(true)
	((lensless["parts"] as Array)[0] as Dictionary)["points"] = {"body": [0, 8, 0]}
	draft["text"] = text_of.call(lensless)
	var lensless_seen: Dictionary = await tools.call_tool("scene", {})
	draft["text"] = "{\"thing\": {"
	var broken_seen: Dictionary = await tools.call_tool("scene", {})
	_ok(String(lensless_seen.get("text", "")).contains("AS IT WAS LAST KEPT")
		and String(lensless_seen["text"]).contains("point lens")
		and measured.call(lensless_seen) == measured.call(kept_seen),
		"a text that lacks what the studio works is said to, the version kept standing there (%s)" % str(lensless_seen).left(300))
	_ok(String(broken_seen.get("text", "")).contains("AS IT WAS LAST KEPT")
		and String(broken_seen["text"]).contains("builds nothing")
		and measured.call(broken_seen) == measured.call(kept_seen),
		"a text that builds nothing is said to, the version kept standing there (%s)" % str(broken_seen).left(300))
	# the same version kept and used: what the draft's look told
	ThingLibrary.use_version(name, ThingLibrary.add_version(name, wide, CAM_MATS, "wider", "the gate"))
	_ok(sp.refined("role:camera", name).is_empty(), "the wider camera is used")
	draft["text"] = "{"
	var used_seen: Dictionary = await tools.call_tool("scene", {})
	_ok(not String(measured.call(used_seen)).is_empty() and measured.call(wide_seen) == measured.call(used_seen)
		and measured.call(kept_seen) != measured.call(used_seen),
		"the draft is measured as that version is once it is used (control: the version kept before measured otherwise)")
	var placed: Dictionary = await tools.call_tool("place", {"place": {"y": 4.0}})
	var after: Dictionary = await tools.call_tool("scene", {})
	_ok(not placed.has("error") and String(after.get("text", "")).contains("placed now at {\"y\":4")
		and not String(used_seen["text"]).contains("placed now at {\"y\":4"),
		"a thing placed is told where it stands since, though the scene was handed before (%s)" % str(placed))
	_ok(Rules.missing.is_empty(), "every name the answer says is given (%s)" % ", ".join(Rules.missing))
	ThingLibrary.use_version(name, 0)
	sp.settle()
	card.free()


## The Dispatch desk's terminal refined: its own make kept, then a version of it with no screen.
func _dispatch() -> void:
	var fmt := LaidTopRows.for_note({"format": "dispatch"})
	var dp := LaidTopProps.new(fmt)
	var own := PropMakes.own_of("terminal")
	var thing: Dictionary = (own["thing"] as Dictionary).duplicate(true)
	thing["name"] = "old terminal"
	_ok(ThingLibrary.keep(thing, own["materials"], "a terminal").is_empty(), "the terminal is kept")
	var name := String(ThingLibrary.read("old terminal").get("name", ""))
	var told := dp.refined("role:terminal", name)
	var chosen: Dictionary = (fmt.things().get("terminal", {}) as Dictionary).duplicate(true)
	_ok(told.is_empty() and String(chosen.get("kept", "")) == name and not String(chosen.get("v", "")).is_empty()
		and (_kept(fmt.capture(), "dispatch").get("things", {}) as Dictionary).get("terminal") == chosen,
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
	var lib := LibraryProps.seeing(Episode.root)
	var shelf := MakeShelf.new("mug", 3, lib, func(_c: Dictionary) -> String: return "", func() -> Dictionary: return {})
	var desk_things := SetThings.new()
	var desk := LaidTopProps.new()
	var sections := {"the library": [lib, "kept:boxy camera"], "a part's makes": [shelf, "own"],
		"a desk's things": [desk_things, "desk:mug"],
		"the Dispatch desk's shelf": [desk, "role:mug"]}
	for what: Variant in sections:
		var sec: PropSection = sections[what][0]
		var key := String(sections[what][1])
		var p := sec.prop_of(key)
		var asked := sec.pictured([key, "no such key"])
		_ok(sec.pictures_from() != null and not p.is_empty() and asked.size() == 1 and String(asked[0][0]) == String(p["hash"])
			and asked[0][1] == p["thing"], "%s asks for its prop's picture as its prop is (%s)" % [what, str(asked.size())])
	_ok(LaidTopProps.DeskDraws.new(desk).pictures_from() == null, "control: a section with no pictures of its own asks for none")
	for sec: Variant in [lib, desk_things, desk]:
		(sec as Object).call("settle")


## [param parts] with every face taken out, their groups' too.
func _without_faces(parts: Array) -> Array:
	var out: Array = []
	for p: Variant in parts:
		if p is Dictionary and String((p as Dictionary).get("shape", "")) == "face":
			continue
		if p is Dictionary and (p as Dictionary).get("parts") is Array:
			var g: Dictionary = (p as Dictionary).duplicate(true)
			g["parts"] = _without_faces(g["parts"])
			out.append(g)
		else:
			out.append(p)
	return out
