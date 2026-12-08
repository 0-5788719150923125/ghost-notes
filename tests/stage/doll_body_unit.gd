extends "res://tests/unit_case.gd"

## Test for the paper doll's body and poses ([DollBody]), on a made doll: its joints' places at rest, the hips at the origin,
## its own left on the screen's right, arms hanging.
##
## - EVERY JOINT HANGS FROM ONE BEFORE IT ([member DollBody.ORDER]), and every pose names only joints the body has.
## - A POSE MIRRORS: `explain` on its right is the one on its left, each joint's turn on the other side and the other way, its
##   open hand the right one (CONTROL: on its left, the left hand is open and the right arm hangs).
## - A TURN STAYS IN ITS LIMITS: a forearm told 500 degrees bends as far as an elbow does.
## - A HAND REACHES ITS LANDMARK, on the arm as much of it shows ([method DollBody.nears]): hands on hips put each wrist on its
##   hip, elbows out from the body; hand to chin puts the left palm ([method DollBody.palm]) at its chin, and the right one under
##   that elbow (CONTROL: at rest the palm is far from either, and measured on the whole arm the chin's is off). A landmark out
##   of reach is pointed at, the arm straight toward it.
## - A PIECE COMING TOWARD THE CAMERA IS SHORTER ([method DollBody.squash]): a forearm shown 0.5 of its length puts the wrist
##   half as far from the elbow, along the way it runs (CONTROL: shown whole, as far as at rest).
## - A LANDMARK RIDES ITS JOINT: the chest turned, its landmarks turn with it about the waist.
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=doll_body_unit`)

const SHAPE := {"at": {
	"hips": Vector2(0, 0), "chest": Vector2(0, -40), "neck": Vector2(0, -160), "head": Vector2(0, -180),
	"head_tip": Vector2(0, -300),
	"upper_arm_l": Vector2(60, -150), "forearm_l": Vector2(70, -60), "hand_l": Vector2(72, 20), "hand_l_tip": Vector2(72, 70),
	"upper_arm_r": Vector2(-60, -150), "forearm_r": Vector2(-70, -60), "hand_r": Vector2(-72, 20),
	"hand_r_tip": Vector2(-72, 70),
	"thigh_l": Vector2(25, 10), "shin_l": Vector2(28, 120), "foot_l": Vector2(28, 220),
	"thigh_r": Vector2(-25, 10), "shin_r": Vector2(-28, 120), "foot_r": Vector2(-28, 220)}}

var _fails: Array = []


func _init() -> void:
	# EVERY JOINT HANGS FROM ONE BEFORE IT
	var seen := PackedStringArray()
	var hung := true
	for j: String in DollBody.ORDER:
		var up := String(DollBody.joint(j, "parent", ""))
		hung = hung and (up.is_empty() or seen.has(up))
		seen.append(j)
	_check(hung and seen.size() == DollBody.JOINTS.size(), "every joint hangs from one before it (%d joints)" % seen.size())
	var known := true
	for p: Variant in DollBody.POSES:
		for j: Variant in ((DollBody.POSES[p] as Dictionary).get("joints", {}) as Dictionary):
			known = known and DollBody.JOINTS.has(String(j))
		for h: Variant in ((DollBody.POSES[p] as Dictionary).get("reach", {}) as Dictionary):
			known = known and DollBody.JOINTS.has(String(h))
	_check(known, "every pose names only joints the body has")

	# A POSE MIRRORS
	var left := DollBody.angles("explain", "l", SHAPE)
	var right := DollBody.angles("explain", "r", SHAPE)
	var mirrors := left.size() == right.size()
	for j: Variant in left:
		mirrors = mirrors and is_equal_approx(float(right.get(FigureBody.mirrored(String(j)), 999.0)), -float(left[j]))
	_check(mirrors, "explain on its right is its left mirrored: %s / %s" % [left, right])
	_check(DollBody.hands("explain", "r") == {"hand_r": "open"} and DollBody.hands("explain", "l") == {"hand_l": "open"},
		"its open hand is the right one (CONTROL: on its left, the left)")
	_check(absf(float(left.get("forearm_l", 0.0))) > 30.0 and absf(float(left.get("forearm_r", 0.0))) < 1.0,
		"CONTROL: on its left the left forearm is raised and the right hangs")

	# A TURN STAYS IN ITS LIMITS
	_check(is_equal_approx(DollBody.held_in("forearm_l", 500.0), 150.0), "a forearm told 500 degrees bends as far as an elbow")

	# A PALM REACHES ITS LANDMARK
	# (on arms as long as a person's: hands hanging to mid-thigh)
	var long := SHAPE.duplicate(true)
	for side: String in ["l", "r"]:
		var x := 1.0 if side == "l" else -1.0
		long["at"]["forearm_" + side] = Vector2(70 * x, -40)
		long["at"]["hand_" + side] = Vector2(72 * x, 60)
		long["at"]["hand_%s_tip" % side] = Vector2(72 * x, 110)
	var hips := DollBody.angles("hips", "l", long)
	var hn := DollBody.nears("hips", "l")
	var f := DollBody.frames(long, hips, hn)
	var wrist := func(side: String) -> Vector2:
		return (f["hand_" + side] as Transform2D) * (long["at"]["hand_" + side] as Vector2)
	var hip_l := DollBody.landmark("hip_l", long, hips, hn)
	var hip_r := DollBody.landmark("hip_r", long, hips, hn)
	var off_l := (wrist.call("l") as Vector2).distance_to(hip_l)
	var off_r := (wrist.call("r") as Vector2).distance_to(hip_r)
	_check(off_l < 2.0 and off_r < 2.0, "hands on hips put each wrist on its hip (%.1f, %.1f px off)" % [off_l, off_r])
	var elbow_l := (f["forearm_l"] as Transform2D) * (long["at"]["forearm_l"] as Vector2)
	var elbow_r := (f["forearm_r"] as Transform2D) * (long["at"]["forearm_r"] as Vector2)
	var shoulder: float = SHAPE["at"]["upper_arm_l"].x
	_check(elbow_l.x > shoulder and elbow_r.x < -shoulder, "elbows out from the body (%.0f, %.0f)" % [elbow_l.x, elbow_r.x])
	var chin_turns := DollBody.angles("chin", "l", SHAPE)
	var cn := DollBody.nears("chin", "l")
	var at_chin := DollBody.palm("hand_l", SHAPE, chin_turns, cn)
	var chin := DollBody.landmark("chin", SHAPE, chin_turns, cn)
	_check(at_chin.distance_to(chin) < 2.0,
		"hand to chin puts the left palm at its chin (%.1f px off)" % at_chin.distance_to(chin))
	_check(DollBody.palm("hand_l", SHAPE, chin_turns).distance_to(chin) > 5.0, "CONTROL: measured on the whole arm, it is off")
	var elbow := (DollBody.frames(SHAPE, chin_turns, cn)["forearm_l"] as Transform2D) * (SHAPE["at"]["forearm_l"] as Vector2)
	var prop := DollBody.palm("hand_r", SHAPE, chin_turns, cn)
	_check(prop.distance_to(elbow) < 2.0, "and the right palm under that elbow (%.1f px off)" % prop.distance_to(elbow))
	var rest_palm := DollBody.palm("hand_l", SHAPE, {})
	_check(rest_palm.distance_to(DollBody.landmark("hip_l", SHAPE, {})) > 40.0
		and rest_palm.distance_to(DollBody.landmark("chin", SHAPE, {})) > 100.0, "CONTROL: at rest the palm is far from either")
	var short := SHAPE.duplicate(true)
	short["at"]["forearm_l"] = Vector2(62, -130)
	short["at"]["hand_l"] = Vector2(63, -110)
	short["at"]["hand_l_tip"] = Vector2(64, -95)
	var reach := DollBody.angles("hips", "l", short)
	var sn := DollBody.nears("hips", "l")
	var sf := DollBody.frames(short, reach, sn)
	var s: Vector2 = short["at"]["upper_arm_l"]
	var e := (sf["forearm_l"] as Transform2D) * (short["at"]["forearm_l"] as Vector2)
	var w := (sf["hand_l"] as Transform2D) * (short["at"]["hand_l"] as Vector2)
	var hip := DollBody.landmark("hip_l", short, reach, sn)
	var aim := (hip - s).normalized()
	var far := s.distance_to(hip) > s.distance_to(e) + e.distance_to(w)
	_check(far and (e - s).normalized().dot(aim) > 0.99 and (w - e).normalized().dot(aim) > 0.99,
		"a landmark out of reach is pointed at, the arm straight toward it")

	# A PIECE COMING TOWARD THE CAMERA IS SHORTER
	var e0: Vector2 = SHAPE["at"]["forearm_l"]
	var w0: Vector2 = SHAPE["at"]["hand_l"]
	var half := DollBody.frames(SHAPE, {}, {"forearm_l": 0.5})["hand_l"] as Transform2D
	var whole := DollBody.frames(SHAPE, {}, {})["hand_l"] as Transform2D
	_check((half * w0).is_equal_approx(e0.lerp(w0, 0.5)) and (whole * w0).is_equal_approx(w0),
		"a forearm shown half its length puts the wrist half as far along it (CONTROL: whole, where it is): %s" % (half * w0))

	# A LANDMARK RIDES ITS JOINT
	var still := DollBody.landmark("chest_l", SHAPE, {})
	var turned := DollBody.landmark("chest_l", SHAPE, {"chest": 20.0})
	var waist: Vector2 = SHAPE["at"]["chest"]
	var swung := rad_to_deg((still - waist).angle_to(turned - waist))
	_check(is_equal_approx(snappedf(swung, 0.01), 20.0) and is_equal_approx(still.distance_to(waist), turned.distance_to(waist)),
		"the chest turned 20, its landmark turns with it about the waist (%.2f)" % swung)

	if _fails.is_empty():
		print("doll_body_unit: ALL OK")
		quit(0)
	else:
		for x: String in _fails:
			print("doll_body_unit: FAIL  " + x)
		quit(1)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
