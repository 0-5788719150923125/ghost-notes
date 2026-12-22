extends Button
class_name StateButton

## StateButton - a button that says where a pipeline stands ([PipelineState]), and under the pointer what a press would do: "Idle"
## becomes "Regenerate", "Active" becomes "Stop". Where a press would make what waits, it says so at rest too, with how many steps
## wait ("Generate 7", "Try again 1"); where it stands is in the tooltip. One width whatever it says, so nothing beside it moves.
## Where a press does nothing it is frozen: the same words under the pointer as at rest.
##
## A PRESS DOES ONLY WHAT WAS READ: what a press does changes as work ends, so one that comes within [constant SETTLE] of the
## words changing under the pointer is let go, never a Stop that starts something.
##
## Use: [method stand] each refresh; [signal acted] hands on the action pressed (a key of [constant PipelineState.ACTIONS]).
##
## Test: tests/ui/pipeline_check.gd.

signal acted(action: String)

## How long new words stand under the pointer before a press is taken (ms).
const SETTLE := 450
## What it says is colored by where it stands.
## Green at work, blue where something waits for a press, red where something failed, and gray at rest; never yellow.
const COLORS := {"stopping": Color(0.72, 0.74, 0.78), "active": Color(0.45, 0.9, 0.55), "failed": Color(1.0, 0.5, 0.45),
	"stale": Color(0.6, 0.8, 1.0), "unfinished": Color(0.6, 0.8, 1.0), "idle": Color(0.72, 0.74, 0.78)}
## The actions said at rest as well as under the pointer, with their count.
const SAID_AT_REST := ["generate", "retry"]

var state: PipelineState = null

var _over := false
var _changed := -SETTLE          # when what a press does last changed under the pointer (ms)


func _init(points := 11) -> void:
	focus_mode = Control.FOCUS_NONE
	add_theme_font_size_override("font_size", points)
	mouse_entered.connect(_point.bind(true))
	mouse_exited.connect(_point.bind(false))
	pressed.connect(_press)


func _ready() -> void:
	custom_minimum_size.x = _widest()


## Where it stands is [param now], said at once; [param more] is said after it in the tooltip.
func stand(now: PipelineState, more := "") -> void:
	if state != null and state.action != now.action and _over:
		_changed = Time.get_ticks_msec()
	state = now
	disabled = now.action.is_empty()
	var color: Color = COLORS[now.key]
	for part: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		add_theme_color_override(part, color)
	var tip := now.told() + ("\n\n" + more if not more.is_empty() else "")
	if tooltip_text != tip:
		tooltip_text = tip
	_say()


func _say() -> void:
	if state == null:
		return
	var words := state.offered() if _over else _at_rest()
	if text != words:
		text = words


# What it says away from the pointer: the action with its count where a press would make what waits, else where it stands.
func _at_rest() -> String:
	if not state.action in SAID_AT_REST:
		return state.said()
	var label := String(PipelineState.ACTIONS[state.action]["label"])
	return label if state.named.is_empty() else "%s %d" % [label, state.named.size()]


func _point(over: bool) -> void:
	_over = over
	_say()


func _press() -> void:
	if state != null and not state.action.is_empty() and Time.get_ticks_msec() - _changed >= SETTLE:
		acted.emit(state.action)


# As wide as the widest it says, a count of two figures with it.
func _widest() -> float:
	var font := get_theme_font("font")
	var points := get_theme_font_size("font_size")
	var wide := 0.0
	for key: String in PipelineState.STATES:
		var row: Dictionary = PipelineState.STATES[key]
		var count := " 00" if key in ["failed", "unfinished", "stale"] else ""
		wide = maxf(wide, font.get_string_size(String(row["label"]) + count, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	for key: String in PipelineState.ACTIONS:
		var with := " 00" if key in SAID_AT_REST else ""
		wide = maxf(wide, font.get_string_size(String(PipelineState.ACTIONS[key]["label"]) + with,
			HORIZONTAL_ALIGNMENT_LEFT, -1, points).x)
	var box := get_theme_stylebox("normal")
	return ceilf(wide + box.get_minimum_size().x)
