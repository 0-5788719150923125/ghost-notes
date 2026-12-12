extends Node3D
class_name LegalPad

## LegalPad - the surface a pen writes on ([PagePart]) over a pad's pages: the page being written drawn on the pad's top page,
## and the pages turned over its head. The pad is a prop in a role ([PropMakes] `legal_pad`, the make the desk's set stands,
## [method DeskLook.generate]): its pages are its `sheet` parts, the highest the one written on, and what stands over their
## head (the binding) is its head. [method place] stands a make by its page - the canvas's top just under the head's edge, its
## face at y = 0 - and [method take] dresses it: the top page drawn by the surface, the stack under it in the page's paper, the
## role's own make in the look's board and binding. With no make it draws the page alone, the size of its canvas.
##
## A page is turned as a hand turns one, by the bend `pad_turn` (data/bends/, [Sheet]): lifted at its foot, the bottom right
## corner a little ahead, and rolled - flat on the pad up to where it has lifted, round a bend that moves up the page toward the
## binding as it tightens, and straight beyond it, its free end trailing while it swings. As it comes over the binding the pad's
## head is lifted on its foot ([method tilt]), the free end curls down behind it and under, and the head comes back down on it
## as the curl tightens round the binding: the page is folded round the back of the pad, its end under it. Each sheet is told
## where the page and the head are, how round its loop is, how high its root and how far under the pad its end ([method
## _shape_page], [method show_turned]: the numbers the bend takes).
##
## It stays round the head. Each page turned later comes over it a little rounder ([constant GAP]): a page's root is under
## the roots of the pages turned before it, so its loop goes round theirs, the newest outermost. The loops' bulge in front
## of the binding covers the top of the page being written, above its first rule, and they fan apart round the head. The
## [constant KEPT] newest are drawn - older ones lie inside them, unseen - and as one more comes over, the rest close up a
## loop's width.
##
## A pure function of how many pages are over and how far the one turning has gone ([method show_turned]), so a seek lands
## on the pad as it was. A sheet is bent in the pad's own (z, y) - z toward the foot, y up - from its root at the page's top
## edge, under the binding, to its foot; the pad's body - the make and every sheet with it - is turned on its foot by the tilt.
##
## Test: tests/legacy/bespoke/legal_pad_unit.gd (a make stood by its page), tests/legacy/bespoke/desk_light_check.gd (the desk's
## set stands it), tests/legacy/bespoke/sheet_light_check.gd (a sheet's light), tests/world/sheet_check.gd (the turn).

## The page's canvas in meters: an 8.5 x 11 sheet, drawn at one scale on whatever page it lies on.
const W := 0.2159
const H := 0.2794
## The page, in its canvas's pixels (an 8.5 x 11 sheet), and how the pen fills it: TeX points to pixels (12 pt type about
## one rule tall), the rules, the margin, and room at the foot.
const PW := 1100.0
const PH := 1424.0
const PX_PER_PT := Handwriting.PX_PER_PT
const RULE := 46.0
const FIRST_RULE := 196.0
const TEXT_X := 150.0
const MATH_X := 196.0
const RIGHT := 50.0
const FOOT := 90.0
## How far the role's own make's page stands over its foot (meters, data/props/legal_pad.prop.json): the desk's face is
## under it ([constant DESK_Y]).
const THICK := 0.0033
## A page with no make under it: the binding a desk's things keep clear of behind its head ([DeskLook]), and how far a
## binding reaches down over the canvas's top and how high it stands over the page.
const BIND_W := 0.022
const BIND_OVER := 0.0015
const TAPE_TOP := 0.0017
## Where the desk's face is under the pad (meters, the pad's frame): the pad lies on whatever is on
## it, at most [constant Tables.LAYERS_UNDER] thick.
const DESK_Y := -THICK - Tables.LAYERS_UNDER - 0.0001
## The loops round the pad's head: the innermost's radius over the binding, how much rounder each later page's is (and how
## much that varies), and how many are drawn.
const LOOP := 0.007
const GAP := 0.0006
const GAP_SPREAD := 0.35
const KEPT := 8
## The roots: how high the newest page's is over the page being written, each older one a little
## higher (it lay over it in the pad).
const ROOT_Y := 0.0004
const ROOT_STEP := 0.0001
## Under the pad: how far below its back the oldest page's end lies, each later one a little lower.
const UNDER := 0.00005
const UNDER_STEP := 0.00004
## The head's lift, as shares of [constant PenPlan.TURN]: lifted over the first two of [constant RAISE] and set down over the
## last two, by [constant RAISE_MOST] radians at most (the bend `pad_turn` works the same numbers).
const RAISE := Vector3(0.2, 0.48, 0.62)
const RAISE_DOWN := 0.92
const RAISE_MOST := 0.42
## Paper is not quite white under the lamp: what the page's texture is multiplied by.
const TINT := Color(0.93, 0.92, 0.88)
## The bend a page turns by (data/bends/).
const BEND := "pad_turn"

