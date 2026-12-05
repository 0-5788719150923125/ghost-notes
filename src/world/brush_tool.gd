extends HandLayer
class_name BrushTool

## BrushTool - the powder brush's layer, a tool a hand brings ([HandsPart]'s `tools`): brought from where it rests, swept over
## what it works - the windscreen or a body ([method sweep], laid by [method FurSurface.brush] and [method BodySurface.brush]) -
## and taken back, its hard parts kept outside the windscreen's fur and, carried to anything else, all of it carried round the
## windscreen ([method round_the_windscreen], [KeepOut]); each frame in the work's its hairs bent as it is dragged and pressed
## ([method work_tick], [method bend], [Bristles]). The laying is a worker's: pure on the act and the set's `geo`.
##
## Test: tests/studio/studio_script_check.gd.

## How far the brush drifts as it is carried (m).
const DRIFT := 0.0018
## What keeps the brush round the windscreen ([KeepOut]): how far its hard parts stay outside the fur's reach (m), worked out how
## many times a second, over how long either side (s) and how fast (m/s).
const CLEAR := 0.004
const RATE := 60.0
const WINDOW := 0.4
const SPEED := 0.4

var _tufts: Array[TuftView] = []        # the brush's tufts of hairs ([method _tufts_of]), and the make they are of
var _tufts_for: PropRig = null
var _target: BendTarget = null          # what the hairs bend toward as the act holding the brush has it ([method _bend_for])
var _target_at := Callable()


