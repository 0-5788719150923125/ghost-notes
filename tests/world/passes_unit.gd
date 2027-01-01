extends "res://tests/unit_ok_case.gd"

## passes_unit - the ways a camera goes through a world ([Passes]):
##
## - a way needs a path or a form there is, and its places are three numbers (control: a good one is not refused);
## - a way down a street keeps to the one nearest the place it names, as far as it goes and as high over it as it says
##   (control: named by the other, it goes down the other);
## - past [constant Passes.MOST] there are too many;
## - one that `sets_off` begins at a share of its steady speed and then goes at one speed (control: an eased one begins already
##   going);
## - with `looks` it turns from the first place to the last, through those between (control: with one `look` it never turns), and
##   one place alone is refused;
## - with `reveals` it ends turned toward that place, what it looked at held off the middle on the far side, at most the lens's
##   [constant Passes.EDGE] of its half, and quicker early in the turn than late, all the way round with [constant Passes.HELD] of
##   its way left; before its last stretch it does not turn (control: without `reveals` it ends on what it looked at);
## - what `faces` one of them has its front to where that camera is then, its law's `turn` from there (control: the same row
##   facing none keeps the layout's way), and one naming no way with a path is refused;
## - with `rolls` its frame turns over through them in order, upside down at 180 with its up pointing down, half way at the middle
##   of a turn (control: with none it is level), and a shot turned over keeps its roll when a portrait frame reframes it and when
##   it is blended toward another, going through every angle between;
## - a `spiral` goes round its place looking at it, drawing out by as many times each second (control: not by as many meters);
##   with no jolt anywhere in how fast it draws out (control: corners would show), and nothing puts it aside as it goes (control:
##   a way that is no spiral is kept out of what stands); played on past its end, it goes on drawing out (control: up to its end
##   it is its own shot);
## - `unbroken` passes hand every way a camera flies that is kept however hurried (control: by default none is).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=passes_unit`)

const GOOD := {"key": "in", "path": [[0, 10, 100], [0, 12, 0]], "look": [0, 5, -50]}


func _init() -> void:
	_ok(_wrong([GOOD]).is_empty(), "CONTROL: a good one is not refused: %s" % _wrong([GOOD]))
	_ok(not _wrong([]).is_empty(), "none at all is")
	_ok(not _wrong([{"key": "in", "form": "cave"}]).is_empty(), "a form there is none of is")
	_ok(_wrong([{"key": "in", "form": "cave"}], ["cave"]).is_empty(), "CONTROL: one there is is not")
	_ok(not _wrong([{"key": "in", "path": [[0, 10, 100]]}]).is_empty(), "a path of one place is")
	_ok(not _wrong([{"key": "in", "path": [[0, 10], [5, 5]]}]).is_empty(), "a place of two numbers is")
	_ok(not _wrong([GOOD.merged({"look": [1, 2]}, true)]).is_empty(), "a look of two numbers is")
	_ok(not _wrong([{"key": "in", "street": [5]}]).is_empty(), "a street by one number is")
	var lanes: Array = [PackedVector3Array([Vector3(-2, 0, 0), Vector3(2, 0, 0)]),
		PackedVector3Array([Vector3(-2, 0, 1), Vector3(2, 0, 1)])]
	for z: float in [0.0, 1.0]:
		var got := Passes.of({"ways": [{"key": "in", "street": [10, z * 100 + 5], "far": 100, "above": 3}]}, [], null, lanes)
		var line: PackedVector3Array = got["list"][0]["line"]
		_ok(is_equal_approx(line[0].z, z) and absf(line[0].distance_to(line[-1]) - 1.0) < 0.05
			and is_equal_approx(line[7].y, 0.03),
			"it goes down the street at %.0f: %s to %s" % [z, line[0], line[-1]])
	var many: Array = []
	for i in Passes.MOST + 1:
		many.append(GOOD)
	_ok(not _wrong(many).is_empty(), "more than %d are" % Passes.MOST)
	_turns()
	_reveals()
	_faced()
	_rolls()
	_unbroken()
	_sets_off()
	_spirals()
	_with_others()
	quit(0 if _fails == 0 else 1)


