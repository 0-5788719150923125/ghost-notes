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
## - whatever was written is made what the rows can say, the rest of it kept (control: what they can say is left as it is);
## - a text that is a line is one whatever was written, and a list of them may be one text (control: a plain text row keeps its
##   blanks);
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

## A pot as a potter's agent may write it: its clay of a shelf's, a glaze that takes the clay's color where none is said, a lid
## only on a jar.
const POT := {
	"clay": {"type": "choice", "label": "Clay", "options_of": "shelf", "default": "red", "at": ["body", "clay"]},
	"tint": {"type": "color", "label": "Tint", "default": "#aa5533", "at": ["body", "tint"]},
	"glaze": {"type": "color", "label": "Glaze", "default": "#ffffff", "from": ["body", "tint"], "at": ["glaze"]},
	"kind": {"type": "choice", "label": "Kind", "options": ["bowl", "jar"], "default": "bowl", "at": ["kind"],
		"when": [{"where": {"clay": ["porcelain"]}, "default": "jar"}, {"where": {"fired": [false]}, "be": "bowl"}]},
	"lid": {"type": "toggle", "label": "Lid", "default": true, "at": ["lid"], "where": {"kind": ["jar"]}},
	"feet": {"type": "count", "label": "Feet", "default": 3, "min": 0, "max": 4, "at": ["feet"]},
	"marks": {"type": "list", "label": "Marks", "of": {"type": "choice", "options": ["star", "fish", "leaf"]}, "least": 1,
		"most": 2,
		"default": ["leaf"], "at": ["marks"]}}


func _init() -> void:
	print("described_unit")
	_written_by_anyone()
	_lines()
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


func _written_by_anyone() -> void:
	var shelf := {"shelf": {"red": "from the bank", "porcelain": "bought"}}
	var bare := Described.safe(POT, {}, shelf)
	_ok(bare == {"body": {"clay": "red", "tint": "#aa5533"}, "glaze": "#aa5533", "kind": "bowl", "feet": 3, "marks": ["leaf"]},
		"nothing written is every default, one taken from what is made so far, and no lid on a bowl (%s)" % str(bare))
	var wild := {"body": {"clay": "Porcelain, the fine one", "tint": "blue", "extra": 1}, "kind": 7, "lid": "yes", "feet": 12.6,
		"marks": ["fish", "comet", "Star", "leaf"], "note": "mine"}
	var was := str(wild)
	var made := Described.safe(POT, wild, shelf)
	_ok(made["body"] == {"clay": "red", "tint": "#aa5533"} and made["feet"] == 4 and made["feet"] is int and made["marks"]
		== ["fish", "star"]
		and made["note"] == "mine" and str(wild) == was, "what none of the rows can say is their default, the rest kept (%s)"
			% str(made))
	wild["body"] = {"clay": "PORCELAIN slip"}
	made = Described.safe(POT, wild, shelf)
	_ok(made["body"]["clay"] == "porcelain" and made["kind"] == "jar" and made["lid"] == true,
		"an option is told by beginning with it, and another row's changes a default and what applies (%s)" % str(made))
	_ok(Described.safe(POT, {"kind": "jar"}, shelf, {"fired": false})["kind"] == "bowl"
		and Described.safe(POT, {"kind": "jar"}, shelf, {"fired": true})["kind"] == "jar",
		"what stands beside it may leave one value alone (control: otherwise the one written)")
	_ok(Described.safe(POT, made, shelf) == made, "control: what the rows can say is left as it is")


func _lines() -> void:
	var rows := {"name": {"type": "text", "line": true, "default": "", "at": ["name"]},
		"note": {"type": "text", "default": "", "at": ["note"]},
		"tags": {"type": "list", "of": {"type": "text", "line": true}, "default": [], "at": ["tags"]}}
	_ok(Described.safe(rows, {"name": 12.0, "note": " as it is ", "tags": "one, two,, three"})
		== {"name": "12", "note": " as it is ", "tags": ["one", "two", "three"]}, "a line is a line whatever was written")
	_ok(Described.safe(rows, {}) == {"name": "", "note": "", "tags": []}, "...and nothing where nothing was")
