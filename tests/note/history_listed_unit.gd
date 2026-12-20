extends "res://tests/unit_ok_case.gd"

## history_listed_unit - what a machine says it has now ([HistoryListed]), written and read back.
##
##   a unit of tests/note/note_units_check.gd (`-- --only=history_listed_unit`)
##
## Episodes are listed by their plan's title, one with only a direction with none, newest first; THE CONTROL: a folder with
## neither, and one that is no seed, are not. Two machines' lists are one, each thing once.

const ROOT := "user://history_listed_unit"


func _initialize() -> void:
	Files.remove_tree(ROOT)
	Files.write_text(ROOT + "/show/5/plan.json", "{\"episode_title\": \"The Mill\"}")
	Files.write_text(ROOT + "/show/9/direction.md", "Boil it.\n")
	Files.write_text(ROOT + "/show/7/draw.json", "{}")
	Files.write_text(ROOT + "/show/notes/plan.json", "{}")
	var one := HistoryListed.of_world({"a-1": 20000}, ProjectSettings.globalize_path(ROOT)).get_string_from_utf8()
	var got := HistoryListed.joined([one])
	var made: Array = got["episodes"]["show"]
	_ok(got["notes"] == {"a-1": 20000} and made.size() == 2 and made.has([5, "The Mill"]) and made.has([9, ""]),
		"a machine's notes and episodes are said (%s)" % str(got))
	var both := HistoryListed.joined([one,
		"{\"notes\": {\"a-1\": 20003, \"b-2\": 1}, \"episodes\": {\"show\": [[5, \"The Mill\"], [6, \"New\"]]}}", "no list"])
	_ok(both["notes"] == {"a-1": 20003, "b-2": 1} and (both["episodes"]["show"] as Array).size() == 3,
		"two machines' lists are one")
	Files.remove_tree(ROOT)
	quit(1 if _fails > 0 else 0)
