extends RefCounted
class_name DollBody

## DollBody - the body every paper doll is cut to and posed by (next/animation_study.md), as data: its joints
## (data/dolls/body.json) and its poses (data/dolls/poses.json). A pose is the same for every doll - its joints' turns from
## rest, the hands' drawings, where each hand is put - save where a wrist reaches a landmark of the body: there the arm's
## turns are worked out for that doll's own lengths ([method angles]), so a hand lands on a hip or a chin whatever its build.
## A reaching hand is brought to its landmark by its palm ([method palm]): the middle of its drawing, however the pose turns it.
## A PIECE COMING TOWARD THE CAMERA IS SHORTER: a pose's `near` says how much of its length each such piece shows (an arm brought
## in front of the body), and the piece is drawn squashed along its length ([method squash]), what hangs from it moved with
## its end - so a reach is worked out on the lengths the arm shows, and a hand brought to the lap hangs from an elbow by the
## side rather than one thrown out level with the shoulder.
## A HAND IS LAYERED BY ITS INTENT: a pose says where each hand is put - in front of the body, behind it, or at its side - and
## its arm's pieces are drawn over or under the body for that ([method layer_by], body.json `at`), and for whether the doll's
## clothes drape over its arms ([member Doll.cloak]): no one looks at where it landed.
## Pure: what a doll is - where its joints are at rest ([member Doll.shape]) - is handed in.
##
## Sides are the doll's own: one seen from the front has its left on the screen's right. A pose is written with its gesture on
## its left, and mirrored onto its right ([method flipped]). A turn is degrees from rest, clockwise more on the screen, for a doll
## drawn as it is (a mirrored one turns mirrored).
##
## Test: tests/stage/doll_body_unit.gd.

const BODY_FILE := "res://data/dolls/body.json"
const POSES_FILE := "res://data/dolls/poses.json"
## The least an elbow bends reaching (degrees): an arm at its full reach is never locked straight.
const REACH_BEND := 3.0

static var BODY: Dictionary = _read(BODY_FILE)
static var POSES: Dictionary = (_read(POSES_FILE).get("poses", {}) as Dictionary)
static var JOINTS: Dictionary = (BODY.get("joints", {}) as Dictionary)
## Every joint, parents first.
static var ORDER: PackedStringArray = _order()


## A joint's row field [param field] ([param dflt] where the joint has none).
static func joint(j: String, field: String, dflt: Variant = null) -> Variant:
	return (JOINTS.get(j, {}) as Dictionary).get(field, dflt)


## How far joint [param j] may turn: [param a] held inside its limits.
static func held_in(j: String, a: float) -> float:
	var lim: Variant = joint(j, "limits")
	if not (lim is Array):
		return a
	return clampf(a, float((lim as Array)[0]), float((lim as Array)[1]))


## [param n] on the other side: `_l` and `_r` swapped at its end (an arm, a landmark, a hand); itself where it has no side.
static func mirrored(n: String) -> String:
	if n.ends_with("_l"):
		return n.trim_suffix("_l") + "_r"
	if n.ends_with("_r"):
		return n.trim_suffix("_r") + "_l"
	return n


## Pose [param name]'s row as written, or with its gesture on the doll's right ([param side] "r"): every side swapped and every
## turn the other way. An unknown pose is an error, and standing.
static func row(name: String, side := "l") -> Dictionary:
	if not POSES.has(name):
		push_error("DollBody: no pose '%s'" % name)
		return {}
	var r: Dictionary = POSES[name]
	return flipped(r) if side == "r" else r


## Pose row [param r] mirrored onto the other side.
static func flipped(r: Dictionary) -> Dictionary:
	var out := r.duplicate(true)
	var joints := {}
	for j: Variant in (r.get("joints", {}) as Dictionary):
		joints[mirrored(String(j))] = -float((r["joints"] as Dictionary)[j])
	out["joints"] = joints
	var reach := {}
	for h: Variant in (r.get("reach", {}) as Dictionary):
		var spec: Dictionary = ((r["reach"] as Dictionary)[h] as Dictionary).duplicate()
		spec["to"] = mirrored(String(spec.get("to", "")))
		reach[mirrored(String(h))] = spec
	out["reach"] = reach
	var hands := {}
	for k: Variant in (r.get("hands", {}) as Dictionary):
		hands["r" if String(k) == "l" else "l"] = (r["hands"] as Dictionary)[k]
	out["hands"] = hands
	var near := {}
	for j: Variant in (r.get("near", {}) as Dictionary):
		near[mirrored(String(j))] = (r["near"] as Dictionary)[j]
	out["near"] = near
	var at := {}
	for k: Variant in (r.get("at", {}) as Dictionary):
		at["r" if String(k) == "l" else "l"] = (r["at"] as Dictionary)[k]
	out["at"] = at
	if r.get("stir") is Dictionary:
		var stir: Dictionary = (r["stir"] as Dictionary).duplicate()
		stir["joint"] = mirrored(String(stir.get("joint", "")))
		stir["amp"] = -float(stir.get("amp", 0.0))
		out["stir"] = stir
	return out


