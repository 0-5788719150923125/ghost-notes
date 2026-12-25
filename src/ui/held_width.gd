extends Container
class_name HeldWidth

## HeldWidth - a box as wide as it is given, whatever stands in it: it tells what holds it that it needs no width at all, only its
## height, so nothing inside can push a panel out ([SidePanel], whose every row is in one).
##
##   var held := HeldWidth.new()
##   held.add_child(rows)              # one child, laid out over the whole of it
##   HeldWidth.fit(rows, room)         # what asks for more than `room` made to do with it, [what was]
##
## WHAT ASKS FOR MORE IS MADE TO FIT ([method fit]), never cut off out of reach: words in a column wrap, words in a row and what a
## button says end in "…" with the whole of it in the tooltip, and a least width set by hand gives way.
##
## Test: tests/ui/held_width_check.gd.


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		for c in get_children():
			if c is Control:
				fit_child_in_rect(c as Control, Rect2(Vector2.ZERO, size))


func _get_minimum_size() -> Vector2:
	var tall := 0.0
	for c in get_children():
		var k := c as Control
		if k != null and k.visible:
			tall = maxf(tall, k.get_combined_minimum_size().y)
	return Vector2(0.0, tall)


## What under [param n] asks for more than [param room], the innermost of it: a row whose controls only add up to too much is
## itself one.
static func overwide(n: Control, room: float) -> Array[Control]:
	var out: Array[Control] = []
	_collect(n, room, out)
	return out


static func _collect(n: Control, room: float, out: Array[Control]) -> bool:
	if n.get_combined_minimum_size().x <= room + 0.5:
		return false
	var inner := false
	for c in n.get_children():
		var k := c as Control
		if k != null and k.visible:
			inner = _collect(k, room, out) or inner
	if not inner:
		out.append(n)
	return true


## Everything under [param n] made to do with [param room]: the controls changed for it.
static func fit(n: Control, room: float) -> Array[Control]:
	var changed: Array[Control] = []
	# (each round gives way once at every place too wide; what a row holds gives way one after another)
	for _round in 12:
		var wide := overwide(n, room)
		var any := false
		for c in wide:
			var gave := _give(c, room)
			if gave != null:
				any = true
				if not changed.has(gave):
					changed.append(gave)
		if not any:
			break
	return changed


# [param c], or the widest thing in it that can, asking for less: which one did, null where none can.
static func _give(c: Control, room: float) -> Control:
	if _less(c, room):
		return c
	var inside: Array[Control] = []
	for k in c.find_children("*", "Control", true, false):
		if (k as Control).is_visible_in_tree() or not c.is_inside_tree():
			inside.append(k as Control)
	inside.sort_custom(func(a: Control, b: Control) -> bool:
		return a.get_combined_minimum_size().x > b.get_combined_minimum_size().x)
	for k in inside:
		if _less(k, room):
			return k
	return null


static func _less(c: Control, room: float) -> bool:
	var before := c.get_combined_minimum_size().x
	if c is Label:
		var l := c as Label
		if l.autowrap_mode != TextServer.AUTOWRAP_OFF:
			pass
		elif l.get_parent() is HBoxContainer or l.get_parent() is FlowContainer:
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			l.size_flags_horizontal |= Control.SIZE_EXPAND_FILL
			_tell_whole(l, l.text)
		else:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	elif c is Button:
		var b := c as Button
		if b is OptionButton:
			(b as OptionButton).fit_to_longest_item = false
		if not b.clip_text and not b.text.is_empty():
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			b.size_flags_horizontal |= Control.SIZE_EXPAND_FILL
			_tell_whole(b, b.text)
	if c.get_combined_minimum_size().x >= before - 0.5 and c.custom_minimum_size.x > 0.0 and c.custom_minimum_size.x >= before \
		- 0.5:
		c.custom_minimum_size.x = room if before > room + 0.5 else 0.0
	return c.get_combined_minimum_size().x < before - 0.5


static func _tell_whole(c: Control, words: String) -> void:
	if c.tooltip_text.is_empty():
		c.tooltip_text = words
		if c.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			c.mouse_filter = Control.MOUSE_FILTER_PASS
