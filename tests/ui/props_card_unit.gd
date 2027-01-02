extends "res://tests/unit_case.gd"

## The Props card's look ([PropsCard]): its sections looked at one at a time, each held as it was last looked at, and the card
## laid out again only where a row changed.
##
## - every section is looked at once when the card is refreshed;
## - one section looked at asks nothing of the others: what they answered is held;
## - a row changed is laid out once its section is looked at; the control: until then the card stands as it did, and a look
##   that finds nothing changed lays nothing out;
## - an entry is built only where its row changed: a row as it was keeps the entry it had, in its place; the control: a row
##   changed is built again, and a press (which draws the card again regardless) builds every one;
## - a picture is told by whether it is there, never by which picture it is;
## - a section gone is let go of;
## - given only so long, it builds some of its entries and the rest after; the control: given no such bound, all of them at once.
## - a section whose rows are slow waits while nobody is at the card, and is read at once by a touch, by something being made, or
##   after a rest; the control: one whose rows are quick never waits.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=props_card_unit`)

var _checks := 0
var _failed := 0


## A section of rows a test sets, counting how often it is asked.
class Stub extends PropSection:
	var asked := 0
	var names: Array = []
	var shows: Variant = null
	var busied := false
	var ver := -1

	func busy() -> bool:
		return busied

	func version() -> int:
		return ver

	func turns() -> bool:
		return false

	func groups() -> Array:
		return [{"key": "g", "label": "Things", "tip": ""}]

	func rows() -> Array:
		asked += 1
		return names.map(func(n: String) -> Dictionary: return {"key": n, "name": n, "line": "", "group": "g",
			"picture": shows, "verbs": []})


func _init() -> void:
	var slow := PropsCard.ROWS_MS * 3
	_ok(not PropsCard.is_due(slow, 1000, false, false), "slow rows are read again with nobody at the card")
	_ok(PropsCard.is_due(slow, 1000, true, false) and PropsCard.is_due(slow, 1000, false, true)
		and PropsCard.is_due(slow, PropsCard.REST_MS, false, false), "slow rows stay unread when touched, being made or rested")
	_ok(PropsCard.is_due(PropsCard.ROWS_MS - 1, 1000, false, false), "control: quick rows wait")
	_ok(not PropsCard.look_paced(-1, -1, false, true, 100), "a section that says nothing is never waited")
	_ok(not PropsCard.look_paced(7, 8, false, true, 100), "changed rows are not waited")
	_ok(not PropsCard.look_paced(7, 7, true, true, 100), "touched rows are not waited")
	_ok(not PropsCard.look_paced(7, 7, false, false, 100), "idle rows are not waited")
	_ok(PropsCard.look_paced(7, 7, false, true, 100), "same rows being made are waited")
	_ok(not PropsCard.look_paced(7, 7, false, true, PropsCard.BUSY_REST_MS), "CONTROL: waited rows come due again")
	_ok(not PropsCard.look_paced(7, 7, false, true, PropsCard.BUSY_REST_MS + 1), "...past the rest")
	var paced := Stub.new()
	paced.names = ["cup"]
	paced.ver = 3
	paced.busied = true
	var pacing := PropsCard.new(func() -> Array: return [paced])
	pacing._touched = -100000
	_ok(pacing._look_due(paced, {}, 1000), "a section never looked at is looked at")
	pacing._look(paced)
	var seen: Dictionary = pacing._looks[paced.get_instance_id()]
	seen["ms"] = PropsCard.ROWS_MS * 3
	_ok(pacing._look_due(paced, seen, int(seen["at"]) + 100) == false, "same rows being made are not looked at again at once")
	paced.ver = 4
	_ok(pacing._look_due(paced, seen, int(seen["at"]) + 100), "changed rows are looked at")
	paced.ver = 3
	paced.busied = false
	_ok(pacing._look_due(paced, seen, int(seen["at"]) + 100) == false, "CONTROL: idle same rows wait for their rest")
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
	# an entry is built only where its row changed
	_ok(card._laid == 1, "one row added builds %d entries" % card._laid)
	var cup: EntryCard = card._entries["%d:cup" % a.get_instance_id()]
	var lamp: EntryCard = card._entries["%d:lamp" % b.get_instance_id()]
	a.names = ["cup", "quill"]
	card._look(a)
	card._show(secs, false)
	var order := card._box.get_children().filter(func(c: Node) -> bool: return c is EntryCard)
	_ok(card._laid == 1 and card._entries["%d:cup" % a.get_instance_id()] == cup
		and card._entries["%d:lamp" % b.get_instance_id()] == lamp and is_instance_valid(cup) and cup.get_parent() == card._box,
		"a row changed builds the other rows' entries again (%d built)" % card._laid)
	_ok(order.size() == 4 and order[0] == cup and order[1] == card._entries["%d:quill" % a.get_instance_id()]
		and order[2] == lamp, "the entries kept and the one built are out of their rows' order")
	card.refresh(true)
	_ok(card._laid == 4 and card._entries["%d:cup" % a.get_instance_id()] != cup,
		"control: drawn again regardless, an entry is kept (%d built)" % card._laid)
	a.names = ["cup", "pen"]
	card._look(a)
	card._show(secs, false)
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
	# a few entries a frame: every row stands in the end, in its order
	b.names = range(12).map(func(i: int) -> String: return "thing %d" % i)
	card._look(b)
	var drawn: Array = [(card._looks[b.get_instance_id()] as Dictionary)["drawn"]]
	card._lay_out(drawn, false, 1)
	var first := card._entries.size()
	var passes := 1
	while not card._rest.is_empty() and passes < 50:
		card._lay_out(card._rest, false, 1)
		passes += 1
	var names: Array = card._entries.keys().map(func(id: String) -> String: return id.get_slice(":", 1))
	_ok(first < 12 and passes > 1 and names == b.names, "built a few at a time, every row stands in its order (%d, then %d in %d)"
		% [first, names.size(), passes])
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
