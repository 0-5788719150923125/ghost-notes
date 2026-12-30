extends "res://tests/unit_ok_case.gd"

## Rain and snow at every distance (src/world/falling.gd, falling_part.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=falling_unit`)
##
## - A fall on the card, or in a field of air, stands as it says; one is never handed to the motes' engine, snow motes are (the
##   control).
## - Snow comes down slower than rain, and harder weather fills more of each box.
## - The boxes about the eye reach one inside the next, and each repeats its drops.
## - Under a band, where the eye is along it is found.


func _init() -> void:
	var spec := Surroundings.sanitize({"elements": [{"kind": "falling", "seed": 1, "amount": 0.9},
		{"kind": "falling", "seed": 2, "what": "snow", "amount": 0.2}, {"kind": "snow", "seed": 3}]})
	var falls := Falling.of(spec)
	_ok(falls.size() == 2 and not falls[0].snow and falls[1].snow, "rain and snow as told")
	var string := Falling.stands({"what": "threads"}, 4)
	_ok(string.threads and not falls[1].threads and Falling.pace(string) < Falling.pace(falls[1]) * 0.1,
		"threads hang, hardly sinking (control: snow is none)")
	_ok(Falling.pace(falls[0]) > Falling.pace(falls[1]) * 3.0, "snow drifts down, rain drives")
	_ok(falls[0].share(0) > falls[1].share(0), "harder weather, more drops")
	_ok(Surroundings.effects_of(spec, Color.WHITE).size() == 1, "motes are the motes' engine's alone (control: snow is)")
	_ok(not Surroundings.hazy(spec), "and it is no bank of haze")
	var notes := PackedStringArray()
	var air := AirField.drawn({"wet": {"falling": {"what": "rain", "amount": {"roll": [0.4, 0.6]}}}}, "x", 4, notes)
	_ok(notes.is_empty() and Falling.of({"elements": air}).size() == 1, "a field of air gives it")
	for k in range(1, Falling.BOXES.size()):
		_ok(float(Falling.BOXES[k]["wide"]) > float(Falling.BOXES[k - 1]["wide"]) * 2.0, "box %d holds the last" % k)
	var node := Falling.drops(falls[0], 0, 100.0)
	_ok(node.multimesh.instance_count == int(Falling.BOXES[0]["most"]), "its drops")
	node.free()
	var far := Falling.curtains(falls[0], 100.0)
	_ok((far.material_override as ShaderMaterial).shader == Falling.CURTAINS, "its curtains, drawn as curtains")
	far.free()
	var ribbon := Ribbon.of({"width": 900.0, "ahead": [{"length": 3000.0}, {"length": 4000.0, "bend": -360.0, "aside": 400.0}]})
	if ribbon == null:
		_ok(false, "no ribbon to look along")
	else:
		var strip := ribbon.strip()
		for u: float in [0.2, 0.5, 0.8]:
			var z := lerpf(strip.position.y, strip.end.y, u)
			var found := FallingPart.along_under(ribbon, ribbon.point(Vector3(0.4, 0.6, z * 0.01)))
			_ok(absf(found - z) < 20.0, "the eye %.0f cm along is found at %.0f" % [z, found])
	quit(1 if _fails > 0 else 0)