# The most that `of` (0 to 1 -> a number) is anywhere from where the four places about it say it should be.
func _jolt(of: Callable) -> float:
	var v := PackedFloat64Array()
	for k in 3001:
		v.append(float(of.call(k / 3000.0)))
	var most := 0.0
	for i in range(2, v.size() - 2):
		most = maxf(most, absf(v[i] - (-v[i - 2] + 4.0 * v[i - 1] + 4.0 * v[i + 1] - v[i + 2]) / 6.0))
	return most


func _spirals() -> void:
	var way := {"key": "out", "spiral": {"at": [10, 5, 20], "near": 5, "far": 2000, "turns": 3, "up": [15, 50, 20]}}
	_ok(_wrong([way]).is_empty(), "CONTROL: a spiral needs no path: %s" % _wrong([way]))
	_ok(not _wrong([{"key": "out", "spiral": {"at": [10, 5], "near": 5}}]).is_empty(),
		"one round a place of two numbers is refused")
	var e: Dictionary = Passes.of({"ways": [way]}, [])["list"][0]
	var mid := Vector3(0.1, 0.05, 0.2)
	var off := PackedFloat32Array()
	var looks := true
	for k in 11:
		var s := Passes.shot(k / 10.0, e)
		off.append(s.eye.distance_to(mid))
		looks = looks and s.at.is_equal_approx(mid)
	_ok(looks, "it looks at its place all the way")
	_ok(is_equal_approx(off[0], 0.05) and absf(off[10] - 20.0) < 0.01, "from as near as it says to as far (%.3f to %.2f m)"
		% [off[0], off[10]])
	_ok(absf(off[5] / off[4] - off[7] / off[6]) < 0.12 and off[7] - off[6] > (off[5] - off[4]) * 2.0,
		"as many times farther each second, CONTROL: not as many meters")
	_ok(absf((e["line"] as PackedVector3Array)[-1].distance_to(mid) - 20.0) < 0.01, "what reads its line has the same way")
	# past its end (a show played on past its own length) it goes on drawing out, as fast as it ended; CONTROL: up to its end it
	# is the shot itself
	var end := Passes.on_past(1.0, 60.0, e)
	var on := Passes.on_past(1.5, 60.0, e)
	var later := Passes.on_past(2.0, 60.0, e)
	_ok(end.eye.is_equal_approx(Passes.shot(1.0, e).eye)
		and Passes.on_past(0.5, 60.0, e).eye.is_equal_approx(Passes.shot(0.5, e).eye),
		"CONTROL: up to its end a pass played on is its own shot")
	_ok(on.eye.distance_to(mid) > off[10] * 1.05 and later.eye.distance_to(mid) > on.eye.distance_to(mid) * 1.05
		and on.at.is_equal_approx(mid),
		"past its end it goes on drawing out from its place (%.1f, %.1f, %.1f m)"
			% [off[10], on.eye.distance_to(mid), later.eye.distance_to(mid)])
	# however long after its end it is asked for, a spiral or a line, its place is a number
	var line := {"path": [[0, 10, 10], [0, 10, 40]], "look": [0, 0, 0]}
	var flown: Dictionary = Passes.of({"ways": [{"key": "line"}.merged(line)]}, [])["list"][0]
	_ok(Passes.on_past(1290.0, 0.1, flown).eye.is_finite() and Passes.on_past(100000.0, 0.1, e).eye.is_finite(),
		"long past its end its place is still a number")
	# (from a hundredth of a centimeter: ten times farther in the first half, twice in the second)
	var said := {"at": [10, 5, 20], "out": [0.01, 0.1, 0.2], "turns": 1, "up": [40], "lamp": {"until": 0.05, "bright": 2.0}}
	var world := {"passes": {"ways": [{"key": "out", "spiral": said}]}}
	var micro: Dictionary = Passes.of(world["passes"], [])["list"][0]
	var far := PackedFloat32Array()
	for x: float in [0.0, 0.5, 1.0]:
		far.append(Passes.shot(x, micro).eye.distance_to(mid) * 100.0)
	_ok(absf(far[0] - 0.01) < 1e-4 and absf(far[1] - 0.1) < 1e-3 and absf(far[2] - 0.2) < 1e-3,
		"through each distance of `out` (%s)" % far)
	_ok(Passes.shot(0.0, micro).lamp.r > 1.5 and Passes.shot(1.0, micro).lamp.r == 0.0 and Passes.shot(0.0, e).lamp
		== Color.BLACK,
		"its lamp is lit close by and out from afar, CONTROL: one with none carries none")
	# (how fast it draws out changes evenly: worked at 3000 places, each where the four about it say)
	var uneven := {"at": [10, 5, 20], "out": [0.01, 1.3, 9.5, 26.0, 48.0, 76.0, 106.0, 132.0], "turns": 2.3,
		"up": [47, 46, 47, 50, 52]}
	var winds: Dictionary = Passes.of({"ways": [{"key": "out", "spiral": uneven}]}, [])["list"][0]
	_ok(_jolt(func(x: float) -> float: return log(float(Passes._wound_at(winds["spiral"], x)[0]))) < 2e-6,
		"no jolt in how it draws out (%s)" % _jolt(func(x: float) -> float: return log(float(Passes._wound_at(winds["spiral"], x)[0]))))
	_ok(_jolt(func(x: float) -> float: return absf(x - 0.5) * 9.5) > 1e-4, "CONTROL: a corner is one")
	_ok(Passes.shot(0.5, e).cleared, "nothing leads a spiral aside: it was led round what stands ([EyeRoom])")
	# (a wall all round the place, a tenth of a centimeter off: over it)
	var low := PackedVector3Array()
	var high := PackedVector3Array()
	for k in 24:
		var p := mid + Vector3(sin(k * TAU / 24.0), 0.0, cos(k * TAU / 24.0)) * 0.001
		low.append(p - Vector3(0.0002, 0.0, 0.0002))
		high.append(p + Vector3(0.0002, 0.0007, 0.0002))
	var lifts := Passes.lifts_of(world, low, high, null)
	var over := Passes.shot(0.5, Passes.of(world["passes"], [], null, [], lifts)["list"][0]).eye.y
	_ok(over > high[0].y and Passes.shot(0.5, micro).eye.y < high[0].y,
		"steeper over what stands in its way (%.5f m), CONTROL: not told, through it" % over)
	_ok(Passes.lifts_of({"passes": {"ways": [GOOD]}}, low, high, null).is_empty(), "a way that is no spiral is flown as it says")


