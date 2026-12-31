extends RefCounted
class_name WarmUpRows

## WarmUpRows - what the app makes by itself ([WarmUp]) as a section of the note's Pipeline card ([MadeSteps]): a row for each
## kind once it has been at work while this panel stands. Generate makes none of it and none has a ⟳: it is listed so that what
## is going on is seen, and Stop ends what can be.
##
## WHAT IS MADE IN PIECES IS ONE THING BEING MADE: a kind keeps saying it is at work until it has rested for [constant SETTLES],
## so neither its row nor the button blinks between two pieces, and at rest its row waits beside what is at work ([member
## PipelineRow.stays]).
##
## Test: tests/note/warm_up_unit.gd.

const TITLE := "Getting ready"
## How long a kind must have rested to be at rest (ms): what is made in pieces rests between two, for seconds under load.
const SETTLES := 6000

var _seen := {}                  # kind -> {at: when it was last at work (ms), said}


## The section, for a Pipeline card.
static func section() -> MadeSteps:
	var rows := {}
	for kind: String in WarmUp.KINDS:
		rows[kind] = {"label": WarmUp.KINDS[kind]["label"], "blurb": WarmUp.KINDS[kind]["blurb"], "local": true}
	return MadeSteps.of(TITLE, rows, WarmUpRows.new())


func made_tick() -> void:
	for kind: String in WarmUp.KINDS:
		var now := WarmUp.doing(kind)
		if not now.is_empty():
			_seen[kind] = {"at": Time.get_ticks_msec(), "said": now}


func made_steps() -> Array:
	return WarmUp.KINDS.keys().filter(func(kind: String) -> bool: return _seen.has(kind))


func step_row(kind: String, r: PipelineRow) -> void:
	var lacks := WarmUp.lacks(kind)
	r.stays = true
	r.state = "running" if _going(kind) else "warm" if lacks.is_empty() else "idle"
	r.said = String(_seen[kind]["said"]) if r.state == "running" else lacks if not lacks.is_empty() else "ready"
	r.tip = String(WarmUp.KINDS[kind]["blurb"])


func made_generate() -> void:
	pass


func made_walked() -> bool:
	return false


func made_missing() -> bool:
	return false


func made_stops() -> bool:
	return made_steps().any(func(kind: String) -> bool: return _going(kind) and WarmUp.stops(kind))


func made_stop() -> void:
	for kind: String in made_steps():
		WarmUp.stop(kind)
		if WarmUp.doing(kind).is_empty():
			_seen[kind]["at"] = -SETTLES


func _going(kind: String) -> bool:
	return Time.get_ticks_msec() - int(_seen[kind]["at"]) < SETTLES
