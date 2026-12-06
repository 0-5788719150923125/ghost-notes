extends SceneTree

## geometry_units_check - the units of tests/geometry/ (each `*_unit.gd`, tests/unit_case.gd) run in this one process, so the
## scripts they name are compiled once for all of them; each says `ok` or `FAIL` with its name and time (tests/run_units.gd).
##
##   godot --headless --path . --script tests/geometry/geometry_units_check.gd [-- --only=NAME_unit]


const RunUnits := preload("res://tests/run_units.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var code: int = await RunUnits.run(self, "res://tests/geometry")
	quit(code)
