extends TextEdit
class_name GrowingText

## GrowingText - a box written in that is as tall as what is written in it, its lines counted as they wrap at its width: no
## fewer than [member least], no more than [member most], and scrolling only past that. Every Refine's box is one ([TextRefine],
## [PropRefine]), so what is being written reads whole wherever it is written. Enter starts a new line and Shift+Enter sends
## ([signal sent]).
##
## Test: tests/ui/text_refine_check.gd.

## Shift+Enter pressed: what is written is to be sent.
signal sent

## The fewest lines it is tall, and the most before it scrolls.
var least := 3
var most := 12


## A box [param fewest] to [param tallest] lines tall, its lines wrapped at its width.
func _init(fewest := 3, tallest := 12) -> void:
	least = fewest
	most = maxi(tallest, fewest)
	wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_changed.connect(fit)
	text_set.connect(fit)
	# (its lines wrap again at a new width once it has one)
	resized.connect(func() -> void: fit.call_deferred())
	fit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		fit()


func _gui_input(e: InputEvent) -> void:
	var k := e as InputEventKey
	if k == null or not k.pressed or not k.shift_pressed or (k.keycode != KEY_ENTER and k.keycode != KEY_KP_ENTER):
		return
	accept_event()
	if not k.echo:
		sent.emit()


## Made as tall as its lines are now, within [member least] and [member most].
func fit() -> void:
	var lines := clampi(get_total_visible_line_count(), least, most)
	var box := get_theme_stylebox("normal")
	var tall := float(lines * get_line_height()) + (box.get_minimum_size().y if box != null else 0.0)
	if not is_equal_approx(custom_minimum_size.y, tall):
		custom_minimum_size.y = tall
