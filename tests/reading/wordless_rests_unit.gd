extends "res://tests/unit_ok_case.gd"

## A rest written where no word follows in its passage ([method ReadingPlan.passages]): a unit of
## tests/reading/reading_units_check.gd (`-- --only=wordless_rests_unit`)
##
## - a hesitation on a line of its own before a cue is the first thing the next passage's speaker does: a rest before their
##   first word, as long as it was written, a bare one as long as its own passage's voice rests (control: no passage is kept for
##   the rests alone);
## - rests in a row of wordless passages all wait for the next word, in order; a passage's own rests come after them;
## - a silence (`quiet`, an action's hold) carried on stays one, never a hesitation a delivery may stretch.


func _init() -> void:
	var hold := TextNorm.HOLD_MARK
	var body := "<!-- quiet: 9 -->\n\n<!-- hesitation: 30 -->\n\n<!-- speaker: Scrooge -->\nGhost of the Future, I fear you.\n"
	var kept := ReadingPlan.passages(body, "", {"reader": "Narrator"})
	_ok(kept.size() == 1, "control: no passage is kept for the rests alone: %d" % kept.size())
	var first: Dictionary = kept[0] if not kept.is_empty() else {}
	_ok(String(first.get("speaker", "")) == "Scrooge" and String(first.get("text", "")).begins_with(hold)
		and (first.get("holds", []) as Array) == [30.0],
		"the rest before a cue is the next speaker's, before their first word: %s %s" % [first.get("text"), first.get("holds")])
	var row := "<!-- hesitation -->\n\n<!-- speaker: Bo -->\n<!-- hesitation: 2 -->\n\n<!-- speaker: Ann -->\n<!-- hesitation: 1 -->Hello.\n"
	var two := ReadingPlan.passages(row, "", {"reader": "Narrator", "bare_of": {"Narrator": 0.7, "Ann": 5.0}})
	var holds: Array = (two[0] as Dictionary).get("holds", []) if not two.is_empty() else []
	_ok(two.size() == 1 and holds.size() == 3 and is_equal_approx(float(holds[0]), 0.7) and is_equal_approx(float(holds[1]), 2.0)
		and is_equal_approx(float(holds[2]), 1.0),
		"wordless rests wait in order, a bare one its own voice's length, then the passage's own: %s" % [holds])
	var kinds := ReadingPlan.rests_in("<!-- action-hold: 9 --> <!-- note --> <!-- hesitation --> <!-- hesitation: 0 -->", 0.5)
	_ok(kinds == "<!-- action-hold: 9 --><!-- hesitation: 0.500 -->", "a silence carried stays one, a bare rest its length: %s"
		% kinds)
	var quiet := ReadingPlan.passages(Manuscript.voice_marks("<!-- quiet: 9 -->\n\n<!-- speaker: Ann -->\nHello.\n"), "",
		{"reader": "Narrator"})
	_ok(quiet.size() == 1 and (quiet[0]["holds"] as Array) == [9.0], "a quiet before the first cue opens the reading: %s"
		% [quiet[0]["holds"] if not quiet.is_empty() else null])
	print("wordless_rests_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
