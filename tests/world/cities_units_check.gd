extends SceneTree

## cities_units_check - the units that build whole cities and what lives in them (`## Group: cities`), run in this one process
## apart from their folder's others (tests/run_units.gd).
##
##   timeout 1200 godot --headless --path . --script res://tests/world/cities_units_check.gd [-- --only=NAME_unit]


const RunUnits := preload("res://tests/run_units.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var code: int = await RunUnits.run(self, "res://tests/world", "cities")
	quit(code)
