extends HandLayer
class_name BrushTool

## BrushTool - the powder brush's layer, a tool a hand brings ([HandsPart]'s `tools`): brought from where it rests, swept over
## what it works - the windscreen or a body ([method sweep], laid by [method FurSurface.brush] and [method BodySurface.brush]) -
## and taken back, its hard parts kept outside the windscreen's fur (pressed flat as far as it is pushed in) and, carried to
## anything else, all of it carried round the windscreen ([method round_the_windscreen], [KeepOut]); each frame in the work's its
## hairs bent as it is dragged and pressed ([method work_tick], [method bend], [Bristles]). The laying is a worker's: pure on the
## act and the set's `geo`.
##
## HOW HARD IT IS PRESSED IS HOW FAR ITS HAIRS' ROOT COMES DOWN to what is hard under them ([method pressed], [method tip_over]):
## the windscreen's core under its fur, or a body's face. On the windscreen the lightest touch rides the tips in the fur's top,
## pressed harder they reach the core, and past that the root comes on down; on a body the tips are on its face from the first.
## Where the root is nearer the hard face than the hairs are long they lie over against it ([method Bristles.laid_leaning], as a
## painter's brush is laid on its paint), trailing the way the stroke goes and swept over as it turns back; in the fur they drag
## behind the stroke as far as they are in it. Soft, they barely bend; hard, they splay and lie over wildly; a swell of pressure
## lays them down and lets them up as it comes and goes. The brush comes to its first stroke and leaves its last exactly where
## the strokes are, lifted off the surface as the law lifts it ([constant LIFT]): never a jump.
##
## Test: tests/studio/studio_script_check.gd.

