extends "res://tests/probe_case.gd"

## The Ask box on the ` feedback console: a note written with it off is logged (the screenshot and record
## land on disk and in the feedback list) and nothing is dispatched.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/feedback_ask_check.gd 60
##
## The console's key works from any window the app opens (a prop's 3D view, the Dex, a Refine window): pressed there it opens the
## console (control: another key pressed there does not). In a text box its tilde is typed and opens nothing, there and in the
## app's own window (control: its backtick still opens the console, and a tilde with no text box in hand does). The app's keys
## are heard in every window, one open before they are watched and one opened after ([WindowKeys]: F11 taken, another key not).
## A watcher freed while its windows stay hears nothing more, and the one that takes its mark after it hears them.
##
## AN ISSUE OPENED SHOWS ALL IT SAYS, whatever its state and however long the talk about it, with nothing read off a tooltip
## (control: closed, its row shows its first words).
##
## A boot probe: the box is remembered through [Settings] and the backend read through [AssistantBackends].
## The console writes into a scratch folder, the backend is chosen in memory only, and the Assistant is held
## (`hold`) throughout, so even an entry that wrongly queues cannot start a run (the control case queues
## one on purpose).
##
## An assistant that is not installed is no assistant: the box goes off for a chosen CLI that is missing and
## for no AI at all, a note asked then is only logged, and a conversation pinned to a missing CLI cannot be
## followed up or resumed - not by its button, not by Enter, not by a run that reaches the queue anyway.
## Whether a CLI is there is forced both ways in [Deps]' resolution cache; a "present" one resolves to this
## executable, and nothing is launched.

const SCRATCH := "user://feedback_ask_check"

