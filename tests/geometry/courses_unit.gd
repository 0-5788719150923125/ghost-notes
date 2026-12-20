extends "res://tests/unit_ok_case.gd"

## Lines across a whole world (src/geometry/courses.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=courses_unit`)
##
## - a course passes through every place written for it, and wanders where none is; a place's distance aside of it is the true one
##   near it, above 0 to its right. Control: the same course with no wander runs straight.
## - where two courses cross, a place on both.
## - written back on itself it is said so.


func _init() -> void:
	var rows: Array = [{"key": "wall", "through": [[-300, 40], [-60, -10], [0, 0], [220, 60]], "wander": 60, "bend": 300},
		{"key": "road", "turn": 90, "wander": 40, "bend": 200}]
	var cs := Courses.of(rows, 7)
	var wall := cs[0]
	for p: Array in rows[0]["through"]:
		_ok(absf(wall.aside(Vector2(p[0], p[1]))) < 0.6, "it passes through %s (%.2f off)" % [p, wall.aside(Vector2(p[0], p[1]))])
	var line := wall.line(-2000.0, 2000.0, 2.0)
	var dice := Roll.rng(3, "courses")
	var worst := 0.0
	var sides := 0
	for _i in 200:
		var s := dice.randf_range(-1500.0, 1500.0)
		var p := wall.point(s) + Vector2(dice.randf_range(-30.0, 30.0), dice.randf_range(-30.0, 30.0))
		var near := INF
		for q in line:
			near = minf(near, q.distance_to(p))
		worst = maxf(worst, absf(absf(wall.aside(p)) - near))
		var right := wall.heading(s).orthogonal() * -1.0
		sides += 1 if wall.aside(wall.point(s) + right * 12.0) > 0.0 and wall.aside(wall.point(s) - right * 12.0) < 0.0 else 0
	_ok(worst < 3.0, "a place's distance aside is the true one (%.2f cm off at the worst)" % worst)
	_ok(sides == 200, "its right is above 0 and its left below (%d of 200)" % sides)
	var strays := 0.0
	for s in range(400, 4000, 50):
		strays = maxf(strays, absf(wall.off(s) - wall.off(4000.0)))
	_ok(strays > 20.0, "past its last place it wanders (%.0f cm)" % strays)
	var shore := {"key": "coast", "at": [-300, 0], "turn": 90, "sea": "right"}
	var down := Courses.of([{"key": "road", "road": 5}, shore], 7)[0]
	var runs := down.within(-1.0, 1000.0, 5.0)
	_ok(runs.size() == 1 and runs[0][0].x > -300.0 and runs[0][0].x < -200.0 and runs[0][runs[0].size() - 1].x > 990.0,
		"a road ends where it comes to the sea, and goes on inland")
	_ok(Courses.of([{"key": "road", "road": 5}], 7)[0].within(-1.0, 1000.0, 5.0)[0][0].x < -990.0, "(with no sea it goes on)")
	var straight := Courses.of([{"key": "wall", "at": [0, 5]}], 7)[0]
	_ok(straight.point(900.0).is_equal_approx(Vector2(900.0, 5.0)), "the control: with no wander it runs straight")
	var met := Courses.crossings(wall, cs[1].line(-1500.0, 1500.0))
	_ok(met.size() % 2 == 1, "a road from one side to the other crosses it (%d times)" % met.size())
	for m: Array in met:
		_ok(absf(wall.aside(m[0])) < 0.5 and absf(cs[1].aside(m[0])) < 0.8, "...at a place on both")
	_ok(Courses.problems([{"key": "a", "through": [[0, 0], [50, 0], [20, 5]]}]).size() == 1, "back the way it came is said")
	_ok(Courses.problems(rows).is_empty() and Courses.problems([{"key": "x"}], PackedStringArray(["x"])).size() == 1,
		"a name taken is said, and what is right is not")
	print("courses_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
