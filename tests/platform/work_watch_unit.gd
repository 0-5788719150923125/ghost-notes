extends "res://tests/unit_ok_case.gd"

## work_watch_unit - work beginning or ending told once ([WorkWatch]): a follower is called at the next tell after [method
## WorkWatch.moved], however many times it moved, and not again until it moves again; one whose object is freed is dropped;
## one follower is followed once however often it asks. The control: a tell with nothing moved calls no one.
##
##   a unit of tests/platform/platform_units_check.gd (`-- --only=work_watch_unit`)


class Counter:
	var n := 0

	func told() -> void:
		n += 1


func _init() -> void:
	var c := Counter.new()
	WorkWatch.follow(c.told)
	WorkWatch.follow(c.told)
	WorkWatch.tell()                 # whatever moved before this unit
	c.n = 0
	WorkWatch.tell()
	_ok(c.n == 0, "THE CONTROL: a tell with nothing moved calls no one (%d)" % c.n)
	WorkWatch.moved()
	WorkWatch.moved()
	WorkWatch.tell()
	_ok(c.n == 1, "work moved twice is told once, to a follower that asked twice (%d)" % c.n)
	WorkWatch.tell()
	_ok(c.n == 1, "...and not again until it moves again (%d)" % c.n)
	var gone := Counter.new()
	WorkWatch.follow(gone.told)
	gone = null
	WorkWatch.moved()
	WorkWatch.tell()
	_ok(c.n == 2, "a follower freed is dropped, and the rest are told (%d)" % c.n)
	quit(0 if _fails == 0 else 1)
