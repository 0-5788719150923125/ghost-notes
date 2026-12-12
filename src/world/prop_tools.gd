extends AgentToolset
class_name PropTools

## PropTools - what a designer can do to one prop while it works on it with the author ([WriterChat], [PropDesign]): read its
## text, change a part of it, write it whole (the text's own tools, [TextTools]) and RENDER it - the text as it stands built,
## photographed from three sides (as its scene dresses it, where it stands in one: [method PropStudio.views]) and measured
## ([method PropStudio.adrift]), told what its scene works on it that the text lacks. Standing in a scene that places things, it
## also LOOKS AT THE SCENE with the prop in it as the text stands, measured and pictured (the version kept stands there only where
## the text cannot, and the answer says so), and PLACES the prop and the scene's other things there ([method
## LibraryVersions.apply_places]), which makes no version. It SEARCHES THE LIBRARY ([method ThingLibrary.found]) and LOOKS at a
## prop there, pictured and written out, to take from it what the ask wants. The designer sees what it built before it says it is
## done.
## Served as tools ([AgentTools]); what the designer reads of them is rules/table/prop_refiner.md's.

const RULES := "table/prop_refiner"
const TOOLS := {
	"render": {"args": {"at": {"type": "array", "items": {"type": "number"}}}, "writes": "draft", "by": "_render"},
	"scene": {"writes": "nothing", "by": "_scene", "when": "_in_scene"},
	"place": {"args": {"place": {"type": "object"}, "places": {"type": "object"}}, "writes": "scene", "by": "_place",
		"when": "_in_scene"},
	"library": {"args": {"need": {"type": "string"}}, "required": ["need"], "writes": "nothing", "by": "_library"},
	"look_kept": {"args": {"name": {"type": "string"}}, "required": ["name"], "writes": "nothing", "by": "_look_kept"},
}

## The most moments of the video one render poses it at.
const AT_MOST := 6

## The text's own tools: read, edit, write.
var text: TextTools
## The prop's name, and the folder its renders are kept in.
var name := ""
var dir := ""
## The scene it stands in now ([method PropSection.scene_of]): `func() -> Dictionary`, {} for none.
var scene: Callable
## The thing its text began from (its scale kept where the text leaves it out): `func() -> Dictionary`.
var was: Callable
## Things placed: `func(moved: Dictionary)`, each by its name.
var placed: Callable


func instructions() -> String:
	return text.instructions() + " " + say("instructions", {"in_scene": _in_scene()})


func _beside_tools() -> Object:
	return text


func _scene_now() -> Dictionary:
	var got: Variant = scene.call() if scene.is_valid() else {}
	return got if got is Dictionary else {}


## Whether it stands in a scene that places things: `scene` and `place` are offered.
func _in_scene() -> bool:
	return _live(_scene_now(), "place")


## Whether [param sc]'s [param key] is a Callable that can still be called.
static func _live(sc: Dictionary, key: String) -> bool:
	return sc.get(key) is Callable and (sc[key] as Callable).is_valid()


## The prop as its text stands: `{made, thing}` - as it would be kept ([method ThingLibrary.sanitized]) and its thing as written -
## or `{error}`, why it builds nothing (`closed` where it is open no more).
func _now() -> Dictionary:
	var raw: Variant = text.read_text.call() if text.read_text.is_valid() else null
	if raw == null:
		return {"error": reply("closed"), "closed": true}
	var a := LibraryVersions.answered(String(raw), was.call() if was.is_valid() else {})
	if a.has("error"):
		return {"error": reply("unbuilt", {"why": String(a["error"])})}
	var t: Dictionary = (a["thing"] as Dictionary).duplicate(true)
	t["name"] = name
	var made := ThingLibrary.sanitized({"name": name, "thing": t, "materials": a["materials"]})
	return {"made": made, "thing": a["thing"]} if not made.is_empty() else {"error": reply("empty")}


## What scene [param sc] works on prop [param thing] that it lacks.
static func _lacks(sc: Dictionary, thing: Dictionary) -> PackedStringArray:
	return (sc["lacks"] as Callable).call(thing) if _live(sc, "lacks") else PackedStringArray()


## The text built and pictured; [param args] `at` (seconds of the video, a few) adds a picture posed at each.
func _render(args: Dictionary = {}) -> Dictionary:
	var now := _now()
	if now.has("error"):
		return now
	var made: Dictionary = now["made"]
	var sc := _scene_now()
	var lacks := _lacks(sc, made["thing"])
	var wears := String((sc["wears"] as Callable).call(made["thing"])) if _live(sc, "wears") else ""
	var needs := String(sc.get("needs", ""))
	var words := {"has_wears": not wears.is_empty(), "wears": wears, "has_needs": not needs.is_empty(), "needs": needs,
		"has_lacks": not lacks.is_empty(), "lacks": ", ".join(lacks), "has_adrift": false, "adrift": ""}
	if not PropStudio.can_see():
		return {"text": reply("unseen", words)}
	var h := String(made["hash"])
	if drafted.is_valid():
		drafted.call({"thing": made["thing"], "materials": made["materials"], "hash": h})
	var at: Array = (args.get("at", []) as Array).filter(func(t: Variant) -> bool: return t is float or t is int).slice(0, AT_MOST) \
		if args.get("at") is Array else []
	var pics: Array = await (sc["views"] as Callable).call(made["thing"], made["materials"], h, dir.path_join("draft")) \
		if _live(sc, "views") and at.is_empty() \
		else await PropStudio.views(made["thing"], made["materials"], h, dir.path_join("draft"), Callable(), false, at)
	words["at"] = ", ".join(PackedStringArray(at.map(func(t: Variant) -> String: return str(snappedf(float(t), 0.1)))))
	words["has_at"] = not at.is_empty() and not pics.is_empty()
	var adrift := Props.left_out(now["thing"])
	adrift.append_array(await PropStudio.adrift(made["thing"], made["materials"], h))
	words["has_adrift"] = not adrift.is_empty()
	words["adrift"] = "\n".join(PackedStringArray(Array(adrift).map(func(l: String) -> String: return "- " + l)))
	return {"text": reply("pictured", words), "images": _images(pics)}


