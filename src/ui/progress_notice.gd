extends CanvasLayer
class_name ProgressNotice

## ProgressNotice - a small notice at the top of the frame with a bar under its line, up for as long as something is under way
## and never taking a click: what ghost installs ([ProvisionBadge]), and new code being taken up ([Successor]).
##
##   notice.say("Updating Ghost Notes  ·  12 s", ProgressNotice.share(12.0, 20.0))
##   notice.done()

const COL_TEXT := Color(0.78, 0.84, 0.94)
const COL_BAR := Color(0.45, 0.66, 1.0)

## How far down the frame it stands.
var top := 12.0

var _panel: PanelContainer
var _label: Label
var _bar: ProgressBar


func _init() -> void:
	layer = 252
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	var sb := Controls.box(Color(0.06, 0.07, 0.10, 0.88), 6, Color(0.20, 0.26, 0.36), 1)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 7
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var col := Controls.column(4)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(col)
	_label = Controls.label("", 12)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_color_override("font_color", COL_TEXT)
	col.add_child(_label)
	_bar = ProgressBar.new()
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(300, 4)
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.add_theme_stylebox_override("background", Controls.box(Color(0.16, 0.19, 0.25), 2))
	_bar.add_theme_stylebox_override("fill", Controls.box(COL_BAR, 2))
	col.add_child(_bar)


func _ready() -> void:
	# (the offsets with it: an anchor alone, set on a control that stands somewhere, keeps it where it stands)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_panel.offset_top = top


## Up, saying [param line], its bar [param part] of the way (0..1); below 0 it only moves, nobody knowing how far.
func say(line: String, part: float) -> void:
	_panel.visible = true
	_label.text = line
	_bar.indeterminate = part < 0.0
	if part >= 0.0:
		_bar.value = part


func done() -> void:
	_panel.visible = false


func is_up() -> bool:
	return _panel.visible


## How far along something of no known end is, [param took] seconds in, where it took [param usual] before: nine tenths of the
## way by then, and slower and slower after, so the bar always moves and never says it is over.
static func share(took: float, usual: float) -> float:
	return 1.0 - pow(0.1, maxf(took, 0.0) / maxf(usual, 0.1))
