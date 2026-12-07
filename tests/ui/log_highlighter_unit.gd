extends "res://tests/unit_ok_case.gd"

## Test for a log's colors ([LogHighlighter]). It holds:
##
## - the engine's errors and a line that says something failed are errors; the engine's warnings and a line that warns are
##   warnings (control: a plain line, and one that says nothing failed - "0 failures", "no errors" - are plain);
## - a line indented under an error is an error, as far as its head (control: an indented line under a plain one is plain).
##
## Run: a unit of tests/ui/ui_units_check.gd (`-- --only=log_highlighter_unit`)


func _init() -> void:
	var errors := ["ERROR: Condition failed", "SCRIPT ERROR: Invalid call", "USER ERROR: x", "Parse Error: y",
		"ghost: pipeline: The studio / 10. brush fur: Failed - index 48511 is out of bounds",
			"[music] Traceback (most recent call last):"]
	var warnings := ["WARNING: ghost: table say", "USER WARNING: z", "ghost: a warning about the voice"]
	var plain := ["ghost: settings are READ-ONLY", "kept_plan_check: ALL OK (0 failures)", "no errors found",
		"push_error is a name"]
	_ok(errors.all(func(l: String) -> bool: return LogHighlighter.kind_of(l) == "error"), "errors are errors")
	_ok(warnings.all(func(l: String) -> bool: return LogHighlighter.kind_of(l) == "warning"), "warnings are warnings")
	_ok(plain.all(func(l: String) -> bool: return LogHighlighter.kind_of(l) == ""),
		"a plain line, and one saying nothing failed, is plain (the control)")
	var lines := ["SCRIPT ERROR: Invalid call", "          at: GDScript::reload (res://a.gd:3)",
		"          GDScript backtrace (most recent call first):", "              [0] _run (res://b.gd:44)", "ghost: on we go",
		"    an indented note"]
	var at := func(i: int) -> String: return lines[i]
	_ok(LogHighlighter.kind_at(1, at) == "error" and LogHighlighter.kind_at(3, at) == "error",
		"a line indented under an error is an error")
	_ok(LogHighlighter.kind_at(5, at) == "", "under a plain line, plain (the control)")
	quit(1 if _fails > 0 else 0)
