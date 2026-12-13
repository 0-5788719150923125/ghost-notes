extends Node3D
class_name Pad

## Pad - a pad of leaves bound at its head, its pages turned over it and folded round its back: a legal pad, a reporter's
## notebook, a wall calendar. It is the surface a pen writes on over a make's pages: the page being written drawn on the make's
## top page, and the pages turned lying over its head. What kind is a row ([constant SCHEMA], `data/pads/`): its sheet and how it
## is ruled ([Page]), its binding, its loops. The make is a prop ([PropMakes]): its pages are its `sheet` parts, the highest the
## one written on, and what stands over their head (the binding) is its head. [method place] stands a make by its page - the
## canvas's top just under the head's edge, its face at y = 0 - and [method take] dresses it: the top page drawn by the surface,
## the stack under it in the page's paper, the role's own make in the look's board and binding. With no make it draws the page
## alone, the size of its canvas.
##
## A page is turned as a hand turns one, by the row's `bend` (data/bends/, [Sheet]): lifted at its foot, rolled up toward the
## binding, over it, its free end curled down behind and under as the pad's head is lifted on its foot ([method tilt]) and set
## down again on it. Each sheet is told where the page and the head are, how round its loop is, how high its root and how far
## under the pad its end ([method _shape_page], [method show_turned]: the numbers the bend takes).
##
## It stays round the head. Each page turned later comes over it a little rounder: a page's root is under the roots of the pages
## turned before it, so its loop goes round theirs, the newest outermost. The loops' bulge in front of the binding covers the top
## of the page being written, above its first rule, and they fan apart round the head. The `kept` newest are drawn - older ones
## lie inside them, unseen - and as one more comes over, the rest close up a loop's width.
##
## A pure function of how many pages are over and how far the one turning has gone ([method show_turned]), so a seek lands
## on the pad as it was. A sheet is bent in the pad's own (z, y) - z toward the foot, y up - from its root at the page's top
## edge, under the binding, to its foot; the pad's body - the make and every sheet with it - is turned on its foot by the tilt.
##
## Test: tests/world/pad_unit.gd, tests/legacy/bespoke/legal_pad_unit.gd (a make stood by its page), tests/world/sheet_check.gd
## (the turn).

const METERS := {"type": "number", "min": 0.0, "max": 5.0}
const PIXELS := {"type": "number", "min": 0.0, "max": 8192.0}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is made, in a sentence."},
	"size": {"type": "list", "of": METERS, "required": true, "blurb": "Its sheet, across and down (meters)."},
	"px": {"type": "list", "of": PIXELS, "required": true, "blurb": "...and its canvas's pixels, at one scale both ways."},
	"rule": {"type": "number", "min": 1.0, "max": 8192.0, "required": true, "blurb": "From one rule to the next (px)."},
	"first_rule": {"type": "number", "min": 0.0, "max": 8192.0, "required": true,
		"blurb": "How far down the first rule is (px)."},
	"rule_wide": {"type": "number", "min": 0.0, "max": 100.0, "default": 1.8, "blurb": "How heavy a rule is (px)."},
	"margins": {"type": "list", "of": RuledPaper.SCHEMA["fields"]["margins"]["of"], "default": [],
		"blurb": "The lines printed down it, `at` so far in and so `wide` (px)."},
	"left": {"type": "number", "min": 0.0, "max": 8192.0, "required": true, "blurb": "Where a line of writing begins (px)."},
	"indent": {"type": "number", "min": 0.0, "max": 8192.0, "required": true,
		"blurb": "Where a formula set off from it does (px)."},
	"right": {"type": "number", "min": 0.0, "max": 8192.0, "default": 50.0, "blurb": "The room left at the right edge (px)."},
	"foot": {"type": "number", "min": 0.0, "max": 8192.0, "default": 90.0, "blurb": "The room left at the foot (px)."},
	"thick": {"type": "number", "min": 0.0001, "max": 0.2, "required": true,
		"blurb": "How far its make's page stands over its foot (meters)."},
	"binding": {"type": "number", "min": 0.0, "max": 0.5, "default": 0.022,
		"blurb": "With no make under it: how deep the binding behind its head is (meters)."},
	"binding_over": {"type": "number", "min": 0.0, "max": 0.1, "default": 0.0015,
		"blurb": "How far a binding reaches down over the canvas's top (meters)."},
	"tape": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.0017,
		"blurb": "How high the binding stands over the page (meters)."},
	"tint": {"type": "color", "default": "#edebe0",
		"blurb": "What the page's picture is multiplied by: paper is not quite white under a lamp."},
	"bend": {"type": "key", "default": "pad_turn", "blurb": "The bend a page turns by (data/bends/)."},
	"loop": {"type": "number", "min": 0.001, "max": 0.05, "default": 0.007,
		"blurb": "The innermost page's loop over the binding (its radius, meters)."},
	"gap": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.0006,
		"blurb": "How much rounder each later page's is (meters)."},
	"gap_spread": {"type": "fraction", "default": 0.35, "blurb": "...and how much that varies, a share of it."},
	"kept": {"type": "count", "max": 64, "default": 8, "blurb": "How many of the pages over it are drawn."},
	"root": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.0004,
		"blurb": "How high the newest page's root is over the page being written (meters)."},
	"root_step": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.0001,
		"blurb": "...each older one so much higher: it lay over it in the pad."},
	"under": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.00005,
		"blurb": "How far below the pad's back the oldest page's end lies (meters)."},
	"under_step": {"type": "number", "min": 0.0, "max": 0.05, "default": 0.00004, "blurb": "...each later one so much lower."},
	"lift": {"type": "list", "of": {"type": "fraction"}, "default": [0.2, 0.48, 0.62, 0.92],
		"blurb": "As a page comes over, when the pad's head is lifted, up, let down and down again (shares of the turn; the bend works the same numbers)."},
	"lift_most": {"type": "number", "min": 0.0, "max": 1.5, "default": 0.42,
		"blurb": "...and how far it is lifted at most (radians)."}}}