## The brush brought from where it rests, swept over [param thing] (the windscreen, the lens, the camera's body or the
## microphone's), and taken back.
static func sweep(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - HandsWork.COME - (0.0 if bool(act["_open"]) else HandsWork.GO), WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, VerbLaws.stroke_opts(act, "brush"))
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var press: PackedFloat32Array = g["press"]
	var on: PackedFloat32Array = g["on"]
	var n := u.size()
	var tips := PackedVector3Array()         # where the bristles touch (world)
	var outs := PackedVector3Array()         # which way the handle leaves the surface (world)
	var here := PackedVector3Array()         # the contact, the listener's
	var tat := PackedVector3Array()
	var depth := PackedFloat32Array()
	tips.resize(n)
	outs.resize(n)
	here.resize(n)
	tat.resize(n)
	depth.resize(n)
	var r := float(geo["fur_r"])
	var fl := float(geo["fur_len"])
	var surface := String(row_of(geo, thing).get("material", "fur"))
	var nrms := PackedVector3Array()         # which way is out of what the bristles touch (world)
	nrms.resize(n)
	# (on the lens the strokes keep to its glass, which is smaller than a stroke elsewhere)
	var fit := float(row_of(geo, thing).get("fit", 1.0))
	var held := tool_role(geo, "brush")
	for i in n:
		var p: Vector3
		var away: Vector3
		if kind_of(geo, thing) == "ball":
			var d := VerbLaws.dir_at(act, i + (int(HandsWork.COME * Gesture.RATE) if bool(act["_open"]) else 0), n)
			var e: Array = VerbLaws.tangents(d)
			var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
			var dep := clampf(press[i] / 1.2, 0.0, 1.0) * fl * 0.75 * on[i]
			p = FurSurface.at(geo, dir * (r + fl * 0.5 - dep))
			# the hand holds the handle steady, out from the side worked, whatever the tip does
			away = lis.basis * (d + Vector3(0.0, 0.45, 0.0)).normalized()
			tat[i] = FurSurface.at(geo, dir * (r + fl * 0.5))
			depth[i] = dep
			nrms[i] = lis.basis * dir
		else:
			var spot: Dictionary = BodySurface.spot_of(thing, geo)
			var nrm: Vector3 = spot["normal"]
			var a1: Vector3 = spot["along"]
			var a2 := nrm.cross(a1).normalized()
			var lift := (1.0 - on[i]) * 0.02
			p = (spot["at"] as Vector3) + (a1 * u[i] + a2 * w[i]) * fit + nrm * (lift - 0.002 * on[i])
			# (on the lens it comes at the glass nearly face-on from the side of the hand holding it, so its bristles cover the
			# glass - what the lens itself sees, and its screen - and the handle never hides them from the eye)
			var side := (-1.0 if String(act.get("hand", "right")) == "left" else 1.0) \
				* float(row_of(geo, thing).get("brush_aside", 0.0))
			away = (nrm + lis.basis.x * side + Vector3(0.0, float(row_of(geo, thing).get("brush_up", 0.5)), 0.0)) \
				.normalized()
			nrms[i] = nrm
			surface = String(row_of(geo, thing)["material"])
		tips[i] = p
		outs[i] = away
	# the handle trails the stroke a little: leaning back from where the tip is going, eased (a hand's lag)
	var vel := eased(sweeps(tips, on, 1.0), 0.12)
	var lead := int(HandsWork.COME * Gesture.RATE)
	var rest: Transform3D = (geo["rests"] as Dictionary)[held]
	# (its tip where its make says, in its own space: the bristles land where the stroke is, whichever way the make was drawn)
	var tip_v: Vector3 = geo.get("brush_tip_v", Vector3(0.0, float(geo["brush_tip"]), 0.0))
	var poses: Array = []
	for i in n:
		var axis := ((outs[i] as Vector3) - (vel[i] as Vector3) * 0.18).normalized()
		var y := -axis
		poses.append(basis_y(y, lis.basis.y).orthonormalized())
	var first := Transform3D(poses[0], tips[0] - (poses[0] as Basis) * tip_v + (outs[0] as Vector3) * 0.03)
	var last := Transform3D(poses[n - 1], tips[n - 1] - (poses[n - 1] as Basis) * tip_v + (outs[n - 1] as Vector3) * 0.03)
	var track := carry(seed, rest, first, HandsWork.COME, Vector3(0.0, 0.05, 0.0))
	# how hard the bristles are pressed and which way is out of what they touch, a sample each beside the track (none in the air)
	var bpress := PackedFloat32Array()
	var bnorm := PackedVector3Array()
	bpress.resize(track.size())
	bnorm.resize(track.size())
	for i in n:
		var b: Basis = poses[i]
		track.append(Transform3D(b, tips[i] - b * tip_v))
		bpress.append(clampf(press[i] / 1.2, 0.0, 1.0) * on[i])
		bnorm.append(nrms[i])
	if not bool(act["_open"]):
		track.append_array(carry(seed + 1, last, rest, secs - HandsWork.COME - work, Vector3(0.0, 0.04, 0.0), false))
	# its hard parts kept outside the windscreen's fur all the while, and, carried to anything else, all of it kept round the
	# windscreen
	track = round_the_windscreen(track, geo, tip_v, in_ball(geo, thing))
	# what is heard is where the tip is drawn: on the windscreen pressed as deep as the brush now reaches
	for i in n:
		var p: Vector3 = (track[lead + i] as Transform3D) * tip_v
		if kind_of(geo, thing) == "ball":
			var lifted := (p - tips[i]).dot((tips[i] - (geo["fur_c"] as Vector3)).normalized()) if geo.get("fur_c") is Vector3 \
				else 0.0
			depth[i] = maxf(depth[i] - maxf(lifted, 0.0), 0.0)
		here[i] = lis.affine_inverse() * p
	var sp := Gesture.speeds3(here)
	out["tracks"][held] = Work.sampled(track)
	out["press"] = {held: bpress}
	out["normals"] = {held: bnorm}
	if kind_of(geo, thing) == "ball":
		(out["touches"] as Array).append({"at": shift(tat, lead), "depth": shift_f(depth, lead),
			"push": sweeps(shift(tat, lead), shift_f(on, lead), fl * 0.8)})
	var c := {"kind": "brush", "on": surface, "by": "bristle",
		"lanes": lanes(shift(here, lead), shift_f(sp, lead), shift_f(press, lead))}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


