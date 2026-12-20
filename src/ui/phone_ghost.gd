extends GhostVisit
class_name PhoneGhost

## PhoneGhost - the home screen's ghost ([HomeGhost]) on a phone: seldom there, for a few seconds, behind what is being looked at.
## Either he drifts by in the background, seen dimly through the cards he passes behind, under their words; or he looks out over
## the top of one, waves and sinks behind it again, riding with it as it is scrolled.
##
## He is a [GhostVisit] with other worlds: the background ([member under]), each card he is behind, and the room over the card he
## looks out from. He takes no touch, and is made for a visit and let go of after it, so a phone draws nothing of him between
## them.
##
## HE IS NEVER IN THE WAY OF WRITING: what is in front says what he may be behind ([member sight]), null where he may not be - a
## field being typed in, the keyboard up - and he is gone within [constant LEAVES] of that, or of another screen taking its place.
## A touch near him hurries him on.
##
##   var ghost := PhoneGhost.new(SCALE)
##   ghost.sight = func() -> PhoneGhost.Sight: ...
##   add_child(ghost.under)      # over the background, under everything else
##   ...
##   add_child(ghost)            # last
##
## Test: tests/ui/phone_ghost_check.gd.

## How long a screen is looked at before he may come, how long between two visits, and how likely he then is in any second (s).
const LOOKED := 10.0
const BETWEEN := 240.0
const CHANCE := 1.0 / 75.0
## How often he looks out over a card rather than drifting by, where there is one to look out over.
const OVER_SHARE := 0.6
## How much of him is seen through a card, how much of his height stands over the one he looks out from, and how long he takes to
## be gone once he may not be there (s).
const THROUGH := 0.4
const STANDS := 0.3
const LEAVES := 0.5
const TOUCHED := 1.5


## What is in front: the screen, its cards, and the part of it (global) they scroll in, empty where none is to be looked out over.
class Sight:
	var on: Control
	var cards: Array[Control] = []
	var within := Rect2()


## `func() -> Sight`, or null where he may not be.
var sight := Callable()
## Where he is in the background.
var under := Control.new()

var _s := 1.0
var _on: Control = null           # the screen he came to
var _out_of: Control = null       # the card he looks out over, and where it was
var _was_at := Vector2.ZERO
var _off := false
var _touched := 0.0


func _init(scale := 1.0) -> void:
	super()
	_s = scale
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture = get_global_rect


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(under) and not under.is_inside_tree():
		under.free()


func _sight() -> Sight:
	return sight.call() if sight.is_valid() else null


func _wait(delta: float) -> void:
	_second += delta
	if _second < 1.0:
		return
	_second = 0.0
	if _sight() == null:
		return
	_played += 1.0
	if soon and _played >= SOON:
		soon = false
		come()
	elif _played > LOOKED and _played - _last > BETWEEN and _dice.randf() < CHANCE:
		come()


func come() -> void:
	var now := _sight()
	if now == null or him != null:
		return
	_on = now.on
	_off = false
	_touched = 0.0
	var over := _overlooked(now)
	_out_of = over[_dice.randi_range(0, over.size() - 1)] if not over.is_empty() and _dice.randf() < OVER_SHARE else null
	_was_at = _out_of.global_position if _out_of != null else Vector2.ZERO
	super()
	if him != null:
		him.tallest = HomeGhost.TALLEST * _s


func leave() -> void:
	for p in _panes:
		if p["holder"] != null and is_instance_valid(p["holder"]):
			(p["holder"] as Node).queue_free()
	super()
	_out_of = null


func _tall() -> float:
	return minf(size.y * HomeGhost.TALL, HomeGhost.TALLEST * _s)


# The cards he could look out over: their tops in sight, with room over them for him.
func _overlooked(now: Sight) -> Array[Control]:
	var out: Array[Control] = []
	for c in now.cards:
		if _has_room(c, now.within):
			out.append(c)
	return out


func _has_room(c: Control, within: Rect2) -> bool:
	var top := c.global_position.y
	return within.has_area() and c.is_visible_in_tree() and top - _tall() > within.position.y and top < within.end.y - _tall() \
		* 0.5


func _panel() -> Rect2:
	return Rect2()


