extends "res://tests/unit_ok_case.gd"

## world_moves_unit - a world moved whole over the show ([WorldMoves]) and the line it may be set on ([Conveyed]):
##
## - before its first key it stands as that key has it, after its last as the last has it, and between two it is eased from the
##   one to the other: half way at the middle of a smooth move, a quarter of the way at the middle of a fall (control: a world
##   with no keys stands as built);
## - turns add up past a whole turn: 720 about x is two loops, back where it began at the end;
## - keys out of order, and a turn of two numbers, are said to be wrong (control: good ones are not);
## - a line's carriers step on one pitch for each load seated, never while a load is still falling; each load falls onto its
##   carrier from its height, tumbling, and is seated on it once it lands, then goes on with it; a carrier downstream of the
##   station is loaded from the start, one upstream not yet let go is nowhere (control: before it is let go, a load is nowhere);
## - the world set on the line as its first load goes on with the station's first carrier once it is seated;
## - a key that spins `even` turns at one pace while it moves as its ease says;
## - a line's arm: its links never stretch; it waits over the stack, has the world from where its moves end at the moment it is
##   caught (control: a moment before, the moves have it) and sets it in its seat without a jump; each load waits on the stack
##   over the feeder, the top one at the pick, rides in the hand and is set on its carrier; its base stands still however the arm
##   turns (control: the arm itself has turned);
## - a step after the line's own: its load is laid on each carrier by its own arm the step's seconds later, on top of the first,
##   the belt waiting for it; under the world the first step's load is there from the start, and the world takes the last step's
##   place (control: before it is laid, the second load is on its stack, not its carrier);
## - the ground a line comes to stand on: its foot where it says from the station, none of it there before it comes, all of it
##   from `from` (control: a line with no ground has none).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=world_moves_unit`)


func _init() -> void:
	_moves()
	_line()
	_arm()
	quit(1 if _fails > 0 else 0)


func _moves() -> void:
	var m := WorldMoves.of([{"at": 0.5, "shift": [0, 0, 0]}, {"at": 0.7, "shift": [0, -1000, 0], "ease": "falls"},
		{"at": 0.9, "shift": [0, -1000, 0], "turn": [720, 0, 0], "ease": "even"}])
	_ok(m != null and m.keys.size() == 3, "read: %s" % [m.keys if m != null else null])
	_ok(m.at(0.0, 100.0).is_equal_approx(Transform3D.IDENTITY), "before its first key, as that key has it")
	var mid := m.at(60.0, 100.0).origin.y
	_ok(is_equal_approx(mid, -2.5), "half way through a fall it has gone a quarter of the way (cm to m): %.3f" % mid)
	_ok(is_equal_approx(m.at(70.0, 100.0).origin.y, -10.0), "at its key, where it says: %.3f" % m.at(70.0, 100.0).origin.y)
	var loop := m.at(75.0, 100.0).basis
	_ok(loop.y.dot(Vector3.UP) < -0.99, "a quarter of the way through two loops it is upside down: %s" % loop.y)
	_ok(m.at(80.0, 100.0).basis.is_equal_approx(Basis.IDENTITY), "...and half way through, right way up again")
	_ok(m.at(100.0, 100.0).basis.is_equal_approx(Basis.IDENTITY), "after two whole loops, as it was")
	_ok(WorldMoves.of([]) == null and WorldMoves.of(null) == null, "CONTROL: a world with no keys does not move")
	_ok(WorldMoves.problems([{"at": 0.5}, {"at": 0.6, "turn": [0, 90, 0]}], "m").is_empty(), "CONTROL: good keys are not wrong")
	_ok(not WorldMoves.problems([{"at": 0.6}, {"at": 0.5}], "m").is_empty(), "keys out of order are")
	_ok(not WorldMoves.problems([{"at": 0.5, "turn": [0, 90]}], "m").is_empty(), "a turn of two numbers is")


