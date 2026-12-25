extends "res://tests/unit_ok_case.gd"

## shaped_by_unit - the numbers in the code a card shows grayed ([ShapedBy], data/shaping/).
##
##   a unit of tests/core/core_units_check.gd (`-- --only=shaped_by_unit`)
##
## - EVERY ROW OF EVERY FILE FINDS ITS NUMBER in the code or the data file it names (control: a constant that is gone does not),
##   and is called something its column has room for;
## - the number shown is the one that stands there, a share as a percent and a length a true one, by the place's scale;
## - only what acts is shown: a row whose `where` is not so is left out, and a group with none left (control: made so, it is
##   there);
## - nothing is shown of nothing.

## The longest name a form's label column shows whole.
const ROOM := 15


func _init() -> void:
	_files()
	_reads()
	_where()
	quit(1 if _fails > 0 else 0)


func _files() -> void:
	var lost := PackedStringArray()
	var wide := PackedStringArray()
	var n := 0
	for card in Data.keys("shaping"):
		for g: Dictionary in Data.read("shaping", card)["groups"]:
			for row: Dictionary in g["rows"]:
				n += 1
				if String(row["label"]).length() > ROOM:
					wide.append(row["label"])
				if ShapedBy.value(row) == null:
					lost.append("%s: %s" % [card, ShapedBy.source(row)])
	_ok(n > 10 and lost.is_empty(), "every number is where its file says (%d, lost: %s)" % [n, ", ".join(lost)])
	_ok(wide.is_empty(), "...and its name fits its column (too long: %s)" % ", ".join(wide))
	_ok(ShapedBy.value({"const": "CutBlocks.GONE"}) == null and ShapedBy.value({"const": "CutBlocks.HOLES", "at": [5, 0]}) == null
		and ShapedBy.value({"const": "CutBlocks.HOLES"}) == null
		and ShapedBy.value({"const": "NoSuchClass.GULLY"}) == null, "one that is gone, or is no number, is none")


func _reads() -> void:
	_ok(ShapedBy.value({"const": "CutBlocks.HOLES", "at": [1.0, 0.0]}) == CutBlocks.HOLES[1][0]
		and ShapedBy.value({"const": "CutBlocks.ROUND", "at": [1.0]}) == CutBlocks.ROUND.y
		and ShapedBy.value({"data": "tiers/land", "at": ["draws", 0.0, "until"]})
			== Data.read("tiers", "land")["draws"][0]["until"],
		"a number inside a list, a vector and a data file")
	_ok(ShapedBy.words(0.025, {"as": "share", "of": "of it"}) == "2.5% of it" and ShapedBy.words(250.0, {"as": "cm"}, 0.2)
		== "50 cm"
		and ShapedBy.words(0.04, {"as": "m"}, 100.0) == "4 m" and ShapedBy.words(240000, {"of": "copies"}) == "240,000 copies",
		"a share, a true length and a plain number, as they are read")


func _where() -> void:
	var said := {"groups": [
		{"key": "a", "label": "A", "where": {"land.shape": "set"}, "rows": [
			{"label": "Cut", "blurb": "It cuts.", "const": "CutBlocks.GULLY", "as": "share", "where": {"land.shape": "blocks"}},
			{"label": "Level", "blurb": "It levels.", "const": "CutBlocks.GULLY", "where": {"land.flat": "unset"}}]},
		{"key": "b", "label": "B", "rows": [
			{"label": "Far", "blurb": "Far off.", "const": "Tiles.ACROSS", "as": "cm",
				"where": {"tiles": 6, "rows.*.use": "scatter"}}]}]}
	var none := ShapedBy.of(said, {"tiles": 5, "rows": [{"use": "scatter"}]})
	var far := ShapedBy.of(said, {"tiles": 6, "rows": [{"use": "one"}, {"use": "scatter"}]})
	var other := ShapedBy.of(said, {"tiles": 6, "rows": [{"use": "one"}]})
	_ok(none.is_empty() and other.is_empty() and far.size() == 1 and far[0].values.values() == ["2.5 m"],
		"a number acts from so many tiles, where any row is laid so")
	var blocks := ShapedBy.of(said, {"land": {"shape": "blocks", "flat": 0.0}})
	var hills := ShapedBy.of(said, {"land": {"shape": "hills", "flat": 3.0}})
	var both: Array = blocks[0].values.values() if blocks.size() == 1 else []
	_ok(both == ["2%", "0.02"] and hills.is_empty(), "a land's own numbers are shown of that land alone (%s)" % [both])
	_ok(String(blocks[0].rows["row_0"]["blurb"]).contains("CutBlocks.GULLY"), "what it is called in the code is said with it")
	_ok(ShapedBy.used("distributions", {}).is_empty(), "nothing is shown of nothing")
