extends "res://tests/unit_ok_case.gd"

## yaml_unit - the YAML a note's block is written in, read back ([MiniYaml]):
##
## - a key with an apostrophe inside a word ("Caroline's Husband", as a speaker is named) is a key, and a block the writer
##   gives one reads back whole, the keys after it too (control: a key that opens with a quote is a quoted key, its colon
##   inside it no separator);
## - a quote that opens a value is a quoted value, an apostrophe inside a plain one a letter.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=yaml_unit`)


func _init() -> void:
	var voices := {"voices": {"Caroline's Husband": {"pace": 1.1}, "Spirit": {"pace": 0.86}}}
	var back := MiniYaml.parse(MiniYaml.emit(voices))
	_ok(bool(back["ok"]) and back["data"] == voices, "a key with an apostrophe in a word reads back whole: %s %s"
		% [back["error"], back["data"]])
	var quoted := MiniYaml.parse("'a: b': 1\nc: 2\n")
	_ok(bool(quoted["ok"]) and (quoted["data"] as Dictionary).get("a: b") == 1 and (quoted["data"] as Dictionary).get("c") == 2,
		"control: a key that opens with a quote is quoted, its colon inside it: %s" % [quoted])
	var values := MiniYaml.parse("plain: it's here\nquoted: 'it''s: there'\n")
	_ok(bool(values["ok"]) and (values["data"] as Dictionary).get("plain") == "it's here"
		and (values["data"] as Dictionary).get("quoted") == "it's: there", "values plain and quoted: %s" % [values])
	quit(mini(_fails, 1))
