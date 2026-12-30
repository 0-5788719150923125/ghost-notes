extends "res://tests/unit_ok_case.gd"

## led_way_unit - a way a creature leads and the camera goes with ([LedWay]):
##
## - it is at its path's start as its turn begins and at its end as it ends, never far off the line between, and goes unevenly
##   (control: with no kicks and no lingers it goes at one speed), all but stopping where it lingers;
## - it is in the frame all along, wherever the camera is told to be and to look, and the camera is as far from it as it was told
##   (control: a frame turned to a place behind it with nothing holding it back loses it);
## - one that stands apart holds its eye and its frame while the creature goes by, turns after it a little where told to, and
##   moves slowly from the one place to the other where it has two (control: a camera beside it does neither);
## - neither the camera nor the creature ever jolts from one frame to the next, a pull from near to far among them;
## - the camera is steady while the creature kicks and glides: what it does in a second changes far less than what the creature
##   does (control: the creature's own changes);
## - its beats run on, quicker as it kicks and never backward or by a jump, its body never bent past its most; what hangs from it
##   is left behind by a kick and swings, no more than so far, from the first frame (control: one going straight and evenly with
##   its body still leaves it hanging still);
## - the creature flies exactly where the camera takes it to be, from before its turn to after it ([method Flights.led]), one
##   known by another name none of it (control);
## - the light it carries swells from the one reach to the other;
## - a way with no path, no camera or a place of two numbers is refused (control: a good one is not).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=led_way_unit`)

const WAY := {"key": "in", "path": [[0, 0, 0], [40, 6, 60], [10, -4, 140], [60, 0, 200]], "lens": 60, "glide": 0,
	"led": {"by": "creature_1", "camera": [[2, 1, -5], [4, 0.5, 1], [6, 20, -90]], "toward": [[-80, 0, 100], [200, 0, 160]],
		"turned": [0, 1, 1], "lingers": [[0.5, 5]], "wander": 0.5, "shines": [10, 10, 900]}}
const LASTS := 30.0


func _init() -> void:
	_ok(_wrong(WAY).is_empty(), "CONTROL: a good one is not refused: %s" % [_wrong(WAY)])
	_ok(not _wrong(WAY.merged({"path": []}, true)).is_empty(), "one with no path is")
	_ok(not _wrong(_with({"camera": []})).is_empty(), "one with no place for the camera is")
	_ok(not _wrong(_with({"camera": [[1, 2]]})).is_empty(), "a place of two numbers is")
	_ok(not _wrong(_with({"stands": [[1, 2, 3]]})).is_empty(), "one whose camera both goes beside it and stands is")
	var led := _made(WAY)
	_goes(led)
	_framed(led)
	_smooth(led)
	_steady(led)
	_stands()
	_moves(led)
	_floats()
	_noses()
	_afloat()
	_flown(led)
	_ok(absf(led.shine(0.0) - 0.1) < 0.001 and absf(led.shine(LASTS) - 9.0) < 0.01 and led.shine(LASTS * 0.75) > 0.3,
		"its light swells from the one reach to the other: %.2f, %.2f, %.2f"
		% [led.shine(0.0), led.shine(LASTS * 0.75), led.shine(LASTS)])
	_ok(_made(_with({"shines": []})).shine(3.0) < 0.0, "CONTROL: one not told leaves it the creature's own")
	var shown := _made(_with({"shown": [1, 9]}))
	_ok(absf(shown.shows(0.0) - 1.0) < 0.01 and absf(shown.shows(LASTS) - 9.0) < 0.05 and led.shows(3.0) == 1.0,
		"its body is lit as brightly as it says (control: as usual where it says nothing)")
	quit(0 if _fails == 0 else 1)


