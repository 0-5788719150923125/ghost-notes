extends "res://tests/unit_ok_case.gd"

## stroke_bones_unit - a figure's points weighted by what made them ([method FigureBuild.stroke_bones]), and how concave each is
## for the ink at creases ([method FigureBuild.creases]).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=stroke_bones_unit`)
##
## - A POINT MADE BY A STROKE THAT NAMES ITS BONE FOLLOWS THAT BONE (CONTROL: with no bone named it keeps its weights by
##   distance).
## - ON THE RIGHT OF A MIRRORED PIECE IT FOLLOWS THE BONE'S MIRROR.
## - WHERE TWO STROKES MEET, THE BONE'S SHARE FALLS AWAY: a point as near the other stroke keeps its weights.
## - A FOLD'S VALLEY IS CONCAVE (CONTROL: a ridge is not).


func _initialize() -> void:
	print("stroke_bones_unit")
	var sk := Skeleton3D.new()
	for n: String in ["chest", "upper_arm_l", "upper_arm_r"]:
		sk.add_bone(n)
	var chest := sk.find_bone("chest")
	var arm_l := sk.find_bone("upper_arm_l")
	var arm_r := sk.find_bone("upper_arm_r")
	var piece := {"blend": 2.0, "strokes": [{"points": [[0, 0, 0, 6], [0, 20, 0, 6]]},
		{"points": [[20, 18, 0]], "size": [8, 8, 8], "bone": "upper_arm_l"}]}
	# (a point on the cap, one on the cap's mirror, and one on the body far from it)
	var cm := PackedVector3Array([Vector3(24, 18, 0), Vector3(-24, 18, 0), Vector3(6, 2, 0)])
	var base := FigureBuild.weights(cm, [[Vector3(0, 0, 0), Vector3(0, 20, 0), chest]], 2.0)
	var got := FigureBuild.stroke_bones(piece, cm, [(base[0] as PackedInt32Array).duplicate(),
		(base[1] as PackedFloat32Array).duplicate()], sk, true)
	var w_of := func(w: Array, vi: int, bone: int) -> float:
		var out := 0.0
		for k in FigureBuild.BONES_PER:
			if (w[0] as PackedInt32Array)[vi * FigureBuild.BONES_PER + k] == bone:
				out += (w[1] as PackedFloat32Array)[vi * FigureBuild.BONES_PER + k]
		return out
	_ok(float(w_of.call(got, 0, arm_l)) > 0.9, "a point made by a stroke naming its bone follows it: %.2f"
		% float(w_of.call(got, 0, arm_l)))
	_ok(float(w_of.call(got, 1, arm_r)) > 0.9, "on the right of a mirrored piece, the bone's mirror: %.2f"
		% float(w_of.call(got, 1, arm_r)))
	_ok(float(w_of.call(got, 2, chest)) > 0.99, "a point made by the body's own stroke keeps its weights: %.2f"
		% float(w_of.call(got, 2, chest)))
	var bare := piece.duplicate(true)
	(bare["strokes"][1] as Dictionary).erase("bone")
	var kept := FigureBuild.stroke_bones(bare, cm, base, sk, true)
	_ok(float(w_of.call(kept, 0, chest)) > 0.99, "CONTROL: with no bone named, the cap keeps its weights by distance")
	var seam := PackedVector3Array([Vector3(11.0, 18, 0)])
	var at_seam := FigureBuild.stroke_bones(piece, seam, FigureBuild.weights(seam, [[Vector3(0, 0, 0), Vector3(0, 20, 0), chest]],
		2.0), sk, true)
	_ok(float(w_of.call(at_seam, 0, arm_l)) < 0.9, "where the strokes meet, the bone's share falls away: %.2f"
		% float(w_of.call(at_seam, 0, arm_l)))
	# (a strip folded along its middle: up at both sides is a valley, down a ridge; its normals up)
	var up := PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	var strip := PackedInt32Array([0, 2, 1, 1, 2, 3, 2, 4, 3, 3, 4, 5])
	var valley := FigureBuild.creases(PackedVector3Array([Vector3(-1, 1, 0), Vector3(-1, 1, 1), Vector3(0, 0, 0),
		Vector3(0, 0, 1), Vector3(1, 1, 0), Vector3(1, 1, 1)]), up, strip)
	var ridge := FigureBuild.creases(PackedVector3Array([Vector3(-1, -1, 0), Vector3(-1, -1, 1), Vector3(0, 0, 0),
		Vector3(0, 0, 1), Vector3(1, -1, 0), Vector3(1, -1, 1)]), up, strip)
	_ok(valley[2] > 0.3, "a fold's valley is concave, for the ink at creases: %.2f" % valley[2])
	_ok(is_zero_approx(ridge[2]), "CONTROL: a ridge is not: %.2f" % ridge[2])
	sk.free()
	print("stroke_bones_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
