extends "res://tests/unit_ok_case.gd"

## thirds_unit - where a shot's subject stands in the picture ([Thirds]):
##
## - turned, what was looked at lands as far across and up as it says, whatever way and however steeply the eye looks, its horizon
##   level, the eye where it was and looking as far (control: left alone, it is in the middle);
## - an upright frame keeps it in the middle; a hand's own is laid over the shots it names and no other, the list left as it was.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=thirds_unit`)


func _init() -> void:
	var wide := 16.0 / 9.0
	var worst := 0.0
	var level := 0.0
	var moved := 0.0
	for way in 8:
		for high: float in [-3.0, -0.4, 0.0, 0.6, 2.5]:
			for to: Vector2 in [Vector2(0.33, 0.0), Vector2(-0.33, 0.33), Vector2(0.2, -0.3)]:
				var eye := Vector3(1.0, 2.0, -3.0)
				var at := eye + Vector3(sin(way * TAU / 8.0), high, cos(way * TAU / 8.0)) * 2.0
				var s := EyeShot.of(eye, at, 40.0)
				Thirds.turned(s, to, wide)
				var cam := s.transform()
				var on: Variant = Cameras.project(cam, 40.0, at, wide)
				worst = maxf(worst, Vector2(on).distance_to(Vector2(0.5 + to.x * 0.5, 0.5 - to.y * 0.5)) if on != null else INF)
				level = maxf(level, absf(cam.basis.x.y))
				moved = maxf(moved, absf(s.eye.distance_to(s.at) - eye.distance_to(at)) + s.eye.distance_to(eye))
	_ok(worst < 0.001, "it stands where it is framed: %.5f off at the worst" % worst)
	_ok(level < 0.0001 and moved < 0.0001, "the horizon level, the eye left where it is: %.5f, %.5f" % [level, moved])
	var plain := EyeShot.of(Vector3.ZERO, Vector3(0, 0, -2), 40.0)
	Thirds.turned(plain, Vector2.ZERO, wide)
	_ok(Vector2(Cameras.project(plain.transform(), 40.0, Vector3(0, 0, -2), wide)).is_equal_approx(Vector2(0.5, 0.5)),
		"CONTROL: framed nowhere, it is in the middle")
	var list := [{"key": "a"}, {"key": "b"}]
	var how := {"b": {"aside": 0.33}}
	var over := Thirds.over(list, how)
	_ok(Thirds.of(over[1], wide) == Vector2(0.33, 0.0) and Thirds.of(over[0], wide) == Vector2.ZERO
		and not (list[1] as Dictionary).has("aside"), "a hand's own is that shot's alone")
	_ok(Thirds.of(over[1], 9.0 / 16.0) == Vector2.ZERO, "an upright frame keeps it in the middle")
	_ok(is_same(Thirds.over(list, {"b": {"lens": 30.0}}), list), "...and a row that says nothing of it changes nothing")
	quit(0 if _fails == 0 else 1)
