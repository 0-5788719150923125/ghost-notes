extends "res://tests/unit_ok_case.gd"

## note_merge_unit - one text changed on two machines made one again ([NoteMerge]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=note_merge_unit`)
##
## What one side alone changed is taken; where both changed the same part this side's stands and the other's is handed back, never
## dropped (the control: with nothing in common changed, nothing is handed back). A script comes apart and together byte for byte.

const HEAD := "---\ntitle: The Kettle\nghost:\n  table:\n    seed: %d\n---\n\n%s\n"
const SCRIPT := "<!-- table: begin -->\n\nHello.\n\n<!-- table: work 1 -->\n\n<!-- speaker: Bea -->\nOne.\n\n<!-- table: work 2 -->\n\nTwo.\n"


func _initialize() -> void:
	var base := HEAD % [1, "Words."]
	var one := NoteMerge.note(base, HEAD % [2, "Words."], HEAD % [1, "Other words."])
	_ok(one["text"] == HEAD % [2, "Other words."] and one["left"] == "", "settings changed here and words there are both taken")
	one = NoteMerge.note(base, HEAD % [1, "Mine."], HEAD % [1, "Theirs."])
	_ok(one["text"] == HEAD % [1, "Mine."] and one["left"] == "Theirs.",
		"words changed on both sides: ours stand, theirs are handed back")
	one = NoteMerge.note(base, HEAD % [1, "Same."], HEAD % [2, "Same."])
	_ok(one["text"] == HEAD % [2, "Same."] and one["left"] == "", "the same words on both sides are no clash")
	one = NoteMerge.note("Plain.\n", "Plain.\n", "")
	_ok(one["text"] == "" and one["left"] == "", "a note emptied there alone is empty")

	var parts := NoteMerge.passages(SCRIPT, "table")
	_ok(parts.size() == 4 and NoteMerge.put_together(parts) == SCRIPT, "a script comes apart at its marks and together the same")
	var theirs := NoteMerge.with_passage(SCRIPT, "table", 2, "<!-- speaker: Bea -->\nUno.")
	_ok(theirs == SCRIPT.replace("One.", "Uno."), "a passage written keeps every byte round it")
	var ours := SCRIPT.replace("Two.", "Dos.")
	one = NoteMerge.script(SCRIPT, ours, theirs, "table")
	_ok(one["text"] == SCRIPT.replace("One.", "Uno.").replace("Two.", "Dos.") and one["left"] == "",
		"two passages, one a side, are both taken")
	one = NoteMerge.script(SCRIPT, SCRIPT.replace("One.", "Eins."), theirs, "table")
	_ok(one["text"] == SCRIPT.replace("One.", "Eins.") and String(one["left"]).contains("Uno."),
		"one passage on both sides: ours stands")
	one = NoteMerge.script(SCRIPT, "<!-- table: begin -->\n\nNew.\n", theirs, "table")
	_ok(one["text"] == "<!-- table: begin -->\n\nNew.\n" and String(one["left"]).contains("Uno.")
		and not String(one["left"]).contains("Two."),
		"an episode made again stands, the passage changed there handed back alone")
	_ok(NoteMerge.changed(SCRIPT, theirs, "table") == "<!-- speaker: Bea -->\nUno.", "what was changed is told from what was not")

	for good: String in ["plain", "a <!-- quiet --> b <!-- /x -->", "1 > 0"]:
		_ok(NoteMerge.wrong_in(good, "table").is_empty(), "\"%s\" is whole" % good)
	for bad: String in ["a <!-- quiet", "quiet --> b", "<!-- a <!-- b -->", "x\n<!-- table: work 3 -->\ny"]:
		_ok(not NoteMerge.wrong_in(bad, "table").is_empty(), "\"%s\" is refused" % bad.c_escape())
	quit(1 if _fails > 0 else 0)
