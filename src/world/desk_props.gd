extends PropSection
class_name DeskProps

## DeskProps - a desk on the Props card ([PropsCard]): the desk itself ([DeskMake], the Dispatch desk's too: its top's
## properties set here or rolled, kept in the rows' `top`, [method DeskRows.set_desk]), then an entry for each thing the scene
## builds on it ([method DeskRows.on_desk] - the mat among them - never a list worked out apart from it), pictured as it is on
## this desk ([method DeskLook.of]), its × taking it off; "+ Add a prop" opens the Dex on the desk's things
## not on it, each pictured as its role's own prop ([method DeskLook.spec_of]), Use setting it out. What is on it is the rows' own
## ([method DeskRows.set_thing]): until one changes, the desk's number chooses what is on it, and the first change keeps it.
## Handed to the panel by the format the rows are on ([LetterRows], [EpisodeDeskRows]).
##
## Each thing is a role ([PropMakes]): Choose… opens the Dex on every prop that may play it ([MakeShelf]). A thing opened in 3D is
## refined into versions (next/library.md): kept in the library on its first refine, and played on the desk by the version
## used ([method refined], [method DeskRows.set_make]) - Desk's own puts the role's own prop back. The books are pictured as they
## lie on this desk, closed in their stack ([method DeskLook.stacked]); opened in 3D, kept or refined, they are their book's make,
## the one an open book plays too ([BookMake]).

const GROUPS := [{"key": "the_desk", "label": "The desk",
	"tip": "The desk everything stands on. Open it to change what its top is made of, its color, its boards and edge, a pattern inlaid in it; Roll draws another."},
	{"key": "desk", "label": "On the desk",
	"tip": "What is on this desk. Until one is taken off or added the desk's number chooses them; the first change keeps them. Open one's picture to turn it in 3D and refine it."}]
const SHELVES := [{"key": "desk_things", "label": "A desk's things",
	"tip": "What a desk can hold and this one does not, each as the desk's number draws it."}]

## The desk itself's row ([DeskMake]).
const DESK := "part:desk"
## What each thing on the desk can be told on its entry: its turn about the upright, kept in the rows' `turns` ([method
## DeskRows.set_turn]); unset, the desk's number lays it.
const TURN := {"turn": {"label": "Turn", "type": "float", "min": 0.0, "max": 355.0, "step": 5.0, "default": 0.0,
	"blurb": "How it is turned about the upright, in degrees: 0 its front toward the writer. Unset, it lies as the desk's number lays it."}}

var desk: DeskRows
## Where kept props and their versions are, and every picture.
var library := LibraryProps.new()


func _init(rows: DeskRows) -> void:
	desk = rows
	library.seen_root = rows.seen_root


func groups() -> Array:
	return GROUPS


func rows() -> Array:
	var out: Array = [_desk_row()]
	var on := desk.on_desk()
	var makes := desk.desk_makes()
	for k in DeskLook.THINGS:
		if not String(k) in on:
			continue
		var row: Dictionary = DeskLook.THINGS[k]
		if String(k) == "mat":
			out.append(_mat_row())
			continue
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
		var turns := desk.thing_turns()
		out.append({"key": String(k), "name": String(p.get("name", DeskRows.thing_name(String(row["label"])))), "line": line,
			"tip": String(row["blurb"]), "fields": TURN, "values": {"turn": turns[k]} if turns.has(k) else {},
			"group": "desk", "picture": library.pictures.of(h, shown[1], shown[2]) if not h.is_empty() else null,
				"verbs": verbs,
			"remove_tip": "Take it off the desk. \"+ Add a prop\" sets it out again."})
	return out


func remove(key: String) -> String:
	if key == DESK:
		return "the desk stays: everything stands on it"
	if not DeskLook.THINGS.has(key):
		return "a desk sets out no such thing"
	desk.set_thing(key, false)
	return ""


func shelves() -> Array:
	return SHELVES


