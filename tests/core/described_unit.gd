extends "res://tests/unit_ok_case.gd"

## described_unit - a thing's properties read from and written into its description ([Described]), on rows of the test's own:
##
## - each row reads the description where its path leads, its default where the path leads nowhere, its `other` where the value is
##   none of its options or it does not apply, and an option standing for the whole of it where that is written (control: the same
##   read as a path);
## - a description built of its values reads back as them, an empty text writing nothing;
## - one property set is written with all its path begins at, and nothing else (control: null writes nothing); what it keeps stays
##   and what it does not goes; a whole option stands alone; a color writes its darker one;
## - a row that does not apply is neither shown nor written (control: it is, where it applies);
## - no description handed in is changed.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=described_unit`)

const ROWS := {
	"wide": {"type": "number", "label": "Wide", "default": 10.0, "at": ["size", 0.0]},
	"deep": {"type": "number", "label": "Deep", "default": 5.0, "at": ["size", 1.0], "unless": {"shape": ["round"]}},
	"of": {"type": "choice", "label": "Of", "options": ["clay", "tin", "photo"], "labels": {"tin": "Tinplate"}, "default": "clay",
		"at": ["stuff", "kind"], "whole": ["photo"], "keeps": ["tint"], "other": "tin"},
	"tint": {"type": "color", "label": "Tint", "default": "#808080", "at": ["stuff", "tint"],
		"also": [{"at": ["stuff", "shade"], "darken": 0.5}, {"at": ["lit"], "be": true}], "unless": {"of": ["photo"]}},
	"glaze": {"type": "fraction", "label": "Glaze", "default": 0.2, "at": ["stuff", "glaze"], "where": {"of": ["clay"]}},
	"first": {"type": "color", "label": "First", "default": "", "at": ["stripe", "colors", 0.0]},
	"owner": {"type": "text", "label": "Owner's", "default": "x"}}


func _init() -> void:
	print("described_unit")
	var made := {"shape": "oval", "size": [20, 8.0],
		"stuff": {"kind": "clay", "tint": "#ffffff", "shade": "#101010", "glaze": 0.7}}
	var was := str(made)
	var v := Described.values(ROWS, made)
	_ok(v == {"wide": 20.0, "deep": 8.0, "of": "clay", "tint": "#ffffff", "glaze": 0.7, "first": ""} and v["wide"] is float,
		"each row reads where its path leads, its default where it leads nowhere (%s)" % str(v))
	_ok(Described.values(ROWS, {"stuff": {"kind": "lead"}})["of"] == "tin" and Described.values(ROWS, {"stuff": "photo"})["of"]
		== "photo"
		and Described.values(ROWS, {"stuff": "paint"})["of"] == "clay",
		"a value it has no option for is its other; an option standing for the whole is read as that (control: another text is not)")
	_ok(Described.values(ROWS, {"shape": "round", "size": [3.0, 7.0]})["deep"] == 5.0,
		"one that does not apply stands at its default")
	var built := Described.of(ROWS, v, {"shape": "oval"})
	_ok(Described.values(ROWS, built) == v and not built.has("stripe") and built["lit"] == true
		and String(built["stuff"]["shade"]) == "#808080",
		"a description of the values reads back as them, an empty text writing nothing (%s)" % str(built))
	var raw := {"note": "kept", "size": [20]}
	var deeper := Described.put(ROWS, raw, made, "deep", 9.0)
	_ok(deeper == {"note": "kept", "size": [20, 9.0]} and Described.put(ROWS, raw, made, "deep", null) == raw
		and Described.put(ROWS, raw, made, "owner", "y") == raw,
		"one set is written with all its path begins at and nothing else (control: null, or an owner's own row, writes nothing)")
	var tin := Described.put(ROWS, {}, made, "of", "tin")
	_ok(tin == {"stuff": {"tint": "#ffffff", "kind": "tin"}}, "what it keeps stays, what it does not goes (%s)" % str(tin))
	_ok(Described.put(ROWS, {}, made, "of", "photo") == {"stuff": "photo"}, "a whole option stands alone")
	_ok(Described.put(ROWS, {}, {"stuff": "photo"}, "of", "clay") == {"stuff": {"tint": "#808080", "kind": "clay"}},
		"...and from it, another option is written out")
	var tinted := Described.put(ROWS, {}, made, "tint", "#204060")
	_ok(tinted == {"stuff": {"kind": "clay", "tint": "#204060", "shade": "#102030", "glaze": 0.7}, "lit": true},
		"a color writes its darker one and what else it says (%s)" % str(tinted))
	_ok(Described.put(ROWS, {}, {}, "first", "#111111") == {"stripe": {"colors": ["#111111"]}}, "a list on the way is made")
	var all := Described.shown(ROWS, made)
	var few := Described.shown(ROWS, {"shape": "round", "stuff": "photo"})
	_ok(all.size() == ROWS.size() and float(all["wide"]["default"]) == 20.0 and not few.has("deep") and not few.has("tint")
		and not few.has("glaze") and few.has("wide"),
		"a row that does not apply is not shown (control: all are, where they do; each stands at what it is now)")
	_ok(not (Described.of(ROWS, v.merged({"of": "tin"}, true), {})["stuff"] as Dictionary).has("glaze"), "...nor written")
	_ok(Described.said(ROWS, {"of": "tin", "wide": 3}, ["of", "wide"]) == "tinplate, 3", "said in its labels")
	_ok(str(made) == was and raw == {"note": "kept", "size": [20]} and float(ROWS["wide"]["default"]) == 10.0,
		"nothing handed in is changed")
	print("described_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
