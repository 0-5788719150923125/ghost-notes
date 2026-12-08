extends RefCounted
class_name FigureTake

## FigureTake - one take of an action ([FigureActions]) by one body: the action and a seed, so no two takes move alike and the
## same take is the same every time (next/figures_3d.md). Made once ([method of]) and read by show time ([method at]), so a scrub
## and an export see what the live show sees.
##
## How it is made, the way the Blender test made Karma's:
##   - each key's pose (named, or a pose row written in the key) worked out for this body ([method FigureBody.turns_of]: reaches
##     for its own arms), its hands' fingers curled
##     to their shapes, its turns over the pose's, where its hips go, and its face (data/figures/faces.json; a face lasts until
##     another is set);
##   - VARIED BY THE SEED: each key a little early or late (`vary.time`), each joint's turn at each key by up to its own `vary`
##     (body.json) times the action's `vary.pose` - a turn held from one key to the next varies once, so a planted foot stays
##     planted and a held pose holds;
##   - each joint taking its keys its own `lag` after the hips (times the action's `lag`): the hips lead, the hand and its fingers
##     come last, as a body moves;
##   - carried through its keys on a monotone cubic ([Monotone]): it eases only where it turns, and never overshoots a key;
##   - the chest, head, hands and fingers following through on springs (body.json `spring`, times the action's `spring`), so a
##     sudden stop overshoots and settles;
##   - LIFE under it all (the action's `life`): a breath in the chest, the drift of a body holding still, and the lids' blinks.
## It is baked at [constant RATE] a second over its whole length and read between frames.
##
## Pure: what it is made from is handed in, and nothing here needs the tree. Test: tests/stage/figure_take_unit.gd.

## How many frames a second a take is baked at.
const RATE := 60.0
const FACES_FILE := "res://data/figures/faces.json"
## The face's own channels beside its shapes: how open its lids stand (1 as built) and how far narrowed.
const LIDS := "@lids"
const NARROW := "@narrow"
## A joint's turn from one key to the next smaller than this (degrees) is the same turn held: it varies once.
const HELD := 0.5
## The breath: how long one takes (s), and how far it turns each joint (degrees about x, forward).
const BREATH_SECS := 4.2
const BREATH := {"chest": -0.9, "spine": -0.4, "neck": 0.35, "head": 0.25}
## The drift of a body holding still: how far each joint wanders (degrees), slowly.
const DRIFT := {"hips": 0.35, "chest": 0.4, "neck": 0.5, "head": 1.1, "upper_arm_l": 0.6, "upper_arm_r": 0.6, "hand_l": 0.9,
	"hand_r": 0.9}
## Blinks: how long one takes (s), and how far apart they come (s, between the two).
const BLINK_SECS := 0.16
const BLINK_EVERY := Vector2(2.2, 5.5)
## The joints a take leaves to the face (an eye turns to what it looks at; a lid blinks and the jaw opens by the face's channels).
const LEFT_TO_FACE := ["eye_l", "eye_r", "lid_l", "lid_r", "jaw"]
## Steps a frame a spring is worked out in, and how many takes a process keeps made ([method of]).
const SUB := 4
const KEPT := 12

static var FACES: Dictionary = _faces()
static var _made := {}
static var _lock := Mutex.new()

## How long it runs (s), and how many frames it is baked in.
var length := 0.0
var frames := 0
## The joints it turns, each with its turn a frame (`x, y, z, w`), where the hips go a frame (centimeters), and each face channel
## a frame.
var joints := PackedStringArray()
var face_names := PackedStringArray()
## What in the action named something there is none of, each a line ([method FigureActions.checked]).
var errors: Array = []

var _rot: Array[PackedFloat32Array] = []
var _root := PackedFloat32Array()
var _face: Array[PackedFloat32Array] = []


