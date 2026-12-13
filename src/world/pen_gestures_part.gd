extends FormatPart
class_name PenGesturesPart

## PenGesturesPart - what a writing hand does with its pen besides writing and pointing ([StickPoses]): a tap, the pen turned over
## and its top brought down on the page or what it lies on a few times; a point at the lens, the pen lifted over the page and its
## nib turned to the camera; a pen changed for another, the one in hand put down at its place and the other picked up, a pen lying
## by the pad for each ink. A format with a pen and a page names `pen_gestures` beside `pen` and `page`.
##
## The page's actions are its own: a `tap` (`target` "pad" or "desk") and a `swap` (`from`, `pen`, `i`) among them, timed by the
## pen's plan. What else it is handed ([method take]): the points at the lens (`{after, span, linger}`: from its first word to as
## long after its last, the pen held up through a lingering rest) and the inks the pens are in (the first the page's own pen).
## It answers in the page's place ([PageState]: where an action begins or ends, where the nib is, the pen's place, how long it
## stays in hand, which pen is in hand and every pen placed), each the page's own where no gesture is under way; it asks the
## format where the camera aims (`camera_aim`), and sees its eye as the world's camera.
##
## Test: tests/legacy/bespoke/letter_check.gd.

const FIELDS := {
	"spots": {"label": "Tapped", "type": "map", "of": {"type": "map", "fields": {
		"across": {"label": "Across", "type": "fraction", "default": 1.0, "blurb": "Across the page, a share of its width..."},
		"past": {"label": "Past", "type": "number", "default": 0.0, "blurb": "...and so far on (px)."},
		"rules": {"label": "Under", "type": "number", "default": 1.0,
			"blurb": "Rules under the line last written, where the camera is."},
		"off": {"label": "Off the page", "type": "toggle", "default": false,
			"blurb": "On what the page lies on, not on the paper."}}},
		"default": {"pad": {"across": 0.8, "past": 0.0, "rules": 1.5, "off": false},
			"desk": {"across": 1.0, "past": 110.0, "rules": 0.5, "off": true}},
		"blurb": "Where the pen's top comes down, by what a tap says it is on."},
	"foot": {"label": "Foot", "type": "number", "default": 60.0, "blurb": "A tap is kept this far over the page's foot (px)."},
}

## Where the eye is taken to be from what it looks at, with no camera standing (meters).
const EYE := Vector3(0.0, 1.4, 0.25)

## The points at the lens, as handed ([method take]): each one's first spoken word and last, and how long it lingers (s).
var _lens_first := PackedInt32Array()
var _lens_last := PackedInt32Array()
var _lens_linger := PackedFloat64Array()
## The taps, each its action, its spot on the page (px) and how high its surface is over the pad's (m: the desk's, or none).
var _taps := PackedInt32Array()
var _tap_spot := PackedVector2Array()
var _tap_up := PackedFloat64Array()
var _inks := PackedStringArray([""])  # each pen's ink; pen 0 the page's own
var _more_pens: Array = []            # the pens past the page's own, lying by it ([method DressedTop.lying])
var _swaps := PackedInt32Array()      # the swap actions, in order, each the pen it puts down and the pen it picks up
var _swap_from := PackedInt32Array()
var _swap_pen := PackedInt32Array()


## The pen as a gesture holds it: where it is, and how far into the gesture it is (0 as it begins and ends, 1 between).
class Pose:
	extends RefCounted
	var xf := Transform3D.IDENTITY
	var f := 0.0

	func _init(at: Transform3D, k: float) -> void:
		xf = at
		f = k

## The page beside it ([PagePart], by its key): how it places its pen.
var pg: FormatPart:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg

var _pg: FormatPart = null
## What the page, the pen's plan and the spine share ([PageState], [PenState], [SpineState]), each taken once: the page's actions,
## the moment it is at and its pen; when each action is done; when a word is said.
var page_st: PageState
var pen_st: PenState
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]); and what it answers in the
## page's place.
func took_parts() -> void:
	page_st = PageState.of(format)
	pen_st = PenState.of(format)
	spine_st = SpineState.of(format)
	page_st.point_of = writing_action_point
	page_st.nib_during = writing_pen_during
	page_st.pen_xf = writing_pen_xf
	page_st.place_pen = writing_place_pen
	page_st.pen_in_hand = writing_pen_in_hand
	page_st.released_by = writing_released_by


