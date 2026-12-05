extends "res://tests/unit_case.gd"

## An entry drawn from its data ([method EntryCard.of], [Entry]): its words, picture, ×, padlock and options land where the
## entry shows them, and its list's record of which entries are open opens it and follows its clicks. The controls: an entry with
## no remove has no ×, one with no lock no padlock, one with nothing to show never opens, and one its list does not hold open is
## drawn closed.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=entry_unit`)

var _checks := 0
var _failed := 0


func _init() -> void:
	var gone := [0]
	var turned := [0]
	var en := Entry.new("cup", "Cup", "a blue cup", "what it is")
	en.picture = TextureRect.new()
	en.remove = func() -> void: gone[0] += 1
	en.remove_tip = "Take it off."
	en.remove_word = "Delete?"
	en.locked = true
	en.lock = func() -> void: turned[0] += 1
	en.lock_tip = "Locked."
	en.opens.append(Button.new())
	var held := {"cup": true, "pen": false}
	var e := EntryCard.of(en, held)
	_ok(e.name_label.text == "Cup" and e.line_label.text == "a blue cup" and e.line_label.visible
		and e._head.tooltip_text == "what it is", "its name, line and tip are shown")
	_ok(e._head.get_child(0) == en.picture, "its picture stands first in its head")
	_ok(e._x.visible and not e._x.disabled and e._x.tooltip_text == "Take it off.", "its × takes it off, saying so on hover")
	e._x_pressed()
	_ok(e._x.text == "Delete?" and gone[0] == 0, "a first press arms it, saying its word")
	e._x_pressed()
	_ok(gone[0] == 1, "a second press takes it off")
	var lock := e._head.get_child(e._x.get_index() - 1) as Button
	_ok(lock != null and lock.tooltip_text == "Locked." and lock.icon != null, "its padlock stands before its ×")
	if lock != null:
		lock.pressed.emit()
	_ok(turned[0] == 1, "its padlock pressed does its lock")
	_ok(e.options.get_child_count() == 1 and e.opens(), "what it shows opened is in its options")
	_ok(e.open, "an entry its list holds open is drawn open")
	e.open = false
	e.toggled.emit(false)
	_ok(held["cup"] == false, "closed by a click, its list holds it closed")
	e.toggled.emit(true)
	_ok(held["cup"] == true and held["pen"] == false, "opened by a click, its list holds it open, and no other")
	var off := Entry.new("pen", "Pen")
	off.remove_off = "The desk works it."
	off.fixed = true
	var o := EntryCard.of(off, held)
	_ok(o._x.visible and o._x.disabled and o._x.tooltip_text == "The desk works it.", "a grayed × says why it cannot")
	_ok(o.fixed and not o.opens(), "a fixed entry is always open, with no click to open it")
	_ok(not o.open, "control: an entry its list holds closed is drawn closed")
	var bare := EntryCard.of(Entry.new("lamp", "Lamp"))
	_ok(not bare._x.visible, "control: an entry with no remove has no ×")
	_ok(bare._head.get_child_count() == 2, "control: an entry with no lock and no picture has only its words and ×")
	_ok(not bare.opens() and not bare.open, "control: an entry with nothing to show never opens, and is drawn closed")
	for c: EntryCard in [e, o, bare]:
		c.free()
	print("entry_unit: %d checks, %d failed" % [_checks, _failed])
	quit(1 if _failed > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if cond:
		print("ok    " + what)
	else:
		_failed += 1
		print("FAIL  " + what)
