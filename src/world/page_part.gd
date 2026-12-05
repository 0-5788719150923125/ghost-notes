extends FormatPart
class_name PagePart

## PagePart - a page a pen writes on by itself as the voice reads (next/formats_as_data.md, step 3): its ink laid as the pen's
## plan says ([PenPart]), the pen picked up from where it lies and set down again, and the pages turned, on the surface its
## `surface` names. On a `pad`, the pages of a prop in a role (its `role`, the desk's legal pad: [PropMakes], stood by the desk's
## set, [method DeskLook.generate]), the page drawn on its top page and turned over its head ([LegalPad], the surface over the
## make's pages). On a `book`, the leaves of the bound book ([BookSurface]): a page of the plan is a spread, its canvas the two
## leaves side by side, each leaf's ink drawn by the page drawn ([method PageState.ink_of], [BookPagePart]) and the leaf turned
## at the plan's turn ([method PageState.leaf_turn]). A format with a pen names `page` beside `pen`.
##
## The part that lays the page out (a lesson's, a letter's, an episode's) fills its [member state] ([PageState]): its `actions`
## (laid out on the page: `page`, `at`, `k`, `w`, `h`, `d`), `strokes` (an item's [method Ink.schedule]) and `records` (its
## typeset record, a part's box in `anchors`), its `look` (the paper's, rules', ink's and pen's colors and where the pens lie,
## [method DeskLook.of]) and `seed` (the hand's), then [method begin]s it and dresses it ([method take_look]). Each frame, before
## it reads the moment, it asks the format for the page to be laid out again where its document changed (`writing_lay_out`).
## The make its pages are on is the set's thing playing its `role` ([method pad], handed to the set by the desk; [method stood]
## takes it as the set stands). What it asks of where it writes - the canvas's size in pixels and meters, where the pen parks and
## waits, where a page point is in the world, where the pen lies - is its surface's ([member PageState.pad]).
##
## Its [member state] answers what the pen's plan asks of its page (where an action begins and ends, what a point points at, where
## the nib is, where it rests, parks and waits, how long an action takes); the part answers `page_opening`; and it shows the plan:
## the ink on the page at the plan's moment, the pen picked up and set down, the pages turned - a pure function of the voice's
## time, so a seek lands on the page as it was. The ink is the one way ink becomes visible ([InkPicture]): each canvas's (a pad's
## page, a book's leaf) drawn once on a worker from the actions laid on it, each its write ([method PageState.plan_ink]), and
## shown as far as the pen has got ([method PageState.written_of]) - on a pad by its page's viewport ([InkPicture.PageLayer]), on
## a book by the page drawn ([BookPagePart]) - so no frame draws ink. A book's sketch is laid as the nib sweeps it ([method
## PageState.sketches_of]). A part beside it changes what it does by answering, through the format, `writing_released_by`,
## `writing_pen_in_hand`, `writing_place_pen` and `writing_pen_xf` (each with the page's own where none does). Of the show it asks
## `opening_held_at` (when the page is first seen sharp).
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
## ([member PageState.pad]'s `canvas` and `size_m`).
const PW := LegalPad.PW
const PH := LegalPad.PH
const PAD_W := LegalPad.W
const PAD_H := LegalPad.H
## The pen's body, in meters: nib to top, as [method make_pen] builds it.
const PEN_LEN := 0.135
const PEN_R := 0.0048
## The pick-up ([method _pick_up_pose]): how long it takes, from lying on the desk to over the first stroke (seconds,
## [constant PageState.PICK_UP]); where the fingers hold it, up from the nib (m); the share of the way it is turned up into the
## hand over, and the share it is raised alone before it is carried; and how high its grip arcs over the pad (m) - its nib
## clears the pad's edge by about the height the pen waits at ([constant Pen.REST_LIFT]).
const PICK_UP := PageState.PICK_UP
const PICK_GRIP := 0.05
const PICK_TURN := 0.45
const PICK_CARRY := 0.25
const PICK_ARC := 0.05
## The set-down ([method _set_down_pose]): how long after the pen's last action it begins (seconds) - the nib settles
## beside where it stopped first, as after any line ([PenPart]); the way back is the pick-up's, [constant PICK_UP] long.
const SET_DOWN_AFTER := 1.0
## Where the pen waits off a pad while a page turns: its surface's ([method LegalPad.park], [constant PageState.PARK]).
const PARK := PageState.PARK
## The page's margin line, from its left edge (px). Its colors, the paper's and the ink's are [member PageState.look]'s.
const MARGIN_X := 128.0
## A canvas's pen place past all its writes: everything on it shown.
const ALL_WRITTEN := 1.0e6

