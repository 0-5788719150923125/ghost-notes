extends SceneTree

## Test for a character's key poses read ([PoseBank]) and held from keys ([CelPuppet]), on a made bank, out of the tree: a
## standing painting 40 x 100 px (its feet at 20, 95, its head found at 20, 15 half as big as painted apart), an explaining one
## whose head was not found, a pointing one whose open mouth the bank laid on its own features (no shut eyes laid there), a
## walking one in profile with its view's own painted mouths laid on it (wide, and its eyes shut), and stickers of its mouth open
## and its eyes shut; it stands 90 px tall in them.
##
## - IT READS WHOLE: the four paintings and all four stickers, its chin from its standing head; a bank naming a picture it has not
##   reads with an error (CONTROL).
## - IT SHOWS THE PAINTING OF ITS POSE: explaining shows the explaining painting; a pose it has no painting of shows it standing
##   (CONTROL: standing keyed shows standing too, explaining never).
## - ITS FEET WHERE THE STAGE PUTS THEM, as tall as it is told: the painting's feet on the stage's point, its top as far above as
##   its height says; facing left mirrors it about its feet (CONTROL: facing right does not).
## - ITS MOUTH AND EYES ARE STICKERS ON THE PAINTING'S OWN HEAD: a mouth 0.3 open lays the open mouth where the head's anchor and
##   scale put it on the painting; eyes 0.9 shut lay the shut eyes; a mouth 0.8 open, which it has no wide sticker for, lays the
##   open one (CONTROL: shut, nothing is laid).
## - NO STICKERS WHERE ITS HEAD WAS NOT FOUND: explaining, its mouth open lays nothing.
## - A STICKER LIES WHERE THE BANK LAID IT on that painting: pointing, the open mouth's corner on (30, 40) of the painting and
##   half as big; its eyes shut lay nothing, the bank having laid none there (CONTROL: standing, they are laid).
## - A VIEW'S PAINTED MOUTHS SAY THE SOUND: walking in profile, the sound said with a wide mouth lays its view's wide mouth and
##   shut eyes its view's; one said with a mouth it has none for lays nothing, its painting's own mouth said for it (CONTROL:
##   standing, which has none painted, the same sound lays the open mouth by how far the jaw is).
## - NO STATE OF ITS OWN: the same moment reached from two others is drawn the same.
## - WHAT BLOWS: standing, whose painting has a wind mask, hands the mask to its painting's material, and with no wind its reach
##   is 0 and the painting is drawn as it is (CONTROL); explaining, with no mask, has no material. In a wind its reach is the
##   one handed and its quad grows past the painting while the painting's feet stay where the stage puts them; facing left it is
##   handed the wind turned, so it blows the same way on screen as facing right.
##
##     godot --headless --path . --script tests/stage/cel_puppet_check.gd

var _fails: Array = []


