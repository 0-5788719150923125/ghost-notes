extends RefCounted
class_name FigureBody

## FigureBody - the body every 3D figure is built on and posed by (next/animation_study.md), as data: its joints
## (data/figures/body.json) and its poses (data/figures/poses.json). A pose is the same for every figure - its joints' turns from
## rest, the hands' shapes - save where a hand reaches a place: there the arm is worked out in three dimensions for that figure's
## own lengths ([method bend]), its elbow pointing where the pose says, and its hand turned to face where the pose says. Depth
## is the renderer's: an arm crossed in front of the body is in front of it, with no layer to choose.
## Pure: where a figure's joints are at rest ([method rest_of]) is handed in.
##
## A figure faces +z with its own left at +x, centimeters, its feet on y = 0. A turn is a Quaternion from a joint's rest, in its
## parent's frame; every joint's rest frame is the figure's own axes, so a pose written for one figure suits every other. A pose
## is written with its gesture on its left and mirrored onto its right ([method flipped]). A posed figure stands on the lowest of
## its knees and feet ([method grounded]). A key pose is seen from one of its VIEWS (data/figures/views.json, [method
## view_camera]), named in its key after an `@` ([method key_of]).
##
## Test: tests/stage/figure_body_unit.gd.

const BODY_FILE := "res://data/figures/body.json"
const POSES_FILE := "res://data/figures/poses.json"
const VIEWS_FILE := "res://data/figures/views.json"
const HANDS_FILE := "res://data/figures/hands.json"
## A hand's fingers, the thumb first, each three joints (`index_1_l` its knuckle), and how far each fans with a shape's `spread`.
const FINGERS := {"thumb": 0.0, "index": -1.0, "middle": -0.35, "ring": 0.35, "little": 1.0}
## The view a pose's key names when it names none, and what parts a view from a pose in a key.
const FIRST_VIEW := "three_quarter"
const VIEW_MARK := "@"
## The height a pose's distances are written for (centimeters): a figure of another height has them scaled to its own.
const WRITTEN_TALL := 165.0
## The most of its length a limb reaches: never locked straight.
const REACH_MOST := 0.995
## The joints a figure stands on: the lowest of its knees and feet touches the ground, whatever its pose.
const STANDS_ON := ["shin_l", "shin_r", "foot_l", "foot_r", "foot_l_tip", "foot_r_tip", "toes_l", "toes_r", "toes_l_tip",
	"toes_r_tip"]
## The joint a reach's `at` is written in where it names no `from`.
const REACH_FROM := "chest"

static var BODY: Dictionary = _read(BODY_FILE)
static var POSES: Dictionary = (_read(POSES_FILE).get("poses", {}) as Dictionary)
static var JOINTS: Dictionary = (BODY.get("joints", {}) as Dictionary)
## The class of body these joints are (body.json `class`): what a kept pose or action is written for.
static var CLASS: String = String(BODY.get("class", "humanoid"))
static var VIEWS: Dictionary = (_read(VIEWS_FILE).get("views", {}) as Dictionary)
static var HANDS: Dictionary = (_read(HANDS_FILE).get("shapes", {}) as Dictionary)
## Every joint, parents first.
static var ORDER: PackedStringArray = _order()


## A joint's row field [param field] ([param dflt] where the joint has none).
static func joint(j: String, field: String, dflt: Variant = null) -> Variant:
	return (JOINTS.get(j, {}) as Dictionary).get(field, dflt)


## The joint [param j] hangs from on a figure at rest as [param rest]: its parent, or where the figure lacks that one the nearest
## joint above it that it has; "" for its root.
static func parent_in(j: String, rest: Dictionary) -> String:
	var up := String(joint(j, "parent", ""))
	while not up.is_empty() and not rest.has(up):
		up = String(joint(up, "parent", ""))
	return up


## Where joint [param j]'s piece runs to on a figure at rest as [param rest]: its `next`, or where the figure lacks that one the
## next along it that it has; "" where it runs to its tip.
static func next_in(j: String, rest: Dictionary) -> String:
	var n := String(joint(j, "next", ""))
	while not n.is_empty() and not rest.has(n):
		n = String(joint(n, "next", ""))
	return n


