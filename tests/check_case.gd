extends SceneTree

## check_case - a test run as a script of its own (`godot --script`, as check.sh runs one extending this or SceneTree): each check
## said as it is checked, `ok` or `FAIL` and what it holds, and the failures counted for the test to end on.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
