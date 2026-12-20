extends "res://tests/unit_ok_case.gd"

## The ground people have made (src/world/aprons.gd): a unit of tests/world/world_units_check.gd (`-- --only=aprons_unit`)
##
## - Round a house its own ground, turned as it is, and out past that none (the control).
## - A path from its front to a lane near enough, none to one too far.
## - A patch is the ground it says, round or square, or a ring of it; one aboard a torn piece is apart from those under it.


func _at(made: Dictionary, p: Vector2) -> Vector2i:
	var image: Image = made["image"]
	var rect: Rect2 = made["rect"]
	var q := (p * 0.01 - rect.position) / rect.size * Vector2(image.get_size())
	if q.x < 0.0 or q.y < 0.0 or q.x >= image.get_width() or q.y >= image.get_height():
		return Vector2i.ZERO
	var c := image.get_pixelv(Vector2i(q))
	return Vector2i(roundi(c.r * 255.0 / Aprons.APART), int(c.g > 0.5))


func _house(yaw: float) -> Distribution.Placed:
	var p := Distribution.Placed.new()
	p.at = PackedVector2Array([Vector2(20, 10)])
	p.size = PackedVector3Array([Vector3(20, 6, 4)])
	p.bottom = PackedFloat32Array([0.0])
	p.yaw = PackedFloat32Array([yaw])
	p.copies = {"a": null}
	p.apron = Schema.filled({"ground": "gravel", "wide": 2.0, "path": 2.0, "far": 30.0}, Aprons.SCHEMA)
	return p


func _init() -> void:
	var one: Array[Distribution.Placed] = [_house(0.0)]
	var made := Aprons.of(one, [], [])
	_ok(_at(made, Vector2(31, 10)) == Vector2i(2, 1), "gravel past its wall")
	_ok(_at(made, Vector2(20, 20)).y == 0, "CONTROL: none farther out")
	one = [_house(90.0)]
	made = Aprons.of(one, [], [])
	_ok(_at(made, Vector2(20, 20)) == Vector2i(2, 1) and _at(made, Vector2(31, 10)).y == 0, "turned as the house is")
	made = Aprons.of([] as Array[Distribution.Placed], [{"at": [0, 0], "size": [40, 40], "ground": "sand"},
		{"at": [100, 0], "size": [40, 40], "ground": "concrete", "shape": "square"}], [])
	_ok(_at(made, Vector2.ZERO) == Vector2i(6, 1) and _at(made, Vector2(17, 17)).y == 0, "a round yard of sand, its corners bare")
	_ok(_at(made, Vector2(117, 17)) == Vector2i(3, 1), "a square one to its corners")
	var said := [{"at": [0, 0], "size": [80, 80], "ground": "lawn", "inner": 0.5, "aboard": true}, {"at": [0, 0], "size": [8, 8]}]
	made = Aprons.of([] as Array[Distribution.Placed], Aprons.patches(said, true), [])
	_ok(_at(made, Vector2(30, 0)) == Vector2i(7, 1) and _at(made, Vector2(10, 0)).y == 0, "a ring of lawn, bare in the middle")
	_ok(Aprons.patches(said, false).size() == 1, "what is aboard a torn piece is told from what is under it")
	_ok(Aprons.of([] as Array[Distribution.Placed], [], []).is_empty(), "with none asked for there is none")
	_ok(not Aprons.problems([{"at": [0, 0], "size": [4, 4], "ground": "lava"}], "land").is_empty(),
		"a ground there is none of is said")
	quit(1 if _fails > 0 else 0)
