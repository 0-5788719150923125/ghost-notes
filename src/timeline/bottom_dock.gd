extends RefCounted
class_name BottomDock

## BottomDock - where a dock along the bottom of the window stands: beside an open panel on the left and over the transport's
## rail, the room it takes claimed under its own key, so the bottom-right row stands above it and the show is fitted into what is
## left ([StoryboardEditor], [TimelineDock]).


## [param root] (the frame of [param dock], a layer or a node in the tree) placed along the bottom, [param margin] from the
## window's edges and at most [param height] tall (never more than about half the window), its room claimed as [param claim]
## ([method Shell.claim_bottom], [method Shell.claim_stage]).
static func place(dock: Node, root: Control, margin: float, height: float, claim: StringName) -> void:
	if root == null or not dock.is_inside_tree():
		return
	var vp := dock.get_viewport().get_visible_rect().size
	var left := margin
	for n in dock.get_tree().get_nodes_in_group(SidePanel.GROUP):
		var c := n as Control
		if c != null and c.is_visible_in_tree() and c.get_global_rect().position.x < vp.x * 0.5:
			left = maxf(left, c.get_global_rect().end.x + 12.0)
	var h := minf(height, vp.y * 0.55)
	var bottom := Transport.room() + 6.0
	root.position = Vector2(left, vp.y - bottom - h)
	root.size = Vector2(maxf(480.0, vp.x - left - margin), h)
	var ch := Shell.of(dock)
	if ch != null:
		ch.claim_bottom(claim, bottom + h + 6.0 - Shell.ROW_FLOOR)
		ch.claim_stage(claim, bottom + h + 6.0)


## [param dock]'s room, claimed as [param claim] by [method place], given back as it leaves the tree.
static func leave(dock: Node, claim: StringName) -> void:
	var ch := Shell.of(dock)
	if ch != null:
		ch.release_bottom(claim)
		ch.release_stage(claim)
