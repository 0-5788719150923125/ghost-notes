extends "res://tests/unit_ok_case.gd"

## fountain_unit - water thrown and falling ([Fountain]):
##
## - what leaves a nozzle climbs as high as it is asked and comes down where and when gravity has it (control: with half the pull
##   it is in the air longer);
## - a fountain has its drops, a sheet for each bowl and a pool, and is as large as its place's meter makes it.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=fountain_unit`)


func _init() -> void:
	var v := Fountain.thrown(2.0, 1.0, 1.5, 9.81)
	var top := v.y * v.y / (2.0 * 9.81)
	var ends := v.y * v.z - 0.5 * 9.81 * v.z * v.z
	_ok(is_equal_approx(top, 2.0) and absf(ends + 1.0) < 0.001 and is_equal_approx(v.x * v.z, 1.5),
		"up two, down three, one and a half across: %s" % v)
	_ok(Fountain.thrown(2.0, 1.0, 1.5, 4.9).z > v.z * 1.3, "CONTROL: with half the pull it is longer in the air")
	var one := {"key": "a", "at": [100, 0, 0], "pool": 2.0,
		"jets": [{"up": 2.0, "lands": 0.5, "high": 1.0}, {"ring": 1.5, "count": 6, "up": 1.0, "lands": 0.8}],
		"falls": [{"ring": 0.8, "high": 1.0}]}
	var made := Fountain.fountains({"fountains": [one]}, 0.01)
	_ok(made.size() == 1 and made[0].has_node("Drops") and made[0].has_node("Sheet") and made[0].has_node("Pool"),
		"its drops, its sheet, its pool")
	var drops := (made[0].get_node("Drops") as MultiMeshInstance3D).multimesh
	_ok(drops.instance_count > 500 and drops.instance_count <= Fountain.MOST + 7 * Fountain.LEAPS, "of many drops: %d"
		% drops.instance_count)
	_ok(is_equal_approx(made[0].position.x, 1.0), "where it is said to be")
	made[0].call(&"tick", 4.0, 0.2)
	made[0].free()
	print("fountain_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
