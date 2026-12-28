extends "res://tests/unit_ok_case.gd"

## Words set for print as outlines (src/render/outline_type.gd): a unit of tests/render/render_units_check.gd
## (`-- --only=outline_type_unit`)
##
## - a word sized to a width is that wide, and twice the size is twice as wide.
## - a paragraph keeps every word in order, no line over its measure, and is no more ragged than one filled line by line
##   (control: that one is more ragged for these words).
## - a line may end at a hyphen a word has (control: not where two letters would be left).
## - a line opened reaches its measure exactly (control: one that would open too far is not set so).

const FACE := "grotesque"
const WORDS := "It was late in the year and the boats had been drawn up, extraordinarily quiet, along the shingle where a half-remembered lamp still burned for nobody."


func _init() -> void:
	var t := OutlineType.new()
	var pt := t.size_for("SHINGLE", FACE, 200.0)
	_ok(absf(t.line("SHINGLE", FACE, pt).ink.size.x - 200.0) < 0.5, "a word sized to a width is that wide")
	_ok(absf(t.line("SHINGLE", FACE, pt * 2.0).ink.size.x - 400.0) < 1.0, "...and twice the size twice as wide")
	var broken := t.broken(WORDS, FACE, 10.0, 150.0)
	_ok(" ".join(broken).replace("half- ", "half-") == WORDS, "a paragraph keeps its words in order")
	var over := false
	for l in broken:
		over = over or t.line(l, FACE, 10.0).advance > 150.01
	_ok(not over and broken.size() > 2, "no line is over its measure (%d lines)" % broken.size())
	var greedy := t.filled(WORDS, FACE, 10.0, 150.0)
	_ok(_ragged(t, broken) <= _ragged(t, greedy) and _ragged(t, greedy) > 0.0,
		"it is no more ragged than one filled line by line (%.0f, %.0f)"
		% [_ragged(t, broken), _ragged(t, greedy)])
	var wide := t.line("a half-", FACE, 10.0).advance + 0.5
	_ok(t.broken("a half-moon", FACE, 10.0, wide)[0] == "a half-", "a line ends at a hyphen a word has")
	wide = t.line("it is a half-", FACE, 10.0).advance + 0.5
	_ok(t.broken("it is a half-moon", FACE, 10.0, wide)[0] == "it is a half-" and t.broken("it is a half-up", FACE, 10.0, wide)[0]
		== "it is a",
		"control: not where two letters would be left")
	var natural := t.line("one two three", FACE, 10.0).advance
	var right := 0.0
	for r in t.opened("one two three", FACE, 10.0, Vector2(5, 0), natural + 4.0, 0.5):
		for p in r:
			right = maxf(right, p.x)
	var last := t.line("three", FACE, 10.0)
	_ok(absf(right - (5.0 + natural + 4.0 - (last.advance - last.ink.end.x))) < 0.2, "a line opened reaches its measure")
	_ok(t.opened("one two three", FACE, 10.0, Vector2.ZERO, natural + 40.0, 0.5).is_empty(),
		"control: one that would open too far is not")
	print("outline_type_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _ragged(t: OutlineType, lines: PackedStringArray) -> float:
	var out := 0.0
	for i in lines.size() - 1:
		out += pow(150.0 - t.line(lines[i], FACE, 10.0).advance, 2.0)
	return out