var _heard: Array = []   # every `submitted` the console emitted: [index, query, stem, ask]


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var backend_was: Variant = Settings.read("assistant", "backend", "")
	var ask_was: Variant = Settings.read(FeedbackConsole.ASK_SECTION, FeedbackConsole.ASK_KEY, true)
	Files.remove_tree(SCRATCH)

	print("the rule")
	_ok(Assistant.sends(true, "claude_cli"), "asked, with a backend: sent")
	_ok(not Assistant.sends(false, "claude_cli"), "not asked: only logged")
	_ok(not Assistant.sends(true, ""), "no backend: only logged")

	var fc: FeedbackConsole = preload("res://src/app/feedback.gd").new()
	fc.dir = SCRATCH
	fc.describe = func() -> Dictionary: return {"scene": "probe"}
	fc.freeze = func(_on: bool) -> void: pass
	fc.advance = func() -> void: pass
	add_child(fc)
	fc.submitted.connect(func(i: int, q: String, s: String, a: bool) -> void: _heard.append([i, q, s, a]))
	Settings.write(FeedbackConsole.ASK_SECTION, FeedbackConsole.ASK_KEY, true)

	_present("claude", true)
	_present("codex", true)

	print("the box")
	Settings.write("assistant", "backend", "")
	fc._open_console()
	_ok(fc._ask.disabled and not fc._ask.button_pressed and not fc.asks(),
		"no assistant chosen: shown off and unclickable, though the remembered choice is on")
	fc._close()
	Settings.write("assistant", "backend", "claude_cli")
	fc._open_console()
	_ok(not fc._ask.disabled and fc._ask.button_pressed and fc.asks(),
		"an assistant chosen: the remembered choice (on) is back")
	fc._ask.button_pressed = false   # the click: emits `toggled`, which Settings.bind saves
	_ok(not fc.asks(), "unticked: this note is not asked")
	_ok(Settings.read(FeedbackConsole.ASK_SECTION, FeedbackConsole.ASK_KEY, true) == false,
		"unticked: remembered")

	print("a logged note")
	_submit(fc, "logged only, please")
	var logged: Array = _heard.back() if not _heard.is_empty() else []
	_ok(not logged.is_empty() and logged[3] == false, "the submission says: not asked")
	var stem := String(logged[2]) if not logged.is_empty() else ""
	_ok(stem != "" and FileAccess.file_exists(stem + ".json") and FileAccess.file_exists(stem + ".png"),
		"the record and the screenshot are written anyway")
	var rec: Variant = JSON.parse_string(FileAccess.get_file_as_string(stem + ".json")) if stem != "" else null
	_ok(rec is Dictionary and String((rec as Dictionary).get("query", "")) == "logged only, please", "the note is in the record")

	print("many lines, kept until they are sent")
	fc._open_console()
	_ok(fc._edit is TextEdit and fc._window.visible and fc._send_btn.disabled,
		"a window with a box of many lines, nothing to send yet")
	fc._edit.text = "first line\nsecond line"
	_ok(not fc._send_btn.disabled, "something written: Send is there")
	fc._close()
	_ok(not fc._window.visible, "closed: the window goes")
	fc._open_console()
	_ok(fc._edit.text == "first line\nsecond line", "opened again: what was written is still there")
	_submit(fc, fc._edit.text)
	_ok(String(_heard.back()[1]) == "first line\nsecond line", "sent whole, its lines with it")
	_ok(fc._edit.text.is_empty() and not fc.is_open(), "and the box is empty once it is sent")
	_heard.pop_back()

	print("written with a writer")
	fc._open_console()
	fc._shot_img = Image.create(16, 9, false, Image.FORMAT_RGBA8)
	fc._edit.text = "too many windmills"
	var talk := fc.chat()
	_ok(String(talk.read_text.call()) == "too many windmills", "the writer reads the report as it stands")
	talk.apply.call(0, 8, "Far too many")
	_ok(fc._edit.text == "Far too many windmills", "its change lands in the box (%s)" % fc._edit.text)
	var tools := FeedbackTools.new()
	tools.text = TextTools.new()
	tools.seen = fc._seen
	var looked := tools.answer("look", {})
	_ok((looked.get("images", []) as Array).size() == 1 and String(looked.get("text", "")).contains("probe"),
		"it looks at the picture and what the app knew of the moment")
	tools.seen = Callable()
	_ok(tools.answer("look", {}).has("error"), "the control: a report that is gone shows nothing")
	_ok(tools.list_tools().size() == 4, "look beside the text's own tools (%d)" % tools.list_tools().size())
	var told := WriterChat.system_of(talk.about.call(), true, talk.rules)
	_ok(told.contains("WHAT THE TEXT IS") and not told.contains("{{"), "its rules are written whole")
	fc._edit.text = ""
	fc._close()

	print("the box is remembered, both ways")
	fc._open_console()
	_ok(not fc._ask.button_pressed, "reopened: still off")
	fc._ask.button_pressed = true
	_submit(fc, "this one goes to the assistant")
	_ok(_heard.size() == 2 and _heard[1][3] == true, "ticked: the submission says asked")

	print("an assistant that is not installed")
	_present("claude", false)
	fc._open_console()
	_ok(fc._ask.disabled and not fc._ask.button_pressed and not fc.asks(),
		"the chosen CLI missing: shown off and unclickable")
	_ok(fc._ask.tooltip_text.begins_with("Claude Code CLI is not installed"),
		"and it says which CLI is missing (%s)" % fc._ask.tooltip_text)
	_ok(AssistantBackends.choice() == "claude_cli" and AssistantBackends.runnable() == "",
		"the choice is kept, and the backend reads as off")
	fc._close()
	# (...every assistant the registry knows missing: this machine's Grok CLI had made "no AI at all" untrue)
	for key: Variant in AssistantBackends.REGISTRY:
		_present(String((AssistantBackends.REGISTRY[key] as Dictionary)["dep"]), false)
	fc._open_console()
	_ok(fc._ask.disabled and fc._ask.tooltip_text.begins_with("No AI assistant is installed"),
		"no AI at all: shown off, and says so (%s)" % fc._ask.tooltip_text)
	fc._close()
	_present("claude", true)
	_present("codex", true)
	fc._open_console()
	_ok(not fc._ask.disabled and fc.asks(), "installed again: the remembered choice (on) is back")
	fc._close()

	print("the assistant")
	var a: Assistant = preload("res://src/app/assistant.gd").new()
	a.hold = true   # nothing can start, whatever is queued
	add_child(a)
	await get_tree().process_frame
	a.enqueue(int(logged[0]), String(logged[1]), stem, false)
	var e0: Dictionary = a._entries[0]
	_ok(int(e0.index) == int(logged[0]) and String(e0.status) == "orphaned",
		"a logged note is listed, not sent (status %s)" % e0.status)
	_ok(not FileAccess.file_exists(stem + ".assistant.json"), "and has no dispatch log")
	# The control: the same note asked must take the dispatch path, or the check above is
	# asserting nothing. Removed before a frame can pass.
	a.enqueue(int(logged[0]), String(logged[1]), stem, true)
	var e1: Dictionary = a._entries[0]
	_ok(String(e1.status) == "queued", "control: the same note asked queues (status %s)" % e1.status)
	a._entries.erase(e1)
	a._entries.erase(e0)
	_present("claude", false)
	a.enqueue(int(logged[0]), String(logged[1]), stem, true)
	var e2: Dictionary = a._entries[0]
	_ok(String(e2.status) == "orphaned", "asked while the chosen CLI is missing: listed, not sent (status %s)" % e2.status)
	a._entries.erase(e2)
	_present("claude", true)

	print("a conversation pinned to a CLI that is missing")
	var done := {"index": 9001, "query": "q", "stem": SCRATCH.path_join("9001"), "status": "done",
		"session_id": "s-1", "response": "r", "cost_usd": 0.0, "pid": -1, "out_path": "",
		"err_path": "", "error_text": "", "expanded": true, "pending_prompt": "",
		"backend": "codex_cli", "usage": ""}
	a._entries.push_front(done)
	for on: Variant in [true, false]:
		_present("codex", on)
		var frow := a._build_followup_row(done)
		var rrow := a._build_resume_row(done)
		var fedit := _first(frow, "TextEdit") as GrowingText
		var rbtn := _first(rrow, "Button") as Button
		_ok(fedit != null and fedit.editable == on, "the follow-up line is %s with codex %s"
			% ["live" if on else "grayed", "installed" if on else "missing"])
		_ok(rbtn != null and rbtn.disabled == not on, "Resume is %s with codex %s"
			% ["live" if on else "grayed", "installed" if on else "missing"])
		# Shift+Enter sends it, and a box that cannot be written in sends nothing
		fedit.text = "and another thing"
		fedit.sent.emit()
		_ok(String(done.status) == ("queued" if on else "done"), "Shift+Enter on the follow-up %s (status %s)"
			% ["queues it" if on else "sends nothing", done.status])
		done.status = "done"
		var card := a._ask_card(done, Assistant.asked_of("r\nNEEDS YOU: which?\nA) left\nB) right"))
		var pick := _first(card, "Button") as Button
		_ok(pick != null and pick.text == "A" and pick.disabled == not on, "an offered answer is a button, %s"
			% ["live" if on else "grayed"])
		pick.pressed.emit()
		_ok(String(done.status) == ("queued" if on else "done") and (not on or done.last_ask == "A) left"),
			"pressing it %s" % ["sends that answer" if on else "sends nothing"])
		card.free()
		done.status = "running"
		done.waiting = []
		var wait := a._answer_line(done, "", "", func(t: String) -> void: a._wait_to_send(done, t))
		var wedit := _first(wait, "TextEdit") as GrowingText
		wedit.text = "one more thing"
		wedit.sent.emit()
		_ok(String(done.status) == "running" and (done.waiting as Array).size() == (1 if on else 0),
			"written while it works, it %s and the run goes on" % ["waits to be sent" if on else "is not taken"])
		done.status = "done"
		done.waiting = []
		wait.free()
		done.status = "done"
		frow.free()
		rrow.free()
	print("an issue opened")
	var whole := "The dome " + "has a groove that winds and never closes, ".repeat(12) + "at its very end."
	var issue := done.duplicate(true)
	issue.query = whole
	issue.response = "\n\n".join(range(12).map(func(i: int) -> String: return "Part %d of what it did." % i))
	issue.log = AgentLog.new()
	(issue.log as AgentLog).ask("and the small ones too")
	for status: String in ["orphaned", "queued", "running", "interrupted", "error", "done"]:
		for from: String in ["", "agent"]:
			issue.status = status
			issue.from = from
			issue.expanded = true
			var opened := a._build_row(issue)
			var said := _said(opened)
			_ok(said.count(whole) == 1 and said.contains("Reported by an agent") == (from == "agent"),
				"%s%s: the whole of it is there, once" % [status, ", an agent's" if from == "agent" else ""])
			opened.free()
	issue.expanded = false
	var closed := a._build_row(issue)
	_ok(not _said(closed).contains("at its very end"), "the control: closed, its row shows its first words")
	closed.free()
	issue.expanded = true
	var asks := Assistant.asked_of("Done the half I could.\n\nNEEDS YOU: say which ending to keep.")
	_ok(asks.words == "Done the half I could." and asks.ask == "say which ending to keep." and asks.kind == "decide",
		"an answer ending NEEDS YOU waits on the person's answer, the line taken off its words")
	var picks := Assistant.asked_of("Fixed.\nNEEDS YOU (check): watch it at 1:06.\nA) It looks right\nB) It still flickers")
	_ok(picks.words == "Fixed." and picks.kind == "check" and picks.options == PackedStringArray(["It looks right",
		"It still flickers"]), "one asking for a check offers its answers, each taken off its words")
	var inline := Assistant.asked_of("Done.\nNEEDS YOU (check): Does it look grown? A) Yes, distinct B) Still alike")
	_ok(inline.ask == "Does it look grown?" and inline.options == PackedStringArray(["Yes, distinct", "Still alike"]),
		"answers on the ask's own line are its buttons, taken off the ask")
	var marked := Assistant.asked_of("Done.\n**NEEDS YOU:** Which?\n\n- **A.** Left\n- **B.** Right")
	_ok(marked.ask == "Which?" and marked.options == PackedStringArray(["Left", "Right"]),
		"bold and list marks round the ask and its answers are read through")
	var seen := Assistant.asked_of("Done.\nPICTURE: dist/pictures/a.png\nNEEDS YOU (check): Tall enough?\nA) Yes\nB) No")
	_ok(seen.words == "Done." and seen.pictures == PackedStringArray(["dist/pictures/a.png"]),
		"a picture named over the ask is shown with it, taken off its words")
	_ok(String(Assistant.asked_of("All done.").ask).is_empty(), "CONTROL: one without it waits on nobody")
	_ok(Assistant.numbered_of("Two ways:\n1. **Agent.** A new one.\n   More.\n2. **Fidgets** on him.\n\nPick one.")
		== PackedStringArray(["Agent", "Fidgets"]), "an answer's numbered choices are read by their bold names")
	_ok(Assistant.numbered_of("1. only one").is_empty(), "CONTROL: a single numbered line is no choice")
	_ok(String(Assistant.asked_of("Two ways:\nA) left\nB) right").ask).is_empty(),
		"CONTROL: answers with no NEEDS YOU over them wait on nobody")
	# the backstop: a run that reaches the queue anyway is parked, never launched
	var count := a._running_count
	done.status = "queued"
	a._dispatch(done, "p")
	_ok(String(done.status) == "interrupted" and int(done.pid) < 0 and a._running_count == count,
		"dispatch with its CLI missing: parked as interrupted, nothing launched (status %s)" % done.status)
	_ok(String(done.error_text).begins_with("Codex CLI (OpenAI) is not installed"), "and it says why")
	done.session_id = ""
	done.status = "queued"
	a._dispatch(done, "p")
	_ok(String(done.status) == "orphaned", "never dispatched before: parked as orphaned (status %s)" % done.status)
	a._entries.erase(done)
	_present("codex", true)
	a._running_count = 0
	a.queue_free()

	print("from another window")
	if fc.is_open():
		fc._close()
	var other := Window.new()
	other.size = Vector2i(200, 120)
	add_child(other)
	await get_tree().process_frame
	var key := func(code: Key, typed := 0) -> InputEventKey:
		var k := InputEventKey.new()
		k.keycode = code
		k.unicode = typed
		k.shift_pressed = typed == 126
		k.pressed = true
		return k
	other.window_input.emit(key.call(KEY_A))
	_ok(not fc.is_open(), "the control: another key pressed in a window opens nothing")
	other.window_input.emit(key.call(FeedbackConsole.TOGGLE_KEY))
	_ok(fc.is_open(), "the console's key pressed in another window opens it")
	if fc.is_open():
		fc._close()
	# a tilde typed in a text box
	var box := LineEdit.new()
	other.add_child(box)
	await get_tree().process_frame
	box.grab_focus()
	_ok(other.gui_get_focus_owner() == box, "the window's text box has the keyboard")
	other.window_input.emit(key.call(FeedbackConsole.TOGGLE_KEY, 126))
	_ok(not fc.is_open(), "a tilde typed in a window's text box opens nothing")
	other.window_input.emit(key.call(FeedbackConsole.TOGGLE_KEY, FeedbackConsole.TOGGLE_CHAR))
	_ok(fc.is_open(), "the control: its backtick there still opens the console")
	if fc.is_open():
		fc._close()
	box.release_focus()
	other.window_input.emit(key.call(FeedbackConsole.TOGGLE_KEY, 126))
	_ok(fc.is_open(), "the control: a tilde with no text box in hand opens it")
	if fc.is_open():
		fc._close()
	var own := LineEdit.new()
	add_child(own)
	own.grab_focus()
	_ok(not FeedbackConsole.toggles(get_viewport(), key.call(FeedbackConsole.TOGGLE_KEY, 126))
		and FeedbackConsole.toggles(get_viewport(), key.call(FeedbackConsole.TOGGLE_KEY, FeedbackConsole.TOGGLE_CHAR)),
		"in the app's own window too, a text box types the tilde and its backtick opens the console")
	own.queue_free()
	# the app's keys, in every window
	var heard: Array = []
	WindowKeys.watch(get_tree(), &"feedback_ask_check", func(_w: Window, k: InputEventKey) -> bool:
		heard.append(k.keycode)
		return k.keycode == KEY_F11)
	var later := Window.new()
	later.size = Vector2i(200, 120)
	add_child(later)
	await get_tree().process_frame
	other.window_input.emit(key.call(KEY_F11))
	later.window_input.emit(key.call(KEY_F11))
	later.window_input.emit(key.call(KEY_B))
	_ok(heard == [KEY_F11, KEY_F11, KEY_B], "the app's keys are heard in a window open before and one opened after (%s)"
		% [heard])
	# a watcher that goes before its windows do, and the one that takes its mark after it
	var gone := Hears.new()
	WindowKeys.watch(get_tree(), &"feedback_ask_check_again", gone.took)
	gone.free()
	var after := Hears.new()
	WindowKeys.watch(get_tree(), &"feedback_ask_check_again", after.took)
	later.window_input.emit(key.call(KEY_B))
	_ok(after.heard == [KEY_B], "a watcher that is gone hears nothing, and the next under its mark hears its windows (%s)"
		% [after.heard])
	after.free()
	later.queue_free()
	other.queue_free()

	Settings.write("assistant", "backend", backend_was)
	Settings.write(FeedbackConsole.ASK_SECTION, FeedbackConsole.ASK_KEY, ask_was)
	Deps.forget_all()
	fc.queue_free()
	Files.remove_tree(SCRATCH)
	print("feedback_ask_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


## What hears a window's keys for [WindowKeys], and can be freed while the windows stay.
class Hears extends Object:
	var heard: Array = []

	func took(_w: Window, k: InputEventKey) -> bool:
		heard.append(k.keycode)
		return false


## Type a note and press Enter. Under the dummy renderer the open-time capture is empty, so a stand-in
## picture is put where the screenshot would be.
func _submit(fc: FeedbackConsole, text: String) -> void:
	if fc._shot_img == null or fc._shot_img.is_empty():
		fc._shot_img = Image.create(16, 9, false, Image.FORMAT_RGBA8)
	fc._on_submit(text)


## Force whether [param prog] is installed, in the cache every launch and every test reads.
func _present(prog: String, on: bool) -> void:
	Deps._resolved[prog] = OS.get_executable_path() if on else ""


## The first descendant of [param n] of class [param cls], or null.
func _first(n: Node, cls: String) -> Node:
	for c in n.get_children():
		if c.is_class(cls):
			return c
		var r := _first(c, cls)
		if r != null:
			return r
	return null


# Every word [param at] and what is in it shows, no tooltip's.
func _said(at: Node) -> String:
	var out := ""
	if at is RichTextLabel:
		out = (at as RichTextLabel).get_parsed_text() + "\n"
	elif at is Label:
		out = (at as Label).text + "\n"
	elif at is Button:
		out = (at as Button).text + "\n"
	for c in at.get_children():
		out += _said(c)
	return out
