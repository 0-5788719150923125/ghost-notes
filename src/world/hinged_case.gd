extends RefCounted
class_name HingedCase

## HingedCase - a case of three stiff boards: two boards and the panel between them, hinged along the middle of their thickness,
## as a book's case, a folder or a disc's sleeve opens. Lying open the panel lies flat between the boards; shut it stands upright
## across their edges, as wide as what they hold is thick. Where each piece is, however far open, is [method lies]; closed over
## its other side, the whole of it turns ([method over]). Lengths are the case's own units, the panel's middle over x = 0.
##
## The panel itself is built as any prop is ([Props]) in the cloth of the boards it joins ([method panel]).
##
## Test: tests/world/hinged_case_unit.gd.

## How round the panel's long edges are (a share of half its thickness): the cloth rounding each joint as the case bends.
const ROUND := 0.96


## Where the pieces are: the half that turns as a whole, the board in it and the board that stays each out from the middle, and
## the panel.
class Lie extends RefCounted:
	var turns := Transform3D.IDENTITY
	var front := Vector3.ZERO
	var back := Vector3.ZERO
	var panel := Transform3D.IDENTITY


## A panel as built: its node and where that stands with the panel lying flat round the origin, the width between its two hinges,
## the boards' thickness and its length.
class Spine extends RefCounted:
	var node: Node3D
	var xf := Transform3D.IDENTITY
	var long := 0.0
	var thick := 0.0
	var deep := 0.0


## How high what it holds stands on it, how thick its boards are, and how far apart it holds them shut.
var floor := 0.0
var thick := 0.0
var gap := 0.0


func _init(stands := 0.0, boards := 0.0, apart := 0.0) -> void:
	floor = stands
	thick = boards
	gap = apart


## The line its halves turn about, [param fold] (radians) into the panel's own turn.
func _hinge(fold: float) -> Vector3:
	return Vector3(0.0, floor - thick * 0.5 + (gap + thick) * 0.5 * sin(fold), 0.0)


static func _about(at: Vector3, turned: float) -> Transform3D:
	var turn := Basis(Vector3(0.0, 0.0, 1.0), turned)
	return Transform3D(turn, at - turn * at)


## The case [param open] (0 shut, 1 lying open). The front board is turned from lying open by twice what the panel is, so the
## panel's middle stays over the middle and the half that turns goes about it: shut, the panel stands upright across its back,
## both boards' edges on the middle; open, it lies flat, each board half its width out - the case [param aside] of the middle
## (toward +x), where what it holds comes down onto its boards unevenly.
func lies(open: float, aside: float) -> Lie:
	var fold := PI * (1.0 - open) * 0.5
	var out := (gap + thick) * 0.5 * cos(fold)
	var lie := Lie.new()
	lie.turns = _about(_hinge(fold), -fold * 2.0)
	lie.front = Vector3(aside - out, 0.0, 0.0)
	lie.back = Vector3(aside + out, 0.0, 0.0)
	lie.panel = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -fold), _hinge(fold) + Vector3(aside, 0.0, 0.0))
	return lie


## What the whole of it is turned by, [param open] (0 shut, 1 lying open), closed over its other side: back about the hinge by as
## much as its front is folded over, so the front lies where it lay open and the back comes over it.
func over(open: float) -> Transform3D:
	var turned := PI * (1.0 - open)
	return _about(_hinge(turned * 0.5), turned)


## The panel of a case whose boards are the make written as [param spec] (its `thing` and `materials`, a role's as written),
## folding as [param folds] says ([constant Folded.ROW]), its staying board lying at [param board], [param k] units to the make's
## meter: as long as the boards, as thick as they are and [param apart] wide between them, its long edges round - in the make's
## own cloth: its `spine` part's, else that of what wraps its boards at the middle, else the staying board's. Null where it cannot
## be built. Touches no tree.
static func panel(spec: Dictionary, folds: Dictionary, board: AABB, k: float, apart: float, seed: int) -> Spine:
	var out := Spine.new()
	out.thick = board.size.y
	out.long = apart + out.thick
	out.deep = board.size.z
	var thing: Dictionary = spec.get("thing", {}) if spec.get("thing") is Dictionary else {}
	var like := _cloth_of(thing.get("parts", []) if thing.get("parts") is Array else [], folds)
	# (written in centimeters at the make's own size)
	var cm := 100.0 / maxf(k, 1e-6)
	var wraps := not like.is_empty() and not String(like.get("name", "")) in [folds["stays"], folds["spine"]]
	var own := Folded.vec(like["size"]).y if wraps else out.thick * cm
	var part := {"shape": "box", "at": [0.0, 0.0, 0.0], "size": [out.long * cm + own, own, out.deep * cm],
		"round": own * 0.5 * ROUND, "material": like.get("material", "")}
	var safe := Props.sanitize({"things": [{"name": "a spine", "parts": [part]}],
		"materials": spec.get("materials", {})}, ["#888888"])
	if (safe["things"] as Array).is_empty():
		return null
	out.node = Props.build((safe["things"] as Array)[0], safe["materials"], seed).get("node")
	if out.node == null:
		return null
	var box := InSpace.box(out.node, out.node)
	var fit := out.deep / maxf(box.size.z, 1e-6)
	out.xf = Transform3D(Basis.from_scale(Vector3.ONE * fit), Vector3(0.0, 0.0, board.get_center().z) - box.get_center() * fit)
	return out


## The part of [param parts] (a make as written) whose cloth the panel wears: its spine; else the box lying lowest that reaches
## the middle (a tape wrapped round the boards there), its fillings apart; else its staying board. {} where it has none.
static func _cloth_of(parts: Array, folds: Dictionary) -> Dictionary:
	var best := {}
	var low := INF
	var back := {}
	for p: Variant in parts:
		if not (p is Dictionary) or String((p as Dictionary).get("shape", "")) != "box":
			continue
		var d: Dictionary = p
		var nm := String(d.get("name", ""))
		if nm == String(folds["spine"]) and not nm.is_empty():
			return d
		if nm == String(folds["stays"]):
			back = d
		var size := Folded.vec(d.get("size"))
		var at := Folded.vec(d.get("at"))
		if nm in (folds["fills"] as Array) or size == Vector3.ZERO or not d.has("at"):
			continue
		if (absf(at.x - size.x * 0.5) < 0.05 or absf(at.x + size.x * 0.5) < 0.05) and at.y < low - 1e-4:
			low = at.y
			best = d
	return best if not best.is_empty() else back
