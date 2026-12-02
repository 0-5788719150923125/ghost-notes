extends Node3D
class_name LegalPad

## LegalPad - the surface a pen writes on ([PagePart]) over a pad's pages: the page being written drawn on the pad's top page,
## and the pages turned over its head. The pad is a prop in a role ([PropMakes] `legal_pad`, the make the desk's set stands,
## [method DeskLook.generate]): its pages are its `sheet` parts, the highest the one written on, and what stands over their
## head (the binding) is its head. [method place] stands a make by its page - the canvas's top just under the head's edge, its
## face at y = 0 - and [method take] dresses it: the top page drawn by the surface, the stack under it in the page's paper, the
## role's own make in the look's board and binding. With no make it draws the page alone, the size of its canvas.
##
## A page is turned as a hand turns one. The sheet is lifted at its foot, the bottom right corner a little ahead ([constant
## LEAD]), and rolled: flat on the pad up to where it has lifted, round a bend that moves up the page toward the binding as
## it tightens (a clipped photo's roller, [ClippedPhotosPart], here as long as the page), and straight beyond it,
## its free end trailing while it swings ([constant TRAIL]). As it comes over the binding the pad's head is lifted on its
## foot ([method tilt]), the free end curls down behind it and under, and the head comes back down on it as the curl
## tightens round the binding ([method curve]): the page is folded round the back of the pad, its end under it.
##
## It stays round the head. Each page turned later comes over it a little rounder ([constant GAP]): a page's root is under
## the roots of the pages turned before it, so its loop goes round theirs, the newest outermost. The loops' bulge in front
## of the binding covers the top of the page being written, above its first rule, and they fan apart round the head. The
## [constant KEPT] newest are drawn - older ones lie inside them, unseen - and as one more comes over, the rest close up a
## loop's width.
##
## A pure function of how many pages are over and how far the one turning has gone ([method show_turned]), so a seek lands
## on the pad as it was. A sheet is its profile, a curve in the pad's own (z, y) - z toward the foot, y up - from its root
## at the page's top edge, under the binding, to its foot, swept across the page's width; the pad's body - the make and every
## sheet with it - is turned on its foot by the tilt.
##
## Test: tests/world/legal_pad_unit.gd (a make stood by its page), tests/world/desk_light_check.gd (the desk's set stands it),
## tests/world/sheet_light_check.gd (a sheet's light).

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
## A sheet: the points along it, the steps between two of them, and the columns across a turning one.
const SAMPLES := 240
const STEPS := 2
const COLUMNS := 8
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
## Where a page turns down behind the head: this far behind the binding's back.
const BEHIND := 0.0015
## The turn, as shares of [constant PenPlan.TURN]: the sheet is over the binding by [constant FLIP]; its free end curls
## under over [constant WRAP]; the head is lifted over the first two of [constant RAISE] and set down over the last two, by
## [constant RAISE_MOST] radians at most, and the curl is tight round the head as it is down.
const FLIP := 0.45
const WRAP := Vector2(0.36, 0.62)
const RAISE := Vector3(0.2, 0.48, 0.62)
const RAISE_DOWN := 0.92
const RAISE_MOST := 0.42
## The lift: the bend's radius as the foot first lifts, how far up the page it lifts from (a share of its length), how much
## the free end trails while it swings, and how far ahead (of the turn's 0 to 1) the bottom right corner is mid-turn.
const ROLL := 0.10
const PEEL := 0.62
const TRAIL := 1.2
const LEAD := 0.07
## How far a sheet keeps above the desk while the head is up (meters).
const CLEAR := 0.0004
## Paper is not quite white under the lamp: what the page's texture is multiplied by.
const TINT := Color(0.93, 0.92, 0.88)
## Paper is thin: this much of the light on one side of a sheet comes through to the other ([constant SHEET_SHADER]'s
## BACKLIGHT), so a sheet rolled up and over, its back away from every light, is not black; what stays dark is its shadow.
##
## Only the light on its other side: Godot's own BACKLIGHT adds `(1/PI - diffuse) * BACKLIGHT` whichever side a light is on
## (scene_forward_lights_inc.glsl), which would show the writing on a sheet's face through its back (the first line and a
## half lie face down on the binding). On its back a sheet therefore passes only what falls on its face ([constant
## SHEET_SHADER]'s light()). Its face is lit exactly as Godot lights it, that term and all.
const THROUGH := 0.45

