extends "res://tests/unit_ok_case.gd"

## ebb_unit - the to and fro of the water a world stands in ([Ebb]):
##
## - a world that says none has none; one that does carries a mote about as far as it says, there and back about its own place;
## - a body of a creature's weight is carried less far than a mote and after it (control: one that weighs nothing goes with it);
## - what goes by that body is the difference of the two (control: by one that weighs nothing, nothing does).
## - what is afloat comes in thick spells and thin ones, and the materials are told (control: nothing said, all of it always).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=ebb_unit`)


func _init() -> void:
	_ok(Ebb.of({"world": {}}) == null, "a world that says none has none")
	var e := Ebb.of({"world": {"ebb": {"far": 100.0, "seconds": 8.0, "toward": 90.0}}})
	var most := {"mote": 0.0, "body": 0.0}
	var sum := Vector3.ZERO
	var late := 0.0
	var early := 0.0
	for i in 2000:
		var t := i * 0.1
		most["mote"] = maxf(most["mote"], absf(e.at(t).x))
		most["body"] = maxf(most["body"], absf(e.taken(t).x))
		sum += e.at(t) / 2000.0
		late += e.taken(t + 0.7).x * e.at(t).x
		early += e.taken(t - 0.7).x * e.at(t).x
	_ok(float(most["mote"]) > 0.8 and float(most["mote"]) < 1.8, "a mote goes about as far as it is told: %.2f m" % most["mote"])
	_ok(sum.length() < 0.1, "...there and back: %s" % sum)
	_ok(float(most["body"]) < float(most["mote"]) * 0.9, "a body goes less far: %.2f m" % most["body"])
	_ok(late > early, "...and after it")
	_ok(e.taken(3.0, 0.0).is_equal_approx(e.at(3.0)), "CONTROL: one that weighs nothing goes with it")
	_ok(e.past(1.0).length() + e.past(3.0).length() > 0.02, "water goes by a body")
	_ok(e.past(3.0, 0.0).length() < 0.0001, "CONTROL: none by one that weighs nothing")
	var full := Ebb.of({"world": {"ebb": {"thins": 0.8, "spells": 30.0}}})
	var least := 1.0
	var most_there := 0.0
	for i in 2000:
		least = minf(least, full.afloat(i * 0.1))
		most_there = maxf(most_there, full.afloat(i * 0.1))
	_ok(is_equal_approx(e.afloat(7.0), 1.0), "CONTROL: what is afloat is always there where nothing is said")
	_ok(least > 0.199 and least < 0.25 and most_there > 0.97, "it thins and thickens as far as it is told: %.2f to %.2f"
		% [least, most_there])
	var state := ShowState.of({}, 1)
	state.ebb = full
	state.tick(12.0)
	_ok(is_equal_approx(state._told[35], 1.0 - full.afloat(12.0)), "every material is told")
	quit(0 if _fails == 0 else 1)
