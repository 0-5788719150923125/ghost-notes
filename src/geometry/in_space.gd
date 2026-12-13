extends RefCounted
class_name InSpace

## InSpace - where a node stands, and what it draws reaches, in the space of one above it: worked out through every node between,
## so a thing just built is measured before it is in any tree. Pure.
##
## Test: tests/geometry/in_space_unit.gd.


## Where [param n] stands in [param top]'s own space, as far up as a chain of 3D nodes goes.
static func of(n: Node, top: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != top and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Where the meshes of [param n], itself and under it, lie in [param top]'s own space; no box where it has none.
static func box(n: Node, top: Node) -> AABB:
	var out := AABB()
	var first := true
	var list: Array = [n] if n is MeshInstance3D else []
	list.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for mi: MeshInstance3D in list:
		if mi.mesh == null:
			continue
		var b := of(mi, top) * mi.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out


## Whether [param n] is one of [param nodes] (its keys) or hangs under one, below [param top].
static func under(n: Node, nodes: Dictionary, top: Node) -> bool:
	var at := n
	while at != null and at != top:
		if nodes.has(at):
			return true
		at = at.get_parent()
	return false
