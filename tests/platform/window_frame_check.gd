extends "res://tests/probe_case.gd"

## window_frame_check - the maximize button in every window's title bar ([WindowFrame]).
##
##   tests/run_boot_probe.sh tests/platform/window_frame_check.gd 60
##
## A click on it fills the app's window with the window, another puts it back where it was; a double click on the title does the
## same. One closed maximized opens maximized ([method TextField.pop_up]), and the app's window sized, it fills it still. THE
## CONTROLS: a click on the bare title, a press dragged off the button and a click on it under another window change nothing.
## `--shot=FILE` draws it (with GHOST_PROBE_GPU=1).


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var root := get_tree().root
	var w := _window("One", Rect2i(300, 200, 700, 400))
	await _settle()
	var stood := Rect2i(w.position, w.size)
	var button := WindowFrame.button_rect(Rect2(stood)).get_center()
	await _click(Vector2(stood.position.x + 40, button.y))
	_ok(w.size == stood.size, "CONTROL: a click on the bare title changes nothing")
	w.position = stood.position
	await _press(button, true)
	await _press(button + Vector2(60, 40), false)
	_ok(w.size == stood.size, "CONTROL: a press dragged off the button is no click")
	w.position = stood.position
	var over := _window("Two", Rect2i(800, 100, 500, 300))
	await _settle()
	await _click(button)
	_ok(Rect2i(w.position, w.size) == stood, "CONTROL: under another window it is not clicked")
	over.queue_free()
	await _settle()
	await _click(button)
	_ok(WindowFrame.is_full(w) and Rect2i(w.position, w.size) == WindowFrame.room() and w.size.x > 1800,
		"a click fills the app's window (%s)" % Rect2i(w.position, w.size))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			var small := _window("Small", Rect2i(500, 300, 600, 300))
			await _settle()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(a.trim_prefix("--shot="))
			small.queue_free()
			await _settle()
	var was := root.content_scale_size
	root.content_scale_size = Vector2i(1500, 900)
	root.size_changed.emit()
	await _settle()
	_ok(WindowFrame.is_full(w) and w.size.x < 1800, "the app's window sized, it fills it still (%s)" % w.size)
	root.content_scale_size = was
	root.size_changed.emit()
	await _settle()
	w.hide()
	TextField.pop_up(w, self, Vector2(0.5, 0.5))
	await _settle()
	_ok(WindowFrame.is_full(w), "closed maximized, it opens maximized")
	await _click(WindowFrame.button_rect(Rect2(w.position, w.size)).get_center())
	_ok(Rect2i(w.position, w.size) == stood, "another click puts it back where it was (%s)" % Rect2i(w.position, w.size))
	await _click(Vector2(stood.position.x + 40, button.y), true)
	_ok(WindowFrame.is_full(w), "a double click on the title fills it too")
	for i in 5:
		await _click(WindowFrame.button_rect(Rect2(w.position, w.size)).get_center())
	_ok(Rect2i(w.position, w.size) == stood, "clicked on and on, it goes between the two (%s)" % Rect2i(w.position, w.size))
	await _click(button)
	w.position += Vector2i(90, 60)
	await _click(WindowFrame.button_rect(Rect2(w.position, w.size)).get_center())
	_ok(Rect2i(w.position, w.size) == stood, "dragged off its place while maximized, a click still puts it back (%s)"
		% Rect2i(w.position, w.size))
	w.queue_free()
	await _settle()
	print("window_frame_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _window(title: String, r: Rect2i) -> Window:
	var w := Window.new()
	w.title = title
	w.visible = false
	add_child(w)
	var bg := PanelContainer.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	w.add_child(bg)
	w.popup(r)
	w.size = r.size
	w.position = r.position
	return w


## A click as a hand makes it: the pointer wanders a little between the press and the release, and the window held goes with it.
func _click(at: Vector2, twice := false) -> void:
	await _press(at, true, twice)
	var m := InputEventMouseMotion.new()
	m.position = get_tree().root.get_final_transform() * (at + Vector2(3, 2))
	m.global_position = m.position
	m.relative = Vector2(3, 2)
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	_hand(m)
	await _settle()
	await _press(at + Vector2(3, 2), false)


## A button's press or release through the engine's own input - or, where no display delivers it, as the app's window hears it:
## told of first, then handed to what stands in it.
func _press(at: Vector2, down: bool, twice := false) -> void:
	var root := get_tree().root
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.double_click = twice
	e.position = root.get_final_transform() * at
	e.global_position = e.position
	_hand(e)
	await _settle()


func _hand(e: InputEvent) -> void:
	var root := get_tree().root
	if DisplayServer.get_name() == "headless":
		root.window_input.emit(e)
		root.push_input(e)
	else:
		Input.parse_input_event(e)
		Input.flush_buffered_events()


func _settle() -> void:
	for i in 3:
		await get_tree().process_frame