func _line() -> void:
	var said := {"at": [0, 0, 0], "pitch": 1000, "first": 0.5, "every": 10.0, "hold": 2.0, "takes": 3.0, "loads": 2,
		"world": true, "before": 2, "after": 1, "carrier": {"thing": "member_2"},
			"load": {"thing": "member_3", "seat": [0, 50, 0]},
		"drop": {"height": 4000, "seconds": 4.0, "turns": [360, 0, 0]}}
	var p := Conveyed.of(said)
	var length := 100.0
	_ok(p != null and is_equal_approx(p.pitch, 10.0), "read, its lengths in meters: %s" % [p.pitch if p != null else null])
	_ok(p.shows == 0.0 and Conveyed.of(said.merged({"shows": 0.4}, true)).shows == 0.4, "seen from the start unless it says when")
	var c0 := func(t: float) -> Vector3: return Conveyed.carrier_at(p, 0, t, length).origin
	_ok(c0.call(50.0).is_zero_approx(), "the first carrier stands at the station as its load is seated")
	_ok(c0.call(51.9).is_zero_approx(), "...and waits while its load is held there")
	_ok(is_equal_approx(c0.call(56.0).x, 10.0), "...then is stepped on one pitch: %s" % c0.call(56.0))
	_ok(Conveyed.carrier_at(p, 1, 59.0, length).origin.is_zero_approx(), "the next stands at the station in its place")
	_ok(is_equal_approx(c0.call(99.0).x, 30.0), "a pitch for each load seated, three in all: %s" % c0.call(99.0))
	_ok(Conveyed.load_at(p, 1, 55.0, length) == null, "CONTROL: a load before it is let go is nowhere")
	var falling: Transform3D = Conveyed.load_at(p, 1, 58.0, length)
	_ok(falling.origin.y > 0.5 + 10.0 and falling.origin.y < 40.5, "half way down it is falling onto its carrier: %.2f"
		% falling.origin.y)
	_ok(not falling.basis.is_equal_approx(Basis.IDENTITY), "...tumbling as it goes")
	var seated: Transform3D = Conveyed.load_at(p, 1, 60.0, length)
	_ok(seated.origin.is_equal_approx(Vector3(0, 0.5, 0)) and seated.basis.is_equal_approx(Basis.IDENTITY),
		"seated on its carrier as it lands: %s" % seated.origin)
	var on: Transform3D = Conveyed.load_at(p, 1, 80.0, length)
	_ok(on.origin.is_equal_approx(Conveyed.carrier_at(p, 1, 80.0, length).origin + Vector3(0, 0.5, 0)),
		"...and goes on with it")
	_ok(Conveyed.load_at(p, -2, 0.0, length) is Transform3D, "a carrier downstream is loaded from the start")
	_ok(not Conveyed.loads(p).has(0) and Conveyed.carriers(p).size() == 2 + 3 + 1, "the world is the first load, drawn by none")
	var w := WorldMoves.of([{"at": 0.4, "shift": [0, 1000, 0]}, {"at": 0.5, "shift": [0, 0, 0]}], p)
	_ok(w.at(50.0, length).origin.is_zero_approx() and is_equal_approx(w.at(66.0, length).origin.x, 20.0),
		"the world set on the line goes on with its carrier once it is seated: %s" % w.at(66.0, length).origin)


func _arm() -> void:
	var spun := WorldMoves.of([{"at": 0.0}, {"at": 1.0, "shift": [0, -1000, 0], "turn": [360, 0, 0], "ease": "falls",
		"spin": "even"}])
	var half := spun.at(50.0, 100.0)
	_ok(is_equal_approx(half.origin.y, -2.5) and half.basis.y.dot(Vector3.UP) < -0.99,
		"spun evenly, half way through a fall it is half way round and a quarter of the way down: %s" % half.origin)
	var said := {"at": [0, 0, 0], "pitch": 1000, "first": 0.5, "every": 10.0, "hold": 2.0, "takes": 3.0, "loads": 2,
		"world": true, "before": 1, "after": 1, "carrier": {"thing": "member_2"}, "rest": 20,
		"load": {"thing": "member_3", "seat": [0, 50, 0], "size": [100, 10, 100]},
		"arm": {"at": [0, 0, -2000], "shoulder": 1000, "reach": [2000, 2000], "pick": [-1500, 0, -2000], "lift": 500,
			"seconds": 4.0, "catch": [0, 1500, -500], "caught": 0.45, "grip": 10,
			"hand": {"thing": "member_4", "size": [100, 50, 100]}, "feeder": {"thing": "member_5", "size": [100, 80, 100]}}}
	var p := Conveyed.of(said)
	var length := 100.0
	_ok(p != null and p.catches(), "read, an arm that catches the world")
	var still := true
	for t: float in [0.0, 30.0, 44.0, 45.0, 47.0, 50.0, 57.0, 59.0, 66.0, 99.0]:
		var long: Vector2 = Conveyed.arm_at(p, t, length)["long"]
		still = still and long.is_equal_approx(Vector2(20.0, 20.0))
	_ok(still, "its links never stretch")
	var waits := (Conveyed.arm_at(p, 10.0, length)["hand"] as Transform3D).origin
	_ok(waits.is_equal_approx(Vector3(-15.0, 5.1, -20.0)), "it waits over the stack, as high as it lifts: %s" % waits)
	var moved := WorldMoves.of([{"at": 0.3}, {"at": 0.45, "shift": [0, 1500, -500], "ease": "falls"}], p)
	var caught: Variant = Conveyed.world_at(p, 45.0, length)
	_ok(caught is Vector3 and (caught as Vector3).is_equal_approx(Vector3(0, 15, -5))
		and moved.at(45.0, length).origin.is_equal_approx(Vector3(0, 15, -5)),
		"caught where its moves end, the moment they end: %s" % [caught])
	_ok(Conveyed.world_at(p, 44.9, length) == null and moved.at(44.9, length).origin.y < 15.0,
		"CONTROL: a moment before, its moves have it")
	var seat := Vector3(0, 0.7, 0)
	var before: Vector3 = Conveyed.world_at(p, 49.99, length)
	_ok(before.distance_to(seat) < 0.05 and (Conveyed.world_at(p, 50.0, length) as Vector3).is_equal_approx(seat),
		"set in its seat without a jump: %s" % before)
	var top: Transform3D = Conveyed.load_at(p, 1, 55.0, length)
	var under: Transform3D = Conveyed.load_at(p, 2, 55.0, length)
	_ok(top.origin.is_equal_approx(Vector3(-15, 0, -20)) and is_equal_approx(under.origin.y, -0.115),
		"the loads wait stacked, the top one at the pick: %s, %s" % [top.origin, under.origin])
	var feeder := Conveyed.feeder_at(p)
	_ok(feeder.origin.y + 0.8 < under.origin.y and feeder.origin.y + 0.8 > under.origin.y - 0.01,
		"...on the feeder, just under the lowest: %.3f" % feeder.origin.y)
	var held: Transform3D = Conveyed.load_at(p, 1, 58.0, length)
	var hand := (Conveyed.arm_at(p, 58.0, length)["hand"] as Transform3D).origin
	_ok(held.origin.is_equal_approx(hand - Vector3(0, 0.1, 0)), "one in hand rides under it: %s" % held.origin)
	_ok((Conveyed.load_at(p, 1, 60.0, length) as Transform3D).origin.is_equal_approx(Vector3(0, 0.5, 0)),
		"...and is set on its carrier")
	var a0 := Conveyed.arm_at(p, 10.0, length)
	var a1 := Conveyed.arm_at(p, 58.0, length)
	_ok((a0["base"] as Transform3D).is_equal_approx(a1["base"]), "its base stands still")
	_ok(not (a0["upper"] as Transform3D).basis.is_equal_approx((a1["upper"] as Transform3D).basis),
		"CONTROL: the arm itself has turned")
	_steps(said, length)
	_ground(said, length)


