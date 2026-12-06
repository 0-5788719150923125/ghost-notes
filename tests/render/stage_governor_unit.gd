extends "res://tests/unit_case.gd"

## stage_governor_unit - how often the stage is drawn while a scene is heavy ([StageGovernor]).
##   a unit of tests/render/render_units_check.gd (`-- --only=stage_governor_unit`)
##
## Frames are played to it as `main._process` plays them - what the frame before cost the app's thread, and how long it
## took in all - at a 160 Hz display's pace: a frame the stage ran in takes the scene's time, the others a refresh.
##
## A heavy script is spaced out and stays so: a scene costing the thread 111 ms a frame climbs to one frame in six
## and is held there (its own frames read heavy at every level); a light scene is never touched; one long frame (a
## scene's build) costs one level for a couple of seconds. It lets go a level at a time once the scene is light, and
## at once on a scene cut.
##
## A stage the graphics card is slow with is left alone, and said: frames 34 ms apart of which the thread spends 4
## never change the level, and [member StageGovernor.slow_elsewhere] says so. Control: the governor handed the whole
## frame's time instead changes level again and again on that trace (34 ms a frame drawn every frame; 9 ms once drawn
## every other). And a frame slow on the thread itself is not "elsewhere".
##
## A heavy UI is not the stage's: frames costing the thread 45 ms of which the stage adds 5 (the rest costs 40 without it) keep
## the stage at every frame but the one it sits out to measure the rest. Control: the same 45 ms with the stage costing 40 of
## it is spaced out.

const REFRESH := 1.0 / 160.0

var _fails: Array = []