## How far the brush drifts as it is carried (m), and how long its hairs are where its make cannot be measured (m).
const DRIFT := 0.0018
const DEFAULT_HAIR := 0.05
## How hard it is pressed ([method pressed]): a pressure of [constant PRESS_SCALE] N takes its root about two thirds of the way
## down. On the windscreen the tips reach the core under its fur at [constant CORE_AT] of the way, riding at [constant FUR_TIP] of
## the fur's length up it at the lightest touch; the furthest past where they touch the root comes is [constant PUSH_MOST] of the
## hairs' length; and lifted off ([constant LIFT], m) the tips stand that far off the surface.
const PRESS_SCALE := 1.6
const CORE_AT := 0.3
const FUR_TIP := 0.85
const PUSH_MOST := 0.72
const LIFT := 0.025
## The hairs in the fur drag behind the stroke this many times as hard as on a bare surface ([method BendTarget.at]); and they
## trail the way the stroke goes, laid, as far as it goes at this speed (m/s), as far as the handle stands upright (leaning
## further off the face than [constant TRAIL_LEAN_MOST] degrees they lie the way the handle leans)...
const FUR_DRAG := 1.6
const TRAIL_SPEED := 0.03
const TRAIL_LEAN_MOST := 70.0
## ...and as far as their root is pushed past where the tips touch, up to this share of their length: a touch slides them.
const TRAIL_PUSHED := 0.25
## How far over the hard face the hairs are laid ([method Bristles.laid_leaning]): their thickness, so they lie on it, never in it
## (m); and how far a hair is splayed out as the root is pushed straight down past where its tips touch.
const LAY_CLEAR := 0.0006
const SPLAY_PUSHED := 0.5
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
	var hair := float(geo.get("brush_hair", DEFAULT_HAIR))
	var surface := String(row_of(geo, thing).get("material", "fur"))
	var nrms := PackedVector3Array()         # which way is out of what the bristles touch (world)
	nrms.resize(n)
	var hards := PackedVector3Array()        # the hard face under the touch: the windscreen's core, a body's face (world)
	hards.resize(n)
	var ks := PackedFloat32Array()           # how far down it is pressed, 0..1 ([method pressed])
	ks.resize(n)
	var ball := kind_of(geo, thing) == "ball"
	# (on the lens the strokes keep to its glass, which is smaller than a stroke elsewhere)
	var fit := float(row_of(geo, thing).get("fit", 1.0))
	var held := tool_role(geo, "brush")
	for i in n:
		var p: Vector3
		var away: Vector3
		var k := pressed(press[i]) * on[i]
		ks[i] = k
		var lift := (1.0 - on[i]) * LIFT
		if ball:
			var d := VerbLaws.dir_at(act, i + (int(HandsWork.COME * Gesture.RATE) if bool(act["_open"]) else 0), n)
			var e: Array = VerbLaws.tangents(d)
			var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
			# (the unbent tips as far over the core as it is pressed - in the fur's top, at the core, or past it, the hairs laid)
			var h := tip_over(k, fl, hair) + lift
			p = FurSurface.at(geo, dir * (r + h))
			# the hand holds the handle steady, out from the side worked, whatever the tip does
			away = lis.basis * (d + Vector3(0.0, 0.45, 0.0)).normalized()
			tat[i] = FurSurface.at(geo, dir * (r + fl * 0.5))
			depth[i] = clampf(fl - maxf(h, 0.0), 0.0, fl) * on[i]
			nrms[i] = lis.basis * dir
			hards[i] = FurSurface.at(geo, dir * r)
		else:
			var spot: Dictionary = BodySurface.spot_of(thing, geo)
			var nrm: Vector3 = spot["normal"]
			var a1: Vector3 = spot["along"]
			var a2 := nrm.cross(a1).normalized()
			var face := (spot["at"] as Vector3) + (a1 * u[i] + a2 * w[i]) * fit
			p = face + nrm * (lift + tip_over(k, 0.0, hair))
			hards[i] = face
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
	# the handle leads the stroke a little, the hand pulling the hairs after it: leaning toward where the tip is going, eased (a
	# hand's lag), so it rocks over as a stroke turns back
	var vel := eased(sweeps(tips, on, 1.0), 0.12)
	var lead := int(HandsWork.COME * Gesture.RATE)
	var rest: Transform3D = (geo["rests"] as Dictionary)[held]
	# (its tip where its make says, in its own space: the bristles land where the stroke is, whichever way the make was drawn)
	var tip_v: Vector3 = geo.get("brush_tip_v", Vector3(0.0, float(geo["brush_tip"]), 0.0))
	var poses: Array = []
	for i in n:
		var axis := ((outs[i] as Vector3) + (vel[i] as Vector3) * 0.18).normalized()
		var y := -axis
		poses.append(basis_y(y, lis.basis.y).orthonormalized())
	# (brought to exactly where its first stroke begins, lifted as the law lifts it, and taken back from where its last ends)
	var first := Transform3D(poses[0], tips[0] - (poses[0] as Basis) * tip_v)
	var last := Transform3D(poses[n - 1], tips[n - 1] - (poses[n - 1] as Basis) * tip_v)
	var track := carry(seed, rest, first, HandsWork.COME, Vector3(0.0, 0.05, 0.0))
	# how far down it is pressed, which way is out of what it touches and where the hard face under it is, a sample each beside
	# the track (none in the air)
	var bpress := PackedFloat32Array()
	var bnorm := PackedVector3Array()
	var bhard := PackedVector3Array()
	bpress.resize(track.size())
	bnorm.resize(track.size())
	bhard.resize(track.size())
	for i in n:
		var b: Basis = poses[i]
		track.append(Transform3D(b, tips[i] - b * tip_v))
		bpress.append(ks[i])
		bnorm.append(nrms[i])
		bhard.append(hards[i])
	if not bool(act["_open"]):
		track.append_array(carry(seed + 1, last, rest, secs - HandsWork.COME - work, Vector3(0.0, 0.04, 0.0), false))
	# its hard parts kept outside the windscreen's fur (pressed flat as far as it is pushed in) all the while, and, carried to
	# anything else, all of it kept round the windscreen
	var squash := PackedFloat32Array()
	squash.resize(track.size())
	if ball:
		for i in n:
			squash[lead + i] = clampf((ks[i] - CORE_AT) / (1.0 - CORE_AT), 0.0, 1.0)
	track = round_the_windscreen(track, geo, tip_v, in_ball(geo, thing), squash)
	# what is heard is where the hairs touch as the tip is drawn - pushed past the hard face, they lie on it there: on the
	# windscreen pressed as deep as the brush now reaches
	for i in n:
		var p: Vector3 = (track[lead + i] as Transform3D) * tip_v
		var nrm := (nrms[i] as Vector3).normalized()
		if ball:
			var lifted := (p - tips[i]).dot(nrm)
			depth[i] = maxf(depth[i] - maxf(lifted, 0.0), 0.0)
		here[i] = lis.affine_inverse() * (p - nrm * minf((p - hards[i]).dot(nrm), 0.0))
	var sp := Gesture.speeds3(here)
	out["tracks"][held] = Work.sampled(track)
	out["press"] = {held: bpress}
	out["normals"] = {held: bnorm}
	out["hards"] = {held: bhard}
	out["fur"] = {held: fl if ball else 0.0}
	if kind_of(geo, thing) == "ball":
		(out["touches"] as Array).append({"at": shift(tat, lead), "depth": shift_f(depth, lead),
			"push": sweeps(shift(tat, lead), shift_f(on, lead), fl * 0.8)})
	var c := {"kind": "brush", "on": surface, "by": "bristle",
		"lanes": lanes(shift(here, lead), shift_f(sp, lead), shift_f(press, lead))}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


