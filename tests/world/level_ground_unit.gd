extends "res://tests/unit_ok_case.gd"

## Where what must stand level stands (src/world/level_ground.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=level_ground_unit`)
##
## - On level ground a thing stays where it was put; on a slope beside level ground it goes onto the level.
## - On a slope with nothing level near, one whose row says how level is left out (control: one that does not, stands).
## - On the floor of a deep course it keeps to that (control: from a shallow one's bed it goes up onto the bank).
## - A thing at a place written down goes to the nearest good spot, dry where it must be, and stands however steep the land.
##   Control: one scattered there, asking as much, is left out.
## - What grows is not built, and a row laid along a street asks nothing.


# Level where x is below 0, as steep as `slope` from there on.
func _land(slope: float) -> Landform:
	var land := Landform.new()
	land.spec = {}
	land.grid = 201
	land.rows = 201
	land.rect = Rect2(-200, -200, 400, 400)
	land.heights.resize(201 * 201)
	for j in 201:
		for i in 201:
			land.heights[j * 201 + i] = maxf(i * 2.0 - 200.0, 0.0) * slope
	land.set("_cell", 2.0)
	return land


func _init() -> void:
	var row := {"layout": {"use": "scatter"}, "level": 0.1}
	var none: Array[Courses.Line] = []
	var land := _land(1.0)
	var on := LevelGround.of(row, land, none)
	_ok(on.spot(Vector2(-50, 0), 8, 8, 0, true) == Vector2(-50, 0), "on the level it stays")
	var moved := on.spot(Vector2(6, 40), 8, 8, 0, true)
	_ok(moved.is_finite() and moved.x < 0.0 and on.falls(moved, 8, 8, 0) <= 0.1, "off a slope onto the level beside it: %s"
		% moved)
	_ok(on.spot(Vector2(150, 0), 8, 8, 0, true) == Vector2.INF, "with nothing level near it is left out")
	var lax := LevelGround.of({"layout": {"use": "scatter"}}, land, none)
	_ok(lax.spot(Vector2(150, 0), 8, 8, 0, true).is_finite(), "CONTROL: a row that does not say stands all the same")
	_ok(lax.spot(Vector2(150, 0), 8, 8, 0, false) == Vector2(150, 0), "and what need not be level stays")
	_ok(LevelGround.of({"layout": {"use": "along"}}, land, none) == null, "what is laid along a street asks nothing")
	_ok(LevelGround.built({"wall": {"kind": "stone"}}) and not LevelGround.built({"leaf": {"kind": "plant"}}),
		"what grows is not built")
	_ok(LevelGround.built({"wall": {"kind": "stone"}, "door": {"kind": "wood"}, "roof": {"kind": "plant"}}),
		"a cottage under thatch is built")
	_ok(not LevelGround.built({"trunk": {"kind": "wood"}, "leaves": {"kind": "plant"}}), "CONTROL: a tree with its trunk is not")
	var deep := Courses.of([{"key": "rift", "through": [[20, -180], [20, 180]], "wide": 40, "rise": -200, "bend": 60}], 1)
	var kept := LevelGround.of({"layout": {"use": "scatter"}}, land, deep).spot(Vector2(6, 40), 8, 8, 0, true)
	_ok(kept.x >= 0.0 and kept.x <= 40.0, "on the floor of a deep course it is not moved out of it: %s" % kept)
	var shallow := Courses.of([{"key": "brook", "through": [[20, -180], [20, 180]], "wide": 40, "rise": -1, "bend": 60}], 1)
	_ok(LevelGround.of({"layout": {"use": "scatter"}}, land, shallow).spot(Vector2(6, 40), 8, 8, 0, true).x < 0.0,
		"CONTROL: off a shallow one's bed it is")
	var placed := {"layout": {"use": "places"}, "level": 0.1, "only_on": "land"}
	_ok(LevelGround.of(placed, land, none).spot(Vector2(150, 0), 8, 8, 0, false).is_finite(),
		"at a place written down it stands however steep")
	var wet := _land(0.5)
	wet.spec = {"water": {"level": 10.0}}
	var dried := LevelGround.of(placed, wet, none).spot(Vector2(10, 0), 8, 8, 0, false)
	_ok(dried.x > 20.0 and wet.wet_at(dried.x - 4.0, dried.y) <= 0.0, "...and out of the water: %s" % dried)
	_ok(LevelGround.of({"layout": {"use": "scatter"}, "level": 0.1}, wet, none).spot(Vector2(10, 0), 8, 8, 0, false)
		== Vector2(10, 0), "CONTROL: one scattered is left in it")
	var road := Courses.of([{"key": "road", "through": [[-50, -180], [-50, 180]], "road": 10, "bend": 60}], 1)
	var off := LevelGround.of(placed, land, road).spot(Vector2(-50, 0), 8, 8, 0, false)
	_ok(absf(off.x + 50.0) >= 8.9, "...and off a road: %s" % off)
	quit(1 if _fails > 0 else 0)