## A brush's track [param xfs] ([constant Gesture.RATE] a second) kept round the windscreen ([KeepOut]): its hard parts
## (`brush_hard`, [method HandsPart.hard_parts]) outside its fur's reach all the while and - where [param hard_only] is false, the
## brush carried to something else - all of it, its tip [param tip_v] too, so it goes round the windscreen and never through it,
## pushed across the way it is going. Pushed out from the windscreen's middle, eased; [param xfs] as it is where nothing comes
## near.
static func round_the_windscreen(xfs: Array, geo: Dictionary, tip_v: Vector3, hard_only: bool) -> Array:
	if not (geo.get("fur_c") is Vector3) or xfs.size() < 2:
		return xfs
	var c: Vector3 = geo["fur_c"]
	var big := float(geo.get("fur_out", float(geo["fur_r"]) + float(geo["fur_len"]) * FurStrands.REACH)) + CLEAR
	var hard: Array = geo.get("brush_hard", [])
	var axis := tip_v.normalized() if tip_v.length() > 1e-6 else Vector3.UP
	var thick := 0.008
	var back := 0.0
	for h: Variant in hard:
		thick = maxf(thick, float((h as Array)[2]))
		back = minf(back, ((h as Array)[0] as Vector3).dot(axis))
	var n := int(float(xfs.size() - 1) / Gesture.RATE * RATE) + 1
	var pose := func(i: int) -> Transform3D: return xfs[clampi(int(round(float(i) / RATE * Gesture.RATE)), 0, xfs.size() - 1)]
	var need_at := func(i: int, p: Vector3) -> Vector3:
		var xf: Transform3D = (pose.call(i) as Transform3D).translated(p)
		var need := Vector3.ZERO
		for h: Variant in hard:
			var v := KeepOut.segment_ball(xf * ((h as Array)[0] as Vector3), xf * ((h as Array)[1] as Vector3),
				float((h as Array)[2]), c, big)
			if v.length() > need.length():
				need = v
		if hard_only:
			return need
		var whole := KeepOut.segment_ball(xf * (axis * back), xf * tip_v, thick, c, big)
		if whole.length() > need.length():
			need = whole
		# (across the way it is going: round the windscreen, never held back on its way)
		var ahead: Vector3 = (pose.call(mini(i + 1, n - 1)) as Transform3D).origin \
			- (pose.call(maxi(i - 1, 0)) as Transform3D).origin
		if need.length() > 0.0 and ahead.length() > 1e-5:
			var across := need - ahead.normalized() * need.dot(ahead.normalized())
			var gain := across.normalized().dot(need.normalized()) if across.length() > 1e-6 else 0.0
			if gain > 0.3:
				need = across.normalized() * (need.length() / gain)
		return need
	var push := KeepOut.track(n, RATE, need_at, WINDOW, SPEED)
	if not KeepOut.moves(push):
		return xfs
	for j in xfs.size():
		xfs[j] = (xfs[j] as Transform3D).translated(KeepOut.at(push, RATE, float(j) / Gesture.RATE))
	return xfs


## As the work's frame begins at show time [param t] ([param solver] false): the brush's hairs bent by the act holding it then
## ([method HandsWork.brushing_at], [method bend]).
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null or by.set_of().is_empty():
		return
	var set := by.set_view()
	if not set.rigs.has(set.tool):
		return
	var i := by.brushing_at(t)
	bend(set.rigs[set.tool], t, by.act_made(i), by.act_t0(i), by.act_t1(i), set.geo)


## The brush [param rig]'s hairs at show time [param t] ([Bristles], as a brush laying paint bends them): trailing as it is
## dragged across what it sweeps and bent over as it is pressed leaning, a moment behind as a stiff spring follows; straight in
## the air. [param m] the motion of the act holding it now (null none), placed at [param t0] - [param end], on set [param geo].
func bend(rig: PropRig, t: float, m: Variant, t0: float, end: float, geo: Dictionary) -> void:
	var tufts := _tufts_of(rig)
	if tufts.is_empty():
		return
	var bent := [Vector3.ZERO, 0.0]
	if m != null:
		if _bend_changed(m, geo):
			_bend_for(m, geo)
		_target.t0 = t0
		_target.end = end
		bent = Bristles.response(_target_at, t)
	for tf in tufts:
		if not is_instance_valid(tf.mesh):
			_tufts_for = null
			return
		var mi := tf.mesh
		var mat := tf.mat
		mat.set_shader_parameter("bristle_bend", mi.global_basis.inverse() * (bent[0] as Vector3) if mi.is_inside_tree()
			else Vector3.ZERO)
		mat.set_shader_parameter("bristle_splay", float(bent[1]))
		mat.set_shader_parameter("bristle_lay", Vector2.ZERO)


## Whether what the hairs bend by is other than it was: another motion, set or tufts.
func _bend_changed(m: Dictionary, geo: Dictionary) -> bool:
	return _target == null or not is_same(m, _target.m) or not is_same(geo, _target.geo) or not is_same(_tufts, _target.tufts)


