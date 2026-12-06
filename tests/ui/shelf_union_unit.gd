extends "res://tests/unit_ok_case.gd"

## shelf_union_unit - several sections' offers on one shelf ([ShelfUnion]): every offer of each section listed on the union's one
## shelf under its section's number, and whatever is asked of an offer (a verb, its picture, a rename, Use) asked of the section
## it came from with its own key; New… asked of the section that designs; a shelf not given is the first section's. Controls: a
## key with no section's number, or a number past the last, reaches no section.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=shelf_union_unit`)


class Stub extends ShelfSection:
	var keys: Array = []
	var asked: Array = []
	var designing := false

	func _init(k: Array, designs_too := false) -> void:
		keys = k
		designing = designs_too

	func shelves() -> Array:
		return [{"key": "mine", "label": "Mine", "tip": ""}]

	func offers() -> Array:
		return keys.map(func(k: String) -> Dictionary: return {"key": k, "name": k, "shelf": "somewhere"})

	func act(key: String, verb: String) -> String:
		asked.append("%s %s" % [verb, key])
		return ""

	func picture(key: String) -> Variant:
		return "picture of " + key

	func designs() -> Dictionary:
		return {"label": "New…"} if designing else {}


func _init() -> void:
	var a := Stub.new(["kept:mug", "kept:pen"])
	var b := Stub.new(["desk:lamp"], true)
	var shelf := {"key": "props", "label": "Props", "tip": ""}
	var u := ShelfUnion.new([a, b], shelf)
	var offers := u.offers()
	var keys: Array = offers.map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(keys == ["0|kept:mug", "0|kept:pen", "1|desk:lamp"] and u.shelves() == [shelf]
		and offers.all(func(o: Dictionary) -> bool: return String(o["shelf"]) == "props"),
		"every offer of each section stands on the one shelf, under its section's number (%s)" % str(keys))
	_ok(u.act("1|desk:lamp", "keep") == "" and b.asked == ["keep desk:lamp"] and a.asked.is_empty(),
		"a verb is asked of the section the offer came from, with its own key (%s, %s)" % [str(a.asked), str(b.asked)])
	_ok(u.picture("0|kept:pen") == "picture of kept:pen", "a picture is the section's own")
	_ok(u.designs() == {"label": "New…"}, "New… is asked of the section that designs")
	_ok(ShelfUnion.new([a, b], {}).shelves() == a.shelves(), "a shelf not given is the first section's")
	_ok(u.part_of("kept:mug").is_empty() and u.part_of("7|kept:mug").is_empty() and u.picture("x|kept:mug") == null,
		"THE CONTROL: a key with no section's number, or one past the last, reaches no section")
	quit(0 if _fails == 0 else 1)