# One that goes about by itself keeps to its ground, never under it, in no hurry and in no order; the same number is the same
# evening (control: another is another), and one that keeps to a path is not there.
func _noses() -> void:
	var way := _with({"camera": [], "stands": [[4, 2, -6], [6, 3, -9]], "noses": 5.0, "wander": 0.0}).merged(
		{"path": [[0, 1, 0], [1, 1, 0]]}, true)
	var led := _made(way)
	var off := 0.0
	var low := INF
	var turned := 0.0
	var still := 0
	var jolts := 0.0
	for i in 300:
		var t := i * 0.1
		var p := led.place(t)
		off = maxf(off, Vector2(p.x, p.z).length())
		low = minf(low, p.y)
		turned += absf(wrapf(atan2(led.faces[i + 61].x, led.faces[i + 61].z) - atan2(led.faces[i + 60].x, led.faces[i + 60].z),
			-PI, PI))
		still += int(led.place(t + 0.1).distance_to(p) * 10.0 < 0.005)
		jolts = maxf(jolts, (led.place(t + 0.0333) - p * 2.0 + led.place(t - 0.0333)).length())
	_ok(off < 0.05 * 1.6 and off > 0.05 * 0.3, "one that noses goes about its ground and no farther: %.4f m" % off)
	_ok(low > 0.009, "...never under its floor: %.4f" % low)
	_ok(turned > PI, "...turning about: %.1f radians" % turned)
	_ok(still > 30 and still < 290, "...stopping at some things: %d of 300" % still)
	_ok(jolts < 0.0006, "...and never by a jump: %.5f m" % jolts)
	_ok(_made(way).place(12.0).is_equal_approx(led.place(12.0)), "the same number is the same evening")
	var e: Dictionary = Passes.of({"ways": [way]}, [])["list"][0]
	_ok(not LedWay.of(e["led"], e["line"], LASTS, 60.0, 0.0, 6).place(12.0).is_equal_approx(led.place(12.0)),
		"CONTROL: another is another")


# The water carries it as well, by the show's clock and not its turn's (control: still water does not).
func _afloat() -> void:
	var ebb := Ebb.of({"world": {"ebb": {"far": 2.0, "seconds": 8.0}}})
	var e: Dictionary = Passes.of({"ways": [WAY]}, [], null, [], {}, ebb)["list"][0]
	var led := LedWay.of(e["led"], e["line"], LASTS, 60.0, 0.0, 5, 40.0)
	var plain := _made(WAY)
	var worst := 0.0
	var most := 0.0
	for i in 100:
		var off := led.place(i * 0.3) - plain.place(i * 0.3)
		most = maxf(most, off.length())
		worst = maxf(worst, off.distance_to(ebb.taken(40.0 + i * 0.3)))
	_ok(most > 0.005 and worst < 0.0015, "the water carries it as well: %.4f m, %.5f off what the water does" % [most, worst])


func _with(more: Dictionary) -> Dictionary:
	return WAY.merged({"led": (WAY["led"] as Dictionary).merged(more, true)}, true)


func _wrong(way: Dictionary) -> PackedStringArray:
	return Passes.problems({"ways": [way]}, PackedStringArray(), "world.passes")


func _made(way: Dictionary) -> LedWay.Led:
	var e: Dictionary = Passes.of({"ways": [way]}, [])["list"][0]
	return LedWay.of(e["led"], e["line"], LASTS, 60.0, 0.0, 5)


func _speeds(led: LedWay.Led) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in int(LASTS * 10.0):
		out.append(led.place((i + 1) * 0.1).distance_to(led.place(i * 0.1)) * 10.0)
	return out


func _goes(led: LedWay.Led) -> void:
	_ok(led.place(0.0).distance_to(Vector3.ZERO) < 0.01 and led.place(LASTS).distance_to(Vector3(0.6, 0.0, 2.0)) < 0.01,
		"it goes from its path's start to its end: %s to %s" % [led.place(0.0), led.place(LASTS)])
	var line: PackedVector3Array = Passes.of({"ways": [WAY]}, [])["list"][0]["line"]
	var most := 0.0
	for i in 300:
		var p := led.place(i * 0.1)
		var least := INF
		for q in line:
			least = minf(least, q.distance_to(p))
		most = maxf(most, least)
	_ok(most < 0.012, "...never far off its line: %.4f m" % most)
	var on := _speeds(led)
	var even := _speeds(_made(_with({"kicks": 0.0, "lingers": [], "wander": 0.0})))
	var spread := func(list: PackedFloat32Array) -> float:
		var s := list.duplicate()
		s.sort()
		return s[int(s.size() * 0.95)] / maxf(s[int(s.size() * 0.05)], 1e-6)
	_ok(spread.call(on) > 2.0 and spread.call(even) < 1.1, "it goes unevenly: %.1f times (CONTROL, told to go evenly: %.2f)"
		% [spread.call(on), spread.call(even)])
	_ok(on[150] < on[60] * 0.5, "it all but stops where it lingers: %.4f, elsewhere %.4f" % [on[150], on[60]])


# How far off the middle of shot `s` place `p` is, in half frames of its short side.
func _off(s: EyeShot, p: Vector3) -> float:
	var q := s.transform().affine_inverse() * p
	return INF if q.z >= 0.0 else Vector2(q.x, q.y).length() / -q.z / tan(deg_to_rad(s.fov) * 0.5)