func _initialize() -> void:
	_heavy()
	_light()
	_one_long_frame()
	_card_bound()
	_ui_bound()
	if _fails.is_empty():
		print("stage_governor_unit: ALL OK")
		quit(0)
		return
	print("stage_governor_unit: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


## Plays [param seconds] to [param g]: [param own] is what a frame the stage runs in costs the thread at the level it
## is at (ms; a Callable of the level), [param wait] what such a frame waits for besides (ms). A frame it does not run
## in costs the thread [param rest] ms and takes a refresh or that. [param whole] hands it the whole frame's time, as the
## governor was before. Returns {changes, most, least, active, frames}.
func _play(g: StageGovernor, seconds: float, own: Callable, wait: Callable, whole := false, rest := 1.0) -> Dictionary:
	var out := {"changes": 0, "most": g.level, "least": g.level, "active": 0, "frames": 0}
	var t := 0.0
	var own_ms := 0.0
	var delta := REFRESH
	while t < seconds:
		if g.step(delta * 1000.0 if whole else own_ms, delta):
			out["changes"] += 1
		out["most"] = maxi(out["most"], g.level)
		out["least"] = mini(out["least"], g.level)
		out["frames"] += 1
		# ...the frame that now runs: its cost is what the next step is handed
		if g.active:
			out["active"] += 1
			own_ms = float(own.call(g.level))
			delta = maxf(REFRESH, (own_ms + float(wait.call(g.level))) / 1000.0)
		else:
			own_ms = rest
			delta = maxf(REFRESH, rest / 1000.0)
		t += delta
	return out


func _flat(ms: float) -> Callable:
	return func(_level: int) -> float: return ms


func _heavy() -> void:
	print("-- a heavy script is spaced out")
	var g := StageGovernor.new()
	var r := _play(g, 20.0, _flat(111.0), _flat(1.0))
	var top := StageGovernor.PERIODS.size() - 1
	_ok(g.level == top and r["changes"] == top,
		"111 ms a frame climbs to one frame in %d and is held there (level %d, %d changes)"
		% [int(StageGovernor.PERIODS[top]), g.level, r["changes"]])
	_ok(not g.slow_elsewhere, "and is not called slow for anything but the thread")
	var held := _play(g, 10.0, _flat(111.0), _flat(1.0))
	_ok(held["changes"] == 0 and absf(float(held["frames"]) / float(held["active"]) - float(StageGovernor.PERIODS[top])) < 0.2,
		"there the stage runs one frame in six (%d of %d)" % [held["active"], held["frames"]])
	# it lets go a level at a time, once the scene is light
	var freed := _play(g, 12.0, _flat(5.0), _flat(1.0))
	_ok(g.level == 0 and freed["changes"] == top, "light again, it comes down a level at a time (%d changes, to level %d)"
		% [freed["changes"], g.level])
	# ...and at once on a cut
	_play(g, 10.0, _flat(111.0), _flat(1.0))
	_ok(g.level == top and g.cut() and g.level == 0 and g.active and g.cost == 0.0,
		"a scene cut lets go at once, and the next scene is measured afresh")
	_ok(not g.cut(), "a cut with nothing held changes nothing")


func _light() -> void:
	print("-- a light scene is never touched")
	var g := StageGovernor.new()
	var r := _play(g, 20.0, _flat(9.0), _flat(1.0))
	_ok(r["changes"] == 0 and r["active"] == r["frames"], "9 ms a frame runs every frame (%d changes)" % r["changes"])
	var mid := _play(StageGovernor.new(), 20.0, _flat(19.0), _flat(1.0))
	_ok(mid["changes"] == 0, "and so does 19 ms: neither heavy nor light")


func _one_long_frame() -> void:
	print("-- one long frame is not a heavy scene")
	# (a second into a light scene: a change of level waits [constant StageGovernor.CHANGE_EVERY] after the last)
	var g := StageGovernor.new()
	var n := [0]
	var r := _play(g, 8.0, func(_level: int) -> float:
		n[0] += 1
		return 300.0 if n[0] == 160 else 5.0, _flat(1.0))
	_ok(r["most"] == 1 and g.level == 0 and r["changes"] == 2,
		"a 300 ms frame costs one level, and it is given back (most %d, %d changes)" % [r["most"], r["changes"]])


func _card_bound() -> void:
	print("-- a stage the card is slow with is left alone")
	# 34 ms a frame of which the thread spends 4, as long as the stage is drawn every frame...
	var g := StageGovernor.new()
	var r := _play(g, 60.0, _flat(4.0), _flat(30.0))
	_ok(r["changes"] == 0 and r["most"] == 0,
		"frames 34 ms apart, 4 of them the thread's: the level never changes (%d changes in a minute)" % r["changes"])
	_ok(g.slow_elsewhere and g.whole > StageGovernor.HEAVY_MS and g.cost < StageGovernor.GOOD_MS,
		"and it is said: slow, and not for the thread's sake (%.0f ms a frame, %.0f of them its own)" % [g.whole, g.cost])
	# the control: the same governor handed the whole frame, where the card's work is waited for in the frames between once the
	# stage is drawn every other one
	var was := StageGovernor.new()
	var hunted := _play(was, 60.0, _flat(4.0), func(level: int) -> float: return 30.0 if level == 0 else 5.0, true)
	_ok(hunted["changes"] >= 20 and hunted["most"] >= 1,
		"CONTROL: handed the whole frame's time it hunts (%d changes in a minute, to level %d)"
		% [hunted["changes"], hunted["most"]])
	# ...and a frame slow on the thread itself is the thread's
	var own := StageGovernor.new()
	_play(own, 10.0, _flat(40.0), _flat(1.0))
	_ok(own.level > 0 and not own.slow_elsewhere, "a frame slow on the thread itself is spaced out, never called the card's")


func _ui_bound() -> void:
	print("-- a heavy UI is not the stage's")
	# every frame costs the thread 40 ms whether the stage runs or not (a card refreshing), and the stage adds 5
	var g := StageGovernor.new()
	var r := _play(g, 60.0, _flat(45.0), _flat(1.0), false, 40.0)
	_ok(r["most"] == 0 and g.level == 0 and float(r["active"]) / float(r["frames"]) > 0.98,
		"45 ms frames of which the stage adds 5: the stage runs at every frame but the one sat out to measure the rest (%d of %d, level at most %d)"
		% [r["active"], r["frames"], r["most"]])
	_ok(absf(g.stage_ms() - 5.0) < 1.0, "and what the stage costs is its own 5 ms (%.1f)" % g.stage_ms())
	# the control: the same 45 ms, the stage costing 40 of it
	var heavy := StageGovernor.new()
	var h := _play(heavy, 60.0, _flat(45.0), _flat(1.0), false, 5.0)
	_ok(h["most"] >= 2 and heavy.level >= 2,
		"CONTROL: 45 ms frames of which the stage costs 40 are spaced out (level %d)" % heavy.level)