const SHEET_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D front : source_color, filter_linear, repeat_disable;
// where the canvas lies on the sheet: across it (x, as the sheet's width over the canvas's), along it (y), and how far down the
// sheet it begins (w, as a share of the canvas's length, negative) - past its edges, its edge's paper (LegalPad._shape_page)
uniform vec4 place = vec4(1.0, 1.0, 0.0, 0.0);
uniform float has_front = 1.0;
uniform vec3 tint : source_color = vec3(0.93, 0.92, 0.88);
uniform vec3 back : source_color = vec3(0.9, 0.88, 0.8);
// how much of the light on one side comes through to the other (LegalPad.THROUGH)
uniform float through = 0.45;
// the paper's own specular (SPECULAR), named once: light() reads it as the engine's model would
const float SHEEN = 0.12;
// 1 where the sheet's back is seen: only there does light() count the light through it by the side it falls on
varying float seen_back;

// A small box filter over the pixel's footprint (the book's, BoundBookPart.LEAF_SHADER): a page's target
// has no mipmaps, and its thin rules minified without them broke into dashes in a wide shot.
vec4 tap(sampler2D tex, vec2 uv) {
	vec2 dx = dFdx(uv) * 0.38;
	vec2 dy = dFdy(uv) * 0.38;
	vec4 c = texture(tex, uv) * 2.0;
	c += texture(tex, uv + dx + dy);
	c += texture(tex, uv + dx - dy);
	c += texture(tex, uv - dx + dy);
	c += texture(tex, uv - dx - dy);
	return c / 6.0;
}

void fragment() {
	vec2 uv = vec2(0.5 + (UV.x - 0.5) * place.x, UV.y * place.y + place.w);
	// the page's face is written; its back is plain paper
	ALBEDO = FRONT_FACING && has_front > 0.5 ? tap(front, uv).rgb * tint : back;
	// paper is thin: the lamp behind a lifted sheet comes through it - and through a written one, the writing
	// on its face shows on its back where it does, the other way round (its rules and ink keep some light back)
	BACKLIGHT = ALBEDO * through;
	if (!FRONT_FACING && has_front > 0.5) {
		vec3 seen = tap(front, uv).rgb * tint;
		float kept = clamp(dot(seen, vec3(0.3, 0.59, 0.11)) / max(dot(back, vec3(0.3, 0.59, 0.11)), 0.01), 0.0, 1.0);
		BACKLIGHT *= mix(1.0, kept, 0.6);
	}
	seen_back = FRONT_FACING ? 0.0 : 1.0;
	ROUGHNESS = 0.92;
	SPECULAR = SHEEN;
}

float schlick(float u) {
	float m = 1.0 - u;
	float m2 = m * m;
	return m2 * m2 * m;
}

