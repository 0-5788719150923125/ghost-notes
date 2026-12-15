extends "res://tests/probe_case.gd"

## text_refine_check - Refine… for a note's text ([TextRefine]): the chat window on a conversation
## ([WriterChat]), a writer's change landing in a text box, and the Body card's editor offering it ([ScriptWriter]). No writer
## runs: turns are written into the conversation as a run's would be, and a send is refused (a test starts no agent).
##
##   tests/run_boot_probe.sh tests/ui/text_refine_check.gd 300
##
## - A change lands as one step the box's undo takes back, the caret where it was (control: the text before it differs).
## - A turn reads as a chat: the author's words shown as written (control: a bracket in them is no tag), a change as the lines
##   taken out struck and the lines put in, a line added alone (control: the lines kept round it are not shown), and what it
##   cost with what came from the cache.
## - The window draws each turn, the last again as it grows, and starts again on a new conversation pressed twice (control:
##   pressed once it is kept). Shift+Enter sends, in the one-shot refine as well, and a refused send keeps the words and says
##   why (control: Enter alone starts a new line and sends nothing).
## - The box written in grows with what is written, its lines counted as they wrap, never scrolling until its most lines and then
##   no taller (control: empty, it is its fewest lines), and shrinks back as the words are cleared; every Refine's box is one
##   ([GrowingText]: the conversation's and the one-shot refine's alike).
## - Docked into the window it is opened from ([RefineDock]), never a window of its own: that window widens by the refine, its
##   own content keeping its width at the left and the refine standing at its right, as tall as it; the Refine button is a toggle,
##   pressed while it is open, and pressed again it folds away and the window narrows back to what it was (control: folded, the
##   content has its whole width back). On a window too wide to widen, it widens to the screen and moves onto it. Widened or
##   narrowed back, the window stands in the middle of the app's window from side to side (control: it stood off it before).
## - A window that fills itself again ([PictureWindow]) keeps a refine docked into it: what it shows is replaced and stands clear
##   of the refine, which stays open (control: what it showed before is freed); folded, the new content has the window back.
## - The Body's editor has Refine… before Done, and its writer is told what the words are for and the marks its palette offers:
##   a show's brief and its own marks (control: a reading's words are a script, with a speaker cue among its marks). A card
##   built again (the panel rebuilt mid-turn) takes up the conversation live for its words (control: one with none reads nothing).

