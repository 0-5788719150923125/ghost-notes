extends "res://tests/unit_ok_case.gd"

## sculpt_shell_unit - a sculpt held as a skin off its strokes ([method Props._shell_of]), copies along a path, things kept off a
## body ([method Props.kept_out]) and a worn thing's `shell` parts made over the plain body ([method FigureWear.shelled]).
##
##   a unit of tests/world/figures_units_check.gd (`-- --only=sculpt_shell_unit`)
##
## - A SHELL IS A SKIN: inside its thickness at the ease off the ball, outside it nearer and further (CONTROL: with no shell the
##   ball's middle is inside).
## - A CUT TAKES AWAY THE SIDE IT POINTS TO (CONTROL: the other side keeps its skin).
## - A HUNG SHELL FALLS OVER BOTH LEGS AT ONCE (CONTROL: one not hung wraps each alone), and a skin is never so thin that its
##   faces tear.
## - FOLDS RIPPLE A SKIN ROUND ITS MIDDLE; a worn shell's cut may face a named way.
## - COPIES ALONG A PATH ARE SPACED EVENLY ON IT, each turned to look along it.
## - A POINT INSIDE A BODY IS KEPT OUT to the margin (CONTROL: one outside it stays where it is).
## - A WORN SHELL IS A SCULPT OVER THE PIECES IT NAMES, a cut on the right made on the left (CONTROL: a part that is no shell is
##   left as written).
## - A CUT AT A LIMB'S JOINT CUTS THAT LIMB ALONE: a shirt over the torso and arms cut at the forearm has no sleeve past the
##   elbow and keeps its skin over the waist below it. CONTROL: the same cut not held to the arm takes the waist too. A boot
##   over the feet and legs, covering none of the body's middle, is cut right through: none of it on the thigh, by the hand
##   hanging beside it either. CONTROL: its cut held against the arm's bones keeps skin by the hand.
## - A SHELL OVER SEVERAL PIECES COVERS ALL OF THEM: trousers over the torso and legs have skin round the shin, though a
##   sculpt keeps only so many strokes. CONTROL: each piece's strokes at their own count, not shared, leave the shin bare.
## - A HUNG SHELL FALLS WITHOUT TERRACES: a skirt hung from the hips over the plain torso and legs, read down its front and side
##   from below the hips to above the knee, never bends by more than HANG_BEND between readings 2.5 mm apart - no step where a
##   look up its column comes in. CONTROL: hung over a body with a bump on its thigh, the same reading finds the bend the bump
##   makes.
##
## Group: figures


## The most a hung skirt bends between two readings, centimeters.
const HANG_BEND := 0.1