## A pad's sheet as what is written on it is laid out (px), and its size in the world (meters).
class Page extends RefCounted:
	var px := Vector2.ONE
	var m := Vector2.ONE
	var rule := 1.0
	var first := 0.0
	var left := 0.0
	var indent := 0.0
	var right := 0.0
	var foot := 0.0
	## The lines printed on it, as [RuledPaper] prints them, stopping a breath over its foot.
	var lines := {}
	## Where the face of what it lies on is, its page at 0 (meters): under whatever layers are between them.
	var under := 0.0

	static func of(of_row: Dictionary) -> Page:
		var row: Dictionary = Schema.filled(of_row, Pad.SCHEMA)
		var out := Page.new()
		out.px = Vector2(float(row["px"][0]), float(row["px"][1]))
		out.m = Vector2(float(row["size"][0]), float(row["size"][1]))
		out.rule = float(row["rule"])
		out.first = float(row["first_rule"])
		out.left = float(row["left"])
		out.indent = float(row["indent"])
		out.right = float(row["right"])
		out.foot = float(row["foot"])
		out.lines = {"first": out.first, "every": out.rule, "last": out.px.y - 21.0, "wide": row["rule_wide"],
			"margins": row["margins"]}
		out.under = -float(row["thick"]) - Tables.LAYERS_UNDER - 0.0001
		return out

	## Where the pen waits off it while a page turns: right of its edge, level with its top margin.
	func park() -> Vector2:
		return Vector2(px.x + 90.0, first * 0.5)

	## Beside its head.
	func head() -> Vector2:
		return Vector2(px.x * 0.84, first + rule * 2.0)

	## Where a resting nib is kept: right of the formulas' margin, inside the right edge, under the first rule and over the foot.
	func rest_room() -> Rect2:
		return Rect2(indent, first, px.x - 70.0 - indent, px.y - 80.0 - first)

	## How wide a line of writing may be from [param x].
	func room(x: float) -> float:
		return px.x - right - x

	## The first rule at or under [param y].
	func snap(y: float) -> float:
		return first + maxf(ceilf((y - first) / rule), 0.0) * rule


static var _pages := {}
static var _guard := Mutex.new()


## The sheet of pad [param key] (data/pads/), read once.
static func page(key: String) -> Page:
	_guard.lock()
	var out: Page = _pages.get(key)
	if out == null:
		out = Page.of(Data.read("pads", key))
		_pages[key] = out
	_guard.unlock()
	return out


