extends FormatPart
class_name PagePart

## PagePart - a page a pen writes on by itself as the voice reads (next/formats_as_data.md, step 3): the pages of a prop in a
## role (its `role`, the desk's legal pad: [PropMakes], stood by the desk's set, [method DeskLook.generate]), the page drawn on
## its top page and its ink laid as the pen's plan says ([PenPart]), the pen picked up from where it lies and set down again, and
## the pages turned over its head ([LegalPad], the surface over the make's pages). A format with a pen names `page` beside `pen`.
##
## The part that lays the page out (a lesson's, a letter's, an episode's) fills [member _actions] (laid out on the page: `page`,
## `at`, `k`, `w`, `h`, `d`), [member _strokes] (an item's [method Ink.schedule]) and [member _records] (its typeset record, a
## part's box in `anchors`), sets [member look] (the paper's, rules', ink's and pen's colors and where the pens lie, [method
## DeskLook.of]) and [member _seed] (the hand's), then [method begin]s it and dresses it ([method take_look]). Each frame, before
## it reads the moment, it asks the format for the page to be laid out again where its document changed (`writing_lay_out`).
## The make its pages are on is the set's thing playing its `role` ([method pad], handed to the set by the desk; [method stood]
## takes it as the set stands).
##
## It answers what the pen's plan asks of its page (`page_now`, `page_point`, `target_box`, `page_during`, `page_rest_near`,
## `page_park`, `page_head`, `page_length`, `page_opening`, `page_in_hand_by`), and shows the plan: the ink on the page at the
## plan's moment, the pen picked up and set down, the pages turned - a pure function of the voice's time, so a seek lands on the
## page as it was. A part beside it changes what it does by answering, through the format, `writing_action_point`,
## `writing_pen_during`, `writing_released_by`, `writing_pen_in_hand`, `writing_place_pen` and
## `writing_pen_xf` (each with the page's own where none does). Of the show it asks `opening_held_at` (when the page is first seen
## sharp) and `camera_lead` (how long a camera's framing looks ahead: the pen is picked up after it).
##
## The pen has no hand, and is the table's ([Pen]): it leans to the top right of the frame from its nib, swaying slowly, turning a
## little with where the nib is on the page, its top trailing the nib's travel; off the paper the nib drifts a few millimeters,
## never while it writes. It points at what is spoken of: the nib comes down close over the named thing, sweeping along under a
## wide one, and stays beside its right end so the body leans over clean paper. When it does each thing is its pen part's, and its
## nib's way between them too ([PenWay]); before a page turns it drifts off the pad's top right ([constant PARK]).
##
## Test: tests/world/letter_check.gd, tests/table_show/episode_desk_check.gd.

## What it writes on: the role whose make's pages it is ([PropMakes], a make with `sheet` parts).
const FIELDS := {
	"role": {"label": "Its pages", "type": "text", "default": "legal_pad",
		"blurb": "The role whose make the pen writes on, its pages the make's `sheet` parts (the desk's set stands it); none, a page alone."},
}

## The page's canvas (an 8.5 x 11 sheet) and the sheet in the world, in meters.
const PW := LegalPad.PW
const PH := LegalPad.PH
const PAD_W := LegalPad.W
const PAD_H := LegalPad.H
## The pen's body, in meters: nib to top, as [method make_pen] builds it.
const PEN_LEN := 0.135
const PEN_R := 0.0048
const PEN_TOP := PEN_LEN + 0.02
## The pick-up ([method _pick_up_pose]): how long it takes, from lying on the desk to over the first stroke (seconds);
## where the fingers hold it, up from the nib (m); the share of the way it is turned up into the hand over, and the share
## it is raised alone before it is carried; and how high its grip arcs over the pad (m) - its nib clears the pad's edge by
## about the height the pen waits at ([constant Pen.REST_LIFT]).
const PICK_UP := 2.2
const PICK_GRIP := 0.05
const PICK_TURN := 0.45
const PICK_CARRY := 0.25
const PICK_ARC := 0.05
## The set-down ([method _set_down_pose]): how long after the pen's last action it begins (seconds) - the nib settles
## beside where it stopped first, as after any line ([PenPart]); the way back is the pick-up's, [constant PICK_UP] long.
const SET_DOWN_AFTER := 1.0
## Where the pen waits off the pad while a page turns (px of the page: right of its edge, level with its top margin).
const PARK := Vector2(LegalPad.PW + 90.0, LegalPad.FIRST_RULE * 0.5)
## The page's margin line, from its left edge (px). Its colors, the paper's and the ink's are [member look]'s.
const MARGIN_X := 128.0
## A faint line ([constant Ink.FAINT], a figure's grid): how thin it may be drawn (px) and how light.
const FAINT_W := 1.3
const FAINT_ALPHA := 0.38

