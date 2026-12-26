extends "res://tests/unit_ok_case.gd"
## A small agent that stands in one spot (src/world/standing_body.gd), a unit of tests/world/world_units_check.gd:
##
## - one of the kind `standing` is a row of the place: one figure at its spot, as tall, turned and lifted as it says, doing its
##   acts (control: a flying agent makes no row, and is no stander);
## - its rows are added to a place's distributions, the place itself untouched (control: none added leaves the same file);
## - the row is one the place takes: no problem said of a file holding it.


func _init() -> void:
	_rows()
	_into()
	quit(0 if _fails == 0 else 1)


const MAN := {"maker": "standing", "name": "Toe Head", "seed": 3, "figure": "toe_man", "does": "fidgets, loiters",
	"x": 0.25, "z": 0.75, "size": 0.03, "turn": 85.0, "lift": 0.005}


func _rows() -> void:
	var rows := StandingBody.rows_of([MAN, {"maker": "wyvern", "name": "W", "seed": 1}])
	_ok(rows.size() == 1, "one row, for the one that stands: %s" % [rows])
	if rows.size() != 1:
		return
	var r: Dictionary = rows[0]
	_ok(r["layout"]["at"] == [0.25, 0.75] and String(r["acts"]["figure"]) == "toe_man"
		and (r["acts"]["does"] as Dictionary).keys() == ["fidgets", "loiters"], "its spot, figure and acts: %s" % [r])
	var law := {}
	for l: Dictionary in r["law"]:
		law[l["name"]] = float(l["formula"])
	_ok(is_equal_approx(law["size"], 0.03) and is_equal_approx(law["turn"], 85.0) and is_equal_approx(law["lift"], 0.005),
		"as tall, turned and lifted as it says: %s" % [law])
	_ok(StandingBody.stands(MAN) and not StandingBody.stands({"maker": "wyvern"}), "control: a flier is no stander")
	_ok(LivingFigures.problems(r["acts"], "row").is_empty(), "its acts are a figure's: %s"
		% [LivingFigures.problems(r["acts"], "row")])


func _into() -> void:
	var file := {"distributions": [{"key": "a"}], "world": {}}
	var rows := StandingBody.rows_of([MAN])
	var got: Dictionary = StandingBody.into(file, rows)
	_ok((got["distributions"] as Array).size() == 2 and (file["distributions"] as Array).size() == 1,
		"its row added, the place untouched")
	_ok(StandingBody.into(file, []) == file, "control: none added leaves the same file")
