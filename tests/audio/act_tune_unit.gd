extends "res://tests/unit_ok_case.gd"

## Test for an act's sound's knobs ([ActTune]), read from data/sounds/hands.json. It holds:
##
## - a piece `LAYER KNOB NUMBER [UNIT]` sets one knob of one layer, its unit read (`3 kHz` is 3000) - the control: a piece that
##   names no layer is none of its business ({}), so the act's other words still read it;
## - a layer's knob there is not, a number missing, or one outside its row is said, naming it - never taken, never clamped;
## - every layer takes the shared knobs and its own, and what an agent is told lists every one of them, each within its bounds.
##
## Run: a unit of tests/audio/audio_units_check.gd (`-- --only=act_tune_unit`)


func _init() -> void:
	var got := ActTune.take("slosh level -18 db")
	_ok(got == {"layer": "slosh", "knob": "level", "value": -18.0}, "a piece sets one knob of one layer (%s)" % str(got))
	got = ActTune.take("slosh highcut 3 khz")
	_ok(float(got.get("value", 0.0)) == 3000.0, "its unit is read: 3 kHz is %s Hz" % str(got.get("value")))
	_ok(ActTune.take("hit ring 1.5x").get("value") == 1.5, "a times written with an x is read")
	_ok(ActTune.take("slow firm").is_empty() and ActTune.take("cup").is_empty(),
		"a piece that names no layer, or a layer's name alone, is none of its business (the control)")
	_ok(String(ActTune.take("slosh fizz 2").get("why", "")).contains("no such knob"), "a knob the layer has not is said")
	_ok(String(ActTune.take("slosh wash 9").get("why", "")).contains("0 to 2"),
		"a number outside its row is said with its bounds")
	_ok(ActTune.take("slosh wash loud").has("why") and ActTune.take("slosh wash").has("why"),
		"a knob with no number, or a word for one, is said")
	var every := ActTune.knobs("hit")
	_ok(every.has("level") and every.has("tilt") and every.has("hardness") and ActTune.knobs("slush").is_empty(),
		"a layer takes the shared knobs and its own; a layer there is not, none")
	var told := ActTune.told()
	var count := 0
	for layer: Variant in ActTune.layers():
		count += ((ActTune.layers()[layer] as Dictionary).get("knobs", {}) as Dictionary).size()
	count += ActTune.knobs("hit").size() - ((ActTune.layers()["hit"] as Dictionary).get("knobs", {}) as Dictionary).size()
	var bounded := told.all(func(k: Dictionary) -> bool:
		return float(k["lo"]) <= float(k["value"]) and float(k["value"]) <= float(k["hi"]) and not String(k["blurb"]).is_empty())
	_ok(told.size() == count and bounded, "what an agent is told lists every knob (%d), each within its bounds" % told.size())
	quit(1 if _fails > 0 else 0)
