extends "res://tests/unit_case.gd"

## table_surroundings_unit - a table's sound and lasting air as Environment elements, and back ([SetSurroundings],
## [Surroundings]'s `own`), with no renderer.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=table_surroundings_unit`)
##
## - Every part of a table's sound is an element of its kind (a creature each), and written back unchanged is the same sound, its
##   `why` kept; changed, the change reaches exactly that part (the control: the level changed is heard changed); taken away, the
##   part goes.
## - The lasting air (a fog, motes of every look) is an element each, a burst and what the wind carries none; written back
##   unchanged it is the same effects in the same order. Amount 2 is twice the motes as made (the control: 1 as made); a color
##   changed is that color alone, the first color kept keeps the list.
## - Set aside, an element is the table's `environment_aside` and nothing plays it; used again it plays again and the list goes.
## - An element from the Dex stands at a table where its kind does: fireflies beyond the table as many as their kind, a fog beyond
##   the table with all it is told, rain heard on what it falls on.
## - Every sound has a Level: +12 dB is about four times as loud (control: 0 dB is as made); its line says what it is like and
##   how far off, never its size as a loudness. Each of a creature's bodies calls at its rate (control: one body calls a third as
##   often).
## - A table's element kept and used on any note: a creature keeps its calls (the control: one with no words of its own chirps);
##   motes at a place that note has not got stand where their kind does. A host's as written is never drawn: an unset property is
##   its default for any number (the control: a plain element's is drawn by its number). The ride is not offered on the Dex; a
##   creature and flies are.

const PALETTE := ["#2a1f1a", "#c9a227", "#7a3b2e"]

var _fails := 0


