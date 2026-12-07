extends "res://tests/unit_ok_case.gd"

## Test for a curve's scale ([CurveEdit]): with a knee, fine near neutral and gathering toward the ends.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=curve_edit_unit`)
##
## - A KNEE GIVES THE MIDDLE ROOM: on a wide range (-48 to +24 dB) the first 3 dB from neutral take more of the height with a knee
##   than without (the control), and the ends are still the range's ends.
## - IT IS ITS OWN INVERSE: every value read back from where it is drawn is itself, with a knee and without, on a log scale too.


func _init() -> void:
	var even := CurveEdit.new()
	even.lo = -48.0
	even.hi = 24.0
	var kneed := CurveEdit.new()
	kneed.lo = -48.0
	kneed.hi = 24.0
	kneed.knee = 4.5
	var room_even := even._y_unit(3.0) - even._y_unit(0.0)
	var room_kneed := kneed._y_unit(3.0) - kneed._y_unit(0.0)
	_ok(room_kneed > room_even * 2.0 and is_equal_approx(kneed._y_unit(-48.0), 0.0) and is_equal_approx(kneed._y_unit(24.0), 1.0),
		"a knee gives the first 3 dB %.3f of the height (the control, even: %.3f), its ends still the range's"
			% [room_kneed, room_even])
	var log_kneed := CurveEdit.new()
	log_kneed.log_scale = true
	log_kneed.lo = 0.25
	log_kneed.hi = 4.0
	log_kneed.neutral = 1.0
	log_kneed.knee = 0.17
	var back := true
	for c: CurveEdit in [even, kneed, log_kneed]:
		for u: float in [0.0, 0.1, 0.37, 0.5, 0.81, 1.0]:
			back = back and is_equal_approx(c._y_unit(c._value_at_unit(u)), u)
	_ok(back, "every value drawn reads back as itself, with a knee, without and on a log scale")
	for c: CurveEdit in [even, kneed, log_kneed]:
		c.free()
	print("curve_edit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
