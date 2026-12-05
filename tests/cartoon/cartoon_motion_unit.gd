extends "res://tests/unit_case.gd"

## Test for a voiced cartoon's keys ([CartoonMotion]), made for Ann, Bo and Cy from made words: the narrator from 0.5 s, Ann's
## line from 3 s (a long word in it), Bo's answer after a pause, then quiet to the end. Each check reads the keys as the stage
## does ([CartoonKeys]).
##
## - EVERY CHANNEL READS: no errors from [CartoonKeys]; the same seed makes the same keys (CONTROL: another seed stands them
##   a little differently).
## - BLOCKING: left to right as listed, the middle one a step back - higher, smaller, behind.
## - NO BODY TURNS, NO BOB: every drawing faces us the whole scene, each facing as they stood, and no channel moves anyone up
##   and down.
## - ATTENTION: while Bo talks Ann and Cy incline their heads toward him on the screen, Ann leaning his way (CONTROL: just as
##   his line begins, Ann has not yet); long after the talk, all are upright again.
## - HANDS: over thirty seeds Ann talks with her hands on some takes of her line and not all, with the hand toward those she
##   talks to (her right as drawn) or both, lowered as it ends; with that hand holding something she uses the other (CONTROL:
##   the right one without it). Her hands are still while the narrator talks to the room before her.
## - BY HER SKIN: where her skin tears outward (`reach` 0.25 out, 0.75 in front of the chest) every gesture of hers is the hand
##   in front of the chest, its spring never past 0.75; where neither goes far she keeps her hands down (CONTROL: with no body
##   known, some takes gesture).
## - BUSINESS: over thirty seeds someone does a thing of their own, never two at once, never during their own line, and never
##   the one about to be talked to.
## - LIPS: Ann's mouth at a moment is her voice's a [constant CartoonMotion.LEAD] later (CONTROL: not always its voice's at
##   that moment), shut while the narrator talks.
## - ACCENTS: Ann's head tilts as her line begins, and no two tilts of hers come closer than a nod's spacing.
## - THE CAMERA: on the group while the narrator talks, close on Ann well into her line, there by a cut (two keys at one time).
##   A face that ends low on its body is held down to its chin, the close wider (CONTROL: not knowing it, the close is the
##   least). A close puts Ann a third of the way in from her left, the frame open toward those she talks to (CONTROL: not in
##   the middle).
## - BLINKS: everyone blinks in the first ten seconds, never two blinks overlapping.
##
## Run: a unit of tests/cartoon/cartoon_units_check.gd (`-- --only=cartoon_motion_unit`)

const CAST := ["ann", "bo", "cy"]

var _fails: Array = []
var _words: Array = []
var _phones: Array = []


