extends CanvasLayer
class_name ConsoleView

## The in-app console - a live tail of Godot's own log file. print(), push_warning(), push_error() and
## engine SCRIPT ERRORs land in user://logs/godot*.log, which a compiled app or launcher run never shows.
## The `>_` toggle on the shared bottom-right row opens a panel tailing the newest log live. Part of the
## shared Chrome (chrome.gd), so every mode carries it.
##
## What the terminal shows, this shows: a child started with Subprocess.start has its output echoed into
## godot's log as `[tag] line`, and a Godot child of this project logs to a file of its own
## (Subprocess.own_log) rather than truncating this one. A child with a log file of its own
## (Subprocess.start_logged / start_redirected) is echoed by its owner when a step finishes (see
## mask_editor._yt_echo_log). Release builds flush the log on every line
## (application/run/flush_stdout_on_print) because ghost quits by SIGKILL.
##
## THE WHOLE LOG, NEVER A TAIL: the session's log is read whole (on a worker) and every line kept, up to [constant MOST] bytes:
## the text box lays out every line it holds on the app's thread, so of a longer log it has the newest, under a line that says
## how much is before them and where. IT FOLLOWS THE NEWEST LINES
## ONLY FROM THE BOTTOM: what is new since it last looked is appended, whole lines only, and the view moves with it only where it
## was already at the bottom - scrolled up to read or copy, it stays put, a selection kept. Opened from closed, it is at the
## bottom. Errors are red and warnings amber ([LogHighlighter]); Ctrl+F, or the magnifier, finds in it ([FindBar], find only),
## while the keys or the pointer are in the console.

const _REFRESH_EVERY := 0.5
## A log this short (bytes) is read where it is asked for, so it is there as the console opens: a worker may have to wait behind
## a world being built.
const AT_ONCE := 512 * 1024
## The most of the log shown (bytes), and how far past it what is added may take it before it is cut to that again.
const MOST := 2 * 1024 * 1024
const PAST := 1024 * 1024

var _toggle: Button
var _panel: PanelContainer
var _text: TextEdit
var _find: FindBar
var _log_path := ""
var _accum := 0.0
var _shown := 0            # bytes of text in the view
var _offset := -1          # bytes of the log shown so far; -1 for nothing yet, -2 for a note that there is no log
var _to_bottom := false    # opened from closed: the next refresh lands at the bottom
var _reading := {}         # the log being read whole on a worker: {task, box}


func _ready() -> void:
	layer = 251   # one above the exporter's furniture (250) - same row, never under it
	_toggle = Button.new()
	_toggle.icon = Icons.texture("console", 20)
	_toggle.tooltip_text = "Console - the app's own log output (print, warnings, errors), live"
	_toggle.focus_mode = Control.FOCUS_NONE
	_toggle.custom_minimum_size = Vector2(40, 40)
	_toggle.pressed.connect(_on_toggle)
	#The row's (Chrome.row_button), which places it; with no Chrome, at its old slot.
	var ch := Chrome.of(self)
	if ch != null:
		ch.row_button(&"console", _toggle)
		ch.register_panel(&"console", func() -> void: _panel.visible = false)
	else:
		Shell.in_corner(_toggle, 0.0, 2)
		add_child(_toggle)

	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_panel.offset_left = -Shell.ROW_MARGIN - 640
	_panel.offset_right = -Shell.ROW_MARGIN
	_panel.offset_top = -Shell.ROW_TOP - 8.0 - 380
	_panel.offset_bottom = -Shell.ROW_TOP - 8.0
	_panel.visible = false
	add_child(_panel)

	# read, never written: Ctrl+C and Ctrl+A on it, every line kept
	_text = TextEdit.new()
	_text.editable = false
	_text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_text.context_menu_enabled = true
	_text.add_theme_font_size_override("font_size", 12)
	_text.add_theme_color_override("font_readonly_color", Color(0.88, 0.89, 0.91))
	_text.custom_minimum_size = Vector2(620, 360)
	_text.syntax_highlighter = LogHighlighter.new()
	_find = FindBar.new(_text, true)
	_find.scope = _panel
	var stack: Control = _find.stack()
	stack.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_panel.add_child(stack)
	Accessibility.place(_panel)


func _on_toggle() -> void:
	_panel.visible = not _panel.visible
	#One panel above the row at a time: opening this closes the others (Chrome.panel_opened)
	var ch := Chrome.of(self)
	if ch != null:
		if _panel.visible:
			ch.panel_opened(&"console")
		else:
			ch.panel_closed(&"console")
	if _panel.visible:
		_accum = _REFRESH_EVERY   # first refresh lands this frame, not half a second in
		_to_bottom = true


func _process(dt: float) -> void:
	if not _panel.visible:
		return
	if not _reading.is_empty():
		_take_whole()
		return
	_accum += dt
	if _accum < _REFRESH_EVERY:
		return
	_accum = 0.0
	var at_end := _to_bottom or _at_bottom()
	var got := _read_new()
	if bool(got.get("away", false)):
		return
	var said := String(got["text"])
	if bool(got["whole"]):
		_text.text = said
	elif not said.is_empty():
		var last := _text.get_line_count() - 1
		_text.insert_text(said, last, _text.get_line(last).length(), false, false)
	elif not _to_bottom:
		return
	# (nothing here is undone: the log is read, never edited)
	_text.clear_undo_history()
	if at_end:
		_to_bottom = false
		_scroll_end.call_deferred()