## The episode's seed: how much rounder each page's loop is than the last.
var seed := 1
var _body: Node3D                  # the pad itself, turned on its foot as a page is tucked under it
var _page: MeshInstance3D          # the page being written, flat ([Sheet])
var _turning: MeshInstance3D       # the page turning, bent by `pad_turn`
var _over: Array[MeshInstance3D] = []   # the pages lying over, newest last
var _stack_mat: ShaderMaterial     # the make's pages under the one written on ([method Sheet.plain])
var _shown := ""
var _board := Color(0.32, 0.27, 0.22)
var _binding := Color(0.5, 0.1, 0.1)
## The make the pages are on ([method take]): its node, where its page lies in its own space, its pages and its head and
## under-meshes ([method place]), and whether it is the role's own (dressed in the look's colors).
var _make: Node3D = null
var _frame := Transform3D.IDENTITY
var _geo := {}
var _own := false
## The page under the canvas, in the pad's frame (meters; [method place]): its head edge, length and width, how far down it the
## canvas begins; the head's back and how high it stands over the page; how far the foot is under the page, and the pad's front
## edge (its tilt's pivot). As a page with no make: the canvas itself under a [constant BIND_W] binding.
var _top := -H * 0.5
var _len := H
var _wid := W
var _off := 0.0
var _back := -H * 0.5 - BIND_W - 0.0025
var _tape := TAPE_TOP
var _thick := THICK
var _front := H * 0.5 + 0.0025


## The surface as a page asks it ([PagePart]; [BookSurface] answers the same of a book's leaves): its canvas in pixels and
## meters, where the pen parks off it while a page turns and waits with nothing to do, the room it rests in, and where a point of
## the canvas is in the world.
func canvas() -> Vector2:
	return Vector2(PW, PH)


func size_m() -> Vector2:
	return Vector2(W, H)


## Right of the page's edge, level with its top margin (px).
func park() -> Vector2:
	return Vector2(PW + 90.0, FIRST_RULE * 0.5)


func head() -> Vector2:
	return head_of()


## Beside the page's head (px).
static func head_of() -> Vector2:
	return Vector2(PW * 0.84, FIRST_RULE + RULE * 2.0)


func rest_room() -> Rect2:
	return rest_room_of()


## Where a resting nib is kept (px): right of the formulas' margin, inside the right edge, under the first rule and over the foot.
static func rest_room_of() -> Rect2:
	return Rect2(MATH_X, FIRST_RULE, PW - 70.0 - MATH_X, PH - 80.0 - FIRST_RULE)


## Point [param p] of the page (px), [param lift] meters above it, in the world.
func world(p: Vector2, lift: float) -> Vector3:
	var local := Vector3((p.x / PW - 0.5) * W, 0.0003 + lift, (p.y / PH - 0.5) * H)
	return transform * local