func _initialize() -> void:
	print("sculpt_shell_unit")
	var ball: Array = [{"points": [[0, 0, 0]], "size": [10, 10, 10]}]
	var strokes := Props._strokes(ball)
	var sh := Props._shell_of({"ease": 2.0, "thickness": 1.0, "rim": 0.0})
	var f := Props._field_of(strokes, false, 0.0, sh)
	var at := func(q: Vector3) -> float:
		return Props._sample(f, Props._near(f, AABB(q, Vector3.ZERO).grow(0.5)), PackedVector3Array([q]))[0]
	var skin := float(at.call(Vector3(7.5, 0, 0)))
	var gap := float(at.call(Vector3(6.0, 0, 0)))
	var past := float(at.call(Vector3(9.5, 0, 0)))
	var middle := float(at.call(Vector3.ZERO))
	_ok(skin < 0.0 and gap > 0.0 and past > 0.0 and middle > 0.0,
		"a shell is a skin: %.2f in it, %.2f nearer, %.2f further, %.2f at the middle" % [skin, gap, past, middle])
	var bare := Props._field_of(strokes, false)
	_ok(Props._sample(bare, Props._near(bare, AABB(Vector3.ZERO, Vector3.ONE)), PackedVector3Array([Vector3.ZERO]))[0] < 0.0,
		"CONTROL: with no shell the ball's middle is inside")
	var cut := Props._shell_of({"ease": 2.0, "thickness": 1.0, "rim": 0.0, "cuts": [{"at": [0, 0, 0], "toward": [0, 1, 0]}]})
	var fc := Props._field_of(strokes, false, 0.0, cut)
	var top := Props._sample(fc, Props._near(fc, AABB(Vector3(0, 7.5, 0), Vector3.ONE)),
		PackedVector3Array([Vector3(0, 7.5, 0)]))[0]
	var low := Props._sample(fc, Props._near(fc, AABB(Vector3(0, -7.5, 0), Vector3.ONE)),
		PackedVector3Array([Vector3(0, -7.5, 0)]))[0]
	_ok(top > 0.0, "a cut takes away the side it points to: %.2f" % top)
	_ok(low < 0.0, "CONTROL: the other side keeps its skin: %.2f" % low)

	var legs := Props._strokes([{"points": [[6, 0, 0]], "size": [8, 30, 8]}, {"points": [[-6, 0, 0]], "size": [8, 30, 8]}])
	var hung := Props._field_of(legs, false, 0.0, Props._shell_of({"ease": 1.0, "thickness": 1.0, "rim": 0.0, "top": 15.0}))
	var open := Props._field_of(legs, false, 0.0, Props._shell_of({"ease": 1.0, "thickness": 1.0, "rim": 0.0}))
	# (between the legs, in front: where a skirt falling from over both crosses)
	var front := Vector3(0, -5, 5.5)
	var hung_d := Props._sample(hung, Props._near(hung, AABB(front, Vector3.ONE)), PackedVector3Array([front]))[0]
	var open_d := Props._sample(open, Props._near(open, AABB(front, Vector3.ONE)), PackedVector3Array([front]))[0]
	_ok(hung_d < 0.5, "a hung shell falls over both legs at once: %.2f between them in front" % hung_d)
	_ok(open_d > 1.0, "CONTROL: one not hung wraps each leg alone: %.2f there" % open_d)
	var big := Props._field_of(Props._strokes([{"points": [[0, 0, 0]], "size": [90, 90, 40]}]), false, 0.0,
		Props._shell_of({"ease": 1.0, "thickness": 0.1}))
	var cell := float(Props._cut_of(big)[1])
	_ok(float((big["shell"] as Dictionary)["thickness"]) >= cell * Props.SHELL_CELLS - 0.001,
		"a skin is never thinner than %.1f cells: %.2f thick at a %.2f cell" % [Props.SHELL_CELLS,
			float((big["shell"] as Dictionary)["thickness"]), cell])

	var folded := Props._field_of(strokes, false, 0.0, Props._shell_of({"ease": 2.0, "thickness": 1.0, "rim": 0.0,
		"folds": {"count": 4, "depth": 2.0, "sharp": 0.0}}))
	var on_x := Vector3(7.5, 0, 0)
	var on_diag := Vector3(7.5, 0, 7.5).normalized() * 7.5
	var fx := Props._sample(folded, Props._near(folded, AABB(on_x, Vector3.ONE)), PackedVector3Array([on_x]))[0]
	var fd := Props._sample(folded, Props._near(folded, AABB(on_diag, Vector3.ONE)), PackedVector3Array([on_diag]))[0]
	_ok(fx < 0.0 and fd > 0.5, "folds ripple the skin round its middle: %.2f in a fold's trough, %.2f where it stands out"
		% [fx, fd])

	var c := Props._sanitize_copies({"along": {"count": 3, "points": [[0, 0, 0], [10, 0, 0], [10, 0, 10]]}})
	var xs: Array = []
	for i in 3:
		xs.append(Props._along(c, i, 3))
	var mid: Transform3D = xs[1]
	var last: Transform3D = xs[2]
	_ok((xs[0] as Transform3D).origin.is_zero_approx() and mid.origin.is_equal_approx(Vector3(0.1, 0, 0))
		and last.origin.is_equal_approx(Vector3(0.1, 0, 0.1)) and (-mid.basis.z).is_equal_approx(Vector3.RIGHT),
		"copies along a path are spaced evenly on it, each looking along it: %s" % str(xs))

	var body := [Props.field_of(ball, false)]
	var kept := Props.kept_out(body, PackedVector3Array([Vector3(3, 0, 0), Vector3(0, 9, 0)]), 0.5)
	_ok(absf(kept[0].length() - 5.5) < 0.1, "a point inside a body is kept out to the margin: %.2f from the middle"
		% kept[0].length())
	_ok(kept[1].is_equal_approx(Vector3(0, 9, 0)), "CONTROL: one outside it stays where it is")

	var hood := FigureWear.shelled({"name": "a hood", "parts": [{"shape": "shell", "over": ["head"],
		"cuts": [{"at": "eye_l", "past": -1, "facing": "front"}]}]})
	var hood_cut: Dictionary = ((hood["parts"][0] as Dictionary)["shell"]["cuts"] as Array)[0]
	_ok(Vector3(hood_cut["toward"][0], hood_cut["toward"][1], hood_cut["toward"][2]).is_equal_approx(Vector3.BACK),
		"a cut may face the front in place of its joint's bone: %s" % str(hood_cut))
	var thing := {"name": "a vest", "parts": [
		{"shape": "shell", "over": ["torso"], "ease": 1.0, "thickness": 0.4, "cuts": [{"at": "shoulder_r", "past": 12}]},
		{"shape": "box", "size": [1, 1, 1]}]}
	var made := FigureWear.shelled(thing)
	var vest: Dictionary = made["parts"][0]
	var plain := FigureForm.expanded(FigureLibrary.plain())
	var torso_n := 0
	for p: Dictionary in plain["pieces"]:
		if String(p["name"]) == "torso":
			torso_n = FigureParts.strokes_of(p).size()
	var cuts: Array = (vest["shell"] as Dictionary)["cuts"]
	_ok(String(vest["shape"]) == "sculpt" and (vest["strokes"] as Array).size() == torso_n and cuts.size() == 1
		and float((cuts[0] as Dictionary)["toward"][0]) > 0.9,
		"a worn shell is a sculpt over the torso's %d strokes (its lofts' ovals), its right cut made on the left: %s"
			% [torso_n, str(cuts)])
	_ok(JSON.stringify(made["parts"][1]) == JSON.stringify(thing["parts"][1]),
		"CONTROL: a part that is no shell is left as written")

	var shirt: Dictionary = FigureWear.shelled({"name": "a shirt", "parts": [{"shape": "shell", "over": ["torso", "arms"],
		"ease": 1.0, "thickness": 0.6, "cuts": [{"at": "forearm_r", "past": 0}]}]})["parts"][0]
	var rest := FigureBody.rest_of(plain["joints"] as Dictionary)
	var elbow: Vector3 = rest["forearm_l"]
	var wrist: Vector3 = rest["hand_l"]
	# (the figure's front is +z)
	var waist := Vector3(0.0, elbow.y - 6.0, (rest["hips"] as Vector3).z)
	var mid_arm := elbow.lerp(wrist, 0.5)
	var arm_out := Vector3(signf(mid_arm.x), 0.0, 0.0)
	var upper := (rest["upper_arm_l"] as Vector3).lerp(elbow, 0.5)
	var worn := _skinned(shirt)
	_ok(_skin_on(worn, waist, Vector3.BACK) and not _skin_on(worn, mid_arm, arm_out) and _skin_on(worn, upper, arm_out),
		"a shirt cut at the forearm keeps its skin over the waist below the elbow and the upper arm, and none past the elbow")
	var unheld := shirt.duplicate(true)
	for one_cut: Dictionary in (unheld["shell"] as Dictionary)["cuts"]:
		one_cut.erase("near")
		one_cut.erase("far")
	_ok(not _skin_on(_skinned(unheld), waist, Vector3.BACK), "CONTROL: the same cut not held to the arm takes the waist too")
	var boot: Dictionary = FigureWear.shelled({"name": "a boot", "parts": [{"shape": "shell", "over": ["feet", "legs"],
		"ease": 0.3, "thickness": 0.5, "cuts": [{"at": "shin_l", "past": 20, "keep": "after"}]}]})["parts"][0]
	var hip: Vector3 = rest["thigh_l"]
	var knee: Vector3 = rest["shin_l"]
	var thigh_top := hip.lerp(knee, 0.12)
	var by_hand := hip.lerp(knee, clampf((hip.y - (rest["hand_l"] as Vector3).y) / (hip.y - knee.y), 0.0, 1.0))
	var out_x := Vector3(signf(hip.x), 0.0, 0.0)
	var boot_field := _skinned(boot)
	_ok(not ((boot["shell"] as Dictionary)["cuts"] as Array)[0].has("far") and not _skin_on(boot_field, thigh_top, -out_x)
		and not _skin_on(boot_field, thigh_top, Vector3.BACK) and not _skin_on(boot_field, by_hand, out_x),
		"a boot over the feet and legs cut at the shin keeps none of itself on the thigh")
	var arm: Array = []
	for pair: Array in [["upper_arm_l", "forearm_l"], ["forearm_l", "hand_l"]]:
		for j: String in pair:
			var q: Vector3 = rest[j]
			arm.append([q.x, q.y, q.z])
	var held_boot := boot.duplicate(true)
	var held_cut: Dictionary = ((held_boot["shell"] as Dictionary)["cuts"] as Array)[0]
	held_cut["near"] = FigureWear._limb_bones("shin_l", rest, {"hips": true})[0]
	held_cut["far"] = arm
	_ok(_skin_on(_skinned(held_boot), by_hand, out_x), "CONTROL: its cut held against the arm's bones keeps skin by the hand")

	var trousers: Dictionary = FigureWear.shelled({"name": "trousers", "parts": [{"shape": "shell", "over": ["torso", "legs"],
		"ease": 1.0, "thickness": 0.5}]})["parts"][0]
	var shin := knee.lerp(rest["foot_l"] as Vector3, 0.5)
	var shin_at := Vector3(absf(shin.x), shin.y, shin.z)
	_ok(_skin_on(_skinned(trousers), shin_at, Vector3.BACK), "trousers over the torso and legs have skin round the shin")
	var unshared := trousers.duplicate(true)
	var all: Array = []
	for p: Dictionary in plain["pieces"]:
		if String(p["name"]) in ["torso", "legs"]:
			all.append_array(FigureParts.strokes_of(p))
	unshared["strokes"] = all
	_ok(not _skin_on(_skinned(unshared), shin_at, Vector3.BACK),
		"CONTROL: the pieces' %d strokes not shared out leave the shin bare" % all.size())

	var skirt: Dictionary = FigureWear.shelled({"name": "a skirt", "parts": [{"shape": "shell", "over": ["torso", "legs"],
		"ease": 1.5, "thickness": 0.5, "hang": "hips", "flare": 0.1, "cuts": [{"at": "hips", "past": 6}]}]})["parts"][0]
	var hips: Vector3 = rest["hips"]
	var from := hips.y - 8.0
	var to := knee.y + 12.0
	var skirt_field := _skinned(skirt)
	var bend := maxf(_bend(skirt_field, hips, Vector3.BACK, from, to), _bend(skirt_field, hips, out_x, from, to))
	_ok(bend < HANG_BEND, "a hung skirt bends %.2f mm at most down its front and side" % (bend * 10.0))
	var bumped := skirt.duplicate(true)
	var mid_thigh := hip.lerp(knee, 0.5)
	# (first: a field keeps only so many strokes)
	(bumped["strokes"] as Array).push_front({"points": [[absf(mid_thigh.x) + 14.0, mid_thigh.y, mid_thigh.z]],
		"size": [10, 10, 10]})
	# (a mirrored sculpt is written on its +x side)
	var bump := _bend(_skinned(bumped), hips, Vector3.RIGHT, from, to)
	_ok(bump > HANG_BEND, "CONTROL: hung over a bump on the thigh, it bends %.2f mm" % (bump * 10.0))
	print("sculpt_shell_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)


# The most the skin of field [param f] bends between readings 2.5 mm apart (centimeters: the change in its reach from one to the
# next), read on rays from the body's middle under [param hips] along [param way] at each height from [param from] down to
# [param to].
func _bend(f: Dictionary, hips: Vector3, way: Vector3, from: float, to: float) -> float:
	var reach := PackedFloat32Array()
	var y := from
	while y > to:
		reach.append(_skin_reach(f, Vector3(0.0, y, hips.z), way))
		y -= 0.25
	var most := 0.0
	for i in range(1, reach.size() - 1):
		most = maxf(most, absf(reach[i + 1] - 2.0 * reach[i] + reach[i - 1]))
	return most


# How far out along [param way] from [param from] the outer face of field [param f]'s skin is, within 36 cm (where the field
# last crosses into it, between two readings 0.3 mm apart); NAN for none.
func _skin_reach(f: Dictionary, from: Vector3, way: Vector3) -> float:
	var pts := PackedVector3Array()
	for i in 1200:
		pts.append(from + way * (0.03 * float(i)))
	var box := AABB(pts[0], Vector3.ZERO).expand(pts[-1])
	var d := Props._sample(f, Props._near(f, box.grow(1.0)), pts)
	var last := -1
	for i in d.size():
		if d[i] < 0.0:
			last = i
	if last < 0 or last >= d.size() - 1:
		return NAN
	return 0.03 * (float(last) + d[last] / (d[last] - d[last + 1]))


# The field of worn shell part [param part] as its sculpt is drawn.
func _skinned(part: Dictionary) -> Dictionary:
	return Props._field_of(Props._strokes(part["strokes"]), bool(part.get("mirror", false)), 0.0,
		Props._shell_of(part["shell"] as Dictionary))


# Whether field [param f] has skin somewhere on the ray from [param from] along [param way], within 25 cm.
func _skin_on(f: Dictionary, from: Vector3, way: Vector3) -> bool:
	var pts := PackedVector3Array()
	for i in 250:
		pts.append(from + way * (0.1 * float(i)))
	var box := AABB(pts[0], Vector3.ZERO).expand(pts[-1])
	for v in Props._sample(f, Props._near(f, box.grow(1.0)), pts):
		if v < 0.0:
			return true
	return false
