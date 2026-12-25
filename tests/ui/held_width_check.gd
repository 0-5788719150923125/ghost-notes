extends "res://tests/check_case.gd"

## held_width_check - that nothing on a side panel's cards makes the panel wider ([HeldWidth], [SidePanel]).
##
##   godot --headless --path . --script res://tests/ui/held_width_check.gd
##
## Every kind of thing that has a width of its own - long words, a long button, a picker with a long item, a row that adds up to
## too much, a box with a least width set by hand - put on a card, in the head and under the foot, before the panel is shown and
## after: the panel is as wide as it was made, what was too wide is made to fit inside it, and its words can still all be read
## (wrapped, or in its tooltip). A Refine docked beside the cards widens it, and folded it is its own width again.
##
## CONTROL: the same things in a plain panel make it far wider.

const WIDE := 380.0
const LONG := "553 lines sampled into the bank of somebody whose name is a long one (553 lines, 41 minutes in all), and more to say."


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	root.size = Vector2i(1280, 1080)
	for kind: String in _things():
		var plain := PanelContainer.new()
		plain.custom_minimum_size.x = WIDE
		var rows := VBoxContainer.new()
		plain.add_child(rows)
		root.add_child(plain)
		rows.add_child(_things()[kind])
		await _settle()
		_ok(plain.size.x > WIDE + 20.0, "CONTROL: %s makes a plain panel %d px wide" % [kind, int(plain.size.x)])
		plain.free()
		for where: String in ["a card", "the head", "the foot"]:
			for late: bool in [false, true]:
				await _held(kind, where, late)
	await _docked()
	print("held_width_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _held(kind: String, where: String, late: bool) -> void:
	var panel := SidePanel.new(WIDE)
	var card := panel.add_card("one", "One", &"paper")
	card.add_child(Controls.label("A row"))
	var foot := panel.add_footer_card("two", "Two", &"paper") if where == "the foot" else null
	var thing: Control = _things()[kind]
	if late:
		root.add_child(panel)
		await _settle()
	if where == "the head":
		panel.pin_header(thing)
	else:
		(foot if foot != null else card).add_child(thing)
	if not late:
		root.add_child(panel)
	await _settle()
	# (a row that comes to a panel already shown is let in over a moment, [Comings])
	for _i in 600:
		if thing.is_visible_in_tree():
			break
		await process_frame
	await _settle()
	var said := "%s on %s%s" % [kind, where, ", come later" if late else ""]
	var inside := panel.get_global_rect().grow(0.5).encloses(thing.get_global_rect())
	if absf(panel.size.x - WIDE) > 0.5 or not inside or not _read(thing):
		_ok(false, "%s: the panel is %d px wide, inside it: %s, all of it to be read: %s" % [said, int(panel.size.x), inside,
			_read(thing)])
	else:
		_ok(true, "%s: the panel keeps its width" % said)
	panel.free()


func _docked() -> void:
	var panel := SidePanel.new(WIDE)
	panel.add_card("one", "One", &"paper").add_child(_things()["long words"])
	root.add_child(panel)
	await _settle()
	var refine := PanelContainer.new()
	panel.dock(refine, 400)
	await _settle()
	_ok(panel.size.x > WIDE + 400.0, "a Refine docked beside the cards widens it (%d px)" % int(panel.size.x))
	panel.undock(refine)
	await _settle()
	_ok(absf(panel.size.x - WIDE) < 0.5, "folded, it is its own width again (%d px)" % int(panel.size.x))
	panel.free()


# Whether all [param c] and what is in it say can be read: wrapped, whole, or in a tooltip.
static func _read(c: Control) -> bool:
	for k: Control in [c] + c.find_children("*", "Control", true, false):
		var cut := k is Label and (k as Label).clip_text or k is Button and (k as Button).clip_text
		if cut and k.tooltip_text.is_empty():
			return false
	return true


func _settle() -> void:
	for _i in 6:
		await process_frame


static func _things() -> Dictionary:
	var words := Label.new()
	words.text = LONG
	var button := Button.new()
	button.text = LONG
	var pick := OptionButton.new()
	pick.add_item("Short")
	pick.add_item(LONG)
	var row := HBoxContainer.new()
	for i in 6:
		var b := Button.new()
		b.text = "A button of six %d" % i
		row.add_child(b)
	var told := HBoxContainer.new()
	var l := Label.new()
	l.text = LONG
	told.add_child(l)
	told.add_child(Button.new())
	var box := ColorRect.new()
	box.custom_minimum_size = Vector2(700, 20)
	return {"long words": words, "a long button": button, "a picker with a long item": pick, "a row of six buttons": row,
		"long words in a row": told, "a box made 700 px wide": box}
