extends "res://tests/unit_ok_case.gd"

## prop_units_unit - how large a prop is in life: what one centimeter of its drawing truly is (a version's `unit`).
##
## - it changes nothing that is built: a prop says the same hash with it and without;
## - a person is shown the prop's true size by it (control: one that says nothing reads as it is drawn);
## - it is kept in the library's file, a refined version takes it from the one it was drawn from (control: a prop designed
##   anew under the same name does not), and a file handed on carries it;
## - the things shipped say theirs, and what is designed for a place is a centimeter to the meter.
##
## The library is a scratch one ([member Library.root]); the author's is never read or written.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=prop_units_unit`)

const ROOT := "user://prop_units_unit"
const DRAWN := "10 x 40 x 10 cm"
const STONE := {"stone": {"kind": "stone", "color": "#999999"}}


func _init() -> void:
	var was_root := Library.root
	Files.remove_tree(ROOT)
	Library.root = ROOT
	Library.discard = Files.remove_tree
	_kept()
	_shipped()
	Library.root = was_root
	Library.discard = Callable()
	Files.remove_tree(ROOT)
	print("prop_units_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _tower(tall: float) -> Dictionary:
	return {"name": "tower", "parts": [{"name": "wall", "shape": "box", "size": [10.0, tall, 10.0], "material": "stone"}]}


func _kept() -> void:
	_ok(ThingLibrary.keep(_tower(40.0), STONE, "a tower", "", "", 1.0).is_empty(), "a tower is kept, a centimeter to the meter")
	var h := ThingLibrary.hash_of(_tower(40.0), STONE)
	_ok(String(ThingLibrary.read("tower")["hash"]) == h, "how large it is in life changes nothing that is built")
	_ok(ThingLibrary.size_said(h, DRAWN) == "10 x 40 x 10 m", "it is shown true: %s" % ThingLibrary.size_said(h, DRAWN))
	_ok(ThingLibrary.size_said("no such prop", DRAWN) == DRAWN, "one that says nothing is as it is drawn")
	var i := ThingLibrary.add_version("tower", _tower(60.0), STONE, "taller", "", [], 0)
	var refined := ThingLibrary.hash_of(_tower(60.0), STONE)
	_ok(i == 1 and ThingLibrary.unit_of(refined) == 1.0, "a refine of it is as large in life: %s" % ThingLibrary.unit_of(refined))
	_ok(ThingLibrary.use_version("tower", 1).is_empty() and float(ThingLibrary.read("tower")["unit"]) == 1.0, "...and used")
	_ok(ThingLibrary.rename("tower", "keep", "a keep").is_empty() and ThingLibrary.unit_of(h) == 1.0,
		"...and so is each of it renamed")
	var path := ProjectSettings.globalize_path(ROOT.path_join("handed.prop.json"))
	_ok(ThingLibrary.export_to("keep", path).is_empty() and ThingLibrary.remove("keep").is_empty()
		and ThingLibrary.unit_of(refined) == ThingLibrary.LIFE, "it is handed on and taken off the shelf")
	_ok(ThingLibrary.import_from(path) == "keep" and ThingLibrary.unit_of(refined) == 1.0,
		"...and the file brings it back as large")
	ThingLibrary.keep(_tower(20.0), STONE, "a tower")
	ThingLibrary.keep(_tower(30.0), STONE, "another", "", "", 3.0)
	ThingLibrary.keep(_tower(35.0), STONE, "a toy")
	_ok(ThingLibrary.unit_of(ThingLibrary.hash_of(_tower(30.0), STONE)) == 3.0, "one designed under its name says its own")
	_ok(ThingLibrary.unit_of(ThingLibrary.hash_of(_tower(35.0), STONE)) == ThingLibrary.LIFE,
		"...and one that says nothing is as drawn")


func _shipped() -> void:
	_ok(is_equal_approx(PropMakes.life_of("lighthouse"), 30.0), "a lighthouse is drawn small: %s"
		% PropMakes.life_of("lighthouse"))
	_ok(PropMakes.life_of("barrel") == 1.0, "a barrel is drawn life size")
	var h := String(PropMakes.shipped("res://data/props/common/lighthouse.prop.json")["hash"])
	var said := ThingLibrary.size_said(h, "62 x 135 x 44 cm")
	_ok(said == "18.6 x 40.5 x 13.2 m", "...and shown 40 m tall: %s" % said)
	_ok(float((PropMakes.ROLES["member"] as Dictionary)["unit"]) == 1.0,
		"what is designed for a place is a centimeter to the meter")
