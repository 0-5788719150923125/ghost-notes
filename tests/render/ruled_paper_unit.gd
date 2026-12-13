extends "res://tests/unit_ok_case.gd"

## ruled_paper_unit - what is printed on a sheet before anyone writes on it ([RuledPaper]): a ledger of three columns.
##
## - Its rules run from the first to the foot, even, the first as heavy as the row says (control: where it says nothing, like the
##   rest), then the lines down it. None is printed past the foot.
## - A sheet with only margins has no rules but the one its foot allows.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=ruled_paper_unit`)

const LEDGER := {"first": 100.0, "every": 25.0, "last": 400.0, "wide": 1.0, "first_wide": 4.0,
	"margins": [{"at": 60.0, "wide": 3.0}, {"at": 300.0, "wide": 1.0}, {"at": 420.0}]}


func _init() -> void:
	var lines := RuledPaper.lines(LEDGER)
	var across := lines.filter(func(l: RuledPaper.Line) -> bool: return not l.down)
	var down := lines.filter(func(l: RuledPaper.Line) -> bool: return l.down)
	var at := across.map(func(l: RuledPaper.Line) -> float: return l.at)
	_ok(across.size() == 13 and at[0] == 100.0 and at[-1] == 400.0 and at[1] - at[0] == 25.0,
		"rules from the first to the foot (%s)" % [at])
	_ok(across[0].wide == 4.0 and across[1].wide == 1.0, "the first as heavy as it says")
	var plain := LEDGER.duplicate()
	plain.erase("first_wide")
	_ok(RuledPaper.lines(plain)[0].wide == 1.0, "control: where it says nothing, like the rest")
	_ok(down.map(func(l: RuledPaper.Line) -> Vector2: return Vector2(l.at, l.wide)) == [Vector2(60, 3), Vector2(300, 1), Vector2(420, 2)],
		"the lines down it")
	_ok(RuledPaper.lines({"first": 500.0, "every": 10.0, "last": 400.0}).is_empty(), "none past the foot")
	quit(0 if _fails == 0 else 1)
