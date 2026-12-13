extends "res://tests/unit_ok_case.gd"

## close_spell_unit - when a camera comes close on something read and leaves it ([CloseSpell]): a lecturer's slide with two
## columns, up from 10 s, its first words at 12 and its right column's at 20, gone at 40. No renderer.
##
## - Whole as it comes up, close through its reading, whole again well before it goes, every step of the way small (control: which
##   column is looked at steps).
## - The left column, then the right a little before its first word.
## - A slide up only a moment is never come close on (control: one a little longer is).
## - One nobody leaves is stayed close on; one already up is close at once.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=close_spell_unit`)

const ROW := {"in_ease": 1.5, "out_share": 0.5, "least": 5.0}


func _init() -> void:
	var s := CloseSpell.new(ROW)
	var at := func(t: float) -> float: return s.close_at(t, 12.0, 40.0, 11.0, 0.5, 6.0)
	var on := func(t: float) -> int: return s.half_at(t, 12.0, 20.0, 40.0, 11.0, 0.5, 6.0)
	_ok(float(at.call(10.5)) == 0.0 and float(at.call(13.0)) == 1.0 and float(at.call(33.0)) == 1.0 and float(at.call(37.0))
		== 0.0
		and float(at.call(39.9)) == 0.0, "whole as it comes, close as it is read, whole well before it goes")
	var most := 0.0
	var jump := 0
	for i in 800:
		var t := 8.0 + float(i) * 0.05
		most = maxf(most, absf(float(at.call(t + 0.05)) - float(at.call(t))))
		jump = maxi(jump, absi(int(on.call(t + 0.05)) - int(on.call(t))))
	_ok(most < 0.06 and jump == 2, "it never steps (%.3f in a twentieth of a second; control: which column does)" % most)
	_ok(int(on.call(10.0)) == -1 and int(on.call(15.0)) == 0 and int(on.call(19.4)) == 0 and int(on.call(19.6)) == 1
		and int(on.call(35.0)) == -1, "the left column, then the right a little before its words, then the whole")
	_ok(s.close_at(14.0, 12.0, 22.0, 11.0, 0.5, 6.0) == 0.0 and s.half_at(14.0, 12.0, INF, 22.0, 11.0, 0.5, 6.0) == -1
		and s.close_at(14.0, 12.0, 22.6, 11.0, 0.5, 6.0) > 0.0,
			"a moment is not worth coming close for (control: a little longer is)")
	_ok(s.close_at(500.0, 12.0, INF, 11.0, 0.5, 6.0) == 1.0 and s.close_at(0.0, 12.0, 40.0, -INF, 0.5, 6.0) == 1.0,
		"one nobody leaves is stayed on, one already up is close at once")
	print("close_spell_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