func _init() -> void:
	_sound()
	_air()
	_aside()
	_from_dex()
	_portable()
	_volume()
	print("table_surroundings_unit: %s (%d failure%s)"
		% ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _table() -> Dictionary:
	return {
		"sound": {"why": "a cabin at sea",
			"wind": {"through": "rigging", "level": 0.45, "from": "left", "strength": 0.3, "gusts": 0.5, "every": 20.0},
			"water": {"kind": "hull", "size": 0.3, "from": "back", "distance": 0.5}, "rain": {"on": "roof", "strength": 0.6},
			"fire": {"size": 0.4, "from": "right", "distance": 0.2}, "stream": {"size": 0.2, "distance": 0.7},
			"insects": {"kind": "cicadas", "strength": 0.34}, "ride": {"level": 0.35},
			"creatures": [{"name": "a cat asleep on a chair", "size": 0.4, "breath": 0.6, "calls": ["purr", "snore"], "count": 1,
				"rate": 3.0,
				"side": 0.5, "near": 0.8, "awake": [0.1, 0.3], "over": 600.0},
				{"name": "frogs at the pond", "size": 0.5, "calls": ["croak"], "count": 4, "rate": 12.0, "side": -0.6,
					"near": 0.2}]},
		"light": {"wind": {"strength": 0.4, "gusts": 0.3}},
		"effects": [
			{"name": "harbor fog", "kind": "fog", "where": "beyond the table", "density": 0.4, "rolls": 0.5, "drift": 0.2,
				"height": 30, "grain": 20},
			{"name": "spark", "kind": "burst", "look": "stars", "on": "close"},
			{"name": "flies", "kind": "motes", "look": "fly", "where": "beyond the table", "count": 3,
				"colors": ["#16130f", "#2a2016"], "size": 4.0},
			{"name": "petals", "kind": "drift", "look": "petals"},
			{"name": "dust", "kind": "motes", "look": "dust", "where": "over the cloth", "count": 40, "glow": 0.3, "speed": 0.2}],
	}


func _els_of(t: Dictionary) -> Array:
	return SetSurroundings.elements_of(t, 7, PALETTE, NamedPlaces.of("table"))


func _fx(t: Dictionary) -> Array:
	return Effects.sanitize(t.get("effects", []), PALETTE, NamedPlaces.of("table").air.keys(),
		NamedPlaces.of("table").moments.keys())


func _index_of(els: Array, kind: String) -> int:
	for i in els.size():
		if String((els[i] as Dictionary)["kind"]) == kind:
			return i
	return -1


func _sound() -> void:
	var t := _table()
	var els := _els_of(t)
	var kinds := els.map(func(e: Dictionary) -> String: return String(e["kind"]))
	for k: Variant in ["wind", "sea", "rain", "fire", "stream", "insects", "ride"]:
		_ok(kinds.count(k) == 1, "the sound's %s is one element (%s)" % [k, str(kinds)])
	_ok(kinds.count("creature") == 2, "each creature is an element of its own")
	_ok(els.all(func(e: Dictionary) -> bool: return e.has("own")), "each is the table's as written")
	var back := SetSurroundings.with_elements(t, els, 7, PALETTE, NamedPlaces.of("table"))
	_ok(JSON.stringify(Soundscape.sanitize(back["sound"]), "", true) == JSON.stringify(Soundscape.sanitize(t["sound"]), "", true),
		"written back unchanged, it is the same sound:\n    %s\n    %s"
			% [JSON.stringify(Soundscape.sanitize(back["sound"]), "", true),
			JSON.stringify(Soundscape.sanitize(t["sound"]), "", true)])
	_ok(String((back["sound"] as Dictionary).get("why", "")) == "a cabin at sea", "its why kept")
	# a change reaches that part alone
	var changed := els.duplicate(true)
	(changed[_index_of(changed, "wind")] as Dictionary)["level"] = 0.9
	var heard := Soundscape.sanitize(SetSurroundings.with_elements(t, changed, 7, PALETTE, NamedPlaces.of("table"))["sound"])
	_ok(is_equal_approx(float((heard["wind"] as Dictionary)["level"]), 0.9),
		"the control: the wind's level changed is heard changed")
	_ok(is_equal_approx(float((heard["wind"] as Dictionary)["from"]),
		float((Soundscape.sanitize(t["sound"])["wind"] as Dictionary)["from"])),
		"and where it is heard from stays")
	var without := els.duplicate(true)
	without.remove_at(_index_of(without, "rain"))
	_ok(not Soundscape.sanitize(SetSurroundings.with_elements(t, without, 7, PALETTE,
		NamedPlaces.of("table"))["sound"]).has("rain"),
		"taken away, the rain goes")
	# insects told no amount stay as they always sang
	var ins: Dictionary = els[_index_of(els, "insects")]
	_ok(not ins.has("amount"), "insects told no amount are told none")
	_ok(not (Soundscape.sanitize(back["sound"])["insects"] as Dictionary).has("amount"),
		"and written back sing as they always did")


func _air() -> void:
	var t := _table()
	var els := _els_of(t)
	var kinds := els.map(func(e: Dictionary) -> String: return String(e["kind"]))
	_ok(kinds.count("haze") == 1 and kinds.count("flies") == 1 and kinds.count("dust") == 1,
		"a fog is a haze, motes the kind their look is (%s)" % str(kinds))
	_ok(not kinds.has("burst") and not kinds.has("drift"), "a burst and what the wind carries are no element")
	var back := SetSurroundings.with_elements(t, els, 7, PALETTE, NamedPlaces.of("table"))
	_ok(JSON.stringify(_fx(back), "", true) == JSON.stringify(_fx(t), "", true),
		"written back unchanged, the same effects in the same order:\n    %s\n    %s"
			% [JSON.stringify(_fx(back)), JSON.stringify(_fx(t))])
	var more := els.duplicate(true)
	(more[_index_of(more, "dust")] as Dictionary)["count"] = 300
	var counts := _fx(SetSurroundings.with_elements(t, more, 7, PALETTE, NamedPlaces.of("table"))).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "dust")
	_ok(counts.size() == 1 and int((counts[0] as Dictionary)["count"]) == 300, "How many set to 300 lays 300 motes (%s)"
		% str(counts))
	var read_back := _els_of(SetSurroundings.with_elements(t, more, 7, PALETTE, NamedPlaces.of("table")))
	var dust_back: Dictionary = read_back[_index_of(read_back, "dust")]
	_ok(int(Surroundings.values_of(dust_back)["count"]) == 300,
		"read back, How many is 300 as set - the dial stays where it was put (%s)" % str(dust_back))
	var again := _fx(SetSurroundings.with_elements(t, read_back, 7, PALETTE, NamedPlaces.of("table"))).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "dust")
	_ok(int((again[0] as Dictionary)["count"]) == 300, "written again as read, it lays as many: it never multiplies itself (%s)"
		% str(again))
	var as_made := _fx(back).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "dust")
	_ok(int((as_made[0] as Dictionary)["count"]) == 40, "the control: untouched, as many as made")
	var dial: Dictionary = Surroundings.fields_of("dust")["count"]
	var dust_fields := Surroundings.fields_of("dust")
	_ok(dust_fields.has("draft") and not Surroundings.fields_of("pixies").has("draft")
		and is_zero_approx(float(dust_fields["size"]["min"])),
		"dust, round the camera, has a Draft (pixies, in a place of the scene, none) and a Size down to nothing")
	_ok(bool(dial.get("log", false)) and int(dial["max"]) == Effects.MAX_ADRIFT
		and int(Surroundings.fields_of("pixies")["count"]["max"]) == Effects.MAX_MOTES,
		"How many reaches as many as the kind can lay - hundreds of dust, a few dozen pixies - on a dial that steps by ratio")
	var flies: Dictionary = _fx(back).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "fly")[0]
	_ok((flies["colors"] as Array).size() == 2, "the first color kept keeps the list")
	var recolor := els.duplicate(true)
	(recolor[_index_of(recolor, "flies")] as Dictionary)["color"] = "#ff0000"
	var re: Dictionary = _fx(SetSurroundings.with_elements(t, recolor, 7, PALETTE, NamedPlaces.of("table"))).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "fly")[0]
	_ok((re["colors"] as Array).size() == 1
		and Color.html(String((re["colors"] as Array)[0])).is_equal_approx(Color.html("#ff0000")),
		"a color changed is that color alone (%s)" % str(re["colors"]))
	var fewer := els.duplicate(true)
	fewer.remove_at(_index_of(fewer, "haze"))
	var left := _fx(SetSurroundings.with_elements(t, fewer, 7, PALETTE, NamedPlaces.of("table")))
	_ok(left.size() == 4 and left.all(func(f: Dictionary) -> bool: return String(f["kind"]) != "fog"), "taken away, the fog goes and the rest stay")


