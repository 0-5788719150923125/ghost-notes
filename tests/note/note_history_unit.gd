extends "res://tests/unit_ok_case.gd"

## note_history_unit - A note's every saved state, to go back to ([NoteHistory]; the Body card's Restore).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=note_history_unit`)
##
## In a folder of its own: a note's text kept with its moment; a setting changed said by its place and its two values,
## the words by how many more; newest first, each read back as it was; the newest kept, the oldest gone past the
## bound. Control: the same text written again is kept once. A save whose change another store holds as steps is marked
## `quiet` (the control: one with its words changed too is not).

const ROOT := "user://note_history_unit"


func _initialize() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	Files.remove_tree(dir)
	var t1 := FrontMatter.put_block("One two three.\n", {"look": {"vignette": 0.4}})
	var t2 := FrontMatter.put_block("One two three.\n", {"look": {"vignette": 0.35}})
	var t3 := FrontMatter.put_block("One two three four five.\n", {"look": {"vignette": 0.35}})
	_ok(NoteHistory.record(dir, t1).is_empty() and NoteHistory.entries(dir).size() == 1, "a note's text is kept")
	NoteHistory.record(dir, t1)
	_ok(NoteHistory.entries(dir).size() == 1, "the control: the same text written again is kept once")
	NoteHistory.record(dir, t2)
	NoteHistory.record(dir, t3)
	var all := NoteHistory.entries(dir)
	_ok(all.size() == 3 and String(all[1]["said"]).contains("look.vignette 0.4 → 0.35"),
		"a setting changed is said by its place and its two values: %s" % String(all[1]["said"]) if all.size() > 1 else "?")
	_ok(String(all[0]["said"]).contains("the words, 2 more"), "the words changed are said by how many more: %s"
		% String(all[0]["said"]))
	_ok(float(all[0]["at"]) >= float(all[2]["at"]) and NoteHistory.text_of(dir, all[2]) == t1 and NoteHistory.text_of(dir, all[1])
		== t2
		and NoteHistory.text_of(dir, all[0]) == t3,
			"newest first, each read back as it was - one file each, however close together")
	NoteHistory.record(dir, t1, 3)
	var after := NoteHistory.entries(dir)
	_ok(after.size() == 3 and NoteHistory.text_of(dir, after[0]) == t1
		and not FileAccess.file_exists(dir.path_join(String(all[2]["file"]))),
		"the newest kept, the oldest gone past the bound (%d)" % after.size())
	var t4 := FrontMatter.put_block("One two three.\n", {"look": {"noir": 0.4}})
	var t5 := FrontMatter.put_block("One two three six.\n", {"look": {"noir": 0.2}})
	NoteHistory.record(dir, t4, 3, Things.held_alone)
	NoteHistory.record(dir, t5, 3, Things.held_alone)
	var marked := NoteHistory.entries(dir)
	_ok(bool((marked[1] as Dictionary).get("quiet", false)) and not bool((marked[0] as Dictionary).get("quiet", false)),
		"a save of the store's change alone is marked quiet, and the control - its words changed too - is not")
	Files.remove_tree(dir)
	if _fails == 0:
		print("note_history_unit: ALL OK")
		quit(0)
		return
	print("note_history_unit: %d FAILED" % _fails)
	quit(1)
