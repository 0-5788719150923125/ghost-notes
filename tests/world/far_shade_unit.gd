extends "res://tests/unit_ok_case.gd"

## The shade past where a light's shadows reach (src/world/far_shade.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=far_shade_unit`)
##
## - A wall on the land is as high as it stands, where it stands and turned as it is; beside it is the land (the control).
## - What hangs in the air is left out, and so is what goes about.


func _land() -> Landform:
	var land := Landform.new()
	land.spec = {}
	land.grid = Landform.GRID
	land.rows = Landform.GRID
	land.rect = Rect2(-500, -500, 1000, 1000)
	land.heights.resize(Landform.GRID * Landform.GRID)
	land.heights.fill(2.0)
	land.set("_cell", 1000.0 / float(Landform.GRID - 1))
	return land


func _wall(yaw: float, bottom := 2.0) -> Distribution.Placed:
	var p := Distribution.Placed.new()
	p.at = PackedVector2Array([Vector2(50, 0)])
	p.size = PackedVector3Array([Vector3(80, 40, 4)])
	p.bottom = PackedFloat32Array([bottom])
	p.yaw = PackedFloat32Array([yaw])
	p.copies = {"a": null}
	return p


func _high(p: Distribution.Placed, at: Vector2) -> float:
	var all: Array[Distribution.Placed] = [p]
	var told := FarShade.of(_land(), all)
	var rect: Rect2 = told["rect"]
	var q := (at * 0.01 - rect.position) / rect.size * float(FarShade.PX)
	return (told["heights"] as PackedFloat32Array)[int(q.y) * FarShade.PX + int(q.x)] * 100.0


func _init() -> void:
	_ok(absf(_high(_wall(0.0), Vector2(80, 0)) - 36.0) < 0.5, "a wall stands over the land")
	_ok(absf(_high(_wall(0.0), Vector2(50, 30)) - 2.0) < 0.1, "CONTROL: beside it is the land")
	_ok(_high(_wall(90.0), Vector2(50, 30)) > 30.0 and _high(_wall(90.0), Vector2(80, 0)) < 3.0,
		"turned a quarter it runs the other way")
	_ok(_high(_wall(0.0, 60.0), Vector2(50, 0)) < 3.0, "what hangs in the air is left out")
	var goes := _wall(0.0)
	goes.moving = true
	_ok(_high(goes, Vector2(50, 0)) < 3.0, "and what goes about")
	_ok(FarShade.picture({}).is_empty(), "no land, no picture")
	quit(1 if _fails > 0 else 0)
