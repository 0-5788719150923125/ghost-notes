extends "res://tests/unit_ok_case.gd"

## data_unit - the one loader of data/ ([code]src/core/data.gd[/code]) and every file it reads. No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=data_unit`)
##
## - EVERY FILE OF EVERY KIND HOLDS TO ITS SCHEMA ([method Data.problems]), and every format's part settings to their parts'
##   `FIELDS` ([method Format.problems]). CONTROL: a file of a real kind with a misspelled field, a wrong type and a dangling ref
##   each fail against that kind's schema.
## - Every kind names a schema, a folder or file that is there, and why it is data; every catalog a ref may name holds keys.
## - A file is read once and handed back read-only, every `//` note dropped; the kind of a file is found from its path.


func _initialize() -> void:
	print("data_unit")
	_kinds()
	_files()
	_controls()
	_reading()
	quit(1 if _fails > 0 else 0)


func _kinds() -> void:
	var bad := []
	for kind: String in Data.KINDS:
		var k: Dictionary = Data.KINDS[kind]
		var there := DirAccess.dir_exists_absolute(String(k.get("dir", ""))) if k.has("dir") \
			else FileAccess.file_exists(String(k.get("file", "")))
		if not there or Data.schema_of(kind).is_empty() or not String(k.get("why", "")) in ["authored", "shared", "catalog"]:
			bad.append(kind)
	_ok(bad.is_empty(), "every kind is there, names its schema and why it is data (%s)" % ", ".join(bad))
	var cats := Data.catalogs(true)
	var empty := Data.CATALOGS.keys().filter(func(name: String) -> bool: return (cats.get(name, []) as Array).is_empty())
	_ok(empty.is_empty() and (cats["roles"] as Array).has("lamp") and (cats["fonts"] as Array).has("book_italic"),
		"every catalog a ref may name holds its keys, a registry's constants together (%s)" % ", ".join(empty))


func _files() -> void:
	var found := Data.problems()
	_ok(found.is_empty(), "every file of every kind holds to its schema:\n    %s" % "\n    ".join(found))
	var parts := Format.problems()
	_ok(parts.is_empty(), "every format's part settings hold to their parts' FIELDS:\n    %s" % "\n    ".join(parts))


func _controls() -> void:
	var filters := Data.schema_of("filters")
	var row := {"label": "Grain", "uniform": "u_grain", "default": 0.3, "blurb": "Film grain."}
	var doc := {"label": "Filters", "blurb": "The look.", "filters": {"grain": row}}
	_ok(Schema.problems(doc, filters, "f").is_empty(), "CONTROL: a filters file written right says nothing")
	var spelled := doc.duplicate(true)
	spelled["filters"]["grain"]["unifrom"] = "u_grain"
	var typed := doc.duplicate(true)
	typed["filters"]["grain"]["default"] = "some"
	_ok(not Schema.problems(spelled, filters, "f").is_empty() and not Schema.problems(typed, filters, "f").is_empty(),
		"a misspelled field and a wrong type fail against a real kind's schema")
	var shape := {"type": "record", "fields": {"rules": {"type": "ref", "to": "rules"}}}
	_ok(Schema.problems({"rules": "table/painter"}, shape, "f", Data.catalogs()).is_empty()
		and not Schema.problems({"rules": "table/paintre"}, shape, "f", Data.catalogs()).is_empty(),
		"a ref to the rules catalog holds a file that is there and fails one that is not")


func _reading() -> void:
	var a := Data.read("filters")
	_ok(is_same(a, Data.read("filters")) and a.is_read_only() and (a["filters"] as Dictionary).is_read_only(),
		"a file is read once and handed back read-only, all the way down")
	var noted: Dictionary = Data._without_notes({"//": "a note", "a": {"//": 1, "b": [{"//": 2, "c": 3}]}})
	_ok(noted == {"a": {"b": [{"c": 3}]}}, "every // note is dropped (%s)" % JSON.stringify(noted))
	_ok(Data.kind_of("res://data/filters.json") == "filters" and Data.kind_of("res://data/formats/desk.json") == "formats"
		and Data.kind_of("res://data/scenes/orbits.json").is_empty(), "the kind of a file is found from its path")
