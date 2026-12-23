extends Control
class_name ScrollFrames

## ScrollFrames - the edges of panels cut by a scroll's view, drawn again along that view's edge, so a card half scrolled out
## stays framed all round rather than open where the view cuts it.
##
##   var frames := ScrollFrames.new(scroll)     # laid over the scroll, under anything pinned over it
##   frames.parts = func() -> Array: return [card, ...]
##
## Each part's own "panel" stylebox is drawn, its border only, over the part's rect clipped to the view.

var parts := Callable()

var _scroll: ScrollContainer


func _init(scroll: ScrollContainer) -> void:
	_scroll = scroll
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not parts.is_valid() or not is_visible_in_tree():
		return
	var view := _scroll.get_global_rect()
	var back := get_global_transform().affine_inverse()
	for part: Control in parts.call():
		if part == null or not part.is_visible_in_tree() or not _scroll.is_ancestor_of(part):
			continue
		var whole := part.get_global_rect()
		var seen := whole.intersection(view)
		if seen.size.y <= 0.0 or seen.is_equal_approx(whole):
			continue
		var box := part.get_theme_stylebox("panel") as StyleBoxFlat
		if box == null:
			continue
		var edge := box.duplicate() as StyleBoxFlat
		edge.draw_center = false
		edge.shadow_size = 0
		draw_style_box(edge, back * seen)
