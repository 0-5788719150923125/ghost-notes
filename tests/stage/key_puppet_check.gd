extends SceneTree

## Test for a rigged drawing posed from keys ([KeyPuppet]), on the made rig of tests/stage/puppet_fixture.gd (a body, a head
## with an eye on it, an arm, two legs and a jaw), out of the tree.
##
## - ITS FEET WHERE THE STAGE PUTS THEM, as tall as it is told: its node at the feet, scaled by tall over the rig's height;
##   facing left mirrors it (CONTROL: facing right does not).
## - A BONE TURNS AS KEYED: the head's key of 20 degrees turns its bone 20 degrees from rest.
## - A MOUTH WITH NO DRAWINGS OPENS ITS JAW: half open turns the jaw half the rig's `open` and drops it half its `drop`
##   (CONTROL: shut, the jaw is at rest). A sheet with mouths shows its open drawing and keeps the jaw shut.
## - ITS EYES ARE ITS LIDS: shut 0.7, every lid at 0.7.
## - A POSE ANY RIG HAS: `explain_left` points its left arm's first bone down and out (120 degrees on the screen), so the arm
##   drawn pointing left turns -60; half mixed, half as far (CONTROL: unmixed, it is as drawn).
## - A SKIN TEARS WHERE A LIMB SWINGS FAR ([method PuppetBody.torn_of]): its arm turned 90 tears more of the body's skin than a
##   pose may, and a pose of it reaches less than all the way ([method PuppetBody.reach_of]); turned 2, under half of that tears
##   and it reaches wholly (CONTROL). Its jaw, a piece weighted wholly to its bone, never tears however far it turns.
## - NO STATE OF ITS OWN: the same pose reached from two different poses before it is drawn the same, bone for bone.
## - ITS FACE ENDS AT ITS MOUTH: the rig's hinge and drop say how far down a close must hold it (CONTROL: with no mouth
##   marked, its eyes say so).
##
##     godot --headless --path . --script tests/stage/key_puppet_check.gd

const PuppetFixture := preload("res://tests/stage/puppet_fixture.gd")

var _fails: Array = []


