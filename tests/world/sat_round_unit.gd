extends "res://tests/unit_ok_case.gd"

## sat_round_unit - people sat round something in the middle of a top ([SatRound]), on a game's board (data/rounds/board.json) and
## a supper table (tests/fixtures/rounds/supper.json):
##
## - one placed keeps their place, the first sits at the far side, and the rest are shared between the two hands, no two in one
##   seat;
## - going round, a seat is at the right, the left, the far side and the near one, as far out as it is asked (the control: a
##   squarer way round reaches further into the corners than an ellipse);
## - a throw leaves from over the edge on its thrower's side and is aimed inside where it can be read, the last try nearer their
##   own things; a fallen figure is in its way flat;
## - a map lies in its room, its squares as big as fit, each on it; a free measure's place is a point.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=sat_round_unit`)


func _init() -> void:
	var game := SatRound.of("board")
	var supper := SatRound.new(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/rounds/supper.json")) as Dictionary)
	for r: SatRound in [game, supper]:
		_seats(r)
		_throws(r)
		_squares(r)
	_ok((game.at(45.0, Vector2.ONE) - game.middle).length() > (supper.at(45.0, Vector2.ONE) - supper.middle).length() + 0.1,
		"control: a squarer way round reaches further into its corners")
	print("sat_round_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _seats(r: SatRound) -> void:
	var people := PackedStringArray(["Ann", "Bo", "Cy", "Di", "Ed"])
	var seats := r.seats(people, {"Cy": -80.0})
	var right := people.count("") + Array(people).filter(func(p: String) -> bool: return float(seats[p]) > 0.0).size()
	var apart := true
	for a in people:
		for b in people:
			apart = apart and (a == b or absf(float(seats[a]) - float(seats[b])) > 5.0)
	_ok(seats.size() == 5 and float(seats["Cy"]) == -80.0 and float(seats["Ann"]) == 0.0 and right == 2 and apart,
		"everyone has a seat (%s)" % seats)
	var d := Vector2(0.5, 0.4)
	_ok((r.at(90.0, d) - r.middle).is_equal_approx(Vector2(0.5, 0.0))
		and (r.at(-90.0, d) - r.middle).is_equal_approx(Vector2(-0.5, 0.0))
		and (r.at(0.0, d) - r.middle).is_equal_approx(Vector2(0.0, -0.4))
			and (r.at(180.0, d) - r.middle).is_equal_approx(Vector2(0.0, 0.4)),
		"the right, the left, the far side and the near one")


func _throws(r: SatRound) -> void:
	for degrees: float in [0.0, 100.0, -60.0, 180.0]:
		var t := r.throw_from(3, degrees, [], [{"at": r.middle, "w": 0.04, "down": true}], 5)
		var hand: Vector3 = t["hand"]
		var aims: PackedVector3Array = t["aims"]
		var side := r.at(degrees, Vector2.ONE) - r.middle
		var inside := Array(aims).all(func(a: Vector3) -> bool: return r.landing().has_point(Vector2(a.x, a.z)))
		_ok(Vector2(hand.x, hand.z).is_equal_approx(r.at(degrees, r.reach)) and hand.y > 0.05
			and side.dot(Vector2(hand.x, hand.z) - r.middle) > 0.0
			and inside, "thrown from their side to where it can be read (%s)" % hand)
		var own := r.at(degrees, r.home)
		_ok(Vector2(aims[-1].x, aims[-1].z).distance_to(own) < Vector2(aims[0].x, aims[0].z).distance_to(own) + 0.001,
			"the last try nearer their own")
		var box: Dictionary = (t["boxes"] as Array)[0]
		_ok((box["half"] as Vector3).y < 0.01 and (box["half"] as Vector3).z > 0.01, "one that is down lies flat")
	_ok(r.throw_from(3, 10.0, [], [], 5) == r.throw_from(3, 10.0, [], [], 5), "the same throw twice")


func _squares(r: SatRound) -> void:
	for map: Dictionary in [{"size": [20, 14]}, {"size": [6, 30]}, {"size": [10, 10], "grid": false}]:
		var lies := r.lies(map)
		var n: Array = map["size"]
		_ok(lies.size.x <= r.board.x + 0.001 and lies.size.y <= r.board.y + 0.001 and lies.get_center().is_equal_approx(r.middle)
			and (is_equal_approx(lies.size.x, r.board.x) or is_equal_approx(lies.size.y, r.board.y)),
				"a map fills its room one way (%s)" % lies.size)
		var first := r.square(map, [0, 0])
		_ok(first.is_equal_approx(lies.position + Vector2.ONE * (r.cell(map) * 0.5 if bool(map.get("grid", true)) else 0.0))
			and lies.has_point(r.square(map, [int(n[0]) - 1, int(n[1]) - 1])), "its squares are on it")
	var wide := r.figure_wide({"size": [200, 200]})
	_ok(wide > 0.0 and r.figure_wide({"size": [1, 1]}) > wide, "what stands on a square is never too small to see")
