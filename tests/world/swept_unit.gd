extends "res://tests/unit_ok_case.gd"

## swept_unit - what a sweep paints on a round scope ([Swept]), with no tree, on a sonar of four rings with nothing at its middle,
## and the radar's row beside it:
##
## - a place reported is where its bearing and range say, named again the same spot; a track laid out from words alone keeps
##   inside its reach (the control: places far apart, never made to fit, would leave it);
## - a contact is found only once it is reported, goes between two places on its leg, and is painted as the sweep comes round, its
##   earlier paints behind it;
## - something called crosses from the edge and is gone when it is over; what passes overhead is there while it is heard;
## - the gain turns a step at a time; past its rest the clutter comes up round the contact as the sweep passes (the control: at
##   its rest, none) and fades when it is turned down; what stands at its middle is painted only where the row says it is;
## - the same from the same number, and another from another.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=swept_unit`)

const SONAR := {"label": "Sonar", "blurb": "A boat's, slow and deep.", "sweep": 4.0, "trail": 3, "cross_secs": 20.0,
	"clutter_most": 12,
	"clutter_room": [0.3, 0.3], "own_gain": 99, "gain_rest": 1, "gain_most": 5}


func _init() -> void:
	_ok(Schema.problems(SONAR, Swept.SCHEMA, "row").is_empty(), "the sonar's row reads")
	var s := Swept.new(SONAR)
	s.reseed(7)
	var spots := s.track_of([{"place": "the wreck", "bearing": 90.0, "range": 2.0},
		{"place": "the shelf", "bearing": 180.0, "range": 3.0}, {"place": "The Wreck"}], 4.0)
	_ok((spots[0] as Vector2).distance_to(Vector2(0.5, 0.0)) < 1e-4 and (spots[1] as Vector2).distance_to(Vector2(0.0, 0.75))
		< 1e-4 and spots[2] == spots[0],
		"a place is where its bearing and range say, named again the same (%s)" % [spots])
	var worded := s.track_of(range(9).map(func(i: int) -> Dictionary: return {"place": "north of buoy %d" % i, "words": 60}), 4.0)
	var far := 0.0
	for p: Vector2 in worded:
		far = maxf(far, p.length())
	_ok(far <= float(s.row["track_edge"]) + 1e-4 and 9.0 * 0.4 > 1.0, "a track laid out from words keeps inside its reach (%.2f)"
		% far)
	s.legs = [_leg(0, spots[0], spots[0], 10.0, 10.0), _leg(1, spots[0], spots[1], 30.0, 50.0)]
	_ok(s.target_at(9.0).x == INF and not s.at(9.0).has("blip") and s.target_at(20.0) == spots[0]
		and s.target_at(40.0).distance_to((spots[0] as Vector2).lerp(spots[1], 0.5)) < 1e-4,
		"a contact is found once it is reported, and goes between places")
	var now := s.at(45.0)
	var trail: Array = now["trail"]
	_ok(String(now["blip"]["label"]) == "PLACE 0" and trail.size() == 3
		and (trail[0]["at"] as Vector2).distance_to(now["blip"]["at"]) > 0.02
		and float(trail[0]["fade"]) > float(trail[2]["fade"]) and s.passes(30.0, 50.0).size() in [5, 6],
			"it is painted once a round, its earlier paints fading behind it")
	var call := Swept.Crossing.new()
	call.t = 5.0
	s.crossings = [call]
	var over := Swept.Overhead.new()
	over.t0 = 100.0
	over.t1 = 108.0
	over.closest = 4.0
	s.overhead = [over]
	_ok((s.crossing_at(call, 5.4)["at"] as Vector2).length() > 0.98 and (s.crossing_at(call, 14.0)["at"] as Vector2).length()
		< 0.8 and s.crossing_at(call, 26.0).is_empty()
		and (s.at(104.0)["planes"] as Array).size() == (s.at(99.0)["planes"] as Array).size() + 1,
			"what is called crosses from the edge and is gone; what is overhead is there while it is heard")
	var up := _turn(60.0, 1, 5)
	var down := _turn(80.0, 5, 1)
	s.turns = [up, down]
	_ok(s.gain_at(59.0) == 1.0 and is_equal_approx(s.gain_at(61.0), 3.0) and s.gain_at(70.0) == 5.0
		and is_equal_approx(Swept.step_at(up, 3), 61.0), "the gain turns a step at a time")
	var full := s.clutter_at(70.0)
	var near := true
	for c: Dictionary in full:
		near = near and (c["at"] as Vector2).distance_to(spots[1]) < 0.35 and not c.has("own")
	_ok(s.clutter_at(59.0).is_empty() and full.size() == 12 and near and s.clutter_at(84.0).size() == 12 and s.clutter_at(84.0).any(func(c: Dictionary) -> bool: return float(c["fade"]) < 1.0)
		and s.clutter_at(90.0).is_empty(),
			"past its rest the clutter comes up round the contact, and fades when it is turned down (%d, %d, %d)"
			% [s.clutter_at(59.0).size(), full.size(), s.clutter_at(90.0).size()])
	var radar := Swept.new(Data.read("sweeps", "radar"))
	radar.turns = [_turn(0.0, 3, 10)]
	_ok(radar.clutter_at(20.0).filter(func(c: Dictionary) -> bool: return c.has("own")).size() == 1, "the control: the radar paints what stands at its own middle")
	_ok(s.clutter_of(7) == s.clutter_of(7) and s.clutter_of(7) != s.clutter_of(8),
		"the same from the same number, another from another")
	print("swept_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


static func _leg(i: int, from: Vector2, to: Vector2, t0: float, t1: float) -> Swept.Leg:
	var out := Swept.Leg.new()
	out.i = i
	out.place = "place %d" % i
	out.from = from
	out.to = to
	out.t0 = t0
	out.t1 = t1
	return out


static func _turn(t: float, from: int, to: int) -> Swept.Turn:
	var out := Swept.Turn.new()
	out.t = t
	out.begins = t
	out.secs = 2.0
	out.from = from
	out.to = to
	return out
