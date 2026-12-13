extends "res://tests/unit_ok_case.gd"

## substances_unit - what small hard things are made of ([Substances], data/substances/): every one checked against its schema,
## one there is none of is the plain one, and a clear one is drawn seen through, a metal one as metal. Control: the plain one is
## neither.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=substances_unit`)


func _init() -> void:
	var odd := PackedStringArray()
	for name in Substances.names():
		odd.append_array(Schema.problems(Data.parsed(Data.path_of("substances", name), Substances.SCHEMA), Substances.SCHEMA,
			name))
	_ok(odd.is_empty() and Substances.names().size() >= 5, "every substance is as its schema says (%s)" % [odd])
	_ok(Substances.of("moonrock") == Substances.of(Substances.PLAIN) and not Substances.has("moonrock"),
		"one there is none of is the plain one")
	var glass := Substances.look("glass", Color.RED)
	var metal := Substances.look("metal", Color.RED)
	var plain := Substances.look(Substances.PLAIN, Color.RED)
	_ok(glass.albedo_color.a < 1.0 and glass.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED, "a clear one is seen through")
	_ok(metal.metallic > 0.5 and metal.albedo_color == Color.RED, "a metal one is metal in the color asked")
	_ok(plain.albedo_color.a == 1.0 and plain.metallic == 0.0, "control: the plain one is neither")
	print("substances_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
