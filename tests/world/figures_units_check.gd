extends SceneTree

## figures_units_check - the units about 3D figures and what they wear (`## Group: figures`), run in this one process
## apart from their folder's others (tests/run_units.gd).
##
##   timeout 1200 godot --headless --path . --script res://tests/world/figures_units_check.gd [-- --only=NAME_unit]


const RunUnits := preload("res://tests/run_units.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var code: int = await RunUnits.run(self, "res://tests/world", "figures")
	quit(code)
