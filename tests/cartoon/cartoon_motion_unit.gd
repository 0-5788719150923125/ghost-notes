extends "res://tests/unit_case.gd"

## Test for a voiced cartoon's keys ([CartoonMotion]), made for Ann, Bo and Cy from made words: the narrator from 0.5 s, Ann's
## line from 3 s (a long word in it), Bo's answer after a pause, then quiet to the end. Each check reads the keys as the stage
## does ([CartoonKeys]).
##
## - EVERY CHANNEL READS: no errors from [CartoonKeys]; the same seed makes the same keys (CONTROL: another seed stands them
##   a little differently).
## - BLOCKING: left to right as listed, the middle one a step back - higher, smaller, behind.
## - LOOKS: while Bo talks he faces us and Ann and Cy have turned to him, each facing his way (CONTROL: just as his line
##   begins, Ann has not turned yet); long after the talk, everyone faces us again.
## - LIPS: Ann's mouth at a moment is her voice's a [constant CartoonMotion.LEAD] later (CONTROL: not always its voice's at
##   that moment), shut while the narrator talks.
## - ACCENTS: Ann's head tilts as her line begins, and no two tilts of hers come closer than a nod's spacing.
## - THE CAMERA: on the group while the narrator talks, close on Ann well into her line, there by a cut (two keys at one time).
##   A face that ends low on its body is held down to its chin, the close wider (CONTROL: not knowing it, the close is the
##   least).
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

	# LOOKS
	var bo_t0 := 7.2
	var talk := k.at(bo_t0 + 1.5)["cast"] as Dictionary
	_check(String(talk["bo"]["drawing"]) == "front", "while Bo talks he faces us (%s)" % talk["bo"]["drawing"])
	_check(String(talk["ann"]["drawing"]) == "side" and String(talk["ann"]["facing"]) == "right"
		and String(talk["cy"]["drawing"]) == "side" and String(talk["cy"]["facing"]) == "left",
		"Ann and Cy have turned to him, each his way (%s %s, %s %s)" % [talk["ann"]["drawing"], talk["ann"]["facing"],
			talk["cy"]["drawing"], talk["cy"]["facing"]])
	_check(String((k.at(bo_t0 + 0.05)["cast"] as Dictionary)["ann"]["drawing"]) == "front",
		"CONTROL: just as his line begins, Ann (who spoke last) has not turned yet")
	var late := k.at(_end() + CartoonMotion.TAIL - 0.1)["cast"] as Dictionary
	_check(CAST.all(func(n: String) -> bool: return String(late[n]["drawing"]) == "front"), "long after, all face us again")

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
	var low := CartoonKeys.from(CartoonMotion.made(cast, _words, _phones, "the tavern", 7, {"ann": 0.6}))
	var held: Dictionary = low.at(5.0)["camera"]
	var chin := float(ann["ground"]) - float(ann["height"]) + 0.6 * float(ann["height"])
	_check(float(held["zoom"]) > float(close["zoom"]) and float(held["y"]) + float(held["zoom"]) * 0.5 >= chin,
		"a face that ends low is held down to its chin (zoom %.2f, the frame to %.2f, the chin at %.2f; CONTROL: %.2f not knowing it)"
		% [float(held["zoom"]), float(held["y"]) + float(held["zoom"]) * 0.5, chin, float(close["zoom"])])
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
