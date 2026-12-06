extends "res://tests/unit_case.gd"

## Test for the live show clock's pace ([method Spectrum.paced]). It holds:
##
## - a player whose place moves only as the audio is mixed, a step each mix, is said to be where an even clock is at every
##   frame, to within a millisecond (the control: its place alone stands still for frames and then jumps a whole mix);
## - it never goes back where a mix comes late (the control: place and time since the mix alone do), and goes back with a seek;
## - it is never said past the stream's end;
## - a difference of two counts held still ([method Spectrum.steadied]): one read astray is passed over, a change said twice
##   running is taken (the control: said once, it is not).
##
## Run: a unit of tests/audio/audio_units_check.gd (`-- --only=clock_pace_unit`)

const Clock := preload("res://src/audio/spectrum.gd")

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("ok    " + what)
	else:
		_fails += 1
		print("FAIL  " + what)


func _init() -> void:
	# a player mixed every 85 ms, frames every 16.7 ms: the mix lands part way through a frame
	var mix := 0.085
	var frame := 1.0 / 60.0
	var was := 0.0
	var worst := 0.0
	var stood := 0
	var raw_was := -1.0
	for i in range(1, 400):
		var t := float(i) * frame + 0.004
		var place := floorf(t / mix) * mix
		var since := t - place
		was = Clock.paced(place, since, was)
		worst = maxf(worst, absf(was - t))
		stood += 1 if place == raw_was else 0
		raw_was = place
	_ok(worst < 0.001, "a player mixed every 85 ms is said to be where an even clock is, to %.2f ms" % (worst * 1000.0))
	_ok(stood > 200, "the control: its place alone stands still in %d of 399 frames" % stood)
	# a mix come late: the place has not stepped yet and the time since the last mix has wrapped
	var late := Clock.paced(1.0, 0.002, 1.08)
	_ok(is_equal_approx(late, 1.08), "a mix come late never takes the clock back (%.3f)" % late)
	_ok(1.0 + 0.002 < 1.08, "the control: the place and the time since its mix alone go back there")
	var sought := Clock.paced(0.5, 0.002, 1.08)
	_ok(is_equal_approx(sought, 0.502), "a seek takes it back (%.3f)" % sought)
	_ok(is_equal_approx(Clock.paced(9.98, 0.06, 9.97, 10.0), 10.0), "it is never said past the stream's end")
	var held := 4.0
	var doubted := false
	var saw: Array = []
	for said: Variant in [4.0005, 4.085, 4.0, 4.2, 4.2, 4.2004]:
		var kept: Array = Clock.steadied(held, said, doubted)
		held = kept[0]
		doubted = kept[1]
		saw.append(held)
	_ok(saw == [4.0, 4.0, 4.0, 4.0, 4.2, 4.2], "one read astray is passed over and a change said twice is taken: %s" % str(saw))
	print("clock_pace_unit: %s (%d failures)" % ["OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)
