extends "res://tests/check_case.gd"

## figure_puppet_check - a 3D figure standing in a voiced cartoon as its puppet ([FigurePuppet]), built out of the tree from a
## small figure of the plain body's joints (data/figures/plain.json) with one piece.
##
## - A CARTOON'S POSE IS THE FIGURE'S: `explain_right` is the figure's explain on its right, `hands_together` its clasp, `shrug`
##   its own shrug (CONTROL: a pose the figure has none of is standing).
## - POSED FROM ITS KEYS: mixed in fully, the arm is turned as the figure's pose turns it; mixed in not at all, as it stands.
## - IT FACES WHOEVER IT FACES: turned one way facing right and the other facing left.
## - A DRAWN MOUTH IS THE FIGURE'S: `closed` presses its lips, its jaw as open as said.
## - ITS EYES WHERE THE KEYS LOOK: down lowers them (CONTROL: at whoever it faces, straight ahead).
## - AN ACT IS PLAYED ([CartoonMarks]): its arm where the action's take has it mid-way, and past its end back on its keys.
## - A HELD DRAWING IS NOT DRAWN AGAIN: the same moment twice asks for no picture (CONTROL: another moment asks for one).
## - ITS BODY: it goes into every pose wholly, its chin a share of its height; what it is read from changes with its spec.
##
##     godot --headless --path . --script tests/world/figure_puppet_check.gd


func _init() -> void:
	_ok(FigurePuppet.figure_pose("explain_right") == "explain" and FigurePuppet.figure_pose("hands_together") == "clasp"
		and FigurePuppet.figure_pose("shrug") == "shrug", "a cartoon's pose is the figure's")
	_ok(FigurePuppet.figure_pose("kick") == "stand", "CONTROL: a pose the figure has none of is standing")

	var plain := FigureLibrary.plain()
	var spec := {"name": "Small", "joints": plain["joints"], "cut": false, "pieces": [
		{"name": "torso", "color": "#c0a080", "bones": ["hips", "spine", "chest"], "strokes": [{"points": [[0, 100, 0, 9],
			[0, 128, 0, 9]]}]}]}
	var fig := FigureBuild.build(spec, "")
	var pup := FigurePuppet.new("Small", fig, hash(spec))
	pup.build()
	var rest: Dictionary = fig["rest"]
	var sk: Skeleton3D = fig["skeleton"]
	var arm := sk.find_bone("upper_arm_r")

	var p := CartoonKeys.Pose.new()
	p.pose = "explain_right"
	p.pose_mix = 1.0
	pup.pose(p, Vector2(100, 400), 300.0)
	var want: Quaternion = FigureBody.pose("explain", "r", rest).get("upper_arm_r", Quaternion.IDENTITY)
	_ok(sk.get_bone_pose_rotation(arm).angle_to(want) < 0.01, "mixed in fully, the arm is turned as the figure's pose turns it")
	p.pose_mix = 0.0
	pup.pose(p, Vector2(100, 400), 300.0)
	var stood: Quaternion = FigureBody.pose("stand", "l", rest).get("upper_arm_r", Quaternion.IDENTITY)
	_ok(sk.get_bone_pose_rotation(arm).angle_to(stood) < 0.01, "mixed in not at all, it stands")

	p.facing = "right"
	pup.pose(p, Vector2(100, 400), 300.0)
	var yaw_r := (fig["node"] as Node3D).rotation.y
	p.facing = "left"
	pup.pose(p, Vector2(100, 400), 300.0)
	var yaw_l := (fig["node"] as Node3D).rotation.y
	_ok(yaw_r > 0.1 and yaw_l < -0.1, "turned one way facing right (%.2f), the other facing left (%.2f)" % [yaw_r, yaw_l])

	var m := FigureFace.drawn_mouth("closed", 0.2)
	_ok(float(m.get("mouthClose", 0.0)) > 0.5 and is_equal_approx(float(m["jawOpen"]), 0.2),
		"a drawn mouth is the figure's: closed presses the lips (%s)" % m)

	var vp: SubViewport = pup._vp
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	pup.pose(p, Vector2(100, 400), 300.0)
	_ok(vp.render_target_update_mode == SubViewport.UPDATE_DISABLED, "the same moment twice asks for no picture")
	p.mouth = 0.7
	pup.pose(p, Vector2(100, 400), 300.0)
	_ok(vp.render_target_update_mode == SubViewport.UPDATE_ONCE, "CONTROL: another moment asks for one")

	p.look = "down"
	pup.pose(p, Vector2(100, 400), 300.0)
	var down := sk.get_bone_pose_rotation(sk.find_bone("eye_l")) * Vector3.BACK
	p.look = ""
	pup.pose(p, Vector2(100, 400), 300.0)
	var ahead := sk.get_bone_pose_rotation(sk.find_bone("eye_l")) * Vector3.BACK
	_ok(down.y < -0.2 and absf(ahead.y) < 0.01, "looking down its eyes are lowered (%.2f), at whoever it faces straight (%.2f)"
		% [down.y, ahead.y])

	p.mouth = 0.0
	p.pose = "rest"
	p.pose_mix = 0.0
	p.act = "wave"
	p.act_seed = 3
	var wave := FigureTake.of(FigureActions.row_of("wave"), 3, rest)
	p.act_t = wave.length * 0.5
	pup.pose(p, Vector2(100, 400), 300.0)
	var waving := sk.get_bone_pose_rotation(sk.find_bone("upper_arm_l"))
	var want_wave: Quaternion = wave.turns_at(wave.length * 0.5).get("upper_arm_l", Quaternion.IDENTITY)
	_ok(waving.angle_to(want_wave) < 0.02, "acting, the arm is where the action's take has it")
	p.act_t = wave.length + 0.1
	pup.pose(p, Vector2(100, 400), 300.0)
	var stood_l: Quaternion = FigureBody.pose("stand", "l", rest).get("upper_arm_l", Quaternion.IDENTITY)
	_ok(sk.get_bone_pose_rotation(sk.find_bone("upper_arm_l")).angle_to(stood_l) < 0.01, "past its end it is back on its keys")
	p.act = ""

	var body := pup.body(["explain_left", "hips"])
	_ok(float((body["reach"] as Dictionary)["hips"]) == 1.0 and float(body["chin"]) > 0.0 and float(body["chin"]) < 0.5,
		"it goes into every pose wholly, its chin a share of its height (%s)" % body["chin"])
	var other := FigurePuppet.new("Small", fig, hash(spec) + 1)
	_ok(other.whose() != pup.whose(), "what it is read from changes with its spec")

	pup.free_node()
	quit(1 if _fails > 0 else 0)
