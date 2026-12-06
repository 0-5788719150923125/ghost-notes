extends "res://tests/unit_case.gd"

## Does the spine make the plan in its phases ([method SpinePart.plan_after]; next/formats_as_data.md, "The spine")? Each item
## names its control, which must fail the assertion.
##
## - More heard: the format's `planned()`, each part's `planned()`, each part's `looked()`, then the format's `all_planned()`, in
##   that order (control: the same words again make nothing).
## - Before more of the same reading is taken the format holds its past (`hold_past`); a new reading forgets it (`forget_past`)
##   (control: the first words heard hold nothing).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=spine_unit`)

const SPOKEN := ["one", "two", "three", "four"]

var _fails := 0


func _init() -> void:
	FormatPart.use_for_test("phase", "res://tests/fixtures/formats/phase_part.gd")
	_phases()
	print("spine_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _words(n: int) -> Array:
	var out: Array = []
	for k in n:
		out.append({"text": SPOKEN[k], "t0": 1.0 + float(k), "t1": 1.8 + float(k)})
	return out


func _phases() -> void:
	var f: Format = Format.assemble({"parts": [{"part": "spine"}, {"part": "phase"}]},
		(load("res://tests/fixtures/formats/phase_format.gd") as GDScript).new())
	var spine := f.part(SpinePart) as SpinePart
	spine.state.follow_words(PackedStringArray(SPOKEN), PackedByteArray())
	var log: Array = f.get("log")
	spine.take_words(_words(2), false)
	_ok(log == ["forget past", "format planned", "part planned", "part looked", "format all_planned"],
		"the plan made in its phases, in order (%s)" % str(log))
	_ok(not log.has("hold past"), "control: the first words heard hold nothing")
	log.clear()
	spine.take_words(_words(2), false)
	_ok(log.is_empty(), "control: the same words again make nothing (%s)" % str(log))
	spine.take_words(_words(4), false)
	_ok(not log.is_empty() and log[0] == "hold past" and log.has("format all_planned"),
		"more of the same reading: the past held first, then the plan (%s)" % str(log))
	log.clear()
	spine.take_words(_words(1), false)
	_ok(not log.is_empty() and log[0] == "forget past", "a new reading forgets the past (%s)" % str(log))
	f.free()