## Every joint's turn pose [param name] gives a doll of shape [param shape] ([member Doll.shape]), with its gesture on side
## [param side] ("l" its own left, "r" its right): the pose's turns, a reaching wrist's arm worked out for its lengths, each held
## inside its limits. A joint the pose leaves alone is not in it.
static func angles(name: String, side: String, shape: Dictionary) -> Dictionary:
	var r := row(name, side)
	var out := {}
	for j: Variant in (r.get("joints", {}) as Dictionary):
		out[String(j)] = float((r["joints"] as Dictionary)[j])
	var at: Dictionary = shape.get("at", {})
	var near := nears(name, side)
	for h: Variant in (r.get("reach", {}) as Dictionary):
		var spec: Dictionary = (r["reach"] as Dictionary)[h]
		var fore := String(joint(String(h), "parent", ""))
		var upper := String(joint(fore, "parent", ""))
		if not (at.has(String(h)) and at.has(fore) and at.has(upper)):
			continue
		var target := landmark(String(spec.get("to", "")), shape, out, near)
		if target == Vector2.INF:
			continue
		var by_palm := String(spec.get("by", "palm")) == "palm"
		_reach(out, upper, fore, String(h), target, String(spec.get("bend", "down")), at, near, by_palm)
	for j: Variant in out.keys():
		out[j] = held_in(String(j), float(out[j]))
	return out


## Which drawing each hand shows in pose [param name] on side [param side]: `{hand_l: key, hand_r: key}`, a hand it names.
static func hands(name: String, side: String) -> Dictionary:
	var out := {}
	var h: Dictionary = row(name, side).get("hands", {})
	for k: Variant in h:
		out["hand_" + String(k)] = String(h[k])
	return out


## The hands pose [param name] on side [param side] does something with: `{hand_l: true}`, a hand it names a drawing, a reach or
## an intent for.
static func uses(name: String, side: String) -> Dictionary:
	var r := row(name, side)
	var out := {}
	for k: Variant in (r.get("hands", {}) as Dictionary):
		out["hand_" + String(k)] = true
	for k: Variant in (r.get("at", {}) as Dictionary):
		out["hand_" + String(k)] = true
	for h: Variant in (r.get("reach", {}) as Dictionary):
		out[String(h)] = true
	return out


## Whether pose [param name] is a rest a gesture with one hand leaves the other in (poses.json `keeps`: a hand on a hip).
static func keeps(name: String) -> bool:
	return bool((POSES.get(name, {}) as Dictionary).get("keeps", false))


## Where pose [param name] on side [param side] puts each hand, by intent (body.json `at`): `{hand_l: "front"}`, a hand at its
## side not in it.
static func intents(name: String, side: String) -> Dictionary:
	var out := {}
	var a: Dictionary = row(name, side).get("at", {})
	for k: Variant in a:
		if String(a[k]) != "side":
			out["hand_" + String(k)] = String(a[k])
	return out


## The layer added to joint [param j]'s piece where its hand is put as intent [param intent] says, on a doll whose clothes drape
## over its arms where [param cloaked]: 0 for a piece no arm's.
static func layer_by(j: String, intent: String, cloaked: bool) -> int:
	var k := 0 if j.begins_with("upper_arm") else (1 if j.begins_with("forearm") else (2 if j.begins_with("hand") else -1))
	if k < 0:
		return 0
	var row: Dictionary = (BODY.get("at", {}) as Dictionary).get(intent, (BODY["at"] as Dictionary)["side"])
	return int((row.get("cloaked" if cloaked else "by", [0, 0, 0]) as Array)[k])


## How much of its length each piece pose [param name] brings toward the camera shows, on side [param side]: `{JOINT: share}`,
## a piece it leaves alone not in it.
static func nears(name: String, side: String) -> Dictionary:
	var out := {}
	var n: Dictionary = row(name, side).get("near", {})
	for j: Variant in n:
		out[String(j)] = clampf(float(n[j]), 0.2, 1.0)
	return out