## The surface's own sheets dressed in [param look]'s colors ([method DeskLook.of]): the page being written (its texture
## [param page]), the turning sheet's face [param turning], the pages over, and the make it is on where it has one.
func build(look: Dictionary, page: Texture2D, turning: Texture2D) -> void:
	if _body == null:
		_body = Node3D.new()
		add_child(_body)
		var size := Vector2(_wid, _len)
		_page = Sheet.made(size, {}, page)
		_body.add_child(_page)
		var turn := Data.read("bends", BEND)
		_turning = Sheet.made(size, turn, turning)
		# (a sheet bent as it turns casts its own shadow: a twin cut once would keep the first - ShadowCasters)
		_turning.set_meta("shadow_own", true)
		_body.add_child(_turning)
		for _k in KEPT:
			var m := Sheet.made(size, turn)
			m.set_meta("shadow_own", true)
			_body.add_child(m)
			_over.append(m)
		_stack_mat = Sheet.plain()
	var paper: Color = look.get("paper", Color(0.985, 0.972, 0.9))
	var back := Color(paper.r * TINT.r, paper.g * TINT.g, paper.b * TINT.b).darkened(0.02)
	Sheet.dressed(_page.material_override as ShaderMaterial, Color(0.9, 0.88, 0.8), TINT, page)
	Sheet.dressed(_turning.material_override as ShaderMaterial, back, TINT, turning)
	for m in _over:
		Sheet.dressed(m.material_override as ShaderMaterial, back, TINT)
	Sheet.dressed(_stack_mat, back, TINT)
	_board = look.get("board", _board)
	_binding = look.get("binding", _binding)
	_shape_page()
	_dress_make()


## The make the page is written on: [param node], as its set stood it, and what [method place] found of its pages ([param
## geo]; none, the page alone on whatever it is). [param own]: the role's own make, dressed in the look's board and binding. The
## surface stands where its page is, and the next [method show_turned] poses it.
func take(node: Node3D, geo: Dictionary, own: bool) -> void:
	_make = node
	_geo = geo
	_own = own
	_frame = geo.get("frame", Transform3D.IDENTITY)
	_top = float(geo.get("top", -H * 0.5))
	_len = float(geo.get("len", H))
	_wid = float(geo.get("wid", W))
	_off = float(geo.get("off", 0.0))
	_back = float(geo.get("back", _top - BIND_W - 0.0025))
	_tape = float(geo.get("tape", TAPE_TOP))
	_thick = float(geo.get("thick", THICK))
	_front = float(geo.get("front", H * 0.5 + 0.0025))
	if node == null:
		transform = Transform3D.IDENTITY
	elif node.is_inside_tree() and is_inside_tree():
		global_transform = node.global_transform * _frame
	else:
		transform = node.transform * _frame
	_shape_page()
	_dress_make()


## The page being written, as big as the page under it and where it lies, the canvas on it at its own scale ([method
## Sheet.placed]); every sheet that turns told where the page, the binding and the pad's foot are, and posed again at the next
## [method show_turned].
func _shape_page() -> void:
	if _body == null:
		return
	var size := Vector2(_wid, _len)
	var place := Vector4(_wid / W, _len / H, 0.0, -_off / H)
	Sheet.resized(_page, size)
	_page.position = Vector3(0.0, 0.0002, _top + _len * 0.5)
	Sheet.placed(_page, place)
	Sheet.placed(_turning, place)
	for m: MeshInstance3D in [_turning] + _over:
		Sheet.resized(m, size)
		Sheet.state(m, "edge", _top)
		Sheet.state(m, "rear", _back)
		Sheet.state(m, "tape", _tape)
		Sheet.state(m, "thick", _thick)
		Sheet.state(m, "foot", _front)
	_shown = ""