## Where a tap on [param target] comes down under the writing at [param y] (px): the first of the `spots` where it names none.
func _spot_of(target: String, y: float) -> Vector2:
	var spots: Dictionary = setting("spots")
	var at: Dictionary = spots.get(target, spots.values()[0])
	var ruled := page_st.sheet
	return Vector2(ruled.px.x * float(at["across"]) + float(at["past"]),
		clampf(y + ruled.rule * float(at["rules"]), ruled.first, ruled.px.y - float(setting("foot"))))


## The gestures of the page's actions as they are laid out, with [param points_at_lens] (`{after, span, linger}`) and the pens'
## [param inks]: each tap placed by the line written last before it (on its page, [method _spot_of]), each swap found.
func take(points_at_lens: Array, inks: PackedStringArray) -> void:
	var ruled := page_st.sheet
	_lens_first = PackedInt32Array()
	_lens_last = PackedInt32Array()
	_lens_linger = PackedFloat64Array()
	for sp: Dictionary in points_at_lens:
		_lens_first.append(int(sp["after"]))
		_lens_last.append(int(sp["after"]) + int(sp["span"]) - 1)
		_lens_linger.append(float(sp.get("linger", 0.0)))
	_inks = inks
	_swaps = PackedInt32Array()
	_swap_from = PackedInt32Array()
	_swap_pen = PackedInt32Array()
	_taps = PackedInt32Array()
	_tap_spot = PackedVector2Array()
	_tap_up = PackedFloat64Array()
	var last_y := ruled.first
	var last_page := 0
	for i: int in page_st.actions.size():
		var act: Dictionary = page_st.actions[i]
		match String(act["kind"]):
			"pad-text", "draw":
				if act.has("at"):
					last_y = (act["at"] as Vector2).y + float(act.get("d", 0.0))
					last_page = int(act["page"])
			"tap":
				var target := String(act.get("target", "pad"))
				act["spot"] = _spot_of(target, last_y)
				act["page"] = last_page
				_taps.append(i)
				_tap_spot.append(act["spot"])
				_tap_up.append(ruled.under
					if bool(((setting("spots") as Dictionary).get(target, {}) as Dictionary).get("off", false)) else 0.0)
			"swap":
				_swaps.append(i)
				_swap_from.append(int(act["from"]))
				_swap_pen.append(int(act["pen"]))
	_lay_pens()


## How many pens lie by the pad: one for each ink.
func pens_lying() -> int:
	return _inks.size()


## The pens past the page's own: each built as the page builds its pen ([method PagePart.make_pen]), its body lacquered in its
## ink, and lying at its place till it is picked up.
func _lay_pens() -> void:
	for p: Variant in _more_pens:
		(p as Node3D).queue_free()
	_more_pens = []
	if page_st.pen == null:
		return
	for k in range(1, _inks.size()):
		var body := StandardMaterial3D.new()
		body.metallic = 0.3
		body.roughness = 0.28
		body.albedo_color = HandLayout.ink_color(_inks[k]).darkened(0.1)
		var pen: Node3D = pg.call(&"make_pen", body)
		page_st.pen.get_parent().add_child(pen)
		_more_pens.append(pen)


# --- what the page and the pen ask ----------------------------------------------------------------------------------
# Each answer is the page's own ([PageState]) where no gesture is under way; the page and the pen's plan ask these of this part,
# so one answer asks another here.

func writing_action_point(a: Dictionary, first: bool) -> Vector2:
	if String(a["kind"]) == "tap":
		return a.get("spot", Vector2.ZERO)
	if String(a["kind"]) == "swap":
		var i := int(a.get("i", -1))
		var acts := page_st.actions
		if first and i > 0:
			return writing_action_point(acts[i - 1], false)
		if not first and i >= 0 and i + 1 < acts.size():
			return writing_action_point(acts[i + 1], true)
	return page_st.action_point(a, first)


func writing_pen_during(a: Dictionary, i: int, start: float, plan: PenState) -> PenWay.Nib:
	if String(a["kind"]) == "tap":
		return PenWay.Nib.new(writing_action_point(a, true), Pen.REST_LIFT)
	if String(a["kind"]) == "swap":
		return PenWay.Nib.new(writing_action_point(a, page_st.now - start < PenPlan.SWAP_DOWN), Pen.REST_LIFT)
	return page_st.pen_during(a, i, start, plan)


## The pen, as the page places it (lying on the desk until it is picked up and once it is set down), and changed for another,
## turned over to tap, or lifted to point at the lens.
func writing_pen_xf() -> Transform3D:
	var base: Transform3D = pg.call(&"_pen_xf_own")
	var pose := _swap_pose(base)
	if pose == null:
		pose = _tap_pose(base)
	if pose == null:
		pose = _lens_pose(base)
	return base if pose == null else PageState.blend(base, pose.xf, pose.f)


