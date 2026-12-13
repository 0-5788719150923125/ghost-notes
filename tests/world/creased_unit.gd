extends "res://tests/unit_ok_case.gd"

## creased_unit - a card creased into panels and stood on two hinged leaves ([Creased]), with no tree, on a folding screen of four
## panels on a floor and on a greeting card opened by its cover:
##
## - a screen's panels are each as wide as their share of it, its creases zigzag from the one asked (the control: turned no way,
##   it stands in a line), all of them turned as one on asking; more than it may have are left out;
## - on an open floor a screen's creases stand straight up; as a card's cover closes they lean, square to both feet, and lie in
##   the leaves at last: closed, there is no lean;
## - its corners are told the crease they stand on and their panel's other;
## - stood, its shader is told a foot for every slot, each on the leaf its side says.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=creased_unit`)


func _init() -> void:
	var u := Creased.creases([0.25, 0.5, 0.75])
	var zig: Array = [30.0, -30.0, 30.0, -30.0]
	var feet := Creased.feet(u, zig, 2, 0.0, 2.0)
	var even := true
	for i in 4:
		even = even and absf(feet[i].distance_to(feet[i + 1]) - 0.5) < 1e-5
	_ok(u.size() == 5 and even and feet[2] == Vector2.ZERO and absf(feet[1].y - feet[3].y) < 1e-5 and absf(feet[0].y) < 1e-5
		and absf(feet[1].y) > 0.2,
		"a screen's four panels are even and zigzag (%s)" % feet)
	_ok(Array(Creased.feet(u, [], 2, 0.0, 2.0)).all(func(p: Vector2) -> bool: return p.y == 0.0), "control: turned no way, it stands in a line")
	var about := Creased.feet(u, zig, 2, 90.0, 2.0)
	_ok(about[4].distance_to(Vector2(feet[4].y, -feet[4].x)) < 1e-5, "its panels turned as one, the whole screen is turned (%s)"
		% about[4])
	_ok(Creased.creases(range(40).map(func(i: int) -> float: return i / 40.0)).size() == Creased.MOST + 1, "a card has at most %d panels" % Creased.MOST)
	_ok(Creased.crease(Vector3.LEFT, Vector3.RIGHT, 70.0).is_equal_approx(Vector3.UP),
		"on an open floor a crease stands straight up")
	var square := true
	var leaning := true
	var last := 1.0
	for deg: float in [150.0, 110.0, 70.0, 30.0]:
		var cover := Vector3(cos(deg_to_rad(deg)), sin(deg_to_rad(deg)), 0.0)
		var lean := Creased.crease(cover, Vector3.RIGHT, 60.0)
		for leaf: Vector3 in [cover, Vector3.RIGHT]:
			square = square and absf(lean.dot(leaf * sin(deg_to_rad(60.0)) - Vector3(0.0, 0.0, cos(deg_to_rad(60.0))))) < 1e-5
		leaning = leaning and lean.y < last + 1e-5 and lean.y > 0.0
		last = lean.y
	_ok(square and leaning, "a closing card's crease leans over, square to both its feet (%.2f up at 30 degrees)" % last)
	_ok(Creased.crease(Vector3.RIGHT, Vector3.RIGHT, 60.0) == Vector3.ZERO, "closed, there is none")
	var a := Creased.panels(u).surface_get_arrays(0)
	var told: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
	_ok(told.size() == 16 and told[0] == Vector2(0, 1) and told[1] == Vector2(1, 0) and told[15] == Vector2(4, 3),
		"each corner is told its crease and its panel's other")
	var m := Creased.made(Color.WHITE)
	Creased.stood(m, null, Rect2(0, 0, 1, 1), true, u, feet, 0.4, Vector3.UP, Creased.Leaves.new())
	var foot: PackedVector3Array = (m.material_override as ShaderMaterial).get_shader_parameter("foot")
	_ok(foot.size() == Creased.MOST + 1 and foot[0].z == -1.0 and foot[4].z == 1.0 and is_equal_approx(foot[0].x, -feet[0].x),
		"each foot stands on its own side's leaf")
	m.free()
	print("creased_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
