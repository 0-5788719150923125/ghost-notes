extends HandLayer
class_name HeldPiece

## HeldPiece - the layer of a thing a hand brings out from beside the chair to show and work ([HandsPart]'s kind `held`: a set's
## piece, on the set once a make plays it): brought from where it rests to where its row holds it in view (`show`, meters from the
## microphone's capsule in the listener's axes: [HandsPart]), held there swaying as a hand does, and taken back - shown turning
## slowly in the light ([method show]), swirled in small circles ([method swirl]) or tapped by the other hand's nail ([method
## tap], [method tap_spot]: each tap rings it, heard where it lands, and moves it as the hand gives). WHAT IS IN IT SLOSHES: each
## liquid in it, level in its vessel however the hand turns it ([PropLiquids]), and any other surface that sloshes (a part's
## `move` `slosh`, [Rides]) leans by how its vessel is pushed about and by every tap - a damped ring at the liquid's first
## sloshing mode, worked out with the act's motion (`slosh`, [method sloshed]) and told each frame ([method work_tick]); each
## tap rings a liquid's surface too, from the wall struck (`ripple`). The laying is a worker's: pure on the act and the set's
## `geo`.
##
## Test: tests/studio/studio_script_check.gd.

## How far the holding hand sways (m); how far it turns a thing it shows either way (radians), and how long a turn takes (s); a
## swirl's circle (m) and how often it goes round at its verb's own pace (a second).
const SWAY := 0.004
const TURN := 0.45
const TURN_SECS := 5.0
const SWIRL := 0.02
## How a tap moves it, as the hand holding it gives ([method tap_spot]): how far it is pushed away (m) and its top tipped away
## (radians), each for a tap landing at 1 m/s, ringing at TAP_HZ and settling over TAP_SETTLE (s).
const TAP_GIVE := 0.006
const TAP_TIP := 0.08
const TAP_HZ := 3.5
const TAP_SETTLE := 0.22
## A swirl's circle is wide enough that its push leans what is in it this far (radians: running up the wall, as a swirl does,
## and as fully heard as a slosh is, [constant SLOSH_STEEP]) - a slow swirl a wider, lazier circle - up to the widest a hand
## swirls a glass in (m).
const SWIRL_TIP := 0.12
const SWIRL_MOST := 0.045
## How much of its slosh each period of the liquid's first mode keeps (its damping ratio, [method PropLiquids.slosh]), and how
## hard a tap at 1 m/s sets it going (rad/s).
const DAMP := 0.035
const TAP_KICK := 0.2
## How far up the vessel the liquid is taken to stand where nothing says (a share of its height), and its radius (a share of the
## vessel's narrower side).
const DEPTH := 0.25
const RADIUS := 0.4
## How much a slosh is heard for the share of its vessel's inside a liquid fills ([method _heard_slosh]: its force), and the
## slopes of its surface (radians) between which it goes from silent (a ripple) to fully heard (running up the wall).
const SLOSH_FILL := 4.0
const SLOSH_STILL := 0.02
const SLOSH_STEEP := 0.12



## A thing brought out and shown: held up in view, turned slowly in the light, then put back.
static func show(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var ph := float(absi(hash([seed, "show"])) % 1000) * 0.01
	var pose := func(tt: float, w: float) -> Transform3D:
		var turn := TURN * sin(TAU * tt / TURN_SECS + ph) * w
		var tilt := 0.12 * sin(TAU * tt / (TURN_SECS * 1.7) + ph * 2.0) * w
		return Transform3D(Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, tilt), Vector3.ZERO)
	_lay(act, thing, secs, geo, out, pose)


