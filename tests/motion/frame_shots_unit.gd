extends "res://tests/unit_ok_case.gd"

## frame_shots_unit - a run of framed pictures, each a shot ([FrameShots]): photographs on a light table, tall and wide. No
## renderer.
##
## - A shot's draws are the session's and its own: the same again, another for another (control: another seed is another run).
## - Held still by the camera's dial every shot is framed alike and the angle never walks; let move, it walks within its bound.
## - From where a shot puts the eye the picture fills as much of the frame's height as it drew; one that must be seen whole is
##   inside the frame both ways (control: a wide one framed on its height is not).
## - It aims a little toward the middle of the table.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=frame_shots_unit`)

const ROW := {"pull": 0.25, "contain": 0.9, "nod": 3.0}


func _init() -> void:
	var row := {"sort": "panels"}
	var a := _run(7, row, 1.0)
	_ok(a == _run(7, row, 1.0) and a != _run(8, row, 1.0), "a run is its seed's own (control: another seed is another)")
	var still := _run(7, row, 0.0)
	var alike := still.all(func(v: Vector3) -> bool: return v == still[0] and v.y == 0.0 and v.z == 0.0)
	var bound := 2.0 * Cameras.value(row, "swing") * 2.0
	var wild := _run(7, row, 2.0)
	_ok(alike and bound > 0.0 and wild.all(func(v: Vector3) -> bool: return absf(v.y) <= bound + 1e-4)
		and wild.any(func(v: Vector3) -> bool: return absf(v.y) > bound * 0.5),
		"held still every shot is alike; let move, the angle walks within %.1f degrees" % bound)
	var s := FrameShots.new(ROW)
	s.fill = 0.8
	var fov := 30.0
	var half := tan(deg_to_rad(fov) * 0.5)
	var print_size := Vector2(3.0, 0.8)
	var plain := s.far(print_size, 90.0, false, fov, 1.5)
	var whole := s.far(print_size, 90.0, true, fov, 1.5)
	_ok(is_equal_approx(print_size.y / (plain * 2.0 * half), 0.8), "a picture fills its share of the frame's height")
	_ok(print_size.x / (whole * 2.0 * half * 1.5) <= 0.9 + 1e-4 and print_size.x / (plain * 2.0 * half * 1.5) > 1.0,
		"one seen whole is inside the frame both ways (control: framed on its height a wide one is not)")
	_ok(s.aim(Rect2(0.0, 0.0, 2.0, 2.0), Vector2(5.0, 1.0)).is_equal_approx(Vector2(2.0, 1.0)),
		"it aims toward the table's middle")
	print("frame_shots_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## Sixty shots: each one's fill, walk and nod.
static func _run(seed: int, row: Dictionary, sev: float) -> Array[Vector3]:
	var s := FrameShots.new(ROW)
	s.begin(seed)
	var out: Array[Vector3] = []
	for i in 60:
		s.draw(i, row, sev)
		out.append(Vector3(s.fill, s.walk, s.nod))
	return out
