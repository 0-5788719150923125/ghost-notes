extends "res://tests/unit_case.gd"

## Test for the weather: the music must move the snow and rain, not only a brightness knob. The assertions are about
## range, not any particular look:
##   Density - the visible flake count differs substantially between silence and a loud passage, and settles rather
##             than strobes.
##   Variety - the crystal bank contains genuinely different geometries, and the weathers produce different habits.
##   Reach   - the crystal test admits the configured fraction of crystals, not a fraction of it.
##   Motion  - flakes do not fall down fixed columns forever, which would make the field exactly periodic.
##   Air     - snow told to hangs where it is and is carried by its breeze, turns on three axes and has a hue a flake; what it
##             is told moves no draw of the rest. Control: snow not told stays where it is and has one hue.
##
## Run: a unit of tests/scene/scene_units_check.gd (`-- --only=weather_unit`)

var _fails: Array = []


func _init() -> void:
	_check_density()
	_check_bank_variety()
	_check_habits_differ()
	_check_crystal_reach()
	_check_column_break()
	_check_air()
	if _fails.is_empty():
		print("weather_unit: ALL OK")
		quit()
		return
	print("weather_unit: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	quit(1)


func _ok(cond: bool, msg: String) -> void:
	if not cond:
		_fails.append(msg)


func _rng(sv: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = sv
	return r


## Silence versus a loud passage, run to steady state, counting how many flakes are actually visible: the headline number.
func _check_density() -> void:
	for kind: Variant in ["snow", "rain"]:
		var quiet := _visible(kind, _quiet(), 8.0)
		var loud := _visible(kind, _loud(), 8.0)
		var ratio := float(loud) / maxf(1.0, float(quiet))
		print("weather_unit: %-4s visible  quiet=%3d  loud=%3d  (%.2fx)" % [kind, quiet, loud, ratio])
		_ok(ratio >= 1.8,
			"%s: the music must move the density by a lot more than the old 1.3x - got %.2fx"
			% [kind, ratio])
		_ok(quiet > 0, "%s: a quiet passage must still show SOME precipitation, not none" % kind)


## How many particles the layer would actually draw, after `secs` of settling.
func _visible(kind: String, f: AudioFeatures, secs: float) -> int:
	var l := Layer.make(kind, _rng(4242), {"count": 200, "crystal_frac": 0.4})
	var dt := 1.0 / 30.0
	var n := int(secs / dt)
	for i in n:
		l.update(f, dt, Vector2(0.9, 0.55))
	var shown := 0
	var arr: Array = (l as Layer.Snow)._flakes if kind == "snow" else (l as Layer.Rain)._drops
	var density: float = (l as Layer.Snow)._density if kind == "snow" else (l as Layer.Rain)._density
	for p: Variant in arr:
		if smoothstep(0.0, 0.14, density - float(p["rank"])) >= 0.02:
			shown += 1
	return shown


## The bank must hold genuinely distinct crystals, not one shape repeated. Compared on
## segment count and total drawn length, which differ for any real change of morphology.
func _check_bank_variety() -> void:
	var bank := Crystal.bank(_rng(9), 20,
		{"stellar": 0.4, "fern": 0.2, "plate": 0.2, "needle": 0.1, "column": 0.1}, 0.7, 0.2)
	var sigs := {}
	for sh: Crystal.Shape in bank:
		var total := 0.0
		for i in sh.size():
			total += sh.a[i].distance_to(sh.b[i])
		sigs["%d:%.2f" % [sh.size(), total]] = true
	print("weather_unit: bank of %d crystals -> %d distinct geometries" % [bank.size(), sigs.size()])
	_ok(sigs.size() >= 16,
		"bank: at least 16 of 20 crystals should be measurably different, got %d" % sigs.size())
	# and the old single-scalar generator could not produce a flake with NO arms at all
	var habits := {}
	for sh: Crystal.Shape in bank:
		habits[sh.habit] = true
	_ok(habits.size() >= 3, "bank: expected several habits in the mix, got %s" % str(habits.keys()))


## Two different weathers must not produce the same crystals. Habit follows temperature
## and complexity follows supersaturation, so a powder and a hoar frost should share
## almost nothing.
func _check_habits_differ() -> void:
	var powder := Crystal.bank(_rng(3), 24, {"column": 0.45, "needle": 0.30, "plate": 0.25}, 0.1, 0.05)
	var hoar := Crystal.bank(_rng(3), 24, {"fern": 0.40, "stellar": 0.35, "sectored": 0.25}, 0.9, 0.0)
	var pset := {}
	for sh: Crystal.Shape in powder:
		pset[sh.habit] = true
	var overlap := 0
	for sh: Crystal.Shape in hoar:
		if pset.has(sh.habit):
			overlap += 1
	_ok(overlap == 0,
		"habits: powder and hoar must share no habit at all - %d hoar crystals used a powder habit"
		% overlap)
	# and hoar's dendrites must genuinely be more complex than powder's columns
	var pseg := 0
	var hseg := 0
	for sh: Crystal.Shape in powder:
		pseg += sh.size()
	for sh: Crystal.Shape in hoar:
		hseg += sh.size()
	print("weather_unit: mean segments  powder=%.1f  hoar=%.1f" % [pseg / 24.0, hseg / 24.0])
	_ok(hseg > pseg * 1.5,
		"habits: a high-supersaturation frost should be far more intricate than dry powder "
		+ "(%d vs %d segments)" % [hseg, pseg])


## The test must admit roughly the fraction it is given.
func _check_crystal_reach() -> void:
	var l: Layer.Snow = Layer.make("snow", _rng(11), {"count": 600, "crystal_frac": 0.5})
	var n := 0
	for fl: Variant in l._flakes:
		if bool(fl["is_crystal"]):
			n += 1
	var frac := float(n) / 600.0
	print("weather_unit: crystal_frac 0.50 -> %.3f actually flagged" % frac)
	_ok(frac > 0.42 and frac < 0.58,
		"crystal gate: asked for 0.50, got %.3f - the hidden depth/size conditions are back" % frac)


## A flake must not fall down the same column forever. Run past a full traversal and
## check that the horizontal positions have genuinely changed.
func _check_column_break() -> void:
	var l: Layer.Snow = Layer.make("snow", _rng(5), {"count": 120, "fall": 0.5})
	var before: Array = []
	for fl: Variant in l._flakes:
		before.append(float(fl["x"]))
	var dt := 1.0 / 30.0
	for i in int(12.0 / dt):
		l.update(_loud(), dt, Vector2(0.9, 0.55))
	var moved := 0
	for i in l._flakes.size():
		if absf(float(l._flakes[i]["x"]) - float(before[i])) > 0.001:
			moved += 1
	print("weather_unit: %d/%d flakes re-sited after 12s" % [moved, l._flakes.size()])
	_ok(moved > l._flakes.size() / 2,
		"columns: most flakes should have been re-sited at a wrap by now, only %d were" % moved)


## Snow that does not fall, told its air and not.
func _check_air() -> void:
	var still := {"count": 60, "fall": 0.0, "hue": 0.5}
	var plain: Layer.Snow = Layer.make("snow", _rng(8), still)
	var told: Layer.Snow = Layer.make("snow", _rng(8),
		still.merged({"breeze": 0.3, "tumble": true, "hue_spread": 0.05, "glow": 0.1}))
	var same := 0
	for i in 60:
		same += 1 if plain._flakes[i]["size"] == told._flakes[i]["size"] and plain._flakes[i]["x"] == told._flakes[i]["x"] else 0
	_ok(same == 60, "air: being told it must move no other draw (%d of 60 flakes as they were)" % same)
	var from: Array[Dictionary] = []
	for fl: Dictionary in told._flakes:
		from.append(fl.duplicate())
	var turns := told._turns.duplicate()
	var stood: Array[Dictionary] = []
	for fl: Dictionary in plain._flakes:
		stood.append(fl.duplicate())
	for i in 90:
		plain.update(_loud(), 1.0 / 30.0, Vector2(0.9, 0.55))
		told.update(_loud(), 1.0 / 30.0, Vector2(0.9, 0.55))
	var carried := 0
	var turned := 0
	var held := 0
	var hues := {}
	for i in 60:
		var fl: Dictionary = told._flakes[i]
		carried += 1 if fl["x"] != from[i]["x"] and fl["y"] != from[i]["y"] else 0
		turned += 1 if told._turns[i] != turns[i] else 0
		held += 1 if plain._flakes[i]["x"] == stood[i]["x"] and absf(float(plain._flakes[i]["y"]) - float(stood[i]["y"])) < 1e-6 \
			else 0
		hues[told._hues[i]] = true
		_ok(absf(told._hues[i] - 0.5) <= 0.0501, "air: a flake's hue strayed to %.3f" % told._hues[i])
	print("weather_unit: %d carried, %d turned, %d hues; untold %d stood still" % [carried, turned, hues.size(), held])
	_ok(carried == 60 and turned == 60 and hues.size() > 50, "air: every flake should drift and turn, each its own hue")
	_ok(held == 60 and plain._hues[0] == 0.5, "air control: snow not told should stand still in one hue")


func _quiet() -> AudioFeatures:
	return AudioFeatures.new()


func _loud() -> AudioFeatures:
	var f := AudioFeatures.new()
	var b := PackedFloat32Array()
	b.resize(64)
	for i in 64:
		b[i] = 0.55
	f.bands = b
	f.energy = 0.45          # a realistic loud passage: energy is a MEAN over 64 bands
	f.bass = 0.7
	f.low_mid = 0.5
	f.mid = 0.45
	f.high = 0.3
	f.treble = 0.25
	f.beat = 0.5
	f.flux = 0.04
	return f
