extends "res://tests/unit_ok_case.gd"

## menu_program_unit - a program of panels and keys ([MenuProgram]), a hand at its keys ([Typist]) and words hidden in it
## ([Redacted]), with no tree, on a library's catalog: a small glass, a slow hand, its own prompt and its own words for a command
## that opens nothing. It holds:
##
## - its row reads, and the glass is its own grid's, its panel as wide as its row says, its command line after its prompt;
## - a command typed opens the panel after it, at its own hand's pace (control: the clerk's hand types the same one quicker), one
##   that opens nothing says so in its words, and a warning begins with its block's name;
## - a panel come back to is as it was left, and a row changed on it is changed;
## - a hand types ahead of a word: each key inside the word's time and in order, a space longer than a letter;
## - a hidden word is as long as it is written, wraps whole and is read back with where it is (control: plain text hides nothing).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=menu_program_unit`)

const SMALL := {"label": "Small", "blurb": "A catalog's glass.", "columns": 30, "rows": 9,
	"regions": {"title": {"top": 0}, "sub": {"top": 1}, "body": {"top": 2, "rows": 5}, "keys": {"top": 7}, "command": {"top": 8}}}


func _init() -> void:
	var row: Dictionary = Data.read("programs", "panels").duplicate(true)
	row.merge({"label": "Catalog", "block": "catalog", "width": 24, "prompt": "FIND: ", "invalid": "NOT HELD", "read_least": 2.0},
		true)
	_ok(Schema.problems(row, MenuProgram.SCHEMA, "row").is_empty(), "the catalog's row reads")
	var slow: Dictionary = Data.read("typists", "clerk").duplicate(true)
	slow.merge({"key": 0.4, "give": 0.0}, true)
	_ok(Schema.problems(slow, Typist.SCHEMA, "row").is_empty(), "its hand's row reads")
	var program := MenuProgram.new(row, SMALL)
	var quick := MenuProgram.new(row, SMALL)
	program.typist = Typist.new(slow)
	var cfg := program.config_of("---\ncatalog:\n  title: BOOKS\n---\n")
	var told := PackedStringArray()
	var run := program.compile(PackedStringArray(["panel: birds = BIRDS | 598", "HERON ... IN", "keys: N NEXT", "> whales",
		"panel: whales = WHALES | 599", "BLUE ... IN"]),
		MenuProgram.blank(), cfg, told)
	var shown := program.rows_of(run["glass"], cfg)
	var lines: PackedStringArray = shown["lines"]
	_ok(lines.size() == 9 and lines[0].strip_edges() == "BOOKS             WHALES" and lines[8].strip_edges(false) == "   FIND:"
		and told.is_empty(),
		"its panel and its prompt stand on its own glass (%s)" % [Array(lines)])
	var again := quick.compile(PackedStringArray(["panel: birds = BIRDS | 598", "HERON ... IN", "keys: N NEXT", "> whales",
		"panel: whales = WHALES | 599", "BLUE ... IN"]),
		MenuProgram.blank(), cfg, told)
	_ok(is_equal_approx(_typing(run), 5 * 0.4) and _typing(again) < _typing(run) * 0.5,
		"a command is typed at its hand's pace (%.2f s; control, the clerk's %.2f s)" % [_typing(run), _typing(again)])
	var lost := program.compile(PackedStringArray(["> dragons"]), run["glass"], cfg, told)
	_ok(Array(program.at(run["glass"], lost["ops"], INF)["alert"]) == ["NOT HELD"] and told.size() == 1
		and told[0].begins_with("catalog: "), "one that opens nothing says so in its own words (%s)" % [told])
	var back := program.compile(PackedStringArray(["> open birds", "wait: 1", "set: HERON ... OUT"]), run["glass"], cfg, told)
	_ok(Array(MenuProgram.up(run["glass"])["body"]) == ["BLUE ... IN"] and Array(MenuProgram.up(back["glass"])["body"])
		== ["HERON ... OUT"], "a panel come back to is as it was left, and a row on it changes")

	var keys := program.typist.times("a bird", 0, 6)
	var ordered := keys.size() == 6 and keys[0] > 0.0 and keys[5] < 1.0
	for k in range(1, 6):
		ordered = ordered and keys[k] > keys[k - 1]
	_ok(ordered and program.typist.stroke(1, 0, " ") > program.typist.stroke(1, 0, "b"),
		"a word's keys are struck in order within it, a space's longer")
	var held := Redacted.hidden("see <!-- redact: AB CD --> now")
	var read := Redacted.read(held)
	_ok(held.length() == 13 and String(read["text"]) == "see AB CD now" and read["spans"] == [Vector2i(4, 9)]
		and (Redacted.read("see AB CD now")["spans"] as Array).is_empty()
		and Array(TextGrid.wrapped(held, 8)).size() == 3,
			"hidden words are as long as written, kept whole and read back (control: plain text hides nothing)")
	print("menu_program_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## How long the command of [param run] is at the keys, from its first to its last.
func _typing(run: Dictionary) -> float:
	for op: Dictionary in run["ops"]:
		if String(op["op"]) == "command":
			var keys: PackedFloat32Array = op["keys"]
			return keys[keys.size() - 1] - keys[0]
	return 0.0
