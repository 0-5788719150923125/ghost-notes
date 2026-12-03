extends PropSection
class_name DeskProps

## DeskProps - what is on a desk, on the Props card ([PropsCard]): an entry for each thing on it ([constant DeskLook.THINGS]),
## pictured as it is on this desk ([method DeskLook.of]), its × taking it off; "+ Add a prop" opens the Dex on the desk's things
## not on it, each pictured as its role's own prop ([method DeskLook.spec_of]), Use setting it out. What is on it is the rows' own
## ([method DeskRows.set_thing]): until one changes, the desk's number chooses what is on it, and the first change keeps it.
## Handed to the panel by the format the rows are on ([LetterRows], [EpisodeDeskRows]).
##
## Each thing is a role ([PropMakes]): Choose… opens the Dex on every prop that may play it ([MakeShelf]). A thing opened in 3D is
## refined into versions (next/library.md): kept in the library on its first refine, and played on the desk by the version
## used ([method refined], [method DeskRows.set_make]) - Desk's own puts the role's own prop back. The books are pictured as they
## lie on this desk, closed in their stack ([method DeskLook.stacked]); opened in 3D, kept or refined, they are their book's make,
## the one an open book plays too ([BookMake]).

const GROUPS := [{"key": "desk", "label": "On the desk",
	"tip": "What is on this desk. Until one is taken off or added the desk's number chooses them; the first change keeps them. Open one's picture to turn it in 3D and refine it."}]
const SHELVES := [{"key": "desk_things", "label": "A desk's things",
	"tip": "What a desk can hold and this one does not, each as the desk's number draws it."}]

var desk: DeskRows
## Where kept props and their versions are, and every picture.
var library := LibraryProps.new()


func _init(rows: DeskRows) -> void:
	desk = rows
	library.seen_root = rows.seen_root


func groups() -> Array:
	return GROUPS


func rows() -> Array:
	var out: Array = []
	var on := desk.desk_things()
	var makes := desk.desk_makes()
	for k in DeskLook.THINGS:
		if not String(k) in on:
			continue
		var row: Dictionary = DeskLook.THINGS[k]
		var p := prop_of(String(k))
		var shown := _shown(String(k), p)
		var h := String(shown[0])
		var line := library.pictures.size_of(h)
		if bool(row.get("lit", false)):
			line = "it burns" if line.is_empty() else line + " - it burns"
		var verbs: Array = []
		if PropMakes.ROLES.has(k):
			verbs.append({"key": "choose", "label": "Choose…", "opens": true,
				"tip": "Pick another to play this thing, from your library or the desk's own."})
		if makes.has(k):
			verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the desk's own."})
		out.append({"key": String(k), "name": String(p.get("name", DeskRows.thing_name(String(row["label"])))), "line": line,
			"tip": String(row["blurb"]),
			"group": "desk", "picture": library.pictures.of(h, shown[1], shown[2]) if not h.is_empty() else null,
				"verbs": verbs,
			"remove_tip": "Take it off the desk. \"+ Add a prop\" sets it out again."})
	return out


func remove(key: String) -> String:
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	desk.set_thing(key, false)
	return ""


func shelves() -> Array:
	return SHELVES


## The desk's things not on it, each as the desk's number draws it.
func offers() -> Array:
	var out: Array = []
	var on := desk.desk_things()
	for k in DeskLook.THINGS:
		if String(k) in on:
			continue
		var p := prop_of(String(k))
		var h := String(_shown(String(k), p)[0])
		out.append({"key": String(k),
			"name": String(p.get("name", DeskRows.thing_name(String((DeskLook.THINGS[k] as Dictionary)["label"])))),
			"line": library.pictures.size_of(h), "shelf": "desk_things",
				"tip": String((DeskLook.THINGS[k] as Dictionary)["blurb"]),
			"picture": library.pictures.image(h) if not h.is_empty() else null})
	return out


func adds() -> Dictionary:
	return {"label": "+ Add a prop", "verb": "Use", "tip": "Set it out on the desk, placed by the desk's number."}


func add(key: String) -> String:
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	desk.set_thing(key, true)
	return ""


func set_on(key: String, on: bool) -> String:
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	desk.set_thing(key, on)
	return ""


