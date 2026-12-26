extends Control
class_name StatusLights

## StatusLights - the row of colored indicator lights in a button's top right corner: one light for each thing
## the button reports on, in that thing's color. The button's own mark stays white and says what it is
## or where it stands; the lights say how. EVERY ROW BUTTON IS SEATED ALIKE, lit or not ([method seat], [Shell]'s row): its
## mark in its bottom left corner and the lights' place in its top right, each [constant MARGIN] in, so the marks stand in one
## line along the row and the lights in another.
##
##   StatusLights.seat(button)                 # every row button (Shell.row_button does it)
##   var lights := StatusLights.on(button)
##   lights.show_colors([Color.GREEN, Color.RED])

## A light's diameter, and the gap between two (pixels).
const SIZE := 7.0
const GAP := 2.0
## From the button's top and right edges to the row.
const INSET := 5.0
## From the button's bottom and left edges to its mark, and the mark's room (pixels): what is left of a square row button is
## kept on the top and right, for the lights.
const MARGIN := 6.0
const MARK := 18.0

var _colors: Array[Color] = []


## A row of lights on [param button], empty until [method show_colors].
static func on(button: Control) -> StatusLights:
	var l := StatusLights.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	button.add_child(l)
	return l


## [param button], exactly a square [param side] px across, with its mark in its bottom left corner [constant MARGIN] in: what it
## shows (an icon or words) brought down to there, every state's box fitted round it as it changes (its words or their size set
## after it joined the row), so nothing makes it larger.
static func seat(button: Button, side: float) -> void:
	button.custom_minimum_size = Vector2(side, side)
	button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.vertical_icon_alignment = VERTICAL_ALIGNMENT_BOTTOM
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_fit(button, side)
	if not button.minimum_size_changed.is_connected(_fit):
		button.minimum_size_changed.connect(_fit.bind(button, side))


# Every state's box of [param button] round what it shows now, that brought to its bottom left corner.
static func _fit(button: Button, side: float) -> void:
	var tall := 0.0
	if button.icon != null:
		tall = float(button.icon.get_height())
	if not button.text.is_empty():
		var font := button.get_theme_font("font")
		if font != null:
			tall = maxf(tall, font.get_height(button.get_theme_font_size("font_size")))
	var top := maxf(side - MARGIN * 2.0 - tall, 0.0)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var box := button.get_theme_stylebox(state, "Button")
		if box == null:
			continue
		if is_equal_approx(box.content_margin_top, top) and is_equal_approx(box.content_margin_left, MARGIN) \
				and is_equal_approx(box.content_margin_bottom, MARGIN) and is_zero_approx(box.content_margin_right):
			continue
		box = box.duplicate()
		box.content_margin_left = MARGIN
		box.content_margin_bottom = MARGIN
		box.content_margin_top = top
		box.content_margin_right = 0.0
		button.add_theme_stylebox_override(state, box)


## Where a mark [param mark] px across stands in a button seated [param side] px across ([method seat]): its top left corner.
static func mark_at(side: Vector2, mark: Vector2) -> Vector2:
	return Vector2(MARGIN + (MARK - mark.x) * 0.5, side.y - MARGIN - MARK + (MARK - mark.y) * 0.5)


## Light one light for each of [param colors], left to right; none for an empty list.
func show_colors(colors: Array[Color]) -> void:
	if colors == _colors:
		return
	_colors = colors.duplicate()
	queue_redraw()


func _draw() -> void:
	var r := SIZE * 0.5
	var x := size.x - INSET - r
	for i: int in range(_colors.size() - 1, -1, -1):
		draw_circle(Vector2(x, INSET + r), r, _colors[i], true, -1.0, true)
		x -= SIZE + GAP
