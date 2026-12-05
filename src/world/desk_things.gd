extends PropSection
class_name DeskThings

## DeskThings - the things a desk sets out ([constant DeskLook.THINGS]) on the Dex's shelf: each its role's own prop, shipped in
## data/props ([PropMakes]), to look at in 3D and keep in the library, where a set dresser and any scene can use it. A desk's mat
## lies under its pad, never on its own, and is not offered.

const SHELVES := [{"key": "desk_things", "label": "Desk things", "tip": "What a desk sets out - mugs, pencils, books, candles - each as the desk comes with it. Open one and Keep it to use it anywhere."}]

## Where the pictures come from, and where a kept one goes.
var library := LibraryProps.new()


func shelves() -> Array:
	return SHELVES


func offers() -> Array:
	var out: Array = []
	var kept := library.kept_by_hash()
	for k: Variant in _kinds():
		var sp := _spec(String(k))
		var h := String(sp[0])
		var as_kept := String(kept.get(h, ""))
		var row: Dictionary = DeskLook.THINGS[k]
		var line := library.pictures.size_of(h)
		if not as_kept.is_empty():
			line = "in your library as %s" % as_kept + (" - " + line if not line.is_empty() else "")
		out.append({"key": "desk:" + String(k), "name": DeskRows.thing_name(String(row["label"])), "line": line,
			"shelf": "desk_things", "tip": String(row["blurb"]), "picture": library.pictures.image(h)})
	return out


## A desk's thing is said, kept, to be what the desk's row says it is - a stack's, what its one make is ([BookMake]).
func keep_line(key: String) -> String:
	if not key.begins_with("desk:") or not DeskLook.THINGS.has(key.substr(5)):
		return ""
	var row: Dictionary = DeskLook.THINGS[key.substr(5)]
	return String(PropMakes.own_of(key.substr(5)).get("line", row["blurb"])) if row.has("stack") else String(row["blurb"])


func prop_of(key: String) -> Dictionary:
	if not key.begins_with("desk:") or not _kinds().has(key.substr(5)):
		return {}
	var sp := _spec(key.substr(5))
	if (sp[1] as Dictionary).is_empty():
		return {}
	return {"name": DeskRows.thing_name(String((DeskLook.THINGS[key.substr(5)] as Dictionary)["label"])), "thing": sp[1],
		"materials": sp[2], "hash": String(sp[0])}


func model_of(key: String) -> Dictionary:
	var p := prop_of(key)
	if p.is_empty():
		return {}
	return await PropStudio.model(p["thing"], p["materials"], String(p["hash"]))


func versions_of() -> PropVersions:
	return library.versions_of()


func pictures_from() -> Object:
	return library.pictures


func settle() -> void:
	library.settle()


## The kinds offered: every thing a desk sets out but its mat.
static func _kinds() -> Array:
	return DeskLook.THINGS.keys().filter(func(k: String) -> bool: return not bool((DeskLook.THINGS[k] as Dictionary).get("layer", false)))


## Kind [param kind] as its role's own prop is written, worked out once: `[hash, thing, materials]`.
func _spec(kind: String) -> Array:
	return made_once(kind, func() -> Array: return PropMakes.written(PropMakes.spec(kind, {}, 0)))