## A thing brought out and swirled in small circles in the hand, at its pace ([method VerbLaws.stroke_opts]), so what is in it
## swirls and sloshes: the slower the pace, the wider the circle, so what is in it still goes round ([constant SWIRL_TIP]).
static func swirl(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var o := VerbLaws.stroke_opts(act, verb)
	var hz0 := float(o["pace"])
	var hz1 := float(o["pace_to"])
	var work := _work_of(act, secs)
	var r := SWIRL * clampf(float(o["reach"]) / maxf(float((VerbLaws.VERBS[verb]["strokes"] as Dictionary)["reach"]), 1e-4),
		0.4, 2.0)
	# (the push a circle r wide gives at w rad/s is r w^2: wide enough at the pace's middle to lean the surface SWIRL_TIP)
	var w := TAU * maxf((hz0 + hz1) * 0.5, 0.05)
	r = clampf(maxf(r, PropLiquids.GRAVITY * SWIRL_TIP / (w * w)), r, maxf(r, SWIRL_MOST))
	var pose := func(tt: float, w: float) -> Transform3D:
		# (the turn's phase the sum of its pace so far: a pace that eases from one to the other never jumps round)
		var k := clampf(tt / maxf(work, 0.01), 0.0, 1.0)
		var phase := TAU * (hz0 * tt + (hz1 - hz0) * tt * k * 0.5)
		return Transform3D(Basis(), Vector3(cos(phase) - 1.0, 0.0, sin(phase)) * r * w)
	_lay(act, thing, secs, geo, out, pose)


## A thing brought out and tapped in rolls by the other hand's nail ([method HandLayer.taps_on]).
static func tap(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	taps_on(act, thing, secs, geo, out, HeldPiece)


## Where a roll of taps [param tp] lands on held [param thing]: `{each}` - on its side toward the tapping hand, two thirds up it,
## as the hand holds it then - its track laid here, each tap pushing it and tipping it away as the hand gives, and setting what
## is in it going.
static func tap_spot(act: Dictionary, thing: String, geo: Dictionary, out: Dictionary, tp: Dictionary, _work: float,
	_seed: int) -> Dictionary:
	var hits: Array = tp["hits"]
	var box := box_of(geo, thing)
	var lis: Transform3D = geo["listener"]
	# (the tapping hand is the other one: on the side of the hand that does not hold it)
	var side := lis.basis.x * (1.0 if String(act.get("hand", "right")) == "left" else -1.0)
	var spot := Vector3(box.get_center().x, box.position.y + box.size.y * 0.66, box.get_center().z) \
		+ Vector3(side.x, 0.0, side.z).normalized() * minf(box.size.x, box.size.z) * 0.5
	var kicks: Array = []
	for h: Variant in hits:
		kicks.append([float(h["t"]), -Vector3(side.x, 0.0, side.z).normalized() * float(h["speed"])])
	var away := -Vector3(side.x, 0.0, side.z).normalized()
	# (each tap gives the hand holding it: pushed away and its top tipped away, ringing out as a held hand settles)
	var tips_over := Vector3.UP.cross(away).normalized()
	var pose := func(tt: float, _w: float) -> Transform3D:
		var give := 0.0
		for h: Variant in hits:
			var after := tt - float(h["t"])
			if after >= 0.0 and after < TAP_SETTLE * 6.0:
				give += float(h["speed"]) * exp(-after / TAP_SETTLE) * sin(TAU * TAP_HZ * after)
		return Transform3D(Basis(tips_over, give * TAP_TIP), away * give * TAP_GIVE)
	var held := _lay(act, thing, float(out["secs"]), geo, out, pose, kicks)
	var h: Dictionary = (geo.get("held", {}) as Dictionary).get(thing, {})
	return {"on": String(h.get("material", row_of(geo, thing)["material"])), "body": h.get("body"),
		"each": func(t: float) -> Vector3:
			if held.is_empty():
				return lis.origin
			return (held[clampi(int(t * Gesture.RATE), 0, held.size() - 1)] as Transform3D) * spot}


## The box held [param thing]'s make takes as a hand holds it (meters, its own space; [method HandsPart.measure]'s `held`): a
## small one where none stands.
static func box_of(geo: Dictionary, thing: String) -> AABB:
	var h: Dictionary = (geo.get("held", {}) as Dictionary).get(thing, {})
	return h.get("box", AABB(Vector3(-0.04, 0.0, -0.04), Vector3(0.08, 0.1, 0.08)))


## How long act [param act]'s own work lasts in an act [param secs] long: between its coming and its going.
static func _work_of(act: Dictionary, secs: float) -> float:
	return maxf(secs - HandsWork.COME - (0.0 if bool(act["_open"]) else HandsWork.GO), WORK_LEAST)


## Held [param thing] brought from where it rests to where its row shows it, held there as [param pose] has it (a function of the
## work's time and how far the hold is in - 0 at its ends, 1 between - giving the turn and offset from where it is shown), and
## taken back: its track and what is in it sloshing laid in [param out], set going by each of [param kicks] too (`[t, push]`, the
## work's time and m/s). The held part's transforms, a sample each (none where the set has no such thing standing).
static func _lay(act: Dictionary, thing: String, secs: float, geo: Dictionary, out: Dictionary, pose: Callable,
	kicks: Array = []) -> Array:
	var held_row: Dictionary = (geo.get("held", {}) as Dictionary).get(thing, {})
	var role := String(row_of(geo, thing).get("role", thing))
	var rests: Dictionary = geo.get("rests", {})
	if held_row.is_empty() or not rests.has(role):
		return []
	var seed := int(act.get("seed", 1))
	var open := bool(act["_open"])
	var work := _work_of(act, secs)
	var rest: Transform3D = rests[role]
	var upright := Basis(rest.basis.get_rotation_quaternion())
	var shown := Transform3D(upright, held_row["show"])
	var n := maxi(int(work * Gesture.RATE), 2)
	var held: Array = []
	var s := float(absi(hash([seed, "held"])) % 1000) * 0.013
	for i in n:
		var tt := float(i) / Gesture.RATE
		var w := smoothstep(0.0, 0.8, tt) * (1.0 if open else 1.0 - smoothstep(work - 0.8, work, tt))
		var off: Transform3D = pose.call(tt, w)
		var sway := Vector3(sin(0.71 * tt + s) * 0.6 + sin(1.93 * tt + 2.0 * s) * 0.4,
			sin(0.53 * tt + 3.0 * s) * 0.5 + sin(1.61 * tt + s) * 0.3, sin(0.87 * tt + 5.0 * s) * 0.6) * SWAY * w
		held.append(Transform3D(shown.basis * off.basis, shown.origin + off.origin + sway))
	var track := carry(seed, rest, held[0], HandsWork.COME, Vector3(0.0, 0.06, 0.0))
	var lead := track.size()
	track.append_array(held)
	if not open:
		track.append_array(carry(seed + 1, held[n - 1], rest, secs - HandsWork.COME - work, Vector3(0.0, 0.05, 0.0), false))
	out["tracks"][role] = Work.sampled(track)
	var at_kicks: Array = []
	for kk: Variant in kicks:
		at_kicks.append([float(kk[0]) + float(lead) / Gesture.RATE, kk[1]])
	var tips := sloshed(track, at_kicks, box_of(geo, thing))
	out["slosh"] = {role: tips}
	out["ripple"] = {role: at_kicks}
	_heard_slosh(thing, track, tips, geo, out)
	return held


## What is in held [param thing] heard as it sloshes ([param tips], its surface's tip a sample of [param track], as it is drawn),
## where it holds a liquid (its make's, [method HandsPart.sound_of] `wet`): a contact of kind `slosh` - how fast its
## surface moves at the wall (m/s) its speed, how much of it is thrown its force (as much as there is, as its surface steepens:
## a ripple is silent), heard where the vessel is.
static func _heard_slosh(thing: String, track: Array, tips: PackedVector2Array, geo: Dictionary, out: Dictionary) -> void:
	var h: Dictionary = (geo.get("held", {}) as Dictionary).get(thing, {})
	var wet := float(h.get("wet", 0.0))
	if wet <= 0.0 or track.size() < 2 or not out.has("sound"):
		return
	var box := box_of(geo, thing)
	var lis: Transform3D = geo["listener"]
	var r := minf(box.size.x, box.size.z) * RADIUS
	var here := PackedVector3Array()
	var speed := PackedFloat32Array()
	var force := PackedFloat32Array()
	for i in track.size():
		here.append(lis.affine_inverse() * ((track[i] as Transform3D) * box.get_center()))
		var j := maxi(i - 1, 0)
		# (how fast its surface moves at the wall: a swirl's tip goes round at one size, a tap's swells and dies)
		speed.append((tips[i] - tips[j]).length() * r * Gesture.RATE)
		force.append(wet * SLOSH_FILL * smoothstep(SLOSH_STILL, SLOSH_STEEP, tips[i].length()))
	var c := {"kind": "slosh", "on": String(h.get("material", "glass")), "by": "liquid", "lanes": lanes(here, speed, force)}
	if h.get("body") != null:
		c["body"] = h["body"]
	(out["sound"]["contacts"] as Array).append(c)


## What is in a vessel moved along [param track] ([constant Gesture.RATE] a second) doing: its surface's tip, a sample each (the
## way its up leans, radians toward the set's x and z, as [PropLiquids] takes it) - a damped ring at its first sloshing
## mode in a vessel as big as [param box], driven by how the vessel is pushed about (its surface stands square to gravity less the
## push: it rises at the back of the way it is pushed) and set going by each of [param kicks] (`[t, push]`, m/s the way it is
## pushed).
static func sloshed(track: Array, kicks: Array, box: AABB) -> PackedVector2Array:
	var n := track.size()
	var out := PackedVector2Array()
	out.resize(n)
	var w0 := PropLiquids.mode(maxf(minf(box.size.x, box.size.z) * RADIUS, 0.005), maxf(box.size.y * DEPTH, 0.003))
	var dt := 1.0 / Gesture.RATE
	var d := Vector2.ZERO
	var dd := Vector2.ZERO
	var ki := 0
	var order := kicks.duplicate()
	order.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in n:
		var a := Vector2.ZERO
		if i > 0 and i < n - 1:
			var acc := ((track[i + 1] as Transform3D).origin - 2.0 * (track[i] as Transform3D).origin
				+ (track[i - 1] as Transform3D).origin) / (dt * dt)
			a = Vector2(acc.x, acc.z) / PropLiquids.GRAVITY
		while ki < order.size() and float(order[ki][0]) <= float(i) * dt:
			var push: Vector3 = order[ki][1]
			dd += Vector2(push.x, push.z) * TAP_KICK
			ki += 1
		var stepped := PropLiquids.slosh(d, dd, a, w0, dt, DAMP)
		d = stepped[0]
		dd = stepped[1]
		out[i] = d
	return out


## As the work's frame begins at show time [param t] ([param solver] false): what is in each held thing sloshing as the act
## holding it has it ([method sloshed]) - its liquids told how they lean ([PropLiquids], which levels each in its vessel once the
## frame has posed it), any other sloshing surface tipped about where it is held as a ride's is ([RidePart]); level where no act
## holds it.
func work_tick(t: float, solver: bool) -> void:
	var by := hands_work
	if solver or by == null or by.set_of().is_empty():
		return
	var set := by.set_view()
	if _pieces_changed(set):
		_take_pieces(set)
	for p: Piece in _pieces:
		var i := by.holding_act(p.role, t)
		var m: Variant = by.act_made(i)
		if _lane_changed(p, m):
			_take_lane(p, m)
		var x := (t - by.act_t0(i)) * Gesture.RATE
		var lean := p.lean_at(x)
		if p.liquids != null:
			p.liquids.hold(lean, t, p.rings_at(x, t), (p.lean_at(x + 1.0) - lean).length() * Gesture.RATE)
		if not p.tip(lean):
			_pieces_for = null


## Each held thing standing on the set, as a frame reads it: its role, its rig, its liquids, its other sloshing surfaces and the
## lane of the act holding it.
class Piece:
	var role := ""
	var rig: PropRig
	var liquids: PropLiquids = null
	var nodes: Array[Node3D] = []
	var pivots := PackedVector3Array()
	var made: Variant = null           # the motion [member lane] was taken from
	var lane := PackedVector2Array()
	var kicks: Array = []              # its act's taps: `[t, push]`, seconds into the lane and m/s

	## The taps ringing its liquids [param x] samples into its lane, at show time [param t] ([method PropLiquids.hold]'s rings).
	func rings_at(x: float, t: float) -> Array:
		var out: Array = []
		if is_nan(x) or is_inf(x):
			return out
		for kk: Variant in kicks:
			var age := x / Gesture.RATE - float(kk[0])
			var push: Vector3 = kk[1]
			if age >= 0.0 and age <= PropLiquids.RING_LIFE:
				out.append([t - age, -push, push.length()])
		return out

	## The lean its lane has [param x] samples in (none: level).
	func lean_at(x: float) -> Vector2:
		if lane.is_empty() or is_nan(x) or is_inf(x):
			return Vector2.ZERO
		var c := clampf(x, 0.0, float(lane.size() - 1))
		var j := int(c)
		return lane[j].lerp(lane[mini(j + 1, lane.size() - 1)], c - float(j))

	## Its surfaces tipped by [param lean] (radians, the set's x and z) about where each is held, in its rig's own turn; false
	## where one is gone (gathered again).
	func tip(lean: Vector2) -> bool:
		var into := rig.node.transform.basis.orthonormalized().inverse()
		var axis := Vector3(lean.y, 0.0, -lean.x)
		var a := axis.length()
		var rot := Basis((into * (axis / a)).normalized(), a) if a > 1e-7 else Basis.IDENTITY
		for k in nodes.size():
			if not is_instance_valid(nodes[k]):
				return false
			nodes[k].transform = Transform3D(rot, pivots[k] - rot * pivots[k])
		return true


var _pieces: Array[Piece] = []
var _pieces_for: Variant = null          # the set they were gathered from
var _rigs_for: Array = []                # ...and its rigs then


## Whether the set or its rigs are other than the pieces were gathered from.
func _pieces_changed(set: HandsWork.SetView) -> bool:
	if not is_same(_pieces_for, set.geo) or _rigs_for.size() != _pieces.size():
		return true
	for k in _pieces.size():
		if not is_same(_rigs_for[k], set.rigs.get(_pieces[k].role)):
			return true
	return false


## Each held thing standing on set [param set] gathered ([Piece]): its liquids ([PropLiquids], the build's `liquids`) and its
## other sloshing surfaces, [method Props.build]'s `movers` whose `move` is `slosh` and hold no liquid (tipped, a liquid's inside
## would leave the vessel it is cut by).
func _take_pieces(set: HandsWork.SetView) -> void:
	_pieces = []
	_rigs_for = []
	_pieces_for = set.geo
	var things: Dictionary = HandLayer.hands_of(set.geo).get("things", {})
	for k: Variant in things:
		var row: Dictionary = things[k]
		var rig: PropRig = set.rigs.get(String(row.get("role", k))) if String(row.get("kind", "")) == "held" else null
		if rig == null:
			continue
		var p := Piece.new()
		p.role = String(row.get("role", k))
		p.rig = rig
		var wet: Variant = rig.built.get("liquids")
		p.liquids = wet as PropLiquids if wet is PropLiquids and is_instance_valid(wet) and (wet as PropLiquids).any() else null
		for md: Variant in rig.built.get("movers", []):
			if String(((md as Dictionary).get("move", {}) as Dictionary).get("kind", "")) == "slosh" \
				and not (p.liquids != null and p.liquids.holds((md as Dictionary)["node"])):
				p.nodes.append((md as Dictionary)["node"])
				p.pivots.append((md as Dictionary)["pivot"])
		if not p.nodes.is_empty() or p.liquids != null:
			_pieces.append(p)
			_rigs_for.append(rig)


## Whether piece [param p]'s act's motion [param m] is other than its lane was taken from.
func _lane_changed(p: Piece, m: Variant) -> bool:
	return not is_same(p.made, m)


## Piece [param p]'s lane taken from motion [param m] (`slosh`, [method _lay]): none where it has none.
func _take_lane(p: Piece, m: Variant) -> void:
	p.made = m
	var lanes: Variant = (m as Dictionary).get("slosh", {}) if m is Dictionary else {}
	p.lane = (lanes as Dictionary).get(p.role, PackedVector2Array()) if lanes is Dictionary else PackedVector2Array()
	var taps: Variant = (m as Dictionary).get("ripple", {}) if m is Dictionary else {}
	p.kicks = (taps as Dictionary).get(p.role, []) if taps is Dictionary else []