func _ground(said: Dictionary, length: float) -> void:
	var p := Conveyed.of(said.merged({"ground": {"thing": "member_9", "at": [0, -500, 0], "from": 0.9, "fade": 4.0}}, true))
	_ok(Conveyed.ground_at(p).origin.is_equal_approx(Vector3(0, -5, 0)), "the ground's foot where it says: %s"
		% Conveyed.ground_at(p).origin)
	_ok(Conveyed.ground_seen(p, 0.9 * length - 4.5, length) == 0.0 and Conveyed.ground_seen(p, 0.9 * length, length) == 1.0
		and Conveyed.ground_seen(p, 0.9 * length - 2.0, length) > 0.0, "none of it before it comes, all of it from `from`")
	_ok(Conveyed.ground_seen(Conveyed.of(said), length, length) == 0.0, "CONTROL: a line with no ground has none")


func _steps(said: Dictionary, length: float) -> void:
	var two := said.duplicate(true)
	(two["arm"] as Dictionary).erase("catch")
	two["load"] = {"thing": "member_3", "seat": [0, 50, 0], "size": [100, 10, 100]}
	two["then"] = [{"after": 3.0, "load": {"thing": "member_6", "seat": [0, 60, 0], "size": [80, 10, 80]},
		"arm": {"at": [0, 0, 2000], "shoulder": 1000, "reach": [2000, 2000], "pick": [-1500, 0, 2000], "lift": 500,
			"seconds": 2.5,
			"hand": {"thing": "member_4", "size": [100, 50, 100]}}}]
	var p := Conveyed.of(two)
	_ok(p.steps.size() == 2 and not p.catches(), "read, two steps and no catch")
	var first: Transform3D = Conveyed.load_at(p, 1, 60.0, length, 0)
	var put: Transform3D = Conveyed.load_at(p, 1, 63.0, length, 1)
	_ok(first.origin.is_equal_approx(Vector3(0, 0.5, 0)) and put.origin.is_equal_approx(Vector3(0, 0.6, 0)),
		"the second is laid on the same carrier, on top, its seconds after the first: %s, %s" % [first.origin, put.origin])
	var waiting: Transform3D = Conveyed.load_at(p, 1, 61.0, length, 1)
	_ok(waiting.origin.z > 10.0, "CONTROL: before it is laid, the second waits on its own stack: %s" % waiting.origin)
	_ok(Conveyed.carrier_at(p, 1, 64.9, length).origin.is_zero_approx()
		and Conveyed.carrier_at(p, 1, 70.0, length).origin.x > 9.9, "the belt waits for the second, then steps on")
	_ok(Conveyed.load_at(p, 0, 0.0, length, 0) is Transform3D and not Conveyed.loads(p, 1).has(0)
		and Conveyed.loads(p, 0).has(0), "under the world its first is there from the start, and the world is its second")
	var moved := WorldMoves.of([{"at": 0.4}, {"at": 0.53, "shift": [0, 80, 0]}], p)
	_ok(Conveyed.world_seat(p, length).is_equal_approx(Vector3(0, 0.8, 0)) and moved.at(53.0, length).origin.is_equal_approx(
		Vector3(0, 0.8, 0)) and is_equal_approx(moved.at(80.0, length).origin.x, 30.0),
		"a world no arm catches lands on its seat where its moves end, and rides on: %s" % moved.at(80.0, length).origin)
