extends "res://tests/unit_ok_case.gd"

## figure_posing_unit - a figure posed by where its joints go ([FigurePosing]), on the plain body (data/figures/plain.json).
##
##   a unit of tests/stage/stage_units_check.gd (`-- --only=figure_posing_unit`)
##
## - A JOINT DRAGGED TURNS THE ONE IT HANGS FROM: the elbow dragged lies toward where it went, the upper arm as long, the shoulder
##   where it was (CONTROL: nothing else is turned); the head's tip dragged turns the head, the head's joint unmoved.
## - A HAND REACHED FOR GETS THERE: its wrist at the place, the hand turned in the world as it was, the elbow bending the way it
##   bent; a place out of reach is reached toward, the arm never longer than it is. A foot reached for gets there too.
## - A TWIST TURNS A JOINT ABOUT ITS BONE: the joint after it stays where it was, the turn grown by the twist.
## - MIRRORED, THE RIGHT IS THE LEFT ACROSS THE MIDDLE: on a body standing straight, the right hand where the left one is across x
##   (CONTROL: the middle of the body is left as it was).

var rest: Dictionary


func _init() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/figures/plain.json"))
	rest = FigureBody.rest_of(spec["joints"] as Dictionary)
	var base := FigureBody.pose("explain", "l", rest)
	var f0 := FigureBody.frames(rest, base)

	# aimed
	var shoulder: Vector3 = (f0["upper_arm_l"] as Transform3D).origin
	var target := shoulder + Vector3(20, 10, 15)
	var t1 := FigurePosing.aimed(rest, base, "forearm_l", target)
	var f1 := FigureBody.frames(rest, t1)
	var elbow: Vector3 = (f1["forearm_l"] as Transform3D).origin
	var upper := (rest["upper_arm_l"] as Vector3).distance_to(rest["forearm_l"])
	_ok((elbow - shoulder).normalized().dot((target - shoulder).normalized()) > 0.9999
		and absf(elbow.distance_to(shoulder) - upper) < 0.01
		and (f1["upper_arm_l"] as Transform3D).origin.distance_to(shoulder) < 0.001,
		"the elbow dragged lies toward where it went, the upper arm as long, the shoulder where it was")
	var others := true
	for j: Variant in t1:
		if String(j) != "upper_arm_l":
			others = others and (t1[j] as Quaternion).is_equal_approx(base.get(j, Quaternion.IDENTITY))
	_ok(others, "CONTROL: nothing else is turned")
	var head: Vector3 = (f0["head"] as Transform3D).origin
	var t2 := FigurePosing.aimed(rest, base, "head_tip", head + Vector3(0, 10, 10))
	var f2 := FigureBody.frames(rest, t2)
	_ok(((f2["head_tip"] as Transform3D).origin - head).normalized().dot(Vector3(0, 1, 1).normalized()) > 0.9999
		and (f2["head"] as Transform3D).origin.distance_to(head) < 0.001,
			"the head's tip dragged turns the head, its joint unmoved")

	# reached
	var wrist_to := shoulder + Vector3(10, -20, 30)
	var g_hand0: Basis = (f0["hand_l"] as Transform3D).basis
	var t3 := FigurePosing.reached(rest, base, "hand_l", wrist_to)
	var f3 := FigureBody.frames(rest, t3)
	var wrist: Vector3 = (f3["hand_l"] as Transform3D).origin
	_ok(wrist.distance_to(wrist_to) < 0.05, "the wrist is where it was reached to (%.3f cm off)" % wrist.distance_to(wrist_to))
	_ok(((f3["hand_l"] as Transform3D).basis.get_rotation_quaternion()).angle_to(g_hand0.get_rotation_quaternion()) < 0.001,
		"the hand is turned in the world as it was")
	var pole0 := _pole(f0, "upper_arm_l", "forearm_l", "hand_l")
	var pole3 := _pole(f3, "upper_arm_l", "forearm_l", "hand_l")
	_ok(pole0.dot(pole3) > 0.0, "the elbow bends the way it bent (%.2f)" % pole0.dot(pole3))
	var far := shoulder + Vector3(200, 0, 0)
	var f4 := FigureBody.frames(rest, FigurePosing.reached(rest, base, "hand_l", far))
	var arm := upper + (rest["forearm_l"] as Vector3).distance_to(rest["hand_l"])
	var w4: Vector3 = (f4["hand_l"] as Transform3D).origin
	_ok(w4.distance_to(shoulder) <= arm + 0.01 and (w4 - shoulder).normalized().dot(Vector3.RIGHT) > 0.99,
		"out of reach it is reached toward, the arm never longer (%.1f of %.1f cm)" % [w4.distance_to(shoulder), arm])
	var hip: Vector3 = (f0["thigh_l"] as Transform3D).origin
	var foot_to := hip + Vector3(5, -60, 25)
	var f5 := FigureBody.frames(rest, FigurePosing.reached(rest, base, "foot_l", foot_to))
	_ok((f5["foot_l"] as Transform3D).origin.distance_to(foot_to) < 0.05, "a foot reached for gets there")

	# twisted
	var t6 := FigurePosing.twisted(rest, base, "forearm_l", 30.0)
	var f6 := FigureBody.frames(rest, t6)
	_ok((f6["hand_l"] as Transform3D).origin.distance_to((f0["hand_l"] as Transform3D).origin) < 0.001
		and absf(rad_to_deg((t6["forearm_l"] as Quaternion).angle_to(base.get("forearm_l", Quaternion.IDENTITY))) - 30.0) < 0.1,
		"a twist keeps the joint after it where it was, the turn grown by it")

	# mirrored
	var straight := t3.duplicate()
	for j: String in ["hips", "spine", "chest", "neck", "head"]:
		straight.erase(j)
	var t7 := FigurePosing.mirrored(straight, "l")
	var f7 := FigureBody.frames(rest, t7)
	var l: Vector3 = (f7["hand_l"] as Transform3D).origin
	var r: Vector3 = (f7["hand_r"] as Transform3D).origin
	_ok(absf(l.x + r.x) < 0.05 and absf(l.y - r.y) < 0.05 and absf(l.z - r.z) < 0.05,
		"the right hand is where the left one is across x")
	var middle := true
	for j: String in ["hips", "spine", "chest", "neck", "head"]:
		middle = middle and (FigurePosing.mirrored(t3, "l").get(j, Quaternion.IDENTITY) as Quaternion).is_equal_approx(
			t3.get(j, Quaternion.IDENTITY))
	_ok(middle, "CONTROL: the middle of the body is left as it was")
	quit(1 if _fails > 0 else 0)


func _pole(f: Dictionary, top: String, mid: String, end: String) -> Vector3:
	var a: Vector3 = (f[top] as Transform3D).origin
	var b: Vector3 = (f[mid] as Transform3D).origin
	var c: Vector3 = (f[end] as Transform3D).origin
	var u := (c - a).normalized()
	var off := b - a
	return (off - u * off.dot(u)).normalized()
