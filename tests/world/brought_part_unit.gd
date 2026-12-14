extends "res://tests/unit_ok_case.gd"

## brought_part_unit - what a show brings to what is round a format's world ([BroughtPart]): its own air and sound, from the
## block its row names.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=brought_part_unit`)
##
## A table show's elements come from `table`, a lantern show's from its own block. Controls: a block that carries none, one not
## written as a block, and one the row does not name bring nothing.

func _init() -> void:
	var rain := [{"kind": "ambience", "preset": "rain"}]
	var table := BroughtPart.new()
	_ok(table.environment_inputs({"table": {"elements": rain}}) == {"elements": rain}, "a table show's own air and sound")
	_ok(table.environment_inputs({"table": {"dir": "/nowhere"}}).is_empty()
		and table.environment_inputs({"table": "x"}).is_empty()
		and table.environment_inputs().is_empty(), "control: a show that carries none brings nothing")
	var lantern := BroughtPart.new()
	lantern.settings = {"from": "lantern"}
	_ok(lantern.environment_inputs({"lantern": {"elements": rain}, "table": {"elements": []}}) == {"elements": rain},
		"another show's, from the block its row names")
	_ok(lantern.environment_inputs({"table": {"elements": rain}}).is_empty(), "control: and from no other")
	table.free()
	lantern.free()
	print("brought_part_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(1 if _fails > 0 else 0)
