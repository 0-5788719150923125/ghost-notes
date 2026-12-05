extends SceneTree

## Test for a paper doll read ([Doll]) and posed from keys ([DollPuppet]), on the made doll of tests/stage/doll_fixture.gd, out of
## the tree.
##
## - IT READS WHOLE: every piece pegged, every joint of the body placed (its neck, not drawn apart, where its head is), the tips
##   of its hands and head kept; a doll naming a picture it has not reads with an error (CONTROL).
## - A PIECE RUNS THE BODY'S WAY AT REST: its left upper arm from its shoulder to its elbow at the body's 84 degrees, its right,
##   drawn as the left mirrored, at 96.
## - A TURN NEVER OPENS A GAP: posed shaking a fist, every piece's joint is on its parent's socket (CONTROL: the forearm left
##   where an unturned arm puts it is far off).
## - A PALM IS DRAWN WHERE THE BODY PUTS IT, ITS ARM FORESHORTENED: hands clasped, each palm drawn at [method DollBody.palm]
##   with the pose's `near` (CONTROL: the arm drawn whole puts it elsewhere).
## - A HAND SHOWS ITS DRAWING: a fist keyed is the fist; pointing, which it has not, its fist (body.json `drawings`); a drawing no
##   hand has, the relaxed one (CONTROL: unkeyed, relaxed). The right fist is the left's picture mirrored.
## - ITS MOUTH AND EYES ARE DRAWINGS: a mouth 0.3 open is drawn open, 0.8 wide, shut nothing (the head's own); eyes 0.5 shut are
##   half shut, 0.9 shut.
## - AN ARM IS LAYERED BY WHERE ITS HAND IS PUT: its sleeves free, each arm at its side is over its chest and under its head;
##   its left hand keyed in front, its forearm is over both; behind, its forearm is under its chest and hips, its upper arm
##   still over. Its clothes draping over its arms (`cloak`), at its side an arm is under its chest, and a hand in front brings
##   its forearm out while its upper arm stays under (CONTROL: the same key on free sleeves brings the upper arm too).
## - ITS FEET WHERE THE STAGE PUTS THEM, as tall as it is told: its lowest point at the feet, its highest `tall` above; facing
##   left mirrors it about its feet (CONTROL: facing right does not).
## - NO STATE OF ITS OWN: the same pose reached from two others is drawn the same, piece for piece.
##
##     godot --headless --path . --script tests/stage/doll_puppet_check.gd

const DollFixture := preload("res://tests/stage/doll_fixture.gd")

var _fails: Array = []