## [param n] on the other side: `_l` and `_r` swapped at its end; itself where it has no side.
static func mirrored(n: String) -> String:
	if n.ends_with("_l"):
		return n.trim_suffix("_l") + "_r"
	if n.ends_with("_r"):
		return n.trim_suffix("_r") + "_l"
	return n


## Where each joint and tip is at rest: [param joints] the figure's own (figure.json `joints`: its middle and its left side,
## `[x, y, z]` centimeters; a tip is `NAME_tip`), its right side its left mirrored where it does not say.
static func rest_of(joints: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in joints:
		var a: Variant = joints[k]
		if a is Array and (a as Array).size() >= 3:
			out[String(k)] = Vector3(float(a[0]), float(a[1]), float(a[2]))
	for k: Variant in out.keys():
		var m := mirrored(String(k).trim_suffix("_tip")) + ("_tip" if String(k).ends_with("_tip") else "")
		if m != String(k) and not out.has(m):
			var v: Vector3 = out[k]
			out[m] = Vector3(-v.x, v.y, v.z)
	return out


## How tall a figure at rest as [param rest] is (centimeters): its highest point over its feet.
static func tall_of(rest: Dictionary) -> float:
	var top := 0.0
	for v: Variant in rest.values():
		top = maxf(top, (v as Vector3).y)
	return top


## The pose a key names ([constant VIEW_MARK] parts it from its view): `walk_1@profile` is `walk_1`.
static func pose_of(key: String) -> String:
	return key.get_slice(VIEW_MARK, 0)


## The view a key names: what follows [constant VIEW_MARK], else [constant FIRST_VIEW].
static func view_of(key: String) -> String:
	return key.get_slice(VIEW_MARK, 1) if key.contains(VIEW_MARK) else FIRST_VIEW


## The key of pose [param pose] seen from view [param view]: the pose alone in [constant FIRST_VIEW].
static func key_of(pose: String, view: String) -> String:
	return pose if view.is_empty() or view == FIRST_VIEW else pose + VIEW_MARK + view


## Where a camera [param dist] from a figure [param tall] high (any unit) stands for view [param view] (a row of [member VIEWS]),
## and the point it looks at: `[eye, look]`.
static func view_camera(view: String, tall: float, dist: float) -> Array:
	var v: Dictionary = VIEWS.get(view, VIEWS.get(FIRST_VIEW, {}))
	return turned_camera(float(v.get("yaw", 28.0)), float(v.get("pitch", 0.0)), float(v.get("look", 0.52)), tall, dist)


## Where a camera stands and looks at a figure [param tall] meters tall from [param dist] meters, [param yaw] degrees round
## toward its own left and [param pitch] above, looking at [param look] of its height: [eye, the point looked at].
static func turned_camera(yaw: float, pitch: float, look: float, tall: float, dist: float) -> Array:
	var y := deg_to_rad(yaw)
	var p := deg_to_rad(pitch)
	var at := Vector3(0, look * tall, 0)
	return [at + Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p)) * dist, at]


## How far a figure at rest as [param rest] is raised (centimeters, below zero lowered) when turned as [param turns], so the
## lowest of its knees and feet ([constant STANDS_ON]) is as low as at rest: a crouch drops, a kneel rests on its knee.
static func grounded(rest: Dictionary, turns: Dictionary) -> float:
	var f := frames(rest, turns)
	var at_rest := INF
	var posed := INF
	for j: String in STANDS_ON:
		if rest.has(j) and f.has(j):
			at_rest = minf(at_rest, (rest[j] as Vector3).y)
			posed = minf(posed, (f[j] as Transform3D).origin.y)
	return 0.0 if is_inf(posed) else at_rest - posed


