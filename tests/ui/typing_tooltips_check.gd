extends "res://tests/check_case.gd"

## typing_tooltips_check - a tooltip never covers what is being typed ([TypingTooltips]). A button with a tooltip and a text box
## in the app's window, the pointer moved by events and the engine's own tooltip timer waited out on its own clock:
##
##   godot --headless --path . --script res://tests/ui/typing_tooltips_check.gd
##
## - A key typed in the text box takes down the tooltip showing (control: before the key it shows; a key pressed with the
##   focus on the button takes nothing down).
## - While typing, none comes: not for a nudge of the pointer, and not for a move the engine starts a tooltip for.
## - Past [constant TypingTooltips.REACH] they come again, the caret still in its box.
## - A window open in the app's is watched as it is added: a key typed in its text box counts (control: with that window in
##   front and no text box in it holding the focus, a key the app's window hears first counts for nothing).

var _button: Button
var _box: LineEdit
var _watch: TypingTooltips
var _wait := 1.0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_wait = float(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec")) * 2.0 + 0.1
	# (a headless window is 64 px square, stretched: the things stand in a real-sized one, a pixel a pixel)
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(800, 600)
	_watch = TypingTooltips.new()
	root.add_child(_watch)
	_button = Button.new()
	_button.text = "A thing"
	_button.tooltip_text = "What the thing is."
	_button.position = Vector2(100, 100)
	_button.size = Vector2(240, 80)
	root.add_child(_button)
	_box = LineEdit.new()
	_box.position = Vector2(100, 300)
	_box.size = Vector2(240, 40)
	root.add_child(_box)
	await process_frame

	_button.grab_focus()
	await _move(Vector2(150, 130))
	_ok(_tips() == 1, "CONTROL: a tooltip shows where the pointer rests (%d)" % _tips())
	await _key()
	_ok(_tips() == 1 and not _watch.typing, "CONTROL: a key with the focus on a button takes no tooltip down (%d)" % _tips())

	# (a tooltip the engine takes down itself, and another after it: the watcher keeps no freed one)
	await _move(Vector2(150, 400))
	await _move(Vector2(160, 130))
	_ok(_tips() == 1, "a second tooltip shows after the first was taken down by a move away (%d)" % _tips())

	_box.grab_focus()
	await _key()
	_ok(_tips() == 0 and _watch.typing, "a key typed in a text box takes the tooltip down (%d showing)" % _tips())
	await _move(Vector2(153, 131))
	_ok(_tips() == 0, "none comes for a nudge of the pointer while typing (%d)" % _tips())
	await _move(Vector2(162, 130))
	_ok(_tips() == 0 and _watch.typing,
		"none comes for a move the engine starts a tooltip for, short of the reach (%d)" % _tips())
	await _move(Vector2(150.0 + TypingTooltips.REACH + 16.0, 130))
	_ok(_tips() == 1 and not _watch.typing and _box.has_focus(),
		"past the reach they come again, the caret still in its box (%d showing, typing %s, focus %s)"
			% [_tips(), _watch.typing, _box.has_focus()])
	await _key()
	_ok(_tips() == 0 and _watch.typing, "and typing again takes it down again (%d)" % _tips())

	# A window open in the app's own
	await _move(Vector2(150.0 + TypingTooltips.REACH * 3.0, 150))
	var win := Window.new()
	var inner := LineEdit.new()
	var other := Button.new()
	other.position = Vector2(0, 60)
	win.add_child(inner)
	win.add_child(other)
	root.add_child(win)
	win.popup(Rect2i(400, 300, 300, 200))
	win.grab_focus()
	other.grab_focus()
	await process_frame
	_ok(win.has_focus() and _box.has_focus(), "the window is in front, the app's text box still holding its own focus (%s, %s)"
		% [win.has_focus(), _box.has_focus()])
	await _key()
	_ok(not _watch.typing, "CONTROL: a key for a window in front, no text box of its own in focus, counts for nothing")
	inner.grab_focus()
	await _key(win)
	_ok(_watch.typing, "a key typed in a text box of a window opened later counts")
	win.queue_free()

	print("typing_tooltips_check: %s (%d failure%s)"
		% ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## The pointer moved to [param to], and the engine's tooltip timer waited out.
func _move(to: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = to
	e.global_position = to
	Input.parse_input_event(e)
	await create_timer(_wait).timeout
	await process_frame


## A letter's key pressed, as the app's window hears it, and then the window [param win] open in it that it is for.
func _key(win: Window = null) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_A
	e.unicode = 97
	e.pressed = true
	root.window_input.emit(e)
	if win != null:
		win.window_input.emit(e)
	await process_frame
	await process_frame


## How many tooltips show.
func _tips() -> int:
	var n := 0
	for p in root.find_children("*", "PopupPanel", true, false):
		var tip := p as PopupPanel
		if tip.theme_type_variation == TypingTooltips.TIP and tip.visible and not tip.is_queued_for_deletion():
			n += 1
	return n
