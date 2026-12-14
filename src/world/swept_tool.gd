extends HandLayer
class_name SweptTool

## SweptTool - the layer of a tool a hand brings ([HandsPart]'s `tools`, by the verb it is brought for): brought from where it
## rests, swept over what it works - a ball or a body ([method sweep]) - and taken back, its hard parts kept outside the ball's
## fur (pressed flat as far as it is pushed in) and, carried to anything else, all of it carried round the ball ([method
## round_the_ball], [KeepOut]); each frame in the work's a tool with hairs has them bent as it is dragged and pressed ([method
## work_tick], [method bend], [Bristles]). The laying is a worker's: pure on the act and the set's `geo`.
##
## HOW HARD IT IS PRESSED IS HOW FAR ITS HAIRS' ROOT COMES DOWN to what is hard under them ([method pressed], [method tip_over]):
## the ball's core under its fur, or a body's face. On the ball the lightest touch rides the tips in the fur's top,
## pressed harder they reach the core, and past that the root comes on down; on a body the tips are on its face from the first.
## Where the root is nearer the hard face than the hairs are long they lie over against it ([method Bristles.laid_leaning], as a
## painter's brush is laid on its paint), trailing the way the stroke goes and swept over as it turns back; in the fur they drag
## behind the stroke as far as they are in it. Soft, they barely bend; hard, they splay and lie over wildly; a swell of pressure
## lays them down and lets them up as it comes and goes. The brush comes to its first stroke and leaves its last exactly where
## the strokes are, lifted off the surface as the law lifts it ([constant LIFT]): never a jump. ON THE BALL IT IS HEARD AS
## FAR AS ITS HAIRS ARE IN THE FUR ([constant FUR_HEARD]): eased away as it lifts out, back as it sinks in, never in the air.
##
## Test: tests/studio/studio_script_check.gd; on another set, tests/world/hands_set_unit.gd.

## How far a tool drifts as it is carried (m), and how long its hairs are where its make cannot be measured (m).
const DRIFT := 0.0018
const DEFAULT_HAIR := 0.05
## How hard it is pressed ([method pressed]): a pressure of [constant PRESS_SCALE] N takes its root about two thirds of the way
## down. On the ball the tips reach the core under its fur at [constant CORE_AT] of the way, riding at [constant FUR_TIP] of
## the fur's length up it at the lightest touch; the furthest past where they touch the root comes is [constant PUSH_MOST] of the
## hairs' length; and lifted off ([constant LIFT], m) the tips stand that far off the surface.
const PRESS_SCALE := 1.6
const CORE_AT := 0.3
const FUR_TIP := 0.85
const PUSH_MOST := 0.72
const LIFT := 0.025
## How far into the ball's fur its tips are when the tool is heard at its full press (share of the fur's length): less
## in, it is heard less, eased to nothing as they leave the fur's top.
const FUR_HEARD := 0.3
## The hairs in the fur drag behind the stroke this many times as hard as on a bare surface ([method BendTarget.at]); and they
## trail the way the stroke has come over the last TRAIL_BACK (s), laid, as far as it has come TRAIL_CAME (m), as far as the
## handle stands upright (leaning further off the face than [constant TRAIL_LEAN_MOST] degrees they lie the way the handle
## leans)...
const FUR_DRAG := 1.6
const TRAIL_BACK := 0.6
const TRAIL_CAME := 0.025
const TRAIL_LEAN_MOST := WorkPaint.TRAIL_LEAN_MOST
## ...and as far as their root is pushed past where the tips touch, up to this share of their length: a touch slides them.
const TRAIL_PUSHED := 0.25
## The way the stroke goes, as the hairs feel it, over this long either side (s): as it turns back they are swung over through
## it, never flipped at once. They follow as a spring this soft follows, the first of them (Hz), and the last.
const TURN_SECS := 0.2
const LEAD_HZ := 2.0
const LATE_HZ := 1.1
## How far over the hairs lie (radians) before their drag is given over to lying, a quarter of it left; and how far the way the
## handle leans and the way the stroke trails must agree for them to lie fully over (1 / the share of a whole pull left once
## the two are blended): pulling against each other, they stand up between.
const LAY_TAKES := 0.4
const AGREE_FULL := 1.6
## How far over the hard face the hairs are laid ([method Bristles.laid_leaning]): their thickness, so they lie on it, never in it
## (m); and how far a hair is splayed out as the root is pushed straight down past where its tips touch.
const LAY_CLEAR := 0.0006
const SPLAY_PUSHED := 0.5
## What keeps the tool round the ball ([KeepOut]): how far its hard parts stay outside the fur's reach (m), worked out how
## many times a second, over how long either side (s) and how fast (m/s).
const CLEAR := 0.004
const RATE := 60.0
const WINDOW := 0.4
const SPEED := 0.4