## The pen stays in hand until a point at the lens past its last action has let go ([method lens_until]).
func writing_released_by(end: float) -> float:
	for k in _lens_first.size():
		end = maxf(end, lens_until(k) + page_st.stick.show_ease)
	return end


## Which pen is in hand at the page's moment: the first, then each swap's once it has put the last one down.
func writing_pen_in_hand() -> int:
	var hand := page_st.first_pen
	for k in _swaps.size():
		var i := _swaps[k]
		var start := pen_st.start[i] if i < pen_st.start.size() else INF
		if start == INF or page_st.now < start + PenPlan.SWAP_DOWN:
			break
		hand = _swap_pen[k]
	return hand


## Every pen placed: the one in hand as the page places it, with the gestures over it, and the rest lying where they were put
## down.
func writing_place_pen() -> void:
	var hand := writing_pen_in_hand()
	var held := writing_pen_xf()
	for k in _inks.size():
		var node: Node3D = page_st.pen if k == 0 else _more_pens[k - 1] if k - 1 < _more_pens.size() else null
		if node != null:
			node.global_transform = held if k == hand else pg.call(&"_lying", k)


func _exit_tree() -> void:
	for p: Variant in _more_pens:
		if is_instance_valid(p):
			(p as Node3D).queue_free()
	_more_pens = []


# --- the gestures ---------------------------------------------------------------------------------------

## While a pen is changed ([constant PenPlan.SWAP]): the pen in hand put down at its place over [constant PenPlan.SWAP_DOWN],
## then the other picked up and brought to the next stroke; null when no change is under way.
func _swap_pose(base: Transform3D) -> Pose:
	for k in _swaps.size():
		var i := _swaps[k]
		var start := pen_st.start[i] if i < pen_st.start.size() else INF
		if start == INF or page_st.now < start:
			break
		var t := page_st.now - start
		if t >= PenPlan.SWAP:
			continue
		if t < PenPlan.SWAP_DOWN:
			return Pose.new(pg.call(&"_lift", base, _swap_from[k], 1.0 - t / PenPlan.SWAP_DOWN), 1.0)
		return Pose.new(pg.call(&"_lift", base, _swap_pen[k], (t - PenPlan.SWAP_DOWN) / PenPlan.SWAP_UP), 1.0)
	return null


## While a tap lasts, the pen upside down over its spot ([method StickPoses.tapping]); null when no tap is under way.
func _tap_pose(_base: Transform3D) -> Pose:
	var now := page_st.now
	for k in _taps.size():
		var i := _taps[k]
		var s := pen_st.start[i]
		var e := pen_st.end[i]
		if s == INF or now < s or now > e:
			continue
		var spot := page_st.world(_tap_spot[k], 0.0) + Vector3.UP * _tap_up[k]
		return Pose.new(page_st.stick.tapping(spot, now - s, e - s), StickPoses.into(now, s, e, page_st.stick.flip))
	return null


## While a point at the lens lasts, the nib held up over where the camera aims and turned to it ([method StickPoses.shown]); null
## when none is.
func _lens_pose(_base: Transform3D) -> Pose:
	var now := page_st.now
	var ease := page_st.stick.show_ease
	for k in _lens_first.size():
		var t0 := spine_st.guess(_lens_first[k], false, now)
		var t1 := lens_until(k)
		if t0 == INF or t1 == INF or now < t0 - ease or now > t1 + ease:
			continue
		var aim := format.asked("camera_aim", [], Vector3.ZERO) as Vector3
		var cam := format.world_camera
		var eye := cam.global_position if cam != null and cam.is_inside_tree() else aim + EYE
		return Pose.new(page_st.stick.shown(aim, eye), StickPoses.into(now, t0 - ease, t1 + ease, ease))
	return null


## Is a point at the lens under way at [param now], or due within [param lead] (seconds)?
func lens_near(now: float, lead: float) -> bool:
	for k in _lens_first.size():
		var t0 := spine_st.guess(_lens_first[k], false, page_st.now)
		if t0 < INF and now > t0 - lead and now < lens_until(k) + page_st.stick.show_ease:
			return true
	return false


## When point [param k] at the lens lets go: [member StickPoses.show_hold] after its words - or, lingered on, as the voice's rest
## for it ends, the pen back by then.
func lens_until(k: int) -> float:
	return spine_st.guess(_lens_last[k], true, page_st.now) \
		+ maxf(page_st.stick.show_hold, _lens_linger[k] - page_st.stick.show_ease)