## The take of [param action] (an action's row) with seed [param seed] for a body at rest as [param rest] ([method
## FigureBody.rest_of]): made the first time it is asked for and kept ([constant KEPT] at most), the same object after.
## How long a take of [param action] can last, whatever its seed and body (s): its last key, as late as a key may slip, its
## slowest joint's lag and its settle - what a show holds the action for.
static func span_of(action: Dictionary) -> float:
	var last := 0.0
	var keys: Array = action.get("keys", []) if action.get("keys") is Array else []
	for k: Variant in keys:
		if k is Dictionary:
			last = maxf(last, float((k as Dictionary).get("t", 0.0)))
	var vary: Dictionary = action.get("vary", {}) if action.get("vary") is Dictionary else {}
	var lag_most := 0.0
	for j: String in FigureBody.ORDER:
		lag_most = maxf(lag_most, float(FigureBody.joint(j, "lag", 0.0)))
	return last + clampf(float(vary.get("time", 0.05)), 0.0, 1.0) * keys.size() \
		+ lag_most * clampf(float(action.get("lag", 1.0)), 0.0, 4.0) + clampf(float(action.get("settle", 0.6)), 0.0, 4.0)


static func of(action: Dictionary, seed: int, rest: Dictionary) -> FigureTake:
	var key := hash([action, seed, rest])
	_lock.lock()
	var got: FigureTake = _made.get(key)
	_lock.unlock()
	if got != null:
		return got
	got = make(action, seed, rest)
	_lock.lock()
	if _made.size() >= KEPT:
		_made.erase(_made.keys()[0])
	_made[key] = got
	_lock.unlock()
	return got


