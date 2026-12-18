extends "res://tests/unit_ok_case.gd"

## The skies (src/world/sky_field.gd, data/draws/sky_*): a unit of tests/world/world_units_check.gd (`-- --only=sky_field_unit`)
##
## - every sky kept draws whole, in range, the same for the same number and another for another.
## - an episode names one by its key or writes its own; none named is none (control); a word no sky is told is said.
## - the Environment card's Sky element takes another, dims it and turns it.
## - its sun is where its height and turn say.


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
	var up := SkyField.toward_sun(SkyField.sanitize({"sun_height": 30.0}))
	_ok(is_equal_approx(up.y, 0.5) and is_equal_approx(up.length(), 1.0), "its sun as high as it says (%.3f)" % up.y)
	print("sky_field_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