## Each tool on the set as it is drawn, by its role ([method drawn]).
var _drawn := {}


## The tool verb [param verb] is done with brought from where it rests, swept over [param thing] (a ball or a body), and taken
## back: heard as its verb, by what its working end is made of (its `tool_tips` row's `material`, else the verb's own tool).
static func sweep(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - COME - (0.0 if bool(act["_open"]) else GO), WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, VerbLaws.stroke_opts(act, verb))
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
	var r := float(ball_of(geo).get("r", 0.0))
	var fl := float(ball_of(geo).get("fur", 0.0))
	var hair := float(tool_at(geo, verb).get("hair", DEFAULT_HAIR))
	var nrms := PackedVector3Array()         # which way is out of what the bristles touch (world)
	nrms.resize(n)
	var hards := PackedVector3Array()        # the hard face under the touch: the ball's core, a body's face (world)
	hards.resize(n)
	var ks := PackedFloat32Array()           # how far down it is pressed, 0..1 ([method pressed])
	ks.resize(n)
	var ball := kind_of(geo, thing) == "ball"
	# (a small thing's strokes keep to it)
	var fit := float(row_of(geo, thing).get("fit", 1.0))
	var held := tool_role(geo, verb)
	for i in n:
		var p: Vector3
		var away: Vector3
		var k := pressed(press[i]) * on[i]
		ks[i] = k
		var lift := (1.0 - on[i]) * LIFT
		if ball:
			var d := VerbLaws.dir_at(act, i + (int(COME * Gesture.RATE) if bool(act["_open"]) else 0), n)
			var e: Array = VerbLaws.tangents(d)
			var dir := (d * r + (e[0] as Vector3) * u[i] + (e[1] as Vector3) * w[i]).normalized()
			# (the unbent tips as far over the core as it is pressed - in the fur's top, at the core, or past it, the hairs laid)
			var h := tip_over(k, fl, hair) + lift
			p = on_ball(geo, dir * (r + h))
			# the hand holds the handle steady, out from the side worked, whatever the tip does
			away = lis.basis * (d + Vector3(0.0, 0.45, 0.0)).normalized()
			tat[i] = on_ball(geo, dir * (r + fl * 0.5))
			depth[i] = clampf(fl - maxf(h, 0.0), 0.0, fl) * on[i]
			nrms[i] = lis.basis * dir
			hards[i] = on_ball(geo, dir * r)
		else:
			var spot: Dictionary = spot_of(thing, geo)
			var nrm: Vector3 = spot["normal"]
			var a1: Vector3 = spot["along"]
			var a2 := nrm.cross(a1).normalized()
			var face := (spot["at"] as Vector3) + (a1 * u[i] + a2 * w[i]) * fit
			p = face + nrm * (lift + tip_over(k, 0.0, hair))
			hards[i] = face
			# (from the side of the hand holding it as far as the thing's row says: face-on, its handle would hide from the eye
			# what it works)
			var side := (-1.0 if String(act.get("hand", "right")) == "left" else 1.0) \
				* float(row_of(geo, thing).get("tool_aside", 0.0))
			away = (nrm + lis.basis.x * side + Vector3(0.0, float(row_of(geo, thing).get("tool_up", 0.5)), 0.0)) \
				.normalized()
			nrms[i] = nrm
		tips[i] = p
		outs[i] = away
	# the handle leads the stroke a little, the hand pulling the hairs after it: leaning toward where the tip is going, eased (a
	# hand's lag), so it rocks over as a stroke turns back
	var vel := eased(sweeps(tips, on, 1.0), 0.12)
	var lead := int(COME * Gesture.RATE)
	var rest: Transform3D = (geo["rests"] as Dictionary)[held]
	# (its tip where its make says, in its own space: the bristles land where the stroke is, whichever way the make was drawn)
	var tip_v: Vector3 = tip_at(geo, verb)
	var poses: Array = []
	for i in n:
		var axis := ((outs[i] as Vector3) + (vel[i] as Vector3) * 0.18).normalized()
		var y := -axis
		poses.append(basis_y(y, lis.basis.y).orthonormalized())
	# (brought to exactly where its first stroke begins, lifted as the law lifts it, and taken back from where its last ends)
	var first := Transform3D(poses[0], tips[0] - (poses[0] as Basis) * tip_v)
	var last := Transform3D(poses[n - 1], tips[n - 1] - (poses[n - 1] as Basis) * tip_v)
	var track := carry(seed, rest, first, COME, Vector3(0.0, 0.05, 0.0))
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
		track.append_array(carry(seed + 1, last, rest, secs - COME - work, Vector3(0.0, 0.04, 0.0), false))
	# its hard parts kept outside the ball's fur (pressed flat as far as it is pushed in) all the while, and, carried to
	# anything else, all of it kept round the ball
	var squash := PackedFloat32Array()
	squash.resize(track.size())
	if ball:
		for i in n:
			squash[lead + i] = clampf((ks[i] - CORE_AT) / (1.0 - CORE_AT), 0.0, 1.0)
	track = round_the_ball(track, geo, verb, in_ball(geo, thing), squash)
	# what is heard is where the hairs touch as the tip is drawn - pushed past the hard face, they lie on it there: on the
	# ball pressed as deep as the tool now reaches
	for i in n:
		var p: Vector3 = (track[lead + i] as Transform3D) * tip_v
		var nrm := (nrms[i] as Vector3).normalized()
		if ball:
			var lifted := (p - tips[i]).dot(nrm)
			depth[i] = maxf(depth[i] - maxf(lifted, 0.0), 0.0)
		here[i] = lis.affine_inverse() * (p - nrm * minf((p - hards[i]).dot(nrm), 0.0))
	var sp := Gesture.speeds3(here)
	# (heard as far as the hairs are in the ball's fur: eased away as their tips rise out of it, and back as they sink in)
	var heard := press.duplicate()
	if ball and fl > 0.0:
		for i in n:
			heard[i] *= smoothstep(0.0, FUR_HEARD * fl, depth[i])
	out["tracks"][held] = Work.sampled(track)
	out["press"] = {held: bpress}
	out["normals"] = {held: bnorm}
	out["hards"] = {held: bhard}
	out["fur"] = {held: fl if ball else 0.0}
	if ball:
		(out["touches"] as Array).append({"at": shift(tat, lead), "depth": shift_f(depth, lead),
			"push": sweeps(shift(tat, lead), shift_f(on, lead), fl * 0.8)})
	var tips_of: Dictionary = (hands_of(geo).get("tool_tips", {}) as Dictionary).get(verb, {})
	var c := {"kind": verb, "on": String(row_of(geo, thing)["material"]),
		"by": String(tips_of.get("material", VerbLaws.VERBS[verb]["tool"])),
		"lanes": lanes(shift(here, lead), shift_f(sp, lead), shift_f(heard, lead))}
	if row_of(geo, thing).has("body"):
		c["body"] = row_of(geo, thing)["body"]
	(out["sound"]["contacts"] as Array).append(c)