const ROOT := "user://text_refine_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	AgentsHere.register()
	await get_tree().process_frame
	TextRefine.root = ROOT
	Files.remove_tree(ROOT)
	for check: Variant in [_splice, _reads, _window, _grows, _beside, _refilled, _body]:
		var done: Variant = await (check as Callable).call()
		_ok(done == true, "%s stopped part way (a script error - see above)" % (check as Callable).get_method())
	for i in 3:
		await get_tree().process_frame
	Files.remove_tree(ROOT)
	print("text_refine_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)


func _splice() -> bool:
	var te := TextEdit.new()
	get_tree().root.add_child(te)
	te.text = "The cat sat.\nThe dog sat.\nThe end."
	te.clear_undo_history()
	te.set_caret_line(2)
	te.set_caret_column(3)
	var before := te.text
	var at := before.find("dog sat")
	TextRefine.splice(te, at, "dog sat".length(), "dog slept\nand dreamed")
	_ok(te.text == "The cat sat.\nThe dog slept\nand dreamed.\nThe end." and te.text != before,
		"a change lands where it was named (%s)" % te.text)
	_ok(te.get_caret_line() == 3 and te.get_caret_column() == 3, "the caret stays with the words it was in (%d:%d)"
		% [te.get_caret_line(), te.get_caret_column()])
	te.undo()
	_ok(te.text == before, "one step the undo takes back (%s)" % te.text)
	te.queue_free()
	return true


func _reads() -> bool:
	var turn := {"you": "Make [b]this[/b] darker.", "agent": "claude", "model": "opus", "effort": "high", "events": [
		{"said": "I'll darken the **first** line."},
			{"tool": "edit", "old": "The cat sat.", "new": "The cat brooded.", "count": 1}],
		"reply": "Darkened it.", "usage": {"fresh": 900, "cached": 12000, "out": 80, "usd": 0.012}, "error": ""}
	var b := TextRefine.turn_bbcode(turn)
	_ok(b.contains("Make [lb]b]this[lb]/b] darker.") and not b.contains("Make [b]"),
		"CONTROL: a bracket in the author's words is no tag")
	_ok(b.contains("[s]The cat sat.[/s]") and b.contains("+ The cat brooded.") and b.contains("[b]first[/b]"),
		"a change as the lines taken out struck and the lines put in, the writer's words drawn")
	_ok(b.contains("12K from the cache") and b.contains("$0.012") and b.contains("Darkened it."),
		"what it cost, and what came from the cache (%s)" % b)
	_ok(TextRefine.usage_line({}) == "", "CONTROL: a turn that says nothing of its cost shows none")
	var added := TextRefine.edit_bbcode("\nThe end.", "\n<!-- speaker: Mo -->\nThe end.")
	_ok(added.contains("+ <!-- speaker: Mo -->") and not added.contains("The end.") and not added.contains("[s]"),
		"a line added shows alone (control: the line kept beside it is not shown as taken out and put back: %s)" % added)
	_ok(TextRefine.turn_bbcode({"you": "x", "error": "stopped"}).contains("Stopped.")
		and not TextRefine.turn_bbcode({"you": "x", "error": "stopped"}).contains("Stopped: stopped"),
		"a turn stopped says so once")
	return true


func _window() -> bool:
	var chat := WriterChat.at(TextRefine.folder_for("", "window"))
	var held := ["The cat sat."]
	chat.read_text = func() -> String: return String(held[0])
	chat.apply = func(at: int, gone: int, put: String) -> void: held[0] = String(held[0]).substr(0, at) + put + String(held[0]).substr(at + gone)
	chat.turns.append({"you": "Shorter.", "agent": "claude", "events": [], "reply": "Cut it.", "usage": {}, "error": ""})
	var w := TextRefine.new(chat, "Body")
	get_tree().root.add_child(w)
	_ok(w._labels.size() == 1 and not w._empty.visible, "each turn drawn")
	chat.turns.append({"you": "Darker.", "agent": "claude", "events": [], "reply": "", "usage": {}, "error": "", "running": true})
	chat.changed.emit()
	(chat.turns[1] as Dictionary)["reply"] = "Darkened."
	chat.changed.emit()
	_ok(w._labels.size() == 2 and (w._labels[1] as RichTextLabel).text.contains("Darkened."), "the last drawn again as it grows")
	w._box.text = "Make it rhyme."
	w.visible = true
	w._box.grab_focus()
	w._box.set_caret_column(w._box.text.length())
	_press(w._box, false)
	_ok(chat.turns.size() == 2 and w._box.text == "Make it rhyme.\n" and w._line.text.is_empty(),
		"CONTROL: Enter alone starts a new line and sends nothing (%s)" % w._box.text.c_escape())
	_press(w._box, true)
	_ok(chat.turns.size() == 2 and w._box.text == "Make it rhyme.\n" and not w._line.text.is_empty(),
		"Shift+Enter sends; refused, the words stay as written and it says why (%s)" % w._line.text)
	var one := PropRefine.new("picture")
	get_tree().root.add_child(one)
	one.visible = true
	var asked: Array[String] = []
	one.asked.connect(func(direction: String, _pick: Dictionary) -> void: asked.append(direction))
	one.set_direction("Darker.")
	one._text.grab_focus()
	_press(one._text, false)
	_ok(asked.is_empty(), "CONTROL: Enter alone asks for nothing in the one-shot refine")
	_press(one._text, true)
	_ok(asked.size() == 1 and asked[0] == "Darker.", "Shift+Enter asks in the one-shot refine (%s)" % str(asked))
	one.queue_free()
	w._forget_pressed()
	_ok(chat.turns.size() == 2, "CONTROL: a new conversation pressed once keeps this one")
	w._forget_pressed()
	_ok(chat.turns.is_empty() and w._labels.is_empty() and w._empty.visible, "pressed twice it starts again")
	w.queue_free()
	return true


## Enter pressed in [param box], which has the focus, as the keyboard presses it; [param shift] held or not.
func _press(box: Control, shift: bool) -> void:
	var k := InputEventKey.new()
	k.pressed = true
	k.keycode = KEY_ENTER
	k.physical_keycode = KEY_ENTER
	k.shift_pressed = shift
	box.get_viewport().push_input(k)


func _grows() -> bool:
	var box := GrowingText.new()
	box.size = Vector2(320, 10)
	box.custom_minimum_size.x = 320
	get_tree().root.add_child(box)
	await get_tree().process_frame
	var line := float(box.get_line_height())
	var empty := box.custom_minimum_size.y
	box.text = " ".join(PackedStringArray(range(30).map(func(_i: int) -> String: return "word")))
	await get_tree().process_frame
	await get_tree().process_frame
	var some := box.custom_minimum_size.y
	var some_lines := box.get_total_visible_line_count()
	var scrolls_some := box.get_v_scroll_bar().visible
	box.text = " ".join(PackedStringArray(range(400).map(func(_i: int) -> String: return "word")))
	await get_tree().process_frame
	await get_tree().process_frame
	var full := box.custom_minimum_size.y
	var scrolls_full := box.get_v_scroll_bar().visible
	box.text = ""
	await get_tree().process_frame
	var cleared := box.custom_minimum_size.y
	_ok(some_lines > box.least and some_lines < box.most and some - empty >= line * float(some_lines - box.least) - 1.0
		and not scrolls_some, "the box grows with its wrapped lines and does not scroll (%d lines, %.0f px from %.0f)"
			% [some_lines, some, empty])
	_ok(is_equal_approx(full - empty, line * float(box.most - box.least)) and scrolls_full and is_equal_approx(cleared, empty),
		"at its most lines it grows no taller and scrolls (%.0f px), and cleared it is its fewest again (control: empty, %.0f px)"
			% [full, empty])
	box.queue_free()
	var chat := TextRefine.new(WriterChat.at(TextRefine.folder_for("", "grows")), "Body")
	var one := PropRefine.new("picture")
	_ok(chat._box is GrowingText and one._text is GrowingText, "every Refine's box is one that grows")
	chat.free()
	one.free()
	return true


func _beside() -> bool:
	var host := Window.new()
	host.min_size = Vector2i(560, 320)
	get_tree().root.add_child(host)
	var screen := Vector2i(get_tree().root.get_visible_rect().size)
	host.popup(Rect2i(int(screen.x * 0.1), int(screen.y * 0.09), int(screen.x * 0.5), int(screen.y * 0.82)))
	host.size = Vector2i(int(screen.x * 0.5), int(screen.y * 0.82))
	var content := VBoxContainer.new()
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.add_child(content)
	var was := host.size
	await get_tree().process_frame
	var content_w := content.size.x
	var button := Button.new()
	var w := TextRefine.new(WriterChat.at(TextRefine.folder_for("", "beside")), "Body")
	get_tree().root.add_child(w)
	_ok(w.toggle(host, button), "the Refine button opens it")
	await get_tree().process_frame
	_ok(w.get_parent() == host and host.size.x == was.x + RefineDock.WIDTH and host.size.y == was.y,
		"docked into its window, which widens by it (host %s, was %s)" % [host.size, was])
	_ok(absf(content.size.x - content_w) < 1.0 and absf(w.position.x - content_w) < 1.0 and absf(w.size.y - float(host.size.y))
		< 1.0,
		"its own content keeps its width at the left, the refine at its right as tall as the window (content %.0f, refine %s+%s)"
			% [content.size.x, w.position, w.size])
	var middle := func() -> int: return absi(host.position.x * 2 + host.size.x - screen.x)
	_ok(int(middle.call()) <= 1 and absi(int(screen.x * 0.1) * 2 + was.x - screen.x) > 8,
		"widened, the window stands in the middle from side to side - control: it stood off it before (host %s+%s, screen %s)"
			% [host.position, host.size, screen])
	_ok(button.toggle_mode and button.button_pressed, "the button shows it open")
	_ok(not w.toggle(host, button), "pressed again it folds away")
	await get_tree().process_frame
	_ok(not w.visible and host.size == was and absf(content.size.x - float(was.x)) < 1.0 and not button.button_pressed,
		"the window narrows back to what it was, the content its whole width again (host %s, content %.0f)"
			% [host.size, content.size.x])
	_ok(int(middle.call()) <= 1, "narrowed back, it stands in the middle again (host %s+%s)" % [host.position, host.size])
	host.size = Vector2i(int(screen.x * 0.9), host.size.y)
	host.position = Vector2i(int(screen.x * 0.05), host.position.y)
	w.toggle(host, button)
	await get_tree().process_frame
	_ok(host.position.x >= 0 and host.position.x + host.size.x <= screen.x,
		"on a window too wide to widen, it widens to the screen and stays on it (host %s+%s, screen %s)"
			% [host.position, host.size, screen])
	w.fold()
	w.queue_free()
	host.queue_free()
	return true


## A window that fills itself again keeps the refine docked into it.
func _refilled() -> bool:
	var win := PictureWindow.new()
	get_tree().root.add_child(win)
	win.fill("A picture", "", "its words", 0, 1)
	win.popup(Rect2i(40, 40, 700, 500))
	var dock := Control.new()
	RefineDock.open(win, dock)
	await get_tree().process_frame
	var shown: Control = win._held
	_ok(RefineDock.is_open(dock) and is_equal_approx(shown.offset_right, -float(RefineDock.WIDTH)),
		"a refine docks into a picture's window, the picture moved clear of it (%.0f)" % shown.offset_right)
	win.say("a painter is at work")
	win.fill("A picture", "", "its words, another version", 0, 2)
	await get_tree().process_frame
	_ok(is_instance_valid(dock) and not dock.is_queued_for_deletion() and RefineDock.is_open(dock) and dock.get_parent() == win,
		"filled again, the window keeps the refine docked into it, open")
	_ok(not is_instance_valid(shown) or shown.is_queued_for_deletion(), "control: what it showed before is freed")
	var now: Control = win._held
	_ok(now != shown and is_equal_approx(now.offset_right, -float(RefineDock.WIDTH)),
		"what it shows now stands clear of the refine (%.0f)" % now.offset_right)
	_ok(String(win._said.text) == "a painter is at work", "what was said of the picture is said still (%s)" % win._said.text)
	RefineDock.close(dock)
	_ok(not RefineDock.is_open(dock) and is_equal_approx(now.offset_right, 0.0),
		"folded, the picture has the window back (%.0f)" % now.offset_right)
	RefineDock.open(win, dock)
	_ok(RefineDock.is_open(dock) and is_equal_approx(now.offset_right, -float(RefineDock.WIDTH)), "and it opens again")
	RefineDock.close(dock)
	win.queue_free()
	return true


func _body() -> bool:
	var table := ScriptWriter.new()
	table.setup("text_refine_check", PackedStringArray(), "table")
	table.doc._sync = false
	get_tree().root.add_child(table)
	var foot: HBoxContainer = null
	for b: Variant in table._window.find_children("*", "Button", true, false):
		if (b as Button).text == "Refine…":
			foot = (b as Button).get_parent()
	var names: Array = foot.get_children().map(func(c: Node) -> String: return (c as Button).text if c is Button else "") if foot != null else []
	_ok(names.has("Refine…") and names.find("Refine…") == names.find("Done") - 1, "the editor has Refine… before Done (%s)"
		% str(names))
	var about: Dictionary = table.about()
	var marks: Array = (about["marks"] as Array).map(func(m: Dictionary) -> String: return String(m["label"]))
	_ok(bool(about["brief"]) and not bool(about["script"]) and marks.has("The deck"), "a show's brief, with its own marks (%s)"
		% str(marks))
	var reading := ScriptWriter.new()
	reading.setup("text_refine_check", PackedStringArray(), "generative")
	reading.doc._sync = false
	get_tree().root.add_child(reading)
	reading.refine_parts = func() -> Array: return ["voice"]
	var r: Dictionary = reading.about()
	_ok(bool(r["script"]) and (r["marks"] as Array).any(func(m: Dictionary) -> bool: return String(m["example"]).begins_with("<!-- speaker:"))
		and (r["parts"] as Array).size() == 1,
			"CONTROL: a reading's words are a script, a speaker cue among its marks, and its parts named")
	var chat: WriterChat = reading.chat()
	reading.text_edit.text = "Once."
	chat.apply.call(4, 0, " upon a time")
	_ok(reading.text_edit.text == "Once upon a time." and String(chat.read_text.call()) == "Once upon a time.",
		"the writer's change lands in the editor")
	# a panel built again mid-turn takes up the conversation live for its words
	reading.refine_folder = func() -> String: return ROOT.path_join("note")
	reading._chat = null
	var live: WriterChat = reading.chat()
	var again := ScriptWriter.new()
	again.setup("text_refine_check", PackedStringArray(), "generative")
	again.doc._sync = false
	again.refine_folder = func() -> String: return ROOT.path_join("note")
	get_tree().root.add_child(again)
	var other := ScriptWriter.new()
	other.setup("text_refine_check", PackedStringArray(), "generative")
	other.doc._sync = false
	other.refine_folder = func() -> String: return ROOT.path_join("another")
	get_tree().root.add_child(other)
	_ok(again._chat == live and live.read_text == Callable(again, "_words"),
		"a panel built again takes up the conversation live for its words")
	_ok(other._chat == null, "CONTROL: one with none live reads nothing")
	table.queue_free()
	reading.queue_free()
	again.queue_free()
	other.queue_free()
	return true