func _init() -> void:
	_say("", 0.5, 8)
	_say("Ann", 3.0, 6, true)
	_say("Bo", 7.2, 7)
	var cast := PackedStringArray(CAST)
	var ch := CartoonMotion.made(cast, _words, _phones, "the tavern", 7)
	var k := CartoonKeys.from(ch)
	_check(k.errors.is_empty(), "every channel reads: %s" % [k.errors])
	_check(str(CartoonMotion.made(cast, _words, _phones, "the tavern", 7)) == str(ch), "the same seed makes the same keys")
	_check(str(CartoonMotion.made(cast, _words, _phones, "the tavern", 8)["ann.x"]) != str(ch["ann.x"]),
		"CONTROL: another seed stands them a little differently")
	_check(String(k.at(1.0)["set"]) == "the tavern", "the set is up")

	# BLOCKING
	var p := k.at(0.0)["cast"] as Dictionary
	var ann: Dictionary = p["ann"]
	var bo: Dictionary = p["bo"]
	var cy: Dictionary = p["cy"]
	_check(float(ann["x"]) < float(bo["x"]) and float(bo["x"]) < float(cy["x"]), "left to right as listed")
	_check(float(bo["depth"]) > float(ann["depth"]) and float(bo["ground"]) < float(ann["ground"])
		and float(bo["height"]) < float(ann["height"]), "the middle one a step back: higher, smaller, behind")

	# NO BODY TURNS, NO BOB
	var turns := true
	for f in range(0, int((_end() + CartoonMotion.TAIL) * 4.0)):
		var at := k.at(float(f) / 4.0)["cast"] as Dictionary
		for n: String in CAST:
			turns = turns and String(at[n]["drawing"]) == "front" and String(at[n]["facing"]) == String(p[n]["facing"]) \
				and is_zero_approx(float(at[n]["bob"]))
	_check(turns, "nobody's body turns or bobs: every drawing faces us, each facing as they stood")
	_check(not ch.keys().any(func(c: String) -> bool: return c.contains(".bob")), "no channel moves anyone up and down")

	# ATTENTION
	var bo_t0 := 7.2
	var attend := CartoonKeys.from({"ann.bone.head": ch["ann.bone.head+attend"], "cy.bone.head": ch["cy.bone.head+attend"],
		"ann.lean": ch["ann.lean+attend"]})
	var hearing := attend.at(bo_t0 + 1.5)["cast"] as Dictionary
	var ann_tilt := float(hearing["ann"]["bones"]["head"]) * (1.0 if String(p["ann"]["facing"]) == "right" else -1.0)
	var cy_tilt := float(hearing["cy"]["bones"]["head"]) * (1.0 if String(p["cy"]["facing"]) == "right" else -1.0)
	_check(ann_tilt > CartoonMotion.ATTEND_TILT * 0.9 and cy_tilt < -CartoonMotion.ATTEND_TILT * 0.9
		and float(hearing["ann"]["lean"]) > 0.0,
		"while Bo talks Ann and Cy incline their heads toward him (%.1f, %.1f on the screen), Ann leaning his way" % [ann_tilt,
			cy_tilt])
	_check(absf(float((attend.at(bo_t0 + 0.05)["cast"] as Dictionary)["ann"]["bones"]["head"])) < 0.5,
		"CONTROL: just as his line begins, Ann has not yet")
	var after := attend.at(_end() + CartoonMotion.TAIL - 0.1)["cast"] as Dictionary
	_check(absf(float(after["ann"]["bones"]["head"])) < 0.1 and absf(float(after["cy"]["bones"]["head"])) < 0.1,
		"long after the talk, all are upright again")

	# HANDS
	var ann_end := 0.0
	for w: Dictionary in _words:
		if String(w["speaker"]) == "Ann":
			ann_end = float(w["t1"])
	var gestured := 0
	var right_way := true
	var lowered := true
	var still := true
	var other_hand := true
	var held_ok := 0
	var busy_seen := 0
	var skin_moved := 0
	var in_front := true
	var skin_most := 0.0
	var stiff_moved := 0
	var never_two := true
	var not_own := true
	var not_asked := true
	for sd in range(1, 31):
		var made := CartoonMotion.made(cast, _words, _phones, "the tavern", sd)
		var ks := CartoonKeys.from(made)
		var peak := 0.0
		var shown := ""
		for f in range(int(2.4 * 12.0), int((ann_end + 0.2) * 12.0)):
			var a: Dictionary = (ks.at(float(f) / 12.0)["cast"] as Dictionary)["ann"]
			if float(a["pose_mix"]) > peak:
				peak = float(a["pose_mix"])
				shown = String(a["pose"])
			if float(f) / 12.0 < 2.9 and float(a["pose_mix"]) > 0.0:
				still = false
		if peak > 0.8:
			gestured += 1
			right_way = right_way and shown in ["explain_right", "explain"]
		var down: Dictionary = (ks.at(ann_end + 0.15 + CartoonMotion.LOWER + 0.1)["cast"] as Dictionary)["ann"]
		lowered = lowered and float(down["pose_mix"]) < 0.02
		var torn := {"explain_right": 0.25, "explain": 0.25, "explain_in_right": 0.75}
		var skin := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", sd, {"ann": {"reach": torn}}))
		torn["explain_in_right"] = 0.5
		var stiff := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", sd, {"ann": {"reach": torn}}))
		for f in range(int(2.9 * 12.0), int((ann_end + 0.8) * 12.0)):
			var a: Dictionary = (skin.at(float(f) / 12.0)["cast"] as Dictionary)["ann"]
			if float(a["pose_mix"]) > 0.0:
				skin_moved += 1
				in_front = in_front and String(a["pose"]) == "explain_in_right"
				skin_most = maxf(skin_most, float(a["pose_mix"]))
			stiff_moved += 1 if float(((stiff.at(float(f) / 12.0)["cast"] as Dictionary)["ann"])["pose_mix"]) > 0.0 else 0
		var held := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", sd, {"ann": {"holds": "right"}}))
		for f in range(int(2.9 * 12.0), int((ann_end + 0.2) * 12.0)):
			var a: Dictionary = (held.at(float(f) / 12.0)["cast"] as Dictionary)["ann"]
			if float(a["pose_mix"]) > 0.5:
				other_hand = other_hand and String(a["pose"]) == "explain_left"
				held_ok += 1
		# what each does of their own: a habit, or a glance
		var glance := {}
		for n: String in CAST:
			if made.has(n + ".bone.head+glance"):
				glance[n] = CartoonKeys.from({n + ".bone.head": made[n + ".bone.head+glance"]})
		for f in range(0, int((_end() + 1.0) * 6.0)):
			var t := float(f) / 6.0
			var at := ks.at(t)["cast"] as Dictionary
			var doing := PackedStringArray()
			for n: String in CAST:
				var habit := String(at[n]["pose"]) in CartoonMotion.HABITS and float(at[n]["pose_mix"]) > 0.05
				var away := false
				if glance.has(n):
					var g := (glance[n] as CartoonKeys).at(t)["cast"] as Dictionary
					away = absf(float(g[n]["bones"]["head"])) > 0.1
				if habit or away:
					doing.append(n)
			busy_seen += 1 if not doing.is_empty() else 0
			never_two = never_two and doing.size() <= 1
			not_own = not_own and not (doing.has("ann") and t > 3.0 and t < ann_end) and not (doing.has("bo") and t > bo_t0
				and t < _end())
			not_asked = not_asked and not (doing.has("ann") and t > 0.5 and t < 2.9)
	_check(gestured > 3 and gestured < 30, "Ann talks with her hands on some takes of her line, not all (%d of 30)" % gestured)
	_check(right_way, "with the hand toward those she talks to (her right as drawn), or both")
	_check(lowered, "and lowers it as her line ends")
	_check(held_ok > 0 and other_hand, "with that hand holding something she uses the other (CONTROL above: her right without)")
	_check(still, "her hands are still while the narrator talks before her")
	_check(skin_moved > 0 and in_front, "where her skin tears outward, every gesture is the hand in front of the chest")
	_check(skin_most <= 0.75 + 1e-3, "its spring never past how far her skin goes (%.3f)" % skin_most)
	_check(stiff_moved == 0, "where neither goes far she keeps her hands down (CONTROL above: with no body, %d takes)" % gestured)
	_check(busy_seen > 0, "someone does a thing of their own now and then (%d moments)" % busy_seen)
	_check(never_two, "never two at once")
	_check(not_own, "never during their own line")
	_check(not_asked, "never the one about to be talked to")

	# LIPS
	var speech := Speech.new()
	speech.take(_words, _phones)
	var led := 0
	var same_now := 0
	var tried := 0
	var shut_in_narration := true
	for f in range(0, int(11.0 * CartoonKeys.DRAWN)):
		var t := float(f) / CartoonKeys.DRAWN
		var drawn := float((k.at(t)["cast"] as Dictionary)["ann"]["mouth"])
		if t > 0.6 and t < 2.4 and drawn > 0.0:
			shut_in_narration = false
		if t < 2.9 or t > 6.0:
			continue
		tried += 1
		if absf(drawn - speech.mouth("ann", t + CartoonMotion.LEAD + 0.01)) < 0.03:
			led += 1
		if absf(drawn - speech.mouth("ann", t + 0.01)) < 0.03:
			same_now += 1
	_check(led == tried, "Ann's mouth is her voice's a lead later (%d of %d drawings)" % [led, tried])
	_check(same_now < tried, "CONTROL: not always her voice's at that moment (%d of %d)" % [same_now, tried])
	_check(shut_in_narration, "her mouth is shut while the narrator talks")

	# ACCENTS
	var tilt := float((k.at(3.0 + 0.15)["cast"] as Dictionary)["ann"]["bones"]["head"])
	_check(absf(tilt) > CartoonMotion.ACCENT * 0.6, "her head tilts as her line begins (%.1f)" % tilt)
	var peaks: Array = (ch["ann.bone.head+accent"] as Array).filter(func(e: Dictionary) -> bool: return float(e["v"]) != 0.0) \
		.map(func(e: Dictionary) -> float: return float(e["t"]))
	var apart := true
	for i in range(1, peaks.size()):
		apart = apart and float(peaks[i]) - float(peaks[i - 1]) >= CartoonMotion.NOD_EVERY * 0.5
	_check(peaks.size() >= 2 and apart, "a nod on her long word, no two tilts close: %s" % [peaks])

	# THE CAMERA
	var home: Dictionary = k.at(1.5)["camera"]
	var close: Dictionary = k.at(5.0)["camera"]
	_check(float(home["zoom"]) > 0.9, "on the group while the narrator talks (zoom %.2f)" % float(home["zoom"]))
	_check(float(close["zoom"]) < 0.6 and absf(float(close["x"]) - float(ann["x"])) < 0.1,
		"close on Ann well into her line (zoom %.2f at %.2f, she stands at %.2f)" % [float(close["zoom"]), float(close["x"]),
			float(ann["x"])])
	var low := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", 7, {"ann": {"chin": 0.6}}))
	var held: Dictionary = low.at(5.0)["camera"]
	var chin := float(ann["ground"]) - float(ann["height"]) + 0.6 * float(ann["height"])
	_check(float(held["zoom"]) > float(close["zoom"]) and float(held["y"]) + float(held["zoom"]) * 0.5 >= chin,
		"a face that ends low is held down to its chin (zoom %.2f, the frame to %.2f, the chin at %.2f; CONTROL: %.2f unknown)"
		% [float(held["zoom"]), float(held["y"]) + float(held["zoom"]) * 0.5, chin, float(close["zoom"])])
	var wide_keys := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", 7, {}, 1.5))
	var wide := wide_keys.at(5.0)["camera"] as Dictionary
	var frame := float(wide["zoom"]) * 1.5
	var in_frame := (float(ann["x"]) - (float(wide["x"]) - frame * 0.5)) / frame
	_check(absf(in_frame - CartoonMotion.THIRD) < 0.02 and absf(in_frame - 0.5) > 0.1,
		"a close puts Ann a third in from her left, open toward those she talks to (%.2f across; CONTROL: not 0.5)" % in_frame)
	var times: Array = (ch["camera.zoom"] as Array).map(func(e: Dictionary) -> float: return float(e["t"]))
	var cut := -1.0
	for i in range(1, times.size()):
		if is_equal_approx(float(times[i]), float(times[i - 1])) and float(times[i]) > 2.5 and float(times[i]) < 5.0:
			cut = float(times[i])
	_check(cut > 0.0, "there by a cut, two keys at one time (%.2f)" % cut)

	# BLINKS
	for n: String in CAST:
		var shut: Array = (ch[n + ".eyes"] as Array).filter(func(e: Dictionary) -> bool: return float(e["v"]) >= 1.0)
		var starts: Array = []
		for i in range(0, shut.size(), 2):
			starts.append(float((shut[i] as Dictionary)["t"]))
		var spaced := true
		for i in range(1, starts.size()):
			spaced = spaced and float(starts[i]) - float(starts[i - 1]) >= CartoonMotion.BLINK_APART
		_check(not starts.is_empty() and float(starts[0]) < 10.0 and spaced, "%s blinks, never two overlapping" % n)

	if _fails.is_empty():
		print("cartoon_motion_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("cartoon_motion_unit: FAIL  " + f)
		quit(1)


# [param n] words by [param who] from [param at], each two phones (an open vowel after a closed lip); one of them long.
func _say(who: String, at: float, n: int, one_long := false) -> void:
	var t := at
	for i in n:
		var sounds := ["m", "a"] if i % 2 == 0 else ["s", "o"]
		var t0 := t
		for s in sounds:
			var d := 0.06 if s == "m" else (0.42 if one_long and i == n - 1 else 0.16)
			_phones.append({"p": s, "t0": t, "t1": t + d})
			t += d
		_words.append({"text": "".join(sounds), "t0": t0, "t1": t, "speaker": who})
		t += 0.08


func _end() -> float:
	return float((_words.back() as Dictionary)["t1"])


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
