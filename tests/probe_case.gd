extends Node

## probe_case - a test run as a boot probe (`tests/run_boot_probe.sh`, as check.sh runs one extending this or Node): each check
## said as it is checked, `ok` or `FAIL` and what it holds, and the failures counted for the probe to end on.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1
