extends VBoxContainer
class_name UsedList

## UsedList - how a thing was made, shown and not changed: an entry for each part of it ([Used]), opened by a click to the
## settings it was made with, grayed ([member SchemaForm.read_only]), and the parts under it. A line over them says so ([param
## tip] on it says what they are). One with no parts is hidden.
##
## Test: tests/ui/copies_list_check.gd.

const TIP := "What each step chose, with every setting it used. Shown, not changed from here."


func _init(parts: Array[Used], title := "How it was made", tip := TIP) -> void:
	add_theme_constant_override("separation", 4)
	visible = not parts.is_empty()
	if not title.is_empty() and visible:
		var head := Controls.label(title, 12)
		head.tooltip_text = tip
		head.mouse_filter = Control.MOUSE_FILTER_STOP
		head.modulate.a = 0.7
		add_child(head)
	for part in parts:
		var e := EntryCard.new(part.label, part.line, part.tip)
		e.name = part.key.validate_node_name()
		if part.opens():
			e.fill_on_open(_fill.bind(e, part))
		add_child(e)


static func _fill(e: EntryCard, part: Used) -> void:
	if not part.rows.is_empty():
		var form := SchemaForm.bound(part.rows, func(k: String) -> Variant: return part.values.get(k),
			func(_k: String, _v: Variant) -> void: pass)
		form.read_only = true
		e.options.add_child(form)
	if not part.copies.is_empty():
		e.options.add_child(Controls.button(part.copy_label, part.copy_tip, func() -> void: DisplayServer.clipboard_set(part.copies)))
	var under := part.parts()
	if not under.is_empty():
		e.options.add_child(UsedList.new(under, ""))
