extends "res://tests/unit_ok_case.gd"

## cuts_unit - a show's cuts as a person reads them ([Cuts]):
##
##   godot --headless --path . --script tests/motion/motion_units_check.gd -- --only=cuts_unit
##
## - every turn is listed once, in the order they come, each with when it begins and how it comes in: the hand-over of the one
##   before it (control: the last one's own hand-over is said of none).
## - a hand's own changes the shot it is of alone, and the list as written is left as it is (control: nothing said, the very
##   list).
## - a cut given a transition has a length, and a transition made a cut has none.

const WAYS := [
	{"sort": "pass", "key": "a", "from": 0.0, "transition": "dissolve", "glide": 2.4, "lens": 58.0},
	{"sort": "pass", "key": "c", "from": 0.5, "transition": "black", "glide": 3.0, "lens": 60.0},
	{"sort": "pass", "key": "b", "from": 0.1, "transition": "dissolve", "glide": 0.0, "lens": 50.0}]


func _init() -> void:
	var got := Cuts.of(WAYS, 100.0)
	_ok(got.map(func(s: Cuts.Shot) -> Array: return [s.key, s.begins, s.ends, s.comes, s.over])
		== [["a", 0.0, 10.0, "cut", 0.0], ["b", 10.0, 50.0, "dissolve", 2.4], ["c", 50.0, 100.0, "cut", 0.0]],
		"each turn as it comes, brought in by the one before it")
	_ok(got[0].line().is_empty() and got[1].line() == "Dissolves in over 2.4 s" and got[2].line() == "Cuts in", "said in a line")

	_ok(is_same(Cuts.over(WAYS, {}), WAYS) and is_same(Cuts.over(WAYS, {"gone": {"over": 4.0}}), WAYS),
		"control: nothing said of its shots, the very list")
	var longer := Cuts.of(Cuts.over(WAYS, {"b": {"over": 5.0}}), 100.0)
	_ok(is_equal_approx(longer[1].over, 5.0) and longer[1].comes == "dissolve" and longer[2].comes == "cut",
		"a longer fade is that shot's alone")
	_ok(is_equal_approx(float(WAYS[0]["glide"]), 2.4), "the list as written is left as it is")
	var other := Cuts.of(Cuts.over(WAYS, {"b": {"comes": "cut"}, "c": {"comes": "black"}}), 100.0)
	_ok(other[1].comes == "cut" and other[2].comes == "black" and is_equal_approx(other[2].over, Cuts.OVER),
		"a transition made a cut, a cut a transition")
	var moved := Cuts.over(WAYS, {"b": {"from": 0.2, "lens": 35.0}})
	var sharp := Cuts.over(WAYS, {"b": {"bokeh": 0.0}})
	_ok(float((sharp[2] as Dictionary).get("bokeh", 1.0)) == 0.0 and not (sharp[1] as Dictionary).has("bokeh"),
		"one shot out of the Look's bokeh")
	_ok(is_equal_approx(Cuts.of(moved, 100.0)[1].begins, 20.0) and is_equal_approx(float(moved[2]["lens"]), 35.0),
		"a shot moved, its lens another")
	print("cuts_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
