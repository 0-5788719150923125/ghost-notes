extends FormatPart
class_name PagePart

## PagePart - a page a pen writes on by itself as the voice reads (next/formats_as_data.md, step 3): its ink laid as the pen's
## plan says ([PenPart]), the pen picked up from where it lies and set down again, and the pages turned, on the surface its
## `surface` names. On a `pad`, the pages of a prop in a role (its `role`, the desk's legal pad: [PropMakes], stood by the desk's
## set, [method DeskLook.generate]), the page drawn on its top page and turned over its head ([LegalPad], the surface over the
## make's pages). On a `book`, the leaves of the bound book ([BookSurface]): a page of the plan is a spread, its canvas the two
## leaves side by side, each leaf's ink drawn by the page drawn (`page_ink`, `page_written`, [BookPagePart]) and the leaf turned
## at the plan's turn (`book_leaf_turn`). A format with a pen names `page` beside `pen`.
##
## The part that lays the page out (a lesson's, a letter's, an episode's) fills [member _actions] (laid out on the page: `page`,
## `at`, `k`, `w`, `h`, `d`), [member _strokes] (an item's [method Ink.schedule]) and [member _records] (its typeset record, a
## part's box in `anchors`), sets [member look] (the paper's, rules', ink's and pen's colors and where the pens lie, [method
## DeskLook.of]) and [member _seed] (the hand's), then [method begin]s it and dresses it ([method take_look]). Each frame, before
## it reads the moment, it asks the format for the page to be laid out again where its document changed (`writing_lay_out`).
## The make its pages are on is the set's thing playing its `role` ([method pad], handed to the set by the desk; [method stood]
## takes it as the set stands). What it asks of where it writes - the canvas's size in pixels and meters, where the pen parks and
## waits, where a page point is in the world, where the pen lies - is its surface's ([member _pad]).
##
## It answers what the pen's plan asks of its page (`page_now`, `page_point`, `target_box`, `page_during`, `page_rest_near`,
## `page_park`, `page_head`, `page_length`, `page_opening`, `page_in_hand_by`), and shows the plan: the ink on the page at the
## plan's moment, the pen picked up and set down, the pages turned - a pure function of the voice's time, so a seek lands on the
## page as it was. The ink is the one way ink becomes visible ([InkPicture]): each canvas's (a pad's page, a book's leaf) drawn
## once on a worker from the actions laid on it, each its write ([method _plan_ink]), and shown as far as the pen has got ([method
## canvas_written]) - on a pad by its page's viewport ([InkPicture.PageLayer]), on a book by the page drawn (`page_ink`,
## `page_written`, [BookPagePart]) - so no frame draws ink. A book's sketch is laid as the nib sweeps it (`page_sketches`). A part
## beside it changes what it does by answering, through the format, `writing_action_point`, `writing_pen_during`,
## `writing_released_by`, `writing_pen_in_hand`, `writing_place_pen` and `writing_pen_xf` (each with the page's own where none
## does). Of the show it asks `opening_held_at` (when the page is first seen sharp) and `camera_lead` (how long a camera's framing
## looks ahead: the pen is picked up after it).
##
## The pen has no hand, and is the table's ([Pen]): it leans to the top right of the frame from its nib, swaying slowly, turning a
## little with where the nib is on the page, its top trailing the nib's travel; off the paper the nib drifts a few millimeters,
## never while it writes. It points at what is spoken of: the nib comes down close over the named thing, sweeping along under a
## wide one, and stays beside its right end so the body leans over clean paper. When it does each thing is its pen part's, and its
## nib's way between them too ([PenWay]); before a page turns it drifts off the pad's top right ([constant PARK]).
##
## Test: tests/world/letter_check.gd, tests/table/episode_desk_check.gd, tests/format/notebook_check.gd (on a book).

## What it writes on: the role whose make's pages it is ([PropMakes], a make with `sheet` parts).
const FIELDS := {
	"role": {"label": "Its pages", "type": "text", "default": "legal_pad",
		"blurb": "The role whose make the pen writes on, its pages the make's `sheet` parts (the desk's set stands it); none, a page alone."},
	"surface": {"label": "Written on", "type": "text", "default": "pad",
		"blurb": "What the pages are: `pad` a pad's (its `role`'s make, or a page alone), `book` the bound book's leaves, a spread at a time."},
}
## The surfaces a page is written on, by its `surface`.
const SURFACES := ["pad", "book"]

