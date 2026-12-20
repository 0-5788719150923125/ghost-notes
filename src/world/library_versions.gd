extends PropVersions
class_name LibraryVersions

## LibraryVersions - the versions of the library's props, and refining one ([PropVersions], [ThingLibrary]).
## A prop is found by the hash of any of its versions, and one not in the library yet is kept on its first refine.
## Refining is a conversation with the prop's designer ([PropDesign], as every kind's is), begun on the version shown: each turn
## that leaves the prop changed is a new version, never used until a person chooses it - with the name and line it gives where the
## change made it something else, which the prop takes when that version is used ([method ThingLibrary.use_version]). One turn a
## prop at a time, any number of props at once, each running to its end whoever lets go of it ([PropRefining]); one given up adds
## nothing. A prop is never renamed while its designer is at work on it.

## The library whose props these are.
var library: LibraryProps


func _init(lib: LibraryProps) -> void:
	library = lib


func name_of(prop: Dictionary) -> String:
	if prop.is_empty():
		return ""
	var h := String(prop.get("hash", ""))
	if h.is_empty() and prop.get("thing") is Dictionary:
		h = ThingLibrary.hash_of(prop["thing"], prop.get("materials", {}) if prop.get("materials") is Dictionary else {})
	return String(library.kept_by_hash().get(h, ""))


func refinable(prop: Dictionary) -> bool:
	return prop.get("thing") is Dictionary and (prop["thing"] as Dictionary).get("parts") is Array \
		and not ((prop["thing"] as Dictionary)["parts"] as Array).is_empty()


func keep(prop: Dictionary, line := "") -> Dictionary:
	var already := name_of(prop)
	if not already.is_empty():
		return {"name": already}
	if not refinable(prop):
		return {"error": "it is built by code, not written as parts, so it cannot be refined"}
	if not Library.writable():
		return {"error": "this session is read-only"}
	var err := library.keep(prop["thing"], prop.get("materials", {}) if prop.get("materials") is Dictionary else {}, line)
	if not err.is_empty():
		return {"error": err}
	var name := name_of(prop)
	return {"name": name} if not name.is_empty() else {"error": "it could not be kept"}


func list(name: String) -> Array:
	var e := ThingLibrary.read(name)
	return ThingLibrary.versions_of(e).map(func(v: Dictionary) -> Dictionary:
		return {"note": String(v["note"]), "by": String(v["by"]), "made": int(v["made"]), "hash": String(v["hash"]),
			"name": ThingLibrary.name_of_version(e, v), "line": String(v["line"]) if not String(v["line"]).is_empty()
				else String(e.get("line", ""))})


func name_version(name: String, i: int, to: String) -> String:
	if not Library.writable():
		return "this session is read-only"
	if PropDesign.busy_on(name):
		return "its designer is at work on it"
	var vs := ThingLibrary.versions(name)
	var h := String((vs[i] as Dictionary)["hash"]) if i >= 0 and i < vs.size() else ""
	var err := ThingLibrary.name_version(name, i, to)
	library.refresh()
	if err.is_empty():
		_followed(name, h)
	return err


func used(name: String) -> int:
	return ThingLibrary.used_of(ThingLibrary.read(name))


func model(name: String, i: int, shown := Callable()) -> Dictionary:
	var vs := ThingLibrary.versions(name)
	if i < 0 or i >= vs.size():
		return {}
	var v: Dictionary = vs[i]
	if shown.is_valid():
		return await shown.call(v["thing"], v["materials"], String(v["hash"]))
	return await PropStudio.model(v["thing"], v["materials"], String(v["hash"]))


func draft_model(d: Dictionary, shown := Callable()) -> Dictionary:
	if shown.is_valid():
		return await shown.call(d["thing"], d["materials"], String(d["hash"]))
	var got := await PropStudio.model(d["thing"], d["materials"], String(d["hash"]))
	# (a draft is no version yet: as large in life as the one it is drawn from)
	if not got.is_empty():
		got["size"] = Measure.sides(PropStudio.size_text(got["box"]), float(d.get("unit", ThingLibrary.LIFE)))
	return got


func draft(name: String) -> Dictionary:
	var design := PropDesign.of(name)
	if not design.busy() or design.shown.is_empty():
		return {}
	var vs := ThingLibrary.versions(name)
	var from := String((vs[design.from] as Dictionary)["hash"]) if design.from >= 0 and design.from < vs.size() else ""
	return design.shown.merged({"unit": ThingLibrary.unit_of(from)})


func use(name: String, i: int) -> String:
	if not Library.writable():
		return "this session is read-only"
	if PropDesign.busy_on(name):
		return "its designer is at work on it"
	var vs := ThingLibrary.versions(name)
	var h := String((vs[i] as Dictionary)["hash"]) if i >= 0 and i < vs.size() else ""
	var err := ThingLibrary.use_version(name, i)
	library.refresh()
	if err.is_empty():
		_followed(name, h)
	return err


