extends "res://tests/unit_ok_case.gd"

## measure_unit - a true length in words and back ([Measure]):
##
## - each size is said in the unit that suits it, from a molecule to the width of everything, and reads back as itself;
## - words that are no length read as none, a bare number in the unit it is handed;
## - lengths are the same by ratio, where the engine's own comparison calls an atom and an apple one (control);
## - a number is written with every figure it has, and a control goes over lengths by ratio, there and back.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=measure_unit`)

const SAID := {0.0: "0 m", 2.0e-9: "2 nm", 4.2e-7: "420 nm", 0.00085: "850 µm", 0.004: "4 mm", 0.08: "8 cm", 0.9996: "1 m",
	14.0: "14 m", -12.5: "-12.5 m", 2300.0: "2.3 km", 1.2742e7: "12,700 km", 1.2e22: "1.27 million ly"}


func _init() -> void:
	for m: float in SAID:
		_ok(Measure.said(m) == String(SAID[m]), "%s m is said %s (%s)" % [m, SAID[m], Measure.said(m)])
		_ok(Measure.same(float(Measure.read(Measure.said(m, 15))), m, 1.0e-5), "...and reads back as itself")
	_ok(Measure.span(11.0, 15.0) == "11 to 15 m" and Measure.span(0.8, 1.4) == "80 cm to 1.4 m"
		and Measure.span(2.0, 2.0) == "2 m", "a range says its unit once where both are in it")
	_ok(Measure.size(Vector3(0.6, 1.1, 0.6)) == "0.6 x 1.1 x 0.6 m", "a size is three lengths in one unit")
	_ok(Measure.sides("30 x 240 x 30 cm") == "0.3 x 2.4 x 0.3 m" and Measure.sides("0.4 x 0.4 x 0.4 cm") == "4 x 4 x 4 mm"
		and Measure.sides("three of them") == "three of them", "a size kept in centimeters is shown in the unit that suits it")
	_ok(Measure.read("1,200 km") == 1200000.0 and Measure.read(" 2.5M") == 2.5 and Measure.read("8", "cm") == 0.08,
		"words are read as a person writes them")
	_ok(Measure.read("3 furlongs") == null and Measure.read("tall") == null, "what is no length reads as none")
	_ok(not Measure.same(1.0e-10, 0.08) and Measure.same(0.1 + 0.2, 0.3), "lengths are told apart by ratio")
	_ok(not (not is_equal_approx(0.0000001, 0.000001)),
		"control: the engine's own comparison tells a small one from one ten times it - no")
	_ok(Measure.number(0.018461538461538) == "0.018461538461538" and Measure.number(40.0) == "40",
		"a number is written with every figure it has")
	_ok(Measure.same(Measure.at(Measure.along(3.0, 0.01, 1000.0), 0.01, 1000.0), 3.0) and Measure.along(0.0, 0.01, 10.0) == 0.0,
		"a control goes over them by ratio, there and back")
	quit(mini(_fails, 1))