var _subs = null
## The hand's seed: how the pen sways and drifts, and the pad's own.
var _seed := 1
## The look the page is drawn in ([method DeskLook.of]): its paper, rules, margin and ink, the pen's body and trim, where the
## pens lie.
var look: Dictionary = DeskLook.of(1)
var _actions: Array = []           # as the part that lays the page out laid them
var _records := {}                 # item id -> its typeset record (a part's box in `anchors`)
var _strokes := {}                 # item id -> Ink.schedule
var _first_pen := 0               # the pen picked up first: the page's own, or a letter's first ink
## Worked out once, not every frame: each finished action's ink, the same at any later moment ([method _done_ink_of]), and the
## pages at a moment of a plan ([method _pages]).
var _done_ink := {}
var _pages_now := NAN
var _pages_rev := -1
var _pages_got := Vector2i.ZERO
var _by_page := {}                  # a page -> its actions, in order ([method _page_actions]), for the actions in _by_page_of
var _turning: Array = []            # ...and the actions a page is turned for, in order
var _by_kind := {}                  # ...and each kind's ([method _of_kind])
var _by_page_of: Array = []
var _now := 0.0
var _last_now := -1.0

var _vp: SubViewport               # the page being written: the dry page under the wet ink
var _vp_dry: SubViewport           # ...its paper, rules and finished ink, inside it
var _vp_turn: SubViewport          # the page turning away
var _canvas: PadCanvas             # the page being written: its dry ink
var _wet: PadCanvas                # and over it, what the pen is writing now
var _canvas_turn: PadCanvas
var _pad: LegalPad
var _lacquer: StandardMaterial3D   # the pen's body
var _trim: StandardMaterial3D      # ...and its metal
var _pen: Node3D
var _pen_part: FormatPart = null
var _asked := {}


## A page, drawn: paper, rules, and the ink on page [member page] now - all of it, or one [member part].
##
## Redrawn only when what it shows has changed ([method show_page]): a redraw frees and rebuilds every stroke on it (each
## polyline is a GPU polygon of its own, some 400 on a full page), so redrawing every frame is costly and has crashed the
## engine in `free_polygon`. The page being written is therefore two: its `dry` ink, redrawn as a formula is finished or
## the page changes, under its `wet`, only what the pen is writing now.
class PadCanvas extends Node2D:
	var sheet: PagePart
	var page := 0
	## "all"; "dry" - the paper, its rules and the ink finished on it; or "wet" - only the ink still
	## being written, over the dry.
	var part := "all"
	var _shown: Array = []

	## Shows page [param p] as [param state] has it (its part of [method PagePart.page_state]):
	## queued for a redraw only when either has changed. True when it was.
	func show_page(p: int, state: Array) -> bool:
		if p == page and state == _shown:
			return false
		page = p
		_shown = state
		queue_redraw()
		return true

	## Laid out again: the next [method show_page] redraws, whatever it shows.
	func forget() -> void:
		page = -1
		_shown = []

	func _draw() -> void:
		if sheet == null:
			return
		var look: Dictionary = sheet.look
		if part != "wet":
			draw_rect(Rect2(0, 0, PW, PH), look["paper"])
			var y := LegalPad.FIRST_RULE
			while y < PH - 20.0:
				draw_line(Vector2(0, y), Vector2(PW, y), look["rule"], 2.6, true)
				y += LegalPad.RULE
			draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, PH), look["margin"], 2.0)
			draw_line(Vector2(MARGIN_X + 6.0, 0), Vector2(MARGIN_X + 6.0, PH), look["margin"], 1.5)
		if page < 0:
			return
		var ink: Color = look["ink"]
		# what is shown is what was worked out for it this frame ([method PagePart.page_state]): the dry its
		# finished actions, the wet `[action, share, ...]` - never the page walked again
		var lines: Array = []
		match part:
			"dry":
				for i in _shown:
					lines.append_array(sheet._done_ink_of(int(i)))
			"wet":
				for k in range(0, _shown.size(), 2):
					lines.append_array(sheet._ink_of(int(_shown[k])))
			_:
				lines = sheet.page_ink(page, part)
		for line in lines:
			var pts: PackedVector2Array = line["points"]
			var own: Color = line.get("color", ink)
			var c := Color(own, FAINT_ALPHA) if bool(line.get("faint", false)) else own
			if pts.size() >= 2:
				draw_polyline(pts, c, float(line["width"]), true)
			elif pts.size() == 1:
				draw_circle(pts[0], float(line["width"]) * 0.5, c)


# --- mount -------------------------------------------------------------------------------

## The pages' viewports, and the pad and the pen standing in the format's world ([WorldPart]).
func mount(_st: SubViewport) -> void:
	# a page is rendered only when it changes: its finished ink is a viewport of its own, rendered as a line is finished;
	# the page the pad shows is that under the line being written, rendered as the pen moves; the turning page once a turn
	# ([method _show_pages])
	_vp_dry = _page_viewport(["dry"])
	_canvas = _vp_dry.get_child(0) as PadCanvas
	_vp = _page_viewport([])
	# inside the page it is drawn under, so it is rendered before it
	remove_child(_vp_dry)
	_vp.add_child(_vp_dry)
	var under := TextureRect.new()
	under.texture = _vp_dry.get_texture()
	_vp.add_child(under)
	_wet = PadCanvas.new()
	_wet.sheet = self
	_wet.part = "wet"
	_vp.add_child(_wet)
	_vp_turn = _page_viewport(["all"])
	_canvas_turn = _vp_turn.get_child(0) as PadCanvas
	_pad = LegalPad.new()
	format.world_root.add_child(_pad)
	_lacquer = StandardMaterial3D.new()
	_lacquer.metallic = 0.3
	_lacquer.roughness = 0.28
	_trim = StandardMaterial3D.new()
	_trim.metallic = 0.9
	_trim.roughness = 0.3
	_pen = make_pen(_lacquer)
	format.world_root.add_child(_pen)


