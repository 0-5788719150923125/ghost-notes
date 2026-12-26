extends "res://tests/unit_ok_case.gd"

## The shade past where a light's shadows reach (src/world/far_shade.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=far_shade_unit`)
##
## - A wall on the land is as high as it stands, where it stands and turned as it is; beside it is the land (the control).
## - A sun's shadows reach past the farthest ground a frame shows, twice as far from twice as high (control: a frame with the
##   horizon in it draws none in), and a sky changed under a light drawn in leaves it the reach it was made with.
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
	var near := SunReach.of(_eye(0.1, 70.0), 9.0 / 16.0)
	var least := 0.1 / sin(deg_to_rad(70.0) - atan(tan(deg_to_rad(20.0)) * sqrt(1.0 + pow(16.0 / 9.0, 2.0))))
	_ok(near * SunReach.FADES > least and near < least * 4.0, "as far as the ground a frame shows, before they fade (%.3f, %.3f)"
		% [near, least])
	_ok(is_equal_approx(SunReach.of(_eye(0.2, 70.0), 9.0 / 16.0), near * 2.0), "twice as far from twice as high")
	_ok(SunReach.of(_eye(0.1, 20.0), 9.0 / 16.0) == INF, "CONTROL: none of it where the horizon shows")
	var key := DirectionalLight3D.new()
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 8.0
	key.shadow_bias = 0.1
	key.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	var state := ShowState.new()
	state.stands = {"map": null}
	state.set("_told", _numbers())
	for _twice in 2:
		state.cast_by(key)
		state.cast_within(key, 0.8)
	_ok(is_equal_approx(key.directional_shadow_max_distance, 1.0) and is_equal_approx(key.shadow_bias, 0.0125)
		and is_equal_approx(key.directional_shadow_pancake_size, 2.5)
		and key.directional_shadow_mode == DirectionalLight3D.SHADOW_ORTHOGONAL,
			"a light drawn in, its bias and its depth with it, one map")
	var steady := true
	for i in 30:
		state.cast_within(key, 0.8 + 0.006 * sin(float(i)))
		steady = steady and is_equal_approx(key.directional_shadow_max_distance, 1.0)
	_ok(steady, "a drifting shot holds its reach, its texels still under every edge")
	_ok(not is_equal_approx(ShowState.held_reach(8.0, 0.8 + 0.006, 0.0), 0.8 + 0.006),
		"CONTROL: a reach fitted to the shot exactly is not one of the steps")
	state.cast_within(key, 0.3)
	_ok(key.directional_shadow_max_distance < 0.6, "drawn in again once the shot needs far less")
	state.cast_within(key, INF)
	_ok(is_equal_approx(key.directional_shadow_max_distance, 8.0) and is_equal_approx(key.shadow_bias, 0.1)
		and key.directional_shadow_mode == DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS, "and let out again as it was made")
	key.free()
	quit(1 if _fails > 0 else 0)


static func _eye(up: float, down: float) -> EyeShot:
	var e := EyeShot.new()
	e.eye = Vector3(0.0, up, 0.0)
	e.at = e.eye + Vector3(0.0, -sin(deg_to_rad(down)), -cos(deg_to_rad(down))) * up
	e.fov = 40.0
	return e


static func _numbers() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(64)
	return out
