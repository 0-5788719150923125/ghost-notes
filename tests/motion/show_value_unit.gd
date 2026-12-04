extends "res://tests/unit_case.gd"

## show_value_unit - one property's value as the show plays ([code]src/motion/show_value.gd[/code]), read by one call
## whatever its source. No renderer.
##
##   a unit of tests/motion/motion_units_check.gd (`-- --only=show_value_unit`)
##
## - A constant is itself; a signal is a feature through its mapping, one band, or show time looped by its period; keys are
##   read at show time, a jump where two share a time, held after the last, taken round when told to repeat.
## - A signal that eases comes part of the way to a step, and one that sums adds once a frame however often it is read.
## - An unknown signal is an error that names it. Controls: show time with no period does not come round, and a clean
##   value's error is empty.

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	var now := ShowValue.Now.new()
	now.features.energy = 0.6
	now.features.bands.resize(AudioFeatures.BAND_COUNT)
	now.features.bands[3] = 0.75
	var constant := ShowValue.of(0.4)
	var energy := ShowValue.of({"signal": "energy", "times": 0.5, "plus": 0.1})
	var band := ShowValue.of({"signal": "band", "band": 3})
	var looped := ShowValue.of({"signal": "time", "period": 4.0})
	var unlooped := ShowValue.of({"signal": "time"})
	var keyed := ShowValue.of({"keys": [{"t": 0.0, "v": 0.0}, {"t": 2.0, "v": 1.0, "ease": "linear"}]})
	var jumped := ShowValue.of({"type": "whole", "keys": [{"t": 0.0, "v": 1}, {"t": 1.0, "v": 2}, {"t": 1.0, "v": 5}]})
	var repeated := ShowValue.of({"keys": [{"t": 0.0, "v": 0.0}, {"t": 2.0, "v": 1.0, "ease": "linear"}], "repeat": 2.0})
	now.t = 1.0
	_ok(constant.at(now) == 0.4 and not constant.moves(), "a constant is itself")
	_ok(is_equal_approx(float(energy.at(now)), 0.4) and energy.moves(), "a feature through its mapping: 0.6 x 0.5 + 0.1")
	_ok(is_equal_approx(float(band.at(now)), 0.75), "one band of the spectrum")
	_ok(is_equal_approx(float(keyed.at(now)), 0.5), "keys read at show time: halfway between 0 and 1")
	_ok(jumped.at(now) == 5, "keys at one time are a jump, the later written from then on")
	var at1 := float(looped.at(now))
	var plain1 := float(unlooped.at(now))
	var rep1 := float(repeated.at(now))
	now.frame += 1
	now.t = 5.0
	_ok(float(looped.at(now)) == at1, "show time looped by its period comes round: 1 s and 5 s alike")
	_ok(float(unlooped.at(now)) != plain1, "control: show time with no period does not come round")
	now.t = 3.0
	_ok(is_equal_approx(float(repeated.at(now)), rep1), "keys told to repeat are taken round: 1 s and 3 s alike")
	_ok(is_equal_approx(float(keyed.at(now)), 1.0), "keys hold their last value after it")
	# eased and summed: moved once a frame, however often read
	var eased := ShowValue.of({"signal": "energy", "smooth": 0.5})
	var summed := ShowValue.of({"signal": "energy", "sum": true})
	var later := ShowValue.Now.new()
	later.dt = 0.1
	later.features.energy = 0.0
	later.frame = 1
	eased.at(later)
	summed.at(later)
	later.features.energy = 1.0
	for i in 3:
		later.frame += 1
		eased.at(later)
		eased.at(later)
		summed.at(later)
		summed.at(later)
	var e := float(eased.at(later))
	_ok(e > 0.0 and e < 1.0, "an eased signal comes part of the way to a step (%.3f)" % e)
	_ok(is_equal_approx(float(summed.at(later)), 0.3), "a summed signal adds once a frame, read twice a frame (%.3f)"
		% float(summed.at(later)))
	var unknown := ShowValue.of({"signal": "loudness"})
	_ok(unknown.error.contains("loudness"), "an unknown signal is an error that names it")
	_ok(energy.error.is_empty() and keyed.error.is_empty(), "control: a clean value's error is empty")
	print("show_value_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