// GODOT'S OWN LIGHT (4.7's light_compute: Burley's diffuse, Schlick-GGX's specular, its backlight term on the face) -
// but on the back, the light through the sheet is only what falls on its face, as much as falls there
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float cl = max(ndl, 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-4);
	vec3 h = normalize(VIEW + LIGHT);
	float lh = clamp(dot(LIGHT, h), 0.0, 1.0);
	float fd90 = 2.0 * lh * lh * ROUGHNESS - 0.5;
	float brdf = (1.0 / PI) * (1.0 + fd90 * schlick(nv)) * (1.0 + fd90 * schlick(cl)) * cl;
	DIFFUSE_LIGHT += LIGHT_COLOR * brdf * ATTENUATION;
	float passed = seen_back > 0.5 ? max(-ndl, 0.0) / PI : 1.0 / PI - brdf;
	DIFFUSE_LIGHT += LIGHT_COLOR * passed * BACKLIGHT * ATTENUATION;
	float a = ROUGHNESS * ROUGHNESS;
	float nh = clamp(dot(NORMAL, h), 0.0, 1.0);
	float k = a / (1.0 - nh * nh + nh * a * nh * a);
	float d = k * k / PI;
	float g = clamp(0.5 / mix(2.0 * cl * nv, cl + nv, a), 0.0, 1.0);
	float f0 = 0.16 * SHEEN * SHEEN;
	float f = f0 + (clamp(f0 * 50.0 * 0.33 * 3.0, 0.0, 1.0) - f0) * schlick(lh);
	SPECULAR_LIGHT += vec3(cl * d * f * g) * LIGHT_COLOR * ATTENUATION * SPECULAR_AMOUNT;
}
"""

## The episode's seed: how much rounder each page's loop is than the last.
var seed := 1
var _body: Node3D                  # the pad itself, turned on its foot as a page is tucked under it
var _page: MeshInstance3D
var _turning: MeshInstance3D
var _over: Array = []              # the pages lying over, newest last
var _page_mat: ShaderMaterial
var _turn_mat: ShaderMaterial
var _over_mat: ShaderMaterial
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
		_page = MeshInstance3D.new()
		_page.mesh = PlaneMesh.new()
		_body.add_child(_page)
		_page_mat = _sheet_material(page, true)
		_turn_mat = _sheet_material(turning, true)
		_over_mat = _sheet_material(null, false)
		_page.material_override = _page_mat
		_turning = MeshInstance3D.new()
		_turning.material_override = _turn_mat
		# (a sheet given a new shape as it turns casts its own shadow: a twin cut once would keep the first - ShadowCasters)
		_turning.set_meta("shadow_own", true)
		_body.add_child(_turning)
		for _k in KEPT:
			var m := MeshInstance3D.new()
			m.material_override = _over_mat
			m.set_meta("shadow_own", true)
			_body.add_child(m)
			_over.append(m)
	_page_mat.set_shader_parameter("front", page)
	_turn_mat.set_shader_parameter("front", turning)
	var paper: Color = look.get("paper", Color(0.985, 0.972, 0.9))
	var back := Color(paper.r * TINT.r, paper.g * TINT.g, paper.b * TINT.b).darkened(0.02)
	_turn_mat.set_shader_parameter("back", back)
	_over_mat.set_shader_parameter("back", back)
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


## The page being written, as big as the page under it and where it lies, the canvas on it at its own scale ([constant
## SHEET_SHADER]'s `place`); every page over reshaped at the next [method show_turned].
func _shape_page() -> void:
	if _body == null:
		return
	(_page.mesh as PlaneMesh).size = Vector2(_wid, _len)
	_page.position = Vector3(0.0, 0.0002, _top + _len * 0.5)
	var place := Vector4(_wid / W, _len / H, 0.0, -_off / H)
	_page_mat.set_shader_parameter("place", place)
	_turn_mat.set_shader_parameter("place", place)
	_shown = ""
	for m in _over:
		(m as MeshInstance3D).set_meta("shape", "")


## The make dressed: its top page hidden (the surface draws it), the pages under it in the page's paper, and the role's own
## make's head and back in the look's binding and board.
func _dress_make() -> void:
	if _body == null or _make == null or not is_instance_valid(_make):
		return
	var top: Node3D = _geo.get("page_node")
	if top != null and is_instance_valid(top):
		top.visible = false
	for n in _geo.get("stack", []):
		if is_instance_valid(n):
			for mi in (n as Node).find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_override = _over_mat
	if not _own:
		return
	for pair in [["head", _binding], ["under", _board]]:
		for mi in _geo.get(pair[0], []):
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
	for w in b.get("works", []):
		if (w as Dictionary).get("work") is Dictionary and ((w as Dictionary)["work"] as Dictionary).has("sheet"):
			pages.append({"node": w["node"], "box": _box_in(w["node"], node)})
	if pages.is_empty():
		return b
	pages.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return (p["box"] as AABB).end.y > (q["box"] as AABB).end.y)
	var sheet: AABB = pages[0]["box"]
	var page_nodes := {}
	for p in pages:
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
	for mi in list:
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


static func _sheet_material(front: Texture2D, written: bool) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = SHEET_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("front", front)
	mat.set_shader_parameter("has_front", 1.0 if written else 0.0)
	mat.set_shader_parameter("tint", TINT)
	mat.set_shader_parameter("through", THROUGH)
	return mat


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
		var m: MeshInstance3D = _over[k]
		var r := rank(j, over, e)
		m.visible = j < over and r >= 0.0
		var mk := "%d|%.4f" % [j, r]
		if m.visible and m.get_meta("shape", "") != mk:
			# a page round the head moves with the pad's body; its shape changes only as its rank does
			var c := curve(1.0, loop_of(j, r, seed), root_of(r), under_of(r))
			m.mesh = sheet_mesh(c, c, 2)
			m.set_meta("shape", mk)
	_turning.visible = u >= 0.0
	if u >= 0.0:
		var r := rank(over, over, e)
		var lead := LEAD * sin(PI * clampf(u / FLIP, 0.0, 1.0))
		var lc := curve(clampf(u - lead, 0.0, 1.0), loop_of(over, r, seed), root_of(r), under_of(r), beta)
		var rc := curve(clampf(u + lead, 0.0, 1.0), loop_of(over, r, seed), root_of(r), under_of(r), beta)
		_turning.mesh = sheet_mesh(lc, rc, COLUMNS)


## The pad's body turned on its foot by [param beta] radians, its head up.
func body_at(beta: float) -> Transform3D:
	var foot := Vector3(0.0, -_thick, _front)
	return Transform3D(Basis.IDENTITY, foot) * Transform3D(Basis(Vector3.RIGHT, beta), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -foot)


## A point of the pad's body (z, y) where it is on the desk with the head up [param beta] radians: in
## the pad's frame, the one the pen and the camera know.
func lifted(q: Vector2, beta: float) -> Vector2:
	var p := body_at(beta) * Vector3(0.0, q.y, q.x)
	return Vector2(p.z, p.y)


## How far the pad's head is lifted [param u] of the way through a turn (radians): up as the page comes over, held while its
## end goes under, and down again before the pen comes back ([constant PenPlan.PARK_BACK]).
static func tilt(u: float) -> float:
	var up := _ease(clampf((u - RAISE.x) / (RAISE.y - RAISE.x), 0.0, 1.0))
	var down := _ease(clampf((u - RAISE.z) / (RAISE_DOWN - RAISE.z), 0.0, 1.0))
	return RAISE_MOST * up * (1.0 - down)


static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## How far over a turn [param u] of the way through its time has the sheet gone: eased in and out.
static func turn_progress(u: float) -> float:
	var x := clampf(u, 0.0, 1.0)
	return x * x * (3.0 - 2.0 * x)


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


## A sheet's profile: (z, y) in the pad's body at [constant SAMPLES] even steps along it, from its root (the page's top
## edge, under the binding) to its foot. [param u] is how far through its turn it is (0 flat on the pad, 1 round the head
## with its end under the pad), [param loop] the radius it goes over the binding at, [param root] how high its root is,
## [param under] how far under the pad its end lies, [param beta] how far the head is lifted (it keeps off the desk).
##
## Its angle along it: 0 up to where it has lifted, then round a bend whose radius tightens from [constant ROLL] to [param
## loop] as the lift moves up the page, the free part straight on, trailing while it swings. Once over the binding the free
## part curls down: first all one arc, then, as the head comes down, a bend round the head's back as tight as the loop, and
## the rest straight under the pad.
func curve(u: float, loop: float, root: float, under: float, beta := 0.0) -> PackedVector2Array:
	var top := _top
	var a := _ease(clampf(u / FLIP, 0.0, 1.0))
	var phi := PI * a
	var peel := PEEL * _len * pow(1.0 - a, 1.4)
	var r := loop + (ROLL - loop) * pow(1.0 - a, 1.6)
	var bend := peel + phi * r
	var trail := -TRAIL * sin(phi) * (1.0 - a) / _len
	# behind the head it turns down: all its free part one arc while it swings, then tightening round
	# the head's back as the head comes down
	var back := _back - BEHIND
	var turn_at := bend + (top - back)
	var free := maxf(_len - turn_at, 0.001)
	var phi2 := PI * _ease(clampf((u - WRAP.x) / (WRAP.y - WRAP.x), 0.0, 1.0))
	var tight := (root + 2.0 * loop - under) * 0.5
	var rho := minf(free / maxf(phi2, 1e-3), 0.6)
	if u > WRAP.y:
		var k := pow(tilt(u) / RAISE_MOST, 1.3)
		rho = tight + (free / PI - tight) * k
	var out := PackedVector2Array()
	var p := Vector2(top, root)
	out.append(p)
	var ds := _len / float((SAMPLES - 1) * STEPS)
	var s := 0.0
	for _i in range(1, SAMPLES):
		for _k in STEPS:
			var mid := s + ds * 0.5
			var th := 0.0
			if mid >= bend:
				th = phi + trail * (mid - bend)
				if mid >= turn_at:
					th += minf((mid - turn_at) / rho, phi2)
			elif mid > peel:
				th = (mid - peel) / r
			p += Vector2(cos(th), sin(th)) * ds
			if p.y > -_thick * 0.5:
				p.y = maxf(p.y, floor_at(p.x, root))
			s += ds
		out.append(_off_desk(p, beta))
	return out


## What is under a sheet at [param z] over the pad (its body's frame): the page up to its top edge
## (where the sheet lies at its [param root]) and the head over the binding; nothing behind it.
func floor_at(z: float, root: float) -> float:
	if z >= _top:
		return root
	if z >= _back:
		return _tape + 0.0002
	return -INF


## [param p] (the body's frame) kept [constant CLEAR] above the desk the body stands on with its head up
## [param beta]: where it would be under the desk's face, it lies on it.
func _off_desk(p: Vector2, beta: float) -> Vector2:
	var desk := -_thick - Tables.LAYERS_UNDER - 0.0001
	var w := lifted(p, beta)
	if w.y >= desk + CLEAR:
		return p
	var back := body_at(beta).affine_inverse() * Vector3(0.0, desk + CLEAR, w.x)
	return Vector2(back.z, back.y)


## A sheet's mesh between its left edge's profile [param left] and its right edge's [param right], in
## [param columns] across the page's width: its face (UV across and along the sheet) up when it lies flat.
func sheet_mesh(left: PackedVector2Array, right: PackedVector2Array, columns: int) -> ArrayMesh:
	var n := left.size()
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var pts: Array = []
	for i in n:
		var row := PackedVector3Array()
		for c in columns:
			var f := float(c) / float(columns - 1)
			var q := left[i].lerp(right[i], f)
			row.append(Vector3((f - 0.5) * _wid, q.y, q.x))
		pts.append(row)
	for i in n:
		for c in columns:
			var along: Vector3 = (pts[mini(i + 1, n - 1)] as PackedVector3Array)[c] \
				- (pts[maxi(i - 1, 0)] as PackedVector3Array)[c]
			var across: Vector3 = (pts[i] as PackedVector3Array)[mini(c + 1, columns - 1)] \
				- (pts[i] as PackedVector3Array)[maxi(c - 1, 0)]
			var nrm := along.cross(across)
			verts.append((pts[i] as PackedVector3Array)[c])
			normals.append(nrm.normalized() if nrm.length() > 1e-9 else Vector3.UP)
			uvs.append(Vector2(float(c) / float(columns - 1), float(i) / float(n - 1)))
	var idx := PackedInt32Array()
	for i in n - 1:
		for c in columns - 1:
			var a := i * columns + c
			var b := a + 1
			var d := a + columns
			var e := d + 1
			idx.append_array([a, b, d, b, e, d])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