## The episode's seed: how much rounder each page's loop is than the last.
var seed := 1
## Its sheet, and its row.
var sheet: Page
var row := {}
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
var _top := 0.0
var _len := 0.0
var _wid := 0.0
var _off := 0.0
var _back := 0.0
var _tape := 0.0
var _thick := 0.0
var _front := 0.0
var _kept := 0                     # how many of the pages over it are drawn, and their loops', roots' and ends' numbers
var _loop := 0.0
var _gap := 0.0
var _gap_spread := 0.0
var _root := 0.0
var _root_step := 0.0
var _under := 0.0
var _under_step := 0.0
var _lift := PackedFloat32Array()
var _lift_most := 0.0
var _tint := Color.WHITE


func _init(of_row: Dictionary) -> void:
	row = Schema.filled(of_row, SCHEMA)
	sheet = Page.of(of_row)
	_kept = int(row["kept"])
	_loop = float(row["loop"])
	_gap = float(row["gap"])
	_gap_spread = float(row["gap_spread"])
	_root = float(row["root"])
	_root_step = float(row["root_step"])
	_under = float(row["under"])
	_under_step = float(row["under_step"])
	_lift = PackedFloat32Array(row["lift"] as Array)
	_lift_most = float(row["lift_most"])
	_tint = Color.html(String(row["tint"]))
	_lies({})


## Where its page lies, as [method place] found it on a make ([param geo]), else alone on whatever it is on.
func _lies(geo: Dictionary) -> void:
	var half := sheet.m.y * 0.5
	_top = float(geo.get("top", -half))
	_len = float(geo.get("len", sheet.m.y))
	_wid = float(geo.get("wid", sheet.m.x))
	_off = float(geo.get("off", 0.0))
	_back = float(geo.get("back", _top - float(row["binding"]) - 0.0025))
	_tape = float(geo.get("tape", row["tape"]))
	_thick = float(geo.get("thick", row["thick"]))
	_front = float(geo.get("front", half + 0.0025))


## The surface as a page asks it ([PagePart]; [OpenLeaves] answers the same of an open book's): its canvas in pixels and
## meters, where the pen parks off it while a page turns and waits with nothing to do, the room it rests in, and where a point of
## the canvas is in the world.
func canvas() -> Vector2:
	return sheet.px


func size_m() -> Vector2:
	return sheet.m


func park() -> Vector2:
	return sheet.park()


func head() -> Vector2:
	return sheet.head()


func rest_room() -> Rect2:
	return sheet.rest_room()


## Point [param p] of the page (px), [param lift] meters above it, in the world.
func world(p: Vector2, lift: float) -> Vector3:
	var local := Vector3((p.x / sheet.px.x - 0.5) * sheet.m.x, 0.0003 + lift, (p.y / sheet.px.y - 0.5) * sheet.m.y)
	return transform * local


## The surface's own sheets dressed in [param look]'s colors ([method DressedTop.of]): the page being written (its texture
## [param page]), the turning sheet's face [param turning], the pages over, and the make it is on where it has one.
func build(look: Dictionary, page: Texture2D, turning: Texture2D) -> void:
	if _body == null:
		_body = Node3D.new()
		add_child(_body)
		var size := Vector2(_wid, _len)
		_page = Sheet.made(size, {}, page)
		_body.add_child(_page)
		var turn := Data.read("bends", String(row["bend"]))
		_turning = Sheet.made(size, turn, turning)
		# (a sheet bent as it turns casts its own shadow: a twin cut once would keep the first - ShadowCasters)
		_turning.set_meta("shadow_own", true)
		_body.add_child(_turning)
		for _k in _kept:
			var m := Sheet.made(size, turn)
			m.set_meta("shadow_own", true)
			_body.add_child(m)
			_over.append(m)
		_stack_mat = Sheet.plain()
	var paper: Color = look.get("paper", Color(0.985, 0.972, 0.9))
	var back := Color(paper.r * _tint.r, paper.g * _tint.g, paper.b * _tint.b).darkened(0.02)
	Sheet.dressed(_page.material_override as ShaderMaterial, Color(0.9, 0.88, 0.8), _tint, page)
	Sheet.dressed(_turning.material_override as ShaderMaterial, back, _tint, turning)
	for m in _over:
		Sheet.dressed(m.material_override as ShaderMaterial, back, _tint)
	Sheet.dressed(_stack_mat, back, _tint)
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
	_lies(geo)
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
	var place := Vector4(_wid / sheet.m.x, _len / sheet.m.y, 0.0, -_off / sheet.m.y)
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


