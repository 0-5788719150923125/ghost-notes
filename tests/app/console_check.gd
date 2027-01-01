extends Node

## console_check - the in-app console ([ConsoleView]) shows the whole log and follows the newest lines only from the bottom.
## Holds, each against a control:
##
## - The whole log is shown, its first line too, however long (control: a log far past what a tail of it would hold).
## - Of a log past ConsoleView.MOST the newest is shown, to its last line, and what is before it said, with its path; what is
##   added to a view that has grown past that cuts it again.
## - A log of ordinary length is read where it is asked for, behind no worker.
## - An error is red and a warning amber, a line indented under an error red too (control: a plain line is as the text is).
## - Ctrl+F opens a find-only bar while the keys are in the console, and it finds in the log (control: with the keys elsewhere
##   it does not open).
## - At the bottom, what the log says next moves the view to it (the control for what follows).
## - Scrolled up to read or copy, what the log says next is appended and the view stays where it was.
## - Opened from closed, it is at the bottom, wherever it was left.
## - Only what is new is added: a line already shown is never shown twice, and a line still being written waits for its end.
##
## Needs a real boot (the console is the shared Chrome's, which reads the autoloads):
##     tests/run_boot_probe.sh tests/app/console_check.gd 120

const DIR := "user://_console_check"
## How many lines the log begins with: far past a tail of it.
const TALL := 4000
var _fails := 0
var _log := ""
var _con: ConsoleView


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		printerr("FAIL: ", what)


func _ready() -> void:
	_run.call_deferred()


func _say(lines: int, from: int, ending := "\n") -> void:
	var f := FileAccess.open(_log, FileAccess.READ_WRITE) if FileAccess.file_exists(_log) \
		else FileAccess.open(_log, FileAccess.WRITE)
	f.seek_end()
	for i in lines:
		if from + i == 3:
			f.store_string("ERROR: something broke\n   at: somewhere (file.gd:1)\nWARNING: something odd\n")
		f.store_string("line %d of the log, long enough to wrap now and then in a narrow console%s"
			% [from + i, ending if i == lines - 1 else "\n"])
	f.close()


func _refresh() -> void:
	_con._accum = ConsoleView._REFRESH_EVERY
	_con._process(0.0)
	for i in 3:
		await get_tree().process_frame


