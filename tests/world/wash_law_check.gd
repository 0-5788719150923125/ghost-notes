extends SceneTree

## wash_law_check - what the wash as a law costs to bake (data/laws/wash.json, [GroupLaws]): a deck of 78 over 28 s, the
## largest a table washes, in milliseconds of the thread's processor ([WorkClock]). It is baked on a worker as the table is
## built, before a wash plays.
##
##   godot --headless --path . --script res://tests/world/wash_law_check.gd
##
## - The bake costs under [constant BUDGET_MS] (about half of it as measured: a budget holds twice its cost).
## - Control: the same bake made three times over, as a table that kept no tables would, is over the budget.

const WorkClock := preload("res://tests/work_clock.gd")
const BUDGET_MS := 9000.0

var _fails := 0


func _initialize() -> void:
	print("wash_law_check")
	var law := Data.read("laws", "wash")
	var once := WorkClock.cost_ms(func() -> void: GroupLaws.baked(law, 78, 28.0, 7), Callable(), 2)
	_ok(once < BUDGET_MS, "a deck of 78 washed for 28 s bakes in %.0f ms of %.0f" % [once, BUDGET_MS])
	var thrice := WorkClock.cost_ms(func() -> void:
		for seed in 3:
			GroupLaws.baked(law, 78, 28.0, seed), Callable(), 1)
	_ok(thrice > BUDGET_MS, "control: made three times over it is over the budget (%.0f ms)" % thrice)
	print("wash_law_check: %s" % ("ALL OK" if _fails == 0 else "%d failures" % _fails))
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
