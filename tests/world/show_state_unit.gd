extends "res://tests/unit_ok_case.gd"

## What a scene's materials are told of the moment ([ShowState]): the show's time and how much of it has gone, its sky's clouds as
## they shade the land, drifting by the clock alone - the same moment always told the same - and no shade under no sky.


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
	s.under(null)
	s.tick(12.0)
	_ok(is_zero_approx(_told(s)[1]), "THE CONTROL: under no sky there is no shade")
	quit(0 if _fails == 0 else 1)
