extends "res://tests/unit_ok_case.gd"

## json_layout_unit - JSON in data/'s layout ([code]src/core/json_layout.gd[/code]). No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=json_layout_unit`)
##
## - The planted document of scripts/autodoc/data_layout.py is laid out as that layout writes it: an object on a line of its own,
##   a list packed and broken at WIDTH.
## - A figure-shaped spec: each point and size on one line, no line past WIDTH, keys in their order, and it parses back to the
##   same value (control: JSON written with an indent puts one point on five lines).


func _initialize() -> void:
	print("json_layout_unit")
	var x := "x".repeat(20)
	var planted := {"a": [1.5, "é"], "b": {"c": 1}, "d": [x, x, x, x, x, x]}
	var q := "\"%s\"" % x
	var want := "{\"a\": [1.5, \"é\"],\n\t\"b\": {\"c\": 1},\n\t\"d\": [%s,\n\t\t%s]}" % [", ".join([q, q, q, q, q]), q]
	var got := JsonLayout.text(planted)
	_ok(got == want, "the planted document is laid out as data/'s layout writes it:\n%s" % got)

	var pieces: Array = []
	for i in 12:
		pieces.append({"name": "piece %d" % i, "bones": ["chest", "neck"], "strokes": [{"points": [[0.0, 121.0 + i, -0.5, 9.25],
			[1.5, 130.0, 2.0, 8.0]], "size": [31.5, 30.0, 21.5]}]})
	var spec := {"name": "Small", "joints": {"hips": [0.0, 86.0, 0.0], "head": [0.0, 145.0, -1.0]}, "pieces": pieces}
	var text := JsonLayout.text(spec)
	var lines := text.split("\n")
	var widest := 0
	for l: String in lines:
		widest = maxi(widest, l.replace("\t", "    ").length())
	_ok(widest <= JsonLayout.WIDTH, "no line is wider than WIDTH (%d)" % widest)
	_ok(text.contains("[0.0, 121.0, -0.5, 9.25]") and text.contains("\"size\": [31.5, 30.0, 21.5]"), "a point is one line")
	_ok(text.find("\"name\"") < text.find("\"joints\"") and text.find("\"joints\"") < text.find("\"pieces\""),
		"keys keep their order")
	_ok(JSON.parse_string(text) == JSON.parse_string(JSON.stringify(spec)), "it parses back to the same value")
	var indented := JSON.stringify(spec, "\t")
	_ok(not indented.contains("[0.0, 121.0, -0.5, 9.25]") and indented.split("\n").size() > lines.size() * 4,
		"CONTROL: written with an indent, a point takes five lines (%d lines against %d)"
		% [indented.split("\n").size(), lines.size()])
	print("json_layout_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
