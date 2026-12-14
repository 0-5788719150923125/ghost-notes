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
## - its glass is lettered in its own degrees and sizes, its knob goes to its own steps, and it is silent in what its row does not
##   name (the control: the radar is heard there);
## - as a thing's play it makes all that of its acts, says when the eye is held and what is hidden on it;
## - the same from the same number, and another from another.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=swept_unit`)

const SONAR := {"label": "Sonar", "blurb": "A boat's, slow and deep.", "sweep": 4.0, "trail": 3, "cross_secs": 20.0,
	"clutter_most": 12,
	"clutter_room": [0.3, 0.3], "own_gain": 99, "gain_rest": 1, "gain_most": 5, "gain_least": 0, "gain_step": 0.5,
	"glass": {"face": "radar_scope", "radius": 100.0, "degrees": 2.0, "turns_at": 0.0, "foot": 0.5,
		"words": {"size": 10, "line": 12, "gap": 8, "held_size": 12, "held_line": 14, "held_wide": 90}},
	"heard": {"found": [{"what": "pong", "after": 1.0}]}}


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
	_ok(s.target_at(9.0).x == INF and not s.at(9.0).found and s.target_at(20.0) == spots[0]
		and s.target_at(40.0).distance_to((spots[0] as Vector2).lerp(spots[1], 0.5)) < 1e-4,
		"a contact is found once it is reported, and goes between places")
	var now := s.at(45.0)
	var trail := now.trail
	_ok(now.place == "PLACE 0" and trail.size() == 3
		and trail[0].at.distance_to(now.at) > 0.02
		and trail[0].fade > trail[2].fade and s.passes(30.0, 50.0).size() in [5, 6],
			"it is painted once a round, its earlier paints fading behind it")
	var call := Swept.Crossing.new()
	call.t = 5.0
	s.crossings = [call]
	var over := Swept.Overhead.new()
	over.t0 = 100.0
	over.t1 = 108.0
	over.closest = 4.0
	s.overhead = [over]
	_ok(s.crossing_at(call, 5.4).at.length() > 0.98 and s.crossing_at(call, 14.0).at.length()
		< 0.8 and s.crossing_at(call, 26.0) == null
		and s.at(104.0).planes.size() == s.at(99.0).planes.size() + 1,
			"what is called crosses from the edge and is gone; what is overhead is there while it is heard")
	var up := _turn(60.0, 1, 5)
	var down := _turn(80.0, 5, 1)
	s.turns = [up, down]
	_ok(s.gain_at(59.0) == 1.0 and is_equal_approx(s.gain_at(61.0), 3.0) and s.gain_at(70.0) == 5.0
		and is_equal_approx(Swept.step_at(up, 3), 61.0), "the gain turns a step at a time")
	var full := s.clutter_at(70.0)
	var near := true
	for c in full:
		near = near and c.at.distance_to(spots[1]) < 0.35 and not c.own
	_ok(s.clutter_at(59.0).is_empty() and full.size() == 12 and near and s.clutter_at(84.0).size() == 12 and s.clutter_at(84.0).any(func(c: Swept.Paint) -> bool: return c.fade < 1.0)
		and s.clutter_at(90.0).is_empty(),
			"past its rest the clutter comes up round the contact, and fades when it is turned down (%d, %d, %d)"
			% [s.clutter_at(59.0).size(), full.size(), s.clutter_at(90.0).size()])
	var radar := Swept.new(Data.read("plays", "radar"))
	radar.turns = [_turn(0.0, 3, 10)]
	_ok(radar.clutter_at(20.0).filter(func(c: Swept.Paint) -> bool: return c.own).size() == 1, "the control: the radar paints what stands at its own middle")
	_ok(s.gain_said(" 3 ") == 3 and s.gain_said("12") == 5 and s.gain_said("loud") == -1
		and is_equal_approx(s.gain_turn(1, 4), 1.5)
		and is_equal_approx(s.gain_share(2.5), 0.5), "its knob goes to its own steps at its own pace")
	var east := s.glass.beside(Vector2(0.5, 0.25))
	var bare := s.glass.beside(Vector2(0.0, 0.35))
	var clear := s.glass.beside(Vector2(0.0, 0.35), "THE SHELF")
	var held := s.glass.held("THE SHELF")
	_ok(s.glass.coordinates(Vector2(0.5, 0.25)) == PackedStringArray(["S 00°30.000'", "E 001°00.000'"])
		and east[0].rect.end.x < s.glass.px(Vector2(0.5, 0.25)).x and s.glass.beside(Vector2(-0.5, 0.25))[0].rect.position.x
		> s.glass.px(Vector2(-0.5, 0.25)).x and is_equal_approx(held.rect.end.y, s.glass.middle.y + 50.0),
		"its coordinates are written in its own degrees beside it, its place's name at its own foot (%s)" % [east[0].said])
	_ok(not clear[0].rect.merge(clear[1].rect).intersects(held.rect) and bare[0].rect.merge(bare[1].rect).intersects(held.rect),
		"they keep clear of the name (control: with no name they lie where it would be)")
	_ok((s._sounds["found"] as Array).size() == 1 and (s._sounds["turned"] as Array).is_empty()
		and not (radar._sounds["turned"] as Array).is_empty(),
			"silent in what its row does not name (control: the radar's knob clicks)")
	_ok(s.clutter_of(7) == s.clutter_of(7) and s.clutter_of(7) != s.clutter_of(8),
		"the same from the same number, another from another")
	_played(Swept.new(SONAR))
	print("swept_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## As a thing's play ([FacePlay]): its acts taken, one it is still to be found at among them.
func _played(s: Swept) -> void:
	s.begin({"rings": 4.0}, 7)
	var given := FacePlay.Given.new()
	given.now = 0.0
	given.told = {"overhead": [{"t0": 100.0, "t1": 108.0, "closest": 4.0}]}
	given.sentence_end = func(_after: int, least: float, latest: float) -> float: return minf(least + 1.0, latest)
	given.add({"kind": "ping", "place": "the wreck", "bearing": 90.0, "range": 2.0, "after": 0, "len": 2.0}, 10.0, 1.0, 3)
	given.add({"kind": "moving", "after": 4, "leave": 0.5}, 30.0, 1.0, 5)
	given.add({"kind": "ping", "place": "the shelf", "bearing": 180.0, "range": 3.0, "after": 9, "len": 2.0}, 36.0, 1.0, 6)
	given.add({"kind": "gain", "from": 1, "to": 3, "reach": 0.25, "turn": 1.0}, 50.0, 1.0, 8)
	given.add({"kind": "ping", "place": "the reef", "bearing": 0.0, "range": 1.0, "after": 20, "len": 2.0}, INF, 1.0, 9)
	s.take(given)
	_ok(s.awaits() and s.legs.size() == 3 and s.legs[1].t0 == 30.5 and s.legs[1].t1 == 36.0 and s.legs[2].t1 == INF
		and s.overhead.size() == 1 and s.turns[0].begins == 50.25, "its acts are its legs, its turns and what is overhead")
	var held := {}
	s.look(3, held)
	var watched := {}
	s.look(5, watched)
	var none := {}
	s.look(4, none)
	_ok(is_equal_approx(float(held["hold"]), 23.0) and is_equal_approx(float(watched["t1"]), 36.0) and none.is_empty(),
		"found, it holds the eye to a sentence's end; setting off, until it arrives (control: an act that is none of its own, nothing)")
	var told := s.shown(45.0)
	_ok(told.hides.size() == 2 and told.hides[0]["key"] != told.hides[1]["key"] and s.shown(5.0).hides.is_empty()
		and told.feeds["gain"] == 1.0
		and s.shown(52.0).feeds["gain"] == 3.0,
		"its coordinates are told to be hidden, each line by its own number (control: before it is found, none), its knob fed its gain")
	_ok(s.heard(INF).size() == 2, "heard found twice, and silent in what its row does not name (%d)" % s.heard(INF).size())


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