## Pose [param name]'s row as written, or with its gesture on the figure's right ([param side] "r"); a row `like` another takes
## that one's turns, reaches and hands, its own written over them. An unknown pose is an error, and standing.
static func row(name: String, side := "l") -> Dictionary:
	var r: Dictionary = POSES.get(name, {})
	if r.is_empty():
		r = FigurePoses.row_of(name)
		if r.is_empty():
			push_error("FigureBody: no pose '%s'" % name)
			return {}
		return flipped(r) if side == "r" else r
	var like := String(r.get("like", ""))
	if not like.is_empty() and like != name and POSES.has(like) and not (POSES[like] as Dictionary).has("like"):
		var base: Dictionary = (POSES[like] as Dictionary).duplicate(true)
		base.merge(r, true)
		base.erase("like")
		r = base
	return flipped(r) if side == "r" else r


## How much of a figure key pose [param pose] shows: `waist` (its head to its hips, close) where its row says, else "" (the whole
## figure).
static func frame_of(pose: String) -> String:
	return String((POSES.get(pose_of(pose), {}) as Dictionary).get("frame", ""))


## Where pose [param name] (on side [param side]) moves a figure at rest as [param rest] from its place: its `root`, centimeters,
## written for a body [constant WRITTEN_TALL] tall and scaled to this one's; zero where it says none (its standing is
## [method grounded]'s).
static func root_of(name: String, side: String, rest: Dictionary) -> Vector3:
	var r := row(name, side)
	return v3(r.get("root")) * (tall_of(rest) / WRITTEN_TALL)


## Whether a pose named [param name] is shipped or kept ([FigurePoses]): only looked up, nothing said.
static func has_pose(name: String) -> bool:
	return POSES.has(name) or not FigurePoses.row_of(name).is_empty()


## Pose row [param r] mirrored onto the other side: every side swapped, every place and way across x, every turn about y and z
## the other way.
static func flipped(r: Dictionary) -> Dictionary:
	var out := r.duplicate(true)
	if r.get("root") is Array and (r["root"] as Array).size() >= 3:
		var a: Array = r["root"]
		out["root"] = [-float(a[0]), float(a[1]), float(a[2])]
	var turn := {}
	for j: Variant in (r.get("turn", {}) as Dictionary):
		var a: Array = (r["turn"] as Dictionary)[j]
		turn[mirrored(String(j))] = [float(a[0]), -float(a[1]), -float(a[2])]
	out["turn"] = turn
	var reach := {}
	for h: Variant in (r.get("reach", {}) as Dictionary):
		var spec: Dictionary = ((r["reach"] as Dictionary)[h] as Dictionary).duplicate()
		for k: String in ["at", "pole", "palm", "along"]:
			if spec.get(k) is Array:
				var a: Array = spec[k]
				spec[k] = [-float(a[0]), float(a[1]), float(a[2])]
		if spec.has("from"):
			spec["from"] = mirrored(String(spec["from"]))
		reach[mirrored(String(h))] = spec
	out["reach"] = reach
	var hands := {}
	for k: Variant in (r.get("hands", {}) as Dictionary):
		hands["r" if String(k) == "l" else "l"] = (r["hands"] as Dictionary)[k]
	out["hands"] = hands
	return out


## Which shape each hand takes in pose [param name] on side [param side]: `{hand_l: shape, hand_r: shape}`, relaxed where it
## says none.
static func hands(name: String, side: String) -> Dictionary:
	var h: Dictionary = row(name, side).get("hands", {})
	return {"hand_l": String(h.get("l", "relaxed")), "hand_r": String(h.get("r", "relaxed"))}


## Each finger joint's turn for hand [param hand] (`hand_l`, `hand_r`) taking shape [param shape] (a row of
## data/figures/hands.json): its curl toward the palm, the thumb's across it, the knuckles fanned by its `spread`. Written for the
## left hand; the right's is its mirror, every turn about y and z the other way. An unknown shape is an error, and relaxed.
static func hand_turns(shape: String, hand: String) -> Dictionary:
	if not HANDS.has(shape):
		push_error("FigureBody: no hand shape '%s'" % shape)
		shape = "relaxed"
	var row: Dictionary = HANDS.get(shape, {})
	var curls: Dictionary = row.get("curl", {})
	var spread := float(row.get("spread", 0.0))
	var side := "_r" if hand.ends_with("_r") else "_l"
	var m := -1.0 if side == "_r" else 1.0
	var out := {}
	for f: String in FINGERS:
		var c: Array = curls.get(f, [0, 0, 0])
		for k in 3:
			var deg := float(c[k]) if k < c.size() else 0.0
			var e := Vector3(0, -deg * m, 0) if f == "thumb" else Vector3(0, 0, -deg * m)
			if k == 0:
				e.x = spread * float(FINGERS[f])
			out["%s_%d%s" % [f, k + 1, side]] = Quaternion.from_euler(e * (PI / 180.0))
	return out


