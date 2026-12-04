extends "res://tests/unit_case.gd"

## Test for whom a scene's camera is on ([Coverage]), on a made scene up from 10 s to 40 s showing Ann and Bo, its lines:
## a narrator's, Ann's, Bo's, a short word of Ann's, the narrator's again, then Ann and Bo back and forth.
##
## - THE HOME SHOT FIRST: the scene opens on its home shot and holds it [constant Coverage.OPENS]. CONTROL: a line that starts
##   in that time is not cut to until it is over.
## - CLOSE ON WHO SPEAKS: Ann's line is close on Ann, a little before her first word; Bo's on Bo. A line by someone the scene
##   does not show goes back to the home shot.
## - SHORT IS HEARD OVER: a word shorter than [constant Coverage.LINE_LEAST] changes nothing.
## - NO SHOT SHORTER THAN [constant Coverage.HOLD], and none past the scene's end.
## - NOT CLOSE FOREVER: back and forth past [constant Coverage.CLOSE_MOST], a change of speaker goes back to the home shot.
##   CONTROL: with no limit reached, it cuts from one to the other.
## - [method Coverage.at] finds the shot up at a moment.
##
## Run: a unit of tests/stage/stage_units_check.gd (`-- --only=coverage_unit`)

var _fails: Array = []


func _init() -> void:
	var shown := PackedStringArray(["ann", "bo"])
	var lines: Array = [
		{"who": "narrator", "t0": 10.5, "t1": 13.0},
		{"who": "ann", "t0": 13.4, "t1": 16.0},
		{"who": "bo", "t0": 16.5, "t1": 19.0},
		{"who": "ann", "t0": 19.2, "t1": 19.6},
		{"who": "narrator", "t0": 20.0, "t1": 23.0},
	]
	var shots := Coverage.shots(shown, lines, 10.0, 40.0)
	_check(String(shots[0]["on"]) == "" and is_equal_approx(float(shots[0]["at"]), 10.0), "the scene opens on its home shot")
	_check(shots.size() >= 2 and float(shots[1]["at"]) >= 10.0 + Coverage.OPENS, "and holds it %.1f s" % Coverage.OPENS)
	_check(_on_at(shots, 14.0) == "ann" and _first("ann", shots) < 13.4 and _first("ann", shots) > 13.0,
		"Ann's line is close on Ann, a little before her first word (%.2f)" % _first("ann", shots))
	_check(_on_at(shots, 17.0) == "bo", "Bo's line is close on Bo")
	_check(_on_at(shots, 19.5) == "bo", "Ann's short word changes nothing")
	_check(_on_at(shots, 21.0) == "", "the narrator's line goes back to the home shot")
	var shortest := INF
	for i in range(1, shots.size()):
		shortest = minf(shortest, float(shots[i]["at"]) - float(shots[i - 1]["at"]))
	_check(shortest >= Coverage.HOLD - 0.001, "no shot is held less than %.1f s (%.2f)" % [Coverage.HOLD, shortest])
	var early := Coverage.shots(shown, [{"who": "ann", "t0": 10.4, "t1": 12.0}], 10.0, 40.0)
	_check(early.size() == 1, "CONTROL: a line over before the home shot has held is not cut to")
	var late := Coverage.shots(shown, [{"who": "ann", "t0": 41.0, "t1": 44.0}], 10.0, 40.0)
	_check(late.size() == 1, "no shot past the scene's end")

	# NOT CLOSE FOREVER
	var talk: Array = []
	var t := 13.0
	for k in 8:
		talk.append({"who": "ann" if k % 2 == 0 else "bo", "t0": t, "t1": t + 2.5})
		t += 3.0
	var long := Coverage.shots(shown, talk, 10.0, 60.0)
	var back := false
	for i in range(1, long.size()):
		if String(long[i]["on"]) == "" and float(long[i]["at"]) > 13.0 + Coverage.CLOSE_MOST - 0.5:
			back = true
	_check(back, "back and forth past %.0f s goes back to the home shot" % Coverage.CLOSE_MOST)
	var brief := Coverage.shots(shown, talk.slice(0, 3), 10.0, 60.0)
	_check(brief.size() == 4 and String(brief[2]["on"]) == "bo" and String(brief[3]["on"]) == "ann",
		"CONTROL: short of that, it cuts from one to the other")
	_check(Coverage.at(shots, 9.0) == 0 and Coverage.at(shots, 17.0) == _index_on(shots, "bo"), "at() finds the shot up")

	if _fails.is_empty():
		print("coverage_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("coverage_unit: FAIL  " + f)
		quit(1)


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
