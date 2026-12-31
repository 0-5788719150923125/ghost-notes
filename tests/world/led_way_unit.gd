extends "res://tests/unit_ok_case.gd"

## led_way_unit - a way a creature leads and the camera goes with ([LedWay]):
##
## - it is at its path's start as its turn begins and at its end as it ends, never far off the line between, and goes unevenly
##   (control: with no kicks and no lingers it goes at one speed), all but stopping where it lingers and slowing to its
##   end where it is told to;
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
## - one as long as a train goes on ahead, its tail neither up nor down, in water that nods a fish (control: the fish);
## - the light it carries swells from the one reach to the other;
## - one that `keeps` floats where it is told, putting itself right with small pushes ahead and backward, and faces what it is
##   told to;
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
	_heavy()
	_framed(led)
	_smooth(led)
	_steady(led)
	_stands()
	_moves(led)
	_floats()
	_noses()
	_keeps()
	_afloat()
	_stems()
	_flown(led)
	_ok(absf(led.shine(0.0) - 0.1) < 0.001 and absf(led.shine(LASTS) - 9.0) < 0.01 and led.shine(LASTS * 0.75) > 0.3,
		"its light swells from the one reach to the other: %.2f, %.2f, %.2f"
		% [led.shine(0.0), led.shine(LASTS * 0.75), led.shine(LASTS)])
	_ok(_made(_with({"shines": []})).shine(3.0) < 0.0, "CONTROL: one not told leaves it the creature's own")
	var shown := _made(_with({"shown": [1, 9]}))
	_ok(absf(shown.shows(0.0) - 1.0) < 0.01 and absf(shown.shows(LASTS) - 9.0) < 0.05 and led.shows(3.0) == 1.0,
		"its body is lit as brightly as it says (control: as usual where it says nothing)")
	quit(0 if _fails == 0 else 1)


# One that keeps its place stays by it, facing what it is to, putting itself back by pushes both ways, its beats run backward by
# some of them (control: one that swims its path never backs), and one whose places are two goes from the first to the last.
func _keeps() -> void:
	var said := {"by": "creature_1", "stands": [[0, 0, -400]], "toward": [[0, 0, 0]], "keeps": [[0, 0, 0]],
		"faces": [[300, 0, 0]],
		"wander": 20.0}
	var led := _made(WAY.merged({"path": [[0, 0, 0], [0, 0, 1]], "led": said}, true))
	var far := 0.0
	var off := 0.0
	var ahead := 0
	var back := 0
	var jolt := 0.0
	var moved := 0.0
	var n := int(LASTS * 30.0)
	for i in n:
		var t := i / 30.0
		far = maxf(far, led.place(t).length())
		moved += led.place(t).length() / n
		off = maxf(off, led._in(led.faces, t).angle_to(Vector3.RIGHT))
		var goes := led.gait(t + 1.0 / 30.0).beaten - led.gait(t).beaten
		ahead += int(goes > 0.002)
		back += int(goes < -0.002)
		jolt = maxf(jolt, (led.place(t + 2.0 / 30.0) - led.place(t + 1.0 / 30.0) * 2.0 + led.place(t)).length())
	_ok(far < 0.2 * 1.5 and moved > 0.2 * 0.05, "one that keeps its place is by it, and never quite still: %.3f m at most, %.3f"
		% [far, moved])
	_ok(off < 0.45, "...facing what it is to: %.2f radians off at most" % off)
	_ok(ahead > n * 0.3 and back > n * 0.05, "...pushing ahead and backward: %d and %d of %d frames" % [ahead, back, n])
	_ok(jolt < 0.002, "...never jolted: %.5f m" % jolt)
	var swims := _made(WAY)
	var backs := 0
	for i in n:
		backs += int(swims.gait((i + 1) / 30.0).beaten < swims.gait(i / 30.0).beaten)
	_ok(backs == 0, "CONTROL: one that swims its way never backs")
	var two := _made(WAY.merged({"path": [[0, 0, 0], [0, 0, 1]],
		"led": said.merged({"keeps": [[0, 0, 0], [0, 0, 500], [0, 0, 500]]}, true)}, true))
	_ok(two.place(0.0).length() < 0.3 and two.place(LASTS).distance_to(Vector3(0, 0, 5)) < 0.3,
		"one with a second place goes to it and stays: %v, %v" % [two.place(0.0), two.place(LASTS)])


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
	_ok(most > 0.005 and worst < 0.02, "the water carries it as well: %.4f m, %.5f off what the water does" % [most, worst])
	# (the camera beside it stays where it was as the water swings it, unless it `rides` that too)
	var swung := {}
	for rides: float in [0.0, 1.0]:
		var r: Dictionary = Passes.of({"ways": [_with({"rides": rides})]}, [], null, [], {}, ebb)["list"][0]
		var on := LedWay.of(r["led"], r["line"], LASTS, 60.0, 0.0, 5, 40.0)
		var still := _made(_with({"rides": rides}))
		var far := 0.0
		for i in 100:
			var t := i * 0.3
			far = maxf(far, ((on.place(t) - on.shot(t).eye) - (still.place(t) - still.shot(t).eye)).length())
		swung[rides] = far
	_ok(float(swung[1.0]) < float(swung[0.0]) * 0.25 and float(swung[0.0]) > 0.004,
		"a camera that rides the water too sees it swung no more: %s" % swung)


