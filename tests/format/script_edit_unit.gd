extends "res://tests/unit_ok_case.gd"

## script_edit_unit - a script of moves as a person reads it ([ScriptEdit]), by moves of the test's own: a tour of a garden, whose
## stops are the show's and whose sights are what happened on it. It holds:
##
## - a mark's line says what it is and whether it may be reworded, by its move's row (control: a plain line says nothing);
## - what happened is said after its mark's bar, and a mark with nothing to say stays bare;
## - a script is walked a turn at a time, who speaks carried on, each turn's marks beside its words;
## - parted at its moves alone, what only happened stays among the words (control: parted at every mark, it does not).
##
##   a unit of tests/format/format_units_check.gd (`-- --only=script_edit_unit`)

const GARDEN := {"label": "A garden's", "blurb": "A walk through a garden.", "mark": "walk", "thing": "stop",
	"said": "table/show.mark_said_", "moves": {
	"stop": {"about": "they stop at a bed", "names": "thing"},
	"picture": {"about": "a drawing is held up", "names": "event", "view": "page", "reworded": true},
	"move": {"about": "somebody walks on", "names": "event", "view": "glance"}}}


func _init() -> void:
	var by := MarkedScript.new(Moves.new(GARDEN))
	MarkedScript._read["garden"] = by
	var script := "<!-- walk: stop 1 -->\n\n<!-- speaker: Ana -->\nRoses.\n\n<!-- walk: picture 4 -->\n\nAnd <!-- act: point --> thorns.\n\n<!-- walk: move 5 -->\n\n<!-- walk: stop 2 -->\n\nFerns."
	_ok(ScriptEdit.line_said("garden", "<!-- walk: picture 4 | A rose: red -->").contains("may be changed")
		and ScriptEdit.line_said("garden", "<!-- walk: move 5 -->").contains("stands")
			and ScriptEdit.line_said("garden", "Roses.").is_empty(),
		"a mark's line says whether it may be reworded")
	var read := ScriptEdit.read_as("garden", script, [{"id": 4, "kind": "picture", "name": "A rose", "looks": "red --> deep"},
		{"id": 5, "kind": "move", "figure": "Ana", "to": "the pond"}])
	_ok(read.contains("<!-- walk: picture 4 | A rose: red  deep -->") and read.contains("| Ana walks to the pond -->")
		and read.contains("<!-- walk: stop 1 -->"), "what happened is said after its bar: %s" % read.get_slice("\n\n", 2))
	var turns := by.turns(script)
	_ok(turns[3]["who"] == "Ana" and String(turns[3]["text"]).ends_with("thorns.") and turns[2]["marks"] == [["picture", 4]],
		"a turn at a time, who speaks carried on")
	var stops := by.split(script, true)
	_ok(stops.size() == 3 and String(stops[1]["text"]).contains("walk: picture 4") and by.split(script).size() == 5,
		"parted at its moves alone (control: at every mark)")
	var moves: Array = [{"kind": "stop", "stop": 1, "say": "a"}, {"kind": "stop", "stop": 2, "say": "b"}]
	var mute := ScriptEdit.joined("garden", moves, null, false, [], [1.0, 1.2])
	var read_of := by.parse(mute)
	_ok(mute.count("quiet: 33.0") == 2 and (read_of.get("spoken", []) as Array).is_empty()
		and String(read_of.get("speakable", "")).count("action-hold: 33") == 2,
		"nobody speaks: its moves share its length in silence: %s" % mute.replace("\n", " "))
	print("script_edit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
