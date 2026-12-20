extends Node
class_name Comings

## Comings - whatever comes onto a side panel by an event comes softly: a child of it, over [param under], that a container is
## given while it is looked at fades in, whoever made it. Nothing on a card asks for it.
##
## What takes the place of something stands at once: where the container lost a child in the same frame, or is about to, it is
## being built again, and a fade there would flash at every edit. So does what comes inside something that is itself coming, and
## what comes where nobody sees it. A list that fades its own ([EntryList]) is left to it, and so is a card on its way in
## ([PanelDeck]). A picture read later is put with [method picture].
##
## Test: tests/ui/comings_check.gd.

## How long it takes (seconds).
const COMES := 0.2

var _under: Control
var _held: Callable              # (Control) -> bool: whether it is in what comes by itself
var _new := {}                   # what was added this frame, by id
var _left := {}                  # ...what was taken away, and what it was taken from
var _due := false


func _init(under: Control, held := Callable()) -> void:
	_under = under
	_held = held


func _enter_tree() -> void:
	get_tree().node_added.connect(_added)
	get_tree().node_removed.connect(_removed)


func _exit_tree() -> void:
	get_tree().node_added.disconnect(_added)
	get_tree().node_removed.disconnect(_removed)


func _added(n: Node) -> void:
	var c := n as Control
	if c == null:
		return
	var p := c.get_parent()
	if _new.has(p.get_instance_id()):
		_new[c.get_instance_id()] = true
		return
	if not _under.is_ancestor_of(c):
		return
	_new[c.get_instance_id()] = true
	_clear_after()
	if not p is Container or _left.has(p.get_instance_id()) or _left.has(c.get_instance_id()):
		return
	for k in p.get_children():
		if k.is_queued_for_deletion():
			return
	_begin.call_deferred(c)


func _removed(n: Node) -> void:
	if not n is Control or not _under.is_ancestor_of(n):
		return
	_left[n.get_instance_id()] = true
	_left[n.get_parent().get_instance_id()] = true
	_clear_after()


func _clear_after() -> void:
	if not _due:
		_due = true
		_clear.call_deferred()


func _clear() -> void:
	_due = false
	_new.clear()
	_left.clear()


# As the frame ends, with how it is to look set by who made it, and nothing of it drawn yet.
func _begin(c: Control) -> void:
	if is_instance_valid(c) and c.is_visible_in_tree() and not (_held.is_valid() and bool(_held.call(c))):
		fade(c)


## [param c] from clear to as it is now. One that is clear already is somebody else's to show, and one whose look is set meanwhile
## keeps what was set.
static func fade(c: CanvasItem, seconds := COMES) -> void:
	var full := c.modulate.a
	if full < 0.01:
		return
	c.modulate.a = 0.0
	var at := [c.modulate.a]
	var t := c.create_tween()
	t.tween_method(func(v: float) -> void:
		if absf(c.modulate.a - float(at[0])) > 0.004:
			t.kill()
			return
		c.modulate.a = v
		at[0] = c.modulate.a, 0.0, full, seconds)


## Picture [param image] on [param rect], softly where it had none.
static func picture(rect: TextureRect, image: Texture2D) -> void:
	var first := rect.texture == null and image != null
	rect.texture = image
	if first and rect.is_visible_in_tree():
		fade(rect)