## The track [param xfs] ([constant Gesture.RATE] a second) of verb [param verb]'s tool kept round the ball ([KeepOut]): its hard
## parts ([method HandLayer.tool_at]'s `hard`) outside its fur's reach all the while - nearer as the fur under it is pressed flat,
## [param squash] a sample each (0 standing, 1 pressed to the core: down to a quarter of its length) - and, where [param
## hard_only] is false, the tool carried to something else, all of it, its tip too, so it goes round the ball and never through
## it, pushed across the way it is going. Pushed out from the ball's middle, eased; [param xfs] as it is where nothing comes near.
static func round_the_ball(xfs: Array, geo: Dictionary, verb: String, hard_only: bool,
	squash := PackedFloat32Array()) -> Array:
	var ball := ball_of(geo)
	if not (ball.get("at") is Vector3) or xfs.size() < 2:
		return xfs
	var tip_v := tip_at(geo, verb)
	var c: Vector3 = ball["at"]
	var r := float(ball["r"])
	var big := float(ball.get("out", r + float(ball["fur"]) * FurStrands.REACH)) + CLEAR
	var hard: Array = tool_at(geo, verb).get("hard", [])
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
		# (across the way it is going: round the ball, never held back on its way)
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


## As the work's frame begins at show time [param t] ([param solver] false): each tool's hairs bent by the act holding it then
## ([method HandsWork.holding_act], [method Drawn.bend]).
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null or by.set_of().is_empty():
		return
	var set := by.set_view()
	for role in set.tools:
		if set.rigs.has(role):
			var i := by.holding_act(role, t)
			drawn(role).bend(set.rigs[role], t, by.act_made(i), by.act_t0(i), by.act_t1(i), set.geo, role)


