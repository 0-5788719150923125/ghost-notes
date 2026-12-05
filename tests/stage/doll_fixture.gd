extends RefCounted

## A paper doll made for a test (preloaded), read with [method Doll.read_now]: every limb a capsule drawn upright with a round
## cap at each joint, its pivot the top cap's middle and the next joint's socket the bottom's; a hips block, a chest, a head
## with a mouth (nothing drawn while closed, open, wide) and eyes (open, half, shut) riding it, a hand relaxed, open or in a
## fist (no pointing one), no neck drawn apart; its right side its left's drawings mirrored.

const SKIN := Color(0.93, 0.76, 0.62)
const CLOTH := Color(0.25, 0.42, 0.7)
const LEGS := Color(0.35, 0.3, 0.26)
const LINE := Color(0.12, 0.1, 0.1)


## The doll written into [param dir]: its folder (`dir/doll`).
static func make(dir: String) -> String:
	var f := dir.path_join(Doll.DIR)
	DirAccess.make_dir_recursive_absolute(f)
	_capsule(f, "hips.png", 90, 50, CLOTH, true)
	_capsule(f, "chest.png", 100, 150, CLOTH, true)
	_capsule(f, "head.png", 80, 100, SKIN, false)
	_capsule(f, "upper_arm.png", 24, 90, CLOTH, false)
	_capsule(f, "forearm.png", 22, 84, SKIN, false)
	_capsule(f, "hand_relaxed.png", 26, 40, SKIN, false)
	_capsule(f, "hand_open.png", 34, 44, SKIN, false)
	_capsule(f, "hand_fist.png", 28, 28, SKIN, false)
	_capsule(f, "thigh.png", 30, 100, LEGS, false)
	_capsule(f, "shin.png", 26, 96, LEGS, false)
	_capsule(f, "foot.png", 30, 20, LINE, false)
	_capsule(f, "mouth_open.png", 20, 12, LINE, true)
	_capsule(f, "mouth_wide.png", 26, 18, LINE, true)
	_capsule(f, "eyes_open.png", 44, 12, LINE, true)
	_capsule(f, "eyes_half.png", 44, 7, LINE, true)
	_capsule(f, "eyes_shut.png", 44, 3, LINE, true)
	var limb := func(file: String, w: int, h: int, nxt: String) -> Dictionary:
		var r := w / 2
		var d := {"drawings": {"rest": {"image": file, "pivot": [r, r]}}}
		if nxt.is_empty():
			d["drawings"]["rest"]["axis"] = [r, h - r]
		else:
			d["sockets"] = {nxt: [r, h - r]}
		return d
	var pieces := {
		"hips": {"drawings": {"rest": {"image": "hips.png", "pivot": [45, 25], "axis": [45, 8]}},
			"sockets": {"chest": [45, 8], "thigh_l": [66, 38], "thigh_r": [24, 38]}},
		"chest": {"drawings": {"rest": {"image": "chest.png", "pivot": [50, 138], "axis": [50, 10]}},
			"sockets": {"head": [50, 8], "upper_arm_l": [84, 22], "upper_arm_r": [16, 22]}},
		"head": {"drawings": {"rest": {"image": "head.png", "pivot": [40, 92], "axis": [40, 8]}}},
		"mouth": {"joint": "head", "at": [40, 70], "shown": "closed", "drawings": {
			"closed": {"image": ""}, "open": {"image": "mouth_open.png", "pivot": [10, 6]},
			"wide": {"image": "mouth_wide.png", "pivot": [13, 9]}}},
		"eyes": {"joint": "head", "at": [40, 42], "shown": "open", "drawings": {
			"open": {"image": "eyes_open.png", "pivot": [22, 6]}, "half": {"image": "eyes_half.png", "pivot": [22, 3]},
			"shut": {"image": "eyes_shut.png", "pivot": [22, 1]}}},
		"upper_arm_l": limb.call("upper_arm.png", 24, 90, "forearm_l"),
		"forearm_l": limb.call("forearm.png", 22, 84, "hand_l"),
		"hand_l": {"shown": "relaxed", "drawings": {
			"relaxed": {"image": "hand_relaxed.png", "pivot": [13, 8], "axis": [13, 32]},
			"open": {"image": "hand_open.png", "pivot": [17, 8], "axis": [17, 36]},
			"fist": {"image": "hand_fist.png", "pivot": [14, 8], "axis": [14, 20]}}},
		"thigh_l": limb.call("thigh.png", 30, 100, "shin_l"),
		"shin_l": limb.call("shin.png", 26, 96, "foot_l"),
		"foot_l": {"drawings": {"rest": {"image": "foot.png", "pivot": [15, 6], "axis": [15, 14]}}},
		"upper_arm_r": {"mirror": "upper_arm_l"}, "forearm_r": {"mirror": "forearm_l"}, "hand_r": {"mirror": "hand_l"},
		"thigh_r": {"mirror": "thigh_l"}, "shin_r": {"mirror": "shin_l"}, "foot_r": {"mirror": "foot_l"},
	}
	var file := FileAccess.open(f.path_join(Doll.FILE), FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": 1, "pieces": pieces}, "\t"))
	file.close()
	return f


# A capsule [param w] x [param h] (a rounded block where [param block]) of [param color], outlined, saved as [param file].
static func _capsule(dir: String, file: String, w: int, h: int, color: Color, block: bool) -> void:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var r := minf(w, h) * (0.3 if block else 0.5)
	for y in h:
		for x in w:
			var q := Vector2(x + 0.5, y + 0.5)
			var c := Vector2(clampf(q.x, r, w - r), clampf(q.y, r, h - r))
			var d := q.distance_to(c)
			if d <= r:
				img.set_pixel(x, y, LINE if d > r - 2.0 else color)
	img.save_png(dir.path_join(file))