## The take made, as [method of] makes it, never kept.
static func make(action: Dictionary, seed: int, rest: Dictionary) -> FigureTake:
	var take := FigureTake.new()
	take.errors = FigureActions.checked(action)
	var keys: Array = []
	for k: Variant in (action.get("keys", []) as Array if action.get("keys") is Array else []):
		if k is Dictionary and FigureActions.pose_known((k as Dictionary).get("pose")):
			keys.append(k)
	if keys.is_empty() or rest.is_empty():
		return take
	keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.get("t", 0.0)) < float(b.get("t", 0.0)))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, action])
	var vary: Dictionary = action.get("vary", {}) if action.get("vary") is Dictionary else {}
	var vary_pose := clampf(float(vary.get("pose", 1.0)), 0.0, 4.0)
	var vary_time := clampf(float(vary.get("time", 0.05)), 0.0, 1.0)
	var lag_k := clampf(float(action.get("lag", 1.0)), 0.0, 4.0)
	var spring_k := clampf(float(action.get("spring", 1.0)), 0.0, 4.0)
	var life := clampf(float(action.get("life", 1.0)), 0.0, 4.0)
	var settle := clampf(float(action.get("settle", 0.6)), 0.0, 4.0)
	# each key as this body takes it
	var times := PackedFloat32Array()
	var poses: Array[Dictionary] = []
	var roots: Array[Vector3] = []
	var faces: Array[Dictionary] = []
	var face := {}
	for k: Dictionary in keys:
		var got := _key(k, rest)
		times.append(float(k.get("t", 0.0)))
		poses.append(got[0])
		roots.append(got[1])
		if got[2] is Dictionary:
			face = got[2]
		faces.append(face)
	# a little early or late, never out of order
	for i in range(1, times.size()):
		times[i] = maxf(times[i] + rng.randf_range(-vary_time, vary_time), times[i - 1] + 0.04)
	var joints_all := PackedStringArray()
	for j: String in FigureBody.ORDER:
		if rest.has(j) and not LEFT_TO_FACE.has(j):
			joints_all.append(j)
	# each joint's turn varied, a held one once
	for j: String in joints_all:
		var most := float(FigureBody.joint(j, "vary", 0.0)) * vary_pose
		if most <= 0.0:
			continue
		var noise := Quaternion.IDENTITY
		var last := Quaternion.IDENTITY
		for i in poses.size():
			var q: Quaternion = poses[i].get(j, Quaternion.IDENTITY)
			if i == 0 or rad_to_deg(q.angle_to(last)) >= HELD:
				noise = Quaternion.from_euler(Vector3(_wobble(rng, most), _wobble(rng, most), _wobble(rng, most)) * (PI / 180.0))
			last = q
			poses[i][j] = q * noise
	var lag_most := 0.0
	for j: String in joints_all:
		lag_most = maxf(lag_most, float(FigureBody.joint(j, "lag", 0.0)) * lag_k)
	take.length = times[times.size() - 1] + lag_most + settle
	take.frames = int(ceil(take.length * RATE)) + 1
	take.joints = joints_all
	var phase := rng.randf() * TAU
	for j: String in joints_all:
		var lag := float(FigureBody.joint(j, "lag", 0.0)) * lag_k
		var tj := PackedFloat32Array()
		var rv: Array[PackedFloat32Array] = [PackedFloat32Array(), PackedFloat32Array(), PackedFloat32Array()]
		var prev := Quaternion.IDENTITY
		for i in poses.size():
			var q: Quaternion = poses[i].get(j, Quaternion.IDENTITY)
			if i > 0 and q.dot(prev) < 0.0:
				q = -q
			prev = q
			var v := _log(q)
			tj.append(times[i] + lag)
			rv[0].append(v.x)
			rv[1].append(v.y)
			rv[2].append(v.z)
		var ms: Array[PackedFloat32Array] = [Monotone.slopes(tj, rv[0]), Monotone.slopes(tj, rv[1]), Monotone.slopes(tj, rv[2])]
		var spring: Array = FigureBody.joint(j, "spring", []) if FigureBody.joint(j, "spring") is Array else []
		var springs := spring.size() >= 2 and spring_k > 0.0
		var w := TAU * float(spring[0]) / maxf(spring_k, 0.01) if springs else 0.0
		var zeta := float(spring[1]) if springs else 1.0
		var x := Vector3(Monotone.at(tj, rv[0], ms[0], 0.0), Monotone.at(tj, rv[1], ms[1], 0.0),
			Monotone.at(tj, rv[2], ms[2], 0.0))
		var vel := Vector3.ZERO
		var aim_was := x
		var breath := deg_to_rad(float(BREATH.get(j, 0.0))) * life
		var drift := deg_to_rad(float(DRIFT.get(j, 0.0))) * life
		var ph := Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU)
		var out := PackedFloat32Array()
		out.resize(take.frames * 4)
		for f in take.frames:
			var t := float(f) / RATE
			var aim := Vector3(Monotone.at(tj, rv[0], ms[0], t), Monotone.at(tj, rv[1], ms[1], t),
				Monotone.at(tj, rv[2], ms[2], t))
			if springs:
				var dt := 1.0 / (RATE * SUB)
				for s in SUB:
					var goal := aim_was.lerp(aim, float(s + 1) / float(SUB))
					vel += (w * w * (goal - x) - 2.0 * zeta * w * vel) * dt
					x += vel * dt
			else:
				x = aim
			aim_was = aim
			var alive := x
			if breath != 0.0:
				alive.x += breath * sin(TAU * t / BREATH_SECS + phase)
			if drift != 0.0:
				alive.x += drift * (0.6 * sin(TAU * t / 3.7 + ph.x) + 0.4 * sin(TAU * t / 6.1 + ph.y))
				alive.y += drift * (0.6 * sin(TAU * t / 4.3 + ph.y) + 0.4 * sin(TAU * t / 7.3 + ph.z))
			var q := _exp(alive)
			out[f * 4] = q.x
			out[f * 4 + 1] = q.y
			out[f * 4 + 2] = q.z
			out[f * 4 + 3] = q.w
		take._rot.append(out)
	# where the hips go
	var rx := PackedFloat32Array()
	var ry := PackedFloat32Array()
	var rz := PackedFloat32Array()
	for r: Vector3 in roots:
		rx.append(r.x)
		ry.append(r.y)
		rz.append(r.z)
	var mrx := Monotone.slopes(times, rx)
	var mry := Monotone.slopes(times, ry)
	var mrz := Monotone.slopes(times, rz)
	take._root.resize(take.frames * 3)
	for f in take.frames:
		var t := float(f) / RATE
		take._root[f * 3] = Monotone.at(times, rx, mrx, t)
		take._root[f * 3 + 1] = Monotone.at(times, ry, mry, t)
		take._root[f * 3 + 2] = Monotone.at(times, rz, mrz, t)
	# the face: its shapes and lids through their keys, the blinks over them
	var names := {LIDS: true, NARROW: true}
	for fd: Dictionary in faces:
		for n: Variant in fd:
			names[String(n)] = true
	var blinks := PackedFloat32Array()
	var tb := rng.randf_range(0.4, BLINK_EVERY.y)
	while tb < take.length and life > 0.0:
		blinks.append(tb)
		tb += rng.randf_range(BLINK_EVERY.x, BLINK_EVERY.y) / maxf(life, 0.25)
	for n: Variant in names:
		var name := String(n)
		var dflt := 1.0 if name == LIDS else 0.0
		var vs := PackedFloat32Array()
		for fd: Dictionary in faces:
			vs.append(float(fd.get(name, dflt)))
		var ms := Monotone.slopes(times, vs)
		var out := PackedFloat32Array()
		out.resize(take.frames)
		for f in take.frames:
			var t := float(f) / RATE
			var v := Monotone.at(times, vs, ms, t)
			if name == LIDS:
				for b: float in blinks:
					var d := absf(t - b) / (BLINK_SECS * 0.5)
					if d < 1.0:
						v *= d * d * (3.0 - 2.0 * d)
			out[f] = v
		take.face_names.append(name)
		take._face.append(out)
	return take