## What the hairs bend by as motion [param m] on set [param geo] has the brush ([BendTarget]), with the first tuft's hairs.
func _bend_for(m: Dictionary, geo: Dictionary) -> void:
	_target = BendTarget.new()
	_target.m = m
	_target.geo = geo
	_target.tufts = _tufts
	var track: Dictionary = (m["tracks"] as Dictionary)["brush"]
	_target.pos = track["pos"]
	_target.rot = track["rot"]
	_target.rate = float(track.get("rate", Gesture.RATE))
	_target.press = (m.get("press", {}) as Dictionary).get("brush", PackedFloat32Array())
	_target.normals = (m.get("normals", {}) as Dictionary).get("brush", PackedVector3Array())
	_target.secs = float(m["secs"])
	_target.tip_v = geo.get("brush_tip_v", Vector3(0.0, float(geo["brush_tip"]), 0.0))
	var first: TuftView = _tufts[0]
	_target.axis = first.axis
	_target.len = first.len
	_target.bends = first.bends
	_target_at = _target.at


## [param rig]'s tufts of hairs (a brush's: [Bristles]) - its hairs' way out from their root in the rig's own space, and how long
## they are (m); gathered once a make.
func _tufts_of(rig: PropRig) -> Array[TuftView]:
	if not _rig_changed(rig):
		return _tufts
	_tufts_for = rig
	_tufts = []
	if not rig.node.is_inside_tree():
		_tufts_for = null
		return _tufts
	var inv := rig.node.global_transform.affine_inverse()
	for mi in rig.node.find_children("*", "MeshInstance3D", true, false):
		var mat := (mi as MeshInstance3D).material_override as ShaderMaterial
		if mat == null or not mat.has_meta("tuft"):
			continue
		var tuft: Dictionary = mat.get_meta("tuft")
		var rel := inv * (mi as MeshInstance3D).global_transform
		var tv := TuftView.new()
		tv.mesh = mi
		tv.mat = mat
		tv.axis = (rel.basis * (tuft["axis"] as Vector3)).normalized()
		tv.len = float(tuft["len"]) * (mi as MeshInstance3D).global_basis.get_scale().y \
			/ maxf(rig.node.global_basis.get_scale().y, 1e-4)
		tv.bends = Bristles.bends_of(String(tuft.get("kind", "round")))
		_tufts.append(tv)
	return _tufts


## Whether the tufts gathered are of another make than [param rig].
func _rig_changed(rig: PropRig) -> bool:
	return _tufts_for != rig


## A tuft of the brush's hairs: its mesh and material, its hairs' way out in the rig's own space, how long and how far they bend.
class TuftView:
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var axis := Vector3.UP
	var len := 0.0
	var bends := 1.0


## What the hairs bend toward at a moment ([method Bristles.target]) as the act holding the brush, placed at [member t0] - [member
## end], has it: its track, how hard it presses and which way is out of what it touches, sampled; and the first tuft's hairs.
class BendTarget:
	var m: Dictionary
	var geo: Dictionary
	var tufts: Array[TuftView]
	var t0 := INF
	var end := INF
	var secs := 0.0
	var pos := PackedVector3Array()
	var rot := PackedFloat32Array()
	var rate := 0.0
	var press := PackedFloat32Array()
	var normals := PackedVector3Array()
	var tip_v := Vector3.ZERO
	var axis := Vector3.UP
	var len := 0.0
	var bends := 1.0

	func at(tt: float) -> Array:
		var u := tt - t0
		if u < 0.0 or tt > end or press.is_empty():
			return [Vector3.ZERO, 0.0]
		var x := clampi(int(minf(u, secs) * Gesture.RATE), 0, press.size() - 1)
		var p0 := Work.track_along(pos, rot, rate, minf(maxf(u - 0.03, 0.0), secs))
		var p1 := Work.track_along(pos, rot, rate, minf(u + 0.03, secs))
		var v := ((p1 * tip_v) - (p0 * tip_v)) / 0.06
		var a := (p1.basis * axis).normalized()
		var n: Vector3 = normals[x] if x < normals.size() else Vector3.ZERO
		var ahead := -(a - n * a.dot(n)) if n.length_squared() > 0.5 else Vector3.ZERO
		return Bristles.target(v, press[x], len, a, ahead, bends)
