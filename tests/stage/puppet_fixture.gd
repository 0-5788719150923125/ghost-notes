extends RefCounted

## A puppet's rig made for a test (preloaded), as `hosts/puppet/rig.py build` writes one, read with [method PuppetRig.read_now].

## A rig as rig.py writes one: a 64 x 64 body on a root, a head, an arm and a hand to the left, two legs, and a jaw over a square
## of mouth on the head.
static func make(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	for name in ["skin", "jaw"]:
		var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.2, 0.8, 0.3, 1.0) if name == "skin" else Color(0.8, 0.2, 0.2, 1.0))
		img.save_png(dir.path_join(name + ".png"))
	var pts := [4, 4, 60, 4, 60, 60, 4, 60, 32, 32, 16, 16, 48, 16, 16, 48, 48, 48]
	var tris := [0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4, 0, 5, 4, 1, 6, 4, 3, 7, 4, 2, 8, 4]
	var ws: Array = []
	for i in pts.size() / 2:
		ws.append([[0, 0.5], [1, 0.5]] if i % 2 == 0 else [[2, 0.25], [3, 0.75]])
	var rig := {"version": 1, "size": [64, 64], "top": 4, "ground": 60, "faces": "front",
		"bones": [
			{"name": "root", "parent": "", "head": [32, 60], "tail": [32, 40], "role": "body", "side": ""},
			{"name": "head", "parent": "root", "head": [32, 40], "tail": [32, 8], "role": "head", "side": ""},
			{"name": "arm_l", "parent": "root", "head": [24, 40], "tail": [8, 40], "role": "arm", "side": "left"},
			{"name": "hand_l", "parent": "arm_l", "head": [8, 40], "tail": [4, 30], "role": "hand", "side": "left"},
			{"name": "leg_l", "parent": "root", "head": [26, 56], "tail": [20, 62], "role": "leg", "side": "left"},
			{"name": "leg_r", "parent": "root", "head": [38, 56], "tail": [44, 62], "role": "leg", "side": "right"},
			{"name": "jaw", "parent": "head", "head": [32, 24], "tail": [32, 30], "role": "jaw", "side": ""}],
		"layers": [
			{"name": "body", "image": "skin.png", "points": pts, "tris": tris, "weights": ws},
			{"name": "jaw", "image": "jaw.png", "points": [24, 24, 40, 24, 40, 32, 24, 32], "tris": [0, 1, 2, 0, 2, 3],
				"weights": [[[6, 1.0]], [[6, 1.0]], [[6, 1.0]], [[6, 1.0]]]}],
		"cavity": {"color": "#200808", "bone": "head"}, "eyes": [], "mouth": {"hinge": [32, 24], "open": 12.0, "drop": 4.0},
		"poses": {}, "about": "a fixture"}
	var f := FileAccess.open(dir.path_join("rig.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify(rig))
	f.close()
