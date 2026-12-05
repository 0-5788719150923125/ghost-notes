extends "res://tests/unit_case.gd"

## Test for a stand-in fitted to a character's build ([FigureFit]), on a made stand-in measured at girth 0.3 and eye 0.1, and
## front drawings made as rectangles.
##
## - A DRAWING'S BUILD IS MEASURED: a figure 200 px tall, 60 wide over its chest-to-hips band and wider elsewhere, its eyes 20 px
##   below its top, measures girth 0.3 and eye 0.1 (CONTROL: one half as wide measures half the girth); its eyes unknown, its
##   girth alone, and fitted so its head is the stand-in's own.
## - ITS OWN BUILD CHANGES NOTHING: fitted to the build it is measured at, every point and size is as written.
## - A WIDER BUILD WIDENS THE BODY AND SETS THE ARMS OUT: at girth 0.45 (half again), the body's width and depth and the
##   shoulders' place grow by half, an arm's place with them and its thickness by the root of it, the head untouched (CONTROL:
##   the heights are as written).
## - A BIGGER HEAD GROWS ABOUT ITS JOINT: at eye 0.12, the head's size and its tip's height above its joint grow by a fifth, and
##   the joint stays where it is.
## - A HAND GOES WITH ITS WRIST: the wrist set out, the hand's points set out as far, its size as written.
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=figure_fit_unit`)

const SPEC := {"measured": {"girth": 0.3, "eye": 0.1},
	"joints": {"hips": [0, 80, 0], "chest": [0, 100, 0], "head": [0, 140, 0], "head_tip": [0, 165, 0],
		"upper_arm_l": [18, 130, 0], "hand_l": [22, 78, 0]},
	"pieces": [
		{"name": "torso", "fit": "body", "strokes": [{"points": [[0, 110, 0]], "size": [30, 40, 20]}]},
		{"name": "head", "fit": "head", "face_box": [-10, 140, 10, 165],
			"strokes": [{"points": [[0, 152, 0]], "size": [20, 24, 20]}]},
		{"name": "arms", "fit": "limb", "strokes": [{"points": [[18, 130, 0, 4.0], [22, 80, 0, 3.0]]}]},
		{"name": "hand", "fit": "hand", "strokes": [{"points": [[22, 74, 0]], "size": [3, 8, 7]}]}]}

var _fails: Array = []


func _init() -> void:
	# A DRAWING'S BUILD IS MEASURED
	var m := FigureFit.measured(_drawing(60), 30.0)
	_check(absf(float(m.get("girth", 0.0)) - 0.3) < 0.01 and absf(float(m.get("eye", 0.0)) - 0.1) < 0.01,
		"a drawing 200 tall, 60 wide at its middle, eyes 20 down: %s" % [m])
	var thin := FigureFit.measured(_drawing(30), 30.0)
	_check(absf(float(thin.get("girth", 0.0)) - 0.15) < 0.01, "CONTROL: half as wide, half the girth: %s" % [thin])
	var blind := FigureFit.measured(_drawing(60), -1.0)
	var head_as: Array = ((FigureFit.fitted(SPEC, blind)["pieces"][1]["strokes"] as Array)[0] as Dictionary)["size"]
	_check(not blind.has("eye") and absf(float(blind.get("girth", 0.0)) - 0.3) < 0.01 and _near(head_as, [20, 24, 20]),
		"its eyes unknown, its girth alone, its head the stand-in's own: %s" % [blind])

	# ITS OWN BUILD CHANGES NOTHING
	var same := FigureFit.fitted(SPEC, {"girth": 0.3, "eye": 0.1})
	_check(_same(same["pieces"], SPEC["pieces"]) and _same(same["joints"], SPEC["joints"]),
		"fitted to its own build, every point and size as written")

	# A WIDER BUILD WIDENS THE BODY AND SETS THE ARMS OUT
	var wide := FigureFit.fitted(SPEC, {"girth": 0.45, "eye": 0.1})
	var torso: Dictionary = (wide["pieces"][0]["strokes"] as Array)[0]
	var arm: Array = ((wide["pieces"][2]["strokes"] as Array)[0] as Dictionary)["points"]
	var shoulder: Array = wide["joints"]["upper_arm_l"]
	_check(_near(torso["size"], [45, 40, 30]) and _near(shoulder, [27, 130, 0]),
		"girth half again: the body %s, the shoulder %s" % [torso["size"], shoulder])
	var head_size: Array = ((wide["pieces"][1]["strokes"] as Array)[0] as Dictionary)["size"]
	_check(_near(arm[0], [27, 130, 0, 4.0 * sqrt(1.5)]) and _near(head_size, [20, 24, 20]),
		"an arm set out with it, a root of it thicker, the head untouched: %s" % [arm[0]])
	_check(is_equal_approx(float(arm[1][1]), 80.0) and is_equal_approx(float(shoulder[1]), 130.0),
		"CONTROL: the heights as written")

	# A BIGGER HEAD GROWS ABOUT ITS JOINT
	var big := FigureFit.fitted(SPEC, {"girth": 0.3, "eye": 0.12})
	var head: Dictionary = (big["pieces"][1]["strokes"] as Array)[0]
	_check(_near(head["size"], [24, 28.8, 24]) and _near(big["joints"]["head_tip"], [0, 170, 0])
		and _near(big["joints"]["head"], [0, 140, 0]) and _near(head["points"][0], [0, 154.4, 0]),
		"a head a fifth bigger about its joint: %s, its tip %s" % [head["size"], big["joints"]["head_tip"]])

	# A HAND GOES WITH ITS WRIST
	var hand: Dictionary = (wide["pieces"][3]["strokes"] as Array)[0]
	_check(_near(hand["points"][0], [33, 74, 0]) and _near(hand["size"], [3, 8, 7]),
		"the hand set out with its wrist (%s), its size as written" % [hand["points"][0]])

	quit(1 if not _fails.is_empty() else 0)


# A front drawing 200 px tall with [param mid] px of width over its chest-to-hips band and 90 elsewhere, cut off its paper.
func _drawing(mid: int) -> Image:
	var img := Image.create_empty(120, 220, false, Image.FORMAT_RGBA8)
	for y in range(10, 211):
		var w := mid if y >= 10 + 55 and y <= 10 + 105 else 90
		for x in range(60 - w / 2, 60 - w / 2 + w + 1):
			img.set_pixel(x, y, Color.WHITE)
	return img


# Whether [param a] and [param b] hold the same things, numbers within a hair of each other.
func _same(a: Variant, b: Variant) -> bool:
	if (a is int or a is float) and (b is int or b is float):
		return absf(float(a) - float(b)) < 0.0001
	if a is Array and b is Array:
		if (a as Array).size() != (b as Array).size():
			return false
		for i in (a as Array).size():
			if not _same((a as Array)[i], (b as Array)[i]):
				return false
		return true
	if a is Dictionary and b is Dictionary:
		if (a as Dictionary).size() != (b as Dictionary).size():
			return false
		for k: Variant in (a as Dictionary):
			if not (b as Dictionary).has(k) or not _same((a as Dictionary)[k], (b as Dictionary)[k]):
				return false
		return true
	return a == b


func _near(a: Variant, b: Array) -> bool:
	if not (a is Array) or (a as Array).size() != b.size():
		return false
	for i in b.size():
		if absf(float((a as Array)[i]) - float(b[i])) > 0.01:
			return false
	return true


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		_fails.append(what)
