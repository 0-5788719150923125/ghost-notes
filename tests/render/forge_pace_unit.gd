extends "res://tests/unit_ok_case.gd"

## forge_pace_unit - how often a slow builder rebuilds ([ForgePace]).
##
## - A fresh pace is ready, and a build that kept pace changes nothing.
## - One slower than the budget earns quiet, held through it and ready after.
## - A further slow build earns it again; one on the budget counts as slow (CONTROL).

func _init() -> void:
	var p := ForgePace.new()
	_ok(p.ready(0), "a fresh pace is ready")
	p.note_build(10.0, 1000)
	_ok(p.ready(1000), "a build that kept pace changes nothing")
	p.note_build(200.0, 2000)
	_ok(not p.ready(2000), "a slow build earns quiet at once")
	_ok(not p.ready(2099), "...held through it")
	_ok(p.ready(2100), "...and ready after")
	p.note_build(200.0, 5000)
	_ok(not p.ready(5099) and p.ready(5100), "a further slow build earns it again")
	var edge := ForgePace.new()
	edge.note_build(ForgePace.SLOW_BUILD_MS, 0)
	_ok(not edge.ready(0), "CONTROL: a build on the budget counts as slow")
	quit(1 if _fails > 0 else 0)