func _unbroken() -> void:
	var kept: Dictionary = Passes.of({"unbroken": true, "ways": [GOOD, GOOD.merged({"key": "two"}, true)]}, [])
	_ok((kept["list"] as Array).all(func(e: Dictionary) -> bool: return bool(e["unbroken"])), "every way of unbroken passes is kept")
	var taken := CirclingPart.taken_of((kept["list"] as Array)[0], 0, 1, AABB(Vector3(-10, 0, -10), Vector3(20, 5, 20)), [])
	_ok(taken.unbroken, "...and its camera keeps its flight however hurried")
	var plain: Dictionary = Passes.of({"ways": [GOOD]}, [])
	_ok(not bool((plain["list"] as Array)[0]["unbroken"]), "CONTROL: by default none is")


func _sets_off() -> void:
	var gathers := Passes.eased(0.01, 0.4) / 0.01
	var plain := Passes.eased(0.01) / 0.01
	var steady0 := (Passes.eased(0.9, 0.4) - Passes.eased(0.8, 0.4)) / 0.1
	_ok(absf(gathers - steady0 * Passes.SETS_OFF_AT) < 0.02, "a way that sets off begins at a share of its steady speed (%.3f)"
		% gathers)
	_ok(absf(plain - steady0 * Passes.SETS_OFF_AT) > 0.02, "CONTROL: an eased way does not (%.3f)" % plain)
	var steady := (Passes.eased(0.9, 0.4) - Passes.eased(0.8, 0.4)) / 0.1
	_ok(is_equal_approx(steady, (Passes.eased(0.6, 0.4) - Passes.eased(0.5, 0.4)) / 0.1)
		and is_equal_approx(Passes.eased(1.0, 0.4), 1.0), "...then goes on at one speed to its end")
	var e: Dictionary = Passes.of({"ways": [GOOD.merged({"sets_off": 0.4}, true)]}, [])["list"][0]
	_ok(Passes.shot(0.01, e).eye.distance_to(Passes.shot(0.0, e).eye)
		< Passes.shot(0.01, Passes.of({"ways": [GOOD]}, [])["list"][0]).eye
		.distance_to(Passes.shot(0.0, e).eye), "...and its camera is walked so")