## The make dressed: its top page hidden (the surface draws it), the pages under it in the page's paper, and the role's own
## make's head and back in the look's binding and board.
func _dress_make() -> void:
	if _body == null or _make == null or not is_instance_valid(_make):
		return
	var top: Node3D = _geo.get("page_node")
	if top != null and is_instance_valid(top):
		top.visible = false
	for n: Variant in _geo.get("stack", []):
		if is_instance_valid(n):
			for mi in (n as Node).find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = _stack_mat
	if not _own:
		return
	for pair: Variant in [["head", _binding], ["under", _board]]:
		for mi: Variant in _geo.get(pair[0], []):
			if is_instance_valid(mi):
				var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
				if mat != null:
					mat.set_shader_parameter("color", pair[1])
					mat.set_shader_parameter("color2", (pair[1] as Color).darkened(0.25))


## Built make [param b] ([method PropMakes.made]: its node at the origin) stood by its page, touching no tree: its pages are its
## `sheet` parts, the highest the one written on, and its head what stands over their head edge. Moved so the canvas lies on that
## page - its top [constant BIND_OVER] under the head's edge (the page's own edge where nothing stands over it), centered across
## it, the page's face at y = 0 - and handed back with what [method take] reads under `page`: `frame` (where the page lies in the
## node's own space), `top`, `len`, `wid`, `off`, `back`, `tape`, `thick`, `front` (the pad's frame, meters), `page_node` (the
## top page's part), `stack` (the other pages' parts), `head` and `under` (the rest's meshes). A make with no sheet is handed back
## as it is.
static func place(b: Dictionary) -> Dictionary:
	var node: Node3D = b.get("node")
	if node == null:
		return b
	var pages: Array = []
	for w: Variant in b.get("works", []):
		if (w as Dictionary).get("work") is Dictionary and ((w as Dictionary)["work"] as Dictionary).has("sheet"):
			pages.append({"node": w["node"], "box": _box_in(w["node"], node)})
	if pages.is_empty():
		return b
	pages.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["box"] as AABB).end.y > (q["box"] as AABB).end.y)
	var sheet: AABB = pages[0]["box"]
	var page_nodes := {}
	for p: Variant in pages:
		page_nodes[p["node"]] = true
	var head: Array = []
	var under: Array = []
	var head_box := AABB()
	var all := sheet
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var up: Node = mi
		var on_page := false
		while up != null and up != node:
			if page_nodes.has(up):
				on_page = true
				break
			up = up.get_parent()
		var box := _box_in(mi, node)
		all = all.merge(box)
		if on_page:
			continue
		if box.get_center().z < sheet.position.z:
			head_box = box if head.is_empty() else head_box.merge(box)
			head.append(mi)
		else:
			under.append(mi)
	var canvas_top := sheet.position.z
	if not head.is_empty():
		canvas_top = maxf(canvas_top, head_box.end.z - BIND_OVER)
	var face := sheet.end.y
	var shift := Vector3(-sheet.get_center().x, -face, -H * 0.5 - canvas_top)
	node.position += shift
	var out := b.duplicate()
	out["page"] = {"frame": node.transform.affine_inverse(), "top": sheet.position.z + shift.z, "len": sheet.size.z,
		"wid": sheet.size.x, "off": canvas_top - sheet.position.z,
		"back": (head_box.position.z if not head.is_empty() else sheet.position.z - 0.0025) + shift.z,
		"tape": head_box.end.y - face if not head.is_empty() else 0.0, "thick": face - all.position.y,
		"front": all.end.z + shift.z, "page_node": pages[0]["node"],
		"stack": pages.slice(1).map(func(p: Dictionary) -> Node3D: return p["node"]), "head": head, "under": under}
	return out


