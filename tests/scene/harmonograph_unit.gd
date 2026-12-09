extends "res://tests/unit_case.gd"

## harmonograph_unit - a harmonograph's pens ([method Harmonograph.pens]), on a figure of each ratio: as many pens as asked,
## the same from the same seed; each pen's numbers inside its figure's ranges, its weights [1, w2, 1, w2], its hue the mood's
## base to accent within its jitter; an integer pen's frequencies whole and doubled, its trace closed (its span whole turns);
## an epicycle a carrier and a loop of 3 to 9, its second pair a quarter turn on; a detuned pair near its doubled base; a free
## pen four terms of 1 to 5. The control: another seed draws other pens.
##
##     a unit of tests/scene/scene_units_check.gd (`-- --only=harmonograph_unit`)

const RANGES := {"w2": [0.1, 0.3], "span": [2.0, 3.0], "amp": [0.2, 0.4], "damp": [0.0, 0.05], "width": [1.0, 2.0]}

var fails := 0


func _check(ok: bool, what: String) -> void:
	if not ok:
		fails += 1
		printerr("FAIL: ", what)


func _init() -> void:
	var sch := Scheme.among(["teal"], _rng(1))
	for ratio: String in Harmonograph.RATIOS:
		var figure := RANGES.duplicate()
		figure["ratio"] = ratio
		var pens := Harmonograph.pens(_rng(7), figure, 3, 0.8, sch)
		_check(pens.size() == 3 and str(pens) == str(Harmonograph.pens(_rng(7), figure, 3, 0.8, sch)),
			"%s: three pens, the same from the same seed" % ratio)
		_check(str(pens) != str(Harmonograph.pens(_rng(8), figure, 3, 0.8, sch)), "control: %s: another seed draws other pens"
			% ratio)
		for i in pens.size():
			var pen: Dictionary = pens[i]
			var f: Array = pen["f"]
			var ph: Array = pen["ph"]
			var w: Array = pen["w"]
			var turns := float(pen["span"]) / TAU if ratio in ["integer", "epicycle"] else float(pen["span"])
			var hue_off := absf(fposmod(float(pen["hue"]) - sch.hue_at(i, 3) + 0.5, 1.0) - 0.5)
			_check(_in(turns, "span") and _in(float(pen["amp"]), "amp") and _in(float(pen["damp"]), "damp")
				and _in(float(pen["width"]), "width") and w[0] == 1 and w[2] == 1 and w[1] == w[3] and _in(float(w[1]), "w2")
				and hue_off <= 0.02 and is_equal_approx(float(pen["alpha"]), 0.8) and f.size() == 4 and ph.size() == 4,
				"%s pen %d: a number outside its figure, or its weights, hue or alpha wrong: %s" % [ratio, i, pen])
			match ratio:
				"integer":
					_check(f[0] is int and f[2] is int and f[0] >= 2 and f[2] > f[0] and f[1] == f[0] * 2.0 and f[3] == f[2] * 2.0
						and is_equal_approx(float(pen["lead"]), PI / 2.0), "integer pen %d: not whole and doubled: %s" % [i, f])
				"epicycle":
					_check(f[0] == 1 and f[2] == 1 and f[1] == f[3] and int(f[1]) >= 3 and int(f[1]) <= 9
						and is_equal_approx(float(ph[2]) - float(ph[0]), PI / 2.0),
							"epicycle pen %d: not a carrier and a loop: %s" % [i, f])
				"detune":
					_check(float(f[0]) >= 1.6 and float(f[0]) <= 3.4 and f[1] == f[0] * 2.0 and f[3] == f[1]
						and absf(float(f[2]) / float(f[0]) - 1.0) <= 0.03 + 1e-6, "detune pen %d: not a near pair: %s" % [i, f])
				"free":
					_check(f.all(func(x: Variant) -> bool: return float(x) >= 1.0 and float(x) <= 5.0) and pen.get("lead") == null,
						"free pen %d: a term outside 1 to 5: %s" % [i, f])
	print("harmonograph_unit: ", "ok" if fails == 0 else "%d failed" % fails)
	quit(1 if fails > 0 else 0)


func _in(x: float, key: String) -> bool:
	var r: Array = RANGES[key]
	return x >= float(r[0]) - 1e-6 and x <= float(r[1]) + 1e-6


func _rng(seed: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	return r