## Every joint's turn at [param t] seconds into the take (`{joint: Quaternion}`): held at its first frame before 0 and its last
## after its length.
func turns_at(t: float) -> Dictionary:
	var out := {}
	if frames == 0:
		return out
	var x := clampf(t * RATE, 0.0, float(frames - 1))
	var i := int(x)
	var u := x - float(i)
	var i1 := mini(i + 1, frames - 1)
	for k in joints.size():
		var a: PackedFloat32Array = _rot[k]
		var q0 := Quaternion(a[i * 4], a[i * 4 + 1], a[i * 4 + 2], a[i * 4 + 3])
		if u > 0.0001:
			var q1 := Quaternion(a[i1 * 4], a[i1 * 4 + 1], a[i1 * 4 + 2], a[i1 * 4 + 3])
			q0 = q0.slerp(q1, u)
		out[joints[k]] = q0
	return out


## Where the hips have gone from their place at [param t] (centimeters).
func root_at(t: float) -> Vector3:
	if frames == 0:
		return Vector3.ZERO
	var x := clampf(t * RATE, 0.0, float(frames - 1))
	var i := int(x)
	var i1 := mini(i + 1, frames - 1)
	var u := x - float(i)
	var a := Vector3(_root[i * 3], _root[i * 3 + 1], _root[i * 3 + 2])
	var b := Vector3(_root[i1 * 3], _root[i1 * 3 + 1], _root[i1 * 3 + 2])
	return a.lerp(b, u)


## The face at [param t]: each shape's weight, with [constant LIDS] and [constant NARROW].
func face_at(t: float) -> Dictionary:
	var out := {}
	if frames == 0:
		return out
	var x := clampf(t * RATE, 0.0, float(frames - 1))
	var i := int(x)
	var i1 := mini(i + 1, frames - 1)
	var u := x - float(i)
	for k in face_names.size():
		var a: PackedFloat32Array = _face[k]
		out[face_names[k]] = lerpf(a[i], a[i1], u)
	return out


