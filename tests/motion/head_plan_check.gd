extends SceneTree

## head_plan_check - a speaker's head performed from a show's phrases ([HeadPlan], [HeadBank]). It holds:
##
## - a phrase is made safe: its ranges ordered and bounded, a phrase with no move dropped, each name once in a bank;
## - a pure function of its calls, words, bank and number (control: another number performs otherwise);
## - never the same twice: one phrase performed twice in one show lands in different places;
## - a move changes the head's turn, tip and lean as it goes, the turn leading the lean - never all arriving together;
## - a called phrase begins at its word, and a move written to land on a stressed word lands on one;
## - with nothing called the head still performs from the bank (control: with no bank it rests at home);
## - through the opening and the close it keeps near home, between them it goes out to the sides (the control);
## - turned away from the microphone the voice muffles (control: facing it, it does not); the mouth never enters the windscreen;
## - as gently as the Camera card's head camera says: Reach 0 and Turns 0 keep it home facing the microphone, Pace 0.5 moves less
##   often (control: its own feel performs as before); a mouth at one ear is heard there far more than a lean is;
## - made as the words arrive it performs what the plan of all of them does (control: calmed as if the reading ended there); the
##   head rests at the chair wherever the microphone is moved;
## - measured as its designer is told: a weave crosses the ears, a calm phrase does not;
## - from one side of the microphone to the other the head goes round the chair's side, its face turning no faster than a head
##   turns, never over the capsule (control: a straight line between the same places passes over it, the face flipping);
## - while the hands work something only a near head reaches, the head stays that near, eased in and out (control: no span);
##   a head resting at home within that reach is never moved as it eases in (control: the soft edge begun inside home moves it),
##   and as the reach closes past home the head is drawn in without a jump;
## - a reading started part way is performed on the whole reading's clock: its first seconds go out to the sides (control: the
##   same words read from the top keep near home through the opening);
## - the eyes never look behind: a thing shown behind the head turns them no further than LOOK_ROUND (control: the way to it is
##   past it);
## - while a thing is shown the head keeps to the chair's side and sat back (control: the same plan without it goes round to an
##   ear and leans in);
## - two things shown one after the other hold the eyes all the while (control: with a gap between, they leave and come back);
## - a look the script marks takes the eyes to its first point and over to its second (control: with no look they are elsewhere);
##   as a calm head takes it: no higher than LOOK_UP, never turning fast, a sweep too wide for its time going part of the way
##   (control: the sweep within its time reaches its end);
## - a bank is kept for its show and read back, the one before a version back.
##
##   godot --headless --path . --script tests/motion/head_plan_check.gd

const ROOT := "user://head_plan_check"

var _fails := 0
var _checks := 0