## A pad's canvas (an 8.5 x 11 sheet) and the sheet in the world, in meters: the surface's own, a book's otherwise
## ([member _pad]'s `canvas` and `size_m`).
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
## Where the pen waits off a pad while a page turns (px of the page: right of its edge, level with its top margin): its
## surface's ([method LegalPad.park]).
const PARK := Vector2(LegalPad.PW + 90.0, LegalPad.FIRST_RULE * 0.5)
## The page's margin line, from its left edge (px). Its colors, the paper's and the ink's are [member look]'s.
const MARGIN_X := 128.0
## A cross-out's width (px).
const STRIKE_W := 3.2
## The most canvases whose ink is kept drawn: the page being written, the one turning away, the next, and a book's spread.
const INK_KEPT := 6
## A canvas's pen place past all its writes: everything on it shown.
const ALL_WRITTEN := 1.0e6

var _subs = null
## The hand's seed: how the pen sways and drifts, and the pad's own.
var _seed := 1
## The look the page is drawn in ([method DeskLook.of]): its paper, rules, margin and ink, the pen's body and trim, where the
## pens lie.
var look: Dictionary = DeskLook.of(1)
var _look_ink := Color.BLACK       # ...its ink, as it was last taken ([method take_look])
var _actions: Array = []           # as the part that lays the page out laid them
var _records := {}                 # item id -> its typeset record (a part's box in `anchors`)
var _strokes := {}                 # item id -> Ink.schedule
var _first_pen := 0               # the pen picked up first: the page's own, or a letter's first ink
## Each canvas's ink ([method _plan_ink]), made as the page begins on its actions: its writes in the order they are written
## (`_ink_items`, each a picture's item), what drawing each takes (`_ink_draws`, [method InkPicture.drawn]), the pens' inks it
## names by slot (`_ink_names`) and a book's sketches (`_ink_sketches`); the pictures drawn (`_ink_laid`, [InkPicture.Laid]) and
## being drawn (`_ink_jobs`), and when each was last asked for.
var _ink_items := {}                # canvas -> PackedInt32Array
var _ink_draws := {}                # canvas -> Array
var _ink_names := {}                # canvas -> PackedStringArray
var _ink_sketches := {}             # canvas -> PackedInt32Array
var _ink_laid := {}                 # canvas -> InkPicture.Laid
var _ink_jobs := {}                 # canvas -> InkJob
var _ink_asked := {}                # canvas -> the frame it was last asked for
var _ink_frame := 0
var _ink_waits := false             # a render waits for what it draws (ShowFeed.render_waits), asked once
## Worked out once, not every frame: the pages at a moment of a plan ([method _pages]).
var _pages_now := NAN
var _pages_rev := -1
var _pages_got := Vector2i.ZERO
var _by_page := {}                  # a page -> its actions, in order ([method _page_actions]), for the actions in _by_page_of
var _turning: Array = []            # ...and the actions a page is turned for, in order
var _by_kind := {}                  # ...and each kind's ([method _of_kind])
var _leaf := PackedInt32Array()     # ...and each action's leaf on a book (`leaf`; -1 for none)
var _action_page := PackedInt32Array()   # ...and each action's page (`page`)
## ...and how a camera frames each: on what it points at (1 in [member _action_on_point]), or on [member _action_line] (1 in
## [member _action_on_line]: a drawing's middle, a line of writing's baseline).
var _action_on_point := PackedByteArray()
var _action_on_line := PackedByteArray()
var _action_line := PackedVector2Array()
var _by_page_of: Array = []
## The leaf's place and where the pen writes, as last asked ([method book_leaf_turn], [method book_writing_at]): made again only
## where they changed.
var _leaf_turn: BookKit.LeafTurn = null
var _writing: BookKit.WritingAt = null
var _now := 0.0
var _last_now := -1.0

