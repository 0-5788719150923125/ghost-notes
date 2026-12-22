extends VBoxContainer
class_name AgentLogView

## AgentLogView - an [AgentLog] on a panel: its last few steps, a line each, the newest at the foot and each older one over it and
## fainter, all in one color but the step under way. A step with more to say than its line is whole on hover, and a click stands
## it whole in its place until another. Under them, what it has changed so far ([AgentTally]): where, and by how much. [method
## tell] brings it up to date in place.
##
##   AgentLogView.new()       AgentLogView.new(1)       the last [constant SHOWN], or as many as said
##
## Test: tests/agent/agent_log_unit.gd.

const SHOWN := 5
const SIZE := 14
const NOW := Color(0.3, 1.0, 0.85)
const PAST := Color(0.8, 0.86, 0.95)
## How strong each is, the newest first.
const STRONG := [0.95, 0.75, 0.6, 0.48, 0.38]

var _rows: Array[Label] = []         # the oldest first
var _steps: Array[AgentLog.Step] = []  # ...the step each says, null for none
var _whole: AgentLog.Step            # the one standing whole
var _told := false
var _tally: Label                    # what it has changed so far
## The color of what it has changed.
const CHANGED := Color(0.98, 0.82, 0.55)


func _init(most := SHOWN) -> void:
	add_theme_constant_override("separation", 3)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in most:
		var l := Controls.words("", SIZE)
		l.visible = false
		l.max_lines_visible = 1
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		# (the wheel is the panel's)
		l.mouse_force_pass_scroll_events = true
		l.gui_input.connect(_clicked.bind(i))
		add_child(l)
		_rows.append(l)
		_steps.append(null)
	_tally = Controls.words("", SIZE - 1)
	_tally.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tally.add_theme_color_override("font_color", CHANGED)
	_tally.visible = false
	add_child(_tally)


## What [param log] says now; [param going] while its agent is at work.
func tell(log: AgentLog, going: bool) -> void:
	var most := _rows.size()
	var newest := _steps[-1]
	for i in most:
		var at := log.steps.size() - most + i
		var step: AgentLog.Step = log.steps[at] if at >= 0 else null
		_steps[i] = step
		var l := _rows[i]
		var said := _said(step) if step != null else log.doing if going and i == most - 1 else ""
		l.visible = not said.is_empty()
		if l.text != said:
			l.text = said
			l.tooltip_text = said
		l.max_lines_visible = -1 if step != null and step == _whole else 1
		var live := going and i == most - 1 and (step == null or log.live())
		l.add_theme_color_override("font_color", NOW if live
			else Color(PAST, float(STRONG[mini(most - 1 - i, STRONG.size() - 1)])))
	var changed := log.tally.said()
	_tally.visible = not changed.is_empty()
	if _tally.text != "Changed: " + changed:
		_tally.text = "Changed: " + changed
		_tally.tooltip_text = "What this agent has changed so far, and where"
	if _told and _steps[-1] != newest:
		Comings.fade(_rows[-1])
	_told = true


## What is shown, the oldest first.
func shown() -> PackedStringArray:
	var out := PackedStringArray()
	for l in _rows:
		if l.visible:
			out.append(l.text)
	return out


static func _said(step: AgentLog.Step) -> String:
	return ("You: " if step.who == AgentLog.YOU else "") + " ".join(step.words().split("\n", false))


func _clicked(e: InputEvent, i: int) -> void:
	var b := e as InputEventMouseButton
	if b == null or not b.pressed or b.button_index != MOUSE_BUTTON_LEFT or _steps[i] == null:
		return
	accept_event()
	_whole = null if _whole == _steps[i] else _steps[i]
	for k in _rows.size():
		_rows[k].max_lines_visible = -1 if _whole != null and _steps[k] == _whole else 1
