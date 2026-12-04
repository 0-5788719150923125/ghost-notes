extends "res://tests/unit_case.gd"

## The Props card's look ([PropsCard]): its sections looked at one at a time, each held as it was last looked at, and the card
## laid out again only where a row changed.
##
## - every section is looked at once when the card is refreshed;
## - one section looked at asks nothing of the others: what they answered is held;
## - a row changed is laid out once its section is looked at; the control: until then the card stands as it did, and a look
##   that finds nothing changed lays nothing out;
## - a picture is told by whether it is there, never by which picture it is;
## - a section gone is let go of.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=props_card_unit`)

var _checks := 0
var _failed := 0


## A section of rows a test sets, counting how often it is asked.
class Stub extends PropSection:
	var asked := 0
	var names: Array = []
	var shows: Variant = null

	func turns() -> bool:
		return false

	func groups() -> Array:
		return [{"key": "g", "label": "Things", "tip": ""}]

	func rows() -> Array:
		asked += 1
		return names.map(func(n: String) -> Dictionary: return {"key": n, "name": n, "line": "", "group": "g",
			"picture": shows, "verbs": []})


func _init() -> void:
	var a := Stub.new()
	a.names = ["cup", "pen"]
	var b := Stub.new()
	b.names = ["lamp"]
	var secs: Array = [a, b]
	var card := PropsCard.new(func() -> Array: return secs)
	card.refresh()
	_ok(a.asked == 1 and b.asked == 1 and card._entries.size() == 3,
		"refreshed, every section is looked at once (%d, %d; %d rows)"
		% [a.asked, b.asked, card._entries.size()])
	var stood := card._seen
	# one section looked at: the other is not asked
	card._look(a)
	card._show(secs, false)
	_ok(a.asked == 2 and b.asked == 1, "one section looked at asks nothing of the other (%d, %d)" % [a.asked, b.asked])
	_ok(card._seen == stood, "control: a look that finds nothing changed lays nothing out")
	# a row changed in the other: laid out once that one is looked at
	b.names = ["lamp", "mug"]
	card._look(a)
	card._show(secs, false)
	_ok(card._seen == stood and card._entries.size() == 3, "control: a change in a section not looked at yet is not drawn")
	card._look(b)
	card._show(secs, false)
	_ok(card._seen != stood and card._entries.size() == 4, "looked at, its new row is laid out (%d rows)" % card._entries.size())
	# a picture: whether it is there
	stood = card._seen
	b.shows = Image.create(2, 2, false, Image.FORMAT_RGB8)
	card._look(b)
	card._show(secs, false)
	var pictured := card._seen
	b.shows = Image.create(2, 2, false, Image.FORMAT_RGB8)
	card._look(b)
	card._show(secs, false)
	_ok(pictured != stood and card._seen == pictured,
		"a picture arriving lays the card out again; another picture in its place does not")
	# a section gone
	secs.erase(a)
	card._show(secs, false)
	_ok(card._looks.size() == 1 and card._entries.size() == 2, "a section gone is let go of (%d held, %d rows)"
		% [card._looks.size(), card._entries.size()])
	card.free()
	print("props_card_unit: %d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("ok    " + what)
	else:
		_failed += 1
		print("FAIL  " + what)