var _vp: SubViewport               # the page being written: its paper under its ink
var _vp_turn: SubViewport          # the page turning away
var _ink: InkPicture.PageLayer         # the page being written's ink, as far as the pen has got
var _ink_turn: InkPicture.PageLayer    # ...and the turning page's, all of it
## The surface it writes on: a pad ([LegalPad]) or the bound book's leaves ([BookSurface]).
var _pad = null
var _lacquer: StandardMaterial3D   # the pen's body
var _trim: StandardMaterial3D      # ...and its metal
var _pen: Node3D
var _pen_part: FormatPart = null
var _asked := {}


## A pad's page under its ink: its paper, rules and margin in [member PagePart.look]'s colors, drawn as the look is taken.
class PadCanvas extends Node2D:
	var sheet: PagePart

	func _draw() -> void:
		if sheet == null:
			return
		var look: Dictionary = sheet.look
		draw_rect(Rect2(0, 0, PW, PH), look["paper"])
		var y := LegalPad.FIRST_RULE
		while y < PH - 20.0:
			draw_line(Vector2(0, y), Vector2(PW, y), look["rule"], 2.6, true)
			y += LegalPad.RULE
		draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, PH), look["margin"], 2.0)
		draw_line(Vector2(MARGIN_X + 6.0, 0), Vector2(MARGIN_X + 6.0, PH), look["margin"], 1.5)


## A canvas's ink being drawn on a worker ([method InkPicture.drawn]): the task, and what it hands back.
class InkJob:
	extends RefCounted
	var task := -1
	var scale := 1.0
	var image: Image = null


# --- mount -------------------------------------------------------------------------------

## The pages' viewports, and the pad and the pen standing in the format's world ([WorldPart]); on a book, its surface over the
## bound book's leaves, whose page targets are the page drawn's.
func mount(_st: SubViewport) -> void:
	_ink_waits = ShowFeed.render_waits()
	var on := String(setting("surface"))
	if not on in SURFACES:
		push_error("PagePart: no surface called '%s' (PagePart.SURFACES)" % on)
	if on == "book":
		_pad = BookSurface.new(format)
		_mount_pen()
		return
	# a page is rendered only when what it shows changes: its paper as the look is taken, its ink as the pen moves (a uniform
	# of its picture, [InkPicture.PageLayer]); the turning page once a turn ([method _show_pages])
	_vp = _page_viewport()
	_ink = _vp.get_child(1) as InkPicture.PageLayer
	_vp_turn = _page_viewport()
	_ink_turn = _vp_turn.get_child(1) as InkPicture.PageLayer
	_pad = LegalPad.new()
	format.world_root.add_child(_pad)
	_mount_pen()


## The pen standing in the format's world, its body and trim the look's ([method take_look]).
func _mount_pen() -> void:
	_lacquer = StandardMaterial3D.new()
	_lacquer.metallic = 0.3
	_lacquer.roughness = 0.28
	_trim = StandardMaterial3D.new()
	_trim.metallic = 0.9
	_trim.roughness = 0.3
	_pen = make_pen(_lacquer)
	format.world_root.add_child(_pen)


## A page's viewport: its paper ([PadCanvas]) under its ink ([InkPicture.PageLayer]).
func _page_viewport() -> SubViewport:
	var vp := SubViewport.new()
	vp.size = Vector2i(int(PW), int(PH))
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var c := PadCanvas.new()
	c.sheet = self
	vp.add_child(c)
	vp.add_child(InkPicture.PageLayer.new())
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


## Whether it writes on the bound book's leaves ([BookSurface]).
func on_book() -> bool:
	return _pad is BookSurface


