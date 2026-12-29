extends "res://tests/unit_ok_case.gd"

## What a scene's materials are told of the moment ([ShowState]): the show's time and how much of it has gone, its sky's clouds as
## they shade the land, drifting by the clock alone - the same moment always told the same - and no shade under no sky; the wind
## its cloth moves in, and none in still air; how far down its light reaches where the place goes deep, until the share it says
## (control: told of no depth, nothing is dark).


static func _told(s: ShowState) -> PackedFloat32Array:
	return s._image.get_data().to_float32_array()


func _init() -> void:
	var sky := SkyField.sanitize({"clouds": 0.5, "cloud_shadow": 0.7, "cloud_drift": 0.8, "sun_height": 30, "cloud_size": 2.0})
	var s := ShowState.of(sky, 5, 0.3)
	s.tick(12.0, 0.25)
	var at := _told(s)
	_ok(is_equal_approx(at[0], 12.0) and is_equal_approx(at[11], 0.25) and is_equal_approx(at[10], 0.3),
		"the show's time, its share and its water are told")
	_ok(is_equal_approx(at[1], 0.7) and is_equal_approx(at[8], ShowState.ACROSS * 2.0),
		"...and its sky's shade, as large as its clouds")
	s.tick(40.0)
	var later := _told(s)
	_ok(later[4] > at[4], "the shade drifts with the clock")
	s.tick(12.0, 0.25)
	_ok(_told(s) == at, "the same moment is told the same")
	var low := ShowState.of(SkyField.sanitize({"clouds": 0.5, "cloud_shadow": 0.7, "sun_height": 1}), 5)
	low.tick(0.0)
	var lean := _told(low)
	_ok(Vector2(lean[6], lean[7]).length() <= ShowState.SLANT_MOST + 0.001,
		"no sun is so low that the shade is carried past its most")
	var blows := Weather.plan(Surroundings.values_of(Surroundings.element({"kind": "wind", "seed": 5, "strength": 0.6,
		"turn": 30.0})),
		Winds.plan({"from": 90.0, "strength": 0.6, "gusts": 0.4, "every": 30.0}, 3), {"air": {"scale": 0.001, "open": 20.0}},
			"state", 1)
	s.tick(12.0, 0.25, blows)
	var windy := _told(s)
	_ok(Vector2(windy[12], windy[13]).length() > 0.05 and windy[14] == 1.0, "the wind is told")
	s.tick(12.0, 0.25)
	_ok(Vector2(_told(s)[12], _told(s)[13]) == Vector2.ZERO, "THE CONTROL: still air is told as none")
	s.under(null)
	s.tick(12.0)
	_ok(is_zero_approx(_told(s)[1]), "THE CONTROL: under no sky there is no shade")
	_ok(is_zero_approx(_told(s)[34]), "THE CONTROL: told of no depth, no light fails")
	s.deepen({"from": -10.0, "gone": -80.0, "until": 0.7})
	s.tick(12.0, 0.5)
	var deep := _told(s)
	_ok(is_equal_approx(deep[32], -0.1) and is_equal_approx(deep[33], -0.8) and deep[34] == 1.0, "where the light fails is told")
	s.tick(12.0, 0.75)
	_ok(is_zero_approx(_told(s)[34]), "...and no more once the eye is down in it")
	s.deepen(null)
	s.tick(12.0, 0.5)
	_ok(is_zero_approx(_told(s)[34]), "a place with no depth takes it back")
	quit(0 if _fails == 0 else 1)
