extends "res://tests/unit_case.gd"

## Where the sea, a fire and a stream are heard - a test of [Soundscape]'s placed sounds ([constant Soundscape.LAYERED]), the
## bands under them ([BlockVoices.Band]'s `twin` and `lag`) and what [SoundMeasure] tells of them.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=placed_sound_unit`)
##
## - A band's twin is how unlike its ears are: their correlation is 1 - twin (control: a twin of 0 is one noise in both ears).
## - A band's lag delays one ear: the right ear is the left moved along by the lag (control: no lag lines up unmoved).
## - A sea on the left is louder in the left ear by most of [constant Soundscape.PLACED_APART] (control: in front, even).
## - Width is heard: a wide sea measures wider than a narrow one.
## - A breaker travels: a wide shore whose waves run along it leans further one way and the other over time than one whose waves
##   stay put (control: width 0, heard in one place).
## - Layers: two seas on the card are a list of two, heard as two layers, written to a table and read back as two; more than
##   [constant Soundscape.LAYERS_MOST] are cut, said.
## - The card's defaults are the soundscape's ([constant Soundscape.PLACED], [constant Soundscape.TRAVEL]); a host's `from`
##   becomes the property; a lag past [constant Soundscape.LAG_MOST] is held to it.

var _fails := 0
const SR := 22050


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	var done: Variant = _bands()
	_ok(done == true, "the band checks stopped part way (a script error - see above)")
	done = _heard()
	_ok(done == true, "the heard checks stopped part way (a script error - see above)")
	done = _data()
	_ok(done == true, "the data checks stopped part way (a script error - see above)")
	print("placed_sound_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## [param blocks] blocks of one band of white noise at 1 kHz with [param twin] and [param lag]: `[left, right]`.
static func _band(twin: float, lag: int, blocks := 400) -> Array:
	var kit := BlockVoices.new(float(SR), 64, 7)
	var b := kit.band(0, 1, 1000.0, 0.7, false)
	b.twin = twin
	b.lag = lag
	b.gl = 1.0
	b.gr = 1.0
	var l := PackedFloat32Array()
	var r := PackedFloat32Array()
	for k in blocks:
		kit.begin()
		kit.run_band(b)
		l.append_array(kit.left)
		r.append_array(kit.right)
	return [l, r]


## The correlation of [param a] with [param b] moved along by [param shift] samples (b later), past the first block.
static func _corr(a: PackedFloat32Array, b: PackedFloat32Array, shift := 0) -> float:
	var ab := 0.0
	var aa := 0.0
	var bb := 0.0
	for i in range(256, a.size() - 64):
		var x := a[i]
		var y := b[i + shift]
		ab += x * y
		aa += x * x
		bb += y * y
	return ab / sqrt(maxf(aa * bb, 1e-20))


func _bands() -> bool:
	var one: Array = _band(0.0, 0)
	_ok(_corr(one[0], one[1]) > 0.98, "a twin of 0 is one noise in both ears (%.2f)" % _corr(one[0], one[1]))
	var some: Array = _band(0.6, 0)
	_ok(absf(_corr(some[0], some[1]) - 0.4) < 0.1, "a twin of 0.6 correlates 0.4 (%.2f)" % _corr(some[0], some[1]))
	var two: Array = _band(1.0, 0)
	_ok(absf(_corr(two[0], two[1])) < 0.1, "a twin of 1 is each ear its own (%.2f)" % _corr(two[0], two[1]))
	var late: Array = _band(0.0, 20)
	_ok(_corr(late[0], late[1], 20) > 0.98, "a lag of 20 is the right ear 20 samples on (%.2f)" % _corr(late[0], late[1], 20))
	_ok(_corr(late[0], late[1]) < 0.5, "...and not unmoved (%.2f)" % _corr(late[0], late[1]))
	var early: Array = _band(0.0, -20)
	_ok(_corr(early[1], early[0], 20) > 0.98, "a lag of -20 is the left ear 20 samples on (%.2f)" % _corr(early[1], early[0], 20))
	_ok(_corr(one[0], one[1], 20) < 0.5, "the control: no lag is not the ear moved along (%.2f)" % _corr(one[0], one[1], 20))
	return true


## [param water] heard alone for [param seconds] at the dial's middle, measured past its fade in.
static func _measure(water: Dictionary, seconds := 24.0) -> Dictionary:
	var sc := Soundscape.new(Soundscape.sanitize({"water": water}), {}, 5, SR, 0.0)
	sc.set_level(0.5)
	return SoundMeasure.measure(sc.render(int((seconds + 2.0) * SR)), SR, 2.0)


## How far a measure's frames lean one way and the other: the spread of their balances (dB).
static func _swing(m: Dictionary) -> float:
	var bs: Array = (m["frames"] as Array).map(func(f: Dictionary) -> float: return float(f["balance"]))
	var mean := 0.0
	for b: float in bs:
		mean += b / float(bs.size())
	var v := 0.0
	for b: float in bs:
		v += (b - mean) * (b - mean) / float(bs.size())
	return sqrt(v)


func _heard() -> bool:
	var left := _measure({"kind": "shore", "from": "left", "width": 0.3, "travel": 0.0})
	_ok(float(left["balance"]) < -0.6 * Soundscape.PLACED_APART, "a sea on the left leans left (%.1f dB)"
		% float(left["balance"]))
	var ahead := _measure({"kind": "shore", "from": "front", "width": 0.3, "travel": 0.0})
	_ok(absf(float(ahead["balance"])) < 1.5, "the control: a sea in front is even (%.1f dB)" % float(ahead["balance"]))
	var wide := _measure({"kind": "shore", "from": "front", "width": 0.9, "travel": 0.0})
	var narrow := _measure({"kind": "shore", "from": "front", "width": 0.1, "travel": 0.0})
	_ok(float(wide["width"]) > float(narrow["width"]) + 0.3, "a wide sea measures wider (%.2f against %.2f)"
		% [float(wide["width"]), float(narrow["width"])])
	var runs := _measure({"kind": "shore", "from": "front", "width": 1.0, "travel": 1.0}, 40.0)
	var still := _measure({"kind": "shore", "from": "front", "width": 0.0, "travel": 1.0}, 40.0)
	_ok(_swing(runs) > 0.7 and _swing(runs) > 3.0 * _swing(still),
		"a travelling shore leans one way and the other (%.2f dB) - the control in one place does not (%.2f dB)"
		% [_swing(runs), _swing(still)])
	return true


func _data() -> bool:
	# the card's defaults are the soundscape's
	for kind: Variant in {"sea": "water", "fire": "fire", "stream": "stream"}:
		var part := String({"sea": "water", "fire": "fire", "stream": "stream"}[kind])
		var fs := Surroundings.fields_of(String(kind))
		var base: Dictionary = Soundscape.PLACED[part]
		_ok(is_equal_approx(float(fs["from"]["default"]), float(base["from"])), "%s: the card's From is the soundscape's" % kind)
		_ok(is_equal_approx(float(fs["width"]["default"]), float(base["width"])), "%s: the card's Width is the soundscape's"
			% kind)
		_ok(fs.has("lag"), "%s: the card has a Lag" % kind)
	_ok(is_equal_approx(float(Surroundings.fields_of("sea")["travel"]["default"]), Soundscape.TRAVEL),
		"the card's Travel is the soundscape's")
	# a host's own `from` becomes the property
	var moved := Surroundings.element({"kind": "sea", "seed": 1, "own": {"from": "left"}})
	_ok(is_equal_approx(float(moved.get("from", -1.0)), 270.0) and not (moved["own"] as Dictionary).has("from"),
		"a host's own from is the property (%s)" % str(moved))
	# a lag held to its most
	var held: Dictionary = Soundscape.sanitize({"fire": {"lag": 50}})["fire"]
	_ok(is_equal_approx(float(held["lag"]), Soundscape.LAG_MOST), "a lag of 50 ms is held to %s (%s)"
		% [Soundscape.LAG_MOST, str(held)])
	# layers: two seas on the card
	var spec := {"elements": [{"kind": "sea", "seed": 1, "from": 270.0},
		{"kind": "sea", "seed": 2, "from": 180.0, "distance": 0.9}]}
	spec = Surroundings.sanitize(spec)
	_ok((spec["elements"] as Array).size() == 2, "the card keeps two seas")
	var sound := Surroundings.sound_of(spec)
	_ok(sound.get("water") is Array and (sound["water"] as Array).size() == 2, "two seas are a list of two (%s)"
		% str(sound.get("water")))
	var synth := SynthPlace.new(sound, {}, 3, SR)
	_ok(not synth.state("water").is_empty() and not synth.state(SynthPlace.layer("water", 1)).is_empty(),
		"...heard as two layers")
	var one := SynthPlace.new(Surroundings.sound_of({"elements": [spec["elements"][0]]}), {}, 3, SR)
	_ok(one.state(SynthPlace.layer("water", 1)).is_empty(), "the control: one sea is one layer")
	# written to a table and read back as two
	var table := SetSurroundings.with_elements({"sound": {}}, spec["elements"], 9, [], [], [])
	var back := SetSurroundings.elements_of(table, 9, [], [], [])
	var seas := back.filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "sea")
	_ok(seas.size() == 2 and is_equal_approx(float(seas[0]["from"]), 270.0) and is_equal_approx(float(seas[1]["distance"]), 0.9),
		"two seas written to a table read back as two (%s)" % str(seas))
	# more than the most are cut, said
	var notes := PackedStringArray()
	var many: Dictionary = Soundscape.sanitize({"stream": [{}, {}, {}, {}, {}]}, notes)
	_ok((many["stream"] as Array).size() == Soundscape.LAYERS_MOST and not notes.is_empty(),
		"five streams are cut to %d, said (%s)"
		% [Soundscape.LAYERS_MOST, str(notes)])
	return true