var _subs: Object = null
## What the parts round it read and lay out ([PageState]): the actions and their ink, the hand's seed, the look, the pen and the
## surface it writes on (a pad, [LegalPad], or the bound book's leaves, [BookSurface]), the moment the reading is at, and each
## action's page and framing.
var state := PageState.new()
var _look_ink := Color.BLACK       # the look's ink, as it was last taken ([method take_look])
var _last_now := -1.0

var _vp: SubViewport               # the page being written: its paper under its ink
var _vp_turn: SubViewport          # the page turning away
var _ink: InkPicture.PageLayer         # the page being written's ink, as far as the pen has got
var _ink_turn: InkPicture.PageLayer    # ...and the turning page's, all of it
var _lacquer: StandardMaterial3D   # the pen's body
var _trim: StandardMaterial3D      # ...and its metal
var _pen_part: FormatPart = null
var _asked := {}


## A pad's page under its ink: its paper, rules and margin in [member PageState.look]'s colors, drawn as the look is taken.
class PadCanvas extends Node2D:
	var sheet: PagePart

	func _draw() -> void:
		if sheet == null:
			return
		var look: Dictionary = sheet.state.look
		draw_rect(Rect2(0, 0, PW, PH), look["paper"])
		var y := LegalPad.FIRST_RULE
		while y < PH - 20.0:
			draw_line(Vector2(0, y), Vector2(PW, y), look["rule"], 2.6, true)
			y += LegalPad.RULE
		draw_line(Vector2(MARGIN_X, 0), Vector2(MARGIN_X, PH), look["margin"], 2.0)
		draw_line(Vector2(MARGIN_X + 6.0, 0), Vector2(MARGIN_X + 6.0, PH), look["margin"], 1.5)


# --- mount -------------------------------------------------------------------------------

## The pages' viewports, and the pad and the pen standing in the format's world ([WorldPart]); on a book, its surface over the
## bound book's leaves, whose page targets are the page drawn's.
func mount(_st: SubViewport) -> void:
	state.ink_waits = ShowFeed.render_waits()
	var on := String(setting("surface"))
	if not on in SURFACES:
		push_error("PagePart: no surface called '%s' (PagePart.SURFACES)" % on)
	if on == "book":
		state.pad = BookSurface.new(format)
		_mount_pen()
		return
	# a page is rendered only when what it shows changes: its paper as the look is taken, its ink as the pen moves (a uniform
	# of its picture, [InkPicture.PageLayer]); the turning page once a turn ([method _show_pages])
	_vp = _page_viewport()
	_ink = _vp.get_child(1) as InkPicture.PageLayer
	_vp_turn = _page_viewport()
	_ink_turn = _vp_turn.get_child(1) as InkPicture.PageLayer
	state.pad = LegalPad.new()
	format.world_root.add_child(state.pad)
	_mount_pen()


## The pen standing in the format's world, its body and trim the look's ([method take_look]).
func _mount_pen() -> void:
	_lacquer = StandardMaterial3D.new()
	_lacquer.metallic = 0.3
	_lacquer.roughness = 0.28
	_trim = StandardMaterial3D.new()
	_trim.metallic = 0.9
	_trim.roughness = 0.3
	state.pen = make_pen(_lacquer)
	format.world_root.add_child(state.pen)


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
	var sp := format.part_by("set")
	var makes: Variant = sp.setting("makes") if sp != null else {}
	var choice: Variant = (makes as Dictionary).get(role, {}) if makes is Dictionary else {}
	return {"role": role, "choice": choice if PropMakes.valid_for(role, choice) else {}}