## A brush's track [param xfs] ([constant Gesture.RATE] a second) kept round the windscreen ([KeepOut]): its hard parts
## (`brush_hard`, [method HandsPart.hard_parts]) outside its fur's reach all the while - nearer as the fur under it is pressed
## flat, [param squash] a sample each (0 standing, 1 pressed to the core: down to a quarter of its length) - and, where [param
## hard_only] is false, the brush carried to something else, all of it, its tip [param tip_v] too, so it goes round the windscreen
## and never through it, pushed across the way it is going. Pushed out from the windscreen's middle, eased; [param xfs] as it is
## where nothing comes near.
static func round_the_windscreen(xfs: Array, geo: Dictionary, tip_v: Vector3, hard_only: bool,
	squash := PackedFloat32Array()) -> Array:
	if not (geo.get("fur_c") is Vector3) or xfs.size() < 2:
		return xfs
	var c: Vector3 = geo["fur_c"]
	var r := float(geo["fur_r"])
	var big := float(geo.get("fur_out", r + float(geo["fur_len"]) * FurStrands.REACH)) + CLEAR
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
		var j := clampi(int(round(float(i) / RATE * Gesture.RATE)), 0, xfs.size() - 1)
		var flat := squash[j] if j < squash.size() else 0.0
		var hard_big := lerpf(big, r + (big - r) * 0.25, flat)
		for h: Variant in hard:
			var v := KeepOut.segment_ball(xf * ((h as Array)[0] as Vector3), xf * ((h as Array)[1] as Vector3),
				float((h as Array)[2]), c, hard_big)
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
	var bent := [Vector3.ZERO, 0.0, Vector2.ZERO]
	if m != null:
		if _bend_changed(m, geo):
			_bend_for(m, geo)
		_target.t0 = t0
		_target.end = end
		bent = responded(_target_at, t, _target.len)
	for tf in tufts:
		if not is_instance_valid(tf.mesh):
			_tufts_for = null
			return
		var mi := tf.mesh
		var mat := tf.mat
		mat.set_shader_parameter("bristle_bend", mi.global_basis.inverse() * (bent[0] as Vector3) if mi.is_inside_tree()
			else Vector3.ZERO)
		mat.set_shader_parameter("bristle_splay", float(bent[1]))
		mat.set_shader_parameter("bristle_lay", bent[2] as Vector2)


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
	_target.hards = (m.get("hards", {}) as Dictionary).get("brush", PackedVector3Array())
	_target.fur = float((m.get("fur", {}) as Dictionary).get("brush", 0.0))
	_target.secs = float(m["secs"])
	_target.tip_v = geo.get("brush_tip_v", Vector3(0.0, float(geo["brush_tip"]), 0.0))
	var first: TuftView = _tufts[0]
	_target.axis = first.axis
	_target.len = first.len
	_target.root = first.root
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
		# (as long as it is drawn, meters; its root in the rig's own space as big as it is drawn, as the act's track places it)
		tv.len = float(tuft["len"]) * (mi as MeshInstance3D).global_basis.get_scale().y
		tv.root = rel * (tuft["root"] as Vector3) * rig.node.global_basis.get_scale().y
		tv.bends = Bristles.bends_of(String(tuft.get("kind", "round")))
		_tufts.append(tv)
	return _tufts


