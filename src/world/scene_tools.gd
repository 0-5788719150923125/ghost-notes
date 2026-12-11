extends AgentToolset
class_name SceneTools

## SceneTools - what a designer can do to a whole scene while it works on it with the author (the Props card's Refine…, [method
## PropSection.refines_all], [WriterChat]): LOOK at it as it stands, measured and pictured ([SceneLook]; one thing asked about
## measured against those near it) and THROUGH THE SHOW'S OWN CAMERA, as the video stands and at any moment of it, PLACE any of
## its things ([constant SetPlaces.FACET]: no version of a prop), ADD things described in words - each designed by the note's
## Designer as any thing asked for is, and stood where it is placed or where the set spreads it - and TAKE things OFF. The
## designer sees the scene before and after it changes it.
##
## The scene is handed as [member scene] by whatever shows it: `{place, fields, takes, things, making, look, place_all, add,
## remove}` - `place` its name ("the study"), `fields` what a place is written as, `takes` what can be added (a label, "" where
## nothing can), `things` (`() -> [{name, what, asked, now}]`) what stands in it by the names places are written under, `making`
## (`() -> [{name, words}]`) what is being designed for it now, `look` (`(thing, dir, at) -> {report, views}`, awaited: `at`
## seconds into the video to look through its camera there as well as where it stands, below 0 for none), `place_all`
## (`(places: {name: place}) -> {placed: [name], failed: [{name, why}]}`, awaited; a place may say `to`, `[x, z]` in centimeters,
## where the thing's middle is to stand), `add` (`(words, place) -> {name} | {error}`) and `remove` (`(name) -> String`).
##
## The conversation's text ([method listing]) is the scene written a line a thing, so a turn is told what a hand moved since the
## last. Served as tools ([AgentTools]); every word the designer reads is rules/table/scene_refiner.md's.

const RULES := "table/scene_refiner"
const TOOLS := {
	"scene": {"args": {"thing": {"type": "string"}, "at": {"type": "number"}}, "writes": "nothing", "by": "_scene"},
	"place": {"args": {"places": {"type": "object"}}, "required": ["places"], "writes": "scene", "by": "_place"},
	"add": {"args": {"things": {"type": "array", "items": {"type": "object",
		"properties": {"words": {"type": "string"}, "place": {"type": "object"}}, "required": ["words"]}}},
		"required": ["things"], "writes": "scene", "by": "_add", "when": "_takes"},
	"remove": {"args": {"things": {"type": "array", "items": {"type": "string"}}}, "required": ["things"], "writes": "scene",
		"by": "_remove", "when": "_takes"},
}
## The most things one call adds: each is an agent's work.
const ADD_MOST := 12
## The fields of a place the designer writes as `to`, where the thing's middle is to stand, in place of how far it is moved.
const TO := ["x", "z"]

## The scene as it stands now: `func() -> Dictionary` (above), {} for none.
var scene: Callable
## The folder its looks are kept in.
var dir := ""


## The conversation about the scene [param scene] hands (a Callable, above), kept in [param folder]: answered by the note's
## Designer, told rules/table/scene_refiner.md, its text the scene's [method listing].
static func chat(folder: String, scene: Callable, title: String) -> WriterChat:
	var c := WriterChat.at(folder)
	c.rules = RULES
	c.role = "designer"
	c.read_text = func() -> String: return SceneTools.listing(scene.call() if scene.is_valid() else {})
	c.apply = func(_at: int, _gone: int, _put: String) -> void: pass
	c.about = func() -> Dictionary: return SceneTools.about(scene.call() if scene.is_valid() else {}, title)
	c.toolset = func(_text: TextTools) -> Object:
		var tools := SceneTools.new()
		tools.scene = scene
		tools.dir = folder
		return tools
	return c


## What the designer of scene [param sc], in the note called [param title], is told it works on: its system prompt's names.
static func about(sc: Dictionary, title: String) -> Dictionary:
	return {"what": String(sc.get("place", "the scene")), "title": title, "place": String(sc.get("place", "the scene")),
		"fields": SceneTools.fields_told(sc.get("fields", {})).filter(func(f: Dictionary) -> bool: return not TO.has(f["key"])),
		"takes": String(sc.get("takes", "")), "adds": not String(sc.get("takes", "")).is_empty(), "add_most": ADD_MOST}


## Scene [param sc] written a line a thing, as JSON: its name, what it is and where it is placed; then what is being designed.
static func listing(sc: Dictionary) -> String:
	var lines := PackedStringArray()
	for t: Variant in (sc["things"] as Callable).call() if _live(sc, "things") else []:
		lines.append(JSON.stringify({"thing": String((t as Dictionary)["name"]), "is": String((t as Dictionary)["what"]),
			"place": (t as Dictionary).get("now", {})}))
	for t: Variant in (sc["making"] as Callable).call() if _live(sc, "making") else []:
		lines.append(JSON.stringify({"thing": String((t as Dictionary)["name"]),
			"designing": String((t as Dictionary)["words"])}))
	return "\n".join(lines)


