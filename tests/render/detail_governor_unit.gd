extends "res://tests/unit_ok_case.gd"

## detail_governor_unit - how much of a wide world is drawn, by what its frames cost ([DetailGovernor]):
##
## - a world whose frames cost too much goes lighter a level at a time, whichever of the card and the processor is behind, and
##   never past the lightest there is; it holds there, for what a frame costs then is no reason to give a level back;
## - a light one is never touched, and neither is one long frame (control: the same cost kept up is);
## - a level is given back only after frames have been light for long, and another world begins with all of it.

const DT := 1.0 / 60.0


func _init() -> void:
	var g := DetailGovernor.new()
	_ok(_run(g, 38.0, 8.0, 0.5) == 0, "half a second of heavy frames changes nothing")
	_ok(_run(g, 38.0, 8.0, 1.0) == 1, "over a second of them is a level")
	_ok(_run(g, 38.0, 8.0, 10.0) == 3, "...and on, to the lightest there is and no further")
	_ok(_run(g, 10.0, 8.0, 60.0) == 3, "drawn in time at that level, it is kept")
	_ok(_run(g, 3.0, 3.0, 10.0) == 3, "a few light seconds give nothing back")
	_ok(_run(g, 3.0, 3.0, 8.0) == 2, "...many do, a level")
	g.begin()
	_ok(g.level == 0 and g.cost == 0.0, "another world begins with all of it")
	_ok(_run(DetailGovernor.new(), 6.0, 38.0, 1.6) == 1, "the processor behind is as much a reason as the card")
	var light := DetailGovernor.new()
	_ok(_run(light, 9.0, 9.0, 60.0) == 0, "a light world is left alone")
	light.step(900.0, 900.0, DT, 3)
	_ok(_run(light, 9.0, 9.0, 5.0) == 0, "...and so is one long frame in it")
	_ok(_run(DetailGovernor.new(), 38.0, 38.0, 30.0, 0) == 0, "a world with no lighter level has none")
	quit(1 if _fails > 0 else 0)


static func _run(g: DetailGovernor, gpu: float, cpu: float, seconds: float, most := 3) -> int:
	for _i in roundi(seconds / DT):
		g.step(gpu, cpu, DT, most)
	return g.level