## Every joint's turn pose [param name] gives a figure at rest as [param rest] ([method rest_of]), with its gesture on side
## [param side]: the pose's turns, then each reaching arm worked out for its lengths - its wrist where `at` says, its elbow toward
## `pole`, its hand facing `palm`. A joint the pose leaves alone is not in it.
static func pose(name: String, side: String, rest: Dictionary) -> Dictionary:
	return turns_of(row(name, side), rest)


## A pose given as a name ([method row]) or a row written in place ([param p]: `{turn, reach, hands, root}`), on side
## [param side]: its row, mirrored for the right.
static func row_in(p: Variant, side := "l") -> Dictionary:
	if p is Dictionary:
		return flipped(p as Dictionary) if side == "r" else (p as Dictionary)
	return row(String(p), side)


## Pose row [param r]'s turns on a figure at rest as [param rest], as [method pose] gives a named pose's.
static func turns_of(r: Dictionary, rest: Dictionary) -> Dictionary:
	var turns := {}
	for j: Variant in (r.get("turn", {}) as Dictionary):
		var a: Array = (r["turn"] as Dictionary)[j]
		var e := Vector3(float(a[0]), float(a[1]), float(a[2]))
		turns[String(j)] = Quaternion.from_euler(Vector3(deg_to_rad(e.x), deg_to_rad(e.y), deg_to_rad(e.z)))
	var k := tall_of(rest) / WRITTEN_TALL
	for h: Variant in (r.get("reach", {}) as Dictionary):
		var spec: Dictionary = (r["reach"] as Dictionary)[h]
		var hand := String(h)
		var fore := String(joint(hand, "parent", ""))
		var upper := String(joint(fore, "parent", ""))
		var body := parent_in(upper, rest)
		if not (rest.has(hand) and rest.has(fore) and rest.has(upper)) or body.is_empty():
			continue
		var f := frames(rest, turns)
		var from := String(spec.get("from", REACH_FROM))
		var frame: Transform3D = f[from if f.has(from) else body]
		var target := frame.origin + frame.basis * (v3(spec.get("at")) * k)
		var pole := frame.basis * v3(spec.get("pole"), Vector3(0, -1, 0))
		var shoulder: Vector3 = (f[upper] as Transform3D).origin
		var at_upper: Vector3 = rest[upper]
		var at_fore: Vector3 = rest[fore]
		var at_hand: Vector3 = rest[hand]
		var got := bend(shoulder, target, at_upper.distance_to(at_fore), at_fore.distance_to(at_hand), pole)
		var elbow: Vector3 = got[0]
		var wrist: Vector3 = got[1]
		var rest_bend := v3(joint(upper, "bend"), Vector3(0, 0, -1))
		var g_upper := aim(at_fore - at_upper, rest_bend, elbow - shoulder, pole)
		var g_fore := aim(at_hand - at_fore, rest_bend, wrist - elbow, pole)
		var g_hand := g_fore
		if spec.get("palm") is Array:
			var along := frame.basis * v3(spec.get("along"), (wrist - elbow).normalized())
			var rest_tip: Vector3 = rest.get(hand + "_tip", at_hand + Vector3(0, -1, 0))
			var rest_palm := Vector3(-1, 0, 0) if hand.ends_with("_l") else Vector3(1, 0, 0)
			g_hand = aim(rest_tip - at_hand, rest_palm, along, frame.basis * v3(spec.get("palm")))
		var g_body: Basis = (f[body] as Transform3D).basis
		turns[upper] = (g_body.inverse() * g_upper).get_rotation_quaternion()
		turns[fore] = (g_upper.inverse() * g_fore).get_rotation_quaternion()
		turns[hand] = (g_fore.inverse() * g_hand).get_rotation_quaternion()
	return turns


