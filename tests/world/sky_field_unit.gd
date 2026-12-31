extends "res://tests/unit_ok_case.gd"

## The skies (src/world/sky_field.gd, data/draws/sky_*): a unit of tests/world/world_units_check.gd (`-- --only=sky_field_unit`)
##
## - every sky kept draws whole, in range, the same for the same number and another for another.
## - an episode names one by its key or writes its own; none named is none (control); a word no sky is told is said.
## - the Environment card's Sky element takes another, dims it and turns it.
## - one with a `later` is itself at the start, the other at the end and between them between; the card dims both. Control: one
##   with none is the same all through.
## - its sun is where its height and turn say.
## - its shadows are softened by a filter as wide as its disc says, never by a width of the light's own, which speckles the shade.


func _init() -> void:
	var wrong := PackedStringArray()
	var alike := PackedStringArray()
	for key: String in SkyField.files():
		var s := SkyField.of(key, 3)
		if s != SkyField.sanitize(s) or s != SkyField.of(key, 3) or s.size() != SkyField.COLORS.size() + SkyField.NUMBERS.size():
			wrong.append(key)
		if s == SkyField.of(key, 4):
			alike.append(key)
	_ok(SkyField.files().size() >= 8 and wrong.is_empty(), "every sky draws whole and the same again (%s)" % ", ".join(wrong))
	_ok(alike.is_empty(), "...and another number is another sky (%s)" % ", ".join(alike))
	var named := SkyField.sky_of({"seen": {"sky": "sky_dusk"}}, 3)
	_ok(named == SkyField.of("sky_dusk", 3) and SkyField.sky_of({"seen": {}}, 3).is_empty(), "one by its key; none named, none")
	var own := SkyField.sky_of({"seen": {"sky": {"top": "#102030", "sun_height": 200}}}, 3)
	_ok(own["top"] == "#102030" and float(own["sun_height"]) == 88.0, "one written, its numbers kept in range")
	_ok(SkyField.problems("sky_dusk").is_empty() and SkyField.problems({"top": "#102030"}).is_empty()
		and not SkyField.problems("sky_of_mars").is_empty() and not SkyField.problems({"rainbow": 1}).is_empty()
		and not SkyField.problems({"top": "blue-ish"}).is_empty(), "what is no sky is said")
	var dim := SkyField.tuned(named, {"brightness": 0.5, "turn": 30.0}, 3)
	_ok(is_equal_approx(float(dim["light"]), float(named["light"]) * 0.5)
		and is_equal_approx(angle_difference(deg_to_rad(float(named["sun_turn"])), deg_to_rad(float(dim["sun_turn"]))),
			deg_to_rad(30.0)),
		"dimmed and turned by the card")
	_ok(SkyField.tuned(named, {"sky": "sky_storm"}, 3)["top"] == SkyField.of("sky_storm", 3)["top"], "...or another in its place")
	var up := SkyLook.of(SkyField.sanitize({"sun_height": 30.0})).toward_sun()
	_ok(is_equal_approx(up.y, 0.5) and is_equal_approx(up.length(), 1.0), "its sun as high as it says (%.3f)" % up.y)
	var dawn := SkyField.sky_of({"seen": {"sky": {"horizon": "#400000", "sun_height": 2, "light": 0.4,
		"later": {"over": [0.2, 0.8], "horizon": "#ff0000", "sun_height": 12, "light": 1.0}}}}, 3)
	var look := SkyLook.of(dawn)
	var early := look.at(0.1)
	var midway := look.at(0.5)
	var late := look.at(0.9)
	_ok(early.horizon.is_equal_approx(Color("#400000")) and late.horizon.is_equal_approx(Color("#ff0000"))
		and is_equal_approx(rad_to_deg(midway.sun_height), 7.0) and late.changes.is_empty(),
			"a dawn: as it begins, half way, as it ends")
	var swap := SkyLook.of(SkyField.sanitize({"horizon": "#000000", "stars": 0.5, "later": [
		{"over": [0.2, 0.3], "back": [0.5, 0.6], "horizon": "#ffffff", "stars": 0.0},
		{"over": [0.8, 0.9], "horizon": "#ff0000"}]}))
	_ok(swap.at(0.1).horizon.is_equal_approx(Color.BLACK) and swap.at(0.4).horizon.is_equal_approx(Color.WHITE)
		and is_zero_approx(swap.at(0.4).stars), "a world swapped round it for a while: as it was, then the other")
	_ok(swap.at(0.7).horizon.is_equal_approx(Color.BLACK) and is_equal_approx(swap.at(0.7).stars, 0.5),
		"...and as it was again once it goes back")
	_ok(swap.at(0.95).horizon.is_equal_approx(Color.RED) and is_equal_approx(swap.at(0.95).stars, 0.5),
		"a change after it starts from the sky as it was, never the one that went back")
	var env := Environment.new()
	env.fog_depth_end = 77.0
	var was := env.duplicate() as Environment
	midway.dress(env)
	_ok(env.fog_enabled and env.fog_light_color.is_equal_approx(midway.horizon), "a world is dressed in it")
	SkyLook.undress(env, was)
	_ok(not env.fog_enabled and is_equal_approx(env.fog_depth_end, 77.0), "...and given back as it was")
	var dimmed := SkyField.tuned(dawn, {"brightness": 0.5}, 3)
	_ok(is_equal_approx(SkyLook.of(dimmed).at(1.0).light, 0.5), "...dimmed by the card to its end")
	var same := SkyLook.of(named)
	_ok(same.at(0.9) == same, "the control: one that becomes no other is the same all through")
	var cut := SkyLook.of(SkyField.sanitize({"horizon": "#000000", "later": {"over": [0.5, 0.5], "horizon": "#ffffff"}}))
	_ok(cut.at(0.5).horizon == Color.WHITE and is_equal_approx(cut.moment(0.503, 0.02), 0.5)
		and is_equal_approx(cut.moment(0.499, 0.02), 0.48),
		"one that takes no time is there from its own moment, whatever is held")
	_ok(cut.at(0.49999).horizon == Color.BLACK and cut.at(0.50001).horizon == Color.WHITE,
		"one that begins and ends at a cut is there with its first picture")
	_ok(SkyField.problems({"later": {"horizon": "#ff0000"}}).is_empty() and not SkyField.problems({"later": {"cloud_size": 2}})
		.is_empty() and not SkyField.problems({"later": {"over": [0.9, 0.1]}}).is_empty(), "...and what cannot change is said")
	var key := DirectionalLight3D.new()
	key.light_angular_distance = 3.0
	var blurs: Array[float] = []
	for size: float in [0.0, 1.2, 8.0]:
		SkyLook.of(SkyField.sanitize({"sun_size": size})).soften(key)
		blurs.append(key.shadow_blur)
		_ok(is_zero_approx(key.light_angular_distance), "a sun %.1f degrees wide gives its shadows no width by its own" % size)
	_ok(blurs[0] > 0.0 and blurs[0] < blurs[1] and blurs[1] < blurs[2], "...a wider one's are filtered wider (%s)" % [blurs])
	key.free()
	print("sky_field_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
