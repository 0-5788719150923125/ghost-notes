extends SceneTree

## world_units_check - the units of tests/world/ (each `*_unit.gd`, tests/unit_case.gd) run in this one process, so the scripts
## they name are compiled once for all of them, but those in a group of their own; each says `ok` or `FAIL` with its name and time
## (tests/run_units.gd).
##
##   timeout 1800 godot --headless --path . --script res://tests/world/world_units_check.gd [-- --only=NAME_unit]


const RunUnits := preload("res://tests/run_units.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var code: int = await RunUnits.run(self, "res://tests/world")
	quit(code)