## A page's viewport, drawn by a [PadCanvas] for each of [param parts], the first at the bottom.
func _page_viewport(parts: Array) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(PW), int(PH))
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	for part in parts:
		var c := PadCanvas.new()
		c.sheet = self
		c.part = String(part)
		vp.add_child(c)
	return vp


## The make its pages are on, as the set is handed it ([method DeskLook.generate]'s `pad`): `{role, choice}` - its `role` and
## the make the set's `makes` choose for it (none: the role's own) - or {} where it names none.
func pad() -> Dictionary:
	var role := String(setting("role"))
	if not PropMakes.ROLES.has(role):
		return {}
	var sp = format.part_by("set")
	var makes: Variant = sp.setting("makes") if sp != null else {}
	var choice: Variant = (makes as Dictionary).get(role, {}) if makes is Dictionary else {}
	return {"role": role, "choice": choice if PropMakes.valid_for(role, choice) else {}}


## The set has stood ([SetPart]): the thing playing its `role` taken as the make its pages are on ([method LegalPad.take]), the
## role's own dressed in the look's colors; none, the page alone.
func stood(st: Dictionary) -> void:
	if _pad == null:
		return
	var role := String(setting("role"))
	var roles: Dictionary = st.get("roles", {})
	for k in roles:
		if String(roles[k]) == role and (st.get("rigs", {}) as Dictionary).get(k) is PropRig:
			var rig: PropRig = st["rigs"][k]
			_pad.take(rig.node, rig.built.get("page", {}), (pad().get("choice", {}) as Dictionary).is_empty())
			return
	_pad.take(null, {}, false)


## A pen, its body in [param body] and its trim the page's: its nib at the origin, its body up along +Y.
func make_pen(body: Material) -> Node3D:
	var pen := Node3D.new()
	pen.add_child(_cyl(PEN_R * 0.85, 0.0005, 0.02, 0.01, _trim))
	pen.add_child(_cyl(PEN_R, PEN_R * 0.92, PEN_LEN, 0.02 + PEN_LEN * 0.5, body))
	pen.add_child(_cyl(PEN_R * 1.04, PEN_R * 1.04, 0.006, 0.02 + PEN_LEN * 0.62, _trim))
	return pen