# Carried off, it swims against the water in hard strokes, floating or not, and is carried the less for it (controls: water that
# hardly moves is let be, and one carried the way it faces).
func _stems() -> void:
	var level := WAY.merged({"path": [[0, 0, 0], [0, 0, 1], [0, 0, 2]]}, true)
	level["led"] = (WAY["led"] as Dictionary).merged({"lingers": [], "wander": 0.0, "floats": true}, true)
	var beats := {}
	var far := {}
	for swell: float in [2.0, 0.1]:
		var ebb := Ebb.of({"world": {"ebb": {"far": swell, "seconds": 9.0, "toward": 0.0}}})
		var led := _made(level, ebb)
		var by := PackedFloat32Array([0.0, 0.0])
		var times := PackedFloat32Array([0.0, 0.0])
		for i in int(LASTS * 10.0) - 1:
			var hard := ebb.stemmed(i * 0.1 - Ebb.REACTS, Vector3.BACK) > 0.7
			by[int(hard)] += led.gait((i + 1) * 0.1).beaten - led.gait(i * 0.1).beaten
			times[int(hard)] += 0.1
		beats[swell] = by[1] / maxf(times[1], 0.1)
		far[swell] = by[0] / maxf(times[0], 0.1)
	_ok(float(beats[2.0]) > float(far[2.0]) * 2.0 and float(beats[2.0]) > 1.0,
		"carried off tail first it beats %.2f times a second (%.2f let be)" % [beats[2.0], far[2.0]])
	_ok(is_zero_approx(float(beats[0.1])), "CONTROL: water that hardly moves is let be")
	var strong := Ebb.of({"world": {"ebb": {"far": 2.0, "seconds": 9.0, "toward": 0.0}}})
	var both := 0
	for i in 200:
		both += int(strong.stemmed(i * 0.1, Vector3.BACK) > 0.7 and strong.stemmed(i * 0.1, Vector3.FORWARD) > 0.2)
	_ok(both == 0, "CONTROL: one carried the way it faces lets itself be")


func _with(more: Dictionary) -> Dictionary:
	return WAY.merged({"led": (WAY["led"] as Dictionary).merged(more, true)}, true)


func _wrong(way: Dictionary) -> PackedStringArray:
	return Passes.problems({"ways": [way]}, PackedStringArray(), "world.passes")


func _made(way: Dictionary, ebb: Ebb = null) -> LedWay.Led:
	var e: Dictionary = Passes.of({"ways": [way]}, [], null, [], {}, ebb)["list"][0]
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
	var slow := _made(_with({"kicks": 0.0, "lingers": [], "wander": 0.0, "slows": 0.8}))
	var ends := _speeds(slow)
	var last := ends.size() - 5
	_ok(ends[last] < ends[5] * 0.3 and ends[last] > 0.0 and even[last] > even[5] * 0.9,
		"told to, it slows all the way to its end: %.4f to %.4f (CONTROL, not told: %.4f to %.4f)"
		% [ends[5], ends[last], even[5], even[last]])
	_ok(slow.place(LASTS).distance_to(led.place(LASTS)) < 0.012, "...and is there as its turn ends all the same")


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
	var front := Vector3(0.0, 0.2, 0.5) * long
	var h := led.hung(long, 1.0, PropBody.head_sways.bind(1.0), front)
	var swung := 0.0
	var jolt := 0.0
	for i in range(1, int(LASTS * 30.0)):
		swung = maxf(swung, h.at(i / 30.0).lag.length() / long)
		jolt = maxf(jolt, h.at((i + 1) / 30.0).lag.distance_to(h.at(i / 30.0).lag) / long)
	_ok(swung > 0.03 and swung < 1.0 and jolt < 0.06, "its lure swings: %.3f of its length, %.3f in a frame" % [swung, jolt])
	var even := _made(WAY.merged({"path": [[0, 0, 0], [0, 0, 100], [0, 0, 200]],
		"led": {"by": "creature_1", "camera": [[2, 1, -5]],
		"wander": 0.0, "kicks": 0.0}}, true)).hung(long, 0.0, PropBody.head_sways.bind(0.0), front)
	var still := even.at(10.0).lag.distance_to(even.at(20.0).lag) / long
	_ok(still < swung * 0.2, "CONTROL: going evenly with its body still, it hangs still: %.4f" % still)
	_ok(led.hung(long, 1.0, PropBody.head_sways.bind(1.0), front).at(17.0).lag.distance_to(h.at(17.0).lag) < 1e-9,
		"...the same gone to at once as played up to")
	_lure_in_water(long, front)


