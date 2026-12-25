extends "res://tests/unit_ok_case.gd"

## steady_pace_unit - the rate a playing show is held to ([SteadyPace]).
##
## - A rate is one the screen shows evenly, the most the frames can keep to, and never under the least there is.
## - Frames that miss their time bring it down within two seconds, a lone long one does not (CONTROL: it is as long).
## - It goes up again only after a good while with room to spare, and not at all where they would just fit.


func _init() -> void:
	_ok(SteadyPace.rate(10.0, 160.0, 60) == 53 and SteadyPace.rate(24.0, 160.0, 60) == 40 and SteadyPace.rate(26.0, 160.0, 60)
		== 32,
		"a screen of 160 is shown 53, 40 or 32")
	_ok(SteadyPace.rate(10.0, 60.0, 60) == 60 and SteadyPace.rate(20.0, 60.0, 60) == 30 and SteadyPace.rate(900.0, 60.0, 60)
		== 15,
		"one of 60 is shown 60 or 30, and 15 at the least")
	var pace := SteadyPace.new()
	pace.begin(60.0, 60)
	_ok(_run(pace, 3.0, func(i: int) -> float: return 90.0 if i == 40 else 12.0) == 60, "a lone long frame changes nothing")
	_ok(_run(pace, 2.0, func(i: int) -> float: return 90.0 if i % 4 == 0 else 12.0) < 60, "CONTROL: many of them do")
	pace.begin(60.0, 60)
	_ok(_run(pace, 2.0, func(_i: int) -> float: return 24.0) == 30, "frames that miss their time bring it down")
	_ok(_run(pace, 3.0, func(_i: int) -> float: return 10.0) == 30, "it is not up again at once")
	_ok(_run(pace, 5.0, func(_i: int) -> float: return 10.0) == 60, "...but after a good while")
	pace.begin(60.0, 60)
	_run(pace, 2.0, func(_i: int) -> float: return 24.0)
	_ok(_run(pace, 12.0, func(_i: int) -> float: return 16.0) == 30, "nor where they would only just fit")
	print("steady_pace_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _run(pace: SteadyPace, secs: float, busy: Callable) -> int:
	var t := 0.0
	var i := 0
	while t < secs:
		var ms := float(busy.call(i))
		var d := maxf(ms * 0.001, 1.0 / pace.rate_now)
		pace.step(ms, d)
		t += d
		i += 1
	return pace.rate_now
