extends VBoxContainer
class_name AgentLogView

## AgentLogView - an [AgentLog] on a panel: what the agent is doing now and for how long, then its messages, the newest at the
## foot over that and each older one pushed up, each with when it came in its run and what was done after it. [method tell] brings
## it up to date in place.
##
## IT IS NEVER TALLER THAN A FEW MESSAGES, HOWEVER MANY THERE ARE, and nothing in it scrolls: the one being read stands whole (up
## to its [constant FALLS] lines), each further from it in fewer lines, smaller and fainter, and those past the last step are a
## line saying how many there are. A click on any brings it to the middle - on one of those lines, the next of them. The newest is
## the one being read until another is clicked, and again once it is clicked itself.
##
## Test: tests/agent/agent_log_unit.gd.

const SIZE := 14
const SMALL := 12
const NOW := Color(0.3, 1.0, 0.85, 0.95)
const YOURS := Color(0.85, 0.9, 1.0, 0.9)
const QUIET := Color(0.6, 0.68, 0.8, 0.9)
## By how far a message is from the one being read: the most lines it may have, its letters, how strong it is, and whether what
## was done after it is said.
const FALLS := [
	{"lines": 12, "size": 14, "strong": 1.0, "did": true},
	{"lines": 3, "size": 13, "strong": 0.85, "did": true},
	{"lines": 2, "size": 12, "strong": 0.7, "did": false},
	{"lines": 1, "size": 12, "strong": 0.55, "did": false},
	{"lines": 1, "size": 11, "strong": 0.42, "did": false},
]

var _now: Label
var _after: Label                    # the newer ones there is no room for, and the older
var _before: Label
var _rows: Array[Control] = []       # by line
var _words: Array[Label] = []        # ...what it says, null for one that only did something
var _tallies: Array[Label] = []
var _read := -1                      # the one being read, -1 the newest
var _hidden_last := false            # the last is shown elsewhere


func _init() -> void:
	add_theme_constant_override("separation", 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_now = Controls.words("", SIZE)
	_now.mouse_filter = Control.MOUSE_FILTER_STOP
	_now.add_theme_color_override("font_color", NOW)
	_now.max_lines_visible = 2
	_now.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_before = _more()
	_after = _more()
	add_child(_now)


func _more() -> Label:
	var l := Controls.label("", SMALL)
	l.add_theme_color_override("font_color", QUIET)
	l.visible = false
	_press(l, func() -> void: read(int(l.get_meta(&"to"))))
	add_child(l)
	return l


## What [param log] says now; [param going] while its agent is at work. A last message that is [param shown] elsewhere is left
## out.
func tell(log: AgentLog, going: bool, shown := "") -> void:
	_now.visible = going
	if going:
		var for_s := int(Time.get_unix_time_from_system()) - log.since
		_now.text = "▸ %s%s" % [log.doing, " · " + Clock.text(for_s) if for_s >= 3 else ""]
		_now.tooltip_text = log.raw
	var had := _rows.size()
	if log.lines.size() < had:
		for r in _rows:
			r.queue_free()
		_rows.clear()
		_words.clear()
		_tallies.clear()
		_read = -1
	for i in range(_rows.size(), log.lines.size()):
		var row := _row(log.lines[i], i)
		add_child(row)
		move_child(row, _after.get_index())
		_rows.append(row)
		if had > 0:
			Comings.fade(row)
	for i in log.lines.size():
		_tallies[i].text = log.lines[i].tally()
	var hidden := not shown.is_empty() and not _rows.is_empty() and log.lines[-1].text.strip_edges() == shown.strip_edges()
	if had != _rows.size() or hidden != _hidden_last or had == 0:
		_hidden_last = hidden
		_stand()
	else:
		for i in _tallies.size():
			_tallies[i].visible = _tallies[i].visible or (not _tallies[i].text.is_empty() and absi(i - being_read()) < 2)


## How many messages it has, those there is no room for among them.
func count() -> int:
	return _rows.size() - (1 if _hidden_last else 0)


## Message [param i] read from now on, whole; the newest again follows what comes.
func read(i: int) -> void:
	_read = clampi(i, 0, count() - 1)
	if _read == count() - 1:
		_read = -1
	_stand()


## Which message stands whole now.
func being_read() -> int:
	return _read if _read >= 0 else count() - 1


# Every message as far from the one being read as it is.
func _stand() -> void:
	var at := being_read()
	var reach := FALLS.size() - 1
	for i in _rows.size():
		var off := absi(i - at)
		_rows[i].visible = i < count() and off <= reach
		if not _rows[i].visible:
			continue
		var fall: Dictionary = FALLS[off]
		_rows[i].modulate.a = float(fall["strong"])
		_tallies[i].visible = bool(fall["did"]) and not _tallies[i].text.is_empty()
		var w := _words[i]
		if w == null:
			_tallies[i].visible = not _tallies[i].text.is_empty()
			continue
		w.max_lines_visible = int(fall["lines"])
		w.add_theme_font_size_override("font_size", int(fall["size"]))
	_tell_more(_after, count() - 1 - at - reach, "after", at + reach + 1)
	_tell_more(_before, at - reach, "before", at - reach - 1)


func _tell_more(l: Label, n: int, where: String, to: int) -> void:
	l.visible = n > 0
	l.text = "%d %s" % [n, where]
	l.set_meta(&"to", to)


func _press(c: Control, does: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(e: InputEvent) -> void:
		var b := e as InputEventMouseButton
		if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT:
			c.accept_event()
			does.call())
	# (the wheel is the panel's)
	c.mouse_force_pass_scroll_events = true


func _row(l: AgentLog.Line, i: int) -> Control:
	var row := Controls.row(8)
	_press(row, func() -> void: read(i))
	var when := Controls.label("You" if l.who == AgentLog.YOU else Clock.text(l.at) if l.at >= 0 else "", SMALL)
	when.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	when.custom_minimum_size.x = 38
	when.add_theme_color_override("font_color", QUIET)
	row.add_child(when)
	var col := Controls.column(1)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var words: Label = null
	if not l.text.is_empty():
		words = Controls.words(l.text, SIZE)
		words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if l.who == AgentLog.YOU:
			words.add_theme_color_override("font_color", YOURS)
		col.add_child(words)
	_words.append(words)
	var did := Controls.words("", SMALL)
	did.max_lines_visible = 2
	did.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	did.add_theme_color_override("font_color", QUIET)
	col.add_child(did)
	_tallies.append(did)
	return row