func _cyl(top: float, bottom: float, height: float, y: float, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = top
	c.bottom_radius = bottom
	c.height = height
	m.mesh = c
	m.material_override = mat
	m.position = Vector3(0.0, y, 0.0)
	return m


## The pad and the pen dressed in [member look] and [member _seed]: the pad's paper and binding, the pen's body and trim, and
## every page drawn again.
func take_look() -> void:
	_pad.seed = _seed
	_pad.build(look, _vp.get_texture(), _vp_turn.get_texture())
	var pen: Dictionary = look["pen"]
	_lacquer.albedo_color = pen["body"]
	_trim.albedo_color = pen["trim"]
	for c in [_canvas, _wet, _canvas_turn]:
		(c as PadCanvas).forget()


## The page begun again on [member _actions]: handed to the pen's plan, nothing of it placed, every page drawn again.
func begin() -> void:
	pen().plan_actions(_actions)
	_done_ink = {}
	for c in [_canvas, _wet, _canvas_turn]:
		if c != null:
			(c as PadCanvas).forget()


func begin_session() -> void:
	_seed = format.feed.session_seed()


func release() -> void:
	_subs = null


# --- the frame -------------------------------------------------------------------------------

## The words stay the overlay's to show: the pad shows what is written, not what is said.
func bind_captions(subs) -> bool:
	_subs = subs
	return false


## Its frame before its parts': the page laid out again where its document changed, where the reading is, what a jump back
## forgets.
func before_advance(_features, _delta: float, _bookend: float) -> void:
	var t := maxf(format.feed.show_time(), 0.0)
	var by := _answer("writing_lay_out")
	if by != null:
		by.call("writing_lay_out")
	_now = _subs.now() if _subs != null and is_instance_valid(_subs) else t
	if _now < _last_now - 1.0:
		# back in time: what was shown is not the past any more
		pen().forget_past()
		format.part_by("spine").built_n = -1
	_last_now = _now


## ...and after them: the words heard taken, the pages shown, the pen placed.
func after_advance(_delta: float) -> void:
	if _subs != null and is_instance_valid(_subs) and not _actions.is_empty():
		pen().take_words(_subs.words, false)
	_show_pages()
	_place_pen()


## The part that answers question [param q] beside the page (a letter's, an episode's: its method of that name), null where
## none does and the page's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _asked.has(q):
		_asked[q] = format.answerer(q)
	return _asked[q]


## The pen part ([PenPart]): when the pen does each thing, against the words - the plan this page shows.
func pen():
	if _pen_part == null or not is_instance_valid(_pen_part):
		_pen_part = format.part_by("pen")
	return _pen_part


# --- the pages ---------------------------------------------------------------------------------

## The page being written at [member _now], and the one turning away (-1 when none is): a page begins
## as the turn before it does.
func _pages() -> Vector2i:
	# asked several times a frame (the pages, the camera's arc and framing): the same moment, the same plan
	var plan: Array = pen()._plan
	if _now == _pages_now and pen()._plan_rev == _pages_rev:
		return _pages_got
	var page := 0
	var turning := -1
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		var begin := minf(float(plan[i]["turn_at"]), float(plan[i]["start"]))
		if begin > _now:
			break
		page = int(a["page"])
		var ta := float(plan[i]["turn_at"])
		turning = page - 1 if ta < INF and _now < ta + PenPlan.TURN else -1
	_pages_now = _now
	_pages_rev = pen()._plan_rev
	_pages_got = Vector2i(page, turning)
	return _pages_got


func _show_pages() -> void:
	var p := _pages()
	var now := page_state(p.x)
	var dry := _canvas.show_page(p.x, now["dry"])
	var wet := _wet.show_page(p.x, now["wet"])
	if dry:
		_vp_dry.render_target_update_mode = SubViewport.UPDATE_ONCE
	if dry or wet:
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if p.y < 0:
		_pad.show_turned(p.x, -1.0)
		return
	if _canvas_turn.show_page(p.y, page_state(p.y)["all"]):
		_vp_turn.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ta := INF
	for i in _page_actions(p.x):
		if float(pen()._plan[i]["turn_at"]) < INF:
			ta = float(pen()._plan[i]["turn_at"])
			break
	_pad.show_turned(p.y, clampf((_now - ta) / PenPlan.TURN, 0.0, 1.0))


## The ink on page [param page] now, in the page's pixels: [{points, width}] - what [PadCanvas] draws; all of it, or the
## [param part] finished (`dry`) or still being written (`wet`).
func page_ink(page: int, part := "all") -> Array:
	var out: Array = []
	for i in _on_page(page):
		var done: bool = pen()._written(i) >= 1.0
		if part != "all" and done != (part == "dry"):
			continue
		out.append_array(_done_ink_of(i) if done else _ink_of(i))
	return out


## A finished action's ink, made once: all of it, at any moment after its end ([method _ink_of]).
func _done_ink_of(i: int) -> Array:
	if not _done_ink.has(i):
		_done_ink[i] = _ink_of(i)
	return _done_ink[i]


## What page [param page] shows at [member _now], as its [PadCanvas]es key it: the actions finished
## on it (`dry`), each still being written with how much of it is (`wet`), and both (`all`).
func page_state(page: int) -> Dictionary:
	var dry: Array = []
	var wet: Array = []
	for i in _on_page(page):
		var u: float = pen()._written(i)
		if u >= 1.0:
			dry.append(i)
		else:
			wet.append_array([i, u])
	return {"dry": dry, "wet": wet, "all": dry + wet}


## The actions begun on page [param page] by [member _now], in order (a strike, on the page of what it
## strikes).
func _on_page(page: int) -> Array:
	var out: Array = []
	for i in _page_actions(page):
		var a: Dictionary = _actions[i]
		if float(pen()._plan[i]["start"]) > _now or int(a["page"]) != page or String(a["kind"]) == "point":
			continue
		if String(a["kind"]) == "strike":
			var of := int(a.get("of", -1))
			if of < 0 or int((_actions[of] as Dictionary)["page"]) != page:
				continue
		out.append(i)
	return out


## The actions laid on page [param page], in order - made once the page is laid out, since the pages, the pen and the camera
## ask every frame.
func _page_actions(page: int) -> Array:
	_index()
	return _by_page.get(page, [])


## The actions of [param kind] (a tap, a point...), in order ([method _page_actions]'s index).
func _of_kind(kind: String) -> Array:
	_index()
	return _by_kind.get(kind, [])


## The actions a page is turned for, in order ([method _page_actions]'s index).
func _turn_actions() -> Array:
	_index()
	return _turning


func _index() -> void:
	if is_same(_by_page_of, _actions):
		return
	_by_page = {}
	_turning = []
	_by_kind = {}
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		(_by_page.get_or_add(int(a["page"]), []) as Array).append(i)
		(_by_kind.get_or_add(String(a["kind"]), []) as Array).append(i)
		if bool(a.get("turn", false)):
			_turning.append(i)
	_by_page_of = _actions


## How long action [param i] takes the pen: its ink's, else what the script gave it ([PenPart] asks).
func page_length(i: int) -> float:
	var a: Dictionary = _actions[i]
	return float((_strokes.get(String(a["id"]), {}) as Dictionary).get("length", a.get("write", 0.0)))


## Action [param i]'s ink at [member _now], as polylines in the page's pixels.
func _ink_of(i: int) -> Array:
	var a: Dictionary = _actions[i]
	var out: Array = []
	match String(a["kind"]):
		"pad", "pad-text", "draw":
			var sched: Dictionary = _strokes.get(String(a["id"]), {})
			if sched.is_empty():
				return out
			var k := float(a["k"]) * LegalPad.PX_PER_PT
			# onto the page in one native step, never point by point: a line of handwriting is thousands of them, and the
			# line being written is drawn again every frame
			var to_page := Transform2D(0.0, Vector2(k, k), 0.0, a["at"] as Vector2)
			for s in Ink.at(sched, pen()._ink_time(i))["ink"]:
				var pts: PackedVector2Array = to_page * PackedVector2Array((s as Dictionary)["points"])
				var faint := bool((s as Dictionary).get("faint", false))
				out.append({"points": pts, "width": maxf(FAINT_W if faint else 2.4, float((s as Dictionary)["width"]) * k * 1.35),
					"faint": faint})
		"strike":
			var walked := _along(_struck_path(a), pen()._written(i))
			for j in range(0, walked.size() - 1, 2):
				out.append({"points": PackedVector2Array([walked[j], walked[j + 1]]), "width": 3.2})
	# in its pen's ink: an action that names the ink it is written in (a letter's); none, the look's
	var named := String(a.get("ink", ""))
	if not named.is_empty():
		var col := HandLayout.ink_color(named)
		for d in out:
			(d as Dictionary)["color"] = col
	return out


## The stroke a cross-out draws through a written action: across its middle, a little rising - the whole of it, or
## from [param from] to [param to] px along it alone (words struck inside a line), running past them a little less.
static func _strike_line(a: Dictionary, from := 0.0, to := -1.0) -> Array:
	var at: Vector2 = a.get("at", Vector2.ZERO)
	var w := float(a.get("w", 100.0))
	var h := float(a.get("h", 30.0))
	if to < 0.0:
		return [at + Vector2(-14.0, -h * 0.32), at + Vector2(w + 14.0, -h * 0.45)]
	return [at + Vector2(from - 5.0, -h * 0.34), at + Vector2(to + 5.0, -h * 0.40)]


## The stroke strike [param s] draws through what it strikes (its `of`): across its words alone where it names
## them (`x0`, `x1`).
func _struck_line(s: Dictionary) -> Array:
	var a: Dictionary = _actions[int(s["of"])]
	return _strike_line(a, float(s.get("x0", 0.0)), float(s.get("x1", -1.0)))


## Where a line of type is crossed out, per row of words ([param gap] TeX points apart at least): each row's baseline in the
## record's points and the x it spans, `[[y, x0, x1]]` top down - a sub- or superscript is its row's, never a row.
static func _rows_of(record: Dictionary, gap := 9.0) -> Array:
	var ink: Array = []
	for g in record.get("glyphs", []):
		ink.append([float((g as Dictionary)["y"]), float(g["x"]), float(g["x"]) + float(g["w"])])
	for r in record.get("rules", []):
		ink.append([float((r as Dictionary)["y"]), float(r["x"]), float(r["x"]) + float(r["w"])])
	ink.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var rows: Array = []
	var seen := {}                  # a row's rounded baseline -> how many glyphs sit on it
	var last := -INF
	for q in ink:
		var y := float(q[0])
		if rows.is_empty() or y - last > gap:
			rows.append([y, float(q[1]), float(q[2])])
			seen = {}
		var row: Array = rows.back()
		row[1] = minf(float(row[1]), float(q[1]))
		row[2] = maxf(float(row[2]), float(q[2]))
		var key := roundf(y * 2.0)
		seen[key] = int(seen.get(key, 0)) + 1
		if int(seen[key]) >= int(seen.get(roundf(float(row[0]) * 2.0), 0)):
			row[0] = y
		last = y
	return rows


## The way the pen crosses out what strike [param s] strikes, as a polyline of strokes taken in pairs of points: one stroke
## through a line of words, and through a block of several rows (TeX wrapped it) one stroke across each, left to right, the
## pen lifted between them. The segment from one row's end to the next row's start is that travel, never ink ([method _ink_of]).
func _struck_path(s: Dictionary) -> PackedVector2Array:
	var line := _struck_line(s)
	var a: Dictionary = _actions[int(s["of"])]
	var rows: Array = _rows_of(_records.get(String(a.get("id", "")), {})) if not s.has("x1") else []
	if rows.size() < 2:
		return PackedVector2Array([line[0], line[1]])
	var out := PackedVector2Array()
	var at: Vector2 = a["at"]
	var scale := float(a["k"]) * LegalPad.PX_PER_PT
	var h := float(a.get("h", 30.0))
	for r in rows.size():
		var row: Array = rows[r]
		var y := at.y + float(row[0]) * scale
		var left := Vector2(at.x + float(row[1]) * scale - 14.0, y - h * 0.32)
		var right := Vector2(at.x + float(row[2]) * scale + 14.0, y - h * 0.45)
		out.append(left)
		out.append(right)
	return out


## The first part of polyline [param path], [param u] (0 to 1) of its length.
static func _along(path: PackedVector2Array, u: float) -> PackedVector2Array:
	var total := 0.0
	for i in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
	var want := total * clampf(u, 0.0, 1.0)
	var out := PackedVector2Array([path[0]])
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		if want >= seg:
			out.append(path[i])
			want -= seg
			continue
		out.append(path[i - 1].lerp(path[i], want / seg if seg > 0.0 else 0.0))
		break
	return out


# --- what the pen's plan asks ---------------------------------------------------------------------------------
# When the pen does each thing, and its nib's way between, are its pen part's ([PenPart], [PenWay]); what it asks of the page it
# writes on is answered here.

## The moment the reading is at.
func page_now() -> float:
	return _now


## Where the pen waits off the pad while a page turns ([constant PARK]).
func page_park() -> Vector2:
	return PARK


## Where the nib waits with nothing to do: beside the page's head.
func page_head() -> Vector2:
	return Vector2(PW * 0.84, LegalPad.FIRST_RULE + LegalPad.RULE * 2.0)


## When the page is first seen sharp, its name gone: as the format holds its opening (`opening_held_at`).
func page_opening() -> float:
	return float(format.asked("opening_held_at", [], INF))


## When the pen is over the page, the page seen until [param t]: a camera's lead to it (`camera_lead`), then the pick-up.
func page_in_hand_by(t: float) -> float:
	return t + float(format.asked("camera_lead", [], 0.0)) + PICK_UP


## Where the nib is as it does action [param a] ([param i]), begun at [param start]: asked of the part that answers
## `writing_pen_during`, else the page's own ([method _pen_during_own]).
func page_during(a: Dictionary, i: int, start: float) -> Dictionary:
	var by := _answer("writing_pen_during")
	return by.call("writing_pen_during", a, i, start) if by != null else _pen_during_own(a, i, start)


func _pen_during_own(a: Dictionary, i: int, start: float) -> Dictionary:
	match String(a["kind"]):
		"pad", "pad-text", "draw":
			var sched: Dictionary = _strokes.get(String(a["id"]), {})
			var nib := Pen.on_strokes(sched.get("strokes", []), pen()._ink_time(i))
			return {"p": (a["at"] as Vector2) + (nib["at"] as Vector2) * float(a["k"]) * LegalPad.PX_PER_PT,
				"lift": float(nib["lift"])}
		"strike":
			var of := int(a.get("of", -1))
			if of >= 0:
				var u := clampf((_now - start) / maxf(float(a["write"]), 0.01), 0.0, 1.0)
				var walked := _along(_struck_path(a), u)
				# (an odd count: the pen is on its way from one row's end to the next row's start)
				return {"p": walked[walked.size() - 1], "lift": Pen.REST_LIFT * 0.5 if walked.size() % 2 == 1 else 0.0}
		"point":
			return {"p": Pen.pointing(point_path(a), _now - start, float(pen()._plan[i]["end"]) - start),
				"lift": Pen.POINT_LIFT}
	return {"p": page_head(), "lift": Pen.REST_LIFT}


## Where action [param a] begins ([param first]) or ends on the page: asked of the part that answers `writing_action_point`,
## else the page's own ([method _action_point_own]).
func page_point(a: Dictionary, first: bool) -> Vector2:
	var by := _answer("writing_action_point")
	return by.call("writing_action_point", a, first) if by != null else _action_point_own(a, first)


## Where an action's writing begins ([param first]) or ends, on the page.
func _action_point_own(a: Dictionary, first: bool) -> Vector2:
	match String(a["kind"]):
		"pad", "pad-text", "draw":
			var strokes: Array = (_strokes.get(String(a["id"]), {}) as Dictionary).get("strokes", [])
			if not strokes.is_empty():
				var pts: PackedVector2Array = (strokes[0 if first else strokes.size() - 1] as Dictionary)["points"]
				return (a["at"] as Vector2) + pts[0 if first else pts.size() - 1] * float(a["k"]) * LegalPad.PX_PER_PT
			return a.get("at", Vector2(PW * 0.5, PH * 0.3))
		"strike":
			var of := int(a.get("of", -1))
			if of >= 0:
				var path := _struck_path(a)
				return path[0] if first else path[path.size() - 1]
		"point":
			return point_path(a)[0 if first else 2]
	return page_head()


## What a point points at, on the page (px): the box of the thing it names - a part's, from its ink
## record's `anchors`, else the whole thing's - or a box of negative size when that is not on the page
## the point is made over (or was never written).
func target_box(a: Dictionary) -> Rect2:
	var none := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	var of := int(a.get("of", -1))
	if of < 0 or of >= _actions.size():
		return none
	var t: Dictionary = _actions[of]
	if int(t["page"]) != int(a["page"]) or not t.has("at"):
		return none
	var at: Vector2 = t["at"]
	var part := String(a.get("part", ""))
	var anchors: Dictionary = (_records.get(String(t["id"]), {}) as Dictionary).get("anchors", {})
	var b: Array = anchors.get(part, []) if not part.is_empty() and anchors.get(part) is Array else []
	if b.size() == 4:
		var k := float(t["k"]) * LegalPad.PX_PER_PT
		return Rect2(at + Vector2(float(b[0]), float(b[1])) * k,
			Vector2(float(b[2]) - float(b[0]), float(b[3]) - float(b[1])) * k)
	return Rect2(at.x, at.y - float(t["h"]), float(t["w"]), float(t["h"]) + float(t["d"]))


## The nib's way while point [param a] lasts, on the page (px): [method Pen.point_path] of what it points at - beside the
## end, the pen's body leans away over clean paper, never onto a line below (an aligned block's next line is closer than a
## rule).
func point_path(a: Dictionary) -> Array:
	return Pen.point_path(target_box(a), LegalPad.PX_PER_PT)


## Where the pen rests after writing at [param p] ([method Pen.rest_near]), kept over the page.
static func page_rest_near(p: Vector2) -> Vector2:
	var r := Pen.rest_near(p, LegalPad.PX_PER_PT)
	return Vector2(clampf(r.x, LegalPad.MATH_X, PW - 70.0), clampf(r.y, LegalPad.FIRST_RULE, PH - 80.0))


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## A point of the page (px) in the world, [param lift] meters above it.
func _world(p: Vector2, lift: float) -> Vector3:
	var local := Vector3((p.x / PW - 0.5) * PAD_W, 0.0003 + lift, (p.y / PH - 0.5) * PAD_H)
	return _pad.transform * local


# --- the pen at rest -----------------------------------------------------------------------------
# The pen lies beside the pad's right edge ([method DeskLook.pen_rest]) until it is needed, is picked up as its first
# stroke comes ([method _pick_up_pose]), and is set down a beat after its last action ([method _set_down_pose]).

## When the pen is picked up: `(from, to)`, seconds - [constant PICK_UP] long, over as the nib sets off to its first stroke
## ([method PenPart._reach]). A first action not placed yet is when [method _first_guess] says; INF while neither is known, and
## for a page whose pen does nothing: it lies where it is.
func _pick_up() -> Vector2:
	var i: int = pen()._first_done()
	if i < 0 or i >= pen()._plan.size():
		return Vector2(INF, INF)
	var start := float(pen()._plan[i]["start"])
	if start == INF:
		start = _first_guess()
		if start == INF:
			return Vector2(INF, INF)
	var to: float = start - pen()._reach(-1, i)
	return Vector2(to - PICK_UP, to)


## The pen picked up from where it lies ([method DeskLook.pen_rest]): `{xf, f}`, the pose whole - lying on its widest until
## [method _pick_up] begins; then on its way into the hand ([method _lift]) to its own pose [param base], which it is as the
## pick-up ends; {} from then on.
func _pick_up_pose(base: Transform3D) -> Dictionary:
	var w := _pick_up()
	if w.y < INF and _now >= w.y:
		return {}
	var u := clampf((_now - w.x) / PICK_UP, 0.0, 1.0) if w.x < INF else 0.0
	return {"xf": _lift(base, _first_pen, u), "f": 1.0}


## When the pen is set down: `(from, to)`, seconds - [constant SET_DOWN_AFTER] after its last action ends (and anything
## that keeps it in hand past that, [method _released_by]), and [constant PICK_UP] long. INF while that action is not placed
## yet, and for a page whose pen does nothing: it never left the desk.
func _set_down() -> Vector2:
	var i: int = pen()._last_done()
	if i < 0 or i >= pen()._plan.size():
		return Vector2(INF, INF)
	var end := float(pen()._plan[i]["end"])
	if end == INF:
		return Vector2(INF, INF)
	end = _released_by(end)
	if end == INF:
		return Vector2(INF, INF)
	return Vector2(end + SET_DOWN_AFTER, end + SET_DOWN_AFTER + PICK_UP)


## The pen set down where it lies ([method DeskLook.pen_rest]) once its writing is done: `{xf, f}` as [method
## _pick_up_pose] gives it, the pick-up's way back ([method _lift]) from its own pose [param base] (the pen in hand, at its own
## place), lying there from then on; {} before [method _set_down] begins.
func _set_down_pose(base: Transform3D) -> Dictionary:
	var w := _set_down()
	if w.x == INF or _now <= w.x:
		return {}
	return {"xf": _lift(base, _pen_in_hand(), 1.0 - clampf((_now - w.x) / PICK_UP, 0.0, 1.0)), "f": 1.0}


## Pen [param k] on its way between its place and the hand: lying where it is at [param u] 0; held by its grip ([constant
## PICK_GRIP] up from the nib), raised and turned up into the hand over the first [constant PICK_TURN] of the way, carried
## over the pad from [constant PICK_CARRY] of it in an arc [constant PICK_ARC] high, and brought down to its own pose [param
## base], which it is at 1. A pen put down goes the same way back.
func _lift(base: Transform3D, k: int, u: float) -> Transform3D:
	var lying := _lying(k)
	if u <= 0.0:
		return lying
	var turned := Basis(lying.basis.get_rotation_quaternion().slerp(base.basis.get_rotation_quaternion(),
		_ease(clampf((u - 0.05) / PICK_TURN, 0.0, 1.0))))
	var grip := (lying.origin + lying.basis.y * PICK_GRIP).lerp(base.origin + base.basis.y * PICK_GRIP,
		_ease(clampf((u - PICK_CARRY) / (1.0 - PICK_CARRY), 0.0, 1.0)))
	grip.y += PICK_ARC * _ease(clampf(u / 0.4, 0.0, 1.0)) * (1.0 - _ease(clampf((u - 0.55) / 0.45, 0.0, 1.0)))
	return Transform3D(turned, grip - turned.y * PICK_GRIP)


## Pen [param k] lying at its place ([method DeskLook.pen_rest]), on its widest.
func _lying(k: int) -> Transform3D:
	var rest := DeskLook.pen_rest(look, LegalPad.DESK_Y, k)
	var lie := Vector3.UP * PEN_R * 1.04
	var nib: Vector3 = _pad.transform * ((rest["nib"] as Vector3) + lie)
	return Pen.frame(nib, _pad.transform * ((rest["top"] as Vector3) + lie) - nib)


## From [param a] to [param b] by [param f], turned about the pen's middle where the fingers hold it, and
## lifted clear of the page on the way.
static func _blend(a: Transform3D, b: Transform3D, f: float) -> Transform3D:
	if f <= 0.0:
		return a
	if f >= 1.0:
		return b
	var qa := a.basis.get_rotation_quaternion()
	var qb := b.basis.get_rotation_quaternion()
	var basis := Basis(qa.slerp(qb, f))
	var mid := (a.origin + a.basis.y * PEN_TOP * 0.5).lerp(b.origin + b.basis.y * PEN_TOP * 0.5, f)
	mid += Vector3.UP * sin(PI * f) * 0.05
	return Transform3D(basis, mid - basis.y * PEN_TOP * 0.5)


## When a first stroke not placed yet is due: as the pen's pace guesses it (INF where it does not: the pen lies until the first
## action is placed).
func _first_guess() -> float:
	return float(pen()._first_guess())


## (asked of the part that answers `writing_released_by`, else the page's own, [method _released_by_own])
func _released_by(end: float) -> float:
	var by := _answer("writing_released_by")
	return by.call("writing_released_by", end) if by != null else _released_by_own(end)


## How long the pen stays in hand past its last action's [param end]: no longer here; a letter's point at the camera holds it.
func _released_by_own(end: float) -> float:
	return end


## (asked of the part that answers `writing_pen_in_hand`, else the page's own, [method _pen_in_hand_own])
func _pen_in_hand() -> int:
	var by := _answer("writing_pen_in_hand")
	return by.call("writing_pen_in_hand") if by != null else _pen_in_hand_own()


## Which pen is in hand: the first. A letter changes pens.
func _pen_in_hand_own() -> int:
	return _first_pen


## (asked of the part that answers `writing_place_pen`, else the page's own, [method _place_pen_own])
func _place_pen() -> void:
	var by := _answer("writing_place_pen")
	if by != null:
		by.call("writing_place_pen")
	else:
		_place_pen_own()


func _place_pen_own() -> void:
	_pen.global_transform = _pen_xf()


## (asked of the part that answers `writing_pen_xf`, else the page's own, [method _pen_xf_own])
func _pen_xf() -> Transform3D:
	var by := _answer("writing_pen_xf")
	return by.call("writing_pen_xf") if by != null else _pen_xf_own()


## The pen's transform at [member _now]: in the hand ([method _held_xf]), or on its way from where it lies or back to it. A part
## that lays poses of its own over it answers for itself.
func _pen_xf_own() -> Transform3D:
	var base := _held_xf()
	var pose := _pick_up_pose(base)
	if pose.is_empty():
		pose = _set_down_pose(base)
	return base if pose.is_empty() else _blend(base, pose["xf"], float(pose["f"]))


## The pen in the hand at [member _now]: its nib where [method PenPart.pen_at] says, its body leaning as the hand does ([method
## Pen.lean]) and drifting off the paper ([method Pen.drift]).
func _held_xf() -> Transform3D:
	var at: Dictionary = pen().pen_at()
	var p: Vector2 = at["p"]
	var lift := float(at["lift"])
	var still := float(at.get("still", 0.0))
	var keep := _now
	_now = keep - Pen.MOTION_DT
	var before: Vector2 = pen().pen_at()["p"]
	_now = keep
	var moved := (p - before) / Pen.MOTION_DT
	var up := Pen.lean(Pen.UP, _now, _seed, p.x / PW, Vector3(moved.x / PW * PAD_W, 0.0, moved.y / PH * PAD_H), still)
	var nib := _world(p, lift) + Pen.drift(_now, _seed, lift, still)
	if still > 0.0:
		# ...a settled hand readjusting its hold now and then: the top turned, the nib barely moved
		var hold := Pen.readjust(_now, _seed)
		up = Pen.turned(up, float(hold["yaw"]) * still, float(hold["tilt"]) * still)
		nib += (hold["nib"] as Vector3) * still
	return Pen.frame(nib, up)
