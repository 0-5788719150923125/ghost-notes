extends "res://tests/unit_case.gd"

## Test for whom a scene's camera is on ([Coverage]), on made scenes up from 10 s to 40 s showing Ann and Bo: a narrator's
## line, Ann's answer, Bo's, a short word of Ann's, the narrator's again, then Bo on the narrator's heels.
##
## - THE HOME SHOT FIRST: the scene opens on its home shot and holds it [constant Coverage.OPENS]. CONTROL: a line that starts
##   in that time is not cut to until it is over.
## - CLOSE ON WHO SPEAKS: Ann's line is close on Ann, Bo's on Bo; a line by someone the scene does not show goes back to the
##   home shot.
## - AN ANSWER IS CUT TO IN ITS PAUSE, between [constant Coverage.BEFORE] and [constant Coverage.BEFORE_MOST] ahead of its
##   first word. A VOICE ON THE LAST LINE'S HEELS IS HEARD FIRST and the picture follows it by [constant Coverage.AFTER].
##   CONTROL: the same voice after a pause is cut to before it. NO CUT SITS ON A VOICE.
## - SHORT IS HEARD OVER: a word shorter than [constant Coverage.LINE_LEAST] changes nothing.
## - NO SHOT SHORTER THAN [constant Coverage.HOLD], and none past the scene's end.
## - A QUICK BACK-AND-FORTH STAYS IN THE HOME SHOT. CONTROL: the same talk in longer lines cuts close.
## - NOT CLOSE FOREVER: back and forth past [constant Coverage.CLOSE_MOST], a change of speaker goes back to the home shot.
##   CONTROL: with no limit reached, it cuts from one to the other.
## - A TURN IS CUT TO AS ONE: Bo's three short sentences in a row, each shorter than [constant Coverage.LINE_LEAST], are one
##   turn, close on Bo (CONTROL: one of them alone changes nothing).
## - SINGLES: a quick back-and-forth is a two-shot of both (CONTROL: the same talk in longer lines cuts to each speaker); talk
##   between two past [constant Coverage.CLOSE_MOST_SINGLE] stays close, and in a scene showing three it goes back to the home
##   shot (CONTROL: the two); no shot is held less than [constant Coverage.HOLD_SINGLE].
## - [method Coverage.at] finds the shot up at a moment.
## - A SCRIPT'S SHOT ([method Coverage.marked]): up from its time through the turn it falls in, the next turn cut to ahead of its
##   first word and covered as before; a marked home shot is the home shot (CONTROL: before it and after its turn, and with no
##   marks, coverage is untouched).
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=coverage_unit`)

var _fails: Array = []


func _init() -> void:
	var shown := PackedStringArray(["ann", "bo"])
	var lines: Array = [
		{"who": "narrator", "t0": 10.5, "t1": 13.0},
		{"who": "ann", "t0": 13.4, "t1": 17.0},
		{"who": "bo", "t0": 17.5, "t1": 21.0},
		{"who": "ann", "t0": 21.2, "t1": 21.6},
		{"who": "narrator", "t0": 22.0, "t1": 25.0},
		{"who": "bo", "t0": 25.05, "t1": 28.5},
	]
	var shots := Coverage.shots(shown, lines, 10.0, 40.0)
	_check(String(shots[0]["on"]) == "" and is_equal_approx(float(shots[0]["at"]), 10.0), "the scene opens on its home shot")
	_check(shots.size() >= 2 and float(shots[1]["at"]) >= 10.0 + Coverage.OPENS, "and holds it %.1f s" % Coverage.OPENS)
	var ann := _first("ann", shots)
	_check(_on_at(shots, 14.0) == "ann" and ann <= 13.4 - Coverage.BEFORE + 0.001 and ann >= 13.4 - Coverage.BEFORE_MOST - 0.001,
		"Ann's answer is close on Ann, cut to in the pause before her first word (%.2f)" % ann)
	_check(_on_at(shots, 18.0) == "bo", "Bo's line is close on Bo")
	_check(_on_at(shots, 21.5) == "bo", "Ann's short word changes nothing")
	_check(_on_at(shots, 23.0) == "", "the narrator's line goes back to the home shot")
	_check(_on_at(shots, 25.05 + Coverage.AFTER - 0.05) == "" and _on_at(shots, 25.05 + Coverage.AFTER + 0.05) == "bo",
		"Bo on the narrator's heels is heard first, and the picture follows %.2f s after" % Coverage.AFTER)
	var paused := lines.duplicate(true)
	paused[5] = {"who": "bo", "t0": 25.8, "t1": 29.0}
	var p := Coverage.shots(shown, paused, 10.0, 40.0)
	_check(_on_at(p, 25.8 - Coverage.BEFORE + 0.05) == "bo", "CONTROL: after a pause, Bo is cut to before his voice")
	var nearest := INF
	for i in range(1, shots.size()):
		for l in lines:
			var d: Dictionary = l
			if float(d["t1"]) - float(d["t0"]) >= Coverage.LINE_LEAST:
				nearest = minf(nearest, absf(float(shots[i]["at"]) - float(d["t0"])))
	_check(nearest >= minf(Coverage.BEFORE, Coverage.AFTER) - 0.001, "no cut sits on a voice (nearest %.2f s)" % nearest)
	var shortest := INF
	for i in range(1, shots.size()):
		shortest = minf(shortest, float(shots[i]["at"]) - float(shots[i - 1]["at"]))
	_check(shortest >= Coverage.HOLD - 0.001, "no shot is held less than %.1f s (%.2f)" % [Coverage.HOLD, shortest])
	var early := Coverage.shots(shown, [{"who": "ann", "t0": 10.4, "t1": 12.0}], 10.0, 40.0)
	_check(early.size() == 1, "CONTROL: a line over before the home shot has held is not cut to")
	var late := Coverage.shots(shown, [{"who": "ann", "t0": 41.0, "t1": 44.0}], 10.0, 40.0)
	_check(late.size() == 1, "no shot past the scene's end")

	# A QUICK BACK-AND-FORTH
	var quick := Coverage.shots(shown, _talk(2.5, 2.8), 10.0, 60.0)
	_check(quick.size() == 1, "a quick back-and-forth stays in the home shot (%d shots)" % quick.size())
	var slow := Coverage.shots(shown, _talk(3.5, 3.8).slice(0, 3), 10.0, 60.0)
	_check(slow.size() == 4 and String(slow[1]["on"]) == "ann" and String(slow[2]["on"]) == "bo",
		"CONTROL: the same talk in longer lines cuts close, one to the other")

	# NOT CLOSE FOREVER
	var long := Coverage.shots(shown, _talk(3.5, 4.0), 10.0, 60.0)
	var back := false
	for i in range(1, long.size()):
		if String(long[i]["on"]) == "" and float(long[i]["at"]) > 13.0 + Coverage.CLOSE_MOST - 1.0:
			back = true
	_check(back, "back and forth past %.0f s goes back to the home shot" % Coverage.CLOSE_MOST)
	_check(Coverage.at(shots, 9.0) == 0 and Coverage.at(shots, 18.0) == _index_on(shots, "bo"), "at() finds the shot up")

	# A TURN IS CUT TO AS ONE
	var sentences: Array = [{"who": "ann", "t0": 13.4, "t1": 17.0}, {"who": "bo", "t0": 18.0, "t1": 19.0},
		{"who": "bo", "t0": 20.5, "t1": 21.4}, {"who": "bo", "t0": 23.0, "t1": 24.1}]
	_check(_on_at(Coverage.shots(shown, sentences, 10.0, 40.0), 20.0) == "bo",
		"three short sentences of Bo's in a row are one turn, close on Bo")
	_check(_on_at(Coverage.shots(shown, sentences.slice(0, 2), 10.0, 40.0), 18.5) == "ann",
		"CONTROL: one of them alone changes nothing")

	# SINGLES
	var each := Coverage.shots(shown, _talk(2.5, 2.8), 10.0, 60.0, true)
	var ons := {}
	for sh in each:
		ons[String(sh["on"])] = true
	_check(ons.has("ann" + Coverage.BOTH + "bo") and not ons.has("ann") and not ons.has("bo"),
		"in singles, a quick back-and-forth is a two-shot of both: %s" % str(each))
	var each_long := Coverage.shots(shown, _talk(3.5, 4.0), 10.0, 60.0, true)
	var ons_long := {}
	for sh in each_long:
		ons_long[String(sh["on"])] = true
	_check(ons_long.has("ann") and ons_long.has("bo"), "CONTROL: the same talk in longer lines cuts to each speaker")
	_check(_on_at(each_long, 13.0 + 7 * 4.0 + 1.0) == "bo",
		"and talk between two past %.0f s stays close" % Coverage.CLOSE_MOST_SINGLE)
	var three := Coverage.shots(PackedStringArray(["ann", "bo", "cy"]), _talk(3.5, 4.0), 10.0, 60.0, true)
	var home := false
	for i in range(1, three.size()):
		if String(three[i]["on"]) == "" and float(three[i]["at"]) > 13.0 + Coverage.CLOSE_MOST_SINGLE - 1.0:
			home = true
	_check(home, "in a scene showing three, talk past %.0f s goes back to the home shot" % Coverage.CLOSE_MOST_SINGLE)
	var held := INF
	for i in range(1, each.size()):
		held = minf(held, float(each[i]["at"]) - float(each[i - 1]["at"]))
	_check(held >= Coverage.HOLD_SINGLE - 0.001, "no single held less than %.1f s (%.2f)" % [Coverage.HOLD_SINGLE, held])

	# the script's shots: Ann close from 18 s, in Bo's turn (17 s); Ann's next turn (21 s) cut to as coverage would, and on from
	# there
	var talk := _talk(3.5, 4.0)
	var plain := Coverage.shots(shown, talk, 10.0, 60.0)
	var marked := Coverage.marked(plain, [{"at": 18.0, "on": "ann"}], talk)
	_check(_on_at(marked, 18.5) == "ann" and _on_at(marked, 20.0) == "ann",
		"a marked shot is up from its time through the turn it falls in: %s" % str(marked))
	_check(is_equal_approx(_first_after(marked, 18.0), 21.0 - Coverage.BEFORE) and _on_at(marked, 21.0) == _on_at(plain, 21.0),
		"the next turn is cut to ahead of its first word, the camera covering it as before")
	_check(_on_at(marked, 30.0) == _on_at(plain, 30.0) and _on_at(marked, 15.0) == _on_at(plain, 15.0),
		"CONTROL: before the mark and after its turn, coverage is untouched")
	var wide := Coverage.marked(plain, [{"at": 22.0, "on": ""}], talk)
	_check(_on_at(wide, 23.0) == "", "a marked home shot is the home shot (%s)" % _on_at(plain, 23.0))
	_check(Coverage.marked(plain, [], talk) == plain, "CONTROL: no marks, coverage as it is")

	if _fails.is_empty():
		print("coverage_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("coverage_unit: FAIL  " + f)
		quit(1)


# Ann and Bo by turns from 13 s, eight lines [param long] seconds each, one starting every [param every] seconds.
func _talk(long: float, every: float) -> Array:
	var out: Array = []
	for k in 8:
		out.append({"who": "ann" if k % 2 == 0 else "bo", "t0": 13.0 + k * every, "t1": 13.0 + k * every + long})
	return out


func _first_after(shots: Array, t: float) -> float:
	for s in shots:
		if float(s["at"]) > t:
			return float(s["at"])
	return INF


func _on_at(shots: Array, t: float) -> String:
	return String(shots[Coverage.at(shots, t)]["on"])


func _first(who: String, shots: Array) -> float:
	for s in shots:
		if String(s["on"]) == who:
			return float(s["at"])
	return INF


func _index_on(shots: Array, who: String) -> int:
	for i in shots.size():
		if String(shots[i]["on"]) == who:
			return i
	return -1


func _check(ok: bool, what: String) -> void:
	print(("  ok    " if ok else "  FAIL  ") + what)
	if not ok:
		_fails.append(what)