## The tool of role [param role] as it is drawn, kept.
func drawn(role: String) -> Drawn:
	if not _drawn.has(role):
		_drawn[role] = Drawn.new()
	return _drawn[role]


## A tool as it is drawn: the tufts of hairs of its make ([method _tufts_of]) and what they bend toward as the act holding it has
## it ([method _bend_for]).
class Drawn:
	var _tufts: Array[TuftView] = []
	var _tufts_for: PropRig = null
	var _target: BendTarget = null
	var _target_at := Callable()

	## The tool [param rig]'s hairs at show time [param t] ([Bristles], as a brush laying paint bends them): trailing as it is
	## dragged across what it sweeps and bent over as it is pressed leaning, a moment behind as a soft spring follows - not all at
	## once: each hair between the first to follow ([constant LEAD_HZ]) and the last ([constant LATE_HZ]), so as a stroke turns
	## back they swing over a few at a time (prop_common's `bristle_stagger`); straight in the air. [param m] the motion of the
	## act holding it now (null none), placed at [param t0] - [param end], on set [param geo], where it plays role [param role].
	func bend(rig: PropRig, t: float, m: Variant, t0: float, end: float, geo: Dictionary,
		role: String) -> void:
		var tufts := _tufts_of(rig)
		if tufts.is_empty():
			return
		var bent := [Vector3.ZERO, 0.0, Vector2.ZERO]
		var late := bent
		if m != null:
			if _bend_changed(m, geo):
				_bend_for(m, geo, role)
			_target.t0 = t0
			_target.end = end
			bent = SweptTool.responded(_target_at, t, _target.len, LEAD_HZ)
			late = SweptTool.responded(_target_at, t, _target.len, LATE_HZ)
		for tf in tufts:
			if not is_instance_valid(tf.mesh):
				_tufts_for = null
				return
			var mi := tf.mesh
			var mat := tf.mat
			var inv := mi.global_basis.inverse() if mi.is_inside_tree() else Basis()
			var held := 1.0 if mi.is_inside_tree() else 0.0
			mat.set_shader_parameter("bristle_bend", inv * (bent[0] as Vector3) * held)
			mat.set_shader_parameter("bristle_splay", float(bent[1]))
			mat.set_shader_parameter("bristle_lay", bent[2] as Vector2)
			mat.set_shader_parameter("bristle_stagger", 1.0)
			mat.set_shader_parameter("bristle_bend_late", inv * (late[0] as Vector3) * held)
			mat.set_shader_parameter("bristle_splay_late", float(late[1]))
			mat.set_shader_parameter("bristle_lay_late", late[2] as Vector2)

	## Whether what the hairs bend by is other than it was: another motion, set or tufts.
	func _bend_changed(m: Dictionary, geo: Dictionary) -> bool:
		return _target == null or not is_same(m, _target.m) or not is_same(geo, _target.geo) or not is_same(_tufts, _target.tufts)

	## What the hairs bend by as motion [param m] on set [param geo] has the tool playing [param role] ([BendTarget]), with the
	## first tuft's hairs.
	func _bend_for(m: Dictionary, geo: Dictionary, role: String) -> void:
		_target = BendTarget.new()
		_target.m = m
		_target.geo = geo
		_target.tufts = _tufts
		var track: Dictionary = (m["tracks"] as Dictionary)[role]
		_target.pos = track["pos"]
		_target.rot = track["rot"]
		_target.rate = float(track.get("rate", Gesture.RATE))
		_target.press = (m.get("press", {}) as Dictionary).get(role, PackedFloat32Array())
		_target.normals = (m.get("normals", {}) as Dictionary).get(role, PackedVector3Array())
		_target.hards = (m.get("hards", {}) as Dictionary).get(role, PackedVector3Array())
		_target.fur = float((m.get("fur", {}) as Dictionary).get(role, 0.0))
		_target.secs = float(m["secs"])
		_target.tip_v = HandLayer.tip_at(geo, String(m["verb"]))
		var first: TuftView = _tufts[0]
		_target.axis = first.axis
		_target.len = first.len
		_target.root = first.root
		_target.bends = first.bends
		_target_at = _target.at

	## [param rig]'s tufts of hairs (a brush's: [Bristles]) - its hairs' way out from their root in the rig's own space, and how
	## long they are (m); gathered once a make.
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
			# (as long as it is drawn, meters; its root in the rig's own space as big as it is drawn, as the act's track places
			# it)
			tv.len = float(tuft["len"]) * (mi as MeshInstance3D).global_basis.get_scale().y
			tv.root = rel * (tuft["root"] as Vector3) * rig.node.global_basis.get_scale().y
			tv.bends = Bristles.bends_of(String(tuft.get("kind", "round")))
			_tufts.append(tv)
		return _tufts

	## Whether the tufts gathered are of another make than [param rig].
	func _rig_changed(rig: PropRig) -> bool:
		return _tufts_for != rig


