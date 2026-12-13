extends "res://tests/unit_ok_case.gd"

## handled_unit - things a hand moves between places ([Handled]), on cups going from a rack to a counter and back:
##
## - a cup is where its last move took it, "moving" on the way, on the rack before its first;
## - a move begun before the cup's one before it is done waits for it, and the one straight on from it waits as long (the control:
##   another cup's, begun the same moment, does not);
## - on the counter each has a slot, the first free one;
## - when a cup is next taken up.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=handled_unit`)


func _init() -> void:
	var h := Handled.new("rack")
	var lift := _move("blue", "rack", "hand", 4.0, 2.0)
	var pour := _move("blue", "hand", "counter", 7.0, 1.0)
	lift.then = pour
	h.moves = [lift, pour, _move("blue", "counter", "rack", 1.0, 5.0), _move("red", "rack", "counter", 4.0, 2.0)]
	h.lay()
	_ok(lift.t0 == 6.0 and pour.t0 == 9.0 and h.last("red", 5.0).t0 == 4.0,
		"a move waits for the cup's one before it, and the one straight on with it (the control: another cup's does not)")
	var order := true
	for i in range(1, h.moves.size()):
		order = order and h.moves[i].t0 >= h.moves[i - 1].t0
	_ok(order and h.moves[0].thing == "blue" and h.moves[0].to == "rack", "they are in order")
	_ok(h.place("red", 3.0) == "rack" and h.place("red", 5.0) == "moving" and h.place("red", 6.0) == "counter"
		and h.bound("red", 5.0) == "counter" and h.place("green", 9.0) == "rack",
		"a cup is where its last move took it")
	_ok(h.taken("blue", 2.0, 50.0) == 6.0 and h.taken("red", 5.0, 50.0) == 50.0, "when it is next taken up")
	var s := Handled.Slots.new()
	var got := [s.take("a"), s.take("b"), s.take("c"), s.free_of("b"), s.free_of("z"), s.take("d"), s.take("e")]
	_ok(got == [0, 1, 2, 1, -1, 1, 3], "on the counter each has the first slot free (%s)" % [got])
	print("handled_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _move(thing: String, from: String, to: String, t0: float, dur: float) -> Handled.Move:
	var m := Handled.Move.new()
	m.thing = thing
	m.from = from
	m.to = to
	m.t0 = t0
	m.dur = dur
	return m
