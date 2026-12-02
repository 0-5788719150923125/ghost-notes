extends HandLayer
class_name FurSurface

## FurSurface - the windscreen's layer ([constant HandLayer.SURFACES] `ball`): a soft round thing stroked and pressed, a verb's
## law laid over its fur ([method on]; [method cup], [method tap], the brush's sweep, [method brush]) round its own middle
## (`fur_c`) as big as it is measured (`fur_r`, `fur_len`), and, each frame in the work's, its fur pressed where the fingertips
## touch it ([method work_tick], [method press]). The laying is a worker's: pure on the act and the set's `geo`.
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
	out["touches"].append({"at": tat, "depth": depth, "push": sweeps(tat, on_, fl * 0.9)})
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
		out["touches"].append({"at": tat, "depth": depth, "push": sweeps(tat, on_, fl * 0.6)})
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
	out["touches"].append({"at": tat, "depth": depth, "push": push})
	return {"at": at(geo, d * r), "body": null}


## As the work's frame begins at show time [param t] ([param solver] false): each windscreen of the set pressed where the
## fingertips touch it then ([method HandsWork.hold_at]'s `touches`).
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null or by.set_of().is_empty():
		return
	var stood := by.set_of()
	var rigs: Dictionary = stood["rigs"]
	var geo: Dictionary = stood["geo"]
	var lis: Transform3D = geo["listener"]
	var things: Dictionary = hands_of(geo).get("things", {})
	for k in things:
		var row: Dictionary = things[k]
		if String(row.get("kind", "")) == "ball" and rigs.has(String(row.get("rig", ""))):
			press(rigs[String(row["rig"])], by.hold_at(t)["touches"], lis, geo.get("fur_c", lis.origin))


## Where on the windscreen a hand is (world): [param v] from its middle (the listener's frame, m) - the windscreen's own middle
## (`fur_c`), which may stand off the capsule the sound is heard at.
static func at(geo: Dictionary, v: Vector3) -> Vector3:
	var lis: Transform3D = geo["listener"]
	return (geo["fur_c"] as Vector3) + lis.basis * v if geo.get("fur_c") is Vector3 else lis * v


## The windscreen of rig [param rig] pressed where the fingertips touch it: [param touches] each hand on it (`{track, u, fade}`,
## or null), [param lis] the listener, [param middle] the windscreen's own middle ([method fingers]).
static func press(rig: PropRig, touches: Array, lis: Transform3D, middle: Vector3) -> void:
	rig.touch_all(fingers(touches, lis, middle))


## Each hand on the windscreen ([param hands]: per hand `{track, u, fade}` or null) as the fingertips that press it: three across
## the stroke, each with where it was a moment ago pressing less ([constant TRAIL]), so the fur is combed along the stroke and
## springs back behind it. [param lis] is the listener; [param middle] the windscreen's own middle, what the fingertips spread
## round.
static func fingers(hands: Array, lis: Transform3D, middle: Vector3) -> Array:
	var out: Array = []
	for h in hands:
		if h == null:
			continue
		var tc: Dictionary = (h as Dictionary)["track"]
		var u := float(h["u"])
		var fade := float(h["fade"])
		for tr in TRAIL:
			var uu := u - float(tr[0])
			if uu < 0.0:
				continue
			var p := Gesture.at3(tc["at"], uu)
			var dep := Gesture.at(tc["depth"], uu) * float(tr[1]) * fade
			if dep <= 0.0:
				continue
			var push := Gesture.at3(tc["push"], uu)
			var nrm := (p - middle).normalized()
			var across := push.cross(nrm)
			if across.length() < 1e-5:
				across = lis.basis.y.cross(nrm)
			across = across.normalized()
			for f in [-1.0, 0.0, 1.0]:
				out.append({"at": p + across * f * FINGER, "depth": dep * (1.0 if f == 0.0 else 0.85), "push": push})
	return out