func _init() -> void:
	var dir := OS.get_user_data_dir().path_join("key_puppet_check")
	PuppetFixture.make(dir)
	var r := PuppetRig.read_now(dir)
	r.data["eyes"] = [{"name": "eye_l", "bone": "head", "center": [28, 16], "radius": [3, 3], "lid": "#808080"}]
	var kp := KeyPuppet.new(r)
	var node := kp.build()
	var turn: Node2D = node.get_child(0)

	var pose := _pose({})
	kp.pose(pose, Vector2(300, 500), 128.0)
	var s := 128.0 / r.height()
	_check(node.position == Vector2(300, 500) and is_equal_approx(turn.scale.y, s) and turn.scale.x > 0.0,
		"its feet where the stage puts them, as tall as it is told (scale %s, want %s)" % [turn.scale, s])
	kp.pose(_pose({"facing": "left"}), Vector2(300, 500), 128.0)
	_check(turn.transform.x.x < 0.0, "facing left mirrors it")
	kp.pose(pose, Vector2(300, 500), 128.0)
	_check(turn.transform.x.x > 0.0, "CONTROL: facing right does not")

	kp.pose(_pose({"bones": {"head": 20.0}}), Vector2.ZERO, 128.0)
	_check(is_equal_approx(rad_to_deg(_bone(kp, "head").rotation), 20.0), "a bone turns as keyed (%s)"
		% rad_to_deg(_bone(kp, "head").rotation))

	var rest_jaw: Vector2 = kp._cel.rest["jaw"]
	kp.pose(_pose({"mouth": 0.5}), Vector2.ZERO, 128.0)
	var jaw := _bone(kp, "jaw")
	_check(is_equal_approx(rad_to_deg(jaw.rotation), 6.0) and is_equal_approx(jaw.position.y, rest_jaw.y + 2.0),
		"a mouth with no drawings opens its jaw: half open turns it 6 degrees and drops it 2 (%s, %s)"
		% [rad_to_deg(jaw.rotation), jaw.position.y - rest_jaw.y])
	kp.pose(_pose({}), Vector2.ZERO, 128.0)
	_check(is_zero_approx(jaw.rotation) and jaw.position == rest_jaw, "CONTROL: shut, the jaw is at rest")

	kp.pose(_pose({"eyes": 0.7}), Vector2.ZERO, 128.0)
	var lids: Array = kp._cel.lids
	_check(not lids.is_empty() and lids.all(func(l: PuppetLid) -> bool: return is_equal_approx(l._close, 0.7)),
		"its eyes are its lids, shut as far as keyed")

	kp.pose(_pose({"pose": "explain_left", "pose_mix": 1.0}), Vector2.ZERO, 128.0)
	var arm := rad_to_deg(_bone(kp, "arm_l").rotation)
	_check(is_equal_approx(arm, -60.0), "a pose any rig has turns its arm where the pose points it (%.1f)" % arm)
	kp.pose(_pose({"pose": "explain_left", "pose_mix": 0.5}), Vector2.ZERO, 128.0)
	arm = rad_to_deg(_bone(kp, "arm_l").rotation)
	_check(is_equal_approx(arm, -30.0), "half mixed, half as far (%.1f)" % arm)
	kp.pose(_pose({"pose": "explain_left"}), Vector2.ZERO, 128.0)
	_check(is_zero_approx(_bone(kp, "arm_l").rotation), "CONTROL: unmixed, it is as drawn")

	var far := PuppetBody.torn_of(r, {"arm_l": 90.0})
	var near := PuppetBody.torn_of(r, {"arm_l": 2.0})
	_check(far > PuppetBody.TEAR_MOST, "its arm turned 90 tears more of its skin than a pose may (%.3f)" % far)
	_check(near < PuppetBody.TEAR_MOST * 0.5, "CONTROL: turned 2, under half of that tears (%.3f)" % near)
	_check(is_zero_approx(PuppetBody.torn_of(r, {"jaw": 60.0})), "its jaw, a piece weighted wholly to it, never tears")
	r.data["poses"] = {"swing": {"arm_l": 90.0}, "stir": {"arm_l": 2.0}}
	var swing := PuppetBody.reach_of(r, "swing")
	_check(swing < 1.0 and is_equal_approx(PuppetBody.reach_of(r, "stir"), 1.0),
		"a pose that swings it far reaches %.2f of the way; one that stirs it, all of it" % swing)
	r.data["poses"] = {}

	var a := KeyPuppet.new(r)
	var b := KeyPuppet.new(r)
	a.pose(_pose({"bones": {"head": -30.0, "arm_l": 50.0}, "mouth": 1.0, "lean": 8.0}), Vector2(10, 10), 90.0)
	b.pose(_pose({"bones": {"head": 15.0}, "facing": "left", "eyes": 1.0}), Vector2(900, 40), 200.0)
	var target := _pose({"bones": {"head": 5.0, "arm_l": -10.0}, "mouth": 0.3, "bob": 0.05, "lean": -3.0})
	a.pose(target, Vector2(400, 400), 150.0)
	b.pose(target, Vector2(400, 400), 150.0)
	_check(_drawn(a) == _drawn(b), "no state of its own: one pose reached from two others is drawn the same")

	var sheet := PuppetRig.new()
	sheet.data = r.data
	sheet.drawings = {"front": r, "front_open": r}
	var talker := KeyPuppet.new(sheet)
	talker.pose(_pose({"mouth": 0.5}), Vector2.ZERO, 128.0)
	_check(talker.shown == "front_open" and is_zero_approx(_bone(talker, "jaw").rotation),
		"a sheet with mouths shows its open drawing and keeps the jaw shut (%s)" % talker.shown)
	talker.pose(_pose({"mouth": 0.1}), Vector2.ZERO, 128.0)
	_check(talker.shown == "front", "CONTROL: nearly shut, its closed drawing")

	var chin := KeyPuppet.chin_of(r)
	_check(is_equal_approx(chin, (24.0 + 6.0 - 4.0) / 56.0),
		"its face ends at its mouth's hinge and drop (%.3f of its height)" % chin)
	var bare := PuppetRig.new()
	bare.data = r.data.duplicate(true)
	bare.data.erase("mouth")
	var by_eyes := KeyPuppet.chin_of(bare)
	_check(is_equal_approx(by_eyes, (16.0 - 4.0) * 1.6 / 56.0) and not is_equal_approx(by_eyes, chin),
		"CONTROL: with no mouth marked, its eyes say where (%.3f)" % KeyPuppet.chin_of(bare))

	for k: KeyPuppet in [kp, a, b, talker]:
		k.node.free()
	if _fails.is_empty():
		print("key_puppet_check: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("key_puppet_check: FAIL  " + f)
		quit(1)


# A pose of the cast as [method CartoonKeys.up] gives one: the defaults, with [param over] laid on them.
func _pose(over: Dictionary) -> CartoonKeys.Pose:
	var p := CartoonKeys.Pose.new()
	for k: String in over:
		p.set(k, over[k])
	return p


func _bone(kp: KeyPuppet, n: String) -> Bone2D:
	return kp._cel.bones[n]


# Every transform it draws, its node's down to each bone's, as text.
func _drawn(kp: KeyPuppet) -> String:
	var out := [kp.node.transform, (kp.node.get_child(0) as Node2D).transform]
	for n: String in kp._cel.order:
		out.append(_bone(kp, n).transform)
	return str(out)


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
