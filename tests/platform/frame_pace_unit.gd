extends "res://tests/unit_ok_case.gd"

## frame_pace_unit - how evenly pictures come ([FramePace]).
##
## - Even ones are said to be, at their rate. The same rate come unevenly is told apart (THE CONTROL: the rate alone is the same).
## - A stop in the middle is no late picture, and too few say nothing.


func _init() -> void:
	var even := _of(func(_i: int) -> int: return 33000)
	var rough := _of(func(i: int) -> int: return 13000 if i % 2 == 0 else 53000)
	_ok(absf(float(even["rate"]) - 30.3) < 0.2 and float(even["late"]) == 0.0, "even ones: %s" % even)
	_ok(absf(float(rough["rate"]) - float(even["rate"])) < 0.5, "CONTROL: uneven ones come as many a second")
	_ok(float(rough["most"]) > 50.0 and float(even["most"]) < 34.0, "...and are told apart: %s" % rough)
	var stopped := _of(func(i: int) -> int: return 9000000 if i == 40 else 33000)
	_ok(float(stopped["longest"]) < 40.0, "a stop is not counted")
	var few := FramePace.new()
	for i in 5:
		few.came(1000 + i * 33000)
	_ok(few.end().is_empty(), "a few say nothing")
	print("frame_pace_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _of(gap: Callable) -> Dictionary:
	var pace := FramePace.new()
	var at := 1000
	for i in 90:
		pace.came(at)
		at += int(gap.call(i))
	return pace.told()
