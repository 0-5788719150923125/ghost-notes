extends RefCounted
class_name PairSurface

## PairSurface - the pair's layer ([constant HandActs.SURFACES] `pair`): two things brought up in both hands and worked against
## each other, a verb's law laid between them ([method on]: one's face rubbed or scratched; [method knock], [method scrape],
## [method tap]). Their box, face and ringing body are the make's, measured ([method HandsPart.measure]'s `block_box`,
## `block_face`): THE TOP OF THE STACK FIRST UP AND LAST DOWN ([method stacked]) and kept off the other wherever a hand carries
## either ([method kept_off]), each held one swayed as the hand holding it does ([method swayed], [method Gesture.held_of]), a
## blow given and sprung back ([method bump_at]), one coming down landing on an edge first ([method landing]). A worker's: pure
## on the act and the set's `geo`.
##
## Test: tests/studio/studio_script_check.gd.

## How long the blocks take to be brought and taken back (s: two hands, one after the other, [constant HANDS_APART] apart).
const COME := 3.0
const GO := 3.0
const HANDS_APART := 0.8
## How far over a block coming down its first edge touches before it lies flat (m, [method landing]).
const LAND_EDGE := 0.004
## How a held block takes a blow from the other ([method bump_at]): how far it gives (m for each meter a second of the blow), how
## fast it springs back (Hz), how soon that dies away (s), and how far it tips about its length as it gives (radians a meter).
const BUMP_DEPTH := 0.008
const BUMP_HZ := 7.0
const BUMP_DIES := 0.09
const BUMP_TIP := 2.5
## How far out from the capsule the blocks are held (m), and how far above it: in front of the windscreen's top, where the chair
## sees them.
const HOLD_OUT := 0.22
const HOLD_UP := 0.045
## How a hand holding a block sways it while it works (m, degrees: [method Gesture.held_of]), and the hair between two blocks'
## faces that meet (m).
const HELD_DRIFT := 0.005
const HELD_TURN := 3.0
const CONTACT := 0.0005
## What keeps one block off the other while a hand carries either ([KeepOut]): worked out this many times a second, how far apart
## they stay (m), and how fast its push rises or falls (m/s).
const KEEP_RATE := 30.0
const PUSH_SPEED := 0.3
const BLOCK_CLEAR := 0.003