## Where [param n]'s meshes lie in [param top]'s parent's space (meters): through every node between, [param top]'s own place
## and size with them.
static func _box_in(n: Node, top: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var list: Array = [n] if n is MeshInstance3D else []
	list.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for mi: Variant in list:
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := Transform3D.IDENTITY
		var at: Node = m
		while at != null and at is Node3D:
			xf = (at as Node3D).transform * xf
			if at == top:
				break
			at = at.get_parent()
		var b := xf * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Shows [param over] pages turned and lying round the pad's head and, while [param u] is 0 to 1, the next turning over them
## (its face the turning texture [method build] was handed), the pad's head lifted as it is tucked under, the make with it; -1,
## none is. Rebuilt only when either has changed.
func show_turned(over: int, u: float) -> void:
	if _body == null:
		return
	var key := "%d|%.4f" % [over, u]
	if key == _shown:
		return
	_shown = key
	var e := turn_progress(u) if u >= 0.0 else 0.0
	var beta := tilt(u) if u >= 0.0 else 0.0
	_body.transform = body_at(beta)
	if _make != null and is_instance_valid(_make):
		if _make.is_inside_tree() and is_inside_tree():
			_make.global_transform = global_transform * _body.transform * _frame.affine_inverse()
		else:
			_make.transform = transform * _body.transform * _frame.affine_inverse()
	var lo := maxi(0, over - KEPT)
	for k in KEPT:
		var j := lo + k
		var m := _over[k]
		var r := rank(j, over, e)
		m.visible = j < over and r >= 0.0
		if m.visible:
			# a page round the head moves with the pad's body, turned all the way at its rank's loop
			_wrapped(m, 1.0, loop_of(j, r, seed), root_of(r), under_of(r))
	_turning.visible = u >= 0.0
	if u >= 0.0:
		var r := rank(over, over, e)
		_wrapped(_turning, u, loop_of(over, r, seed), root_of(r), under_of(r))


## Sheet [param m] turned [param u] of the way over, round a loop [param loop] across, its root [param root] high and its end
## [param under] under the pad.
static func _wrapped(m: MeshInstance3D, u: float, loop: float, root: float, under: float) -> void:
	Sheet.turned(m, u)
	Sheet.state(m, "loop", loop)
	Sheet.state(m, "root", root)
	Sheet.state(m, "under", under)


## The pad's body turned on its foot by [param beta] radians, its head up.
func body_at(beta: float) -> Transform3D:
	var foot := Vector3(0.0, -_thick, _front)
	return Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis(Vector3.RIGHT, beta), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -foot)


## How far the pad's head is lifted [param u] of the way through a turn (radians): up as the page comes over, held while its
## end goes under, and down again before the pen comes back ([constant PenPlan.PARK_BACK]).
static func tilt(u: float) -> float:
	var up := Ease.smooth((u - RAISE.x) / (RAISE.y - RAISE.x))
	var down := Ease.smooth((u - RAISE.z) / (RAISE_DOWN - RAISE.z))
	return RAISE_MOST * up * (1.0 - down)


## How far over a turn [param u] of the way through its time has the sheet gone: eased in and out.
static func turn_progress(u: float) -> float:
	return Ease.smooth(u)


## Page [param j]'s place among the loops, 0 the innermost drawn, with [param over] pages over and the next [param e] of the
## way over them: past [constant KEPT] they close up a loop's width as it comes.
static func rank(j: int, over: int, e: float) -> float:
	return float(j) - maxf(0.0, float(over) + e - float(KEPT))


## The radius of page [param j]'s loop at [param r] (its [method rank]): each later page's a gap
## rounder, by a little more or less ([param seed]'s), and never as little as its root's step.
static func loop_of(j: int, r: float, seed: int) -> float:
	var h := float(absi(hash(["pad-loop", seed, j])) % 10007) / 10006.0
	return LOOP + maxf(r, 0.0) * GAP + GAP * GAP_SPREAD * (h - 0.5)


static func root_of(r: float) -> float:
	return ROOT_Y + (float(KEPT) - r) * ROOT_STEP


func under_of(r: float) -> float:
	return -_thick - UNDER - maxf(r, 0.0) * UNDER_STEP