## Whether the tufts gathered are of another make than [param rig].
func _rig_changed(rig: PropRig) -> bool:
	return _tufts_for != rig


## A tuft of the brush's hairs: its mesh and material, its hairs' root and way out in the rig's own space, how long (m) and how
## far they bend.
class TuftView:
	var mesh: MeshInstance3D
	var mat: ShaderMaterial
	var root := Vector3.ZERO
	var axis := Vector3.UP
	var len := 0.0
	var bends := 1.0


## How far down a stroke pressing [param press] N takes the hairs' root, 0 (the lightest touch) to 1 (as far as it goes).
static func pressed(press: float) -> float:
	return 1.0 - exp(-maxf(press, 0.0) / PRESS_SCALE)


## How far over the hard face under it the unbent tips of hairs [param hair] m long stand, pressed [param k] of the way down
## ([method pressed]): on a windscreen whose fur is [param fur] m deep, in the fur's top at the lightest touch and down to the
## core at [constant CORE_AT]; past that (and on a bare face from the first) under it, as far as the hairs lie over - slowly at
## first, so a soft touch barely bends them, and [constant PUSH_MOST] of their length at most.
static func tip_over(k: float, fur: float, hair: float) -> float:
	if fur > 0.0 and k < CORE_AT:
		return fur * FUR_TIP * (1.0 - k / CORE_AT)
	var past := clampf((k - CORE_AT) / (1.0 - CORE_AT), 0.0, 1.0) if fur > 0.0 else clampf(k, 0.0, 1.0)
	return -past * past * PUSH_MOST * hair


## The hairs at show time [param t]: [param at] (a function of a time, giving [bend, splay, lay] as [method BendTarget.at] does)
## followed as a stiff spring follows it ([method Bristles.weights]) - and, where the way they lie swung over as a stroke turned
## back (their bend shorter than they lie), laid only as far as they still lean one way and splayed the rest: pushed straight down
## onto a face, hairs mushroom. `[bend, splay, lay]` for hairs [param hair] m long.
static func responded(at: Callable, t: float, hair: float) -> Array:
	var w := Bristles.weights()
	var bend := Vector3.ZERO
	var splay := 0.0
	var lay := Vector2.ZERO
	for k in w.size():
		var got: Array = at.call(t - float(k) * Bristles.SPRING_STEP)
		bend += (got[0] as Vector3) * w[k]
		splay += float(got[1]) * w[k]
		lay += (got[2] as Vector2) * w[k]
	if lay.y > 1e-4:
		var full := Bristles.laid_at(1.0, lay, maxf(hair, 1e-4)).x
		var one_way := clampf(bend.length() / maxf(full, 1e-5), 0.0, 1.0)
		splay += (1.0 - one_way) * SPLAY_PUSHED * lay.y / (PI * 0.5)
		lay = Vector2(lay.x * one_way, lay.y * one_way)
	return [bend, maxf(splay, 0.0), lay]


