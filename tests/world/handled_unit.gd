extends "res://tests/unit_ok_case.gd"

## handled_unit - things a hand moves between places ([Handled]), on cups going from a rack to a counter and back:
##
## - a cup is where its last move took it, "moving" on the way, on the rack before its first;
## - a move begun before the cup's one before it is done waits for it, and the one straight on from it waits as long (the control:
##   another cup's, begun the same moment, does not);
## - on the counter each has a slot, the first free one;
## - when a cup is next taken up, and whether a hand has it;
## - on a set each move is an act: a carry to its place (a slot's own, none for home), from a held place as it moves; one slid is
##   slid first, or last from the place it is carried to before (the control: one not slid is a carry alone).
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
	h.held = PackedStringArray(["hand"])
	h.slotted = PackedStringArray(["counter"])
	_ok(h.holds("red", 5.0) and not h.holds("red", 6.0) and h.holds("blue", 8.5) and not h.holds("green", 5.0),
		"a hand has it on its way and where it is held")
	h.moves.assign([_move("blue", "rack", "hand", 1.0, 2.0), _move("blue", "hand", "counter", 4.0, 1.0),
		_move("blue", "counter", "rack", 6.0, 2.0), _move("lost", "rack", "hand", 7.0, 1.0)])
	h.moves[0].slide = Vector3(0.0, 0.0, 0.05)
	h.moves[0].slide_share = 0.25
	h.moves[0].lift = 0.1
	h.moves[1].slot = 2
	h.moves[1].rests = true
	h.moves[2].slide = Vector3(0.0, 0.0, -0.05)
	h.moves[2].slide_share = 0.25
	h.moves[2].via = "beside"
	var on_set := h.work_acts(func(name: String) -> int: return 3 if name == "cup blue" else -1, "cup %s")
	var out: Array = on_set[0]["tracks"]
	var down: Array = on_set[1]["tracks"]
	var back: Array = on_set[2]["tracks"]
	_ok(on_set.size() == 3 and on_set[0]["name"] == "cup blue 0" and on_set[0]["t1"] == 3.0 and out.size() == 2
		and out[0]["law"] == "path" and out[0]["keys"][1] == {"at": 0.25, "by": Vector3(0.0, 0.0, 5.0)}
		and out[1]["between"] == Vector2(0.25, 1.0) and out[1]["place"] == "hand" and is_equal_approx(float(out[1]["lift"]), 10.0)
		and not out[1].has("from_place"), "slid out, then carried to the hand (%s)" % [out])
	_ok(down.size() == 1 and down[0]["place"] == "counter 2" and down[0]["from_place"] == "hand" and down[0]["rests"]
		and down[0]["between"] == Vector2(0.0, 1.0), "from the hand wherever it is, let go in its slot (%s)" % [down])
	_ok(back.size() == 2 and back[0]["place"] == "beside" and back[0]["between"] == Vector2(0.0, 0.75) and back[0]["rests"]
		and back[1]["law"] == "path" and back[1]["keys"][0] == {"at": 0.75}, "carried beside its place, then slid home (%s)"
			% [back])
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
