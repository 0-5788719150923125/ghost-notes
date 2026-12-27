extends "res://tests/unit_ok_case.gd"

## filmed_top_unit - what happens on a top, filmed ([FilmedTop], [EyeShot], [MiniatureSheet]): the board of a table
## (data/films/board.json) and a fire pit (tests/fixtures/films/ring.json):
##
## - the camera goes to what is thrown as it stops and comes back, over the shoulder of who threw it; one that arrives is there as
##   it stops (the control: one that goes part of the way is not);
## - of two cameras that want a moment the first in the list has it; a seat's holds straight on to the next;
## - it walks beside who walks, all who set off together in one shot, and wanders only where nothing else wants it;
## - the opening falls onto the group standing together, from an eye that sees them past what is in the way, still at its end and
##   over every other camera; with nobody there it is pushed in on until the board's edge is at the frame's foot;
## - no shot jumps from one frame to the next; a tall frame keeps a landscape one's top edge;
## - a show with no opening has none.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=filmed_top_unit`)

const TALL := 9.0 / 16.0

var _standing: Array[Vector3] = []
var _wall := Vector2.INF


func _init() -> void:
	_rests()
	_order()
	_walks()
	_opening()
	_shots()
	print("filmed_top_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


func _pit() -> FilmedTop:
	var read := func(path: String) -> Dictionary: return JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/" + path))
	var f := FilmedTop.new(read.call("films/ring.json") as Dictionary, SatRound.new(read.call("rounds/pit.json") as Dictionary))
	f.head = Cameras.transform_at(Vector3(1.0, 6.0, 8.0), Vector3(1.0, 0.0, 2.0))
	f.head_lens = 50.0
	return f


func _table() -> FilmedTop:
	var f := FilmedTop.of("board", SatRound.of("board"))
	f.head = Cameras.transform_at(Vector3(0.0, 1.9, 1.5), Vector3(0.0, 0.0, 0.1))
	f.head_lens = 42.0
	return f


func _cam(f: FilmedTop, name: String, set: Dictionary) -> FilmedTop.Camera:
	return f.camera(name, func(key: String) -> float: return float(set.get(key, 0.0)))


func _rest(at: Vector3, who: String, thrown: float, stops: float) -> FilmedTop.Rested:
	var r := FilmedTop.Rested.new()
	r.at = at
	r.who = who
	r.thrown = thrown
	r.stops = stops
	return r


func _rests() -> void:
	for f: FilmedTop in [_table(), _pit()]:
		var name := "dice" if f.row["wants"].has("dice") else "stones"
		f.seats = {"Bea": 90.0}
		f.opened = -INF
		var at := Vector3(f.sat.middle.x, 0.0, f.sat.middle.y)
		var rests: Array[FilmedTop.Rested] = [_rest(at, "Bea", 20.0, 21.0)]
		var dist := func(reach: float, t: float) -> float:
			f.plan([_cam(f, name, {"far": 40.0, "reach": reach, "rise": 30.0, "top": 80.0, "holds": 2.0})], rests, [], [])
			return f.shot(t).eye.distance_to(at)
		_ok(absf(dist.call(1.0, 21.0) - 0.4) < 0.01, "%s: one that arrives is there as it stops" % name)
		_ok(f.shot(21.0).eye.x > at.x, "...from the side of who threw it")
		var up := func(t: float) -> float: return asin(clampf(f.shot(t).eye.y / 0.4, -1.0, 1.0))
		_ok(up.call(23.0) > up.call(21.0) + 0.5, "...rising over it while it holds")
		_ok(f.shot(5.0).eye.is_equal_approx(f.head.origin) and f.shot(60.0).eye.is_equal_approx(f.head.origin), "...and back")
		_ok(dist.call(0.5, 21.0) > 0.6, "control: one that goes half way is not")
		_steady(f, 15.0, 35.0, 0.2 if name == "dice" else 2.0)


func _steady(f: FilmedTop, t0: float, t1: float, most: float) -> void:
	var was := f.shot(t0).eye
	var worst := 0.0
	for i in int((t1 - t0) * 30.0):
		var now := f.shot(t0 + float(i) / 30.0).eye
		worst = maxf(worst, now.distance_to(was))
		was = now
	_ok(worst < most, "no shot jumps (%.3f m a frame)" % worst)


func _order() -> void:
	var f := _table()
	f.opened = -INF
	f.seats = {"Bea": 90.0, "Al": -90.0}
	var seat := _cam(f, "seat", {"height": 46.0, "back": 22.0, "lens": 30.0, "holds": 20.0})
	var dice := _cam(f, "dice", {"far": 30.0, "reach": 1.0, "rise": 80.0, "top": 80.0, "holds": 3.0})
	var rests: Array[FilmedTop.Rested] = [_rest(Vector3(0.5, 0.0, 0.3), "Al", 24.0, 25.0)]
	var turns: Array[FilmedTop.Turn] = [FilmedTop.Turn.of(30.0, "Al"), FilmedTop.Turn.of(10.0, "Bea"),
		FilmedTop.Turn.of(12.0, "Bea")]
	f.plan([dice, seat], rests, turns, [])
	_ok(f.shot(26.5).eye.distance_to(Vector3(0.5, 0.0, 0.3)) < 0.31, "the first in the list has the moment")
	f.plan([seat, dice], rests, turns, [])
	_ok(f.shot(26.5).eye.x > 1.0, "...and the seat's has it where it is first")
	var bea := f.wants.filter(func(w: FilmedTop.Want) -> bool: return w.way == FilmedTop.TURNS)
	_ok(bea.size() == 2 and (bea[0] as FilmedTop.Want).t0 == 10.0 and is_equal_approx((bea[0] as FilmedTop.Want).t1, 30.0),
		"one person's turns are one moment, which the next takes over")
	_ok(f.shot(45.0).eye.x < -1.0, "the next sits on the other side")


func _walk(t: float, name: String, from: Vector2, to: Vector2) -> FilmedTop.Walk:
	var w := FilmedTop.Walk.new()
	w.t = t
	w.name = name
	w.from = from
	w.to = to
	w.takes = 5.0
	return w


func _walks() -> void:
	var f := _pit()
	f.opened = -INF
	f.where = func(name: String, t: float) -> Variant:
		return Vector3((1.0 if name == "Al" else 2.0) + t * 0.1, 0.0, 0.0) if name != "Cy" else null
	var goer := _cam(f, "goer", {"low": 100.0, "back": 200.0, "side": 1.0, "lens": 40.0, "lingers": 1.0})
	var wander := _cam(f, "wander", {"after": 3.0, "speed": 2.0, "reach": 300.0, "height": 200.0, "lens": 40.0})
	f.plan([goer, wander], [], [],
		[_walk(30.0, "Al", Vector2.ZERO, Vector2(5, 0)), _walk(30.5, "Bo", Vector2.ZERO, Vector2(5, 0)),
		_walk(30.6, "Cy", Vector2.ZERO, Vector2(5, 0))])
	var them := f.wants.filter(func(w: FilmedTop.Want) -> bool: return w.way == FilmedTop.WALKS)
	_ok(them.size() == 1 and (them[0] as FilmedTop.Want).names.size() == 3, "who sets off together is in one shot")
	var s := f.shot(34.0)
	_ok(absf(s.at.x - (1.5 + 3.4) - 0.08) < 0.01 and absf(s.eye.z) > 1.99, "it goes beside them, looking a little ahead")
	var wanders := f.wants.filter(func(w: FilmedTop.Want) -> bool: return w.way == FilmedTop.LULLS)
	_ok(wanders.size() == 2 and (wanders[0] as FilmedTop.Want).t1 < 30.0 and (wanders[1] as FilmedTop.Want).t1 == INF,
		"it wanders before and after, never over them")
	_ok(f.shot(20.0).eye.distance_to(f.shot(24.0).eye) > 0.05, "...moving")


func _stood(_t: float) -> Array[Vector3]:
	return _standing


func _walled(eye: Vector3, _at: Vector3) -> bool:
	return _wall != Vector2.INF and (Vector2(eye.x, eye.z) - _wall).length() < 1.6


func _opening() -> void:
	for f: FilmedTop in [_table(), _pit()]:
		var by := 0.05 if f.row["wants"].has("dice") else 0.6
		var mid := f.sat.middle
		f.opened = 4.0
		f.standing = _stood
		f.blocked = _walled
		_standing = []
		_wall = Vector2.INF
		f.plan([], [], [], [])
		var end := f.opening_end()
		_ok(end >= 4.0 and f.wants.size() == 1 and f.wants[0].way == FilmedTop.OPENING, "the opening is over them all")
		var u := f.shot(end - 0.01)
		_ok(u.eye.distance_to(f.head.origin) < 0.8 * f.head.origin.length(), "with nobody there it pushes in from the head")
		_standing = [Vector3(mid.x, 0.0, mid.y), Vector3(mid.x + by, 0.0, mid.y), Vector3(mid.x - by * 20.0, 0.0, mid.y)]
		f.plan([], [], [], [])
		var s := f.shot(end - 0.01)
		_ok(absf(s.at.x - mid.x - by * 0.5) < 0.01, "it lands on who stands together, not on one far off")
		_ok(s.eye.is_equal_approx(f.shot(end - float(f.row["opening"]["still"]) * 0.5).eye), "still at its end")
		_ok(f.shot(0.0).eye.is_equal_approx(f.head.origin), "from the head")
		if by > 0.5:
			_wall = Vector2(s.eye.x, s.eye.z)
			f.plan([], [], [], [])
			var round := f.shot(end - 0.01).eye
			_ok(not _walled(round, Vector3.ZERO) and Vector2(round.x, round.z).distance_to(_wall) > 1.5,
				"round past what is in the way")
		_steady(f, 0.0, end + 4.0, 0.2 if by < 0.5 else 1.0)
		f.opened = -INF
		f.plan([], [], [], [])
		_ok(f.shot(1.0).eye.is_equal_approx(f.head.origin), "control: a show with no opening stays at the head")


func _shots() -> void:
	var s := EyeShot.of(Vector3(0, 2, 2), Vector3.ZERO, 40.0, 0.5)
	var top := func(x: EyeShot, aspect: float) -> float: return asin((x.at - x.eye).normalized().y) + atan(Cameras.lens(x.fov, aspect).y)
	_ok(absf(top.call(s.kept_top(TALL), TALL) - top.call(s, 16.0 / 9.0)) < 1e-4, "a tall frame keeps a landscape one's top edge")
	_ok(s.kept_top(16.0 / 9.0) == s, "control: a landscape one is as it is")
	var level := EyeShot.of(Vector3(0, 1, 5), Vector3(0, 0.9, 0), 40.0).under_horizon(4.0)
	_ok(top.call(level, 16.0 / 9.0) < -deg_to_rad(3.9), "one that saw the horizon looks under it")
	_ok(absf(MiniatureSheet.focus_of(s, 1.0) - 0.5) < 1e-4, "a miniature is in focus where it looks")
	# (the profile of the note last open stands over every camera, a test's too)
	CameraProfile.choose(CameraProfile.MADE)
	var sheet := MiniatureSheet.new(Vector2(0.24, 0.05), 0.1)
	sheet.before(s, 1.0)
	_ok(sheet.visible and is_equal_approx(sheet.position.distance_to(s.eye), 0.1), "its sheet is before the lens")
	sheet.before(EyeShot.of(s.eye, s.at, 40.0), 1.0)
	_ok(not sheet.visible, "control: none where it is no miniature")
	sheet.free()
