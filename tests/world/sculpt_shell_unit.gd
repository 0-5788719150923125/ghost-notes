extends "res://tests/unit_ok_case.gd"

## sculpt_shell_unit - a sculpt held as a skin off its strokes ([method Props._shell_of]), copies along a path, things kept off a
## body ([method Props.kept_out]) and a worn thing's `shell` parts made over the plain body ([method FigureWear.shelled]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=sculpt_shell_unit`)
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
			torso_n = (p["strokes"] as Array).size()
	var cuts: Array = (vest["shell"] as Dictionary)["cuts"]
	_ok(String(vest["shape"]) == "sculpt" and (vest["strokes"] as Array).size() == torso_n and cuts.size() == 1
		and float((cuts[0] as Dictionary)["toward"][0]) > 0.9,
		"a worn shell is a sculpt over the torso's %d strokes, its right cut made on the left: %s" % [torso_n, str(cuts)])
	_ok(JSON.stringify(made["parts"][1]) == JSON.stringify(thing["parts"][1]),
		"CONTROL: a part that is no shell is left as written")
	print("sculpt_shell_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
