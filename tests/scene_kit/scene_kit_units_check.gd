extends SceneTree

## scene_kit_units_check - the units of tests/scene_kit/ (each `*_unit.gd`, tests/unit_case.gd) run in this one process, so the
## scripts they name are compiled once for all of them; each says `ok` or `FAIL` with its name and time (tests/run_units.gd).
##
##   godot --headless --path . --script tests/scene_kit/scene_kit_units_check.gd [-- --only=NAME_unit]


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var code: int = await load("res://tests/run_units.gd").run(self, "res://tests/scene_kit")
	quit(code)