func _aside() -> void:
	var t := _table()
	var els := _els_of(t)
	var off := els.duplicate(true)
	(off[_index_of(off, "fire")] as Dictionary)["off"] = true
	(off[_index_of(off, "dust")] as Dictionary)["off"] = true
	var set_aside := SetSurroundings.with_elements(t, off, 7, PALETTE, NamedPlaces.of("table"))
	_ok((set_aside.get(SetSurroundings.ASIDE, []) as Array).size() == 2, "set aside, they are the table's environment_aside")
	_ok(not Soundscape.sanitize(set_aside["sound"]).has("fire"), "and nothing plays the fire")
	_ok(_fx(set_aside).filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "dust").is_empty(), "nor the dust")
	var read := _els_of(set_aside)
	_ok(read.filter(func(e: Dictionary) -> bool: return e.get("off") == true).size() == 2, "read again, both are set aside")
	var on := read.duplicate(true)
	for e: Variant in on:
		(e as Dictionary).erase("off")
	var used := SetSurroundings.with_elements(set_aside, on, 7, PALETTE, NamedPlaces.of("table"))
	_ok(Soundscape.sanitize(used["sound"]).has("fire") and not used.has(SetSurroundings.ASIDE),
		"used again, the fire plays and the list goes")


func _from_dex() -> void:
	var t := {"sound": {}, "effects": []}
	var flies := Surroundings.element({"kind": "fireflies", "seed": 3})
	var fog := Surroundings.element(((Surroundings.offers()["look:ground"] as Dictionary)["element"]))
	var rain := Surroundings.element({"kind": "rain", "seed": 4, "on": "leaves"})
	var made := SetSurroundings.with_elements(t, [flies, fog, rain], 7, PALETTE, NamedPlaces.of("table"))
	var fx := _fx(made)
	var ff: Array = fx.filter(func(f: Dictionary) -> bool: return String(f.get("look", "")) == "firefly")
	_ok(ff.size() == 1 and String((ff[0] as Dictionary)["where"]) == "beyond the table"
		and int((ff[0] as Dictionary)["count"]) == Surroundings.mote_count(flies, Surroundings.values_of(flies)),
		"fireflies stand beyond the table, as many as their kind (%s)" % str(ff))
	var fogs: Array = fx.filter(func(f: Dictionary) -> bool: return String(f["kind"]) == "fog")
	_ok(fogs.size() == 1 and String((fogs[0] as Dictionary)["where"]) == "beyond the table"
		and (fogs[0] as Dictionary).has("settle"),
		"a fog stands beyond the table with all it is told")
	_ok(String((Soundscape.sanitize(made["sound"]).get("rain", {}) as Dictionary).get("on", "")) == "leaves",
		"rain is heard on what it falls on")


