extends "res://tests/unit_case.gd"

## types_unit - what a setting is, by inheritance ([code]src/core/types.gd[/code], [code]data/types.json[/code]). No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=types_unit`)
##
## - Every type in the tree resolves: a control, its parent found, no loop, and each name one type's own, never another name for
##   one (control: a name the tree lacks resolves to nothing).
## - A row inherits what it does not write and keeps what it does: a fraction's bounds and step, a row's own max over them, a
##   whole number's step, `range` read as min and max (control: the same row with no type inherits nothing).
## - A roll draws on its own grid: the same seed draws the same value whatever step the row's type gives, and a row with a grid
##   draws on it (control: two different grids draw different values).
## - A value is held to the bounds the row resolves to, whole where the type is whole.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("types_unit")
	_tree()
	_inherit()
	_rolls()
	quit(1 if _fails > 0 else 0)


func _tree() -> void:
	var bad := []
	for name in Types.rows():
		if String(Types.of(String(name)).get("control", "")).is_empty():
			bad.append(name)
	_ok(bad.is_empty(), "every type resolves to a control (%s)" % ", ".join(bad))
	var named := []
	for name in Types.rows():
		if (Types.rows()[name] as Dictionary).has("alias") or String(Types.of(String(name))["type"]) != String(name):
			named.append(name)
	_ok(named.is_empty(), "every name is a type's own, never another name for one (%s)" % ", ".join(named))
	_ok(Types.of("degrees").get("between") == "arc" and Types.of("angle").get("between") == "arc",
		"a type inherits from its parent's parent (angle -> degrees -> number)")
	_ok(not Types.known("no_such_type"), "control: a name the tree lacks is not known")


func _inherit() -> void:
	var f := Types.resolve({"type": "fraction", "label": "Flicker"})
	_ok(f["min"] == 0.0 and f["max"] == 1.0 and f["step"] == 0.01 and f["control"] == "number" and f["label"] == "Flicker",
		"a fraction row takes its bounds, step and control from its type")
	var own := Types.resolve({"type": "fraction", "max": 2.5})
	_ok(own["max"] == 2.5 and own["min"] == 0.0, "a row's own max wins over its type's")
	var whole := Types.resolve({"type": "count"})
	_ok(bool(whole.get("whole", false)) and whole["step"] == 1 and whole["control"] == "number",
		"a count is a whole number, through whole to number")
	var ranged := Types.resolve({"type": "number", "range": [2.0, 9.0]})
	_ok(ranged["min"] == 2.0 and ranged["max"] == 9.0, "a row's range is read as its min and max")
	var bare := Types.resolve({"label": "x", "min": 0.0})
	_ok(not bare.has("step") and bare["control"] == "data", "control: a row with no type inherits nothing")


func _rolls() -> void:
	var a := {"type": "number", "min": 0.0, "max": 1.0, "step": 0.05, "roll": [0.0, 1.0]}
	var b := {"type": "fraction", "roll": [0.0, 1.0, 0.05]}
	var same := true
	for seed in range(40):
		if Roll.drawn(a, "k", seed) != Roll.drawn(b, "k", seed):
			same = false
	_ok(same, "a roll's grid is its own: a row on a type with a finer step draws as it did on its own step")
	var fine := {"type": "fraction", "roll": [0.0, 1.0, 0.001]}
	var differ := false
	for seed in range(40):
		if Roll.drawn(fine, "k", seed) != Roll.drawn(b, "k", seed):
			differ = true
	_ok(differ, "control: two grids draw different values")
	var held := Roll.clean({"n": {"type": "count", "max": 8}, "f": {"type": "fraction"}}, {"n": 12.6, "f": -0.5})
	_ok(held.get("n") == 8 and held["n"] is int and held.get("f") == 0.0, "a value is held to the bounds its row resolves to")
