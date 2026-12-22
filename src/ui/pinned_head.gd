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
##
## [member top]: the other end - a card scrolled wholly past the top of the view keeps its name there, the nearest one, so no
## card leaves the view altogether; a click on it brings the card back. With [member over_view] too it is held in the room its
## owner leaves above the view ([constant BAND] tall), covering none of the list.

## How much of a part's foot is gone before its title is held, and how tall a title held is.
const FOOT := 8.0
const TALL := 32.0
const SIZES := [17, 14]
const GROUND := Color(0.085, 0.09, 0.105, 0.98)
## The room a title held over the view takes ([member over_view]).
const BAND := TALL + 6.0

var heads := Callable()
## Held at the top of the view, for what has gone over it, rather than at its foot.
var top := false
## ...over the top of the view, in room left for it there, rather than on it.
var over_view := false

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
				if top:
					var p := _parts[i]
					_scroll.scroll_vertical -= roundi(_scroll.global_position.y - p.global_position.y
						- maxf(p.size.y - _scroll.size.y, 0.0))
				else:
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
	if top:
		_above()
		return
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


# The nearest card gone wholly over the top of the view, its name held there.
func _above() -> void:
	var gone: Dictionary = {}
	var outer: Control = null
	var cards: Array[Dictionary] = []
	for h: Dictionary in heads.call():
		var part: Control = h["part"]
		if outer != null and outer.is_ancestor_of(part):
			continue
		outer = part
		cards.append(h)
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return (a["part"] as Control).global_position.y < (b["part"] as Control).global_position.y)
	for h: Dictionary in cards:
		var part: Control = h["part"]
		if part.global_position.y + part.size.y < _scroll.global_position.y + FOOT:
			gone = h
	visible = not gone.is_empty()
	for i in SIZES.size():
		_names[i].visible = i == 0 and visible
		_parts[i] = gone["part"] if i == 0 and visible else null
	if not visible:
		return
	var part: Control = gone["part"]
	_names[0].text = String(gone["name"])
	_names[0].add_theme_color_override("font_color", gone["color"])
	var turned := is_layout_rtl()
	_box.border_color = gone["color"]
	_box.border_width_left = 0 if turned else 5
	_box.border_width_right = 5 if turned else 0
	size = Vector2(part.size.x, get_combined_minimum_size().y)
	global_position = Vector2(part.global_position.x, _scroll.global_position.y - (BAND if over_view else 0.0))
