extends RefCounted
class_name WarmUpRows

## WarmUpRows - what the app makes by itself ([WarmUp]) as a section of the note's Pipeline card ([MadeSteps]): a row for each
## kind once it has been at work while this panel stands. Generate makes none of it and none has a ⟳: it is listed so that what
## is going on is seen, and Stop ends what can be.
##
## A kind at work in short bursts (the voice, said a sentence at a time) keeps saying so for [constant LINGER] after, so the
## button does not blink between them.
##
## Test: tests/note/warm_up_unit.gd.

const TITLE := "Getting ready"
## How long a kind is still said to be at work once it rests (ms).
const LINGER := 1500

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
	r.state = "running" if _going(kind) else "warm"
	r.said = String(_seen[kind]["said"]) if r.state == "running" else "ready"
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
			_seen[kind]["at"] = -LINGER


func _going(kind: String) -> bool:
	return Time.get_ticks_msec() - int(_seen[kind]["at"]) < LINGER
