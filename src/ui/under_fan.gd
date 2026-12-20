extends Container
class_name UnderFan

## UnderFan - cards tucked under one another, seen from behind: the reverse of a [PanelDeck]'s piles. There a later bar lies on
## an earlier one and the tops show; here each card lies under the one before it and its foot shows, and the order runs backward:
## the last one added is on top. Each is drawn under the one above by the order of the children, so a press lands on what is seen.
##
## What a card shows is all but its first [constant OVER] pixels: who makes one keeps that much clear at its top. A card that
## comes or goes moves the ones above it, which glide; the foot stays where it is, so a fan stands on what is below it.

## How much of each card lies under the one above.
const OVER := 12.0
## How quickly a card goes to its place, per second.
const GLIDE := 16.0

var _from_foot := {}              # child -> how far its foot is over the fan's, as drawn


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	child_exiting_tree.connect(func(n: Node) -> void: _from_foot.erase(n))


func _get_minimum_size() -> Vector2:
	var out := Vector2.ZERO
	for c in _shown():
		var m := c.get_combined_minimum_size()
		out = Vector2(maxf(out.x, m.x), out.y + m.y - OVER)
	return out


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		_lay(0.0)


func _process(delta: float) -> void:
	_lay(delta)


# The cards standing, the one on top last.
func _shown() -> Array[Control]:
	var out: Array[Control] = []
	for n in get_children():
		if n is Control and (n as Control).visible:
			out.append(n)
	return out


func _lay(delta: float) -> void:
	var foot := 0.0
	var going := false
	for c in _shown():
		var tall := c.get_combined_minimum_size().y
		var at := float(_from_foot.get(c, foot))
		at = lerpf(at, foot, 1.0 - exp(-GLIDE * delta))
		if absf(at - foot) < 0.5:
			at = foot
		going = going or at != foot
		_from_foot[c] = at
		fit_child_in_rect(c, Rect2(0.0, size.y - at - tall, size.x, tall))
		foot += tall - OVER
	set_process(going)