func _initialize() -> void:
	var scratch := DirAccess.create_temp("ghost-doll-puppet-check")
	var folder := DollFixture.make(scratch.get_current_dir())
	var doll := Doll.read_now(folder)

	# IT READS WHOLE
	var at: Dictionary = doll.shape.get("at", {})
	var placed := true
	for j: String in DollBody.ORDER:
		placed = placed and at.has(j)
	_check(doll.ok() and doll.pieces.size() == 17, "it reads whole: %d pieces (%s)" % [doll.pieces.size(), doll.error])
	_check(placed and (at["neck"] as Vector2).is_equal_approx(at["head"]), "every joint placed, its neck where its head is")
	_check(at.has("hand_l_tip") and at.has("hand_r_tip") and at.has("head_tip"), "the tips of its hands and head kept")
	var broken := DollFixture.make(scratch.get_current_dir().path_join("broken"))
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(broken.path_join(Doll.FILE)))
	raw["pieces"]["head"]["drawings"]["rest"]["image"] = "nothing.png"
	var w := FileAccess.open(broken.path_join(Doll.FILE), FileAccess.WRITE)
	w.store_string(JSON.stringify(raw))
	w.close()
	var bad := Doll.read_now(broken)
	_check(not bad.ok() and "nothing.png" in bad.error,
		"CONTROL: a doll naming a picture it has not reads with an error: %s" % bad.error)

	# A PIECE RUNS THE BODY'S WAY AT REST
	var left := rad_to_deg(((at["forearm_l"] as Vector2) - (at["upper_arm_l"] as Vector2)).angle())
	var right := rad_to_deg(((at["forearm_r"] as Vector2) - (at["upper_arm_r"] as Vector2)).angle())
	_check(absf(left - 84.0) < 0.5 and absf(right - 96.0) < 0.5,
		"its arms run the body's way at rest (%.1f, %.1f)" % [left, right])

	var puppet := DollPuppet.new(doll)
	var node := puppet.build()

	# A TURN NEVER OPENS A GAP
	var fist := _pose(DollBody.angles("fist", "l", doll.shape))
	puppet.pose(fist, Vector2.ZERO, 300.0)
	var gap := 0.0
	var worst := ""
	for n: Variant in doll.pieces:
		var j := String((doll.pieces[n] as Dictionary)["joint"])
		if String(n) != j or j == "hips":
			continue
		var up := String(DollBody.joint(j, "parent", ""))
		while not doll.pieces.has(up):
			up = String(DollBody.joint(up, "parent", ""))
		var d := _drawn(puppet, doll, String(n), at[j]).distance_to(_drawn(puppet, doll, up, at[j]))
		if d > gap:
			gap = d
			worst = String(n)
	_check(gap < 0.5, "posed shaking a fist, every joint is on its parent's socket (worst %s, %.2f px)" % [worst, gap])
	var forearm := _drawn(puppet, doll, "forearm_l", at["forearm_l"])
	var hung := _pose({})
	puppet.pose(hung, Vector2.ZERO, 300.0)
	var off := _drawn(puppet, doll, "forearm_l", at["forearm_l"]).distance_to(forearm)
	_check(off > 20.0, "CONTROL: the forearm where an unturned arm puts it is far off (%.0f px)" % off)

	# A PALM IS DRAWN WHERE THE BODY PUTS IT, ITS ARM FORESHORTENED
	var clasp := DollBody.angles("clasp", "l", doll.shape)
	var near := DollBody.nears("clasp", "l")
	var clasped := _pose(clasp)
	clasped.nears = near
	puppet.pose(clasped, Vector2.ZERO, 300.0)
	var palm_of := func(h: String) -> Vector2:
		return _drawn(puppet, doll, h, (at[h] as Vector2).lerp(at[h + "_tip"], 0.5))
	var miss := maxf((palm_of.call("hand_l") as Vector2).distance_to(DollBody.palm("hand_l", doll.shape, clasp, near)),
		(palm_of.call("hand_r") as Vector2).distance_to(DollBody.palm("hand_r", doll.shape, clasp, near)))
	_check(miss < 1.0 and not near.is_empty(), "hands clasped, each palm drawn where the body puts it (%.2f px off)" % miss)
	puppet.pose(_pose(clasp), Vector2.ZERO, 300.0)
	var whole := (palm_of.call("hand_l") as Vector2).distance_to(DollBody.palm("hand_l", doll.shape, clasp, near))
	_check(whole > 10.0, "CONTROL: the arm drawn whole puts it elsewhere (%.0f px)" % whole)

	# A HAND SHOWS ITS DRAWING
	var keyed := func(want: String) -> String:
		var p := _pose({})
		if not want.is_empty():
			p.draws = {"hand_l": want, "hand_r": want}
		puppet.pose(p, Vector2.ZERO, 300.0)
		return "%s/%s" % [_sprite(node, "hand_l").get_meta(&"key"), _sprite(node, "hand_r").get_meta(&"key")]
	_check(keyed.call("fist") == "hand_fist.png/hand_fist.png|flip", "a fist keyed is the fist, the right one mirrored: %s"
		% keyed.call("fist"))
	_check(keyed.call("point") == "hand_fist.png/hand_fist.png|flip", "pointing, which it has not, is its fist")
	_check(keyed.call("wave").begins_with("hand_relaxed.png/"), "a drawing no hand has is the relaxed one")
	_check(keyed.call("").begins_with("hand_relaxed.png/"), "CONTROL: unkeyed, relaxed")

	# ITS MOUTH AND EYES ARE DRAWINGS
	var face := func(mouth: float, eyes: float) -> String:
		var p := _pose({})
		p.mouth = mouth
		p.eyes = eyes
		puppet.pose(p, Vector2.ZERO, 300.0)
		var m := _sprite(node, "mouth")
		return "%s %s" % [m.get_meta(&"key") if m.visible else "none", _sprite(node, "eyes").get_meta(&"key")]
	var faces := [face.call(0.0, 0.0), face.call(0.3, 0.5), face.call(0.8, 0.9)]
	_check(faces == ["none eyes_open.png", "mouth_open.png eyes_half.png", "mouth_wide.png eyes_shut.png"],
		"its mouth and eyes are drawn by how far open and shut, a shut mouth drawing nothing: %s" % [faces])

	# AN ARM IS LAYERED BY WHERE ITS HAND IS PUT
	var i := func(n: String) -> int: return _sprite(node, n).get_index()
	var laid := func(ats: Dictionary) -> Dictionary:
		var p := _pose({})
		p.ats = ats
		puppet.pose(p, Vector2.ZERO, 300.0)
		var out := {}
		for n: String in ["upper_arm_l", "forearm_l", "upper_arm_r", "forearm_r"]:
			out[n] = ("over chest " if i.call(n) > i.call("chest") else "under chest ") \
				+ ("over head" if i.call(n) > i.call("head") else ("under hips" if i.call(n) < i.call("hips") else "under head"))
		return out
	var side := laid.call({}) as Dictionary
	_check(side["upper_arm_l"] == "over chest under head" and side["forearm_r"] == "over chest under head",
		"its sleeves free, each arm at its side is over its chest and under its head: %s" % [side])
	var ahead := laid.call({"hand_l": "front"}) as Dictionary
	_check(ahead["forearm_l"] == "over chest over head" and ahead["upper_arm_l"] == "over chest over head"
		and ahead["forearm_r"] == "over chest under head",
		"its left hand in front, its arm is over its chest and head, its right as at its side: %s" % [ahead])
	var back := laid.call({"hand_l": "behind"}) as Dictionary
	_check(back["forearm_l"] == "under chest under hips" and back["upper_arm_l"] == "over chest under head",
		"behind, its forearm is under its chest and hips, its upper arm still over: %s" % [back])
	doll.cloak = true
	var cloaked := laid.call({"hand_r": "side"}) as Dictionary
	var cloaked_ahead := laid.call({"hand_l": "front"}) as Dictionary
	doll.cloak = false
	laid.call({"hand_r": "side"})
	_check(cloaked["upper_arm_l"].begins_with("under chest") and cloaked["forearm_r"].begins_with("under chest"),
		"its clothes draping over its arms, at its side each arm is under its chest: %s" % [cloaked])
	_check(cloaked_ahead["forearm_l"] == "over chest over head" and cloaked_ahead["upper_arm_l"].begins_with("under chest"),
		"and a hand in front brings its forearm out, its upper arm staying under: %s" % [cloaked_ahead])
	_check(ahead["upper_arm_l"].begins_with("over chest"), "CONTROL: on free sleeves the same key brings the upper arm too")

	# ITS FEET WHERE THE STAGE PUTS THEM
	var feet := Vector2(500, 900)
	puppet.pose(_pose({}), feet, 300.0)
	var lowest := INF * -1.0
	var highest := INF
	for n: Variant in doll.pieces:
		var sp := _sprite(node, String(n))
		if not sp.visible:
			continue
		var sz := sp.texture.get_size()
		for c: Vector2 in [Vector2.ZERO, Vector2(sz.x, 0), sz, Vector2(0, sz.y)]:
			var q := _screen(node, sp) * c
			lowest = maxf(lowest, q.y)
			highest = minf(highest, q.y)
	_check(absf(lowest - feet.y) < 0.5 and absf((lowest - highest) - 300.0) < 0.5,
		"its lowest point at the feet, its highest 300 above (%.1f, %.1f)" % [lowest, lowest - highest])
	var hand_right := (_screen(node, _sprite(node, "hand_l")) * Vector2.ZERO).x - feet.x
	var turned := _pose({})
	turned.facing = "left"
	puppet.pose(turned, feet, 300.0)
	var hand_left := (_screen(node, _sprite(node, "hand_l")) * Vector2.ZERO).x - feet.x
	_check(hand_right > 15.0 and is_equal_approx(hand_left, -hand_right),
		"facing left mirrors it about its feet (CONTROL: right, its left hand on the screen's right): %.0f / %.0f"
		% [hand_right, hand_left])

	# NO STATE OF ITS OWN
	var target := _pose(DollBody.angles("chin", "l", doll.shape))
	target.ats = {"hand_l": "front", "hand_r": "front"}
	var shots: Array = []
	for before: String in ["wave", "recoil"]:
		puppet.pose(_pose(DollBody.angles(before, "r", doll.shape)), feet, 300.0)
		puppet.pose(target, feet, 300.0)
		var shot := []
		for c: Node in _sprite(node, "chest").get_parent().get_children():
			shot.append([c.name, (c as Sprite2D).transform])
		shots.append(shot)
	_check(shots[0] == shots[1], "the same pose reached from two others is drawn the same, piece for piece")

	puppet.free_node()
	node.free()
	if _fails.is_empty():
		print("doll_puppet_check: ALL OK")
		quit(0)
	else:
		for x: String in _fails:
			print("doll_puppet_check: FAIL  " + x)
		quit(1)


# A pose of the cast with joints turned as [param turns] says, standing facing right.
func _pose(turns: Dictionary) -> CartoonKeys.Pose:
	var p := CartoonKeys.Pose.new()
	p.bones = turns.duplicate()
	return p


# Where the point of the body at rest [param rest] is drawn by piece [param n]'s sprite (in the body's own frame).
func _drawn(puppet: DollPuppet, doll: Doll, n: String, rest: Vector2) -> Vector2:
	var sp := _sprite(puppet.node, n)
	var pd: Dictionary = doll.pieces[n]
	var dd: Dictionary = (pd["drawings"] as Dictionary)[pd["shown"]]
	return sp.transform * ((dd["rest"] as Transform2D).affine_inverse() * rest)


func _sprite(node: Node2D, n: String) -> Sprite2D:
	return node.get_node("Turn/Body/" + n) as Sprite2D


# What carries sprite [param sp]'s pixels to the stage, out of the tree.
func _screen(node: Node2D, sp: Sprite2D) -> Transform2D:
	var turn := node.get_node("Turn") as Node2D
	var body := turn.get_node("Body") as Node2D
	return node.transform * turn.transform * body.transform * sp.transform


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
