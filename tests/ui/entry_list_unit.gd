extends "res://tests/unit_case.gd"

## A card's entries kept in step with what they show ([EntryList]): one that stays is the very node it was, in its place and open
## as it stood; one that comes is put where it belongs, one gone is let go of, one changed is brought up to it in place or made
## again where it stood; two by one name are both shown. The controls: with `anew` every entry is another node, and one whose
## sign is the same is never made again.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=entry_list_unit`)

var _failed := 0
var _made := 0


func _init() -> void:
	var box := VBoxContainer.new()
	var list := EntryList.new(box)
	list.show_rows(_rows({"cup": 1, "pen": 1, "lamp": 1}))
	var cup := list.card("cup") as EntryCard
	var lamp := list.card("lamp") as EntryCard
	lamp.open = true
	_ok(_made == 3 and _names(list) == ["cup", "pen", "lamp"], "each thing has its entry, in order")
	list.show_rows(_rows({"cup": 1, "pen": 1, "lamp": 1}))
	_ok(_made == 3 and list.card("cup") == cup, "control: nothing changed, nothing made again")
	var pen := list.card("pen")
	list.show_rows(_rows({"lamp": 1, "book": 1, "cup": 1}))
	_ok(_made == 4 and _names(list) == ["lamp", "book", "cup"] and list.card("cup") == cup and list.card("lamp") == lamp
		and lamp.open, "one gone, one come and the order turned: those that stay are the nodes they were, open as they stood")
	_ok(pen.get_parent() == null and pen.is_queued_for_deletion() and list.card("pen") == null and list.size() == 3,
		"one gone is let go of")
	list.show_rows(_rows({"lamp": 1, "book": 1, "cup": 2}))
	_ok(_made == 5 and list.card("cup") != cup and _names(list) == ["lamp", "book", "cup"],
		"one changed is made again in its place")
	var told: Array = []
	var rows := _rows({"lamp": 2, "book": 1, "cup": 2})
	rows[0].freshen = func(c: Control) -> void: told.append(c)
	list.show_rows(rows)
	_ok(_made == 5 and told == [lamp] and list.card("lamp") == lamp, "one that can be brought up to it is, and stays")
	list.show_rows(rows, true)
	_ok(_made == 8 and list.card("lamp") != lamp, "control: anew, every entry is made again")
	var twins := _rows({"cup": 1})
	twins.append(EntryList.Row.new("cup", 9, _make.bind("another")))
	list.show_rows(twins)
	_ok(_names(list) == ["cup", "another"], "two by one name are both shown")
	list.show_rows([] as Array[EntryList.Row])
	_ok(box.get_child_count() == 0, "a list of nothing holds nothing")
	box.free()
	quit(1 if _failed > 0 else 0)


func _rows(of: Dictionary) -> Array[EntryList.Row]:
	var out: Array[EntryList.Row] = []
	for key: String in of:
		out.append(EntryList.Row.new(key, of[key], _make.bind(key)))
	return out


func _make(name: String) -> Control:
	_made += 1
	var en := Entry.new(name, name)
	en.opens.append(Button.new())
	return EntryCard.of(en)


func _names(list: EntryList) -> Array:
	return list.cards().map(func(c: Control) -> String: return (c as EntryCard).name_label.text)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_failed += 1
