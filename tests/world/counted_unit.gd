extends "res://tests/unit_ok_case.gd"

## counted_unit - a number running over show time on wheels ([Counted]), with no tree, on the flip clock's row and on an odometer
## that never goes back to nought:
##
## - a number's marks, and how it is written and read back (the controls: a number with more to it, a word);
## - the rightmost wheel that changes turns first, each to its left after it, all of them within the turn; one that stays never
##   turns;
## - a number set comes up short of it and turns to it, never from where it had run to; then it goes on by itself, round its day,
##   and an odometer only where it is set;
## - every turn heard once a wheel, as many as change; none past where it runs to;
## - what its face is told: blank before it is set, a wheel part way over while it turns.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=counted_unit`)

const ODOMETER := {"label": "Miles", "blurb": "Miles on a dash, four wheels.", "flap": 0.5, "stagger": 0.1, "short": 2,
	"wheels": [{"each": 1000}, {"each": 100}, {"each": 10}, {"each": 1}]}


func _init() -> void:
	var clock := Counted.new(Data.read("counts", "flip_clock"))
	_ok(Schema.problems(ODOMETER, Counted.SCHEMA, "row").is_empty(), "the odometer's row reads")
	var miles := Counted.new(ODOMETER)
	_ok(clock.text(23 * 60 + 41) == "23:41" and clock.text(1441) == "00:01" and clock.text(-1) == "23:59" and miles.text(427)
		== "0427",
		"a number is written on its wheels, a clock round its day (%s, %s)" % [clock.text(1441), miles.text(427)])
	_ok(clock.read("22:54. Late.") == 22 * 60 + 54 and clock.read(" 9:05") == 545 and clock.read("22:541") == -1
		and clock.read("Late") == -1
		and clock.read("2254") == -1 and miles.read("0427 miles") == 427, "and read back where a line opens on one")
	var four := clock.starts(23 * 60 + 59, 24 * 60)
	var two := clock.starts(23 * 60 + 39, 23 * 60 + 40)
	_ok(four[3] == 0.0 and four[0] > four[1] and four[1] > four[2] and four[2] > four[3] and four[0] + 0.16 <= clock.whole()
		+ 1e-4
		and two[0] < 0.0 and two[1] < 0.0 and two[3] == 0.0 and two[2] > 0.0,
		"the rightmost wheel that changes turns first, each to its left after it, all within the turn (%s); one that stays never turns (%s)" % [four, two])
	_ok(0.16 * float(clock.row["lands"]) <= 0.2, "a clock's card slaps down within a fifth of a second")
	var sets: Array[Counted.Set] = [Counted.Set.new(10.0, 22 * 60 + 40, 8.0), Counted.Set.new(400.0, 6, 398.0)]
	_ok(clock.at(sets, 7.9) == null and clock.text(clock.at(sets, 9.0).to) == "22:39" and _said(clock, sets, 10.1)
		== "22:39 22:40"
		and _said(clock, sets, 11.0) == "22:40 22:40" and _said(clock, sets, 70.1) == "22:40 22:41" and _said(clock, sets, 399.0)
			== "00:05 00:05"
		and _said(clock, sets, 400.1) == "00:05 00:06",
		"set, it comes up a minute short and turns to it, runs on, and is set again without turning from where it had run to (%s)"
			% _said(clock, sets, 399.0))
	var once: Array[Counted.Set] = [Counted.Set.new(1.0, 30, 0.0)]
	_ok(_said(miles, once, 0.5) == "0028 0028" and _said(miles, once, 1.2) == "0028 0030" and _said(miles, once, 5000.0)
		== "0030 0030", "the odometer stands where it is set")
	var heard := clock.landings(sets, 530.0)
	_ok(clock.turns(sets, 530.0).size() == 10 and miles.turns(once, 530.0).size() == 1 and heard.size() == 11
		and miles.landings(once, 9.0).size() == 2
		and heard[-1] < 530.0 and clock.turns(sets, 400.5).size() == 8,
			"each turn is heard once a wheel that changes (%d of %d turns)" % [heard.size(), clock.turns(sets, 530.0).size()])
	var blank := clock.states(null)
	var turning := clock.states(clock.at(sets, 10.1))
	_ok(blank["d0"] == -1.0 and blank["f3"] == 1.0 and turning["d3"] == 90.0 and turning["f3"] > 0.0 and turning["f3"] < 1.0
		and turning["d2"] == 34.0
		and turning["f2"] < turning["f3"] and turning["d0"] == 22.0 and turning["f0"] == 1.0
			and clock.states(clock.at(sets, 12.0))["f3"] == 1.0,
		"its face is blank till it is set, then told each wheel's turn (%s)" % turning)
	print("counted_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _said(c: Counted, sets: Array[Counted.Set], t: float) -> String:
	var now := c.at(sets, t)
	return "%s %s" % [c.text(now.from), c.text(now.to)]