# One that floats, all but still, in water with an ebb and in water with none: how far the end of its stalk goes about, each way.
func _lure_in_water(long: float, front: Vector3) -> void:
	var led := {"by": "creature_1", "camera": [[2, 1, -5]], "floats": true, "wander": 0.03}
	var way := WAY.merged({"path": [[0, 0, 0], [0, 0, 1]], "led": led}, true)
	var went: Array[Vector3] = []
	for ebb: Ebb in [Ebb.of({"world": {"ebb": {"far": 150.0 / 100.0, "seconds": 9.0}}}), null]:
		var h := _made(way, ebb).hung(long, 1.0, PropBody.head_sways.bind(0.7), front)
		var lo := Vector3.INF
		var hi := -Vector3.INF
		for i in int(LASTS * 20.0):
			var s := h.at(i / 20.0)
			lo = lo.min(s.lag / long)
			hi = hi.max(s.lag / long)
		went.append(hi - lo)
	_ok(minf(went[0].x, minf(went[0].y, went[0].z)) > 0.06 and went[0].length() < 1.2,
		"the water moves the lure of one that floats, along every axis: %s of its length" % went[0])
	_ok(went[1].length() < went[0].length() * 0.7, "CONTROL: in water that is still it moves less: %s" % went[1])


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
	var one := LedWay.Led.new()
	one.lasts = LASTS
	one.bends.resize(4)
	one.works.resize(4)
	one.beaten.resize(4)
	one.twitches = PackedVector2Array([Vector2(1.0, 0.3)])
	_ok(_turns_back(func(t: float) -> float: return one.gait(t).bend) == 1, "...each one bend and back, never a shake")
	_ok(_turns_back(func(t: float) -> float: return exp(-5.5 * t) * sin(17.0 * t)) > 1, "CONTROL: a shake goes back and forth")
	_ok(led.place(0.0).distance_to(led.place(LASTS)) > 0.0 and led.place(LASTS).is_finite(),
		"...and has got on a little by its end")


# How far the tail of one `long` (m) rises and falls about the way it goes, flown along a level line in moving water, a share of
# its length.
func _nods(long: float) -> float:
	var level := WAY.merged({"path": [[0, 0, 0], [0, 0, 100], [0, 0, 200]]}, true)
	level["led"] = (WAY["led"] as Dictionary).merged({"lingers": [], "wander": 0.0, "kicks": 0.0}, true)
	var led := _made(level, Ebb.of({"world": {"ebb": {"far": 2.0}}}))
	var f := Flights.Flier.new()
	f.names = PackedStringArray(["creature_1"])
	f.length = long
	f.gives = LedWay.gives(long)
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, LASTS)]), Callable(), 1.0)
	shots.led.append(ShownShots.Lead.of("creature_1", Vector2(0.0, LASTS), led))
	var flight := Flights.led(shots, f, 0, LASTS)[0].flights[0] as Flights.Flight
	var low := INF
	var high := -INF
	for i in int(LASTS * 5.0):
		var body := Flights.spine(flight, i / 5.0, long, 1.0)
		var off := (body[0].y - body[Flights.POINTS - 1].y) / long
		low = minf(low, off)
		high = maxf(high, off)
	return high - low


func _heavy() -> void:
	var fish := _nods(2.0)
	var squid := _nods(1600.0)
	_ok(squid < 0.002, "one a mile long goes up and down by %.4f of its length" % squid)
	_ok(fish > 0.05, "CONTROL: a fish in the same water by %.4f" % fish)


# How many times what [param at] says over four seconds turns back.
func _turns_back(at: Callable) -> int:
	var out := 0
	var way := 0.0
	for i in 240:
		var by := float(at.call((i + 1) / 60.0)) - float(at.call(i / 60.0))
		if absf(by) > 1e-5:
			out += int(way != 0.0 and signf(by) != way)
			way = signf(by)
	return out