func _initialize() -> void:
	var scratch := DirAccess.create_temp("ghost-cel-puppet-check")
	var folder := _make(scratch.get_current_dir().path_join(PoseBank.DIR), true)
	var bank := PoseBank.read_now(folder)

	# IT READS WHOLE
	_check(bank.ok() and bank.cels.size() == 4 and bank.stickers.size() == 4,
		"it reads whole: %d paintings, %d stickers (%s)" % [bank.cels.size(), bank.stickers.size(), bank.error])
	_check(is_equal_approx(bank.chin, 0.16), "its chin from its standing head (%.2f)" % bank.chin)
	var bad := PoseBank.read_now(_make(scratch.get_current_dir().path_join("broken").path_join(PoseBank.DIR), false))
	_check(not bad.ok() and "nothing.png" in bad.error, "CONTROL: a bank naming a picture it has not reads with an error: %s"
		% bad.error)

	var puppet := CelPuppet.new(bank)
	var cel: Sprite2D = puppet.build().get_node("Turn/Cel")
	var mouth: Sprite2D = puppet.node.get_node("Turn/Face/Mouth")
	var eyes: Sprite2D = puppet.node.get_node("Turn/Face/Eyes")

	# IT SHOWS THE PAINTING OF ITS POSE
	puppet.pose(_pose("explain"), Vector2(500, 800), 180.0)
	var explaining := String(cel.get_meta(&"key", ""))
	puppet.pose(_pose("fist"), Vector2(500, 800), 180.0)
	var instead := String(cel.get_meta(&"key", ""))
	puppet.pose(_pose("stand"), Vector2(500, 800), 180.0)
	var standing := String(cel.get_meta(&"key", ""))
	_check(explaining == "cels/explain.png" and instead == "cels/stand.png",
		"explaining shows its painting (%s); a pose not painted, standing (%s)" % [explaining, instead])
	_check(standing == "cels/stand.png", "CONTROL: standing shows standing (%s)" % standing)

	# ITS FEET WHERE THE STAGE PUTS THEM
	var at := _global(cel, Vector2(20, 95))
	var top := _global(cel, Vector2(20, 5))
	_check(at.is_equal_approx(Vector2(500, 800)) and top.is_equal_approx(Vector2(500, 800 - 180)),
		"its feet on the stage's point (%s), its height above them (%s)" % [at, top])
	var corner_right := _global(cel, Vector2(0, 95))
	var left := _pose("stand")
	left.facing = "left"
	puppet.pose(left, Vector2(500, 800), 180.0)
	var corner_left := _global(cel, Vector2(0, 95))
	_check(corner_left.is_equal_approx(Vector2(540, 800)) and _global(cel, Vector2(20, 95)).is_equal_approx(Vector2(500, 800)),
		"facing left mirrors it about its feet (%s)" % corner_left)
	_check(corner_right.is_equal_approx(Vector2(460, 800)), "CONTROL: facing right does not (%s)" % corner_right)

	# ITS MOUTH AND EYES ARE STICKERS ON THE PAINTING'S OWN HEAD
	var talking := _pose("stand")
	talking.mouth = 0.3
	talking.eyes = 0.9
	puppet.pose(talking, Vector2(500, 800), 180.0)
	# the open mouth's corner, (7, 14) on the head, lands at (20, 15) + 0.5 * ((7, 14) - (10, 10)) on the painting
	var laid := _chain(mouth) * Vector2.ZERO
	var want := _global(cel, Vector2(18.5, 17.0))
	_check(mouth.visible and String(mouth.get_meta(&"key", "")) == "mouth_open.png" and laid.is_equal_approx(want),
		"a mouth 0.3 open lays the open mouth on the painting's head (%s, want %s)" % [laid, want])
	_check(eyes.visible and String(eyes.get_meta(&"key", "")) == "eyes_shut.png", "eyes 0.9 shut lay the shut eyes")
	var wide := _pose("stand")
	wide.mouth = 0.8
	puppet.pose(wide, Vector2(500, 800), 180.0)
	var wide_laid := String(mouth.get_meta(&"key", "")) if mouth.visible else ""
	puppet.pose(_pose("stand"), Vector2(500, 800), 180.0)
	_check(wide_laid == "mouth_open.png", "a mouth 0.8 open, with no wide sticker, lays the open one (%s)" % wide_laid)
	_check(not mouth.visible and not eyes.visible, "CONTROL: shut, nothing is laid")

	# NO STICKERS WHERE ITS HEAD WAS NOT FOUND
	var said := _pose("explain")
	said.mouth = 0.3
	puppet.pose(said, Vector2(500, 800), 180.0)
	_check(not (puppet.node.get_node("Turn/Face") as Node2D).visible, "explaining, whose head was not found, lays nothing")

	# A STICKER LIES WHERE THE BANK LAID IT
	var pointing := _pose("point")
	pointing.mouth = 0.3
	pointing.eyes = 0.9
	puppet.pose(pointing, Vector2(500, 800), 180.0)
	var corner := _chain(mouth) * Vector2.ZERO
	var far := _chain(mouth) * Vector2(6, 0)
	_check(mouth.visible and corner.is_equal_approx(_global(cel, Vector2(30, 40)))
		and far.is_equal_approx(_global(cel, Vector2(33, 40))),
		"pointing, the open mouth on (30, 40) of its painting, half as big (%s)" % corner)
	_check(not eyes.visible, "its eyes shut lay nothing: the bank laid none on that painting")
	puppet.pose(talking, Vector2(500, 800), 180.0)
	_check(eyes.visible, "CONTROL: standing, the shut eyes are laid")

	# A VIEW'S PAINTED MOUTHS SAY THE SOUND
	var walking := _pose("walk_1@profile")
	walking.mouth = 0.3
	walking.shape = "wide"
	walking.eyes = 0.9
	puppet.pose(walking, Vector2(500, 800), 180.0)
	_check(mouth.visible and String(mouth.get_meta(&"key", "")) == "profile_mouth_wide.png",
		"walking in profile, a wide sound lays its view's wide mouth (%s)" % String(mouth.get_meta(&"key", "")))
	_check(eyes.visible and String(eyes.get_meta(&"key", "")) == "profile_eyes_shut.png",
		"and shut eyes its view's (%s)" % String(eyes.get_meta(&"key", "")))
	walking.shape = "round"
	puppet.pose(walking, Vector2(500, 800), 180.0)
	_check(not mouth.visible, "a sound it has no painted mouth for lays nothing: its painting's own mouth is said")
	var at_ease := _pose("stand")
	at_ease.mouth = 0.3
	at_ease.shape = "wide"
	puppet.pose(at_ease, Vector2(500, 800), 180.0)
	_check(mouth.visible and String(mouth.get_meta(&"key", "")) == "mouth_open.png",
		"CONTROL: standing, with none painted, the same sound lays the open mouth by its jaw (%s)"
		% String(mouth.get_meta(&"key", "")))

	# NO STATE OF ITS OWN
	puppet.pose(said, Vector2(500, 800), 180.0)
	puppet.pose(talking, Vector2(500, 800), 180.0)
	var a := _drawn(puppet)
	puppet.pose(wide, Vector2(500, 800), 180.0)
	puppet.pose(talking, Vector2(500, 800), 180.0)
	_check(a == _drawn(puppet), "the same moment reached from two others is drawn the same")

	# WHAT BLOWS
	puppet.pose(_pose("stand"), Vector2(500, 800), 180.0)
	var sway := cel.material as ShaderMaterial
	_check(sway != null and sway.get_shader_parameter("sway") == bank.texture("cels/stand.sway.png"),
		"a painting with a wind mask hands it to its material")
	_check(sway != null and float(sway.get_shader_parameter("reach")) == 0.0 and not cel.region_enabled,
		"CONTROL: with no wind, its reach is 0 and it is drawn as painted")
	puppet.pose(_pose("explain"), Vector2(500, 800), 180.0)
	_check(cel.material == null, "a painting with no mask has no material")
	puppet.wind = 0.5
	puppet.wind_reach = 0.012
	puppet.wind_t = 3.0
	var on_screen := {}
	for facing: String in ["right", "left"]:
		var blown := _pose("stand")
		blown.facing = facing
		puppet.pose(blown, Vector2(500, 800), 180.0)
		var foot := _global(cel, Vector2(20, 95) - cel.region_rect.position)
		on_screen[facing] = float(sway.get_shader_parameter("wind")) * signf(_chain(cel).x.x)
		_check(is_equal_approx(float(sway.get_shader_parameter("reach")), 0.012) and cel.region_enabled
			and cel.region_rect.size.x > 40.0 and foot.distance_to(Vector2(500, 800)) < 0.01,
			"facing %s in a wind, its reach is the one handed and its quad grows, its feet where they were (%s)" % [facing, foot])
	_check(is_equal_approx(float(on_screen["right"]), 0.5) and is_equal_approx(float(on_screen["left"]), 0.5),
		"facing left, it blows the same way on screen as facing right: %s" % [on_screen])
	puppet.wind = 0.0

	puppet.free_node()
	if _fails.is_empty():
		print("cel_puppet_check: ALL OK")
		quit(0)
	else:
		print("cel_puppet_check: %d FAILED" % _fails.size())
		quit(1)