func _way(show: Rect2, _behind: Rect2) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var leg := func(to: Vector2, near: float, takes: float, does: String) -> void:
		out.append({"to": to, "near": near, "takes": takes, "does": does})
	if _out_of != null:
		var r := _out_of.get_global_rect()
		var aside := minf(_tall() * 0.6, r.size.x * 0.5)
		var x := _dice.randf_range(r.position.x + aside, r.end.x - aside)
		var hid := Vector2(x, r.position.y + _tall() * 0.75)
		var out_at := Vector2(x, r.position.y - _tall() * STANDS)
		leg.call(hid, 0.9, 0.0, "drift")
		leg.call(hid, 1.0, 1.6, "hover")
		leg.call(out_at, 1.0, 1.4, "drift")
		leg.call(out_at, 1.0, 1.2, "hover")
		leg.call(out_at, 1.0, 2.6, "wave")
		leg.call(hid, 1.0, 1.2, "drift")
		leg.call(hid + Vector2(0.0, _tall() * 0.3), 0.8, FADES, "drift")
		return out
	var acts := ["wave", "spin", "sing", "loop"]
	leg.call(_clear_spot(show), 0.1, 0.0, "far")
	leg.call(_clear_spot(show), 0.7, 5.0, "drift")
	leg.call(_clear_spot(show), 1.0, 4.5, "drift")
	leg.call(out[-1]["to"], 1.0, 2.6, acts[_dice.randi() % acts.size()])
	leg.call(_clear_spot(show), 0.8, 5.0, "drift")
	leg.call(_clear_spot(show), 0.1, 4.5, "drift")
	return out


# Somewhere on the screen, behind no card where a few tries find such a place.
func _clear_spot(show: Rect2) -> Vector2:
	var now := _sight()
	var at := Vector2.ZERO
	for i in 8:
		at = show.position + Vector2(_dice.randf_range(0.14, 0.86), _dice.randf_range(0.2, 0.88)) * show.size
		if now == null or not now.cards.any(func(c: Control) -> bool:
				return c.is_visible_in_tree() and c.get_global_rect().has_point(at)):
			break
	return at


func _hurried() -> bool:
	return _touched > 0.0


func go(delta: float) -> void:
	var now := _sight()
	if now == null or now.on != _on:
		_off = true
	elif _out_of != null:
		_ride(now)
	_touched -= delta
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and get_local_mouse_position().distance_to(_at) < _tall() * SHY:
		_touched = TOUCHED
	if not _off:
		super(delta)
		return
	_seen = move_toward(_seen, 0.0, delta / LEAVES)
	if _seen <= 0.0:
		leave()
		return
	him.lead(_at, _near, _seen, 0.5, delta)
	_panes_for(_picture())
	_tell_panes()


# With the card he looks out over, wherever it is scrolled; gone with it.
func _ride(now: Sight) -> void:
	if not is_instance_valid(_out_of) or not _has_room(_out_of, now.within):
		_out_of = null
		_off = true
		return
	var by := _out_of.global_position - _was_at
	_was_at = _out_of.global_position
	if by == Vector2.ZERO:
		return
	_at += by
	_from += by
	for leg in _legs:
		leg["to"] = (leg["to"] as Vector2) + by


func _panes_for(show: Rect2) -> void:
	_panes = _panes.filter(func(q: Dictionary) -> bool: return is_instance_valid(q["node"]))
	_world("behind", under, show, 1.0)
	var now := _sight()
	var near_by := Rect2(_at, Vector2.ZERO).grow(_tall() * HomeGhost.VIEW * 0.5)
	for c in now.cards if now != null else ([] as Array[Control]):
		if c.is_visible_in_tree() and c.get_global_rect().intersects(near_by):
			_world("through", c, c.get_global_rect(), THROUGH)
	if _out_of != null and now != null:
		var top := now.within.position.y
		_world("over", self, Rect2(show.position.x, top, show.size.x, maxf(_out_of.global_position.y - top, 0.0)), 1.0)
	else:
		for q in _panes:
			if q["kind"] == "over":
				(q["node"] as Control).visible = false


# His pane in [param into], showing him within [param rect] (global), [param dim] of him. A card is a container, which lays out
# what is in it: there the pane stands in a holder, first in it - over its background, under its words.
func _world(kind: String, into: Control, rect: Rect2, dim: float) -> void:
	var mine: Dictionary = {}
	for q in _panes:
		if q["kind"] == kind and q["panel"] == into:
			mine = q
	if mine.is_empty():
		var node := Control.new()
		node.clip_contents = true
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.modulate.a = dim
		var twin := him.twin()
		node.add_child(twin)
		var holder: Control = null
		if into is Container:
			holder = Control.new()
			holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(node)
			into.add_child(holder)
			into.move_child(holder, 0)
		else:
			into.add_child(node)
		mine = {"node": node, "twin": twin, "kind": kind, "panel": into, "holder": holder}
		_panes.append(mine)
	var at: Control = mine["node"]
	at.visible = true
	at.global_position = rect.position
	at.size = rect.size