func _portable() -> void:
	var els := _els_of(_table())
	var cat: Dictionary = els.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "creature")[0]
	var heard := Surroundings.sound_of({"elements": [cat]})
	_ok(((heard["creatures"] as Array)[0] as Dictionary)["calls"] == ["purr", "snore"],
		"a kept creature keeps its calls on any note")
	var plain := Surroundings.sound_of({"elements": [Surroundings.element({"kind": "creature", "seed": 1})]})
	_ok(((plain["creatures"] as Array)[0] as Dictionary)["calls"] == ["chirp"],
		"the control: a creature with no words of its own chirps")
	var dust: Dictionary = els.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "dust")[0]
	var fx := Surroundings.effects_of({"elements": [dust]}, Color.BLACK)
	_ok(fx.size() == 1 and String((fx[0] as Dictionary)["where"]) == Effects.AROUND,
		"motes at a place a desk has not got stand where their kind does, dust round the camera (%s)" % str(fx))
	var a := cat.duplicate(true)
	a.erase("near")
	var b := a.duplicate(true)
	b["seed"] = 999
	_ok(Surroundings.values_of(a)["near"] == Surroundings.values_of(b)["near"]
		and is_equal_approx(float(Surroundings.values_of(a)["near"]), 0.5),
			"a host's as written is never drawn: its default for any number")
	var p1 := Surroundings.element({"kind": "creature", "seed": 1})
	var p2 := Surroundings.element({"kind": "creature", "seed": 2})
	_ok(Surroundings.values_of(p1) != Surroundings.values_of(p2),
		"the control: a plain element's unset properties are drawn by its number")
	var offered := Surroundings.offers()
	_ok(not offered.has("kind:ride") and offered.has("kind:creature") and offered.has("kind:flies"),
		"the ride is not offered on the Dex; a creature and flies are")


## The loudest sample of [param sound] over [param secs] seconds, at the Environment's level.
func _peak(sound: Dictionary, secs: float) -> float:
	var bed := Soundscape.new(Soundscape.sanitize(sound), {}, 9, 22050, 0.0, {})
	bed.set_level(SoundBed.LEVEL)
	var pk := 0.0
	for f in bed.render(int(22050.0 * secs)):
		pk = maxf(pk, absf(f.x))
	bed.finish()
	return pk


func _volume() -> void:
	var stream := {"size": 0.4, "distance": 0.3}
	var as_made := _peak({"stream": stream}, 2.0)
	var louder := _peak({"stream": stream.merged({"volume": 12.0})}, 2.0)
	var same := _peak({"stream": stream.merged({"volume": 0.0})}, 2.0)
	_ok(as_made > 0.0 and louder / as_made > 3.5 and louder / as_made < 4.5, "+12 dB is about four times as loud (%s)"
		% str(louder / maxf(as_made, 1e-9)))
	_ok(is_equal_approx(same, as_made), "the control: 0 dB is as made")
	var el := Surroundings.element({"kind": "stream", "seed": 1, "size": 0.05, "distance": 0.9, "volume": 6.0})
	var line := Surroundings.line_of(el)
	_ok(line.contains("trickle") and line.contains("far off") and line.contains("+6 dB") and not line.contains("%"),
		"a sound's line says what it is like and how far off, never its size as a loudness: %s" % line)
	_ok(Surroundings.fields_of("creature").has("volume") and Surroundings.fields_of("wind").has("volume"),
		"every sound has a Level")
	var bird: Dictionary = Soundscape.sanitize({"creatures": [{"size": 0.2, "calls": ["chirp"], "count": 3, "rate": 12.0,
		"awake": [1, 1]}]})["creatures"][0]
	var lone := (bird as Dictionary).duplicate(true)
	lone["count"] = 1
	var n3 := 0
	var n1 := 0
	for k in 60:
		n3 += Soundscape._calls_in(bird, 0, k, 7).size()
		n1 += Soundscape._calls_in(lone, 0, k, 7).size()
	_ok(n1 > 0 and float(n3) / float(n1) > 2.2, "each of a creature's bodies calls at its rate: three bodies %d calls, one %d"
		% [n3, n1])
