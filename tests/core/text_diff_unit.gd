extends "res://tests/unit_ok_case.gd"

## text_diff_unit - what changed from one text to another, line by line ([TextDiff]), on text made here.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=text_diff_unit`)
##
## The rows told back are the two texts, whole, whatever they are; a line changed is one gone and one put, the words that differ
## marked in each. Controls: a text and itself have no row but the same; two lines with nothing in common have no word marked.


func _initialize() -> void:
	var rows := TextDiff.rows("one\nthe old line here\nthree\nfour", "one\nthe new line here\nthree\nfour\nfive")
	_ok(rows.map(func(r: Dictionary) -> String: return r["kind"]) == ["same", "gone", "put", "same", "same", "put"],
		"a line changed is one gone and one put, a line more one put")
	_ok(rows[1]["marks"] == [Vector2i(4, 7)] and rows[2]["marks"] == [Vector2i(4, 7)],
		"the word that differs is marked in each (%s)"
		% str(rows[1]["marks"]))
	_ok(rows[1]["was"] == 2 and rows[1]["now"] == 0 and rows[5]["now"] == 5, "each line has its number in the text it is of")
	_ok(TextDiff.rows("a\nb", "a\nb").all(func(r: Dictionary) -> bool: return r["kind"] == "same"),
		"THE CONTROL: a text and itself are the same")
	var apart := TextDiff.rows("alpha beta gamma", "one two three four")
	_ok(apart.size() == 2 and (apart[0]["marks"] as Array).is_empty() and (apart[1]["marks"] as Array).is_empty(),
		"THE CONTROL: lines with nothing in common have no word marked")
	var two := TextDiff.rows("a b c d e f g", "a x y d e f g")
	_ok(two[0]["marks"] == [Vector2i(2, 5)], "words changed side by side are one stretch (%s)" % str(two[0]["marks"]))

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var whole := true
	for n in 200:
		var a := _some(rng)
		var b := _some(rng)
		var got := TextDiff.rows(a, b)
		whole = whole and _side(got, "put") == a and _side(got, "gone") == b
	_ok(whole, "without what was put the rows are the first text, without what is gone the second (200 pairs)")
	var tens := PackedStringArray()
	for i in 400:
		tens.append("line %d" % i)
	var moved := TextDiff.rows("\n".join(tens), "\n".join(tens.slice(200) + tens.slice(0, 200)))
	_ok(moved.filter(func(r: Dictionary) -> bool: return r["kind"] == "same").size() == 200, "half a text moved is half of it changed")
	quit(1 if _fails > 0 else 0)


static func _some(rng: RandomNumberGenerator) -> String:
	var out := PackedStringArray()
	for i in rng.randi_range(0, 14):
		out.append(["", "a", "b", "a b", "b a c", "the end"][rng.randi_range(0, 5)])
	return "\n".join(out)


static func _side(rows: Array, without: String) -> String:
	return "\n".join(rows.filter(func(r: Dictionary) -> bool: return r["kind"] != without)
		.map(func(r: Dictionary) -> String: return r["text"]))