## A tuft of a tool's hairs: its mesh and material, its hairs' root and way out in the rig's own space, how long (m) and how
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
## ([method pressed]): on a ball whose fur is [param fur] m deep, in the fur's top at the lightest touch and down to the
## core at [constant CORE_AT]; past that (and on a bare face from the first) under it, as far as the hairs lie over - slowly at
## first, so a soft touch barely bends them, and [constant PUSH_MOST] of their length at most.
static func tip_over(k: float, fur: float, hair: float) -> float:
	if fur > 0.0 and k < CORE_AT:
		return fur * FUR_TIP * (1.0 - k / CORE_AT)
	var past := clampf((k - CORE_AT) / (1.0 - CORE_AT), 0.0, 1.0) if fur > 0.0 else clampf(k, 0.0, 1.0)
	return -past * past * PUSH_MOST * hair


## The hairs at show time [param t]: [param at] (a function of a time, giving [bend, splay, lay] as [method BendTarget.at] does)
## followed as a spring of [param hz] follows it ([method Bristles.weights]) - and, where the way they lie swung over as a stroke
## turned back (their bend shorter than they lie), laid only as far as they still lean one way and splayed the rest: pushed
## straight down onto a face, hairs mushroom. `[bend, splay, lay]` for hairs [param hair] m long.
static func responded(at: Callable, t: float, hair: float, hz := Bristles.SPRING_HZ) -> Array:
	var w := Bristles.weights(hz)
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


