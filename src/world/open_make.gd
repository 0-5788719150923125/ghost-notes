extends RefCounted
class_name OpenMake

## OpenMake - a hinged thing's make ([method PropMakes.made]: a book, a case, a folding board) measured to be worked lying open:
## the frame it stands in, what of it goes over with the half that turns, its two fillings each made a block of one size, and
## where its boards, its named parts and its faces lie. What its parts are called is its role's `folds` ([constant Folded.ROW]).
##
## THE FRAME: the half that stays is made as wide as asked, its top at the floor, its left edge the line it folds about (x = 0)
## and its middle at z = 0; the half that turns lies left of it. Touches no tree: what hangs where is its caller's to do.
##
## Test: tests/world/open_make_unit.gd, tests/world/bound_book_unit.gd (the book's own makes).


## A node of the make, and where it is to stand in the frame.
class Piece extends RefCounted:
	var node: Node3D
	var xf := Transform3D.IDENTITY

	func _init(n: Node3D, at: Transform3D) -> void:
		node = n
		xf = at


## A face of the make in the frame: where its middle lies and which way it faces, its size there, and its mesh.
class Face extends RefCounted:
	var xf := Transform3D.IDENTITY
	var size := Vector2.ZERO
	var node: Node3D


var node: Node3D                        # the make
var frame := Transform3D.IDENTITY       # ...and where it stands
var unit := 1.0                         # how many of the frame's units one of its meters is
var turns: Array[Piece] = []            # each mesh lying left of the fold: what goes over
var fills: Array[Piece] = []            # each filling, in its role's order, its xf making it a block of the size asked round 0
var front := AABB()                     # where the board that turns lies
var back := AABB()                      # ...and the one that stays
var spine: Node3D = null                # its own strip between them, null without one
var boxes := {}                         # where each named part lies, by its name
var faces := {}                         # each [Face] by its name


## Built make [param b], folding as [param folds] says, made [param wide] wide with its top at [param floor], its fillings each a
## [param block]; null where it has no board that stays.
static func of(b: Dictionary, folds: Dictionary, wide: float, floor: float, block: Vector3) -> OpenMake:
	var root: Node3D = b.get("node")
	if root == null:
		return null
	var named := {}
	for w: Variant in b.get("works", []):
		var nm := String(((w as Dictionary).get("work", {}) as Dictionary).get("name", ""))
		if not nm.is_empty() and not named.has(nm):
			named[nm] = w["node"]
	if not named.has(folds["stays"]):
		return null
	var out := OpenMake.new()
	out.node = root
	var stays := InSpace.box(named[folds["stays"]], root)
	out.unit = wide / maxf(stays.size.x, 1e-5)
	out.frame = Transform3D(Basis.from_scale(Vector3.ONE * out.unit),
		Vector3(0.0, floor, 0.0) - Vector3(stays.position.x, stays.end.y, stays.get_center().z) * out.unit)
	for nm: String in named:
		out.boxes[nm] = out.frame * InSpace.box(named[nm], root)
	out.back = out.boxes[folds["stays"]]
	out.front = out.boxes.get(folds["turns"],
		AABB(Vector3(-out.back.end.x, out.back.position.y, out.back.position.z), out.back.size))
	out.spine = named.get(folds["spine"])
	var filling := {}
	for nm: String in folds["fills"]:
		if named.has(nm):
			var n: Node3D = named[nm]
			var box: AABB = out.boxes[nm]
			out.fills.append(Piece.new(n, Transform3D(Basis.from_scale(block / box.size.max(Vector3.ONE * 1e-5)), Vector3.ZERO)
				* Transform3D(Basis.IDENTITY, -box.get_center()) * out.frame * InSpace.of(n, root)))
			filling[n] = true
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if InSpace.under(mi, filling, root):
			continue
		var xf := out.frame * InSpace.of(mi, root)
		if (xf * mi.get_aabb()).get_center().x < 0.0:
			out.turns.append(Piece.new(mi, xf))
	for fd: Dictionary in b.get("faces", []):
		var nm := String(fd.get("name", ""))
		if nm.is_empty() or fd.get("node") == null or out.faces.has(nm):
			continue
		var face := Face.new()
		face.node = fd["node"]
		face.xf = out.frame * InSpace.of(face.node, root) * (fd.get("xform", Transform3D.IDENTITY) as Transform3D)
		var part: PropPart = fd.get("part")
		var size: Vector2 = part.size if part != null and part.size is Vector2 else Vector2.ZERO
		face.size = Vector2(size.x * face.xf.basis.x.length(), size.y * face.xf.basis.y.length()) * 0.01
		out.faces[nm] = face
	return out


## Where part [param name] lies, no box where it has none.
func box_of(name: String) -> AABB:
	return boxes.get(name, AABB())


## The outside of the board that turns, as it is seen with the thing shut: x across it (toward -x), y up it (toward its far edge)
## and z out of it (downward), from its middle.
func outside() -> Transform3D:
	return outside_of(front)


static func outside_of(board: AABB) -> Transform3D:
	var mid := board.get_center()
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), Vector3(mid.x, board.position.y, mid.z))


## [param piece] taken from where it hangs and hung under [param parent].
static func hang(piece: Piece, parent: Node3D) -> void:
	if piece.node.get_parent() != null:
		piece.node.get_parent().remove_child(piece.node)
	piece.node.transform = piece.xf
	parent.add_child(piece.node)
