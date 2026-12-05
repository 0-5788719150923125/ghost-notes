extends "res://tests/unit_case.gd"

## unit_ok_case - a unit (tests/unit_case.gd) that says each check as it is checked, `ok` or `FAIL` and what it holds, and counts
## the failures for the unit to end on: tests/check_case.gd's two members, for a unit.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