## What carries the points of joint [param j]'s piece at rest to where they are drawn shown [param share] of its length: squashed
## along the way it runs from its own joint (toward the next, else its tip). Nothing where it shows all of it.
static func squash(j: String, at: Dictionary, share: float) -> Transform2D:
	if share >= 1.0 or not at.has(j):
		return Transform2D.IDENTITY
	var nxt := String(joint(j, "next", ""))
	var to: Vector2 = at.get(nxt, at.get(j + "_tip", at[j]))
	var u := (to - (at[j] as Vector2)).normalized()
	if u == Vector2.ZERO:
		return Transform2D.IDENTITY
	var k := share - 1.0
	var basis := Transform2D(Vector2(1.0 + k * u.x * u.x, k * u.x * u.y), Vector2(k * u.x * u.y, 1.0 + k * u.y * u.y),
		Vector2.ZERO)
	return Transform2D(basis.x, basis.y, (at[j] as Vector2) - basis * (at[j] as Vector2))


## What keeps moving while pose [param name] is held on side [param side]: `{joint, amp, rate}`, or {} for nothing.
static func stir(name: String, side: String) -> Dictionary:
	var s: Variant = row(name, side).get("stir")
	return s if s is Dictionary else {}


## Where landmark [param name] (body.json `landmarks`) is on a doll of shape [param shape] turned as [param turns] says (its
## pieces shown [param near] of their lengths): a point between two of its places at rest, moved sideways, carried by its first
## joint's piece. INF for one it has not.
static func landmark(name: String, shape: Dictionary, turns: Dictionary, near := {}) -> Vector2:
	var lm: Variant = (BODY.get("landmarks", {}) as Dictionary).get(name)
	var at: Dictionary = shape.get("at", {})
	if not (lm is Dictionary):
		push_error("DollBody: no landmark '%s'" % name)
		return Vector2.INF
	var d: Dictionary = lm
	var from := String(d.get("from", ""))
	var to := String(d.get("to", ""))
	if not (at.has(from) and at.has(to)):
		return Vector2.INF
	var q := (at[from] as Vector2).lerp(at[to], float(d.get("at", 0.0)))
	if at.has("upper_arm_l") and at.has("upper_arm_r"):
		var across: Vector2 = (at["upper_arm_l"] as Vector2) - (at["upper_arm_r"] as Vector2)
		q += across * 0.5 * float(d.get("side", 0.0))
	return (frames(shape, turns, near).get(from, Transform2D.IDENTITY) as Transform2D) \
		* squash(from, at, float(near.get(from, 1.0))) * q


## Where hand [param hand]'s palm is on a doll of shape [param shape] turned as [param turns] says (its pieces shown [param near]
## of their lengths): halfway from its wrist to the end of its drawing (its wrist where the doll keeps no end, [member
## Doll.shape]).
static func palm(hand: String, shape: Dictionary, turns: Dictionary, near := {}) -> Vector2:
	var at: Dictionary = shape.get("at", {})
	return (frames(shape, turns, near).get(hand, Transform2D.IDENTITY) as Transform2D) \
		* squash(hand, at, float(near.get(hand, 1.0))) * _palm_rest(hand, at)


## Each joint's frame on a doll of shape [param shape] turned as [param turns] says, its pieces shown [param near] of their
## lengths: what carries a point of it from where it is at rest to where it is now, each joint turned about its own place,
## parents first, and set where its parent's piece, squashed, now ends ([method squash]: a piece is drawn by its frame times its
## own squash). A joint the doll has not shares its parent's.
static func frames(shape: Dictionary, turns: Dictionary, near := {}) -> Dictionary:
	var at: Dictionary = shape.get("at", {})
	var out := {}
	for j: String in ORDER:
		var up := String(joint(j, "parent", ""))
		var from: Transform2D = out.get(up, Transform2D.IDENTITY)
		if not at.has(j):
			out[j] = from
			continue
		var p: Vector2 = at[j]
		var moved := squash(up, at, float(near.get(up, 1.0))) * p - p
		var turn := deg_to_rad(float(turns.get(j, 0.0)))
		out[j] = from * Transform2D(0.0, p + moved) * Transform2D(turn, Vector2.ZERO) * Transform2D(0.0, -p)
	return out


