extends HandLayer
class_name FurSurface

## FurSurface - the windscreen's layer ([constant HandLayer.SURFACES] `ball`): a soft round thing stroked and pressed, a verb's
## law laid over its fur ([method on]; [method cup], [method tap], the brush's sweep, [method brush]) round its own middle
## (`fur_c`) as big as it is measured (`fur_r`, `fur_len`), and, each frame in the work's, its fur pressed where the fingertips
## touch it ([method work_tick]). The laying is a worker's: pure on the act and the set's `geo`.
##
## Test: tests/studio/studio_script_check.gd.

## A hand's fingertips on the windscreen: how far apart (m), and where each was a moment ago - how long ago (s) and how much of
## its press is left there.
const FINGER := 0.016
const TRAIL := [[0.0, 1.0], [0.1, 0.55], [0.2, 0.3]]


## Fingertips rubbed or scratched over the fur.
static func on(act: Dictionary, verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var g := VerbLaws.strokes(seed, secs, VerbLaws.stroke_opts(act, verb))
	var tool := tool_of(act, String(VerbLaws.VERBS[verb]["tool"]))
	var lis: Transform3D = geo["listener"]
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var press: PackedFloat32Array = g["press"]
	var on_: PackedFloat32Array = g["on"]
	var n := u.size()
	var here := PackedVector3Array()
	var tat := PackedVector3Array()
	var depth := PackedFloat32Array()
	here.resize(n)
	tat.resize(n)
	depth.resize(n)
	for i in n:
		var d := VerbLaws.dir_at(act, i, n)
		var e: Array = VerbLaws.tangents(d)
		var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
		var dep := clampf(press[i] / 2.0, 0.0, 1.0) * fl * 0.85 * on_[i]
		here[i] = lis.affine_inverse() * at(geo, dir * (r + fl * 0.5 - dep))
		tat[i] = at(geo, dir * (r + fl * 0.5))
		depth[i] = dep
	var sp := Gesture.speeds3(here)
	(out["touches"] as Array).append({"at": tat, "depth": depth, "push": sweeps(tat, on_, fl * 0.9)})
	(out["sound"]["contacts"] as Array).append({"kind": "scratch" if verb == "scratch" else "rub",
		"on": String(row_of(geo, String(act.get("thing", ""))).get("material", "fur")), "by": tool,
		"lanes": lanes(here, sp, press)})


## Both hands closed round the windscreen, squeezing and turning.
static func cup(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	for hand in 2:
		var o := VerbLaws.stroke_opts(act, "cup")
		o["circles"] = true
		var g := VerbLaws.strokes(seed + 31 * hand, secs, o)
		var side := Vector3(-1.0 if hand == 0 else 1.0, 0.05, 0.15).normalized()
		var u: PackedFloat32Array = g["u"]
		var w: PackedFloat32Array = g["w"]
		var press: PackedFloat32Array = g["press"]
		var on_: PackedFloat32Array = g["on"]
		var n := u.size()
		var here := PackedVector3Array()
		var tat := PackedVector3Array()
		var depth := PackedFloat32Array()
		here.resize(n)
		tat.resize(n)
		depth.resize(n)
		var e: Array = VerbLaws.tangents(side)
		for i in n:
			# a squeeze that comes and goes on the hand's own rhythm
			var dir := (side * r + (e[1] as Vector3) * u[i] + (e[0] as Vector3) * w[i]).normalized()
			var dep := clampf(press[i] / 3.0, 0.0, 1.0) * fl * 0.95 * on_[i]
			here[i] = lis.affine_inverse() * at(geo, dir * (r + fl * 0.5 - dep))
			tat[i] = at(geo, dir * (r + fl * 0.5))
			depth[i] = dep
		(out["touches"] as Array).append({"at": tat, "depth": depth, "push": sweeps(tat, on_, fl * 0.6)})
		(out["sound"]["contacts"] as Array).append({"kind": "cup",
			"on": String(row_of(geo, String(act.get("thing", ""))).get("material", "fur")), "by": "skin",
			"lanes": lanes(here, Gesture.speeds3(here), press)})


## The powder brush swept over the fur ([method BrushTool.sweep]).
static func brush(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	BrushTool.sweep(act, verb, thing, secs, geo, out)


## Tapped in rolls ([method HandLayer.taps_on]): a soft thump on the fur.
static func tap(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	taps_on(act, thing, secs, geo, out, FurSurface)


## Where a roll of taps [param tp] lands on the fur, `{at, body}`: on the act's side, the fur pressed under each tap as the
## fingertip lands and lifted between ([param out]'s `touches`).
static func tap_spot(act: Dictionary, _thing: String, geo: Dictionary, out: Dictionary, tp: Dictionary, _work: float,
	_seed: int) -> Dictionary:
	var lift: PackedFloat32Array = tp["lift"]
	var d := VerbLaws.side_at(String(act.get("side", "back")), 0.0)
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	var n := lift.size()
	var tat := PackedVector3Array()
	var depth := PackedFloat32Array()
	var push := PackedVector3Array()
	tat.resize(n)
	depth.resize(n)
	push.resize(n)
	var e: Array = VerbLaws.tangents(d)
	for i in n:
		var dir := (d * r + (e[0] as Vector3) * (tp["u"] as PackedFloat32Array)[i] + (e[1] as Vector3)
			* (tp["w"] as PackedFloat32Array)[i]).normalized()
		tat[i] = at(geo, dir * (r + fl * 0.5))
		depth[i] = fl * 0.7 * (1.0 - clampf(lift[i] / 0.006, 0.0, 1.0))
	(out["touches"] as Array).append({"at": tat, "depth": depth, "push": push})
	return {"at": at(geo, d * r), "body": null}


## As the work's frame begins at show time [param t] ([param solver] false): each windscreen of the set pressed where the
## fingertips touch it then ([method HandsWork.hold_at]'s `touches`).
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null or by.set_of().is_empty():
		return
	var view := by.set_view()
	if not is_same(view, _view_seen):
		_take_view(view)
	if _balls.is_empty():
		return
	by.hold_at(t)
	var n := _fingers_of(by)
	for rig: Variant in _balls:
		(rig as PropRig).press_fur(_tv, _pv, n)


## The set as the windscreens are pressed on it ([method _take_view]): each windscreen's rig, the listener and the windscreen's
## own middle; each hand's track as last taken (its places, depths and sweeps); the fingertips as last laid out.
var _view_seen: HandsWork.SetView = null
var _balls: Array = []
var _lis := Transform3D()
var _middle := Vector3.ZERO
var _tracks_seen: Array = [null, null]
var _track_at: Array = [null, null]
var _track_depth: Array = [null, null]
var _track_push: Array = [null, null]
var _tv := PackedVector4Array()
var _pv := PackedVector3Array()


func _take_view(view: HandsWork.SetView) -> void:
	_view_seen = view
	_balls = []
	var lis: Transform3D = view.geo["listener"]
	_lis = lis
	_middle = view.geo.get("fur_c", lis.origin)
	for k: Variant in view.things:
		var row: Dictionary = view.things[k]
		if String(row.get("kind", "")) == "ball" and view.rigs.has(String(row.get("rig", ""))):
			_balls.append(view.rigs[String(row["rig"])])


## Hand [param slot]'s track ([param tc]: `{at, depth, push}`) taken.
func _take_track(slot: int, tc: Dictionary) -> void:
	_tracks_seen[slot] = tc
	_track_at[slot] = tc["at"]
	_track_depth[slot] = tc["depth"]
	_track_push[slot] = tc["push"]


## Each hand on the windscreen as [param by] last held it ([member HandsWork.touch_track]) as the fingertips that press it: three
## across the stroke, each with where it was a moment ago pressing less ([constant TRAIL]), so the fur is combed along the stroke
## and springs back behind it, spread round the windscreen's own middle. Laid out in [member _tv] (each one's place and depth) and
## [member _pv] (its sweep), padded to [constant Props.TOUCH_MOST]: how many press.
func _fingers_of(by: HandsWork) -> int:
	_tv.clear()
	_pv.clear()
	for slot in 2:
		var tc: Variant = by.touch_track[slot]
		if tc == null:
			continue
		if not is_same(tc, _tracks_seen[slot]):
			_take_track(slot, tc)
		var u := by.touch_u[slot]
		var fade := by.touch_fade[slot]
		for tr: Variant in TRAIL:
			var uu := u - float(tr[0])
			if uu < 0.0:
				continue
			var p := Gesture.at3(_track_at[slot], uu)
			var dep := Gesture.at(_track_depth[slot], uu) * float(tr[1]) * fade
			if dep <= 0.0:
				continue
			var push := Gesture.at3(_track_push[slot], uu)
			var nrm := (p - _middle).normalized()
			var across := push.cross(nrm)
			if across.length() < 1e-5:
				across = _lis.basis.y.cross(nrm)
			across = across.normalized()
			for f: Variant in [-1.0, 0.0, 1.0]:
				if _tv.size() >= Props.TOUCH_MOST:
					break
				var at: Vector3 = p + across * f * FINGER
				_tv.append(Vector4(at.x, at.y, at.z, dep * (1.0 if f == 0.0 else 0.85)))
				_pv.append(push)
	var n := _tv.size()
	_tv.resize(Props.TOUCH_MOST)
	_pv.resize(Props.TOUCH_MOST)
	return n


## Where on the windscreen a hand is (world): [param v] from its middle (the listener's frame, m) - the windscreen's own middle
## (`fur_c`), which may stand off the capsule the sound is heard at.
static func at(geo: Dictionary, v: Vector3) -> Vector3:
	var lis: Transform3D = geo["listener"]
	return (geo["fur_c"] as Vector3) + lis.basis * v if geo.get("fur_c") is Vector3 else lis * v

