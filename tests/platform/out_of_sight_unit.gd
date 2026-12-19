extends "res://tests/unit_ok_case.gd"

## A window kept out of sight (src/platform/out_of_sight.gd): a unit of tests/platform/platform_units_check.gd
## (`-- --only=out_of_sight_unit`)
##
## - What KWin is told names one process and no other, hidden and shown.
## - A script is run by `start`, never by its number (control: the line that loads it is there), and what hid a window is ended
##   before it is shown.
## - A folder with a quote in its name stays one word of the shell's.


func _init() -> void:
	_ok((OutOfSight.HIDE % 41).contains("const pid = 41;"), "what hides a window names its process")
	var shown := OutOfSight.SHOW % [41, 40, 7, 9]
	_ok(shown.contains("w.pid === 41") and shown.contains("o.pid === 40") and shown.contains("{x: 7, y: 9,"),
		"what shows it names it, the one before and where")
	var line := OutOfSight.commands("/tmp/a b/show.js", "new", "old")
	_ok(line.contains("loadScript ss '/tmp/a b/show.js' new"), "THE CONTROL: the script is loaded")
	_ok(line.contains("Scripting start") and not line.contains("/Scripting/Script"), "it is run by start, never by number")
	_ok(line.find("unloadScript s old") >= 0 and line.find("unloadScript") < line.find("loadScript ss"), "the other ends first")
	_ok(OutOfSight.commands("/tmp/it's/a.js", "n", "").contains("'/tmp/it'\\''s/a.js'"), "a quote in a folder stays in its word")
	quit(1 if _fails > 0 else 0)