# A bank made at [param folder]: whole, or naming a picture it has not.
func _make(folder: String, whole: bool) -> String:
	DirAccess.make_dir_recursive_absolute(folder.path_join("cels"))
	_picture(folder.path_join("cels/stand.png"), Vector2i(40, 100))
	_picture(folder.path_join("cels/stand.sway.png"), Vector2i(40, 100))
	_picture(folder.path_join("cels/explain.png"), Vector2i(60, 100))
	_picture(folder.path_join("cels/point.png"), Vector2i(70, 100))
	_picture(folder.path_join("mouth_open.png"), Vector2i(6, 4))
	_picture(folder.path_join("eyes_shut.png"), Vector2i(8, 3))
	_picture(folder.path_join("cels/walk.png"), Vector2i(50, 100))
	_picture(folder.path_join("profile_mouth_wide.png"), Vector2i(5, 6))
	_picture(folder.path_join("profile_eyes_shut.png"), Vector2i(4, 3))
	var bank := {"tall": 90, "cels": {
		"stand": {"image": "cels/stand.png", "sway": "cels/stand.sway.png", "ground": [20, 95],
			"head": {"at": [20, 15], "up": [0, -1], "size": 10},
			"face": {"at": [20, 15], "scale": 0.5, "turn": 0.0, "fits": true}},
		"explain": {"image": "cels/explain.png" if whole else "nothing.png", "ground": [25, 96],
			"head": {"at": [25, 16], "up": [0, -1], "size": 10}, "face": {"at": [25, 16], "scale": 0.5, "turn": 0.0,
			"fits": false}},
		"point": {"image": "cels/point.png", "ground": [30, 95], "head": {"at": [30, 15], "up": [0, -1], "size": 10},
			"face": {"at": [30, 15], "scale": 0.5, "turn": 0.0, "fits": true,
				"stickers": {"mouth_open": [30, 40, 0.5, 0, 0, 0.5], "mouth_match": 0.8, "eyes_match": 0.3}}},
		"walk_1@profile": {"image": "cels/walk.png", "ground": [25, 95], "head": {"at": [28, 15], "up": [0, -1], "size": 10},
			"face": {"at": [28, 15], "scale": 1.0, "turn": 0.0, "fits": true,
				"stickers": {"profile/mouth_wide": [26, 20, 1, 0, 0, 1], "profile/eyes_shut": [27, 12, 1, 0, 0, 1],
					"profile/mouth_match": 0.9}}}},
		"face": {"anchor": [10, 10], "stickers": {"mouth_open": {"image": "mouth_open.png", "at": [7, 14]},
			"eyes_shut": {"image": "eyes_shut.png", "at": [6, 8]},
			"profile/mouth_wide": {"image": "profile_mouth_wide.png", "at": [8, 14]},
			"profile/eyes_shut": {"image": "profile_eyes_shut.png", "at": [8, 8]}}}}
	var w := FileAccess.open(folder.path_join(PoseBank.FILE), FileAccess.WRITE)
	w.store_string(JSON.stringify(bank))
	w.close()
	return folder


func _picture(path: String, size: Vector2i) -> void:
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.6, 0.4, 0.3))
	img.save_png(path)


func _pose(name: String) -> CartoonKeys.Pose:
	var p := CartoonKeys.Pose.new()
	p.pose = name
	return p


# Where pixel [param px] of sprite [param sp]'s picture is drawn, out of the tree.
func _global(sp: Sprite2D, px: Vector2) -> Vector2:
	return _chain(sp) * px


# Every transform from [param n] up to its puppet's node, as one.
func _chain(n: Node2D) -> Transform2D:
	var t := n.transform
	var up := n.get_parent() as Node2D
	while up != null:
		t = up.transform * t
		up = up.get_parent() as Node2D
	return t


func _drawn(puppet: CelPuppet) -> String:
	var out := PackedStringArray()
	var todo: Array[Node] = [puppet.node]
	while not todo.is_empty():
		var n: Node = todo.pop_front()
		todo.append_array(n.get_children())
		if n is Node2D:
			out.append("%s %s %s %s" % [n.name, (n as Node2D).transform, (n as CanvasItem).visible, n.get_meta(&"key", "")])
	return "\n".join(out)


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails.append(what)