func act(key: String, verb: String) -> String:
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	if verb == "own":
		desk.set_make(key, {})
		return ""
	return "nothing here does that"


func choices(key: String) -> PropSection:
	if not DeskLook.THINGS.has(key) or not PropMakes.ROLES.has(key):
		return null
	return MakeShelf.of(key, 0, library, desk, func() -> Dictionary: return desk.desk_makes().get(key, {}) as Dictionary)


func prop_of(key: String) -> Dictionary:
	if not DeskLook.THINGS.has(key):
		return {}
	var kept := String((desk.desk_makes().get(key, {}) as Dictionary).get("kept", ""))
	if not kept.is_empty():
		var e := ThingLibrary.read(kept)
		# (one that cannot play the role - a book's needs - is not what the desk lays: its own is)
		if not e.is_empty() and (not PropMakes.ROLES.has(key) or PropMakes.fits(key, e["thing"])):
			return {"name": kept, "thing": e["thing"], "materials": e["materials"], "hash": String(e["hash"])}
	var sp := _own(key)
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": DeskRows.thing_name(String((DeskLook.THINGS[key] as Dictionary)["label"])), "thing": sp[1],
		"materials": sp[2],
		"hash": String(sp[0])}


## The props of rows or offers [param keys] as they are pictured ([method _shown]).
func pictured(keys: Array) -> Array:
	var out: Array = []
	for k in keys:
		var shown := _shown(String(k), prop_of(String(k)))
		if not String(shown[0]).is_empty():
			out.append(shown)
	return out


func picture(key: String) -> Variant:
	var h := String(_shown(key, prop_of(key))[0])
	return library.pictures.image(h) if not h.is_empty() else null


## Thing [param key]'s prop [param p] ([method prop_of]) as it is pictured, `[hash, thing, materials]`: a stack's make laid closed
## as this desk lays it ([method DeskLook.stacked]), worked out once; any other as it is.
func _shown(key: String, p: Dictionary) -> Array:
	if p.is_empty():
		return ["", {}, {}]
	if not (DeskLook.THINGS.get(key, {}) as Dictionary).has("stack"):
		return [String(p["hash"]), p["thing"], p["materials"]]
	var kept := String(p["name"]) == String((desk.desk_makes().get(key, {}) as Dictionary).get("kept", ""))
	var seed := desk.desk_seed()
	return made_once("shown|%s|%s|%d|%s" % [key, String(p["hash"]), seed, kept], func() -> Array:
		var st := DeskLook.stacked(key, p["thing"], p["materials"], seed, kept)
		return PropMakes.written({"thing": (st["things"] as Array)[0], "materials": st["materials"]}))


func model_of(key: String) -> Dictionary:
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## What on the desk throws light: its lamp where its light has it on, and each kind of candle on it ([DeskPart] reads their
## shares).
func lit() -> Array:
	var out: Array = [{"key": "lamp", "name": "The desk lamp"}] if desk.lamp_on() else []
	for k in desk.desk_things():
		if bool((DeskLook.THINGS.get(String(k), {}) as Dictionary).get("lit", false)):
			out.append({"key": String(k), "name": DeskRows.thing_name(String((DeskLook.THINGS[k] as Dictionary)["label"]))})
	return out


func versions_of() -> PropVersions:
	return library.versions_of()


## A thing refined is played on the desk by the prop kept from it, whichever of its versions is used ([method
## PropMakes.choose_kept]: a desk thing's role works no face, so any make plays it).
func refined(key: String, name: String) -> String:
	if not DeskLook.THINGS.has(key):
		return ""
	var r := PropMakes.choose_kept(key, name, desk.desk_makes().get(key, {}))
	if bool(r["changed"]):
		desk.set_make(key, r["choice"])
	return String(r["why"])


func pictures_from() -> Object:
	return library.pictures


func settle() -> void:
	if library != null:
		library.settle()


## Thing [param kind] as the desk's own: its role's prop as written ([method PropMakes.spec]) - plain data its picture, its 3D
## view and Keep take, never the thing as the desk built it (made safe once, it is not made safe again): `[hash, thing,
## materials]`, worked out once.
func _own(kind: String) -> Array:
	return made_once(kind, func() -> Array: return PropMakes.written(PropMakes.spec(kind, {}, desk.desk_seed())))
