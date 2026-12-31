extends "res://tests/unit_ok_case.gd"

## warm_up_unit - what the app makes by itself, asked what it is doing ([WarmUp]) and listed ([WarmUpRows]).
##
##   a unit of tests/note/note_units_check.gd (`-- --only=warm_up_unit`)
##
## At work it has a row that is running, says what it is doing and can be stopped; at rest the row stays, ready, counted in no
## tally and wanted by no Generate. Resting between two pieces it is still at work. Never at work, it has no row (control: a kind
## that was has one). One whose object is freed is at rest. The walk never stops at it.


class Sayer:
	var says := ""
	var stopped := 0

	func doing() -> String:
		return says

	func stop() -> void:
		stopped += 1
		says = ""


func _init() -> void:
	WarmUp.forget()
	var voice := Sayer.new()
	WarmUp.offer("voice", voice.doing, voice.stop)
	WarmUp.offer("show", func() -> String: return "")
	var s := WarmUpRows.section()
	_ok(s.problems().is_empty(), "its maker answers all its steps ask: %s" % str(s.problems()))
	s.tick()
	_ok(not s.shown() and not s.busy(), "nothing at work yet: nothing is listed")
	voice.says = "being said: 2 of 9 sentences"
	s.tick()
	var rows := s.rows()
	_ok(rows.size() == 1 and (rows[0] as PipelineRow).state == "running" and (rows[0] as PipelineRow).said == voice.says
		and s.busy(),
		"at work, it has a row that says so (the control: the one at rest has none)")
	var now := PipelineState.read([[s, rows]])
	_ok(not now.shown() and now.going.size() == 1 and now.unsaid.is_empty(),
		"...and is going on, with no button for it: nobody pressed for it")
	s.stop()
	s.tick()
	var r: PipelineRow = s.rows()[0]
	_ok(voice.stopped == 1 and r.state == "warm" and not s.busy(), "stopped, it is at rest at once, its row kept")
	_ok(not PipelineRow.counted(r.state) and not s.missing() and not s.walked() and s.remakes().is_empty(),
		"it is in no tally, and nothing Generate makes or waits for")
	var lacks := ["not built yet"]
	voice.says = "being built"
	WarmUp.offer("voice", voice.doing, voice.stop, func() -> String: return String(lacks[0]))
	s.tick()
	s.stop()
	r = s.rows()[0]
	_ok(r.state != "warm" and r.said == "not built yet", "at rest is not ready: one with something still to make says so")
	lacks[0] = ""
	((s.maker as WarmUpRows)._seen["voice"] as Dictionary)["at"] = Time.get_ticks_msec() - WarmUpRows.SETTLES + 1500
	r = s.rows()[0]
	_ok(r.state == "running" and r.stays,
		"between two pieces it is still being made, and at rest it waits beside what is at work")
	((s.maker as WarmUpRows)._seen["voice"] as Dictionary)["at"] = Time.get_ticks_msec() - WarmUpRows.SETTLES
	r = s.rows()[0]
	_ok(r.state == "warm", "...and is ready once it has none (control)")
	voice.says = "again"
	voice = null
	_ok(WarmUp.doing("voice").is_empty(), "one whose object is gone is at rest")
	WarmUp.forget()
	print("warm_up_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
