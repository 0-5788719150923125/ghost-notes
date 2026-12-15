extends "res://tests/unit_ok_case.gd"

## written_json_unit - JSON read out of a text somebody wrote ([WrittenJson]).
##
##   a unit of tests/core/core_units_check.gd (`-- --only=written_json_unit`)
##
## - Bare, in a fence, with words before and after it, and a list: each is read; whole words with none are null (the control).


func _initialize() -> void:
	_ok(WrittenJson.read("{\"a\": 1}") == {"a": 1.0}, "bare")
	_ok(WrittenJson.read("```json\n{\"a\": 1}\n```") == {"a": 1.0}, "in a fence")
	_ok(WrittenJson.read("Sure! {\"a\": {\"b\": 2}} Hope that helps.") == {"a": {"b": 2.0}}, "with words round it")
	_ok(WrittenJson.read("[1, 2]") == [1.0, 2.0], "a list")
	_ok(WrittenJson.read("no json here") == null and WrittenJson.read("") == null, "control: none is null")
	print("written_json_unit: ", "ALL OK" if _fails == 0 else "%d FAILED" % _fails)
	quit(0 if _fails == 0 else 1)
