extends "res://tests/unit_ok_case.gd"

## small_screen_unit - what a small screen says in each of its modes ([SmallScreen]), on a pager: two lines and a thread of its
## own size. It holds:
##
## - its row reads, and a line says its words and what it is told, standing where its row says;
## - asleep in a mode it does not have, and with nothing up until it is told what a mode needs (control: told, it is up);
## - a thread has theirs at the left and ours at the right, a cursor on one being typed and none once it is sent, the latest lines
##   kept and the newest at the foot (control: a screen with room for more keeps the first too).
##
##     a unit of tests/world/world_units_check.gd (`-- --only=small_screen_unit`)

const PAGER := {"label": "Pager", "blurb": "A pager's strip.", "face": "phone_screen", "span": [120, 40], "margin": 4,
	"modes": {"page": {"needs": "number", "lines": [{"says": "CALL", "tells": "number", "y": 16, "size": 12, "lean": 0}]},
		"log": {"ruled": true, "lines": [{"tells": "who", "y": 8, "size": 10}],
			"thread": {"top": 20, "line": 10, "rows": 3, "size": 8, "cursor": "|"}}}}


func _init() -> void:
	_ok(Schema.problems(PAGER, SmallScreen.SCHEMA, "row").is_empty(), "the pager's row reads (%s)"
		% [Schema.problems(PAGER, SmallScreen.SCHEMA, "row")])
	var s := SmallScreen.new(PAGER)
	var paged := s.filling("page", {"number": "555 0142"})
	_ok(paged == {"awake": 1.0, "ruled": 0.0,
		"rows": [{"said": "CALL 555 0142", "x": 4.0, "y": 16.0, "px": 12.0, "middle": 0.0, "room": 0.0}]},
		"a line says what it is told where its row puts it (%s)" % [paged])
	_ok((s.filling("page", {})["rows"] as Array).is_empty() and float(s.filling("page", {})["awake"]) == 1.0
		and float(s.filling("snooze", {"number": "1"})["awake"]) == 0.0,
		"nothing is up until it is told, and it sleeps in a mode it does not have")
	var said: Array = [SmallScreen.Message.new(false, "out", true), SmallScreen.Message.new(false, "where", true),
		SmallScreen.Message.new(true, "her", false)]
	var rows := s.rows("log", {"who": "DESK", "thread": said})
	var foot: Dictionary = rows[rows.size() - 2]
	_ok(rows.size() == 4 and String(rows[0]["said"]) == "DESK" and String(foot["said"]) == "her|" and float(foot["middle"]) == 1.0
		and is_equal_approx(float(rows[1]["y"]), 20.0) and is_equal_approx(float(rows[3]["y"]), 40.0)
		and not rows.any(func(r: Dictionary) -> bool: return String(r["said"]) == "out"),
		"a thread keeps its latest, ours at the right with a cursor as it is typed (%s)" % [rows])
	(said[2] as SmallScreen.Message).sent = true
	var tall: Dictionary = PAGER.duplicate(true)
	tall["modes"]["log"]["thread"]["rows"] = 12
	var all := SmallScreen.new(tall).rows("log", {"who": "DESK", "thread": said}).map(func(r: Dictionary) -> String: return String(r["said"]))
	_ok(all.has("out") and all.has("her") and not all.has("her|"),
		"control: with room the first stays, and one sent has no cursor (%s)" % [all])
	print("small_screen_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