## The scene with the prop in it as its text stands; as it was last kept where the text builds nothing or lacks what the scene
## works, which the answer says.
func _scene() -> Dictionary:
	var sc := _scene_now()
	if not _live(sc, "look"):
		return {"error": reply("no_scene")}
	var now := _now()
	if bool(now.get("closed", false)):
		return now
	var made: Dictionary = now.get("made", {})
	var seen: Dictionary = await (sc["look"] as Callable).call(dir.path_join("scene"),
		{"name": name, "thing": made["thing"], "materials": made["materials"]} if not made.is_empty() else {})
	if String(seen.get("report", "")).is_empty():
		return {"error": reply("no_scene")}
	var fields: Array = []
	for k: Variant in (sc.get("fields", {}) as Dictionary):
		var f := Types.resolve(sc["fields"][k] as Dictionary)
		var ranged := f.has("min") and f.has("max")
		var toggle := not ranged and String(f.get("control", "")) == "toggle"
		fields.append({"key": String(k), "blurb": String(f["blurb"]), "ranged": ranged, "toggle": toggle,
			"other": not ranged and not toggle, "min": str(f.get("min", "")), "max": str(f.get("max", "")),
			"type": String(f.get("type", ""))})
	var roles := say("roles", {"roles": ((sc["roles"] as Callable).call() as Array if _live(sc, "roles") else []).map(func(r: Dictionary) -> Dictionary:
		return {"role": String(r["role"]), "label": String(r["label"]), "this": String(r["role"]) == String(sc.get("role", "")),
			"now": JSON.stringify(r.get("now", {}))})})
	var views: Array = seen.get("views", []) if seen.get("views") is Array else []
	var needs := String(sc.get("needs", ""))
	return {"text": reply("seen", {"pictured": not views.is_empty(), "cameras": bool(sc.get("cameras", false)),
		"drafted": bool(seen.get("drafted", false)), "unbuilt": String(now.get("error", "")),
		"has_unbuilt": now.has("error"), "lacks": ", ".join(_lacks(sc, made["thing"])) if not made.is_empty() else "",
		"report": String(seen.get("report", "")),
		"now": JSON.stringify((sc["now"] as Callable).call() if _live(sc, "now") else {}), "roles": roles,
			"fields": say("fields", {"fields": fields}),
			"has_needs": not needs.is_empty(),
		"needs": needs}), "images": _images(views)}


func _place(args: Dictionary) -> Dictionary:
	var sc := _scene_now()
	if not _live(sc, "place"):
		return {"error": reply("no_scene")}
	var asked := {}
	for k: String in ["place", "places"]:
		if args.get(k) is Dictionary:
			asked[k] = args[k]
	var got := LibraryVersions.apply_places(JSON.stringify(asked), sc)
	if got.has("error"):
		return {"error": reply("unplaced", {"why": String(got["error"])})}
	var moved: Dictionary = got.get("moved", {})
	if moved.is_empty():
		return {"error": reply("nowhere")}
	if placed.is_valid():
		placed.call(moved)
	return {"text": reply("placed", {"placed": ", ".join(PackedStringArray(moved.keys()))})}


## The library's props closest to what [param args] needs, in words: never the whole list.
func _library(args: Dictionary) -> Dictionary:
	var need := String(args.get("need", "")).strip_edges()
	if need.is_empty():
		return {"error": reply("need")}
	var said := ThingLibrary.found(need)
	if said.is_empty():
		return {"text": reply("library_none", {"need": need})}
	return {"text": reply("library_found", {"found": said})}


## A prop of the library by its name ([param args] `name`), pictured as built and written out as its text is.
func _look_kept(args: Dictionary) -> Dictionary:
	var e := ThingLibrary.read(String(args.get("name", "")).strip_edges())
	if e.is_empty():
		return {"error": reply("kept_none", {"name": String(args.get("name", ""))})}
	var t: Dictionary = (e["thing"] as Dictionary).duplicate(true)
	t.erase("name")
	var words := {"name": String(e["name"]), "line": String(e["line"]),
		"text": JSON.stringify({"thing": t, "materials": e["materials"]}, "  "), "pictured": PropStudio.can_see()}
	if not PropStudio.can_see():
		return {"text": reply("kept_seen", words)}
	var pics: Array = await PropStudio.views(e["thing"], e["materials"], String(e["hash"]), dir.path_join("kept"))
	words["pictured"] = not pics.is_empty()
	return {"text": reply("kept_seen", words), "images": _images(pics)}


## The pictures at [param paths] as the designer is shown them.
static func _images(paths: Array) -> Array:
	var out: Array = []
	for p: Variant in paths:
		var img := Image.load_from_file(String(p))
		if img != null:
			out.append(img)
	return out
