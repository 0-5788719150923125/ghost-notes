extends RefCounted
class_name Accessibility

## Accessibility - how the interface is turned to the person at it, in two choices that never touch one another (`[accessibility]`
## in ghost.cfg, the Setup panel's rows):
##
## - THE HAND ([method left_handed]): which side what stands where. For the right hand a note's cards are at the window's left,
##   the row of buttons and all it opens at its right; for the left hand every one is at the other side. It is the same interface
##   seen in a mirror, no control added, taken away or drawn otherwise. What stands at a side lies from that edge inward, its
##   words too.
## - THE READING ([method reads_leftward]): which way words run. Words alone: nothing is moved for it.
##
## The show is never turned: it is as it was made. Nor is time, which runs left to right on every rail.
##
## Use: what is put at a side by its anchors is written for the right hand and handed to [method place]; what works out a place by
## numbers works it out for the right hand and hands what it read and what it found through [method turned]. Both follow the
## choice as it changes.
##
## Names no autoload ([method Files.settings]), so it stands in a test with none, which is right-handed.
##
## Test: tests/platform/accessibility_check.gd.

const SECTION := "accessibility"
const HAND := "hand"
const READING := "reading"
const HANDS := {
	"right": {"label": "Right hand", "blurb": "Cards at the left of the window, buttons and what they open at the right."},
	"left": {"label": "Left hand",
		"blurb": "The same interface in a mirror: cards at the right of the window, buttons and what they open at the left."},
}
const READINGS := {
	"right": {"label": "Left to right", "blurb": "Words start at the edge their card stands on."},
	"left": {"label": "Right to left",
		"blurb": "Words start at the right and run to the left, wherever they are. Nothing else moves."},
}
## What [method place] has placed.
const PLACED := &"accessibility_placed"
## How one placed lies inside: its content, and the side that is for the right hand.
const INNER := &"accessibility_inner"
## A control's words as they were before they were turned: `[direction, alignment]`.
const WAS := &"accessibility_was"

static var _listening := false
static var _reads := false          # the words are turned in the tree now


## Whether the interface is laid out for the left hand.
static func left_handed() -> bool:
	return _chosen(HAND) == "left"


## Whether words are read from right to left.
static func reads_leftward() -> bool:
	return _chosen(READING) == "left"


static func _chosen(key: String) -> String:
	var st := Files.settings()
	return String(st.call("read", SECTION, key, "right")) if st != null else "right"


## [param c], anchored where it stands for the right hand, stood where it does for the one chosen, now and as that changes. What
## is in it goes with it, mirrored, unless [param inner] is said: that then lies from the edge it is at inward, its words on the
## outside, whichever edge that is. [param at_right] says which side [param c] stands at for the right hand.
static func place(c: Control, inner: Control = null, at_right := true) -> void:
	c.add_to_group(PLACED)
	if inner != null:
		c.set_meta(INNER, [weakref(inner), at_right])
	_put(c)


static func _put(c: Control) -> void:
	var left := left_handed()
	c.layout_direction = Control.LAYOUT_DIRECTION_RTL if left else Control.LAYOUT_DIRECTION_LTR
	if c.has_meta(INNER):
		var kept: Array = c.get_meta(INNER)
		var inner: Control = (kept[0] as WeakRef).get_ref()
		if inner != null:
			inner.layout_direction = Control.LAYOUT_DIRECTION_RTL if bool(kept[1]) != left else Control.LAYOUT_DIRECTION_LTR


## [param r] in a window [param wide] across, where it is for the right hand, as it is for the one chosen - and back, being its
## own way back.
static func turned(r: Rect2, wide: float) -> Rect2:
	if not left_handed():
		return r
	return Rect2(Vector2(wide - r.end.x, r.position.y), r.size)


## Both choices followed in [param tree] from now on: once, by the shell.
static func follow(tree: SceneTree) -> void:
	var st := Files.settings()
	if st == null or _listening:
		return
	_listening = true
	st.call("watch", tree, SECTION, HAND, func() -> void:
		for n in tree.get_nodes_in_group(PLACED):
			_put(n as Control)
		# (a panel's room, the show beside it and what is drawn over it are worked out as the window's size changes)
		tree.root.size_changed.emit()
		_read_all(tree))
	st.call("watch", tree, SECTION, READING, _read_all.bind(tree))
	_read_all(tree)


# --- words --------------------------------------------------------------------------------------

static func _read_all(tree: SceneTree) -> void:
	var on := reads_leftward()
	if not on and not _reads:
		return
	_reads = on
	var added := _turn
	if on and not tree.node_added.is_connected(added):
		tree.node_added.connect(added)
	elif not on and tree.node_added.is_connected(added):
		tree.node_added.disconnect(added)
	for n in tree.root.find_children("*", "Control", true, false):
		_turn(n)


# [param n]'s words, where it has any, turned as they are read now.
static func _turn(n: Node) -> void:
	var c := n as Control
	if c == null or not (c is Label or c is LineEdit or c is TextEdit or c is RichTextLabel):
		return
	var aligned := c is Label or c is LineEdit
	if not c.has_meta(WAS):
		if not _reads:
			return
		c.set_meta(WAS,
			[c.get("text_direction"), c.get(&"alignment" if c is LineEdit else &"horizontal_alignment") if aligned else 0])
	var was: Array = c.get_meta(WAS)
	if not _reads:
		c.remove_meta(WAS)
	c.set("text_direction", Control.TEXT_DIRECTION_RTL if _reads else was[0])
	if not aligned or int(was[1]) == HORIZONTAL_ALIGNMENT_CENTER:
		return
	# (a mirrored layout turns left and right over by itself)
	var right := HORIZONTAL_ALIGNMENT_LEFT if c.is_layout_rtl() else HORIZONTAL_ALIGNMENT_RIGHT
	c.set(&"alignment" if c is LineEdit else &"horizontal_alignment", right if _reads else was[1])