func _framed(led: LedWay.Led) -> void:
	var most := 0.0
	for i in 301:
		most = maxf(most, _off(led.shot(i * 0.1), led.place(i * 0.1)))
	_ok(most < 0.95, "it is in the frame all along: at most %.2f of the way to its edge" % most)
	var s := led.shot(20.0)
	var lost := EyeShot.of(s.eye, Vector3(-0.8, 0.0, 1.0), 60.0)
	_ok(_off(lost, led.place(20.0)) > _off(s, led.place(20.0)),
		"CONTROL: a frame turned all the way to a place puts it farther off")
	var first := led.shot(0.0).eye.distance_to(led.place(0.0))
	var last := led.shot(LASTS).eye.distance_to(led.place(LASTS))
	_ok(absf(first - 0.0548) < 0.012 and absf(last - 0.924) < 0.03, "the camera is as far off as it was told: %.3f, %.3f m"
		% [first,
		last])


func _smooth(led: LedWay.Led) -> void:
	var worst := {"eye": 0.0, "look": 0.0, "it": 0.0}
	var dt := 1.0 / 30.0
	for i in range(1, int(LASTS / dt) - 1):
		var t := i * dt
		var a := led.shot(t - dt)
		var b := led.shot(t)
		var c := led.shot(t + dt)
		var near := maxf(b.eye.distance_to(led.place(t)), 0.01)
		worst["eye"] = maxf(worst["eye"], ((c.eye - b.eye) - (b.eye - a.eye)).length() / near)
		var la := (a.at - a.eye).normalized()
		var lb := (b.at - b.eye).normalized()
		var lc := (c.at - c.eye).normalized()
		worst["look"] = maxf(worst["look"], ((lc - lb) - (lb - la)).length())
		worst["it"] = maxf(worst["it"], ((led.place(t + dt) - led.place(t)) - (led.place(t) - led.place(t - dt))).length() / near)
	for k: String in worst:
		_ok(float(worst[k]) < 0.004, "nothing jolts from a frame to the next: %s %.5f" % [k, worst[k]])


func _steady(led: LedWay.Led) -> void:
	var eye := 0.0
	var own := 0.0
	for i in range(10, int(LASTS * 10.0) - 10):
		# (up to where it draws far back)
		var t := i * 0.1
		if t > LASTS * 0.55:
			break
		eye = maxf(eye, (led.shot(t + 0.5).eye - led.shot(t).eye * 2.0 + led.shot(t - 0.5).eye).length())
		own = maxf(own, (led.place(t + 0.5) - led.place(t) * 2.0 + led.place(t - 0.5)).length())
	_ok(eye < own * 0.4, "the camera is steady where the creature is not: %.4f m, CONTROL, its own %.4f" % [eye, own])


# How far the eye goes (m) and the look turns (radians) over the whole of `led`'s turn, at the most.
func _strays(led: LedWay.Led) -> Vector2:
	var a := led.shot(0.0)
	var most := Vector2.ZERO
	for i in range(1, 60):
		var b := led.shot(i * LASTS / 59.0)
		most = most.max(Vector2(a.eye.distance_to(b.eye), (a.at - a.eye).angle_to(b.at - b.eye)))
	return most


func _stands() -> void:
	var apart := {"camera": [], "stands": [[150, 40, -60]], "toward": [[20, 0, 100]]}
	_ok(_wrong(_with(apart)).is_empty(), "one that stands apart is not refused: %s" % [_wrong(_with(apart))])
	var still := _strays(_made(_with(apart)))
	_ok(still.x < 1e-6 and still.y < 1e-3, "it holds its place and its frame: %s" % still)
	var glances := _strays(_made(_with(apart.merged({"follows": 0.3}))))
	var follows := _strays(_made(_with(apart.merged({"follows": 1.0}))))
	_ok(glances.x < 1e-6 and glances.y > 0.05 and glances.y < follows.y * 0.6,
		"told to, it glances after the creature: %.2f of %.2f" % [glances.y, follows.y])
	var slow := _made(_with(apart.merged({"stands": [[150, 40, -60], [150, 60, -20]]}, true)))
	_ok(absf(_strays(slow).x - 0.447) < 0.01 and slow.shot(LASTS * 0.5).eye.y > 0.45, "two places are one slow move: %.3f m"
		% _strays(slow).x)
	_ok(_strays(_made(WAY)).x > 0.5, "CONTROL: one beside the creature goes with it")


