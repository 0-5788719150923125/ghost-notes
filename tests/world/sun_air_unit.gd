extends "res://tests/unit_ok_case.gd"

## Sun rays and rainbows (src/world/sun_air.gd): a unit of tests/world/world_units_check.gd (`-- --only=sun_air_unit`)
##
## - The Environment's two are read with their dials, one set aside is not (the control), and the shader is told them.
## - A rainbow nobody dialed is one alone, its rain past a town's far edge, however it is rolled; a second is asked for.
## - A rainbow stands over the land only under a low sun.
## - What an episode says of them is read as the card's is, and what it may not say is said.
## - A format that shows them has the part they name.


func _init() -> void:
	var spec := Surroundings.sanitize({"elements": [{"kind": "sun_rays", "seed": 1, "wide": 2.0, "gaps": 0.2},
		{"kind": "rainbow", "seed": 2, "strength": 0.7, "rain": 3.0}]})
	var rays := SunAir.dials_of(spec, SunAir.RAYS)
	var bow := SunAir.dials_of(spec, SunAir.BOW)
	_ok(float(rays["wide"]) == 2.0 and float(bow["strength"]) == 0.7, "both read: %s, %s" % [rays, bow])
	var off := Surroundings.sanitize({"elements": [{"kind": "rainbow", "seed": 2, "off": true}]})
	_ok(SunAir.dials_of(off, SunAir.BOW).is_empty(), "CONTROL: one set aside is none")
	var mat := ShaderMaterial.new()
	mat.shader = SunAir.SHADER
	SunAir.tell(mat, rays, bow, 0.1)
	_ok(is_equal_approx(float(mat.get_shader_parameter("wide")), 0.9) and float(mat.get_shader_parameter("rain")) == 3.0,
		"its lengths in kilometers")
	_ok(float(mat.get_shader_parameter("around")) == 0.0, "CONTROL: rays not told otherwise show toward the sun alone")
	SunAir.tell(mat, SunAir.said({"sun_rays": {"around": 0.5}})["sun_rays"] as Dictionary, bow, 0.1)
	_ok(is_equal_approx(float(mat.get_shader_parameter("around")), 0.5), "an episode's rays show from every side as it says")
	SunAir.tell(mat, {}, bow, 0.1)
	_ok(float(mat.get_shader_parameter("rays")) == 0.0 and float(mat.get_shader_parameter("bow")) == 0.7,
		"rays taken off are none")
	for seed in range(1, 21):
		var plain := Surroundings.sanitize({"elements": [{"kind": "rainbow", "seed": seed}]})
		var dials := SunAir.dials_of(plain, SunAir.BOW)
		_ok(float(dials["second"]) == 0.0 and float(dials["rain"]) >= 1.5, "one alone, far off, rolled from %d" % seed)
	_ok(float(SunAir.said({"rainbow": {}})["rainbow"]["second"]) == 0.0, "an episode's is one alone")
	_ok(float(SunAir.said({"rainbow": {"second": 0.6}})["rainbow"]["second"]) == 0.6, "CONTROL: a second asked for is there")
	var look := SkyLook.new()
	look.sun_height = deg_to_rad(8.0)
	_ok(absf(SunAir.bow_top(look) - 34.4) < 0.01, "a low sun's stands high: %.1f" % SunAir.bow_top(look))
	look.sun_height = deg_to_rad(60.0)
	_ok(SunAir.bow_top(look) < 0.0, "CONTROL: a high sun has none")
	var told := SunAir.said({"rainbow": {"strength": 0.9}, "sun_rays": {}, "skies": []}, 3)
	_ok(float((told["rainbow"] as Dictionary)["strength"]) == 0.9 and (told["sun_rays"] as Dictionary).has("gaps"),
		"an episode's own")
	_ok(SunAir.said({"skies": []}).is_empty(), "CONTROL: none said, none there")
	for wrong: Variant in [{"rainbow": 3}, {"rainbow": {"gold": 1}}, {"sun_rays": {"wide": "very"}}]:
		_ok(SunAir.problems(wrong).size() == 1 and SunAir.said(wrong).is_empty(), "said: %s" % ", ".join(SunAir.problems(wrong)))
	for kind: String in [SunAir.RAYS, SunAir.BOW]:
		var host := Surroundings.hosted(kind)
		_ok(FormatPart.PARTS.has(host), "%s is shown by a part, %s" % [kind, host])
	for el: Dictionary in spec["elements"]:
		_ok(not Surroundings.line_of(el).is_empty(), "said in a line: %s" % Surroundings.line_of(el))
	quit(1 if _fails > 0 else 0)
