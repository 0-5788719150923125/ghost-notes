extends "res://tests/unit_ok_case.gd"

## set_things_unit - a set's things on the Dex's shelf are its catalog's ([SetThings]), for a set unlike the desk with no
## code of its own (tests/fixtures/sets/bench.json, a workbench, checked by [constant Sets.SCHEMA]):
##
## - each thing offered as `<set>:<kind>` on the shelf `<set>_things`, named from its label, told by its blurb, built as its
##   role's own prop; what lies under another (`layer`) is not offered (control: the same catalog with the chart not a layer
##   offers it);
## - every set of `data/sets/` is offered when none is handed: the desk's mug, never its mat.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=set_things_unit`)

const BENCH := "res://tests/fixtures/sets/bench.json"


func _init() -> void:
	var bench: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BENCH))
	_ok(Schema.problems(bench, Sets.SCHEMA, "bench").is_empty(), "the bench is a set as any is written: %s"
		% str(Schema.problems(bench, Sets.SCHEMA, "bench")))
	var shelf := SetThings.new({"bench": bench["things"]})
	var offers := shelf.offers()
	var keys: Array = offers.map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(keys == ["bench:clock", "bench:phone"], "the bench's things are offered, the chart under them is not: %s"
		% str(keys))
	var phone: Dictionary = offers[1] if offers.size() > 1 else {}
	_ok(String(phone.get("name", "")) == "Phone" and String(phone.get("shelf", "")) == "bench_things"
		and String(phone.get("tip", "")).begins_with("A desk phone"),
		"each named from its label on the set's shelf: %s" % str(phone))
	var made := shelf.prop_of("bench:clock")
	_ok(made.get("thing") is Dictionary and not (made["thing"] as Dictionary).is_empty()
		and shelf.prop_of("bench:chart").is_empty(), "each built as its role's own prop, the chart not at all")
	var loose: Dictionary = (bench["things"] as Dictionary).duplicate(true)
	(loose["chart"] as Dictionary).erase("layer")
	_ok(SetThings.new({"bench": loose}).offers().size() == 3, "control: the chart not a layer is offered")
	var every: Array = SetThings.new().offers().map(func(o: Dictionary) -> String: return String(o["key"]))
	_ok(every.has("desk:mug") and not every.has("desk:mat"),
		"with none handed, every set of data/sets: the desk's mug, not its mat")
	print("set_things_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
