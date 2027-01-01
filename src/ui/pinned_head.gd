extends PanelContainer
class_name PinnedHead

## PinnedHead - the titles of what is being scrolled through in a list that runs upward ([member EntryCard.upward]), held at the
## foot of the view while their own are below it: the card's, and over it the entry's inside that card. It leaves with the end of
## what it names, pushed down by it, and a click on it goes back to its foot.
##
##   var pin := PinnedHead.new(scroll)          # laid over the scroll, as wide as what it names
##   pin.heads = func() -> Array: return [{"part": card, "name": "Assistant", "color": green}, {"part": row, ...}]
##
## `heads` are asked once a frame while the list is seen, the outer before the inner; `part` is the whole of what is named.

## How much of a part's foot is gone before its title is held, and how tall a title held is.
const FOOT := 8.0
const TALL := 32.0
const SIZES := [17, 14]
const GROUND := Color(0.085, 0.09, 0.105, 0.98)

var heads := Callable()

var _scroll: ScrollContainer
var _names: Array[Label] = []
var _parts: Array[Control] = [null, null]
var _box := Controls.box(GROUND, 5)


func _init(scroll: ScrollContainer) -> void:
	_scroll = scroll
	visible = false
	_box.set_content_margin_all(5)
	_box.content_margin_left = 12
	_box.content_margin_right = 12
	_box.shadow_color = Color(0, 0, 0, 0.5)
	_box.shadow_size = 6
	add_theme_stylebox_override("panel", _box)
	var col := Controls.column(0)
	add_child(col)
	for i in SIZES.size():
		var l := Controls.label("", SIZES[i])
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.mouse_force_pass_scroll_events = true
		l.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		l.gui_input.connect(func(e: InputEvent) -> void:
			var b := e as InputEventMouseButton
			if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(_parts[i]):
				_scroll.scroll_vertical += roundi(_under(_parts[i]) + room(_parts[i])))
		_names.append(l)
		col.add_child(l)
	# (the entry's over the card's)
	col.move_child(_names[1], 0)


## How much of the view's foot is taken over [param part] by the titles of what it stands in.
func room(part: Control) -> float:
	return TALL if is_instance_valid(_parts[0]) and _parts[0] != part and _parts[0].is_ancestor_of(part) else 0.0


# How far the foot of [param part] is under the view's.
func _under(part: Control) -> float:
	return part.global_position.y + part.size.y - _scroll.global_position.y - _scroll.size.y


func _process(_delta: float) -> void:
	if not _scroll.is_visible_in_tree() or not heads.is_valid():
		visible = false
		return
	var found: Array[Dictionary] = []
	for h: Dictionary in heads.call():
		var part: Control = h["part"]
		var over := TALL * found.size()
		if found.size() < SIZES.size() and _under(part) + over > FOOT and _under(part) + over < part.size.y \
				and (found.is_empty() or (found[0]["part"] as Control).is_ancestor_of(part)):
			found.append(h)
	visible = not found.is_empty()
	for i in SIZES.size():
		_names[i].visible = i < found.size()
		_parts[i] = found[i]["part"] if i < found.size() else null
		if i < found.size():
			_names[i].text = String(found[i]["name"])
			_names[i].add_theme_color_override("font_color", found[i]["color"])
	if not visible:
		return
	var outer := _parts[0]
	var color: Color = found[0]["color"]
	var turned := is_layout_rtl()
	_box.border_color = color
	_box.border_width_left = 0 if turned else 5
	_box.border_width_right = 5 if turned else 0
	size = Vector2(outer.size.x, get_combined_minimum_size().y)
	var top := _under(outer) - outer.size.y + _scroll.size.y
	global_position = Vector2(outer.global_position.x, _scroll.global_position.y + maxf(_scroll.size.y - size.y, top))
