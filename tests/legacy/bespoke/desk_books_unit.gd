extends "res://tests/unit_ok_case.gd"

## desk_books_unit - the desk's closed books ([method SetStock.stacked]) are the open book's make, with no tree: the bound book's
## parts and materials, laid closed and piled ([Folded], [Stacked]), drawn the same for the same seed and otherwise for another; a
## kept make plays them, worn as kept on the top book (control: the role's own wears none of it), and a kept make that does not
## fold lies as it is.
##
##   a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=desk_books_unit`)


func _init() -> void:
	var own := PropMakes.own_of("bound_book")
	var thing: Dictionary = own["thing"]
	var mats: Dictionary = own["materials"]
	_desk(thing, mats)
	print("desk_books_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## The desk's books, its own and a kept make's.
func _desk(thing: Dictionary, mats: Dictionary) -> void:
	var a := _books(DressedTop.of("desk", 7, {"things": ["books"]}))
	var b := _books(DressedTop.of("desk", 7, {"things": ["books"]}))
	var c := _books(DressedTop.of("desk", 8, {"things": ["books"]}))
	var am: Dictionary = a.get("materials", {})
	_ok(not a.is_empty() and am.has("page edges") and am.keys().any(func(k: String) -> bool: return k.begins_with("book cloth"))
		and _shaped((a["thing"] as Dictionary)["parts"]) % _shaped(thing["parts"]) == 0,
		"the desk's books are the bound book's make, its parts and materials (%s)" % str(am.keys()))
	_ok(str(a) == str(b) and str(a) != str(c), "the same desk lays the same books, another desk others")
	var kept: Dictionary = mats.duplicate(true)
	kept["book cloth"] = (kept["book cloth"] as Dictionary).merged({"color": "#1d7a3a", "texture": "pitted"}, true)
	var mine := DressedTop.stock("desk").stacked("books", thing, kept, 7, true)
	var theirs := DressedTop.stock("desk").stacked("books", thing, mats, 7, false)
	var mm: Dictionary = mine["materials"]
	var worn := true
	for k: Variant in mm:
		if String(k).begins_with("book cloth") and String((mm[k] as Dictionary).get("texture", "")) != "pitted":
			worn = false
	_ok(String((mm["book cloth"] as Dictionary)["color"]) == "#1d7a3a" and _uses(mine["things"][0], "book cloth") and worn,
		"a kept make plays the desk's books: worn as kept on the top book, its texture on every book (%s)" % str(mm.keys()))
	_ok(not _uses(theirs["things"][0], "book cloth"),
		"control: the role's own make dresses every book in a cloth of its own")
	var box := {"name": "a box", "parts": [{"shape": "box", "size": [5.0, 1.0, 5.0], "material": "m", "name": "block right"}]}
	_ok(DressedTop.stock("desk").stacked("books", box, {}, 7, true)["things"] == [box],
		"one that does not fold lies as it is")


## The desk's books in [param look]: `{thing, materials}`.
func _books(look: Dictionary) -> Dictionary:
	for t: Variant in look.get("things", []):
		if String((t as Dictionary)["kind"]) == "books":
			return {"thing": t["thing"], "materials": t["materials"]}
	return {}


## How many shaped parts [param parts] (made safe) and their groups hold.
func _shaped(parts: Array) -> int:
	var n := 0
	for p: Variant in parts:
		n += _shaped((p as Dictionary)["parts"]) if (p as Dictionary).has("parts") else 1
	return n


## Whether a part of [param thing] (as written) or its groups is of material [param m].
func _uses(thing: Dictionary, m: String) -> bool:
	for p: Variant in thing.get("parts", []):
		if String((p as Dictionary).get("material", "")) == m or ((p as Dictionary).get("parts") is Array
				and _uses(p, m)):
			return true
	return false
