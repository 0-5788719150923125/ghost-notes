extends "res://tests/unit_ok_case.gd"

## text_grid_unit - a grid of letters played from events ([TextGrid]), on a pager's two lines (tests/fixtures/grids/pager.json):
## no terminal in it. No renderer.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=text_grid_unit`)
##
## - THE PAGER SHOWS ITS LAST TWO MESSAGES: three printed, the first has scrolled off the top and the newest is at the bottom
##   (CONTROL: with two printed nothing has scrolled, the first still on top).
## - A MESSAGE TYPED COMES A KEY AT A TIME: halfway through its keys half of it is on the bottom line, after its last all of it;
##   a run of characters typed whole comes whole from its first key.
## - A ROW RETYPED keeps what it shares with the new words at each end: midway the old middle is backspaced, at its end the
##   new row stands; a print's run of dots before a pause fills over the pause as the pager's `fill` row says, its last dot
##   down before the pause ends (CONTROL: with no `fill` row the dots come whole at once).
## - SWAPPED AND CLEARED: a swap puts its lines whole; a clear empties the region; an event not begun changes nothing.
## - EVERY ROW IS CUT AT THE GRID'S WIDTH and set in from the left by its shift.

var _grid: Dictionary


func _initialize() -> void:
	print("text_grid_unit")
	_grid = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/grids/pager.json"))
	_ok(Schema.problems(_grid, TextGrid.SCHEMA, "pager").is_empty(), "the pager is a grid (%s)"
		% str(Schema.problems(_grid, TextGrid.SCHEMA, "pager")))
	var ev: Array = [_print(0.0, "CALL HOME"), _print(1.0, "MEET AT 6"), _print(2.0, "BRING KEYS")]
	var two := TextGrid.lines(_grid, TextGrid.at(_grid, ev, 1.5))
	var three := TextGrid.lines(_grid, TextGrid.at(_grid, ev, 2.5))
	_ok(two[0] == "CALL HOME" and two[1] == "MEET AT 6", "control: two printed, nothing has scrolled (%s)" % str(two))
	_ok(three[0] == "MEET AT 6" and three[1] == "BRING KEYS", "three printed, the first has scrolled off (%s)" % str(three))

	var text := "RUNNING LATE"
	var times := PackedFloat32Array()
	for c in text.length():
		times.append(3.0 + 0.1 * float(c + 1))
	var typing: Array = ev + [{"op": "type", "t": 3.0, "region": "messages", "text": text, "times": times}]
	var half := TextGrid.lines(_grid, TextGrid.at(_grid, typing, 3.0 + 0.1 * 6.0 + 0.01))
	var all := TextGrid.lines(_grid, TextGrid.at(_grid, typing, 5.0))
	_ok(half[1] == "RUNNIN" and all[1] == "RUNNING LATE" and all[0] == "BRING KEYS",
		"typed a key at a time: halfway %s, after its last %s" % [half[1], all[1]])
	var hidden := func(code: int) -> bool: return code == "#".unicode_at(0)
	var run := TextGrid.typed_n(PackedFloat32Array([1.0, 2.0, 3.0, 4.0, 5.0]), 2.5, "AB###", hidden)
	var plain := TextGrid.typed_n(PackedFloat32Array([1.0, 2.0, 3.0, 4.0, 5.0]), 3.5, "AB###", Callable())
	_ok(run == 2 and TextGrid.typed_n(PackedFloat32Array([1.0, 2.0, 3.0, 4.0, 5.0]), 3.5, "AB###", hidden) == 5
		and plain == 3, "a joined run comes whole from its first key (%d, %d; plain %d)" % [run, 5, plain])

	var re := TextGrid.retyped("messages", 0, "MEET AT 6", "MEET AT 7:30", 0.0, 0.1, 20.0, 0.1, 0.0, 1)
	var rows := PackedStringArray(["MEET AT 6"])
	var gone := TextGrid.step(rows, re, 0.1 + 1.0 / 20.0 + 0.001)
	var back_to := TextGrid.step(rows, re, TextGrid.end_of(re))
	_ok(int(re["p"]) == 8 and gone[0] == "MEET AT " and back_to[0] == "MEET AT 7:30" and not TextGrid.done(re, 0.2)
		and TextGrid.done(re, TextGrid.end_of(re)), "a row retyped: backspaced to %s, then %s" % [gone[0], back_to[0]])
	var segs := TextGrid.filled("SENDING....", 7, 0.0, 2.0, 5, _grid["fill"])
	var bar := {"op": "print", "t": 0.0, "region": "messages", "text": "SENDING....", "segs": segs}
	var start := String(TextGrid.step(PackedStringArray(), bar, 0.0)[0])
	var end := String(TextGrid.step(PackedStringArray(), bar, 2.0)[0])
	_ok(start == "SENDING" and end == "SENDING...." and float((segs.back() as Array)[1]) < 2.0,
		"the dots fill over the pause: %s, then %s by %.2f s" % [start, end, float((segs.back() as Array)[1])])
	_ok(TextGrid.filled("SENDING....", 7, 0.0, 2.0, 5).size() == 1,
		"control: with no fill row the dots come whole at once")

	var swapped := TextGrid.at(_grid, ev + [{"op": "swap", "t": 4.0, "region": "messages",
		"lines": PackedStringArray(["NEW", "PAGE"])}], 4.0)
	var cleared := TextGrid.at(_grid, ev + [{"op": "clear", "t": 4.0, "region": "messages"}], 4.0)
	var before := TextGrid.at(_grid, ev + [{"op": "clear", "t": 4.0, "region": "messages"}], 3.9)
	_ok((swapped["messages"] as PackedStringArray) == PackedStringArray(["NEW", "PAGE"])
		and (cleared["messages"] as PackedStringArray).is_empty()
		and (before["messages"] as PackedStringArray).size() == 3,
		"a swap puts its lines, a clear empties, an event not begun changes nothing")
	var wide := TextGrid.lines(_grid, {"messages": PackedStringArray(["A MESSAGE FAR TOO LONG"])}, 2)
	_ok(wide[0] == "  A MESSAGE FAR " and wide[1].is_empty(),
		"a row is cut at the grid's width, set in by its shift (%s)" % wide[0])
	quit(1 if _fails > 0 else 0)


func _print(t: float, text: String) -> Dictionary:
	return {"op": "print", "t": t, "region": "messages", "text": text, "segs": [[text.length(), 0.0]]}