## Built make [param b] ([method PropMakes.made]: its node at the origin) stood by its page, for the pad of row [param of_row],
## touching no tree: its pages are its `sheet` parts, the highest the one written on, and its head what stands over their head
## edge. Moved so the canvas lies on that page - its top the row's `binding_over` under the head's edge (the page's own edge where
## nothing stands over it), centered across it, the page's face at y = 0 - and handed back with what [method take] reads under
## `page`: `frame` (where the page lies in the node's own space), `top`, `len`, `wid`, `off`, `back`, `tape`, `thick`, `front`
## (the pad's frame, meters), `page_node` (the top page's part), `stack` (the other pages' parts), `head` and `under` (the rest's
## meshes). A make with no sheet is handed back as it is.
static func place(b: Dictionary, of_row: Dictionary) -> Dictionary:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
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
	var top: AABB = pages[0]["box"]
	var page_nodes := {}
	for p: Variant in pages:
		page_nodes[p["node"]] = true
	var head: Array = []
	var under: Array = []
	var head_box := AABB()
	var all := top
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
		if box.get_center().z < top.position.z:
			head_box = box if head.is_empty() else head_box.merge(box)
			head.append(mi)
		else:
			under.append(mi)
	var canvas_top := top.position.z
	if not head.is_empty():
		canvas_top = maxf(canvas_top, head_box.end.z - float(row["binding_over"]))
	var face := top.end.y
	var shift := Vector3(-top.get_center().x, -face, -float(row["size"][1]) * 0.5 - canvas_top)
	node.position += shift
	var out := b.duplicate()
	out["page"] = {"frame": node.transform.affine_inverse(), "top": top.position.z + shift.z, "len": top.size.z,
		"wid": top.size.x, "off": canvas_top - top.position.z,
		"back": (head_box.position.z if not head.is_empty() else top.position.z - 0.0025) + shift.z,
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
	var lo := maxi(0, over - _kept)
	for k in _kept:
		var j := lo + k
		var m := _over[k]
		var r := rank(j, over, e)
		m.visible = j < over and r >= 0.0
		if m.visible:
			# a page round the head moves with the pad's body, turned all the way at its rank's loop
			_wrapped(m, 1.0, loop_of(j, r), root_of(r), under_of(r))
	_turning.visible = u >= 0.0
	if u >= 0.0:
		var r := rank(over, over, e)
		_wrapped(_turning, u, loop_of(over, r), root_of(r), under_of(r))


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
func tilt(u: float) -> float:
	var up := Ease.smooth((u - _lift[0]) / (_lift[1] - _lift[0]))
	var down := Ease.smooth((u - _lift[2]) / (_lift[3] - _lift[2]))
	return _lift_most * up * (1.0 - down)


## How far over a turn [param u] of the way through its time has the sheet gone: eased in and out.
static func turn_progress(u: float) -> float:
	return Ease.smooth(u)


## Page [param j]'s place among the loops, 0 the innermost drawn, with [param over] pages over and the next [param e] of the
## way over them: past the ones kept they close up a loop's width as it comes.
func rank(j: int, over: int, e: float) -> float:
	return float(j) - maxf(0.0, float(over) + e - float(_kept))


## The radius of page [param j]'s loop at [param r] (its [method rank]): each later page's a gap
## rounder, by a little more or less ([member seed]'s), and never as little as its root's step.
func loop_of(j: int, r: float) -> float:
	var h := float(absi(hash(["pad-loop", seed, j])) % 10007) / 10006.0
	return _loop + maxf(r, 0.0) * _gap + _gap * _gap_spread * (h - 0.5)


func root_of(r: float) -> float:
	return _root + (float(_kept) - r) * _root_step


func under_of(r: float) -> float:
	return -_thick - _under - maxf(r, 0.0) * _under_step
