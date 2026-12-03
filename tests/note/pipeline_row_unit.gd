extends "res://tests/unit_case.gd"

## pipeline_row_unit - a row's state is one of [constant PipelineRow.STATES], so every row draws its glyph the same way
## ([PipelineRow]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=pipeline_row_unit`)
##
## A picture's status as the picture library says it becomes a row's state: ready is made (✓), stale where it was made
## under another style, error is failed (✗), queued and running are themselves (◌), anything else not made (·). The
## control: the library's own `ready` is no state of a row.

var _fails := 0


func _init() -> void:
	_run()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	_ok(PipelineRow.from_picture("ready") == "made" and PipelineRow.glyph(PipelineRow.from_picture("ready")) == "✓",
		"a painted picture's row is made, its glyph a check")
	_ok(PipelineRow.from_picture("ready", true) == "stale", "a picture made under another style is stale")
	_ok(PipelineRow.from_picture("error") == "failed" and PipelineRow.from_picture("queued") == "queued"
		and PipelineRow.from_picture("running") == "running" and PipelineRow.from_picture("") == "missing",
		"failed, queued, running and not made as the library says them")
	var states: Array = PipelineRow.STATES.keys()
	_ok(not states.has("ready") and not states.has("error"),
		"the library's own words are no row's state (control: they would draw a dot)")
	for st in ["ready", "error", "queued", "running", "missing", "anything"]:
		_ok(states.has(PipelineRow.from_picture(st)), "%s becomes a state a row has" % st)
	print("pipeline_row_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
