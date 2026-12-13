extends FormatPart
class_name PenGesturesPart

## PenGesturesPart - what a writing hand does with its pen besides writing and pointing (next/formats_as_data.md, step 3): a tap,
## the pen turned over and its top brought down on the pad or the desk a few times; a point at the lens, the pen lifted over the
## page and its nib turned to the camera; a pen changed for another, the one in hand put down at its place and the other picked
## up, a pen lying by the pad for each ink. A format with a pen and a page names `pen_gestures` beside `pen` and `page`.
##
## The page's actions are its own: a `tap` (`target` "pad" or "desk") and a `swap` (`from`, `pen`, `i`) among them, timed by the
## pen's plan. What else it is handed ([method take]): the points at the lens (`{after, span, linger}`: from its first word to as
## long after its last, the pen held up through a lingering rest) and the inks the pens are in (the first the page's own pen).
## It answers in the page's place ([PageState]: where an action begins or ends, where the nib is, the pen's place, how long it
## stays in hand, which pen is in hand and every pen placed), each the page's own where no gesture is under way; it asks the
## format where the camera aims (`camera_aim`), and sees its eye as the world's camera.
##
## Test: tests/legacy/bespoke/letter_check.gd.

## The tap: where the top comes down - by the line last written, where the camera is (px of the page: on the paper a rule
## and a half under it, toward the right; or on the desk beside the pad, level with it), how long it takes to turn the pen
## over and back, how many taps, how high it lifts between them (m), and the pen's lean as it is held upside down (from
## the surface to the nib: up, right, toward the writer).
static func tap_spots() -> Dictionary:
	var on := Pad.page("legal")
	return {"pad": Vector2(on.px.x * 0.8, on.rule * 1.5), "desk": Vector2(on.px.x + 110.0, on.rule * 0.5)}
const TAP_FLIP := 0.55
const TAP_N := 3
const TAP_RISE := 0.016
const TAP_LEAN := Vector3(0.32, 0.86, 0.4)
## Pointing at the lens: the nib held this high (m) over where the camera looks, the pen turned this far off the lens's own
## line, how long it takes to get there and back, and how long it is held after the words. A camera looking all but straight
## down has the pen's body running down from the nib, so the pen is held 20 cm up and 22 degrees off the lens's line: aimed at
## the lens, its top 6 cm over the pad.
const LENS_RISE := 0.2
const LENS_OFF := 0.3
const LENS_EASE := 0.7
const LENS_HOLD := 1.0

## The points at the lens, as handed ([method take]): each one's first spoken word and last, and how long it lingers (s).
var _lens_first := PackedInt32Array()
var _lens_last := PackedInt32Array()
var _lens_linger := PackedFloat64Array()
## The taps, each its action, its spot on the page (px) and how high its surface is over the pad's (m: the desk's, or none).
var _taps := PackedInt32Array()
var _tap_spot := PackedVector2Array()
var _tap_up := PackedFloat64Array()
var _inks := PackedStringArray([""])  # each pen's ink; pen 0 the page's own
var _more_pens: Array = []            # the pens past the page's own, lying by it ([constant DeskLook.PEN_APART])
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


## The gestures of the page's actions as they are laid out, with [param points_at_lens] (`{after, span, linger}`) and the pens'
## [param inks]: each tap placed by the line written last before it (on its page, [method tap_spots]), each swap found.
func take(points_at_lens: Array, inks: PackedStringArray) -> void:
	var ruled := Pad.page("legal")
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
				var spot: Vector2 = tap_spots().get(target, tap_spots()["pad"])
				act["spot"] = Vector2(spot.x, clampf(last_y + spot.y, ruled.first, ruled.px.y - 60.0))
				act["page"] = last_page
				_taps.append(i)
				_tap_spot.append(act["spot"])
				_tap_up.append(ruled.under if target == "desk" else 0.0)
			"swap":
				_swaps.append(i)
				_swap_from.append(int(act["from"]))
				_swap_pen.append(int(act["pen"]))


## How many pens lie by the pad: one for each ink.
func pens() -> int:
	return _inks.size()


## The pens past the page's own: each built as the page builds its pen ([method PagePart.make_pen]), its body lacquered in its
## ink, and lying at its place till it is picked up.
func lay_pens() -> void:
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
		return a.get("spot", tap_spots()["pad"])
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
		end = maxf(end, lens_until(k) + LENS_EASE)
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


## While a tap lasts: the pen upside down over its spot, its top coming down on it [constant TAP_N] times; null when no tap is
## under way.
func _tap_pose(_base: Transform3D) -> Pose:
	var now := page_st.now
	for k in _taps.size():
		var i := _taps[k]
		var s := pen_st.start[i]
		var e := pen_st.end[i]
		if s == INF or now < s or now > e:
			continue
		var f := minf(clampf((now - s) / TAP_FLIP, 0.0, 1.0), clampf((e - now) / TAP_FLIP, 0.0, 1.0))
		var v := clampf((now - s - TAP_FLIP) / maxf(e - s - 2.0 * TAP_FLIP, 0.1), 0.0, 1.0) * float(TAP_N)
		var h := TAP_RISE * pow(sin(PI * fposmod(v, 1.0)), 0.6) if v > 0.0 and v < float(TAP_N) else TAP_RISE
		var spot := page_st.world(_tap_spot[k], 0.0) + Vector3.UP * _tap_up[k]
		var lean := TAP_LEAN.normalized()
		var top := spot + Vector3.UP * h
		return Pose.new(Pen.frame(top + lean * Pen.TOP, -lean), f * f * (3.0 - 2.0 * f))
	return null


## While a point at the lens lasts: the nib held up over where the camera aims and turned to the lens; null when none is.
func _lens_pose(_base: Transform3D) -> Pose:
	var now := page_st.now
	for k in _lens_first.size():
		var t0 := spine_st.guess(_lens_first[k], false, now)
		var t1 := lens_until(k)
		if t0 == INF or t1 == INF or now < t0 - LENS_EASE or now > t1 + LENS_EASE:
			continue
		var f := minf(clampf((now - (t0 - LENS_EASE)) / LENS_EASE, 0.0, 1.0),
			clampf((t1 + LENS_EASE - now) / LENS_EASE, 0.0, 1.0))
		var aim := format.asked("camera_aim", [], Vector3.ZERO) as Vector3
		var nib := aim + Vector3.UP * LENS_RISE
		var cam := format.world_camera
		var eye := cam.global_position if cam != null and cam.is_inside_tree() else aim + Vector3(0.0, 1.4, 0.25)
		var to_lens := (eye - nib).normalized()
		# the body behind the nib, away from the lens, turned a little off its line so it reads as a pen
		var up := (-to_lens + Vector3(LENS_OFF, LENS_OFF * 0.4, -LENS_OFF * 0.6)).normalized()
		return Pose.new(Pen.frame(nib, up), f * f * (3.0 - 2.0 * f))
	return null


## Is a point at the lens under way at [param now], or due within [param lead] (seconds)?
func lens_near(now: float, lead: float) -> bool:
	for k in _lens_first.size():
		var t0 := spine_st.guess(_lens_first[k], false, page_st.now)
		if t0 < INF and now > t0 - lead and now < lens_until(k) + LENS_EASE:
			return true
	return false


## When point [param k] at the lens lets go: [constant LENS_HOLD] after its words - or, lingered on, as the voice's rest for it
## ends, the pen back by then.
func lens_until(k: int) -> float:
	return spine_st.guess(_lens_last[k], true, page_st.now) + maxf(LENS_HOLD, _lens_linger[k] - LENS_EASE)