## [param name] renamed (the version of hash [param h] used, or named) told to what is under way for it, and its design let go:
## its conversation moved with its folder, and is found there by its new name.
func _followed(name: String, h: String) -> void:
	var now := ThingLibrary.kept_as(h) if not h.is_empty() else ""
	if now.is_empty() or now == name:
		return
	PropRefining.renamed(name, now)
	PropDesign.forget(name)


func refine_toggle(name: String, from: int, scene: Dictionary, host: Node, button: BaseButton = null) -> bool:
	var d := PropDesign.of(name)
	d.open_on(from, scene)
	return d.toggle(host, button)


func refine_open(name: String) -> bool:
	return PropDesign.open_now(name)


func refining_from(name: String) -> int:
	return PropDesign.of(name).from if PropDesign.busy_on(name) else -1


func refine_from(name: String, from: int, scene: Dictionary) -> void:
	PropDesign.of(name).open_on(from, scene)


func refine_fold(name: String) -> void:
	if PropDesign.open_now(name):
		PropDesign.of(name).window.fold()


func refine(name: String, from: int, direction: String, pick: Dictionary, told: Callable, scene := {}, noted := "") -> Dictionary:
	if direction.strip_edges().is_empty():
		return {"error": "say what to change first"}
	if not Library.writable():
		return {"error": "this session is read-only"}
	var d := PropDesign.of(name)
	if d.busy():
		return {"error": "it is being refined already"}
	d.open_on(from, scene)
	var err := d.ask(direction, pick, noted)
	if not err.is_empty():
		return {"error": err}
	while d.busy():
		if told.is_valid() and not d.doing.is_empty():
			told.call(d.doing)
		await PropStudio.tree().process_frame
	return d.came if not d.came.is_empty() else {"error": d.error if not d.error.is_empty() else "nothing came of it"}


## What an agent is shown of the prop it answered ([param thing] of [param materials], called [param name], written as
## [param direction] asked), built: `{system, prompt, images, dir}` for its job - pictures of it in [param dir] (taken by
## [param views] where its scene dresses it, else [method PropStudio.views]) and what was measured of it ([method
## PropStudio.adrift]) - or {} where it builds nothing or there is nothing to show: a prop first designed ([RoleDesign]), looked
## at once before it is kept (a refine's designer renders its own, [PropTools]). [param chosen]: it is a library prop the
## designer chose to play the part as it is, looked at before it is committed to.
static func shown(name: String, line: String, thing: Dictionary, materials: Dictionary, direction: String, dir: String,
	views := Callable(), chosen := false) -> Dictionary:
	var t := thing.duplicate(true)
	t["name"] = name
	var made := ThingLibrary.sanitized({"name": name, "thing": t, "materials": materials, "line": line})
	if made.is_empty():
		return {}
	var pics: Array = await views.call(made["thing"], made["materials"], String(made["hash"]), dir) if views.is_valid() \
		else await PropStudio.views(made["thing"], made["materials"], String(made["hash"]), dir)
	var adrift := await PropStudio.adrift(made["thing"], made["materials"], String(made["hash"]))
	if pics.is_empty() and adrift.is_empty():
		return {}
	var p := made_prompt(name, made["thing"], made["materials"], direction, not pics.is_empty(), adrift, chosen)
	return {"system": String(p["system"]), "prompt": String(p["prompt"]), "dir": dir, "images": _labeled(pics, {})}


## What an agent is asked of the prop it answered, built ([method shown]): `{system, prompt}`. [param pictured]: pictures
## of it as built come with it; [param adrift] what was measured of it ([method Props.adrift]).
static func made_prompt(name: String, thing: Dictionary, materials: Dictionary, direction: String, pictured: bool,
	adrift: PackedStringArray, chosen := false) -> Dictionary:
	var t := thing.duplicate(true)
	t.erase("name")
	var working := Props.played(thing.get("parts", []) if thing.get("parts") is Array else [])
	var vars := {"name": name, "spec": JSON.stringify({"thing": t, "materials": materials}, "  "),
		"direction": direction.strip_edges(), "props": Props.describe(working), "max_parts": Props.MAX_PARTS, "cardless": true,
		"tools": false, "pictured": pictured, "working": working, "ornaments": OrnamentLibrary.listing(),
		"textures": OrnamentLibrary.listing(OrnamentLibrary.TEXTURE), "has_adrift": not adrift.is_empty(),
		"adrift": "\n".join(PackedStringArray(Array(adrift).map(func(l: String) -> String: return "- " + l))),
		"chosen": chosen, "made": not chosen}
	return {"system": Rules.say("table/prop_refiner.made_system", vars), "prompt": Rules.say("table/prop_refiner.made", vars)}


