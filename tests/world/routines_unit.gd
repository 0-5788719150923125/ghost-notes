extends "res://tests/unit_ok_case.gd"

## THE CONTRACT OF A ROUTINE ([Routines]): every file of data/routines/ is one - held to what it does, told in words, run on a row
## with nothing but its key and where - and a run that names none, or runs on a row that is not there, is said.


func _init() -> void:
	var rows := {"distributions": [{"key": "houses"}, {"key": "carts"}]}
	var all := ", ".join(Data.problems())
	for key in Data.keys("routines"):
		_ok(not all.contains(key), "%s keeps the contract (%s)" % [key, all.left(400)])
		var r := Routines.row(key)
		_ok(Routines.DOES.has(String(r.get("does", ""))) and not String(r.get("blurb", "")).is_empty(), "%s says what it does"
			% key)
	var file := rows.merged({"routines": [{"use": "no such routine", "of": "houses"}]})
	_ok(not Routines.problems(file).is_empty(), "THE CONTROL: a routine there is none of is said")
	file = rows.merged({"routines": [{"use": "lamps_come_on", "of": "nothing"}]})
	_ok(not Routines.problems(file).is_empty(), "a run on a row there is none of is said")
	file = rows.merged({"routines": [{"use": "lamps_come_on", "of": "houses"}, {"use": "great_bells"}]})
	_ok(Routines.problems(file).is_empty(), "a key and where is enough (%s)" % ", ".join(Routines.problems(file)))
	var twice := rows.merged({"routines": [{"use": "great_bells"}, {"use": "great_bells", "with": {"distance": [0.9, 1.0]}}]})
	var both := Routines.runs_of(twice)
	_ok(Routines.problems(twice).is_empty() and both.size() == 2 and both[0].key != both[1].key,
		"a place may have two peals, each its own")
	twice = rows.merged({"routines": [{"use": "lamps_come_on", "of": "houses"}, {"use": "lamps_come_on", "of": "houses"}]})
	_ok(not Routines.problems(twice).is_empty(), "...and a row no routine twice")
	var bells := Routines.bells_of(Routines.runs_of(file), 5)
	_ok(not bells.is_empty() and bells == Routines.bells_of(Routines.runs_of(file), 5), "its bells are the number's")
	quit(0 if _fails == 0 else 1)