## Whether it writes on the bound book's leaves ([BookSurface]).
func on_book() -> bool:
	return state.on_book()


## The set has stood ([SetPart]): the thing playing its `role` taken as the make its pages are on ([method LegalPad.take]), the
## role's own dressed in the look's colors; none, the page alone.
func stood(st: Dictionary) -> void:
	if state.pad == null or on_book():
		return
	var role := String(setting("role"))
	var roles: Dictionary = st.get("roles", {})
	for k: Variant in roles:
		if String(roles[k]) == role and (st.get("rigs", {}) as Dictionary).get(k) is PropRig:
			var rig: PropRig = st["rigs"][k]
			state.pad.call(&"take", rig.node, rig.built.get("page", {}), (pad().get("choice", {}) as Dictionary).is_empty())
			return
	state.pad.call(&"take", null, {}, false)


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


## The pad and the pen dressed in [member PageState.look] and [member PageState.seed]: the pad's paper and binding, the pen's body
## and trim, and every page drawn again.
func take_look() -> void:
	if not on_book():
		state.pad.set(&"seed", state.seed)
		state.pad.call(&"build", state.look, _vp.get_texture(), _vp_turn.get_texture())
	var pen: Dictionary = state.look["pen"]
	_lacquer.albedo_color = pen["body"]
	_trim.albedo_color = pen["trim"]
	_look_ink = state.look.get("ink", Color.BLACK)
	for vp: Variant in [_vp, _vp_turn]:
		if vp != null:
			((vp as SubViewport).get_child(0) as PadCanvas).queue_redraw()
			(vp as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## The page begun again on [member PageState.actions]: handed to the pen's plan, nothing of it placed, each canvas's ink planned
## again and drawn again as it is asked for.
func begin() -> void:
	pen().call(&"plan_actions", state.actions)
	state.plan_ink()
	for l: Variant in [_ink, _ink_turn]:
		if l != null:
			(l as InkPicture.PageLayer).forget()


func begin_session() -> void:
	state.seed = format.feed.session_seed()
	if on_book():
		# the pen's colors the session's ([method DeskLook.of]); the book is the surface's, never dressed here
		state.look = DeskLook.of(state.seed)
		take_look()


func release() -> void:
	_subs = null


# --- the frame -------------------------------------------------------------------------------

## The words stay the overlay's to show: the pad shows what is written, not what is said.
func bind_captions(subs: Variant) -> bool:
	_subs = subs
	return false


## Its frame before its parts': the page laid out again where its document changed, where the reading is, what a jump back
## forgets.
func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	var t := maxf(format.feed.show_time(), 0.0)
	if not _frame_answers_taken:
		_take_frame_answers()
	if _lay_out_by != null:
		_lay_out_by.call(&"writing_lay_out")
	state.now = heard_now(_subs, t)
	if state.now < _last_now - 1.0:
		# back in time: what was shown is not the past any more
		pen().call(&"forget_past")
		spine_st.built_n = -1
	_last_now = state.now


## ...and after them: the words heard taken, the pages shown, the pen placed.
func after_advance(_delta: float) -> void:
	if _subs != null and is_instance_valid(_subs) and not state.actions.is_empty():
		pen().take_words(heard_words(_subs), false)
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
func pen() -> FormatPart:
	if _pen_part == null or not is_instance_valid(_pen_part):
		_pen_part = format.part_by("pen")
	return _pen_part


## ...its plan as it shares it ([PenState]), and the spine's words ([SpineState]), each taken once.
var pen_st: PenState
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	pen_st = PenState.of(format)
	spine_st = SpineState.of(format)


# --- the pages ---------------------------------------------------------------------------------

## The page being written at [member PageState.now], and the one turning away (-1 when none is) ([method PageState.pages]).
func _pages() -> Vector2i:
	return state.pages(pen_st)


func _show_pages() -> void:
	state.next_ink_frame()
	if on_book():
		return                      # the leaves are the page drawn's, asked for their ink ([method PageState.ink_of])
	var p := _pages()
	if _ink.show_ink(state.ink_of(p.x, 1.0), state.written_of(p.x, pen_st), _look_ink):
		_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	# ...the next page drawn ahead, so it is there as the page turns
	state.ink_of(p.x + 1, 1.0)
	if p.y < 0:
		state.pad.call(&"show_turned", p.x, -1.0)
		return
	if _ink_turn.show_ink(state.ink_of(p.y, 1.0), ALL_WRITTEN, _look_ink):
		_vp_turn.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ta := INF
	for i: int in state.page_actions(p.x):
		if pen_st.turn_at[i] < INF:
			ta = pen_st.turn_at[i]
			break
	state.pad.call(&"show_turned", p.y, clampf((state.now - ta) / PenPlan.TURN, 0.0, 1.0))


# --- what the pen's plan asks ---------------------------------------------------------------------------------
# What the pen's plan asks of the page it writes on is its state's to answer ([PageState]), but for when the page is seen.

## When the page is first seen sharp, its name gone: as the format holds its opening (`opening_held_at`), else as its surface
## lies open ([method BookSurface.opened]).
func page_opening() -> float:
	var held := float(format.asked("opening_held_at", [], INF))
	return held if held < INF or not on_book() else float(state.pad.call(&"opened"))


# --- the pen at rest -----------------------------------------------------------------------------
# The pen lies beside the pad's right edge ([method DeskLook.pen_rest]) until it is needed, is picked up as its first
# stroke comes ([method _pick_up_pose]), and is set down a beat after its last action ([method _set_down_pose]).

## When the pen is picked up: `(from, to)`, seconds ([method PageState.pick_up]); INF while it is not known, and for a page
## whose pen does nothing.
func _pick_up() -> Vector2:
	return state.pick_up(pen_st)


## The pen picked up from where it lies ([method DeskLook.pen_rest]): its transform - lying on its widest until [method _pick_up]
## begins; then on its way into the hand ([method _lift]) to its own pose [param base], which it is as the pick-up ends; null
## from then on.
func _pick_up_pose(base: Transform3D) -> Variant:
	var w := _pick_up()
	if w.y < INF and state.now >= w.y:
		return null
	var u := clampf((state.now - w.x) / PICK_UP, 0.0, 1.0) if w.x < INF else 0.0
	return _lift(base, state.first_pen, u)


## When the pen is set down: `(from, to)`, seconds - [constant SET_DOWN_AFTER] after its last action ends (and anything
## that keeps it in hand past that, [method _released_by]), and [constant PICK_UP] long. INF while that action is not placed
## yet, and for a page whose pen does nothing: it never left the desk.
func _set_down() -> Vector2:
	var i := pen_st.last
	if i < 0 or i >= pen_st.end.size():
		return Vector2(INF, INF)
	var end := pen_st.end[i]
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
	if w.x == INF or state.now <= w.x:
		return null
	return _lift(base, _pen_in_hand(), 1.0 - clampf((state.now - w.x) / PICK_UP, 0.0, 1.0))


## Pen [param k] on its way between its place and the hand: lying where it is at [param u] 0; held by its grip ([constant
## PICK_GRIP] up from the nib), raised and turned up into the hand over the first [constant PICK_TURN] of the way, carried
## over the pad from [constant PICK_CARRY] of it in an arc [constant PICK_ARC] high, and brought down to its own pose [param
## base], which it is at 1. A pen put down goes the same way back.
func _lift(base: Transform3D, k: int, u: float) -> Transform3D:
	var lying := _lying(k)
	if u <= 0.0:
		return lying
	var turned := Basis(lying.basis.get_rotation_quaternion().slerp(base.basis.get_rotation_quaternion(),
		Ease.smooth((u - 0.05) / PICK_TURN)))
	var grip := (lying.origin + lying.basis.y * PICK_GRIP).lerp(base.origin + base.basis.y * PICK_GRIP,
		Ease.smooth((u - PICK_CARRY) / (1.0 - PICK_CARRY)))
	grip.y += PICK_ARC * Ease.smooth(u / 0.4) * (1.0 - Ease.smooth((u - 0.55) / 0.45))
	return Transform3D(turned, grip - turned.y * PICK_GRIP)


## Pen [param k] lying at its place ([method DeskLook.pen_rest] by a pad, beside a book's leaves), on its widest: worked out
## once for the look and the pad where they stand.
func _lying(k: int) -> Transform3D:
	if on_book():
		return state.pad.call(&"lying", k, PEN_R * 1.04)
	if not is_same(state.look, _lying_seen) or (state.pad as Node3D).transform != _lying_pad:
		_lying_seen = state.look
		_lying_pad = (state.pad as Node3D).transform
		_lying_xf = []
	while _lying_xf.size() <= k:
		_lying_xf.append(_lying_made(_lying_xf.size()))
	return _lying_xf[k]


var _lying_seen: Variant = null                    # the look the pens' lying poses were worked out for ...
var _lying_pad := Transform3D.IDENTITY    # ...and the pad's place
var _lying_xf: Array[Transform3D] = []    # ...each pen's, in order


## Pen [param k] lying at its place by the pad ([method _lying]).
func _lying_made(k: int) -> Transform3D:
	var rest := DeskLook.pen_rest(state.look, LegalPad.DESK_Y, k)
	var lie := Vector3.UP * PEN_R * 1.04
	var nib: Vector3 = (state.pad as Node3D).transform * ((rest["nib"] as Vector3) + lie)
	return Pen.frame(nib, (state.pad as Node3D).transform * ((rest["top"] as Vector3) + lie) - nib)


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
	return state.first_pen


## (asked of the part that answers `writing_place_pen`, else the page's own, [method _place_pen_own])
func _place_pen() -> void:
	if not _frame_answers_taken:
		_take_frame_answers()
	if _place_pen_by != null:
		_place_pen_by.call(&"writing_place_pen")
	else:
		_place_pen_own()


func _place_pen_own() -> void:
	state.pen.global_transform = state.pad.call(&"to_world", _pen_xf()) if on_book() else _pen_xf()


## (asked of the part that answers `writing_pen_xf`, else the page's own, [method _pen_xf_own])
func _pen_xf() -> Transform3D:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _pen_xf_by.call(&"writing_pen_xf") if _pen_xf_by != null else _pen_xf_own()


## The pen's transform at [member PageState.now]: in the hand ([method _held_xf]), or on its way from where it lies or back to it.
## A part that lays poses of its own over it answers for itself.
func _pen_xf_own() -> Transform3D:
	var base := _held_xf()
	var pose: Variant = _pick_up_pose(base)
	if pose == null:
		pose = _set_down_pose(base)
	return base if pose == null else pose


## The pen in the hand at [member PageState.now]: its nib where [method PenPart.pen_at] says, its body leaning as the hand does
## ([method Pen.lean]) and drifting off the paper ([method Pen.drift]).
func _held_xf() -> Transform3D:
	var at := pen_st.way.at(state.now)
	var p: Vector2 = at["p"]
	var lift := float(at["lift"])
	var still := float(at.get("still", 0.0))
	var keep := state.now
	state.now = keep - Pen.MOTION_DT
	var before: Vector2 = pen_st.way.at(state.now)["p"]
	state.now = keep
	var moved := (p - before) / Pen.MOTION_DT
	var across := p.x / PW
	var motion := Vector3(moved.x / PW * PAD_W, 0.0, moved.y / PH * PAD_H)
	if on_book():
		var px: Vector2 = state.pad.call(&"canvas")
		var m: Vector2 = state.pad.call(&"size_m")
		across = p.x / px.x
		motion = Vector3(moved.x / px.x * m.x, 0.0, moved.y / px.y * m.y)
	var up := Pen.lean(Pen.UP, state.now, state.seed, across, motion, still)
	var nib := state.world(p, lift) + Pen.drift(state.now, state.seed, lift, still)
	if still > 0.0:
		# ...a settled hand readjusting its hold now and then: the top turned, the nib barely moved
		var hold := Pen.readjust(state.now, state.seed)
		up = Pen.turned(up, hold.yaw * still, hold.tilt * still)
		nib += hold.nib * still
	return Pen.frame(nib, up)