func _init() -> void:
	var bank := HeadBank.phrases_of(JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/studio/head_bank.json")))
	_ok(bank.size() == 5, "the fixture bank reads whole (%d phrases)" % bank.size())
	var odd := HeadPlan.sanitize_phrase({"name": "Odd ONE",
		"moves": [{"side": [200, -300], "distance": 0.01, "turn": [90, -90]}]})
	var m0: Dictionary = (odd["moves"] as Array)[0]
	_ok(odd["name"] == "odd one" and m0["side"] == [-135.0, 135.0]
		and is_equal_approx(float((m0["distance"] as Array)[0]), HeadPlan.NEAREST)
		and m0["turn"] == [-90.0, 90.0], "a phrase is made safe: %s" % str(m0))
	_ok(HeadPlan.sanitize_phrase({"name": "none", "moves": []}).is_empty()
		and HeadBank.phrases_of({"phrases": [bank[0], bank[0]]}).size() == 1,
		"a phrase with no move is dropped, and a name is kept once")

	var words := _words(200, 0.42, 3.0)
	var calls := [{"at": float((words[60] as Dictionary)["t0"]), "name": "weave"},
		{"at": float((words[120] as Dictionary)["t0"]), "name": "weave"}]
	var a := HeadPlan.make(calls, words, bank, 7)
	var b := HeadPlan.make(calls, words, bank, 7)
	var c := HeadPlan.make(calls, words, bank, 8)
	var same := true
	var other := false
	for i in 200:
		var t := float(i) * 0.4
		same = same and HeadPlan.pose_at(a, t) == HeadPlan.pose_at(b, t)
		other = other or not (HeadPlan.pose_at(a, t)["mouth"] as Vector3).is_equal_approx(HeadPlan.pose_at(c, t)["mouth"])
	_ok(same and other, "a pure function of its calls, words, bank and number (control: another number performs otherwise)")

	# the same phrase twice: its keys land apart
	var k1 := _first_key_after(a, float(calls[0]["at"]))
	var k2 := _first_key_after(a, float(calls[1]["at"]))
	_ok((k1["mouth"] as Vector3).distance_to(k2["mouth"]) > 0.01 or absf(float(k1["turn"]) - float(k2["turn"])) > 2.0,
		"one phrase performed twice is never the same: %s vs %s" % [str(k1["mouth"]), str(k2["mouth"])])
	_ok(absf(float(_first_key_after(a, float(calls[0]["at"]) - 0.01)["t"]) - float(calls[0]["at"])) < 3.0,
		"a called phrase begins at its word")

	# the turn leads, the lean lags, within one move
	var keys: Array = a["keys"]
	var leads := 0
	var moves := 0
	for i in range(1, keys.size()):
		var ka: Dictionary = keys[i - 1]
		var kb: Dictionary = keys[i]
		if absf(float(kb["turn"]) - float(ka["turn"])) < 4.0 or absf(float(kb["roll"]) - float(ka["roll"])) < 3.0 \
			or float(kb["t"]) - float(ka["t"]) < 0.4:
			continue
		var mid := (float(ka["t"]) + float(kb["t"])) * 0.5
		var p := HeadPlan.pose_at(a, mid)
		var turned := (float(p["turn"]) - float(ka["turn"])) / (float(kb["turn"]) - float(ka["turn"]))
		var leaned := (float(p["roll"]) - float(ka["roll"])) / (float(kb["roll"]) - float(ka["roll"]))
		moves += 1
		if turned > leaned:
			leads += 1
	_ok(moves > 0 and leads >= moves * 0.7, "the turn leads the lean through a move (%d of %d moves)" % [leads, moves])

	# a move landing on a stressed word
	var stressed := _words(80, 0.4, 3.0)
	for i in stressed.size():
		(stressed[i] as Dictionary)["emph"] = 1 if i % 3 == 1 else 0
	var free_weave: Dictionary = (bank[0] as Dictionary).duplicate(true)
	for mv: Variant in free_weave["moves"]:
		(mv as Dictionary)["land"] = "free"
	var on_stress := _landed(HeadPlan.make([{"at": float((stressed[10] as Dictionary)["t0"]), "name": "weave"}], stressed,
		[bank[0]], 3), stressed)
	var on_free := _landed(HeadPlan.make([{"at": float((stressed[10] as Dictionary)["t0"]), "name": "weave"}], stressed,
		[free_weave], 3), stressed)
	_ok(on_stress > 0.2 and on_stress > on_free * 3.0,
		"moves written to land on stressed words land on them (%.0f%% of arrivals; control, free: %.0f%%)"
		% [on_stress * 100.0, on_free * 100.0])

	# with nothing called it still performs; with no bank it rests
	var idle := HeadPlan.make([], words, bank, 5)
	var rest := HeadPlan.make([], words, [], 5)
	var travel := 0.0
	var still := 0.0
	var last: Vector3 = HeadPlan.pose_at(idle, 40.0)["mouth"]
	var last_r: Vector3 = HeadPlan.pose_at(rest, 40.0)["mouth"]
	for i in range(1, 200):
		var t := 40.0 + float(i) * 0.1
		var p: Vector3 = HeadPlan.pose_at(idle, t)["mouth"]
		var q: Vector3 = HeadPlan.pose_at(rest, t)["mouth"]
		travel += p.distance_to(last)
		still += q.distance_to(last_r)
		last = p
		last_r = q
	_ok(travel > 0.3 and still < travel * 0.1,
		"with nothing called it performs from the bank (%.2f m in 20 s; control with no bank %.3f m)" % [travel, still])

	# the opening and the close keep near home
	var first := float((words[0] as Dictionary)["t0"])
	var lastw := float((words[words.size() - 1] as Dictionary)["t1"])
	var open_pan := 0.0
	var mid_pan := 0.0
	var close_pan := 0.0
	for i in 60:
		open_pan = maxf(open_pan, absf(HeadPlan.lane_at(idle, first + float(i) * 0.15).x))
		mid_pan = maxf(mid_pan, absf(HeadPlan.lane_at(idle, (first + lastw) * 0.5 + float(i) * 0.3).x))
		close_pan = maxf(close_pan, absf(HeadPlan.lane_at(idle, lastw - 8.0 + float(i) * 0.12).x))
	_ok(open_pan < 0.35 and close_pan < 0.45 and mid_pan > 0.6,
		"the opening and the close keep near home (pan up to %.2f, %.2f; between, %.2f)" % [open_pan, close_pan, mid_pan])

	# muffled turned away, clear facing; never inside the windscreen
	var away := HeadPlan.make([{"at": 1.0, "name": "turn away"}], [], [bank[2]], 2)
	var most := 0.0
	var nearest := 9.0
	for i in 120:
		var t := 1.0 + float(i) * 0.05
		most = maxf(most, HeadPlan.lane_at(away, t).z)
	for i in 2000:
		nearest = minf(nearest, (HeadPlan.pose_at(idle, float(i) * 0.05)["mouth"] as Vector3).length())
	_ok(most > 0.4 and HeadPlan.lane_at(rest, 50.0).z < 0.1, "turned away the voice muffles (%.2f; control facing %.2f)"
		% [most, HeadPlan.lane_at(rest, 50.0).z])
	_ok(nearest >= HeadPlan.NEAREST - 0.0005, "the mouth never enters the windscreen (nearest %.3f m)" % nearest)

	# as gently as the head camera says: Reach 0 never leaves home's side, Turns 0 never turns far, Pace 0.5 moves half as often
	var at_home := HeadPlan.make(calls, words, bank, 7, {}, -1.0, {"reach": 0.0, "turns": 0.0})
	var slow := HeadPlan.make(calls, words, bank, 7, {}, -1.0, {"pace": 0.5})
	var widest := 0.0
	var widest_still := 0.0
	var turn_most := 0.0
	var turn_still := 0.0
	for i in 400:
		var t := float(i) * 0.2
		var pa := HeadPlan.pose_at(a, t)
		var ps := HeadPlan.pose_at(at_home, t)
		widest = maxf(widest, absf((pa["mouth"] as Vector3).x))
		widest_still = maxf(widest_still, absf((ps["mouth"] as Vector3).x))
		turn_most = maxf(turn_most, absf(float(pa["turn"])))
		turn_still = maxf(turn_still, absf(float(ps["turn"])))
	_ok(widest > 0.1 and widest_still < 0.05 and turn_most > 10.0 and turn_still < 3.0,
		"Reach 0 and Turns 0 keep the head at home, facing the microphone (%.3f m aside, %.1f deg turned; control: %.3f m, %.1f deg)" % [widest_still, turn_still, widest, turn_most])
	var moves_a := (a["keys"] as Array).filter(func(k: Dictionary) -> bool: return float(k["t"]) < 60.0).size()
	var moves_slow := (slow["keys"] as Array).filter(func(k: Dictionary) -> bool: return float(k["t"]) < 60.0).size()
	_ok(moves_slow < moves_a * 0.75 and HeadPlan.make(calls, words, bank, 7, {}, -1.0, {})["keys"] == a["keys"],
		"Pace 0.5 moves less often (%d keys in a minute, the show's own %d); its own feel performs as before (the control)"
			% [moves_slow, moves_a])
	# made as the words arrive, it performs what the plan of all of them does, up to where they have reached (control: the close
	# calmed at the last word known, as if the reading ended there)
	var some: Array = words.slice(0, 120)
	var live := HeadPlan.make(calls, some, bank, 7, {}, -1.0, {}, false)
	var ended := HeadPlan.make(calls, some, bank, 7, {}, -1.0, {}, true)
	var reach_t := float((some[some.size() - 1] as Dictionary)["t1"]) - 4.0
	var agree := true
	var differ := false
	var t2 := 0.0
	while t2 < reach_t:
		agree = agree and (HeadPlan.pose_at(live, t2)["mouth"] as Vector3).is_equal_approx(HeadPlan.pose_at(a, t2)["mouth"])
		differ = differ or not (HeadPlan.pose_at(ended, t2)["mouth"] as Vector3).is_equal_approx(HeadPlan.pose_at(a, t2)["mouth"])
		t2 += 0.25
	_ok(agree and differ,
		"made as the words arrive, it performs what the plan of all of them does (control: calmed as if it ended there)")
	# the head rests at the chair: the microphone moved 20 cm to the right, the rest is 20 cm to its left
	var moved_feel := HeadPlan.feel_of([], {"x": 20.0})
	var resting := HeadPlan.make([], words, [], 7, {}, -1.0, moved_feel)
	var rest_mouth: Vector3 = HeadPlan.pose_at(resting, 5.0)["mouth"]
	_ok(is_equal_approx(snappedf((moved_feel["home"] as Vector3).x, 0.001), -0.2) and rest_mouth.x < -0.15
		and HeadPlan.lane_at(resting, 5.0).x < -0.2
		and not HeadPlan.feel_of([], {}).has("home"),
			"the head rests at the chair: the microphone moved right, the voice rests at its left (%.3f m)" % rest_mouth.x)
	# Sway 0: the head at rest is still - no drift, breath or waver (control: the show's own wanders)
	var calm_plan := HeadPlan.make([], words, [], 7, {}, -1.0, {"sway": 0.0})
	var own_plan := HeadPlan.make([], words, [], 7, {}, -1.0, {})
	var still_most := 0.0
	var own_most := 0.0
	for i in 40:
		still_most = maxf(still_most,
			(HeadPlan.pose_at(calm_plan, 2.0 + i * 0.1)["eyes"] as Vector3).distance_to(HeadPlan.pose_at(calm_plan, 2.0)["eyes"]))
		own_most = maxf(own_most,
			(HeadPlan.pose_at(own_plan, 2.0 + i * 0.1)["eyes"] as Vector3).distance_to(HeadPlan.pose_at(own_plan, 2.0)["eyes"]))
	_ok(still_most < 0.0005 and own_most > 0.001, "Sway 0 holds the head at rest still (%.4f m; control: its own wanders %.4f m)"
		% [still_most, own_most])
	var feel := HeadPlan.feel_of([{"sort": "creator", "reach": 0.4, "pace": 0.6}])
	_ok(is_equal_approx(float(feel["reach"]), 0.4) and is_equal_approx(float(feel["turns"]), 1.0)
		and is_equal_approx(float(feel["pace"]), 0.6)
		and is_equal_approx(float(feel["sway"]), 1.0)
		and HeadPlan.feel_of([]) == HeadPlan.FEEL,
			"the feel is the Camera card's head camera, the rest at 1 (none set: the show's own)")
	# the head's place splits the ears far more than a lean (control: a lean's 70/30)
	var g_place := VoiceFX.lean_gains(1.0, VoiceFX.PLACE_SHARE)
	var g_lean := VoiceFX.lean_gains(1.0)
	_ok(20.0 * log(g_place.y / g_place.x) / log(10.0) > 18.0 and 20.0 * log(g_lean.y / g_lean.x) / log(10.0) < 8.0,
		"a mouth at one ear is heard there far more than a lean is (%.1f dB apart; a lean %.1f dB)"
			% [20.0 * log(g_place.y / g_place.x) / log(10.0), 20.0 * log(g_lean.y / g_lean.x) / log(10.0)])

	# measured
	var weave := HeadPlan.measure(bank[0])
	var calm := HeadPlan.measure(bank[4])
	_ok(float(weave["crossings"]) >= 2.0 and float(calm["crossings"]) < 0.5 and float(weave["differ"]) > 0.003,
		"measured: a weave crosses the ears (%.1f), a calm phrase does not (%.1f), and two performances differ (%.3f m)"
			% [weave["crossings"], calm["crossings"], weave["differ"]])

	# round the microphone: from its left to its right the head goes round the chair's side facing it, never over the capsule,
	# its face turning no faster than a head turns (control: a straight line between the same two places passes over it and
	# turns the face about at once)
	var cross := HeadPlan.sanitize_phrase({"name": "cross", "moves": [
		{"side": -90, "distance": 0.4, "rise": 0.05, "take": 1, "hold": 0.1},
		{"side": 90, "distance": 0.4, "rise": 0.05, "take": 1, "hold": 0.1}]})
	var long_words := _words(400, 0.42, 3.0)
	var steady := {"turns": 0.0, "sway": 0.0}
	var round_plan := HeadPlan.make([{"at": float((long_words[200] as Dictionary)["t0"]), "name": "cross"}], long_words, [cross],
		11, {}, -1.0, steady)
	# (a move from a key at the left to the next, at the right)
	var lk := {}
	var rk := {}
	var rkeys: Array = round_plan["keys"]
	for i in range(1, rkeys.size()):
		if float((rkeys[i - 1] as Dictionary)["t"]) > float((long_words[200] as Dictionary)["t0"]) \
			and ((rkeys[i - 1] as Dictionary)["mouth"] as Vector3).x < -0.3 and ((rkeys[i] as Dictionary)["mouth"] as Vector3).x \
				> 0.3:
			lk = rkeys[i - 1]
			rk = rkeys[i]
			break
	var least_out := 9.0
	var least_z := 9.0
	var fastest := 0.0
	var fastest_line := 0.0
	if not rk.is_empty():
		var ta := float(lk["t"])
		var tb := float(rk["t"])
		var was: Vector3 = HeadPlan.pose_at(round_plan, ta)["facing"]
		var was_line := -(lk["mouth"] as Vector3).normalized()
		var steps := 60
		for i in range(1, steps + 1):
			var tt := lerpf(ta, tb, float(i) / float(steps))
			var p: Dictionary = HeadPlan.pose_at(round_plan, tt)
			var m: Vector3 = p["mouth"]
			least_out = minf(least_out, Vector2(m.x, m.z).length())
			if i > steps / 4 and i < steps * 3 / 4:
				least_z = minf(least_z, m.z)
			fastest = maxf(fastest, rad_to_deg((p["facing"] as Vector3).angle_to(was)) / ((tb - ta) / float(steps)))
			was = p["facing"]
			var on_line := (lk["mouth"] as Vector3).lerp(rk["mouth"], Hands.smooth(float(i) / float(steps)))
			var face_line := -on_line.normalized()
			fastest_line = maxf(fastest_line, rad_to_deg(face_line.angle_to(was_line)) / ((tb - ta) / float(steps)))
			was_line = face_line
	var line_mid := (lk["mouth"] as Vector3).lerp(rk["mouth"], 0.5) if not rk.is_empty() else Vector3.ZERO
	_ok(not rk.is_empty() and least_out > 0.25 and least_z > 0.1 and fastest < HeadPlan.TURN_SPEED * 2.2
		and Vector2(line_mid.x, line_mid.z).length() < 0.12 and fastest_line > fastest * 2.0,
		"from the left to the right the head goes round the chair's side (out %.2f m, z %.2f m at least), its face turning %.0f deg/s at most (control: a straight line passes %.2f m from the upright, turning %.0f deg/s)"
			% [least_out, least_z, fastest, Vector2(line_mid.x, line_mid.z).length(), fastest_line])
	_ok(HeadPlan.bounded(Vector3(0.0, 0.2, 0.0)).distance_to(Vector3.ZERO) >= HeadPlan.NEAREST
		and Vector2(HeadPlan.bounded(Vector3(0.0, 0.2, 0.0)).x, HeadPlan.bounded(Vector3(0.0, 0.2, 0.0)).z).length()
			>= HeadPlan.AROUND_LEAST - 1e-4,
		"a head is never right over the capsule: %s" % str(HeadPlan.bounded(Vector3(0.0, 0.2, 0.0))))

	# within reach while the hands work the microphone: sat far back otherwise, held near through the span and eased into it
	# (control: with no span it sits far back there too)
	var far := HeadPlan.sanitize_phrase({"name": "far back", "moves": [
		{"side": [-20, 20], "distance": 0.8, "rise": 0.05, "take": 1, "hold": 0.6}], "length": 6})
	var span := [70.0, 110.0, 0.6]
	var held := HeadPlan.make([], long_words, [far], 4, {}, -1.0, {"near": [span]})
	var free := HeadPlan.make([], long_words, [far], 4)
	var most_in := 0.0
	var most_free := 0.0
	var step_most := 0.0
	var last_d := (HeadPlan.pose_at(held, 60.0)["mouth"] as Vector3).length()
	var tt := 60.0
	while tt < 120.0:
		var d := (HeadPlan.pose_at(held, tt)["mouth"] as Vector3).length()
		if tt >= float(span[0]) and tt <= float(span[1]):
			most_in = maxf(most_in, d)
			most_free = maxf(most_free, (HeadPlan.pose_at(free, tt)["mouth"] as Vector3).length())
		step_most = maxf(step_most, absf(d - last_d))
		last_d = d
		tt += 0.05
	_ok(most_in <= float(span[2]) + 0.02 and most_free > 0.7 and step_most < 0.02,
		"while the hands work the microphone the head stays within reach (%.2f m at most; control %.2f m), eased (%.3f m a step at most)"
			% [most_in, most_free, step_most])

	# a head resting at home within the reach stays there as the reach eases in, and is drawn in smoothly as it closes past home
	var home_at := HeadPlan.HOME
	var rest_d := home_at.length()
	var moved_d := 0.0
	var moved_old := 0.0
	var jump_d := 0.0
	var was_at := home_at
	var most_d := 1.0
	while most_d > 0.3:
		var now := HeadPlan.within(home_at, most_d, rest_d)
		if most_d >= rest_d + 0.02:
			moved_d = maxf(moved_d, now.distance_to(home_at))
			moved_old = maxf(moved_old, HeadPlan.within(home_at, most_d).distance_to(home_at))
		jump_d = maxf(jump_d, now.distance_to(was_at))
		was_at = now
		most_d -= 0.001
	_ok(moved_d < 0.001 and moved_old > 0.01 and jump_d < 0.003 and was_at.length() <= 0.3 + 0.001,
		"a head at home is left there by a reach just past it (moved %.4f m; control: the edge begun inside home, %.4f m), drawn in without a jump (%.4f m a step at most) to %.3f m"
			% [moved_d, moved_old, jump_d, was_at.length()])

	# a reading started part way: not an opening
	var tail := _words(60, 0.42, 0.0)
	var part_way := HeadPlan.make([], tail, bank, 5, {}, -1.0, {}, true, 60.0)
	var from_top := HeadPlan.make([], tail, bank, 5)
	var pw_pan := 0.0
	var top_pan := 0.0
	for i in 80:
		pw_pan = maxf(pw_pan, absf(HeadPlan.lane_at(part_way, float(i) * 0.25).x))
		top_pan = maxf(top_pan, absf(HeadPlan.lane_at(from_top, float(i) * 0.25).x))
	_ok(pw_pan > 0.5 and top_pan < 0.35,
		"a reading started part way goes out to the sides at once (pan up to %.2f; control from the top, %.2f)"
			% [pw_pan, top_pan])

	# never behind; kept in front while a thing is shown
	var behind := {"piece": Vector3(0.0, 0.0, 1.6)}
	var weave_at := float((words[60] as Dictionary)["t0"])
	var show_span := [weave_at, weave_at + 15.0, "piece"]
	var shown := HeadPlan.make(calls, words, bank, 7, behind, -1.0, {"shows": [show_span]})
	var unshown := HeadPlan.make(calls, words, bank, 7, behind, -1.0, {})
	var most_aside := 0.0
	var way_aside := 0.0
	var side_most := 0.0
	var side_free := 0.0
	var out_least := INF
	var out_free := INF
	for i in 60:
		var ts := weave_at + float(i) * 0.25
		var p := HeadPlan.posed(shown, ts)
		var q := HeadPlan.posed(unshown, ts)
		most_aside = maxf(most_aside, absf(rad_to_deg(atan2(p.look.x, -p.look.z))))
		var to := (behind["piece"] as Vector3) - p.eyes
		way_aside = maxf(way_aside, absf(rad_to_deg(atan2(to.x, -to.z))))
		if ts > weave_at + 0.2:
			side_most = maxf(side_most, absf(rad_to_deg(atan2(p.mouth.x, p.mouth.z))))
			out_least = minf(out_least, Vector2(p.mouth.x, p.mouth.z).length())
		side_free = maxf(side_free, absf(rad_to_deg(atan2(q.mouth.x, q.mouth.z))))
		out_free = minf(out_free, Vector2(q.mouth.x, q.mouth.z).length())
	_ok(most_aside <= HeadPlan.LOOK_ROUND + 0.5 and way_aside > 150.0,
		"a thing shown behind turns the eyes no further than %.0f degrees (%.1f; control: the way to it, %.0f)"
			% [HeadPlan.LOOK_ROUND, most_aside, way_aside])
	_ok(side_most <= HeadPlan.SHOW_SIDE + 1.0 and out_least >= HeadPlan.SHOW_BACK - 0.01 and side_free > 45.0
		and out_free < 0.3,
			"while it is shown the head keeps to the chair's side and sat back (%.0f deg, %.2f m out; control: %.0f deg, %.2f m)"
			% [side_most, out_least, side_free, out_free])

	# two things shown one after the other hold the eyes all the while: never left and come back to (control: shown with a gap
	# between, they leave and come back)
	var ahead_piece := {"piece": Vector3(-0.4, 0.2, -1.2)}
	var again := HeadPlan.make(calls, words, bank, 7, ahead_piece, -1.0,
		{"shows": [[40.0, 46.0, "piece"], [46.0, 52.0, "piece"]]})
	var apart := HeadPlan.make(calls, words, bank, 7, ahead_piece, -1.0,
		{"shows": [[40.0, 44.0, "piece"], [48.0, 52.0, "piece"]]})
	var whole := HeadPlan.make(calls, words, bank, 7, ahead_piece, -1.0, {"shows": [[40.0, 52.0, "piece"]]})
	var off_most := 0.0
	var off_apart := 0.0
	var off_whole := 0.0
	for i in 120:
		var ts := 42.0 + float(i) / 20.0
		var p := HeadPlan.posed(again, ts)
		var q := HeadPlan.posed(apart, ts)
		var w := HeadPlan.posed(whole, ts)
		off_most = maxf(off_most, rad_to_deg(p.look.angle_to((ahead_piece["piece"] as Vector3) - p.eyes)))
		off_apart = maxf(off_apart, rad_to_deg(q.look.angle_to((ahead_piece["piece"] as Vector3) - q.eyes)))
		off_whole = maxf(off_whole, rad_to_deg(w.look.angle_to((ahead_piece["piece"] as Vector3) - w.eyes)))
	_ok(off_most < off_whole + 2.0 and off_apart > off_whole + 15.0,
		"two things shown one after the other hold the eyes as one shown all the while does (%.1f deg off at most, %.1f; control with a gap, %.0f)"
			% [off_most, off_whole, off_apart])

	# a look the script marks
	var from_pt := Vector3(-1.0, 0.6, -1.6)
	var to_pt := Vector3(1.0, 0.6, -1.6)
	var looked := HeadPlan.make([], words, bank, 7, {}, -1.0, {"looks": [[20.0, 30.0, from_pt, to_pt]]})
	var unlooked := HeadPlan.make([], words, bank, 7, {}, -1.0, {})
	# (the eyes reach the first point once the turn is made, as long as it takes at LOOK_SPEED)
	var before := HeadPlan.posed(unlooked, 20.0)
	var ease := clampf(rad_to_deg(Vector3.FORWARD.angle_to((from_pt - before.eyes).normalized())) / HeadPlan.LOOK_SPEED,
		HeadPlan.LOOK_EASE, HeadPlan.LOOK_EASE_MOST)
	var at_first := HeadPlan.posed(looked, 20.0 + ease + 0.05)
	var at_last := HeadPlan.posed(looked, 30.0)
	var no_look := HeadPlan.posed(unlooked, 30.0)
	var on_first := at_first.look.dot((from_pt - at_first.eyes).normalized())
	var on_last := at_last.look.dot((to_pt - at_last.eyes).normalized())
	var off := no_look.look.dot((to_pt - no_look.eyes).normalized())
	_ok(on_first > 0.99 and on_last > 0.99 and off < 0.95,
		"a marked look goes to its first point and over to its second (%.3f, %.3f; control with none, %.3f)"
			% [on_first, on_last, off])
	# a calm head: a look at something high up and far round turns no further than the neck goes in comfort, and never quickly;
	# a sweep wider than its time allows goes part of the way (the control: the sweep above, within its time, reaches its end)
	var high := Vector3(-2.5, 3.0, 0.2)
	var wide := HeadPlan.make([], words, bank, 7, {}, -1.0, {"looks": [[20.0, 30.0, high, Vector3(2.5, 0.6, -0.4)]]})
	var up_most := -90.0
	var look_fastest := 0.0
	var look_was: Vector3 = HeadPlan.posed(wide, 19.0).look
	# (held on it, from when the eyes are on it to its end: the head's own turns left aside)
	var held_from := 20.0 + HeadPlan.LOOK_EASE_MOST
	for li in range(1, 420):
		var look_t := 19.0 + float(li) / 30.0
		var look_now: Vector3 = HeadPlan.posed(wide, look_t).look
		up_most = maxf(up_most, rad_to_deg(asin(clampf(look_now.y, -1.0, 1.0))))
		if look_t > held_from and look_t <= 30.0:
			look_fastest = maxf(look_fastest, rad_to_deg(look_was.angle_to(look_now)) * 30.0)
		look_was = look_now
	var swept_to: Vector3 = HeadPlan.posed(wide, 30.0).look
	var reached := swept_to.dot((Vector3(2.5, 0.6, -0.4) - HeadPlan.posed(wide, 30.0).eyes).normalized())
	_ok(up_most <= HeadPlan.LOOK_UP + 0.5 and look_fastest <= HeadPlan.SWEEP_SPEED * 2.0 and reached < 0.95,
		"a calm head looks up %.0f deg at most (no more than %.0f), held on a thing turns %.0f deg/s at most (no more than %.0f), and a sweep too wide for its time goes part of the way (%.3f)"
			% [up_most, HeadPlan.LOOK_UP, look_fastest, HeadPlan.SWEEP_SPEED * 2.0, reached])

	# kept for its show
	Library.root = ROOT
	var err := HeadBank.write("A Test Show!", bank.slice(0, 2), "first")
	var err2 := HeadBank.write("A Test Show!", bank, "second")
	var back := HeadBank.read("a-test-show")
	var file: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HeadBank.path_of("a-test-show")))
	_ok(err.is_empty() and err2.is_empty() and back.size() == 5 and (file["versions"] as Array).size() == 1
		and ((file["versions"] as Array)[0]["phrases"] as Array).size() == 2,
			"a bank is kept for its show, the one before a version back")
	_ok(HeadBank.key_of({"table": {"show": "asmr-for-influencers"}}, "/x/Other Note.md") == "asmr-for-influencers"
		and HeadBank.key_of({}, "/x/Other Note.md") == "other-note", "a show is named by its Table block, else its file")
	Files.remove(HeadBank.path_of("a-test-show"))
	Library.root = Library.ROOT

	print("%d checks, %d failed" % [_checks, _fails])
	quit(1 if _fails > 0 else 0)