## What the hairs bend toward at a moment as the act holding the tool, placed at [member t0] - [member end], has it: its track,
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
		var p0 := Work.track_along(pos, rot, rate, minf(maxf(u - TURN_SECS, 0.0), secs))
		var p1 := Work.track_along(pos, rot, rate, minf(u + TURN_SECS, secs))
		var p := Work.track_along(pos, rot, rate, minf(u, secs))
		var v := ((p1 * tip_v) - (p0 * tip_v)) / (2.0 * TURN_SECS)
		var a := (p.basis * axis).normalized()
		var n: Vector3 = normals[x] if x < normals.size() else Vector3.ZERO
		var k := press[x]
		if n.length_squared() < 0.5 or x >= hards.size() or len <= 0.0:
			var ahead0 := Vector3.ZERO
			return Bristles.target(v, k, len, a, ahead0, bends) + [Vector2.ZERO]
		n = n.normalized()
		var hl := len
		var rooted := p * (root if not root.is_zero_approx() else tip_v - axis * hl)
		var over := (rooted - hards[x]).dot(n)
		var into := -a.dot(n)
		# (how much of the hairs is in the fur: they drag behind the stroke as far as that)
		var in_fur := clampf((fur - (over - hl * maxf(into, 0.0))) / hl, 0.0, 1.0) if fur > 0.0 else 0.0
		var ahead := -(a - n * a.dot(n))
		var drag: Array = Bristles.target(v, maxf(k * 0.5, in_fur * FUR_DRAG), hl, a, ahead, bends)
		# laid over against the hard face: the way the hairs lean along it, swung behind the way the stroke goes as far as it goes
		# and the handle stands upright
		var lean := a - n * a.dot(n)
		# (the way it has come over the last TRAIL_BACK, along the face: turned back, its hairs swing over only as the handle goes
		# back over where it came, never at once as it slows)
		var back := Work.track_along(pos, rot, rate, minf(maxf(u - TRAIL_BACK, 0.0), secs))
		var came := (p * tip_v) - (back * tip_v)
		var along := came - n * came.dot(n)
		var lean_most := cos(deg_to_rad(TRAIL_LEAN_MOST))
		var upright := clampf((into - lean_most) / (1.0 - lean_most), 0.0, 1.0)
		# (...as far as it is pressed in: barely touching, the tips slide and the hairs lie the way the handle leans)
		var pushed := clampf((hl * maxf(into, 0.0) - over) / (TRAIL_PUSHED * hl), 0.0, 1.0)
		var trail := clampf(along.length() / TRAIL_CAME, 0.0, 1.0) * upright * pushed if along.length_squared() > 1e-10 \
			else 0.0
		# (every way eased into the next, never switched: the handle's side where it barely leans, the way it leans as it does,
		# the stroke's trail as far as it goes)
		var side := p.basis.x - n * p.basis.x.dot(n)
		var leaning := smoothstep(0.02, 0.1, lean.length())
		var way := (lean.normalized() * leaning if lean.length() > 1e-6 else Vector3.ZERO) \
			+ (side.normalized() if side.length() > 1e-6 else Vector3.ZERO) * (1.0 - leaning)
		# (where the way the handle leans and the way the stroke trails pull against each other the hairs stand up between them,
		# as they pass over as a stroke turns back, never flipped across: laid only as far as the two agree)
		var agree := 1.0
		if trail > 0.0 and along.length_squared() > 1e-12:
			way = way.normalized() * (1.0 - trail) - along.normalized() * trail
			agree = clampf(way.length() * AGREE_FULL, 0.0, 1.0)
		way = way.normalized() if way.length() > 1e-4 else (-along.normalized() if along.length() > 1e-6 else side.normalized())
		var aside := way - a * way.dot(a)
		aside = aside.normalized() if aside.length() > 1e-6 else way
		var across := -aside.dot(n)
		var reach := maxf(sqrt(into * into + across * across), 0.1)
		var lay := Bristles.laid_leaning((over - LAY_CLEAR) / reach, atan2(-across, into), hl)
		if bends < 1.0:
			lay = Vector2(0.0, minf(lay.y, Bristles.arc_angle(0.6 * bends)))
		lay = Vector2(lay.x * agree, lay.y * agree * agree * (3.0 - 2.0 * agree))
		if lay.y <= 1e-4:
			return drag + [Vector2.ZERO]
		# (the drag given over to lying as far as they lie, never at once as they touch down)
		var dragged := lerpf(1.0, 0.25, smoothstep(0.0, LAY_TAKES, lay.y))
		return [way * Bristles.laid_at(1.0, lay, hl).x + (drag[0] as Vector3) * dragged, float(drag[1]), lay]