## Each joint's frame on a figure at rest as [param rest], turned as [param turns] says: its place and the way its axes now
## point, each joint turned about its own place, parents first. A tip's frame is its joint's, at the tip.
static func frames(rest: Dictionary, turns: Dictionary) -> Dictionary:
	var out := {}
	for j: String in ORDER:
		if not rest.has(j):
			continue
		var up := parent_in(j, rest)
		var q: Quaternion = turns.get(j, Quaternion.IDENTITY)
		if up.is_empty() or not out.has(up):
			out[j] = Transform3D(Basis(q), rest[j])
			continue
		var p: Transform3D = out[up]
		out[j] = Transform3D(p.basis * Basis(q), p.origin + p.basis * ((rest[j] as Vector3) - (rest[up] as Vector3)))
	for j: String in ORDER:
		if rest.has(j + "_tip") and out.has(j):
			var t: Transform3D = out[j]
			out[j + "_tip"] = Transform3D(t.basis, t.origin + t.basis * ((rest[j + "_tip"] as Vector3) - (rest[j] as Vector3)))
	return out


## A limb of two pieces [param a] and [param b] long from [param root] reaching for [param target], its middle joint toward
## [param pole]: [middle joint, end] - the end at the target, or as far toward it as the limb reaches (never quite straight, no
## nearer than its pieces fold).
static func bend(root: Vector3, target: Vector3, a: float, b: float, pole: Vector3) -> Array:
	var d := target - root
	var dist := d.length()
	var u := d / dist if dist > 0.0001 else Vector3(0, -1, 0)
	var dd := clampf(dist, absf(a - b) + 0.01, (a + b) * REACH_MOST)
	var cos_a := clampf((a * a + dd * dd - b * b) / (2.0 * a * dd), -1.0, 1.0)
	var v := pole - u * pole.dot(u)
	if v.length() < 0.0001:
		v = u.cross(Vector3(1, 0, 0)) if absf(u.x) < 0.9 else u.cross(Vector3(0, 0, 1))
	v = v.normalized()
	return [root + u * a * cos_a + v * a * sqrt(1.0 - cos_a * cos_a), root + u * dd]


## The turn that carries a piece running along [param rest_dir] at rest, with [param rest_side] (any way across it) toward its
## bend, onto one running along [param dir] with that side toward [param side].
static func aim(rest_dir: Vector3, rest_side: Vector3, dir: Vector3, side: Vector3) -> Basis:
	return _frame(dir, side) * _frame(rest_dir, rest_side).inverse()


# An orthonormal frame whose y runs along [param dir] and whose x is toward [param side] (across it).
static func _frame(dir: Vector3, side: Vector3) -> Basis:
	var y := dir.normalized()
	var x := side - y * side.dot(y)
	if x.length() < 0.0001:
		x = y.cross(Vector3(0, 0, 1)) if absf(y.z) < 0.9 else y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	return Basis(x, y, x.cross(y))


## A pair written as `[a, b]` ([param a]), [param dflt] where it is none: a span, a range, a height and a length. A pair
## read by [method v3] is none.
static func v2(a: Variant, dflt := Vector2.ZERO) -> Vector2:
	if a is Array and (a as Array).size() >= 2:
		return Vector2(float(a[0]), float(a[1]))
	return dflt


## A place or way written as `[x, y, z]` ([param a]), [param dflt] where it is none.
static func v3(a: Variant, dflt := Vector3.ZERO) -> Vector3:
	if a is Array and (a as Array).size() >= 3:
		return Vector3(float(a[0]), float(a[1]), float(a[2]))
	return dflt


static func _read(path: String) -> Dictionary:
	var got: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (got is Dictionary):
		push_error("FigureBody: %s does not read" % path)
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
			push_error("FigureBody: joints %s hang from no joint" % [left])
			break
	return out
