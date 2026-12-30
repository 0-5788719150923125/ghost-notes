extends "res://tests/unit_ok_case.gd"

## pipeline_state_unit - where a pipeline stands, read from its sections' rows ([PipelineState]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=pipeline_state_unit`)
##
## Each state from the rows that make it, and what a press does there; work under way comes before all else, and an error before
## what is stale. What is locked, or what Generate would not make, is in no state (control: the same row unlocked is). A section
## at work with no row that says so is named. Work that cannot be ended offers no Stop (control: work that can does). What the app
## makes by itself is no state of the button's, and with nothing to press there is none (control: what a press began). The
## button's words and number are its state's: stopped before its end, Generate is Resume.

const Stub := preload("res://tests/ui/pipeline_stub_section.gd")


func _init() -> void:
	_run()


func _part(states: Array, missing := true, busy := false) -> Array:
	var s := Stub.new("Part")
	s.has_missing = missing
	s.is_busy = busy
	for i in states.size():
		var r := PipelineRow.new("r%d" % i, "Row %d" % i)
		r.state = String(states[i])
		s.listed.append(r)
	return [s, s.listed]


func _run() -> void:
	for case: Array in [
		[["made", "missing"], true, "unfinished", "generate"], [["made", "stale"], true, "stale", "generate"],
		[["missing", "stale"], true, "unfinished", "generate"], [["failed", "stale", "missing"], true, "failed", "retry"],
		[["made", "warm", "none"], false, "idle", ""]]:
		var s := PipelineState.read([_part(case[0], case[1])])
		_ok(s.key == case[2] and s.action == case[3], "%s is %s, a press does '%s'" % [case[0], s.key, s.action])
	var at_work := _part(["failed", "queued", "running"], true, true)
	var now := PipelineState.read([at_work])
	_ok(now.key == "active" and now.action == "stop" and now.going == PackedStringArray(["Row 2", "Row 1"]),
		"work under way comes first, what is at work named before what waits: %s" % str(now.going))
	_ok(PipelineState.read([at_work], false, true).key == "stopping", "told to stop, it is stopping until it has")
	(at_work[0] as Stub).can_stop = false
	now = PipelineState.read([at_work])
	_ok(now.key == "active" and now.action.is_empty() and now.icon().is_empty(),
		"work that cannot be ended offers no Stop, nor its mark (the control: above)")
	_ok(PipelineState.read([], true).action == "stop", "between two sections Generate is still at work")
	var kept := _part(["stale", "stale"])
	(kept[1][0] as PipelineRow).locked = true
	now = PipelineState.read([kept])
	_ok(now.named == PackedStringArray(["Row 1"]) and now.said() == "Generate 1", "a locked step is not counted: %s" % now.said())
	_ok(PipelineState.read([_part(["stale"], false)]).key == "idle", "nor one Generate passes by")
	var quiet := _part(["made"], true, true)
	_ok(PipelineState.read([quiet]).unsaid == PackedStringArray(["Part"]), "a section at work with no row that says so is named")
	var whole := _part(["made"], false)
	(whole[0] as Stub).again = PackedStringArray(["Row 0"])
	now = PipelineState.read([whole])
	_ok(now.key == "idle" and now.action == "regenerate" and now.said() == "Regenerate", "all made, it can be made again")
	# a press moves it on, and what it says is what a press does from there
	var left := _part(["made", "failed", "missing", "stale"])
	_ok(PipelineState.read([left]).said() == "Try again 1", "a step failed, it says how many did")
	now = PipelineState.read([left], false, false, true)
	_ok(now.key == "stopped" and now.said() == "Resume 3" and now.action == "generate", "stopped before its end: %s" % now.said())
	now = PipelineState.read([_part(["running", "missing", "stale", "made"], true, true)], true)
	_ok(now.said() == "Generating 3" and now.icon() == "stop", "walking, it counts what is left: %s" % now.said())
	var own := _part(["running"], false, true)
	(own[0] as Stub).walks = false
	now = PipelineState.read([own, _part(["missing"])])
	_ok(now.said() == "Generate 1" and now.action == "generate", "what the app makes by itself holds no press back: %s"
		% now.said())
	now = PipelineState.read([own, _part(["made"], false)])
	_ok(not now.shown() and now.going.size() == 1, "...and with nothing to press there is no button, though it goes on")
	_ok(PipelineState.read([_part(["running"], true, true)]).shown(), "control: what a press began is shown")
	for key: String in PipelineState.STATES:
		var act := String(PipelineState.STATES[key]["action"])
		_ok(act.is_empty() or PipelineState.ACTIONS.has(act), "%s names an action there is" % key)
	print("pipeline_state_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
