extends "res://tests/unit_ok_case.gd"

## Test for an act's knobs reaching its sound: read from its words ([ActMarks], [ActTune]) into its `tune`, carried into every
## window the host makes ([method ContactSounds.windows_of]), and told to a sound's Refine (rules/agents/refine.yaml). It holds:
##
## - a knob piece in an act's words is its `tune`; a knob there is not is unknown, said why; the act's level (`-6 dB`) and a thing
##   whose name is also a layer's are read as before (the control);
## - every window of a long act carries its tune, and an act without one carries none (the control);
## - one of the show's sounds' Refine ([SoundClasses]) is told every knob, with nothing missing from its rules.
##
## Run: a unit of tests/legacy/bespoke/legacy_bespoke_units_check.gd (`-- --only=act_tune_world_unit`)


func _init() -> void:
	var reader := ActMarks.new({"things": {"glass": {"blurb": "a glass"}, "cup": {"blurb": "a cup"}},
		"takes": {"tap": ["glass", "cup"]}})
	var unknown: Array = []
	var act := reader.act_of("tap", "glass, slow, -6 dB, slosh level -18 dB, slosh wash 0.1, hit ring 2", unknown)
	_ok(act["tune"] == {"slosh": {"level": -18.0, "wash": 0.1}, "hit": {"ring": 2.0}} and unknown.is_empty(),
		"an act's knob pieces are its tune (%s)" % str(act["tune"]))
	_ok(float(act["db"]) == -6.0 and String(act["thing"]) == "glass", "its level and its thing are read as before (the control)")
	unknown = []
	act = reader.act_of("tap", "cup, slosh fizz 3", unknown)
	_ok(String(act["thing"]) == "cup" and (act["tune"] as Dictionary).is_empty() and unknown.size() == 1
		and String(unknown[0][1]).contains("no such knob"),
		"a thing named as a layer is the thing, and a knob there is not is unknown, said why (%s)" % str(unknown))

	# every window of a long act carries its tune
	var lanes := {}
	for k: Variant in ["x", "y", "z", "speed", "force"]:
		var a := PackedFloat32Array()
		a.resize(int(30.0 * 300.0))
		lanes[k] = a
	var sound := {"secs": 30.0, "tail": 0.5, "lane_rate": 300.0, "hits": [],
		"contacts": [{"kind": "slosh", "on": "glass", "by": "liquid", "lanes": lanes}], "tune": {"slosh": {"level": -18.0}}}
	var wins := ContactSounds.windows_of(sound, false)
	_ok(wins.size() > 2 and wins.all(func(w: Dictionary) -> bool: return (w["sound"] as Dictionary).get("tune") == sound["tune"]),
		"every window of a long act carries its tune (%d windows)" % wins.size())
	sound.erase("tune")
	_ok(ContactSounds.windows_of(sound, false).all(func(w: Dictionary) -> bool: return not (w["sound"] as Dictionary).has("tune")),
		"an act without one carries none (the control)")

	# a sound's Refine is told every knob
	Rules.missing.clear()
	var said := WriterChat.system_of({"what": "the sound \"tap glass\"", "sound": true, "calls": 3,
		"knobs": ActTune.told(), "layers": ActTune.layers_told()}, true)
	_ok(said.contains("slosh wash (0 to 2 x") and said.contains("every level (-40 to 12 dB") and said.contains("- hit:")
		and said.contains("(3 in this episode)") and Rules.missing.is_empty(),
		"a sound's Refine is told every knob and layer, nothing missing (%s)" % str(Rules.missing))
	quit(1 if _fails > 0 else 0)
