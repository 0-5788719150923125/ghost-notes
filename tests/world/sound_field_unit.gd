extends "res://tests/unit_ok_case.gd"

## A distribution of sounds (src/world/sound_field.gd): a unit of tests/world/world_units_check.gd (`-- --only=sound_field_unit`)
##
## - Every field of data/draws/ draws a sound with nothing to say about it, for many numbers.
## - The same number draws the same sound (control: another number draws another); a part a tier gives in some episodes is
##   there in some and not in others.
## - A part a later tier gives again is a layer beside the first where it may be more than one (control: the rain, one, is the
##   later tier's).
## - An episode hears the field its distributions name, tiers written for it, or one chosen by its number; a field there is
##   none of is said (control: one there is, nothing said).
## - What a hand puts round the scene is heard in the place: a sea beside the field's sounds, its insects in place of the field's
##   (control: an element set aside changes nothing), and the field keeps its own wind.
## - Static, a hum, drips and creaks are heard: a place of each alone makes sound (control: a place of nothing makes no bed).


func _init() -> void:
	_files()
	_seeded()
	_layers()
	_heard()
	_placed()
	_sounding()
	print("sound_field_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _files() -> void:
	var files := SoundField.files()
	_ok(files.size() >= 5, "the fields there are: %s" % ", ".join(PackedStringArray(files.values())))
	for key: String in files:
		var quiet := true
		var said := PackedStringArray()
		for seed: int in 20:
			var notes := PackedStringArray()
			var sound := SoundField.of(key, seed, notes)
			quiet = quiet and notes.is_empty() and sound.size() > 1
			said.append_array(notes)
		_ok(quiet, "%s draws a sound with nothing to say, twenty times (%s)" % [key, "; ".join(said.slice(0, 3))])


func _seeded() -> void:
	_ok(str(SoundField.of("sounds_rain", 4)) == str(SoundField.of("sounds_rain", 4)), "the same number draws the same sound")
	_ok(str(SoundField.of("sounds_rain", 4)) != str(SoundField.of("sounds_rain", 5)), "THE CONTROL: another number, another")
	var with := 0
	for seed: int in 40:
		if SoundField.of("sounds_rain", seed).has("static"):
			with += 1
	_ok(with > 0 and with < 40, "a part given in some episodes is there in some and not others (static in %d of 40)" % with)


func _layers() -> void:
	var gives := {"near": {"stream": {"size": 0.3, "from": 90.0}, "rain": {"on": "roof", "strength": 0.2}},
		"far": {"stream": {"size": 0.6, "from": 270.0}, "rain": {"on": "ground", "strength": 0.7}}}
	var sound := SoundField.drawn(gives, "fixture", 1)
	var streams := Soundscape.layers_of(sound, "stream")
	_ok(streams.size() == 2 and is_equal_approx(float(streams[0]["size"]), 0.3)
		and is_equal_approx(float(streams[1]["size"]), 0.6),
		"a part a later tier gives again is a layer beside the first")
	_ok(String((sound["rain"] as Dictionary)["on"]) == "ground", "THE CONTROL: the rain, one, is the later tier's")


func _heard() -> void:
	var named := SoundField.heard_of({"heard": {"sounds": "sounds_harbor"}}, 3)
	_ok(str(named) == str(SoundField.of("sounds_harbor", 3)) and named.has("water"), "an episode hears the field it names")
	var own := SoundField.heard_of({"heard": {"sounds": {"only": {"hum": {"size": 0.5}}}}}, 3)
	_ok(own.has("hum") and not own.has("rain"), "...or the tiers written for it")
	var chosen := {}
	var steady := true
	for seed: int in 30:
		var notes := PackedStringArray()
		var got := SoundField.heard_of({"distributions": []}, seed, notes)
		chosen[str(got.keys())] = true
		steady = steady and notes.is_empty() and not got.is_empty() and str(got) == str(SoundField.heard_of({}, seed))
	_ok(steady and chosen.size() > 2, "...or, naming none, one chosen by its number (%d kinds of place in 30)" % chosen.size())
	var wrong := SoundField.problems({"sounds": "sounds_moon"})
	_ok(wrong.size() == 1 and SoundField.problems({"sounds": "sounds_night"}).is_empty()
		and SoundField.problems({"sounds": {"t": {"rain": {"strength": {"formula": "nope * 2"}}}}}).size() == 1,
		"a field there is none of, or tiers that cannot be drawn, are said (control: one there is, nothing) - %s"
			% "; ".join(wrong))


func _placed() -> void:
	var file := {"heard": {"sounds": {"only": {"wind": {"through": "trees", "level": 0.3}, "hum": {"size": 0.5},
		"insects": {"kind": "crickets", "strength": 0.1}}}}}
	var of := func(elements: Array) -> Dictionary:
		return SoundField.sounds_of(file, 3, {SoundField.PLACED: elements})
	var bare := SoundField.sounds_of(file, 3)
	var got: Dictionary = of.call([{"kind": "sea", "seed": 1}, {"kind": "hum", "seed": 2},
		{"kind": "insects", "seed": 3, "strength": 0.8}, {"kind": "wind", "seed": 4, "through": "open", "volume": -20.0}])
	_ok(got.has("water") and Soundscape.layers_of(got, "hum").size() == 2
		and is_equal_approx(float(got["insects"]["strength"]), 0.8),
		"a sea and a hum put round the place are heard beside its own, insects in place of its own")
	_ok(str(got["wind"]) == str(bare["wind"]), "the place keeps its own wind")
	_ok(str(of.call([{"kind": "sea", "seed": 1, "off": true}, {"kind": "city_lights", "seed": 2}])) == str(bare),
		"THE CONTROL: one set aside, or nothing heard, changes nothing")


func _sounding() -> void:
	for part: String in ["static", "hum", "drips", "creaks", "works", "throng"]:
		var place := Soundscape.place_of({"sound": {part: {"size": 0.6, "distance": 0.3}}}, 2)
		var bed: SoundBed = place.bed(22050, 0.0)
		var loud := 0.0
		if bed != null:
			var quiet := PackedVector2Array()
			quiet.resize(22050 * 8)
			for v in bed.mix(quiet):
				loud = maxf(loud, maxf(absf(v.x), absf(v.y)))
		_ok(bed != null and loud > 0.001, "%s alone makes sound (loudest %.4f)" % [part, loud])
	# a multitude runs together: the more there are, the steadier it is
	var unsteady := PackedFloat32Array()
	for many: float in [2.0, 800.0]:
		var bed: SoundBed = Soundscape.place_of({"sound": {"throng": {"kind": "winds", "many": many, "size": 0.6}}}, 5).bed(11025,
			0.0)
		var quiet := PackedVector2Array()
		quiet.resize(11025 * 24)
		var out := bed.mix(quiet)
		var each := PackedFloat32Array()
		for s in range(2, 24):
			var sum := 0.0
			for i in range(s * 11025, (s + 1) * 11025, 3):
				sum += out[i].length_squared()
			each.append(sqrt(sum))
		var mean := 0.0
		for e in each:
			mean += e / float(each.size())
		var off := 0.0
		for e in each:
			off += absf(e - mean) / float(each.size())
		unsteady.append(off / maxf(mean, 1e-9))
	_ok(unsteady[1] < unsteady[0], "800 winds are steadier than 2: %.3f beside %.3f" % [unsteady[1], unsteady[0]])
	_ok(Soundscape.place_of({"sound": {}}, 2).bed(22050, 0.0) == null, "THE CONTROL: a place of nothing makes no bed")