func _moves(led: LedWay.Led) -> void:
	var least := INF
	var most := 0.0
	var bent := 0.0
	for i in int(LASTS * 30.0):
		var a := led.gait(i / 30.0)
		var b := led.gait((i + 1) / 30.0)
		least = minf(least, (b.beaten - a.beaten) * 30.0)
		most = maxf(most, (b.beaten - a.beaten) * 30.0)
		bent = maxf(bent, absf(a.bend))
	_ok(least > 0.1 and most < 2.5 and most > least * 1.2, "it beats on, quicker as it kicks: %.2f to %.2f" % [least, most])
	_ok(bent > 0.01 and bent <= LedWay.BENDS_MOST, "it bends into its turns: %.2f" % bent)
	var long := 0.02
	var h := led.hung(long, 1.0, PropBody.head_sways.bind(1.0))
	var swung := 0.0
	var jolt := 0.0
	for i in range(1, int(LASTS * 30.0)):
		swung = maxf(swung, h.at(i / 30.0).length() / long)
		jolt = maxf(jolt, h.at((i + 1) / 30.0).distance_to(h.at(i / 30.0)) / long)
	_ok(swung > 0.03 and swung < 1.0 and jolt < 0.06, "its lure swings: %.3f of its length, %.3f in a frame" % [swung, jolt])
	var even := _made(WAY.merged({"path": [[0, 0, 0], [0, 0, 100], [0, 0, 200]],
		"led": {"by": "creature_1", "camera": [[2, 1, -5]],
		"wander": 0.0, "kicks": 0.0}}, true)).hung(long, 0.0, PropBody.head_sways.bind(0.0))
	var still := even.at(10.0).distance_to(even.at(20.0)) / long
	_ok(still < swung * 0.2, "CONTROL: going evenly with its body still, it hangs still: %.4f" % still)


func _flown(led: LedWay.Led) -> void:
	var shots := ShownShots.new(PackedVector2Array([Vector2(10.0, 10.0 + LASTS)]), Callable(), 0.56)
	shots.led.append(ShownShots.Lead.of(led.by, shots.spans[0], led))
	var f := Flights.Flier.new()
	f.names = PackedStringArray(["Lantern fish", "creature_1"])
	var plan := Flights.led(shots, f, 0, 40.0)
	_ok(plan.size() == 1, "it is flown over its turn")
	var most := 0.0
	for i in 290:
		var t := 10.05 + i * 0.1
		var on := Flights.flying(plan, 0, t, 40.0)
		most = maxf(most, INF if on == null else on.at(t).distance_to(led.place(t - 10.0)))
	_ok(most < 0.0005, "...where the camera takes it to be: %.5f m off at most" % most)
	_ok(Flights.spine(plan[0].flights[0], 10.0, 0.02, 1.0).size() == Flights.POINTS, "...its body behind it from the first frame")
	_ok(shots.led_by(f.names, 12.0) != null and shots.led_by(f.names, 5.0) == null, "...and leads the eye then alone")
	f.names = PackedStringArray(["Shark"])
	_ok(Flights.led(shots, f, 0, 40.0).is_empty(), "CONTROL: another creature leads none")


func _floats() -> void:
	var way := WAY.merged({"path": [[0, 0, 0], [0, 10, 60], [0, 0, 120]],
		"led": {"by": "creature_1", "camera": [[2, 1, -5]], "wander": 0.0, "floats": true}}, true)
	var led := _made(way)
	var swims := _made(way.merged({"led": {"by": "creature_1", "camera": [[2, 1, -5]], "wander": 0.0}}, true))
	var idle := 0
	var idle_swims := 0
	var paddles := 0
	var was := false
	var n := int(LASTS * 30.0)
	for i in n:
		var g := led.gait(i / 30.0)
		idle += int(PropBody.works_at(g.works) < 0.15)
		idle_swims += int(PropBody.works_at(swims.gait(i / 30.0).works) < 0.15)
		paddles += int(g.works > 0.3 and not was)
		was = g.works > 0.3
	_ok(idle > n * 0.5, "one that floats is still most of the time: %d of %d frames" % [idle, n])
	_ok(paddles >= 2 and paddles <= 9, "...with a paddle now and then: %d" % paddles)
	_ok(idle_swims == 0, "CONTROL: one that swims never is")
	_ok(led.twitches.size() >= 4, "...and it twitches: %d times" % led.twitches.size())
	var step := 0.0
	for i in n:
		step = maxf(step, absf(led.gait((i + 1) / 30.0).bend - led.gait(i / 30.0).bend))
	_ok(step > 0.02 and step < 0.25, "...quickly, never in one frame: %.2f radians at most" % step)
	_ok(led.place(0.0).distance_to(led.place(LASTS)) > 0.0 and led.place(LASTS).is_finite(),
		"...and has got on a little by its end")
