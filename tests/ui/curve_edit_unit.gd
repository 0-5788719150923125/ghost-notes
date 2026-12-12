extends "res://tests/unit_ok_case.gd"

## Test for a curve's scale ([CurveEdit]): with a knee, fine near neutral and gathering toward the ends.
##
##   a unit of tests/ui/ui_units_check.gd (`-- --only=curve_edit_unit`)
##
## - A KNEE GIVES THE MIDDLE ROOM: on a wide range (-48 to +24 dB) the first 3 dB from neutral take more of the height with a knee
##   than without (the control), and the ends are still the range's ends.
## - IT IS ITS OWN INVERSE: every value read back from where it is drawn is itself, with a knee and without, on a log scale too.
## - A LONE POINT MOVES UP AND DOWN ONLY: dragged sideways, it keeps its place along and takes the new value (control: one of two
##   points dragged so moves along too).
## - A DRAG IS SAID ON ITS RELEASE: not while the point moves, once when the button comes up; a release that never arrived (its
##   window lost the pointer) is read off the next move with the button up, which moves nothing.
## - WHAT IS HEARD: the curve heard at a place is its value the heard share of the way from neutral - all of it at 1, half the
##   dB at a half, a multiplier's log halved, nothing past the end where the share is 0; and a tail puts the end that far in
##   from the box's right.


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
	# a lone point moves up and down only
	var one := CurveEdit.new()
	one.size = Vector2(200, 60)
	one.lo = -12.0
	one.hi = 12.0
	one.points = [[0.3, 0.0]]
	_drag(one, one._to_px(0.3, 0.0), one._to_px(0.8, 6.0))
	_ok(is_equal_approx(float(one.points[0][0]), 0.3) and float(one.points[0][1]) > 4.0,
		"a lone point dragged sideways keeps its place along (%.2f) and takes the new value (%.2f)" % [float(one.points[0][0]),
			float(one.points[0][1])])
	one.points = [[0.3, 0.0], [0.9, 0.0]]
	_drag(one, one._to_px(0.3, 0.0), one._to_px(0.6, 6.0))
	_ok(absf(float(one.points[0][0]) - 0.6) < 0.02, "control: one of two points dragged so moves along too (%.2f)"
		% float(one.points[0][0]))
	# a drag is said once, on its release; a release missed is read off the next move
	var said := [0]
	one.edited.connect(func() -> void: said[0] += 1)
	one.points = [[0.3, 0.0], [0.9, 0.0]]
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = one._to_px(0.3, 0.0)
	one._gui_input(down)
	for k in 4:
		_move(one, one._to_px(0.3 + 0.05 * k, 1.0 + k))
	_ok(said[0] == 0 and one._drag == 0, "a curve is said while its point is still dragged (%d times)" % said[0])
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	one._input(up)
	_ok(said[0] == 1 and one._drag < 0, "a drag let go is not said once (%d times)" % said[0])
	down.position = one._to_px(float(one.points[0][0]), float(one.points[0][1]))
	one._gui_input(down)
	_move(one, one._to_px(0.5, 2.0))
	var at := (one.points[0] as Array).duplicate()
	_ok(one._drag == 0 and is_equal_approx(float(at[0]), 0.5), "control: the second drag does not take its point (%s)" % str(at))
	_move(one, one._to_px(0.7, 5.0), false)
	_ok(said[0] == 2 and one._drag < 0 and one.points[0] == at,
		"a move with the button up does not end a drag whose release was missed, or moves its point (%s)" % str(one.points))
	# what is heard
	one.points = [[0.5, -6.0]]
	one.heard = func(x: float, _ramp: bool) -> float: return 1.0 if x <= 1.0 else 0.0
	_ok(is_equal_approx(one.heard_at(0.5), -6.0) and is_equal_approx(one.heard_at(1.2), 0.0),
		"heard whole, the curve is its value (%.2f); past the end, where nothing is heard, neutral (%.2f)" % [one.heard_at(0.5),
			one.heard_at(1.2)])
	one.heard = func(_x: float, _ramp: bool) -> float: return 0.5
	_ok(is_equal_approx(one.heard_at(0.5), -3.0), "heard half, half the dB (%.2f)" % one.heard_at(0.5))
	var mult := CurveEdit.new()
	mult.log_scale = true
	mult.neutral = 1.0
	mult.lo = 0.25
	mult.hi = 4.0
	mult.points = [[0.5, 4.0]]
	mult.heard = func(_x: float, _ramp: bool) -> float: return 0.5
	_ok(is_equal_approx(mult.heard_at(0.5), 2.0),
		"a multiplier heard half is its log halved: 4x heard as %.2fx" % mult.heard_at(0.5))
	one.tail = 0.5
	var at_end := (one._to_px(1.0, 0.0).x - CurveEdit.PAD) / (one.size.x - 2.0 * CurveEdit.PAD)
	_ok(is_equal_approx(at_end, 1.0 / 1.5), "a tail of half puts the end two thirds of the way across (%.3f)" % at_end)
	for c: CurveEdit in [even, kneed, log_kneed, one, mult]:
		c.free()
	print("curve_edit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A press at [param from], a move to [param to] and a let-go there, on [param c].
func _drag(c: CurveEdit, from: Vector2, to: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = from
	c._gui_input(down)
	_move(c, to)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = to
	c._input(up)


## A move to [param to] with the button [param held], as a drag reads it.
func _move(c: CurveEdit, to: Vector2, held := true) -> void:
	var mv := InputEventMouseMotion.new()
	mv.position = to
	mv.button_mask = MOUSE_BUTTON_MASK_LEFT if held else 0
	c._input(mv)
