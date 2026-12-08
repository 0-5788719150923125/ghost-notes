extends RefCounted
class_name FieldFocus

## FieldFocus - a text box let go by a click anywhere else: in every window of the app (its own, a picture's, a Refine, the Dex),
## a press of the left button over nothing that takes the keyboard (a panel, a picture, a label, the empty room round them) takes
## it from the text box that has it, so its caret goes and what it does as it is left (keeping a name, a reference's words) is
## done. A press on a button or on another control that takes the keyboard is left to that control; one inside the text box (its
## scroll bar), or on the arrows of the number box it is part of, leaves it be.
##
## Test: tests/ui/field_focus_unit.gd.


## Every window in [param tree], its own included, and each one that joins it, lets its text boxes go so.
static func watch(tree: SceneTree) -> void:
	var hook := func(n: Node) -> void:
		if not (n is Window) or n.has_meta(&"field_focus"):
			return
		n.set_meta(&"field_focus", true)
		var w := n as Window
		w.window_input.connect(func(e: InputEvent) -> void: pressed(w, e))
	tree.node_added.connect(hook)
	hook.call(tree.root)
	for w: Node in tree.root.find_children("*", "Window", true, false):
		hook.call(w)


## Press [param e] in window [param w]: the text box with the keyboard there let go where the press is over nothing that takes
## it ([method lets_go]). Whether it was.
static func pressed(w: Window, e: InputEvent) -> bool:
	var b := e as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT:
		return false
	var f := w.gui_get_focus_owner()
	if not lets_go(f, w.gui_get_hovered_control()):
		return false
	f.release_focus()
	return true


## Whether a press over [param over] (null for nothing) lets text box [param field] go: [param field] is a text box with the
## keyboard, and [param over] is outside it and neither a button nor anything else that takes the keyboard.
static func lets_go(field: Control, over: Control) -> bool:
	if not (field is LineEdit or field is TextEdit):
		return false
	if over == null:
		return true
	if over == field or field.is_ancestor_of(over) or (over is SpinBox and over.is_ancestor_of(field)):
		return false
	return not (over is BaseButton) and over.focus_mode == Control.FOCUS_NONE
