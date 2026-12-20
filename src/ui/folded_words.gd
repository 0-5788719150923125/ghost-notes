extends Label
class_name FoldedWords

## FoldedWords - words of any length in a panel that has no room for any length: as many lines as it is given, the last ending in
## "…" where there is more, and a click stands them whole, another folded again. Nothing is cut from what it holds.
##
##   FoldedWords.new(answer, 8, 14)


## [param words] in at most [param lines] lines of letters [param size] large (0 the theme's).
func _init(words: String, lines: int, size := 0) -> void:
	text = words
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	max_lines_visible = lines
	if size > 0:
		add_theme_font_size_override("font_size", size)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events = true
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT \
			and (max_lines_visible < 0 or get_line_count() > lines):
			accept_event()
			max_lines_visible = lines if max_lines_visible < 0 else -1)