## A place's [param fields] ([method Facets.properties]) as rows an agent is told them by: `{key, blurb, ranged, toggle, other,
## min, max, type}`.
static func fields_told(fields: Dictionary) -> Array:
	var out: Array = []
	for k: Variant in fields:
		var f := Types.resolve(fields[k] as Dictionary)
		var ranged := f.has("min") and f.has("max")
		var toggle := not ranged and String(f.get("control", "")) == "toggle"
		out.append({"key": String(k), "blurb": String(f["blurb"]), "ranged": ranged, "toggle": toggle,
			"other": not ranged and not toggle, "min": str(f.get("min", "")), "max": str(f.get("max", "")),
			"type": String(f.get("type", ""))})
	return out


func instructions() -> String:
	return say("instructions", {"adds": _takes()})


func _words() -> Dictionary:
	return {"add_most": ADD_MOST}


func _now() -> Dictionary:
	var got: Variant = scene.call() if scene.is_valid() else {}
	return got if got is Dictionary else {}


## Whether things can be added to the scene and taken off it.
func _takes() -> bool:
	var sc := _now()
	return not String(sc.get("takes", "")).is_empty() and _live(sc, "add")


static func _live(sc: Dictionary, key: String) -> bool:
	return sc.get(key) is Callable and (sc[key] as Callable).is_valid()


## The scene as it stands, [param args] `thing` measured against what is near it, seen through the show's camera as the video
## stands and `at` seconds into it.
func _scene(args: Dictionary = {}) -> Dictionary:
	var sc := _now()
	if not _live(sc, "look"):
		return {"error": reply("no_scene")}
	var at := float(args["at"]) if args.get("at") is float or args.get("at") is int else -1.0
	var seen: Dictionary = await (sc["look"] as Callable).call(String(args.get("thing", "")).strip_edges(),
		dir.path_join("scene"), at)
	if String(seen.get("report", "")).is_empty():
		return {"error": reply("no_scene")}
	var views: Array = seen.get("views", []) if seen.get("views") is Array else []
	var making: Array = (sc["making"] as Callable).call() if _live(sc, "making") else []
	return {"text": reply("seen", {"pictured": not views.is_empty(), "report": String(seen["report"]), "making": making,
		"has_making": not making.is_empty()}), "images": PropTools._images(views)}


## Each thing [param args] `places` names placed where it says.
func _place(args: Dictionary) -> Dictionary:
	var sc := _now()
	if not _live(sc, "place_all"):
		return {"error": reply("no_scene")}
	var names: Array = ((sc["things"] as Callable).call() as Array).map(func(t: Dictionary) -> String: return String(t["name"])) \
		if _live(sc, "things") else []
	var asked := {}
	var failed: Array = []
	for k: Variant in args["places"] if args.get("places") is Dictionary else {}:
		if not ((args["places"] as Dictionary)[k] is Dictionary):
			continue
		if names.has(String(k)):
			asked[String(k)] = (args["places"] as Dictionary)[k]
		else:
			failed.append({"name": String(k), "why": reply("unknown", {"name": String(k)})})
	if asked.is_empty() and failed.is_empty():
		return {"error": reply("nowhere")}
	var got: Dictionary = await (sc["place_all"] as Callable).call(asked) if not asked.is_empty() else {}
	var placed: Array = got.get("placed", [])
	failed.append_array(got.get("failed", []))
	return {"text": reply("placed", {"placed": ", ".join(PackedStringArray(placed)), "has_placed": not placed.is_empty(),
		"failed": failed, "has_failed": not failed.is_empty()})}


## Each thing [param args] `things` describes asked for: designed by the note's Designer, and stood where it says.
func _add(args: Dictionary) -> Dictionary:
	var sc := _now()
	if not _live(sc, "add"):
		return {"error": reply("no_scene")}
	var asked: Array = args["things"] if args.get("things") is Array else []
	var added: Array = []
	var failed: Array = []
	for t: Variant in asked.slice(0, ADD_MOST):
		var words := String((t as Dictionary).get("words", "")).strip_edges() if t is Dictionary else ""
		if words.is_empty():
			continue
		var got: Dictionary = (sc["add"] as Callable).call(words,
			(t as Dictionary)["place"] if (t as Dictionary).get("place") is Dictionary else {})
		if got.has("name"):
			added.append({"name": String(got["name"]), "words": words})
		else:
			failed.append({"words": words, "why": String(got.get("error", ""))})
	if added.is_empty() and failed.is_empty():
		return {"error": reply("nothing_asked")}
	return {"text": reply("added", {"added": added, "has_added": not added.is_empty(), "failed": failed,
		"has_failed": not failed.is_empty(), "over": asked.size() > ADD_MOST, "most": ADD_MOST})}


## Each thing [param args] `things` names taken off the scene.
func _remove(args: Dictionary) -> Dictionary:
	var sc := _now()
	if not _live(sc, "remove"):
		return {"error": reply("no_scene")}
	var gone := PackedStringArray()
	var failed: Array = []
	for n: Variant in args["things"] if args.get("things") is Array else []:
		var err := String((sc["remove"] as Callable).call(String(n)))
		if err.is_empty():
			gone.append(String(n))
		else:
			failed.append({"name": String(n), "why": err})
	if gone.is_empty() and failed.is_empty():
		return {"error": reply("nothing_asked")}
	return {"text": reply("removed", {"removed": ", ".join(gone), "has_removed": not gone.is_empty(), "failed": failed,
		"has_failed": not failed.is_empty()})}