## A block's face rubbed or scratched by a hand nobody sees: the top block of the stack brought up, held (nudged by the strokes,
## swayed by the hand holding it), taken back.
static func on(act: Dictionary, verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var open := bool(act["_open"])
	var work := maxf(secs - COME - (0.0 if open else GO), HandActs.WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, HandActs.stroke_opts(act, verb))
	var b: Transform3D = held(act, geo)["b"]
	var bx := box(geo)
	var fc := face(geo)
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var rest: Transform3D = (geo["rests"] as Dictionary)[String(HandActs.pair_of(geo)[0])]
	var tb := HandActs.carry(seed + 2, rest, b, COME, Vector3(0.0, 0.03, 0.0))
	for i in n:
		var tt := float(i) / Gesture.RATE
		var held_b := swayed(String(HandActs.pair_of(geo)[0]), seed, tt, b.translated(b.basis.x * u[i] * 0.04), bx,
			sway_in(tt, work, open))
		tb.append(held_b)
		here[i] = lis.affine_inverse() * (held_b * (fc + Vector3(u[i], 0.0, w[i])))
	if not open:
		tb.append_array(HandActs.carry(seed + 3, tb[tb.size() - 1], rest, GO, Vector3(0.0, 0.03, 0.0), false))
	out["tracks"][String(HandActs.pair_of(geo)[0])] = Work.sampled(tb)
	var lead := int(COME * Gesture.RATE)
	(out["sound"]["contacts"] as Array).append({"kind": verb if verb != "brush" else "brush", "on": "wood",
		"by": HandActs.tool_of(act, String(HandActs.VERBS[verb]["tool"])), "body": body(geo),
		"lanes": HandActs.lanes(HandActs.shift(here, lead), HandActs.shift_f(Gesture.speeds(u, w), lead),
			HandActs.shift_f(g["press"], lead))})


## The two wooden blocks struck together in rolls.
static func knock(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - COME - (0.0 if bool(act["_open"]) else GO), HandActs.WORK_LEAST)
	var o: Dictionary = (HandActs.VERBS["knock"]["taps"] as Dictionary).duplicate()
	o["speed"] = float(o["speed"]) * float((HandActs.PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press",
		1.0))
	var tp := VerbLaws.taps(seed, work, o)
	var hd := held(act, geo)
	var b: Transform3D = hd["b"]
	var a: Transform3D = hd["a"]
	var lift: PackedFloat32Array = tp["lift"]
	var bx := box(geo)
	var open := bool(act["_open"])
	# (the blows first: the blocks are brought to where the first begins and taken back from where the last ends, never jumping)
	var wa: Array = []
	var wb: Array = []
	var hits: Array = tp["hits"]
	for i in lift.size():
		var tt := float(i) / Gesture.RATE
		var w := sway_in(tt, work, open)
		# the held block taking each blow: given a little the way it is struck, sprung back, tipped a touch, and swaying as the
		# hand holding it does - and the striking block, while it is on it, going with it
		var held_b := bump_at(hits, tt, b) * swayed(String(HandActs.pair_of(geo)[1]), seed, tt, b, bx, w)
		# (the striking block stood on the held one as it is now, so the gap between them is the lift and nothing more; off it,
		# its own hand sways it, and none of that is left where it lands)
		var landed := landing(held_b * (b.affine_inverse() * a), held_b, lift[i], edge_at(seed, tt), bx)
		var off := smoothstep(0.0, 0.02, lift[i]) * w
		wa.append(swayed(String(HandActs.pair_of(geo)[0]), seed, tt, landed, bx, off) if off > 0.0 else landed)
		wb.append(held_b)
	var tracks := stacked(seed, geo, wa, wb, open)
	out["tracks"][String(HandActs.pair_of(geo)[0])] = Work.sampled(tracks[0])
	out["tracks"][String(HandActs.pair_of(geo)[1])] = Work.sampled(tracks[1])
	out["come_late"] = {String(HandActs.pair_of(geo)[1]): HANDS_APART}
	out["go_late"] = {String(HandActs.pair_of(geo)[0]): HANDS_APART}
	# (each blow heard where the two meet, as the hands hold them then)
	var fc := face(geo)
	var bd := body(geo)
	for h in tp["hits"]:
		var at_l: Vector3 = lis.affine_inverse() \
			* ((wb[clampi(int(float(h["t"]) * Gesture.RATE), 0, wb.size() - 1)] as Transform3D) * fc)
		(out["sound"]["hits"] as Array).append({"t": float(h["t"]) + COME, "speed": float(h["speed"]), "on": "wood",
			"by": "wood",
			"at": [at_l.x, at_l.y, at_l.z], "body": bd, "body2": bd})


## One wooden block slid along the other.
static func scrape(act: Dictionary, _verb: String, _thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var work := maxf(secs - COME - (0.0 if bool(act["_open"]) else GO), HandActs.WORK_LEAST)
	var g := VerbLaws.strokes(seed, work, HandActs.stroke_opts(act, "scrape"))
	var hd := held(act, geo)
	var b: Transform3D = hd["b"]
	var a: Transform3D = hd["a"]
	var u: PackedFloat32Array = g["u"]
	var w: PackedFloat32Array = g["w"]
	var on_: PackedFloat32Array = g["on"]
	var n := u.size()
	var here := PackedVector3Array()
	here.resize(n)
	var bx := box(geo)
	var fc := face(geo)
	var open := bool(act["_open"])
	# (the strokes first: the blocks are brought to where the first begins and taken back from where the last ends, never jumping)
	var wa: Array = []
	var wb: Array = []
	for i in n:
		var tt := float(i) / Gesture.RATE
		var yaw := 0.05 * Gesture.wave(seed + 9, tt, 3.0, 0.8)
		var slid := Transform3D(a.basis.rotated(b.basis.y.normalized(), yaw), a.origin + b.basis.x * u[i] + b.basis.z * w[i])
		var held_b := swayed(String(HandActs.pair_of(geo)[1]), seed, tt, b, bx, sway_in(tt, work, open))
		# (the sliding block on the held one as it is now: the gap between them is the lift alone)
		var lifted := landing(held_b * (b.affine_inverse() * slid), held_b, (1.0 - on_[i]) * 0.012, edge_at(seed, tt), bx)
		wa.append(lifted)
		wb.append(held_b)
		# (heard where they meet: on the held block's face, under the sliding one)
		here[i] = lis.affine_inverse() * (held_b * (fc + Vector3(u[i], 0.0, w[i])))
	var tracks := stacked(seed, geo, wa, wb, open)
	out["tracks"][String(HandActs.pair_of(geo)[0])] = Work.sampled(tracks[0])
	out["tracks"][String(HandActs.pair_of(geo)[1])] = Work.sampled(tracks[1])
	out["come_late"] = {String(HandActs.pair_of(geo)[1]): HANDS_APART}
	out["go_late"] = {String(HandActs.pair_of(geo)[0]): HANDS_APART}
	var lead := int(COME * Gesture.RATE)
	var bd := body(geo)
	(out["sound"]["contacts"] as Array).append({"kind": "scrape", "on": "wood", "by": "wood", "body": bd, "body2": bd,
		"lanes": HandActs.lanes(HandActs.shift(here, lead), HandActs.shift_f(Gesture.speeds(u, w), lead),
			HandActs.shift_f(g["press"], lead))})


## Tapped in rolls ([method HandActs.taps_on]): the top block of the stack brought up, held while it is tapped (each tap nudging
## it, the hand swaying it), and taken back.
static func tap(act: Dictionary, _verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary) -> void:
	HandActs.taps_on(act, thing, secs, geo, out, PairSurface)


## Where a roll of taps [param tp] lands on the pair, `{body, each}` (`each` where a tap at a time lands, world): the top block
## brought up and held while tapped, its track laid on [param out].
static func tap_spot(act: Dictionary, _thing: String, geo: Dictionary, out: Dictionary, tp: Dictionary, work: float,
	seed: int) -> Dictionary:
	var hits: Array = tp["hits"]
	var lift: PackedFloat32Array = tp["lift"]
	var b: Transform3D = held(act, geo)["b"]
	var bx := box(geo)
	var on_top := face(geo) + Vector3(minf(0.03, bx.size.x * 0.3), 0.0, 0.0)
	var spot := {"body": body(geo)}
	# the top block of the stack brought up, held while it is tapped (each tap nudging it, the hand swaying it), and taken
	# back
	var rest: Transform3D = (geo["rests"] as Dictionary)[String(HandActs.pair_of(geo)[0])]
	var track := HandActs.carry(seed, rest, b, COME, Vector3(0.0, 0.04, 0.0))
	var hb: Array = []
	for i in lift.size():
		var tt := float(i) / Gesture.RATE
		var nudge := 0.0
		for h in hits:
			var since := tt - float(h["t"])
			if since > 0.0 and since < 0.4:
				nudge += float(h["speed"]) * 0.004 * exp(-since / 0.06) * sin(TAU * 11.0 * since)
		hb.append(swayed(String(HandActs.pair_of(geo)[0]), seed, tt, Transform3D(b.basis, b.origin + b.basis.y * -nudge), bx,
			sway_in(tt, work, bool(act["_open"]))))
	track.append_array(hb)
	if not bool(act["_open"]):
		track.append_array(HandActs.carry(seed + 1, hb[hb.size() - 1], rest, GO, Vector3(0.0, 0.04, 0.0), false))
	out["tracks"][String(HandActs.pair_of(geo)[0])] = Work.sampled(track)
	# (each tap heard where it lands on the block as the hand holds it then)
	spot["each"] = func(t: float) -> Vector3: return (hb[clampi(int(t * Gesture.RATE), 0, hb.size() - 1)] as Transform3D) * on_top
	return spot


## Where the blocks are held for [param act]: `b` the one held still, `a` the other above it - in front of the microphone on the
## act's side.
static func held(act: Dictionary, geo: Dictionary) -> Dictionary:
	var lis: Transform3D = geo["listener"]
	var d := HandActs.side_at(String(act.get("side", "back")), 0.0)
	var at := lis * (d * HOLD_OUT + Vector3(0.0, HOLD_UP, 0.0))
	var yaw := atan2(d.x, d.z) * 0.25
	# turned a little and tipped toward the eye, so the chair sees a top and a side, never a flat face
	var basis := lis.basis * Basis(Vector3.UP, yaw + 0.3) * Basis(Vector3.RIGHT, 0.42)
	var b := Transform3D(basis, at)
	# (its underside on the other's face, as tall as the make is)
	var bx := box(geo)
	var a := Transform3D(basis * Basis(Vector3.UP, 0.08), at + basis.y * (bx.end.y - bx.position.y + CONTACT))
	return {"a": a, "b": b}


## The block's box in its own space as a hand holds it ([method HandsPart.measure]'s `block_box`, measured from the make).
static func box(geo: Dictionary) -> AABB:
	return geo.get("block_box", AABB())


## The middle of the block's top face, the face worked and struck (the make's `face` point).
static func face(geo: Dictionary) -> Vector3:
	var bx := box(geo)
	return geo.get("block_face", Vector3(bx.get_center().x, bx.end.y, bx.get_center().z))


## The block as it rings, as big as its make is: a bar its length, width and thickness.
static func body(geo: Dictionary) -> Dictionary:
	var s := box(geo).size
	var bd: Dictionary = (HandActs.row_of(geo, HandActs.pair_thing(geo)).get("body", {"shape": "bar"}) as Dictionary).duplicate()
	bd["size"] = [snappedf(s.x, 0.0001), snappedf(s.z, 0.0001), snappedf(s.y, 0.0001)]
	return bd


## Block [param xf] (its box [param bx]) as the hand holding it sways it at [param t] of an act with [param seed] ([method
## Gesture.held_of], drawn from its own name [param key]), [param w] of the way: about its own middle.
static func swayed(key: String, seed: int, t: float, xf: Transform3D, bx: AABB, w: float) -> Transform3D:
	if w <= 0.0:
		return xf
	return Gesture.held_of(key, seed, t, xf * bx.get_center(), HELD_DRIFT * w, HELD_TURN * w) * xf


## How much of a hand's sway a thing held while it is worked has at [param t] of the work [param work] seconds long: none as it is
## brought and as it is taken back ([param open]: never taken back here), all of it in between.
static func sway_in(t: float, work: float, open: bool) -> float:
	var w := smoothstep(0.0, 0.6, t)
	return w if open else w * smoothstep(0.0, 0.6, work - t)


## The two blocks' tracks round their work ([param wa] the top one's, [param wb] the held one's, a sample each): THE TOP OF THE
## STACK FIRST UP AND LAST DOWN - the top block brought first to above where the other is held and the other brought under it
## after [constant HANDS_APART], and taken back the other way round, the held one first and the top one onto it - so neither
## passes the other on the way; and the top one kept off the other wherever a hand carries either ([KeepOut]). `[track_a,
## track_b]`.
static func stacked(seed: int, geo: Dictionary, wa: Array, wb: Array, open: bool) -> Array:
	var rests: Dictionary = geo["rests"]
	var ta := carry_early(seed, rests[String(HandActs.pair_of(geo)[0])], wa[0], COME, HANDS_APART, Vector3(0.0, 0.05, 0.0))
	var tb := carry_late(seed + 2, rests[String(HandActs.pair_of(geo)[1])], wb[0], COME, HANDS_APART, Vector3(0.0, 0.03, 0.0))
	var work := Vector2i(ta.size(), ta.size() + wa.size())
	ta.append_array(wa)
	tb.append_array(wb)
	if not open:
		tb.append_array(carry_early(seed + 3, wb[wb.size() - 1], rests[String(HandActs.pair_of(geo)[1])], GO, HANDS_APART,
			Vector3(0.0, 0.03, 0.0), false))
		ta.append_array(carry_late(seed + 1, wa[wa.size() - 1], rests[String(HandActs.pair_of(geo)[0])], GO, HANDS_APART,
			Vector3(0.0, 0.05, 0.0), false))
	return [kept_off(ta, tb, box(geo), work), tb]


## Track [param ta] kept [constant BLOCK_CLEAR] off [param tb] (both blocks, box [param bx]) outside the samples [param work]
## (where they meet by design), pushed up - over it ([KeepOut]); [param ta] as it is where they never come near.
static func kept_off(ta: Array, tb: Array, bx: AABB, work: Vector2i) -> Array:
	var n := int(float(ta.size() - 1) / Gesture.RATE * KEEP_RATE) + 1
	var at := func(track: Array, i: int) -> Transform3D:
		return track[clampi(int(round(float(i) / KEEP_RATE * Gesture.RATE)), 0, track.size() - 1)]
	var need := func(i: int, p: Vector3) -> Vector3:
		var j := int(round(float(i) / KEEP_RATE * Gesture.RATE))
		if j >= work.x and j < work.y:
			return Vector3.ZERO
		return KeepOut.box_box((at.call(ta, i) as Transform3D).translated(p), bx, at.call(tb, i), bx, Vector3.UP, BLOCK_CLEAR)
	var push := KeepOut.track(n, KEEP_RATE, need, 0.2, PUSH_SPEED)
	if not KeepOut.moves(push):
		return ta
	for j in ta.size():
		ta[j] = (ta[j] as Transform3D).translated(KeepOut.at(push, KEEP_RATE, float(j) / Gesture.RATE))
	return ta


## Block [param a] coming down onto [param b] from [param lift] meters off it as a hand brings it, never quite level: tipped, the
## edge of its underside at [param edge] (radians round its middle, [method edge_at]) lowest - that edge touches once it is
## within [constant LAND_EDGE] of [param b], and the rest settles flat as the last of the lift goes. [param bx] the block's.
static func landing(a: Transform3D, b: Transform3D, lift: float, edge: float, bx: AABB) -> Transform3D:
	if lift <= 0.0:
		return a
	var up := b.basis.y.normalized()
	var low := maxf(lift - LAND_EDGE, 0.0)
	var a1 := Transform3D(a.basis, a.origin + up * low)
	# the low edge's point on its underside, and the line it tips about there
	var r := Vector3(cos(edge) * bx.size.x * 0.5, 0.0, sin(edge) * bx.size.z * 0.5)
	if r.length() < 1e-5:
		return a1
	var under := Vector3(bx.get_center().x, bx.position.y, bx.get_center().z)
	var pivot := a1 * (under + r)
	var axis := (a1.basis * Vector3(-r.z, 0.0, r.x)).normalized()
	var across := 2.0 * r.length()
	var tip := atan((lift - low) / maxf(across, 1e-4))
	var turn := Basis(axis, tip)
	# (tipped the way that lifts the far side)
	if (turn * (a1.basis * -r)).dot(up) < (a1.basis * -r).dot(up):
		turn = Basis(axis, -tip)
	return Transform3D(turn, pivot - turn * pivot) * a1


## How a held block [param b] is moved at time [param t] by the blows [param hits] (each `{t, speed}`) it has taken: each pressing
## it the way it was struck ([constant BUMP_DEPTH] a meter a second of the blow) and springing back, dying away ([constant
## BUMP_HZ], [constant BUMP_DIES]), tipping it a little about its length - the identity where none is still felt.
static func bump_at(hits: Array, t: float, b: Transform3D) -> Transform3D:
	var give := 0.0
	for h in hits:
		var since := t - float((h as Dictionary)["t"])
		if since >= 0.0 and since < BUMP_DIES * 6.0:
			give += float((h as Dictionary)["speed"]) * BUMP_DEPTH * exp(-since / BUMP_DIES) * sin(TAU * BUMP_HZ * since)
	if absf(give) < 1e-6:
		return Transform3D.IDENTITY
	var down := -b.basis.y.normalized()
	var length := b.basis.x.normalized()
	var tip := Basis(length, give * BUMP_TIP)
	return Transform3D(Basis.IDENTITY, b.origin + down * give) * Transform3D(tip, Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, -b.origin)


## Which edge of a block coming down leads at time [param t] of an act with [param seed]: an angle round its underside, turning
## slowly from one landing to the next.
static func edge_at(seed: int, t: float) -> float:
	return TAU * float(absi(hash([seed, "edge"])) % 1000) / 1000.0 + 2.2 * Gesture.wave(seed + 11, t, 5.0, 2.0)


## [method HandActs.carry] beginning [param late] seconds in, standing at [param from] till then - the second hand coming after
## the first.
static func carry_late(seed: int, from: Transform3D, to: Transform3D, secs: float, late: float, bow: Vector3,
	arriving := true) -> Array:
	var out: Array = []
	for i in int(late * Gesture.RATE):
		out.append(from)
	out.append_array(HandActs.carry(seed, from, to, secs - late, bow, arriving))
	return out


## [method HandActs.carry] done [param early] seconds before [param secs] are up, standing at [param to] after - the first hand
## going before the second.
static func carry_early(seed: int, from: Transform3D, to: Transform3D, secs: float, early: float, bow: Vector3,
	arriving := true) -> Array:
	var out := HandActs.carry(seed, from, to, secs - early, bow, arriving)
	for i in int(early * Gesture.RATE):
		out.append(to)
	return out
