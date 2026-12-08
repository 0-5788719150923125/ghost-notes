extends "res://tests/unit_ok_case.gd"

## A text box let go by a press anywhere else ([FieldFocus.lets_go]).
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=field_focus_unit`)
##
## - A PRESS OVER NOTHING THAT TAKES THE KEYBOARD LETS IT GO: a panel, a label, the empty room (null), for a one-line box and a
##   written one alike.
## - A PRESS ON WHAT TAKES THE KEYBOARD IS LEFT TO IT (CONTROL: a button, another text box, a picker taking focus by a click).
## - A PRESS INSIDE IT KEEPS IT (CONTROL: its own scroll bar, itself; the arrows of the number box it is part of).
## - ONLY A TEXT BOX IS LET GO (CONTROL: a button with the keyboard is not).


func _init() -> void:
	var line := LineEdit.new()
	var text := TextEdit.new()
	var panel := Panel.new()
	var label := Label.new()
	var free: Array[Node] = [line, text, panel, label]
	_ok(FieldFocus.lets_go(line, panel) and FieldFocus.lets_go(line, label) and FieldFocus.lets_go(line, null)
		and FieldFocus.lets_go(text, panel), "a press over a panel, a label or nothing lets a text box go")

	var button := Button.new()
	var other := LineEdit.new()
	var pick := Control.new()
	pick.focus_mode = Control.FOCUS_CLICK
	free.append_array([button, other, pick])
	_ok(not FieldFocus.lets_go(line, button) and not FieldFocus.lets_go(line, other) and not FieldFocus.lets_go(line, pick),
		"CONTROL: a press on a button, another text box or a control taking focus by a click is left to it")

	var spin := SpinBox.new()
	free.append(spin)
	var bar: Control = text.get_v_scroll_bar()
	_ok(not FieldFocus.lets_go(text, bar) and not FieldFocus.lets_go(text, text)
		and not FieldFocus.lets_go(spin.get_line_edit(), spin),
		"CONTROL: a press on its own scroll bar, on itself or on its number box's arrows keeps it")

	_ok(not FieldFocus.lets_go(button, panel), "CONTROL: a button with the keyboard is not let go")
	for n: Node in free:
		n.free()
	print("field_focus_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