func _rolls() -> void:
	var over: Dictionary = Passes.of({"ways": [GOOD.merged({"rolls": [0, 180]}, true)]}, [])["list"][0]
	var level: Dictionary = Passes.of({"ways": [GOOD]}, [])["list"][0]
	var end := Passes.shot(1.0, over)
	_ok(is_equal_approx(end.roll, PI) and end.transform().basis.y.dot(Vector3.UP) < -0.99,
		"turned over at its end, its up pointing down: %s" % end.transform().basis.y)
	_ok(is_equal_approx(Passes.shot(0.5, over).roll, PI * 0.5), "half way over at the middle of its turn")
	_ok(is_zero_approx(Passes.shot(1.0, level).roll) and Passes.shot(1.0, level).transform().basis.y.dot(Vector3.UP) > 0.5,
		"CONTROL: with no rolls it is level")
	_ok(is_equal_approx(end.kept_top(9.0 / 16.0).roll, PI), "a portrait frame keeps its roll")
	var mid := Passes.shot(1.0, level).toward(end, 0.5, Vector3.ZERO)
	_ok(is_equal_approx(mid.roll, PI * 0.5) and mid.transform().basis.is_conformal(),
		"blended toward one turned over, half way round: %.2f" % mid.roll)


func _turns() -> void:
	var places := [[0, 5, -50], [50, 5, -50], [50, 5, 50]]
	var turning := GOOD.merged({"looks": places}, true)
	_ok(_wrong([turning]).is_empty(), "looks of three places are not refused: %s" % _wrong([turning]))
	_ok(not _wrong([GOOD.merged({"looks": [[0, 5, -50]]}, true)]).is_empty(), "looks of one place are")
	var entry: Dictionary = Passes.of({"ways": [turning]}, [])["list"][0]
	var still: Dictionary = Passes.of({"ways": [GOOD]}, [])["list"][0]
	for i in places.size():
		var p: Array = places[i]
		var want := Vector3(float(p[0]), float(p[1]), float(p[2])) * 0.01
		var at := Passes.shot(i / 2.0, entry).at
		_ok(at.distance_to(want) < 0.001, "at %.1f it looks at place %d (%s)" % [i / 2.0, i, at])
	_ok(Passes.shot(0.0, still).at == Passes.shot(1.0, still).at, "CONTROL: with one look it never turns")


