extends "res://tests/unit_ok_case.gd"

## formula_unit - the one notation for arithmetic in data and in what agents write ([code]src/core/formula.gd[/code]). No
## renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=formula_unit`)
##
## - Compiled once, run many times: operators bind as arithmetic does (`^` right to left, a minus before a number), the names
##   handed and the constants are read, the functions it lists are called with their counts, and the smoother step is still at
##   both ends (control: the same text with its parentheses moved gives another number).
## - What it does not know is refused with why: a name it was not handed, a function it has not, a call with the wrong count,
##   an empty text, and more pieces than it allows; a handed name that is a constant, which would never be read (control: the
##   same formula under another name compiles).
## - A result that is no finite number is 0.
## - The names a text reads are listed once each, in the order met, never its constants or the functions it calls (control: a
##   text calling a function names nothing).


func _initialize() -> void:
	print("formula_unit")
	_runs()
	_refuses()
	quit(1 if _fails > 0 else 0)


func _value(text: String, names: Dictionary = {}) -> float:
	var got := Formula.compile(text, PackedStringArray(names.keys()))
	return Formula.run(got["code"], names) if bool(got["ok"]) else NAN


func _runs() -> void:
	_ok(is_equal_approx(_value("1 + 2 * 3"), 7.0) and is_equal_approx(_value("2 ^ 3 ^ 2"), 512.0)
		and is_equal_approx(_value("-2 ^ 2"), -4.0), "operators bind as arithmetic does")
	_ok(not is_equal_approx(_value("(1 + 2) * 3"), _value("1 + 2 * 3")), "CONTROL: parentheses moved give another number")
	_ok(is_equal_approx(_value("w * 0.5 + h", {"w": 4.0, "h": 1.0}), 3.0) and is_equal_approx(_value("tau / 2"), PI),
		"the names handed and the constants are read")
	_ok(is_equal_approx(_value("max(2, clamp(9, 0, 5))"), 5.0) and is_equal_approx(_value("ease(0)"), 0.0)
		and is_equal_approx(_value("ease(1)"), 1.0) and is_equal_approx(_value("ease(0.5)"), 0.5)
		and _value("ease(0.1)") < 0.1 * 0.5, "the functions are called; the smoother step is still at both ends")
	_ok(_value("1 / 0") == 0.0 and _value("sqrt(-1)") == 0.0, "a result that is no finite number is 0")
	_ok(Formula.names_in("f * pitch + sin(t * tau) - f") == PackedStringArray(["f", "pitch", "t"]),
		"the names a text reads, once each, in order")
	_ok(Formula.names_in("sin(pi)").is_empty(), "control: a text calling a function with a constant names nothing")


func _refuses() -> void:
	var bad := {"h * 2": "not a name", "wobble(1)": "not a function", "max(1)": "takes 2", "": "empty", "1 +": "ends"}
	var let_through := []
	for text: String in bad:
		var got := Formula.compile(text, PackedStringArray(["w"]))
		if bool(got["ok"]) or String(got["error"]).is_empty() or not String(got["error"]).contains(String(bad[text])):
			let_through.append(text)
	var long := " + ".join(PackedStringArray(range(Formula.MAX_TOKENS).map(func(_i: int) -> String: return "1")))
	_ok(let_through.is_empty() and not bool(Formula.compile(long, PackedStringArray())["ok"]),
		"what it does not know is refused with why (%s)" % ", ".join(let_through))
	var hidden := Formula.compile("e * 2", PackedStringArray(["e"]))
	_ok(not bool(hidden["ok"]) and String(hidden["error"]).contains("\"e\""),
		"a handed name that is a constant is refused, naming it (%s)" % String(hidden["error"]))
	_ok(bool(Formula.compile("oval * 2", PackedStringArray(["oval"]))["ok"]),
		"control: the same formula under another name compiles")