## The log read whole on its worker taken, once it is: the view drawn from it, at the bottom.
func _take_whole() -> void:
	if not WorkerThreadPool.is_task_completed(int(_reading["task"])):
		return
	WorkerThreadPool.wait_for_task_completion(int(_reading["task"]))
	var box: Dictionary = _reading["box"]
	_reading = {}
	_offset = int(box.get("offset", 0))
	_shown = mini(_offset, MOST)
	_text.text = String(box.get("text", ""))
	_text.clear_undo_history()
	_to_bottom = false
	_scroll_end.call_deferred()


## Whether the view is at the newest line (or everything fits): only then does what is new move it.
func _at_bottom() -> bool:
	var bar := _text.get_v_scroll_bar()
	return bar.value + bar.page >= bar.max_value - 2.0


func _scroll_end() -> void:
	var last := _text.get_line_count() - 1
	_text.set_line_as_last_visible(last, _text.get_line_wrap_count(last))


## The current session's log. The engine writes to the configured path (user://logs/godot.log by default)
## and renames previous runs to timestamped backups, which sort above "godot.log", so "newest by filename"
## picks a stale log. Ask the project setting for the live file; fall back to newest by mtime only if the
## setting is missing.
func _resolve_log() -> String:
	var configured := String(ProjectSettings.get_setting(
		"debug/file_logging/log_path", "user://logs/godot.log"))
	if FileAccess.file_exists(configured):
		return configured
	var dir := DirAccess.open("user://logs")
	if dir == null:
		return ""
	var best := ""
	var best_mtime := 0
	for f in dir.get_files():
		if not f.ends_with(".log"):
			continue
		var p := "user://logs/" + f
		var mt := FileAccess.get_modified_time(p)
		if mt > best_mtime:
			best_mtime = mt
			best = p
	return best


## What the log has said since it was last read: `{text, whole}` - whole lines only (the rest of a line waits for its end), and
## `whole` where the view is to be drawn again from the whole log (the first read, or a log rotated or cut short): that one read
## on a worker ([method _read_whole], `away` until it lands).
func _read_new() -> Dictionary:
	if _log_path.is_empty():
		_log_path = _resolve_log()
	var said := ""
	if _log_path.is_empty():
		said = "(no log file - is debug/file_logging/enable_file_logging off?)"
	var f := FileAccess.open(_log_path, FileAccess.READ) if said.is_empty() else null
	if f == null and said.is_empty():
		said = "(could not open %s)" % _log_path
	if f == null:
		var first := _offset != -2
		_offset = -2
		return {"text": said if first else "", "whole": first}
	var sz := int(f.get_length())
	if _offset < 0 or sz < _offset or _shown + sz - _offset > MOST + PAST:
		var box := {}
		var path := _log_path
		if sz <= AT_ONCE:
			_read_whole(path, box)
			_offset = int(box["offset"])
			_shown = _offset
			return {"text": box["text"], "whole": true}
		_reading = {"box": box, "task": WorkerThreadPool.add_task(func() -> void: _read_whole(path, box), true,
			"the console's log read whole")}
		return {"text": "", "whole": false, "away": true}
	if _offset >= sz:
		return {"text": "", "whole": false}
	f.seek(_offset)
	var buf := f.get_buffer(sz - _offset)
	var last := buf.rfind(10)
	if last < 0:
		return {"text": "", "whole": false}
	_offset += last + 1
	_shown += last + 1
	return {"text": buf.slice(0, last + 1).get_string_from_utf8(), "whole": false}


## The log at [param path] read into [param box]: `text` (its whole lines, the newest [constant MOST] bytes of them) and `offset`
## (the bytes of the log up to their end). A worker's.
static func _read_whole(path: String, box: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		box["text"] = "(could not open %s)" % path
		box["offset"] = 0
		return
	var sz := int(f.get_length())
	var from := maxi(sz - MOST, 0)
	f.seek(from)
	var buf := f.get_buffer(sz - from)
	var last := buf.rfind(10)
	var first := buf.find(10) + 1 if from > 0 else 0
	box["offset"] = from + last + 1
	box["text"] = buf.slice(first, last + 1).get_string_from_utf8() if last >= first else ""
	if from > 0:
		box["text"] = "(%s before this: %s)\n%s" % [String.humanize_size(from + first), ProjectSettings.globalize_path(path),
			box["text"]]


## Lift the toggle - and the panel above it - clear of whatever the mode has put along the bottom of the
## frame. See Chrome.bottom_inset.
func set_bottom_inset(v: float) -> void:
	if _toggle != null and _toggle.get_parent() == self:      # in the row, the row moves it
		Shell.on_floor(_toggle, v)
	if _panel != null:
		_panel.offset_top = -Shell.ROW_TOP - 8.0 - 380.0 - v
		_panel.offset_bottom = -Shell.ROW_TOP - 8.0 - v