## The answer kept once the agent has looked at what [param first] built: [param again] where it gives a prop (what it put
## right, with the name and line the first gave where it leaves them out), else [param first] - it was built as meant, or the
## agent gave no answer.
static func put_right(first: String, again: String) -> String:
	var fixed: Variant = WrittenJson.read(again)
	if thing_in(again).is_empty() or not (fixed is Dictionary):
		return first
	var d: Dictionary = fixed if (fixed as Dictionary).get("thing") is Dictionary else {"thing": fixed}
	var was: Variant = WrittenJson.read(first)
	if was is Dictionary and (was as Dictionary).get("thing") is Dictionary:
		for k: Variant in ["name", "line", "place", "places"]:
			if (was as Dictionary).has(k) and not d.has(k):
				d[k] = (was as Dictionary)[k]
		if not (d.get("materials") is Dictionary) and (was as Dictionary).get("materials") is Dictionary:
			d["materials"] = (was as Dictionary)["materials"]
	return JSON.stringify(d)


## The prop an agent's answer [param text] gives: `{thing, materials, name, line}` - its thing with the scale of [param was]
## (the version refined) kept where it leaves it out, and the name and line it gives - or `{error}` where it is no prop.
static func answered(text: String, was: Dictionary = {}) -> Dictionary:
	var got: Variant = WrittenJson.read(text)
	if not (got is Dictionary):
		return {"error": "the agent's answer is not a prop"}
	var d: Dictionary = got
	var thing: Dictionary = d["thing"] if d.get("thing") is Dictionary else d
	if not (thing.get("parts") is Array):
		return {"error": "the agent's answer has no parts"}
	thing = thing.duplicate(true)
	thing.erase("materials")
	if was.has("scale") and not thing.has("scale"):
		thing["scale"] = was["scale"]
	return {"thing": thing, "materials": d["materials"] if d.get("materials") is Dictionary else {},
		"name": String(d["name"]).strip_edges() if d.get("thing") is Dictionary and d.get("name") is String else "",
		"line": String(d["line"]).strip_edges() if d.get("line") is String else ""}


## The pictures a refine is shown, each labeled (rules/table/prop_refiner.md's `pictured`): the prop's own (from the front, the
## side, above) and the scene's ([param seen] `views`: from the viewer's eye, the side of the thing, above it).
static func _labeled(pics: Array, seen: Dictionary) -> Array:
	var out: Array = []
	for path: Variant in pics + (seen.get("views", []) as Array):
		var label := Rules.say("table/prop_refiner.pictured", {String(path).get_file().get_basename(): true})
		out.append({"path": String(path), "label": label if not label.is_empty() else Rules.say("table/prop_refiner.picture")})
	return out


## The places an agent's answer [param text] gives put in [param scene] ([method PropSection.scene_of]): its own (`place`) and
## those of the scene's other things it moved (`places`: a thing's name -> its place). `{place, moved}` - `moved` every thing
## placed, by its name (its own under the scene's `role`) - or `{error}` where one could not be (a name the scene has not). {}
## where it gives none.
static func apply_places(text: String, scene: Dictionary) -> Dictionary:
	var got: Variant = WrittenJson.read(text)
	if not (got is Dictionary) or scene.is_empty():
		return {}
	var d: Dictionary = got
	var own := String(scene.get("role", ""))
	var names: Array = ((scene["roles"] as Callable).call() as Array).map(func(r: Dictionary) -> String: return String(r["role"]))
	var out := {"moved": {}}
	var others: Dictionary = d["places"] if d.get("places") is Dictionary else {}
	for k: Variant in others:
		var nm := String(k)
		if not (others[k] is Dictionary):
			continue
		if not names.has(nm):
			return {"error": "the scene has no %s to place" % nm}
		var err := String((scene["place"] as Callable).call(others[k])) if nm == own \
			else String((scene["place_role"] as Callable).call(nm, others[k]))
		if not err.is_empty():
			return {"error": err}
		out["moved"][nm] = others[k]
		if nm == own:
			out["place"] = others[k]
	if d.get("place") is Dictionary:
		var err2 := String((scene["place"] as Callable).call(d["place"]))
		if not err2.is_empty():
			return {"error": err2}
		out["place"] = d["place"]
		out["moved"][own if not own.is_empty() else "it"] = d["place"]
	return out if not (out["moved"] as Dictionary).is_empty() else {}


## The prop an agent's answer [param text] gives (its `thing`, or the answer itself where it has parts), {} where it gives none.
static func thing_in(text: String) -> Dictionary:
	var got: Variant = WrittenJson.read(text)
	if not (got is Dictionary):
		return {}
	var d: Dictionary = got
	if d.get("thing") is Dictionary:
		return d["thing"]
	return d if d.get("parts") is Array else {}


func stop(name: String) -> void:
	if PropDesign.busy_on(name):
		PropDesign.of(name).stop()


func busy(name: String) -> bool:
	return PropRefining.busy(name) or PropDesign.busy_on(name)