func _reveals() -> void:
	var way := {"key": "in", "path": [[0, 0, 100], [0, 0, 0]], "look": [0, 0, -100], "lens": 60.0}
	var plain: Dictionary = Passes.of({"ways": [way]}, [])["list"][0]
	var e: Dictionary = Passes.of({"ways": [way.merged({"reveals": [400, 0, -100]}, true)]}, [])["list"][0]
	var yaw := func(gone: float, entry: Dictionary) -> float:
		var s := Passes.shot(gone, entry)
		var f := s.at - s.eye
		return rad_to_deg(Vector2(0, -1).angle_to(Vector2(f.x, f.z)))
	_ok(absf(yaw.call(1.0, plain)) < 0.01, "CONTROL: without reveals it ends on what it looked at (%.2f)" % yaw.call(1.0, plain))
	_ok(absf(yaw.call(0.4, e)) < 0.01, "before its last stretch it does not turn (%.2f)" % yaw.call(0.4, e))
	var end: float = yaw.call(1.0, e)
	_ok(absf(absf(end) - 30.0 * Passes.EDGE) < 0.1, "it ends %.1f degrees round, the look at the edge" % end)
	var round_by: float = yaw.call(1.0 - Passes.HELD, e)
	_ok(absf(round_by - end) < 0.1, "it is all the way round with HELD of its way left (%.1f)" % round_by)
	var mid := 1.0 - (Passes.REVEAL + Passes.HELD) * 0.5
	_ok(absf(yaw.call(mid, e)) > absf(end) * 0.7, "it is most of the way round halfway through the turn (%.1f)"
		% yaw.call(mid, e))
	_ok(not _wrong([way.merged({"reveals": [1, 2]}, true)]).is_empty(), "reveals of two numbers are refused")


func _faced() -> void:
	var world := {"passes": {"ways": [{"key": "vista", "path": [[-100, 20, 0], [100, 20, 0]]}]}}
	var row := {"key": "gate", "members": [{"thing": "gate"}], "layout": {"use": "one", "at": [0, -100]}, "law": [],
		"faces": {"camera": "vista", "at": 1.0}}
	var file := {"distributions": [row], "world": world}
	var boxes := {"gate#gate#0": AABB(Vector3(-0.1, 0, -0.1), Vector3(0.2, 0.2, 0.2))}
	var yaw := func(f: Dictionary) -> float:
		return Distribution.work(Passes.faced(Distribution.rows_of(f), f["world"]), boxes, 3)[0].yaw[0]
	_ok(absf(yaw.call(file) - 45.0) < 0.5, "its front is to the camera there (%.1f degrees)" % yaw.call(file))
	var turned := file.duplicate(true)
	turned["distributions"][0]["law"] = [{"name": "turn", "formula": "10"}]
	_ok(absf(yaw.call(turned) - 55.0) < 0.5, "its law turns it on from there")
	var none := file.duplicate(true)
	(none["distributions"][0] as Dictionary).erase("faces")
	_ok(absf(yaw.call(none)) < 0.5, "CONTROL: facing none it stands as it is laid")
	var lost := file.duplicate(true)
	lost["distributions"][0]["faces"]["camera"] = "nowhere"
	_ok("".join(Distribution.problems(lost)).contains("faces") and not "".join(Distribution.problems(file)).contains("faces"),
		"a camera there is none of is refused")


func _wrong(ways: Array, forms := PackedStringArray()) -> PackedStringArray:
	return Passes.problems({"ways": ways}, forms, "world.passes")


# Others seen in a shot a creature leads: each on its own way, read as the leader's is.
func _with_others() -> void:
	var way := {"key": "lip", "path": [[0, 0, 0], [0, 0, 100]], "led": {"by": "creature", "camera": [[2, 1, -5]]},
		"with": [{"by": "creature_2", "path": [[0, 10, 0], [50, 10, 0]], "floats": true}]}
	_ok(_wrong([way]).is_empty(), "a shot may have others in it: %s" % [_wrong([way])])
	var bad := way.duplicate(true)
	bad["with"][0]["path"] = [[0, 10, 0]]
	_ok(_wrong([bad]).size() == 1, "...each with a way of two places or more (control)")
	var e: Dictionary = Passes.of({"ways": [way]}, [])["list"][0]
	var cast: Dictionary = (e["with"] as Array)[0]
	var goes := LedWay.of(cast["led"], cast["line"], 10.0, 60.0, 0.0, int(cast["salt"]))
	_ok(goes.by == "creature_2" and goes.place(10.0).x > goes.place(0.0).x and goes.place(0.0).y > 0.05,
		"...and it goes along it")
	_ok(not (Passes.of({"ways": [way.merged({"with": []}, true)]}, [])["list"][0] as Dictionary).has("with"),
		"...none where none is named")