# The arm from [param upper] through [param fore] to hand [param hand] turned so its palm is at [param target] (or as near as
# it reaches), the hand held at the turn the pose gives it, its elbow as [param bend] says - "out" from the body, "in" toward
# it, "down" the lower of the two - the other way where that one would turn a joint past its limits and the other would not -
# written into [param turns]. A hand reached [param by_palm] puts its palm there, else its wrist (a hand on a hip hangs past it).
static func _reach(turns: Dictionary, upper: String, fore: String, hand: String, target: Vector2, bend: String,
		at: Dictionary, near := {}, by_palm := true) -> void:
	var f := frames({"at": at}, turns, near)
	var up_of := String(joint(upper, "parent", ""))
	var s: Vector2 = (f.get(upper, Transform2D.IDENTITY) as Transform2D) * (at[upper] as Vector2)
	# the elbow where the upper arm, as much of it as shows, ends; the palm riding the forearm, as much of it as shows, with the
	# hand turned as the pose turns it
	var elbow_rest := squash(upper, at, float(near.get(upper, 1.0))) * (at[fore] as Vector2)
	var l1 := elbow_rest.distance_to(at[upper])
	var w := squash(fore, at, float(near.get(fore, 1.0))) * (at[hand] as Vector2)
	var hand_palm := squash(hand, at, float(near.get(hand, 1.0))) * _palm_rest(hand, at) - (at[hand] as Vector2)
	var palm := w + hand_palm.rotated(deg_to_rad(float(turns.get(hand, 0.0)))) if by_palm else w
	var l2 := palm.distance_to(at[fore])
	if l1 < 1e-3 or l2 < 1e-3:
		return
	var most := sqrt(l1 * l1 + l2 * l2 + 2.0 * l1 * l2 * cos(deg_to_rad(REACH_BEND)))
	var d := clampf(s.distance_to(target), absf(l1 - l2) + 1e-3, most)
	var phi := (target - s).angle()
	var a := acos(clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0))
	# which elbow: the one farther from the body's middle across its shoulders, or nearer
	var mid := s
	var across := Vector2.RIGHT
	if at.has("upper_arm_l") and at.has("upper_arm_r"):
		var ls := (f["upper_arm_l"] as Transform2D) * (at["upper_arm_l"] as Vector2)
		var rs := (f["upper_arm_r"] as Transform2D) * (at["upper_arm_r"] as Vector2)
		mid = (ls + rs) * 0.5
		across = (ls - rs).normalized()
	var u1 := phi + a
	var u2 := phi - a
	var e1 := s + Vector2.from_angle(u1) * l1
	var e2 := s + Vector2.from_angle(u2) * l1
	var asked := u1
	if bend == "down":
		var down := Vector2(-across.y, across.x)
		asked = u1 if (e1 - mid).dot(down) >= (e2 - mid).dot(down) else u2
	else:
		asked = u1 if (absf((e1 - mid).dot(across)) >= absf((e2 - mid).dot(across))) == (bend == "out") else u2
	var other := u2 if asked == u1 else u1
	var wrist := s + Vector2.from_angle(phi) * d
	# a turn is from the way the piece runs at rest, under what its parents turned
	var carried := 0.0
	var j := up_of
	while not j.is_empty():
		carried += float(turns.get(j, 0.0))
		j = String(joint(j, "parent", ""))
	var rest_u := (elbow_rest - (at[upper] as Vector2)).angle()
	var rest_f := (palm - (at[fore] as Vector2)).angle()
	var got := _arm_turns(asked, s, l1, wrist, rest_u, rest_f, carried)
	if not _within(upper, fore, got):
		var alt := _arm_turns(other, s, l1, wrist, rest_u, rest_f, carried)
		if _within(upper, fore, alt):
			got = alt
	turns[upper] = got.x
	turns[fore] = got.y


# The upper arm's and the forearm's turns (degrees) that put the upper arm along [param u] from shoulder [param s] and the
# forearm's palm from that elbow at [param wrist].
static func _arm_turns(u: float, s: Vector2, l1: float, wrist: Vector2, rest_u: float, rest_f: float, carried: float) -> Vector2:
	var elbow := s + Vector2.from_angle(u) * l1
	var fa := (wrist - elbow).angle()
	var tu := wrapf(rad_to_deg(wrapf(u - rest_u, -PI, PI)) - carried, -180.0, 180.0)
	var tf := wrapf(rad_to_deg(wrapf(fa - rest_f, -PI, PI)) - carried - tu, -180.0, 180.0)
	return Vector2(tu, tf)


# Whether turns [param t] (the upper arm's, the forearm's) are inside both joints' limits.
static func _within(upper: String, fore: String, t: Vector2) -> bool:
	return is_equal_approx(held_in(upper, t.x), t.x) and is_equal_approx(held_in(fore, t.y), t.y)


# Where hand [param hand]'s palm is at rest, in [param at] (a doll's places).
static func _palm_rest(hand: String, at: Dictionary) -> Vector2:
	var w: Vector2 = at.get(hand, Vector2.ZERO)
	return w.lerp(at[hand + "_tip"], 0.5) if at.has(hand + "_tip") else w


static func _read(path: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (got is Dictionary):
		push_error("DollBody: %s does not read" % path)
		return {}
	return got


static func _order() -> PackedStringArray:
	var out := PackedStringArray()
	var left: Array = JOINTS.keys()
	while not left.is_empty():
		var moved := false
		for j: Variant in left.duplicate():
			var up := String((JOINTS[j] as Dictionary).get("parent", ""))
			if up.is_empty() or out.has(up):
				out.append(String(j))
				left.erase(j)
				moved = true
		if not moved:
			push_error("DollBody: joints %s hang from no joint" % [left])
			break
	return out