## The set has stood ([SetPart]): the thing playing its `role` taken as the make its pages are on ([method LegalPad.take]), the
## role's own dressed in the look's colors; none, the page alone.
func stood(st: Dictionary) -> void:
	if _pad == null or on_book():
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
	if not on_book():
		_pad.seed = _seed
		_pad.build(look, _vp.get_texture(), _vp_turn.get_texture())
	var pen: Dictionary = look["pen"]
	_lacquer.albedo_color = pen["body"]
	_trim.albedo_color = pen["trim"]
	_look_ink = look.get("ink", Color.BLACK)
	for vp in [_vp, _vp_turn]:
		if vp != null:
			((vp as SubViewport).get_child(0) as PadCanvas).queue_redraw()
			(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## The page begun again on [member _actions]: handed to the pen's plan, nothing of it placed, each canvas's ink planned again
## and drawn again as it is asked for.
func begin() -> void:
	pen().plan_actions(_actions)
	_plan_ink()
	for l in [_ink, _ink_turn]:
		if l != null:
			(l as InkPicture.PageLayer).forget()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for c in _ink_jobs:
			Workers.release((_ink_jobs[c] as InkJob).task)


func begin_session() -> void:
	_seed = format.feed.session_seed()
	if on_book():
		# the pen's colors the session's ([method DeskLook.of]); the book is the surface's, never dressed here
		look = DeskLook.of(_seed)
		take_look()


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
	if not _frame_answers_taken:
		_take_frame_answers()
	if _lay_out_by != null:
		_lay_out_by.writing_lay_out()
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


## The parts answering the questions a frame asks ([method _answer] of each), asked once: null where the page's own stands.
func _take_frame_answers() -> void:
	_frame_answers_taken = true
	_lay_out_by = _answer("writing_lay_out")
	_place_pen_by = _answer("writing_place_pen")
	_pen_xf_by = _answer("writing_pen_xf")


var _frame_answers_taken := false
var _lay_out_by: Object = null
var _place_pen_by: Object = null
var _pen_xf_by: Object = null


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
	if _now == _pages_now and pen()._plan_rev == _pages_rev:
		return _pages_got
	_index()
	var starts: PackedFloat64Array = pen().plan_start
	var turns: PackedFloat64Array = pen().plan_turn_at
	var page := 0
	var turning := -1
	for i in _actions.size():
		var begin := minf(turns[i], starts[i])
		if begin > _now:
			break
		page = _action_page[i]
		var ta := turns[i]
		turning = page - 1 if ta < INF and _now < ta + PenPlan.TURN else -1
	_pages_now = _now
	_pages_rev = pen()._plan_rev
	_pages_got = Vector2i(page, turning)
	return _pages_got


func _show_pages() -> void:
	_ink_frame += 1
	if on_book():
		return                      # the leaves are the page drawn's, asked for their ink ([method page_ink])
	var p := _pages()
	if _ink.show_ink(_ink_picture(p.x, 1.0), canvas_written(p.x), _look_ink):
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# ...the next page drawn ahead, so it is there as the page turns
	_ink_picture(p.x + 1, 1.0)
	if p.y < 0:
		_pad.show_turned(p.x, -1.0)
		return
	if _ink_turn.show_ink(_ink_picture(p.y, 1.0), ALL_WRITTEN, _look_ink):
		_vp_turn.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ta := INF
	var turns: PackedFloat64Array = pen().plan_turn_at
	for i in _page_actions(p.x):
		if turns[i] < INF:
			ta = turns[i]
			break
	_pad.show_turned(p.y, clampf((_now - ta) / PenPlan.TURN, 0.0, 1.0))


## Canvas [param c]'s ink ([InkPicture.Laid]) drawn at [param scale] (a book's page target's pixels for each of the page's own):
## drawn on a worker the first time it is asked for, null until then - waited for where a render waits for what it draws. On a
## book, [param c] is a leaf (a book's page). The pages the page drawn asks for next are drawn as they are asked; the least
## lately asked are let go past [constant INK_KEPT].
func page_ink(c: int, scale := 1.0) -> InkPicture.Laid:
	return _ink_picture(c, scale)


## How far the pen has got on canvas [param c] at [member _now], in its writes ([method canvas_written]).
func page_written(c: int) -> float:
	return canvas_written(c)


## The sketches laid on book leaf [param c] by [member _now] ([method _sketch_of]): what the page drawn lays over its ink.
func page_sketches(c: int) -> Array:
	var out: Array = []
	for i in _ink_sketches.get(c, PackedInt32Array()) as PackedInt32Array:
		if float(pen()._plan[i]["start"]) <= _now:
			out.append(_sketch_of(i))
	return out


## How far the pen has got on canvas [param c] at [member _now], in its writes (each a picture's item, [InkPicture]): the writes
## finished, and [constant InkPicture.LAST] of the share written of the one it is on. One pen writes a canvas's writes in turn.
func canvas_written(c: int) -> float:
	var items := _ink_items.get(c, PackedInt32Array()) as PackedInt32Array
	var p = pen()
	for k in items.size():
		var u: float = p._written(items[k])
		if u < 1.0:
			return float(k) + InkPicture.LAST * maxf(u, 0.0)
	return float(items.size())


## The canvas action [param i] puts ink on: a pad's page, a book's leaf (`leaf`); a cross-out, its page where what it strikes is
## on it; -1 for none (a point, a tap, a cross-out of another page's line).
func _canvas_of(i: int) -> int:
	var a: Dictionary = _actions[i]
	var kind := String(a["kind"])
	if not kind in ["pad", "pad-text", "draw", "strike"]:
		return -1
	if kind == "strike":
		var of := int(a.get("of", -1))
		if of < 0 or of >= _actions.size() or int((_actions[of] as Dictionary)["page"]) != int(a["page"]):
			return -1
	return int(a.get("leaf", -1)) if on_book() else int(a["page"])


## Each canvas's ink planned from [member _actions] as the page begins on them: its writes in order, each its picture's item -
## a hand's schedule laid where the action is (`{item, ink, sched, origin, px}`), a cross-out's strokes (`{item, ink, path, r}`)
## - the pens' inks it names by slot, and a book's sketches apart; what was drawn for the actions before let go.
func _plan_ink() -> void:
	for c in _ink_jobs:
		Workers.release((_ink_jobs[c] as InkJob).task)
	_ink_jobs = {}
	_ink_laid = {}
	_ink_asked = {}
	var items := {}
	var draws := {}
	var names := {}
	var sketches := {}
	for i in _actions.size():
		var c := _canvas_of(i)
		if c < 0:
			continue
		var a: Dictionary = _actions[i]
		if a.has("sketch"):
			(sketches.get_or_add(c, []) as Array).append(i)
			continue
		var draw := {}
		if String(a["kind"]) == "strike":
			draw = {"path": _struck_path(a), "r": STRIKE_W * 0.5}
		else:
			var sched: Dictionary = _strokes.get(String(a["id"]), {})
			if (sched.get("strokes", []) as Array).is_empty():
				continue
			draw = {"sched": sched, "origin": a["at"], "px": float(a["k"]) * LegalPad.PX_PER_PT}
		var named: PackedStringArray = names.get_or_add(c, PackedStringArray([""]))
		var ink := named.find(String(a.get("ink", "")))
		if ink < 0:
			ink = named.size() if named.size() < InkPicture.INKS else 0
			if ink > 0:
				named.append(String(a.get("ink", "")))
				names[c] = named
		var list: Array = items.get_or_add(c, [])
		draw["item"] = list.size()
		draw["ink"] = ink
		list.append(i)
		(draws.get_or_add(c, []) as Array).append(draw)
	_ink_items = {}
	for c in items:
		_ink_items[c] = PackedInt32Array(items[c])
	_ink_sketches = {}
	for c in sketches:
		_ink_sketches[c] = PackedInt32Array(sketches[c])
	_ink_draws = draws
	_ink_names = names


## Canvas [param c]'s ink at [param scale] ([method page_ink]): the picture drawn, else its drawing begun on a worker (and waited
## for where a render waits); null until it lands.
func _ink_picture(c: int, scale: float) -> InkPicture.Laid:
	if c < 0 or not _ink_draws.has(c):
		return null
	_ink_asked[c] = _ink_frame
	var laid: InkPicture.Laid = _ink_laid.get(c)
	if laid != null and laid.scale == scale:
		return laid
	var job: InkJob = _ink_jobs.get(c)
	if job == null or job.scale != scale:
		if job != null:
			Workers.release(job.task)
		job = _ink_job(c, scale)
		_ink_jobs[c] = job
	if not _ink_waits and not WorkerThreadPool.is_task_completed(job.task):
		return laid
	WorkerThreadPool.wait_for_task_completion(job.task)
	_ink_jobs.erase(c)
	laid = InkPicture.Laid.new()
	laid.texture = ImageTexture.create_from_image(job.image)
	laid.names = _ink_names.get(c, PackedStringArray([""]))
	laid.count = (_ink_items.get(c, PackedInt32Array()) as PackedInt32Array).size()
	laid.scale = scale
	_ink_laid[c] = laid
	_let_go_ink()
	return laid


## Canvas [param c]'s ink drawn at [param scale] on a worker ([method InkPicture.drawn]): a pad's page at its canvas's size, a
## book's leaf at a page's, a right-hand leaf's ink moved off the spread's left half.
func _ink_job(c: int, scale: float) -> InkJob:
	var job := InkJob.new()
	job.scale = scale
	var px: Vector2 = _pad.canvas() if not on_book() else BookLayout.PAGE
	var size := Vector2i((px * scale).round())
	var offset := Vector2(-BookLayout.PAGE.x, 0.0) if on_book() and c % 2 == 1 else Vector2.ZERO
	var draws: Array = _ink_draws[c]
	job.task = WorkerThreadPool.add_task(func() -> void: job.image = InkPicture.drawn(size, draws, offset, scale), false,
		"a page's ink")
	return job


## The canvases drawn but not asked for lately let go, the least lately asked first, past [constant INK_KEPT].
func _let_go_ink() -> void:
	while _ink_laid.size() > INK_KEPT:
		var oldest := -1
		for c in _ink_laid:
			if oldest < 0 or int(_ink_asked.get(c, -1)) < int(_ink_asked.get(oldest, -1)):
				oldest = int(c)
		_ink_laid.erase(oldest)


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


## The actions indexed again where they were laid out again since ([method _index_actions]).
func _index() -> void:
	if _actions_changed():
		_index_actions()


## Whether the actions were laid out again since they were indexed.
func _actions_changed() -> bool:
	return not is_same(_by_page_of, _actions)


## Each page's actions, each kind's, the turns and each action's leaf, from the actions as they are laid out.
func _index_actions() -> void:
	_by_page = {}
	_turning = []
	_by_kind = {}
	_leaf.resize(_actions.size())
	_action_page.resize(_actions.size())
	_action_on_point.resize(_actions.size())
	_action_on_line.resize(_actions.size())
	_action_line.resize(_actions.size())
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		_action_page[i] = int(a["page"])
		_action_on_point[i] = 1 if String(a["kind"]) == "point" else 0
		_action_on_line[i] = 1 if String(a["kind"]) != "point" and a.has("at") else 0
		_action_line[i] = Vector2.ZERO
		if _action_on_line[i]:
			var up := float(a.get("h", 0.0)) * 0.5 if String(a["kind"]) == "draw" else 0.0
			_action_line[i] = Vector2((a["at"] as Vector2).x + float(a["w"]) * 0.5, (a["at"] as Vector2).y - up)
		(_by_page.get_or_add(int(a["page"]), []) as Array).append(i)
		(_by_kind.get_or_add(String(a["kind"]), []) as Array).append(i)
		_leaf[i] = int(a.get("leaf", -1))
		if bool(a.get("turn", false)):
			_turning.append(i)
	_by_page_of = _actions


## How long action [param i] takes the pen: its ink's, else what the script gave it ([PenPart] asks).
func page_length(i: int) -> float:
	var a: Dictionary = _actions[i]
	return float((_strokes.get(String(a["id"]), {}) as Dictionary).get("length", a.get("write", 0.0)))


## Sketch [param i] at [member _now]: a drawing laid on the page under the nib as it sweeps it, row by row - its picture's key
## (`sketch`), its `rect` in the spread's pixels, where the `nib` is, the `rows` it sweeps and whether it is `done`.
func _sketch_of(i: int) -> Dictionary:
	var a: Dictionary = _actions[i]
	var nib := _pen_during_own(a, i, float(pen()._plan[i]["start"]))
	return {"sketch": String(a["sketch"]), "rect": a["rect"], "nib": nib["p"], "done": pen()._written(i) >= 1.0,
		"rows": int(a.get("rows", 1))}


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
## pen lifted between them. The segment from one row's end to the next row's start is that travel, never ink ([method _plan_ink]).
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


## Where the pen waits off the page while one turns: its surface's ([method LegalPad.park], [constant PARK]).
func page_park() -> Vector2:
	return _pad.park() if _pad != null else PARK


## Where the nib waits with nothing to do: beside the page's head, its surface's.
func page_head() -> Vector2:
	return _pad.head() if _pad != null else LegalPad.head_of()


## When the page is first seen sharp, its name gone: as the format holds its opening (`opening_held_at`), else as its surface
## lies open ([method BookSurface.opened]).
func page_opening() -> float:
	var held := float(format.asked("opening_held_at", [], INF))
	return held if held < INF or not on_book() else float(_pad.opened())


## When the pen is over the page, the page seen until [param t]: a camera's lead to it (`camera_lead`), then the pick-up.
func page_in_hand_by(t: float) -> float:
	return t + float(format.asked("camera_lead", [], 0.0)) + PICK_UP


# --- on a book -----------------------------------------------------------------------------------------------------------
# What the bound book and the parts round it ask of a page written in its leaves: the leaf turned where the plan turns it, how
# long until the next turn, and where the pen writes.

## Where the bound book's leaf is now ([BoundBookPart], [BookKit.LeafTurn]): its `spread` lying open, or while the leaf turns
## from `spread` `to` the next, `k` of its way over (0 to 1, [constant BookKit.TURN_TIME] long from the plan's turn) - a pure
## function of the plan and the moment; null on a pad, or with nothing to write (the book's own turn stands).
func book_leaf_turn() -> BookKit.LeafTurn:
	if not on_book() or _actions.is_empty():
		return null
	var p := _pages()
	if p.y < 0:
		return _leaf_turn_of(p.x, -1, -1.0)
	var ta := INF
	for i in _page_actions(p.x):
		if float(pen()._plan[i]["turn_at"]) < INF:
			ta = float(pen()._plan[i]["turn_at"])
			break
	var k := (_now - ta) / BookKit.TURN_TIME
	if ta == INF or k >= 1.0:
		return _leaf_turn_of(p.x, -1, -1.0)
	return _leaf_turn_of(p.y, p.x, clampf(k, 0.0, 1.0))


## The leaf's place [method book_leaf_turn] says: the one made last where it says the same, else a new one.
func _leaf_turn_of(spread: int, to: int, k: float) -> BookKit.LeafTurn:
	if _leaf_turn == null or not _leaf_turn.says(spread, to, k):
		_leaf_turn = BookKit.LeafTurn.new(spread, to, k)
	return _leaf_turn


## How long until the next leaf turns (seconds; 0 or less while one turns, INF for none planned): what a clipped photo comes down
## for ([ClippedPhotosPart]).
func book_turn_due() -> float:
	if not on_book():
		return INF
	for i in _turn_actions():
		var ta := float(pen()._plan[i]["turn_at"])
		if ta == INF:
			return INF
		if _now < ta + BookKit.TURN_TIME:
			return ta - _now
	return INF


## Where the pen writes [param ahead] seconds from now, on the spread lying open ([BookKit.WritingAt]): the leaf and how far
## down it (px) of the line it writes or last wrote, a drawing's middle; null before anything is written there, and on a pad.
## The one made last where it says the same.
func book_writing_at(ahead: float) -> BookKit.WritingAt:
	if not on_book():
		return null
	var at := _now + ahead
	var page := _pages().x
	var leaf := -1
	var y := 0.0
	for i in _page_actions(page):
		var a: Dictionary = _actions[i]
		var start := float(pen()._plan[i]["start"])
		if start == INF or start > at:
			break
		if a.has("at") and _leaf[i] >= 0:
			var up := float(a.get("h", 0.0)) * 0.5 if String(a["kind"]) == "draw" else 0.0
			leaf = _leaf[i]
			y = (a["at"] as Vector2).y - up
	if leaf < 0:
		return null
	if _writing == null or _writing.page != leaf or _writing.y != y:
		_writing = BookKit.WritingAt.new(leaf, y)
	return _writing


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


## Where the pen rests after writing at [param p] ([method Pen.rest_near]), kept over the page (its surface's room).
func page_rest_near(p: Vector2) -> Vector2:
	var r := Pen.rest_near(p, LegalPad.PX_PER_PT)
	var room: Rect2 = _pad.rest_room() if _pad != null else LegalPad.rest_room_of()
	return Vector2(clampf(r.x, room.position.x, room.end.x), clampf(r.y, room.position.y, room.end.y))


static func _ease(u: float) -> float:
	return u * u * (3.0 - 2.0 * u)


## A point of the page (px) [param lift] meters above it: in the world on a pad; on a book, in its surface's frame in meters,
## which [method BookSurface.to_world] places ([method _place_pen_own]).
func _world(p: Vector2, lift: float) -> Vector3:
	return _pad.world(p, lift)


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
	var start: float = pen().plan_start[i]
	if start == INF:
		start = _first_guess()
		if start == INF:
			return Vector2(INF, INF)
	var to: float = start - pen()._reach(-1, i)
	return Vector2(to - PICK_UP, to)


## The pen picked up from where it lies ([method DeskLook.pen_rest]): its transform - lying on its widest until [method _pick_up]
## begins; then on its way into the hand ([method _lift]) to its own pose [param base], which it is as the pick-up ends; null
## from then on.
func _pick_up_pose(base: Transform3D) -> Variant:
	var w := _pick_up()
	if w.y < INF and _now >= w.y:
		return null
	var u := clampf((_now - w.x) / PICK_UP, 0.0, 1.0) if w.x < INF else 0.0
	return _lift(base, _first_pen, u)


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


## The pen set down where it lies ([method DeskLook.pen_rest]) once its writing is done: its transform as [method _pick_up_pose]
## gives it, the pick-up's way back ([method _lift]) from its own pose [param base] (the pen in hand, at its own place), lying
## there from then on; null before [method _set_down] begins.
func _set_down_pose(base: Transform3D) -> Variant:
	var w := _set_down()
	if w.x == INF or _now <= w.x:
		return null
	return _lift(base, _pen_in_hand(), 1.0 - clampf((_now - w.x) / PICK_UP, 0.0, 1.0))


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


## Pen [param k] lying at its place ([method DeskLook.pen_rest] by a pad, beside a book's leaves), on its widest: worked out
## once for the look and the pad where they stand.
func _lying(k: int) -> Transform3D:
	if on_book():
		return _pad.lying(k, PEN_R * 1.04)
	if not is_same(look, _lying_seen) or _pad.transform != _lying_pad:
		_lying_seen = look
		_lying_pad = _pad.transform
		_lying_xf = []
	while _lying_xf.size() <= k:
		_lying_xf.append(_lying_made(_lying_xf.size()))
	return _lying_xf[k]


var _lying_seen = null                    # the look the pens' lying poses were worked out for ...
var _lying_pad := Transform3D.IDENTITY    # ...and the pad's place
var _lying_xf: Array[Transform3D] = []    # ...each pen's, in order


## Pen [param k] lying at its place by the pad ([method _lying]).
func _lying_made(k: int) -> Transform3D:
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
	if not _frame_answers_taken:
		_take_frame_answers()
	if _place_pen_by != null:
		_place_pen_by.writing_place_pen()
	else:
		_place_pen_own()


func _place_pen_own() -> void:
	_pen.global_transform = _pad.to_world(_pen_xf()) if on_book() else _pen_xf()


## (asked of the part that answers `writing_pen_xf`, else the page's own, [method _pen_xf_own])
func _pen_xf() -> Transform3D:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _pen_xf_by.writing_pen_xf() if _pen_xf_by != null else _pen_xf_own()


## The pen's transform at [member _now]: in the hand ([method _held_xf]), or on its way from where it lies or back to it. A part
## that lays poses of its own over it answers for itself.
func _pen_xf_own() -> Transform3D:
	var base := _held_xf()
	var pose: Variant = _pick_up_pose(base)
	if pose == null:
		pose = _set_down_pose(base)
	return base if pose == null else pose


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
	var across := p.x / PW
	var motion := Vector3(moved.x / PW * PAD_W, 0.0, moved.y / PH * PAD_H)
	if on_book():
		var px: Vector2 = _pad.canvas()
		var m: Vector2 = _pad.size_m()
		across = p.x / px.x
		motion = Vector3(moved.x / px.x * m.x, 0.0, moved.y / px.y * m.y)
	var up := Pen.lean(Pen.UP, _now, _seed, across, motion, still)
	var nib := _world(p, lift) + Pen.drift(_now, _seed, lift, still)
	if still > 0.0:
		# ...a settled hand readjusting its hold now and then: the top turned, the nib barely moved
		var hold := Pen.readjust(_now, _seed)
		up = Pen.turned(up, hold.yaw * still, hold.tilt * still)
		nib += hold.nib * still
	return Pen.frame(nib, up)
