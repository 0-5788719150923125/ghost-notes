extends "res://tests/unit_case.gd"

## Are acts placed on the voice's words ([method WordsPart.placed]; next/formats_as_data.md, "The spine")? Each item names its
## control, which must fail the assertion.
##
## - An act under the words begins just before the word after its mark is said and ends as the word it ends at begins (control:
##   while that word is not heard, its end is not known).
## - An act begun is kept where it began, whatever the words say after (control: not kept, it moves with them).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=words_part_unit`)

var _fails := 0


func _init() -> void:
	_under()
	_kept()
	print("words_part_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


const SPOKEN := ["one", "two", "three", "four", "five", "six"]


## A follower that has heard the first [param n] words, a word a second from 1 s.
func _heard(n: int, from := 1.0) -> ReadingFollower:
	var f := ReadingFollower.new()
	f.reset(PackedStringArray(SPOKEN))
	var words: Array = []
	for k in n:
		words.append({"text": SPOKEN[k], "t0": from + float(k), "t1": from + float(k) + 0.8})
	f.extend(words)
	return f


func _act() -> Dictionary:
	return {"i": 0, "after": 2, "end": 4, "ends": "mark", "under": true, "timed": false, "secs": 3.0}


func _under() -> void:
	var p := WordsPart.placed([_act()], _heard(6), SPOKEN.size(), 0.0, 0.0)
	var t0 := float((p["t0"] as PackedFloat32Array)[0])
	var t1 := float((p["t1"] as PackedFloat32Array)[0])
	_ok(absf(t0 - (3.0 - WordsPart.UNDER_LEAD)) < 0.01 and absf(t1 - (5.0 - WordsPart.UNDER_LEAD)) < 0.01,
		"under the words: from just before the word after its mark to the word it ends at (%.2f - %.2f)" % [t0, t1])
	var early := WordsPart.placed([_act()], _heard(3), SPOKEN.size(), 0.0, 0.0)
	_ok(float((early["t1"] as PackedFloat32Array)[0]) == INF, "control: its end word not heard, its end is not known")


func _kept() -> void:
	var held := {0: 2.5}
	var p := WordsPart.placed([_act()], _heard(6, 3.0), SPOKEN.size(), 0.0, 0.0, held)
	_ok(is_equal_approx(float((p["t0"] as PackedFloat32Array)[0]), 2.5), "an act begun stays where it began")
	var moved := WordsPart.placed([_act()], _heard(6, 3.0), SPOKEN.size(), 0.0, 0.0)
	_ok(not is_equal_approx(float((moved["t0"] as PackedFloat32Array)[0]), 2.5), "control: not kept, it moves with the words")
