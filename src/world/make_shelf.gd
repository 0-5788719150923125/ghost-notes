extends PropSection
class_name MakeShelf

## MakeShelf - the makes that may play one role on the Dex ([PropMakes]): the role's own (the prop it is shipped as), and every
## prop kept or seen ([LibraryProps]) that has the faces the scene shows something on, the Dex first filtered by the role's words.
## Use hands the one picked to the scene, which keeps the choice; a seen prop is held as a draft first, so the choice can name it
## - kept only by a person's Keep in the 3D view. The one chosen now says so.
##
## A scene that says the show the role stands in ([member show]) offers a new make too: described in a few words, designed by an
## agent for the role ([method RoleDesign.role_row]: told and held to what the scene works on it), kept in the library and used.
##
## A role with no prop of its own (the desk, drawn from its properties) is the scene's to build: the scene says how ([member
## own_made]), and its own is pictured and turned as built.

const SHELVES := [
	{"key": "drawn", "label": "Its own", "tip": "The part's own make: the one the scene comes with."},
	{"key": "kept_makes", "label": "Kept props",
		"tip": "The props in your library: any can play the part, made the size it wants."},
	{"key": "seen_makes", "label": "Seen props",
		"tip": "Every prop a set dresser has made: any can play the part. Keep one in its 3D view to have it in your library."},
]

## The role chosen for ([constant PropMakes.ROLES]).
var role: String
## Where the kept and seen props, and every picture, come from.
var library: LibraryProps
## The show the role stands in, as a designer is told it: where it is said, a new make may be designed for the role
## ([method designs]).
var show := ""
## The role's own make where the scene builds it rather than a prop: `{hash, maker, line}` - `maker` `() -> {node, size}`, awaited
## ([method PropPictures.of_made]), `hash` its picture's name, `line` what it is in a few words. {} where its own is a prop.
var own_made := {}
var _seed: int
var _chosen: Callable            # (choice: Dictionary) -> String: "" done, else why not
var _current: Callable           # () -> Dictionary: the choice as it stands


## The makes of [param r] for a scene whose own number for it is [param seed], from [param lib]: [param chosen] takes the one
## picked, [param current] says the one chosen now.
func _init(r: String, seed: int, lib: LibraryProps, chosen: Callable, current: Callable) -> void:
	role = r
	_seed = seed
	library = lib
	_chosen = chosen
	_current = current


## The makes of role [param r] for a scene's Props card, on its Choose…: [param format] keeps the one picked (its `choose(role,
## choice) -> String`, "" done), [param current] says the one chosen now, [param seed] the scene's own number for it. Null where
## there is no rows or no role.
static func of(r: String, seed: int, lib: LibraryProps, rows: Object, current: Callable) -> MakeShelf:
	if rows == null or r.is_empty():
		return null
	return MakeShelf.new(r, seed, lib, func(choice: Dictionary) -> String: return String(rows.call("choose", r, choice)), current)


func title() -> String:
	return String((PropMakes.ROLES.get(role, {}) as Dictionary).get("label", role))


func find() -> String:
	return String((PropMakes.ROLES.get(role, {}) as Dictionary).get("find", ""))


func file_kind() -> Dictionary:
	return {}


func shelves() -> Array:
	return SHELVES


func offers() -> Array:
	var now := key_of(_current.call() as Dictionary)
	var out: Array = []
	var tip := String((PropMakes.ROLES.get(role, {}) as Dictionary).get("blurb", ""))
	for k: Variant in _draw_keys():
		var built := _built(String(k))
		var h := built if not built.is_empty() else String(_draw(String(k))[0])
		out.append({"key": k, "name": PropMakes.name_of(role, choice_of(String(k))),
			"line": String(own_made.get("line", "")) if not built.is_empty() else library.pictures.size_of(h),
			"shelf": "drawn", "tip": tip, "picture": library.pictures.image(h), "verbs": _now(now == k)})
	var held := library.held_by_hash()
	for o: Variant in library.offers():
		var od: Dictionary = o
		var shelf := String(od["shelf"])
		if shelf != "kept" and shelf != "seen":
			continue
		# a make the scene could not work - its faces, its named parts and points - is never offered
		var row: Dictionary = PropMakes.ROLES.get(role, {})
		if not ((row.get("faces", []) as Array).is_empty() and (row.get("needs", {}) as Dictionary).is_empty()) \
				and not PropMakes.fits(role, library.prop_of(String(od["key"])).get("thing", {})):
			continue
		var as_kept := String(od["key"]).substr(5) if shelf == "kept" \
			else String(held.get(String(library.prop_of(String(od["key"])).get("hash", "")), ""))
		var m := od.duplicate()
		m["shelf"] = "kept_makes" if shelf == "kept" else "seen_makes"
		m["named"] = false
		m["verbs"] = _now(not as_kept.is_empty() and now == "kept:" + as_kept)
		out.append(m)
	return out