## The desk's things not on it, each as the desk's number draws it.
func offers() -> Array:
	var out: Array = []
	var on := desk.on_desk()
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
	if key == DESK:
		match verb:
			"roll":
				var spec := desk.desk_spec()
				var was := int(spec.get("seed", -1))
				spec["seed"] = Roll.fresh()
				while int(spec["seed"]) == was:
					spec["seed"] = Roll.fresh()
				desk.set_desk(spec)
				return ""
			"own":
				desk.set_desk({})
				return ""
		return "nothing here does that"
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
	if key == "mat":
		var v := _desk_values()
		var layer := DeskLook.mat_layer(desk.desk_seed())
		if layer.is_empty():
			return {}
		var m: Dictionary = await DeskMake.away(func() -> Dictionary: return DeskMake.mat_made(v, layer))
		return {} if m.is_empty() else {"node": m["node"], "box": m["size"], "size": PropStudio.size_text(m["size"])}
	if key == DESK:
		var v := _desk_values()
		var size := DeskLook.desk_size(desk.desk_seed())
		var made: Dictionary = await DeskMake.away(func() -> Dictionary: return DeskMake.made(v, size))
		return {} if made.is_empty() else {"node": made["node"], "box": made["size"], "size": PropStudio.size_text(made["size"])}
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


## The desk mat as its row: no prop of a role but a layer of the desk's top, pictured as it lies on a piece of the desk ([method
## DeskMake.mat_made]), its × taking it off.
func _mat_row() -> Dictionary:
	var row: Dictionary = DeskLook.THINGS["mat"]
	var layer := DeskLook.mat_layer(desk.desk_seed())
	var v := _desk_values()
	var size := "" if layer.is_empty() else "%d x %d cm" % [roundi(float(layer["size"][0])), roundi(float(layer["size"][1]))]
	return {"key": "mat", "name": DeskRows.thing_name(String(row["label"])), "line": size, "tip": String(row["blurb"]),
		"group": "desk", "picture": null if layer.is_empty() else library.pictures.of_made(DeskMake.mat_hash(v, layer),
			func() -> Dictionary: return await DeskMake.away(func() -> Dictionary: return DeskMake.mat_made(v, layer))),
		"verbs": [], "remove_tip": "Take it off the desk. \"+ Add a prop\" sets it out again."}


## A property of the desk itself set ([DeskMake]; null: back to the desk's own for it), kept in the rows' `top`.
func set_field(key: String, field: String, value: Variant) -> String:
	if field == "turn" and DeskLook.THINGS.has(key) and key != "mat":
		desk.set_turn(key, value)
		return ""
	if key != DESK or not DeskMake.TOP.has(field):
		return "nothing here is tuned"
	var spec := desk.desk_spec()
	if value == null:
		spec.erase(field)
	else:
		spec[field] = value
	desk.set_desk(spec)
	return ""


## The desk itself as its row: its top pictured as it is built alone ([method DeskMake.made]), its properties ([constant
## DeskMake.TOP]) each what the desk's number drew until set, Roll and Desk's own.
func _desk_row() -> Dictionary:
	var spec := desk.desk_spec()
	var v := _desk_values()
	var size := DeskLook.desk_size(desk.desk_seed())
	var verbs: Array = [{"key": "roll", "label": "Roll", "tip": "Another desk: every property you have not set drawn again."}]
	if not spec.is_empty():
		verbs.append({"key": "own", "label": "Desk's own", "tip": "Back to the desk its number draws, every property and all."})
	var set := spec.duplicate()
	set.erase("seed")
	return {"key": DESK, "name": "The desk", "line": DeskMake.top_line(v), "group": "the_desk",
		"tip": "The desk everything stands on: what its top is made of, its color, boards and edge, a pattern inlaid in it.",
		"picture": library.pictures.of_made(DeskMake.hash_of(v, size),
			func() -> Dictionary: return await DeskMake.away(func() -> Dictionary: return DeskMake.made(v, size))),
		"verbs": verbs, "fields": DeskMake.shown_for(spec, DeskLook.desk_own(desk.desk_seed()), DeskMake.TOP), "values": set,
		"remove_off": "The desk stays: everything stands on it."}


## The desk itself now: what the note set over what its number drew ([method DeskMake.values_of]).
func _desk_values() -> Dictionary:
	return DeskMake.values_of(desk.desk_spec(), DeskLook.desk_own(desk.desk_seed()))


## What on the desk throws light: each thing on it that burns or shines (its lamp, each kind of candle), by its role - only what
## stands there ([EnvironmentPart] shines each at its share).
func lit() -> Array:
	var out: Array = []
	for k in desk.desk_things():
		var row: Dictionary = DeskLook.THINGS.get(String(k), {})
		if bool(row.get("lit", false)) or bool(row.get("shines", false)):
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
