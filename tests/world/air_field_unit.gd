extends "res://tests/unit_ok_case.gd"

## The air a place is seen through and the land it stands on (src/world/air_field.gd): a unit of
## tests/world/world_units_check.gd (`-- --only=air_field_unit`)
##
## - Every field of air of data/draws/ draws elements of the air with nothing to say, for many numbers, each an element its
##   kind's (a field with no tiers, clear air, draws none); every land field draws a land with nothing wrong in it.
## - The same number draws the same air (control: another number, another); an element some episodes have is there in some and
##   not others; a kind not of the air is said and left out.
## - An episode is seen through the field its distributions name, tiers written for it, or one chosen by its number; it stands
##   on the land named, or one written for it, else on level ground.
## - A field or a land there is none of, or tiers that cannot be drawn, are said (control: ones there are, nothing).
## - What a place has in its air is listed with every property of its kind but its lengths, and as a hand has it: set, it is so;
##   unticked, it is not in the air (controls: nothing set, the air is the place's own; another of the kind is left as it is).
## - Copies of a distribution stand on its land, the lowest of it under each, and a law reads the land's height (control: on
##   level ground they stand at 0).


func _init() -> void:
	_files()
	_seeded()
	_named()
	_said()
	_under()
	_listed()
	_stood()
	print("air_field_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _files() -> void:
	var files := AirField.files()
	_ok(files.size() >= 5, "the fields of air there are: %s" % ", ".join(PackedStringArray(files.values())))
	for key: String in files:
		var quiet := true
		var said := PackedStringArray()
		var gives: Dictionary = Data.read("draws", key, Draws.SCHEMA)["gives"]
		var bare := gives.keys().all(func(t: Variant) -> bool: return String(t).begins_with("//"))
		for seed: int in 20:
			var notes := PackedStringArray()
			var els := AirField.of(key, seed, notes)
			quiet = quiet and notes.is_empty() and els.is_empty() == bare
			for el: Dictionary in els:
				var row: Dictionary = Surroundings.KINDS.get(String(el["kind"]), {})
				quiet = quiet and String(row.get("group", "")) == "air" and el.has("seed")
			said.append_array(notes)
		_ok(quiet, "%s draws elements of the air with nothing to say, twenty times (%s)" % [key, "; ".join(said.slice(0, 3))])
	var lands := AirField.files(AirField.LAND_PREFIX)
	_ok(lands.size() >= 5, "the lands there are: %s" % ", ".join(PackedStringArray(lands.values())))
	for key: String in lands:
		var land := AirField.land_of({"seen": {"land": key}}, 3)
		_ok(not land.is_empty() and AirField.land_problems(key).is_empty() and Landform.problems(land).is_empty(),
			"%s draws a land (%s)" % [key, String(land.get("shape", ""))])


func _seeded() -> void:
	_ok(str(AirField.of("air_low_fog", 4)) == str(AirField.of("air_low_fog", 4)), "the same number draws the same air")
	_ok(str(AirField.of("air_low_fog", 4)) != str(AirField.of("air_low_fog", 5)), "THE CONTROL: another number, another")
	var with := 0
	for seed: int in 40:
		for el: Dictionary in AirField.of("air_low_fog", seed):
			if String(el["kind"]) == "clouds":
				with += 1
	_ok(with > 0 and with < 40, "an element some episodes have is there in some and not others (clouds in %d of 40)" % with)
	var notes := PackedStringArray()
	var els := AirField.drawn({"t": {"low_fog": {"density": 0.5}, "wind": {"level": 0.5}}}, "fixture", 1, notes)
	_ok(els.size() == 1 and String((els[0] as Dictionary)["kind"]) == "low_fog" and notes.size() == 1,
		"a kind not of the air is said and left out (%s)" % "; ".join(notes))


func _named() -> void:
	var by_key := AirField.elements_of({"seen": {"air": "air_rain"}}, 2)
	_ok(str(by_key) == str(AirField.of("air_rain", 2)), "an episode is seen through the field it names")
	var own := AirField.elements_of({"seen": {"air": {"t": {"clouds": {"lift": {"roll": [1.0, 1.5]}}}}}}, 2)
	_ok(own.size() == 1 and String((own[0] as Dictionary)["kind"]) == "clouds" and float((own[0] as Dictionary)["lift"]) >= 1.0,
		"...or the tiers written for it")
	var chosen := {}
	var steady := true
	for seed: int in 30:
		var notes := PackedStringArray()
		var got := AirField.elements_of({"distributions": []}, seed, notes)
		chosen[str(got.map(func(e: Dictionary) -> String: return String(e["kind"])))] = true
		steady = steady and notes.is_empty()
	_ok(steady and chosen.size() > 2, "...or, naming none, one chosen by its number (%d kinds of air in 30)" % chosen.size())
	var hills := AirField.land_of({"seen": {"land": "land_hills"}}, 2)
	var own_land := AirField.land_of({"seen": {"land": {"shape": "mesas", "height": {"roll": [50, 60]}}}}, 2, "#222222")
	_ok(String(hills["shape"]) == "hills" and String(own_land["shape"]) == "mesas" and float(own_land["height"]) >= 50.0
		and String(own_land["color"]) == "#222222",
		"it stands on the land named, or one written for it in its host's color")
	_ok(AirField.land_of({"distributions": []}, 2).is_empty(), "...else on level ground")


func _said() -> void:
	var wrong := AirField.problems("air_moon") + AirField.problems({"t": {"clouds": {"lift": {"formula": "nope + 1"}}}}) \
		+ AirField.land_problems("land_moon") + AirField.land_problems({"shape": "moon"})
	_ok(wrong.size() == 4, "a field or a land there is none of, or what cannot be drawn, is said (%s)" % "; ".join(wrong))
	_ok((AirField.problems("air_banks") + AirField.land_problems({"shape": "valley", "turn": 40})).is_empty()
		and AirField.problems(null).is_empty(), "THE CONTROL: ones there are, nothing")
	var file := {"distributions": [{"key": "t", "members": [{"thing": "member"}], "layout": {"use": "one"}}],
		"seen": {"air": "air_moon"}}
	_ok(Distribution.problems(file).size() == 1, "a distributions file says what it is seen through wrongly")


func _under() -> void:
	var sky := SkyField.of("sky_golden_hour", 3)
	var air: Array = [{"kind": "low_fog", "density": 0.2, "height": 4.0, "color": "#000000"}, {"kind": "wind"}]
	var seen := AirField.under(air, sky)
	_ok(float(seen[0]["density"]) < 0.2 and Color.html(String(seen[0]["color"])).get_luminance() > 0.2 and seen[1] == air[1],
		"under a sky, mist is thinner and takes the sky's color; nothing else of the air changes")
	_ok(float(seen[0]["most"]) < 0.4 and float(AirField.under([{"kind": "low_fog", "most": 0.8}], sky)[0]["most"]) == 0.8,
		"...and hides little of what is behind it, unless its field says how much")
	_ok(AirField.under(air, {}) == air and float(air[0]["density"]) == 0.2, "THE CONTROL: under none, as it was")


func _listed() -> void:
	var file := {"seen": {"air": {"spores": {"dust": [{"count": 130, "size": 1.6}, {"count": 9}]},
		"low": {"low_fog": {"density": 0.2}}}}}
	var bare := AirField.elements_of(file, 3)
	var rows := AirField.listed(file, 3)
	_ok(rows.map(func(r: Dictionary) -> String: return r["key"]) == ["dust:0", "dust:1", "low_fog:0"], "each has a row: %s"
		% str(rows.map(func(r: Dictionary) -> String: return r["key"])))
	var shows: Dictionary = rows[0]["fields"]
	_ok(["count", "size", "glow", "speed", "color"].all(func(k: String) -> bool: return shows.has(k)) and shows["count"]["default"]
		== 130, "motes are told how many, how large, how bright, how fast and what color, as the place has them")
	_ok(not (rows[2]["fields"] as Dictionary).has("height") and (rows[2]["fields"] as Dictionary).has("density"),
		"a mist's thickness is told, a length of the place's is not")
	var how := {"dust:0": {"count": 20}, "low_fog:0": {"on": false}}
	var air := AirField.tuned(bare, how)
	_ok(air.size() == 2 and int(air[0]["count"]) == 20 and float(air[0]["size"]) == 1.6, "fewer motes, and no mist: %s"
		% str(air))
	_ok(air[1] == bare[1], "CONTROL: the other motes are as they were")
	_ok(AirField.tuned(bare, null) == bare and int(bare[0]["count"]) == 130, "CONTROL: nothing set, it is the place's own")
	var told := AirField.listed(file, 3, {AirField.TUNED: how})
	_ok(told[0]["values"] == {"count": 20} and not told[2]["on"] and told[1]["on"], "its rows say what was set")


func _stood() -> void:
	var rows := Distribution.rows_of({"distributions": [{"key": "houses", "members": [{"thing": "member"}],
		"layout": {"use": "grid", "size": [600, 600], "step": [40, 40]},
		"law": [{"name": "h", "formula": "2 + ground * 0"}, {"name": "w", "formula": "4"}, {"name": "d", "formula": "4"},
			{"name": "lift", "formula": "step(0.5, slope) * 0"}]}]})
	var boxes := {Distribution.variant_key("member", 0, "houses"): AABB(Vector3(-0.02, 0.0, -0.02), Vector3(0.04, 0.02, 0.04))}
	var land := Landform.of({"shape": "hills", "height": 120, "size": 200, "rise": 0.0, "reach": 1000}, 4, 100.0)
	var placed: Distribution.Placed = Distribution.work(rows, boxes, 4, land)[0]
	var on := 0
	var raised := 0
	for j in placed.count():
		var at := placed.at[j]
		var want := land.under(at, placed.size[j].x, placed.size[j].z, placed.yaw[j])
		if absf(placed.bottom[j] - want) < 0.001:
			on += 1
		if placed.bottom[j] > 1.0:
			raised += 1
	_ok(placed.count() > 100 and on == placed.count() and raised > placed.count() / 4,
		"copies stand on the land, the lowest under each (%d of %d; %d raised over 1 cm)" % [on, placed.count(), raised])
	var level: Distribution.Placed = Distribution.work(rows, boxes, 4)[0]
	var up := 0
	for j in level.count():
		up += 1 if absf(level.bottom[j]) > 0.001 else 0
	_ok(level.count() == placed.count() and up == 0, "THE CONTROL: on level ground they stand at 0")
	var read := Distribution.rows_of({"distributions": [{"key": "houses", "members": [{"thing": "member"}],
		"layout": {"use": "grid", "size": [600, 600], "step": [40, 40]},
		"law": [{"name": "keep", "formula": "step(ground, 1)"}, {"name": "w", "formula": "4"}, {"name": "d", "formula": "4"}]}]})
	var low: Distribution.Placed = Distribution.work(read, boxes, 4, land)[0]
	_ok(low.count() > 0 and low.count() < placed.count(), "a law reads the land's height (%d of %d kept where it is low)"
		% [low.count(), placed.count()])
