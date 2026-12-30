extends Button
class_name StateButton

## StateButton - the one button that makes a note: it says where the making stands ([PipelineState]) and a press moves it on.
## Generate becomes Generating, Generating pressed becomes Stopping and then Resume, and all made it is Regenerate. The mark
## before the word is what a press does (play, stop, again), the number after it how many steps are left. ALL OF IT IS SAID AT
## REST: the words are the same under the pointer, and it has no tooltip.
##
## SMALL AND QUIET, as the row's own buttons are: dark, its words and mark in the color of where it stands, no frame. Where a
## press does nothing it is frozen, and where there is nothing to press it is not there ([method PipelineState.shown]).
##
## A PRESS DOES ONLY WHAT WAS READ: what a press does changes as work ends, so one that comes within [constant SETTLE] of the
## words changing under the pointer is let go, never a Stop that starts something.
##
## Use: [method stand] each refresh; [signal acted] hands on the action pressed (one of [constant PipelineState.ACTIONS]). Over
## the row's buttons, by [method Shell.over_row].
##
## Test: tests/ui/pipeline_check.gd.

signal acted(action: String)

## How long new words stand under the pointer before a press is taken (ms).
const SETTLE := 450
## Green at work, blue where something waits for a press, red where something failed, and gray at rest; never yellow.
const COLORS := {"stopping": Color(0.72, 0.74, 0.78), "active": Color(0.45, 0.9, 0.55), "stopped": Color(0.6, 0.8, 1.0),
	"failed": Color(1.0, 0.5, 0.45), "stale": Color(0.6, 0.8, 1.0), "unfinished": Color(0.6, 0.8, 1.0),
	"idle": Color(0.72, 0.74, 0.78)}
const GROUND := Color(0.06, 0.06, 0.07, 0.85)
const MARK_PX := 12

var state: PipelineState = null

var _changed := -SETTLE          # when what a press does last changed under the pointer (ms)
var _drawn := ""                 # the state its colors are of


func _init(points := 12) -> void:
	focus_mode = Control.FOCUS_NONE
	add_theme_font_size_override("font_size", points)
	add_theme_constant_override("h_separation", 6)
	pressed.connect(_press)


## Where it stands is [param now], said at once.
func stand(now: PipelineState) -> void:
	if state != null and state.action != now.action and is_inside_tree() and is_hovered():
		_changed = Time.get_ticks_msec()
	state = now
	disabled = now.action.is_empty()
	visible = now.shown()
	if text != now.said():
		text = now.said()
	icon = Icons.texture(now.icon(), MARK_PX) if not now.icon().is_empty() else null
	if _drawn != now.key:
		_drawn = now.key
		_color(COLORS[now.key])


func _color(color: Color) -> void:
	for part: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "icon_normal_color",
			"icon_hover_color", "icon_pressed_color", "icon_disabled_color"]:
		add_theme_color_override(part, color)
	for look: Array in [["normal", 0.0], ["hover", 0.1], ["pressed", 0.05], ["disabled", 0.0]]:
		var box := Controls.box(GROUND.lightened(float(look[1])), 3)
		box.content_margin_left = 9
		box.content_margin_right = 10
		box.content_margin_top = 4
		box.content_margin_bottom = 4
		add_theme_stylebox_override(String(look[0]), box)


func _press() -> void:
	if state != null and not state.action.is_empty() and Time.get_ticks_msec() - _changed >= SETTLE:
		acted.emit(state.action)
