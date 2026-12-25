extends RefCounted
class_name Nudged

## Nudged - a thing shown moved by a hand before its set stands again: how far, kept on its node as metadata ([constant KEY], in
## its parent's space). Whoever shows it moved says so ([method by]); WHATEVER POSES A THING EACH FRAME from where its set stood
## it asks [method at], or it puts back what a hand just moved.
##
## Test: tests/world/hands_set_unit.gd.

const KEY := &"set_nudged"


## [param node] is shown moved by [param moved], laid over wherever it is posed.
static func by(node: Node3D, moved: Transform3D) -> void:
	node.set_meta(KEY, moved)


## Pose [param x] of [param node], moved as far as it is shown moved.
static func at(node: Node3D, x: Transform3D) -> Transform3D:
	return (node.get_meta(KEY) as Transform3D) * x if node.has_meta(KEY) else x