func _bar() -> VScrollBar:
	return _con._text.get_v_scroll_bar()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	_log = ProjectSettings.globalize_path(DIR).path_join("godot.log")
	Files.remove(_log)
	_say(TALL, 0)
	_con = ConsoleView.new()
	add_child(_con)
	await get_tree().process_frame
	_con._log_path = _log
	_con._on_toggle()
	await _refresh()
	await get_tree().process_frame
	for i in 30:
		if _con._reading.is_empty():
			break
		await get_tree().process_frame
	await get_tree().process_frame
	_ok(_con._at_bottom() and _bar().max_value > _bar().page,
		"opened, the console is at the bottom of a log longer than it shows")
	_ok(_con._text.text.begins_with("line 0 of") and _con._text.get_line_count() > TALL,
		"the whole log is shown, its first line too (%d lines, %d KB)" % [_con._text.get_line_count(),
			_con._text.text.length() / 1024])
	_con._offset = -1
	var read := _con._read_new()
	_ok(bool(read["whole"]) and not read.has("away") and String(read["text"]).begins_with("line 0 of"),
		"a log under ConsoleView.AT_ONCE is there as the console opens, no worker waited for")
	var hl := _con._text.syntax_highlighter
	var line_of := func(start: String) -> int:
		for i in _con._text.get_line_count():
			if _con._text.get_line(i).begins_with(start):
				return i
		return -1
	var color_at := func(i: int) -> Variant: return (hl.get_line_syntax_highlighting(i).get(0, {}) as Dictionary).get("color")
	_ok(color_at.call(line_of.call("ERROR:")) == LogHighlighter.ERROR
		and color_at.call(line_of.call("   at:")) == LogHighlighter.ERROR
		and color_at.call(line_of.call("WARNING:")) == LogHighlighter.WARNING and color_at.call(0) == null,
		"an error is red, the line under it too, a warning amber (control: a plain line is as the text is)")
	var key := InputEventKey.new()
	key.keycode = KEY_F
	key.ctrl_pressed = true
	key.pressed = true
	var away := Control.new()
	away.focus_mode = Control.FOCUS_ALL
	add_child(away)
	away.grab_focus()
	get_viewport().warp_mouse(Vector2(-50, -50))
	get_viewport().push_input(key)
	_ok(not _con._find.visible, "control: with the keys elsewhere, Ctrl+F does not open the console's find")
	_con._text.grab_focus()
	get_viewport().push_input(key.duplicate())
	_ok(_con._find.visible and _con._find._replace == null, "Ctrl+F in the console opens its find, find only")
	_con._find._find.text = "line 3999 of"
	_con._find._find.text_changed.emit("line 3999 of")
	_ok(_con._find._hits.size() == 1, "it finds in the log (%d)" % _con._find._hits.size())
	_con._find.close()
	away.queue_free()
	_say(20, TALL)
	await _refresh()
	_ok(_con._at_bottom(), "control: at the bottom, what is said next moves the view to it")
	_bar().value = 0.0
	await get_tree().process_frame
	_say(20, TALL + 20)
	await _refresh()
	_ok(_bar().value < 1.0, "scrolled up, what is said next leaves the view where it was: %.1f" % _bar().value)
	_ok(_con._text.text.contains("line %d of" % (TALL + 39)) and _con._text.text.count("line %d of " % (TALL + 5)) == 1,
		"only what is new is added, once")
	_say(1, TALL + 40, "")
	await _refresh()
	_ok(not _con._text.text.contains("line %d of" % (TALL + 40)), "a line still being written waits for its end")
	_con._on_toggle()
	_con._on_toggle()
	await _refresh()
	await get_tree().process_frame
	_ok(_con._at_bottom(), "opened from closed, it is at the bottom, wherever it was left")
	# (a warning every frame for half an hour)
	var flood := FileAccess.open(_log, FileAccess.WRITE)
	var some := "[x] WARNING: the same again, and where it was said from, as long as such a line is\n".repeat(2000)
	while flood.get_length() < ConsoleView.MOST * 20:
		flood.store_string(some)
	flood.store_string("the last of it\n")
	flood.close()
	_con._offset = -1
	_con._to_bottom = true
	var began := Time.get_ticks_msec()
	await _refresh()
	while not _con._reading.is_empty():
		await get_tree().process_frame
	await get_tree().process_frame
	var text := _con._text.text
	_ok(text.length() < ConsoleView.MOST + 1000 and text.begins_with("(") and text.get_slice("\n", 0).contains(_log)
		and text.ends_with("the last of it\n"), "a flood of a log is shown from its newest %d KB, said so (%s), in %d ms"
			% [text.length() / 1024, text.get_slice("\n", 0), Time.get_ticks_msec() - began])
	for i in 5:
		var more := FileAccess.open(_log, FileAccess.READ_WRITE)
		more.seek_end()
		more.store_string(some.repeat(5) + "more %d\n" % i)
		more.close()
		await _refresh()
		while not _con._reading.is_empty():
			await get_tree().process_frame
		_ok(_con._text.text.length() < ConsoleView.MOST + ConsoleView.PAST + 1000 and _con._text.text.ends_with("more %d\n" % i),
			"what is added never grows it past what it can lay out (%d KB)" % (_con._text.text.length() / 1024))
	_con.queue_free()
	await get_tree().process_frame
	Files.remove(_log)
	Files.remove(DIR)
	print("console_check: ", "ok" if _fails == 0 else "%d failed" % _fails)
	get_tree().quit(1 if _fails > 0 else 0)
