extends "res://tests/unit_ok_case.gd"

## disc_ball_unit - a lit ball with a patterned disc that turns to look ([DiscBall]), as two rows describe it: the shipped `eye`
## and the `beacon` of tests/fixtures/bodies/, unlike it in every part. No renderer.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=disc_ball_unit`)
##
## - Both rows hold to the schema of data/bodies/. Control: a misspelled part does not.
## - A seed is one ball, its counts inside its row's; another seed is another (the control).
## - It turns to the point it is told to look at and settles there, inside its own cone and no faster than its own limit. Two
##   converge on a near point and not on a far one (the control).
## - Its hole is as open as its row says, and a body with none has none. Its shutters close once and open again.

const DT := 1.0 / 60.0
const BEACON := "res://tests/fixtures/bodies/beacon.json"


func _initialize() -> void:
	print("disc_ball_unit")
	for key: String in ["eye", BEACON]:
		_ok(Schema.problems(Data.read("bodies", key), Data.schema_of("bodies"), key).is_empty(), "%s holds to its schema"
			% key.get_file())
	var wrong: Dictionary = Data.read("bodies", "eye").duplicate(true)
	wrong["glnt"] = wrong["glint"]
	wrong.erase("glint")
	_ok(Schema.problems(wrong, Data.schema_of("bodies"), "wrong").size() == 2, "control: a misspelled part does not")
	_seeds()
	_turns("eye")
	_turns(BEACON)
	_pairs()
	_opens()
	quit(1 if _fails > 0 else 0)


func _ball(key: String, seed := 3) -> DiscBall:
	return DiscBall.new(Data.read("bodies", key), seed)


func _play(b: DiscBall, secs: float) -> void:
	for i in roundi(secs / DT):
		b.update(DT, 0.4)


func _seeds() -> void:
	var a := _ball("eye")
	var same := _ball("eye")
	var other := _ball("eye", 4)
	_play(a, 3.0)
	_play(same, 3.0)
	_play(other, 3.0)
	_ok(a.hue == same.hue and a.aim == same.aim and a._strands.size() == same._strands.size(), "a seed is one ball")
	_ok(a.hue != other.hue and a._strands[0].shade != other._strands[0].shade, "control: another seed is another")
	_ok(a._strands.size() >= 70 and a._strands.size() <= 110 and a._pits.size() >= 4 and a._veins.size() >= 3,
		"an eye has the strands, pits and veins of its row (%d, %d, %d)" % [a._strands.size(), a._pits.size(), a._veins.size()])
	var b := _ball(BEACON)
	_ok(b._strands.size() == 12 and b._pits.is_empty() and b._veins.is_empty() and b.hue == 0.12,
		"a beacon has twelve even spokes and nothing else")
	_ok(is_equal_approx(b._strands[3].angle, TAU * 0.25), "...each a twelfth of the way round")


func _turns(key: String) -> void:
	var b := _ball(key)
	var turn: Dictionary = b.row["turn"]
	var fastest := 0.0
	var widest := Vector2.ZERO
	for i in 1800:
		b.update(DT, 0.4)
		fastest = maxf(fastest, b.aim_vel.length())
		widest = widest.max(b.aim.abs())
	_ok(fastest <= float(turn["fastest"]) + 1e-4 and fastest > 0.1 and widest.x <= float(turn["across"]) + 1e-5
		and widest.y <= float(turn["up"]) + 1e-5 and widest.x > 0.1,
		"%s looks about by itself inside its own limits (%.2f a second, %s)" % [key.get_file(), fastest, widest])
	b.autonomous = false
	b.look_at_point(Vector3.ZERO, Vector3(0.6, 0.0, 4.0))
	_play(b, 4.0)
	_ok(absf(b.aim.x - atan2(0.6, 4.0)) < 0.01, "...and settles on what it is told to look at (%.3f)" % b.aim.x)


func _pairs() -> void:
	var gaps := []
	for away: float in [1.0, 60.0]:
		var l := _ball("eye", 1)
		var r := _ball("eye", 2)
		for b: DiscBall in [l, r]:
			b.autonomous = false
			b.look_at_point(Vector3(-0.3 if b == l else 0.3, 0, 0), Vector3(0, 0, away))
			_play(b, 2.0)
		gaps.append(l.aim.x - r.aim.x)
	_ok(float(gaps[0]) > 0.4 and float(gaps[1]) < 0.02, "two converge on a near point; control: not on a far one (%s)"
		% str(gaps))


func _opens() -> void:
	var near := _ball("eye")
	var far := _ball("eye")
	for b: DiscBall in [near, far]:
		b.autonomous = false
	near.focus_dist = 1.0
	far.focus_dist = 40.0
	_play(near, 3.0)
	_play(far, 3.0)
	_ok(far._open > near._open + 0.2, "an eye's hole opens for what is far (%.2f against %.2f)" % [far._open, near._open])
	var none := _ball(BEACON)
	_play(none, 8.0)
	_ok(none._open < 0.01, "a beacon has no hole")
	near.close_once()
	_play(near, 0.14)
	var shut := near.shut
	_play(near, 0.3)
	_ok(shut > 0.95 and near.shut == 0.0, "its shutters close once and open again (%.2f)" % shut)
