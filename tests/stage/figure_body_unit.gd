extends "res://tests/unit_case.gd"

## Test for the 3D figure's body and poses ([FigureBody]), on a made figure 165 cm tall facing +z, its own left at +x.
##
## - EVERY JOINT HANGS FROM ONE BEFORE IT ([member FigureBody.ORDER]), and every pose names only joints the body has.
## - A REACHING HAND GETS THERE: arms crossed put each wrist where its `at` says in the turned chest's frame, its elbow toward
##   its `pole`, every piece as long as at rest (CONTROL: at rest the wrist is far from there).
## - A POSE MIRRORS: explaining on its right puts the right wrist at the left one's place across x (CONTROL: on its left, the
##   right arm hangs as built).
## - THE HAND FACES WHERE IT IS TOLD: its fingers run along `along` and its palm faces `palm` (CONTROL: the forearm's own turn,
##   with no palm said, faces it elsewhere).
## - A TALLER FIGURE REACHES FARTHER: the same pose on a figure twice as tall puts the wrist twice as far from its chest.
## - A PLACE OUT OF REACH IS REACHED FOR: the arm straight toward it, never quite locked, never longer than it is.
## - A FIGURE STANDS ON ITS LOWEST KNEE OR FOOT: crouching drops it, kneeling rests it on its knee, the walk's passing drawing
##   stands taller than its stride (CONTROL: standing is not moved).
## - A VIEW IS IN A POSE'S KEY: `walk_1@profile` is that pose in that view, a bare key the first view, and every view's camera
##   is as far from the figure as the first's (CONTROL: an unknown view is the first's camera).
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=figure_body_unit`)

const JOINTS := {
	"hips": [0, 95, 0], "chest": [0, 105, 0], "neck": [0, 140, 0], "head": [0, 150, 0], "head_tip": [0, 165, 0],
	"upper_arm_l": [17, 137, 0], "forearm_l": [19, 110, -1], "hand_l": [20, 85, 0], "hand_l_tip": [20, 67, 1],
	"thigh_l": [9, 92, 0], "shin_l": [10, 50, 0], "foot_l": [10, 8, 0], "foot_l_tip": [10, 1, 14]}

var _fails: Array = []


func _init() -> void:
	var rest := FigureBody.rest_of(JOINTS)

	# EVERY JOINT HANGS FROM ONE BEFORE IT
	var seen := PackedStringArray()
	var hung := true
	for j: String in FigureBody.ORDER:
		var up := String(FigureBody.joint(j, "parent", ""))
		hung = hung and (up.is_empty() or seen.has(up))
		seen.append(j)
	_check(hung and seen.size() == FigureBody.JOINTS.size(), "every joint hangs from one before it (%d joints)" % seen.size())
	var known := true
	for p: Variant in FigureBody.POSES:
		var row: Dictionary = FigureBody.POSES[p]
		for part: String in ["turn", "reach"]:
			for j: Variant in (row.get(part, {}) as Dictionary):
				known = known and FigureBody.JOINTS.has(String(j))
	_check(known, "every pose names only joints the body has")
	_check(rest.has("hand_r_tip") and (rest["upper_arm_r"] as Vector3).is_equal_approx(Vector3(-17, 137, 0)),
		"its right side is its left mirrored")

	# A REACHING HAND GETS THERE
	var turns := FigureBody.pose("crossed", "l", rest)
	var f := FigureBody.frames(rest, turns)
	var chest: Transform3D = f["chest"]
	for hand: String in ["hand_l", "hand_r"]:
		var spec: Dictionary = ((FigureBody.POSES["crossed"] as Dictionary)["reach"] as Dictionary)[hand]
		var want := chest.origin + chest.basis * _v(spec["at"])
		var got: Vector3 = (f[hand] as Transform3D).origin
		var at_rest: Vector3 = rest[hand]
		_check(got.distance_to(want) < 0.05 and at_rest.distance_to(want) > 10.0,
			"crossed: %s's wrist where it says (%.3f cm off; CONTROL at rest %.0f cm off)" % [hand, got.distance_to(want),
			at_rest.distance_to(want)])
		var fore := String(FigureBody.joint(hand, "parent"))
		var upper := String(FigureBody.joint(fore, "parent"))
		var sh: Vector3 = (f[upper] as Transform3D).origin
		var el: Vector3 = (f[fore] as Transform3D).origin
		var lengths := absf(sh.distance_to(el) - (rest[upper] as Vector3).distance_to(rest[fore])) < 0.01 \
			and absf(el.distance_to(got) - (rest[fore] as Vector3).distance_to(rest[hand])) < 0.01
		var axis := (got - sh).normalized()
		var out := el - sh - axis * (el - sh).dot(axis)
		_check(lengths and out.dot(chest.basis * _v(spec["pole"])) > 0.0,
			"crossed: %s's arm as long as at rest, its elbow toward its pole" % hand)

	# A POSE MIRRORS
	var fl := FigureBody.frames(rest, FigureBody.pose("explain", "l", rest))
	var fr := FigureBody.frames(rest, FigureBody.pose("explain", "r", rest))
	var wl: Vector3 = (fl["hand_l"] as Transform3D).origin
	var wr: Vector3 = (fr["hand_r"] as Transform3D).origin
	_check(wr.is_equal_approx(Vector3(-wl.x, wl.y, wl.z)), "explaining on its right mirrors its left (%s / %s)" % [wl, wr])
	_check(FigureBody.hands("explain", "r") == {"hand_l": "relaxed", "hand_r": "open"},
		"on its right, its right hand is the open one")
	var hangs: Vector3 = (fl["hand_r"] as Transform3D).origin
	var hung_at: Vector3 = (fl["chest"] as Transform3D).origin + (fl["chest"] as Transform3D).basis * ((rest["hand_r"] as Vector3)
		- (rest["chest"] as Vector3))
	_check(hangs.distance_to(hung_at) < 0.05, "CONTROL: on its left, the right arm hangs as built")

	# THE HAND FACES WHERE IT IS TOLD
	var spec_e: Dictionary = ((FigureBody.POSES["explain"] as Dictionary)["reach"] as Dictionary)["hand_l"]
	var b: Basis = (fl["chest"] as Transform3D).basis
	var along := (b * _v(spec_e["along"])).normalized()
	var palm_said := b * _v(spec_e["palm"])
	var palm_want := (palm_said - along * palm_said.dot(along)).normalized()
	var hand_b: Basis = (fl["hand_l"] as Transform3D).basis
	var fingers := (hand_b * ((rest["hand_l_tip"] as Vector3) - (rest["hand_l"] as Vector3))).normalized()
	var palm := hand_b * Vector3(-1, 0, 0)
	_check(fingers.dot(along) > 0.999 and palm.dot(palm_want) > 0.999,
		"explaining: fingers along %s, palm toward %s (%.3f, %.3f)" % [along, palm_want, fingers.dot(along), palm.dot(palm_want)])
	var fore_b: Basis = (fl["forearm_l"] as Transform3D).basis
	_check((fore_b * Vector3(-1, 0, 0)).dot(palm_want) < 0.99, "CONTROL: the forearm's own turn faces the palm elsewhere")

	# A TALLER FIGURE REACHES FARTHER
	var tall := {}
	for k: Variant in rest:
		tall[k] = (rest[k] as Vector3) * 2.0
	var ft := FigureBody.frames(tall, FigureBody.pose("explain", "l", tall))
	var reach := wl - (fl["chest"] as Transform3D).origin
	var reach_tall: Vector3 = (ft["hand_l"] as Transform3D).origin - (ft["chest"] as Transform3D).origin
	_check(reach_tall.is_equal_approx(reach * 2.0), "twice as tall, twice as far (%s / %s)" % [reach, reach_tall])

	# A PLACE OUT OF REACH IS REACHED FOR
	var got := FigureBody.bend(Vector3.ZERO, Vector3(0, 0, 200), 27.0, 25.0, Vector3(0, -1, 0))
	var wrist: Vector3 = got[1]
	var elbow: Vector3 = got[0]
	_check(wrist.normalized().is_equal_approx(Vector3(0, 0, 1)) and absf(wrist.length() - 52.0 * FigureBody.REACH_MOST) < 0.01
		and absf(elbow.length() - 27.0) < 0.01 and elbow.y < 0.0,
		"out of reach: straight toward it, %.2f of 52 cm, its elbow a hair toward its pole" % wrist.length())

	# A FIGURE STANDS ON ITS LOWEST KNEE OR FOOT
	var crouch := FigureBody.frames(rest, FigureBody.pose("crouch", "l", rest))
	var drop := FigureBody.grounded(rest, FigureBody.pose("crouch", "l", rest))
	var low := INF
	for j: String in FigureBody.STANDS_ON:
		if crouch.has(j):
			low = minf(low, (crouch[j] as Transform3D).origin.y + drop)
	_check(drop < -20.0 and absf(low - 1.0) < 0.01, "crouching drops it %.0f cm, its lowest point on the ground (%.2f)"
		% [drop, low])
	var kneel := FigureBody.frames(rest, FigureBody.pose("kneel", "l", rest))
	var up := FigureBody.grounded(rest, FigureBody.pose("kneel", "l", rest))
	_check(absf((kneel["shin_l"] as Transform3D).origin.y + up - 1.0) < 0.01, "kneeling rests on its left knee")
	_check(FigureBody.grounded(rest, FigureBody.pose("walk_2", "l", rest)) > FigureBody.grounded(rest,
		FigureBody.pose("walk_1", "l", rest)) + 1.0, "the walk's passing drawing stands taller than its stride")
	_check(absf(FigureBody.grounded(rest, FigureBody.pose("stand", "l", rest))) < 0.001, "CONTROL: standing is not moved")

	# A VIEW IS IN A POSE'S KEY
	_check(FigureBody.pose_of("walk_1@profile") == "walk_1" and FigureBody.view_of("walk_1@profile") == "profile"
		and FigureBody.view_of("walk_1") == FigureBody.FIRST_VIEW and FigureBody.key_of("walk_1", FigureBody.FIRST_VIEW)
			== "walk_1"
		and FigureBody.key_of("walk_1", "low") == "walk_1@low", "a view is in a pose's key, a bare key the first view")
	var first: Array = FigureBody.view_camera(FigureBody.FIRST_VIEW, 165.0, 400.0)
	var far := true
	for v: Variant in FigureBody.VIEWS:
		var cam: Array = FigureBody.view_camera(String(v), 165.0, 400.0)
		far = far and absf((cam[0] as Vector3).distance_to(cam[1]) - 400.0) < 0.01
	var under: Array = FigureBody.view_camera("low", 165.0, 400.0)
	_check(far and (under[0] as Vector3).y < (under[1] as Vector3).y and (first[0] as Vector3).x > 0.0,
		"every view's camera is as far as the first's; from below is below what it looks at")
	_check((FigureBody.view_camera("nowhere", 165.0, 400.0)[0] as Vector3).is_equal_approx(first[0]),
		"CONTROL: an unknown view is the first's camera")

	quit(1 if not _fails.is_empty() else 0)


func _v(a: Variant) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails.append(what)