## [param n] words, one every [param step] seconds from [param from], a sentence every eight.
func _words(n: int, step: float, from: float) -> Array:
	var out: Array = []
	for i in n:
		out.append({"text": "word.", "t0": from + float(i) * step, "t1": from + float(i) * step + step * 0.8, "emph": 1 if i % 5
			== 2 else 0, "sentence": i / 8})
	return out


## The share of [param plan]'s arrivals (keys reached by a move) that fall on a stressed word of [param words].
func _landed(plan: Dictionary, words: Array) -> float:
	var reaches := 0
	var landed := 0
	for k: Variant in plan["keys"]:
		var kt := float((k as Dictionary)["t"])
		if float((k as Dictionary)["swing"]) == 0.0 or kt < float((words[10] as Dictionary)["t0"]):
			continue
		reaches += 1
		for w: Variant in words:
			if int((w as Dictionary)["emph"]) > 0 and absf(float((w as Dictionary)["t0"]) - kt) < 0.02:
				landed += 1
				break
	return float(landed) / maxf(float(reaches), 1.0)


## The first key of [param plan] after [param t].
func _first_key_after(plan: Dictionary, t: float) -> Dictionary:
	for k: Variant in plan["keys"]:
		if float((k as Dictionary)["t"]) > t:
			return k
	return {}


func _ok(cond: bool, what: String) -> void:
	_checks += 1
	if not cond:
		_fails += 1
	print(("ok    " if cond else "FAIL  ") + what)
