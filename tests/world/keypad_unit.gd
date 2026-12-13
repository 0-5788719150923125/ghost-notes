extends "res://tests/unit_ok_case.gd"

## keypad_unit - text keyed in on a pad ([Keypad]), on the phone's and on a keyboard with a key to a letter: a letter takes as
## many presses as its place on its key, so a word of third letters lands unevenly beside one of first letters (the control: on
## the keyboard they take the same on average); keys land in order inside the keying, the same each time; a long text is keyed
## faster, never past the most.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=keypad_unit`)

const BOARD := {"label": "Keyboard", "blurb": "A key to a letter.", "rate": 9.0, "most": 600.0, "uneven": [1.0, 1.0]}


func _init() -> void:
	_ok(Schema.problems(BOARD, Keypad.SCHEMA, "row").is_empty(), "the keyboard's row reads")
	var phone := Keypad.new(Data.read("keypads", "phone"))
	var board := Keypad.new(BOARD)
	_ok(phone.presses("a") == 1 and phone.presses("S") == 4 and phone.presses("z") == 4 and phone.presses(" ") == 1
		and board.presses("s") == 1,
		"a letter takes as many presses as its place on its key")
	var text := "aaaaaaaaaacccccccccc"
	var a := phone.times(text)
	var b := board.times(text)
	_ok(a[9] < 0.45 and absf(b[9] - 0.475) < 1e-4,
		"letters far along their keys take longer (%.2f; the control, a keyboard, %.3f)" % [a[9], b[9]])
	var up := a[0] > 0.0 and a[19] < 1.0
	for i in range(1, a.size()):
		up = up and a[i] > a[i - 1]
	_ok(up and a == phone.times(text), "they land in order inside the keying, the same each time")
	_ok(is_equal_approx(phone.secs("seven c"), 2.0) and phone.secs("x".repeat(500)) == 18.0 and phone.times("").is_empty(),
		"a long text is keyed no longer than the most")
	print("keypad_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