## What the hairs bend toward at a moment as the act holding the brush, placed at [member t0] - [member end], has it: its track,
## how far down it is pressed, which way is out of what it touches and where the hard face under that is, sampled; how deep the
## fur it works is; and the first tuft's hairs.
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
	var hards := PackedVector3Array()
	var fur := 0.0
	var tip_v := Vector3.ZERO
	var root := Vector3.ZERO
	var axis := Vector3.UP
	var len := 0.0
	var bends := 1.0

	## `[bend, splay, lay]` at show time [param tt]: in the air, straight; on a face, laid over against it as far as the root is
	## pushed down to it, trailing the way the stroke goes ([method Bristles.laid_leaning]); in the fur, dragged behind the stroke
	## as far as they are in it ([method Bristles.target]).
	func at(tt: float) -> Array:
		var u := tt - t0
		if u < 0.0 or tt > end or press.is_empty():
			return [Vector3.ZERO, 0.0, Vector2.ZERO]
		var x := clampi(int(minf(u, secs) * Gesture.RATE), 0, press.size() - 1)
		var p0 := Work.track_along(pos, rot, rate, minf(maxf(u - 0.03, 0.0), secs))
		var p1 := Work.track_along(pos, rot, rate, minf(u + 0.03, secs))
		var v := ((p1 * tip_v) - (p0 * tip_v)) / 0.06
		var a := (p1.basis * axis).normalized()
		var n: Vector3 = normals[x] if x < normals.size() else Vector3.ZERO
		var k := press[x]
		if n.length_squared() < 0.5 or x >= hards.size() or len <= 0.0:
			var ahead0 := Vector3.ZERO
			return Bristles.target(v, k, len, a, ahead0, bends) + [Vector2.ZERO]
		n = n.normalized()
		var hl := len
		var rooted := p1 * (root if not root.is_zero_approx() else tip_v - axis * hl)
		var over := (rooted - hards[x]).dot(n)
		var into := -a.dot(n)
		# (how much of the hairs is in the fur: they drag behind the stroke as far as that)
		var in_fur := clampf((fur - (over - hl * maxf(into, 0.0))) / hl, 0.0, 1.0) if fur > 0.0 else 0.0
		var ahead := -(a - n * a.dot(n))
		var drag: Array = Bristles.target(v, maxf(k * 0.5, in_fur * FUR_DRAG), hl, a, ahead, bends)
		# laid over against the hard face: the way the hairs lean along it, swung behind the way the stroke goes as far as it goes
		# and the handle stands upright
		var lean := a - n * a.dot(n)
		var along := v - n * v.dot(n)
		var lean_most := cos(deg_to_rad(TRAIL_LEAN_MOST))
		var upright := clampf((into - lean_most) / (1.0 - lean_most), 0.0, 1.0)
		# (...as far as it is pressed in: barely touching, the tips slide and the hairs lie the way the handle leans)
		var pushed := clampf((hl * maxf(into, 0.0) - over) / (TRAIL_PUSHED * hl), 0.0, 1.0)
		var trail := clampf(along.length() / TRAIL_SPEED, 0.0, 1.0) * upright * pushed if along.length_squared() > 1e-10 \
			else 0.0
		var way := lean.normalized() if lean.length() > 0.05 else (p1.basis.x - n * p1.basis.x.dot(n)).normalized()
		if trail > 0.0:
			var blend := way * (1.0 - trail) - along.normalized() * trail
			way = blend.normalized() if blend.length() > 0.05 else -along.normalized()
		var aside := way - a * way.dot(a)
		aside = aside.normalized() if aside.length() > 1e-6 else way
		var across := -aside.dot(n)
		var reach := maxf(sqrt(into * into + across * across), 0.1)
		var lay := Bristles.laid_leaning((over - LAY_CLEAR) / reach, atan2(-across, into), hl)
		if bends < 1.0:
			lay = Vector2(0.0, minf(lay.y, Bristles.arc_angle(0.6 * bends)))
		if lay.y <= 0.0:
			return drag + [Vector2.ZERO]
		return [way * Bristles.laid_at(1.0, lay, hl).x + (drag[0] as Vector3) * 0.25, float(drag[1]), lay]