## A face as data/figures/faces.json names one, or shapes weighed ([param v]), as a key's face channels: its shapes with
## [constant LIDS] and [constant NARROW]. {} for none (the face before it holds).
static func face_of(v: Variant) -> Dictionary:
	if v is String:
		var row: Dictionary = FACES.get(String(v), {})
		if row.is_empty():
			return {}
		var out: Dictionary = (row.get("shapes", {}) as Dictionary).duplicate()
		out[LIDS] = float(row.get("lids", 1.0))
		out[NARROW] = float(row.get("narrow", 0.0))
		return out
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[String(k)] = float((v as Dictionary)[k])
		return out
	return {}


# A key as this body takes it: [its turns, where its hips go (centimeters), its face (or null where it sets none)].
static func _key(k: Dictionary, rest: Dictionary) -> Array:
	var side := "r" if String(k.get("side", "l")) == "r" else "l"
	var row := FigureBody.row_in(k.get("pose", "stand"), side)
	var turns := FigureBody.turns_of(row, rest)
	var written: Dictionary = row.get("hands", {}) if row.get("hands") is Dictionary else {}
	var hands := {"hand_l": String(written.get("l", "relaxed")), "hand_r": String(written.get("r", "relaxed"))}
	if k.get("hands") is Dictionary:
		for h: Variant in (k["hands"] as Dictionary):
			hands["hand_" + String(h)] = String((k["hands"] as Dictionary)[h])
	for hand: Variant in hands:
		var shaped := FigureBody.hand_turns(String(hands[hand]), String(hand))
		for j: Variant in shaped:
			if rest.has(j) and not turns.has(j):
				turns[j] = shaped[j]
	if k.get("turn") is Dictionary:
		for j: Variant in (k["turn"] as Dictionary):
			var a: Variant = (k["turn"] as Dictionary)[j]
			if not (a is Array) or (a as Array).size() < 3:
				continue
			var e := Vector3(float(a[0]), float(a[1]), float(a[2]))
			var name := String(j)
			if side == "r":
				name = FigureBody.mirrored(name)
				e = Vector3(e.x, -e.y, -e.z)
			turns[name] = (turns.get(name, Quaternion.IDENTITY) as Quaternion) * Quaternion.from_euler(e * (PI / 180.0))
	var root := FigureBody.v3(row.get("root")) * (FigureBody.tall_of(rest) / FigureBody.WRITTEN_TALL)
	if k.get("root") is Array and (k["root"] as Array).size() >= 3:
		var a: Array = k["root"]
		root += Vector3(float(a[0]), float(a[1]), float(a[2])) * (FigureBody.tall_of(rest) / FigureBody.WRITTEN_TALL)
	if bool(k.get("ground", true)):
		root.y += FigureBody.grounded(rest, turns)
	var face: Variant = null
	if k.has("face"):
		face = face_of(k["face"])
	return [turns, root, face]


# A turn's wobble about one axis, degrees: most often small, never past [param most].
static func _wobble(rng: RandomNumberGenerator, most: float) -> float:
	return clampf(rng.randfn(0.0, most * 0.45), -most, most)


# A turn as a vector along its axis as long as its angle (radians), and back.
static func _log(q: Quaternion) -> Vector3:
	var n := q.normalized()
	var s := Vector3(n.x, n.y, n.z)
	var half := acos(clampf(n.w, -1.0, 1.0))
	var sin_half := sin(half)
	if absf(sin_half) < 0.000001:
		return Vector3.ZERO
	return s / sin_half * (2.0 * half)


static func _exp(v: Vector3) -> Quaternion:
	var a := v.length()
	if a < 0.000001:
		return Quaternion.IDENTITY
	return Quaternion(v / a, a)


static func _faces() -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(FACES_FILE))
	if not (got is Dictionary):
		push_error("FigureTake: %s does not read" % FACES_FILE)
		return {}
	return ((got as Dictionary).get("faces", {}) as Dictionary)