func designs() -> Dictionary:
	if show.is_empty():
		return {}
	var noun := title().to_lower().trim_prefix("the ").trim_prefix("a ")
	return {"label": "New %s…" % noun,
		"tip": "Describe one: an agent designs it to play %s here, it is kept in your library and used." % title().to_lower(),
		"hint": "What it is, what it is made of, how large."}


## A make of the role designed from [param words] ([method RoleDesign.design]), kept in the library and used here.
func design(words: String, pick: Dictionary, told: Callable) -> String:
	var key := "make %s %d" % [role, get_instance_id()]
	if RoleDesign.running.has(key):
		return "one is being designed already"
	var box := {}
	var run := func() -> void:
		box["got"] = await RoleDesign.design(key, role, show, pick, [], {}, RoleDesign.role_row(role, words))
	run.call()
	while not box.has("got"):
		if told.is_valid() and RoleDesign.running.has(key):
			told.call(String((RoleDesign.running[key] as Dictionary).get("line", "")))
		await PropStudio.tree().process_frame
	var got: Dictionary = box["got"]
	if not got.has("name"):
		return String(got.get("error", "it could not be designed"))
	var name := String(got["name"])
	var e := ThingLibrary.read(name)
	if not e.is_empty() and bool(e.get("draft", false)):
		var err := ThingLibrary.mark_kept(name, String(e.get("line", "")))
		if not err.is_empty():
			return err
	library.refresh()
	return _chosen.call({"kept": name})


func stop_design() -> void:
	RoleDesign.stop("make %s %d" % [role, get_instance_id()])


func adds() -> Dictionary:
	var noun := title().to_lower()
	return {"label": "Use", "verb": "Use", "tip": "Use it as %s here." % noun}


func add(key: String) -> String:
	if key.begins_with("seen:"):
		var p := library.prop_of(key)
		if p.is_empty():
			return "that prop is gone"
		# a seen one plays the part as a draft: chosen is not kept, which is a person's Keep in the 3D view
		var name := String(library.held_by_hash().get(String(p["hash"]), ""))
		if name.is_empty():
			var err := library.keep(p["thing"], p["materials"], "", true)
			if not err.is_empty():
				return err
			name = String(library.held_by_hash().get(String(p["hash"]), ""))
		if name.is_empty():
			return "it could not be held"
		return _chosen.call({"kept": name})
	if not key.begins_with("kept:") and not _draw_keys().has(key):
		return "nothing here is called that"
	return _chosen.call(choice_of(key))


func prop_of(key: String) -> Dictionary:
	if key == "own":
		var d := _draw(key)
		if (d[1] as Dictionary).is_empty():
			return {}
		return {"name": PropMakes.name_of(role, choice_of(key)), "thing": d[1], "materials": d[2], "hash": String(d[0])}
	return library.prop_of(key)


func model_of(key: String) -> Dictionary:
	if not _built(key).is_empty():
		var made: Dictionary = await (own_made["maker"] as Callable).call()
		return {} if made.is_empty() else {"node": made["node"], "box": made["size"], "size": PropStudio.size_text(made["size"])}
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


func pictured(keys: Array) -> Array:
	var out := super(keys)
	for k: Variant in keys:
		var h := _built(String(k))
		if not h.is_empty():
			out.append([h, own_made["maker"], null])
	return out


func picture(key: String) -> Variant:
	var h := _built(key)
	return library.pictures.image(h) if not h.is_empty() else super(key)


func versions_of() -> PropVersions:
	return library.versions_of()


func pictures_from() -> Object:
	return library.pictures


## The choice offer [param key] stands for: the scene's own or a kept prop.
func choice_of(key: String) -> Dictionary:
	if key.begins_with("kept:"):
		return {"kept": key.substr(5)}
	return {}


## The offer that stands for [param choice] ([method choice_of] the other way).
static func key_of(choice: Dictionary) -> String:
	if choice.has("kept"):
		return "kept:" + String(choice["kept"])
	return "own"


func _draw_keys() -> Array:
	# (a role whose makes are all designed has no own to offer)
	return [] if bool((PropMakes.ROLES.get(role, {}) as Dictionary).get("designed", false)) \
		and PropMakes.own_of(role).is_empty() else ["own"]


## The name offer [param key]'s picture goes by where the scene builds it ([member own_made]): "" for a prop's, pictured by what
## it is written as.
func _built(key: String) -> String:
	return String(own_made.get("hash", "")) if key == "own" and String(_draw(key)[0]).is_empty() else ""


## Draw [param key] as written, worked out once: `[hash, thing, materials]`.
func _draw(key: String) -> Array:
	return made_once(key, func() -> Array: return PropMakes.written(PropMakes.spec(role, choice_of(key), _seed)))


## The verbs of an offer: the one chosen now says so.
static func _now(chosen: bool) -> Array:
	return [{"key": "chosen", "label": "Chosen", "off": true, "tip": "Chosen now."}] if chosen else []
