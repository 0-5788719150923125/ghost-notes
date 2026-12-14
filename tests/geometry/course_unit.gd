extends "res://tests/unit_ok_case.gd"

## A path without an end (src/geometry/course.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=course_unit`)
##
## - however far it is followed, as many stations are held, the place followed stands between them, and the frame is still square.
## - a bend held still brings it round to where it began. Control: none, and it goes straight.
## - a place on it is the same whenever it is asked for, and an eye going along it neither jumps nor stops between stations.
##   Control: read station by station, it does.
## - another kind of thing, from the same path: a spring's wire.

const STEP := 0.5


func _init() -> void:
	_endless()
	_bends()
	_smooth()
	_spring()
	print("course_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A path that bends about each axis by what is told.
func _made(yaw := 0.0, pitch := 0.0, roll := 0.0, long := 40.0, phase := 0.0) -> Course:
	var c := Course.new(STEP, 4, 20)
	c.yaw.wave(yaw, long, phase)
	c.pitch.wave(pitch, long * 0.61, phase)
	c.roll.wave(roll, long * 0.37, phase)
	c.begin()
	return c


func _endless() -> void:
	var c := _made(0.2, 0.1, 0.3)
	var held := c.size()
	var s := 0.0
	var kept := true
	for i in 12000:
		s += 0.31
		c.follow(s)
		kept = kept and c.size() == held and c.from <= s and c.from + STEP * float(held - 3) > s
	var b := c.frames[0]
	_ok(kept, "over %d units of it, %d stations are held about the place followed" % [int(s), held])
	_ok(absf(b.x.dot(b.y)) < 1e-4 and absf(b.x.length() - 1.0) < 1e-4 and absf(b.x.cross(b.y).dot(b.z) - 1.0) < 1e-4,
		"...and its frame is still square")


## Where it stands after [param s] units.
func _after(c: Course, s: float) -> Vector3:
	c.follow(s)
	return c.at(s).origin


func _bends() -> void:
	# (a wave so long that it never falls off its crest: a bend held still)
	var loop := Course.new(STEP, 4, 80)
	loop.pitch.wave(0.2, 1.0e7, PI * 0.5)
	loop.begin()
	var half_way := _after(loop, PI / 0.2).length()
	var back := _after(loop, TAU / 0.2).length()
	_ok(back < 0.1 and half_way > 9.0, "a bend held still brings it round to where it began (%.3f from it)" % back)
	_ok(absf(_after(_made(), 31.4).length() - 31.4) < 1e-3, "control: with none it goes straight")


func _smooth() -> void:
	var c := _made(0.25, 0.2, 0.2)
	c.follow(10.0)
	var place := c.at(11.3).origin
	c.follow(12.0)
	_ok(c.at(11.3).origin.is_equal_approx(place), "a place on it is the same whenever it is asked for")
	_ok(_jolt(func(s: float) -> Vector3: return c.at(s).origin) < 0.02, "an eye along it keeps its way (%.4f)" % _jolt(func(s: float) -> Vector3: return c.at(s).origin))
	_ok(_jolt(func(s: float) -> Vector3: return c.places[floori((s - c.from) / STEP)]) > 0.2, "control: read station by station, it does not")


## The most its way changes from one small step to the next.
func _jolt(at: Callable) -> float:
	var out := 0.0
	var apart := 0.02
	for i in 200:
		var s := 12.0 + float(i) * apart
		var a: Vector3 = at.call(s)
		var b: Vector3 = at.call(s + apart)
		var d: Vector3 = at.call(s + apart * 2.0)
		out = maxf(out, ((d - b) - (b - a)).length() / apart)
	return out


## Bent one way and leaning as it goes, it is a coil: its turns lie beside each other, all as far from one line.
func _spring() -> void:
	var c := Course.new(0.1, 1, 400)
	c.yaw.wave(1.0, 1.0e7, PI * 0.5)
	c.roll.wave(0.15, 1.0e7, PI * 0.5)
	c.begin()
	var turn := TAU / sqrt(1.0 + 0.15 * 0.15)
	var one := c.at(1.0 + turn).origin - c.at(1.0).origin
	var two := c.at(1.0 + turn * 3.0).origin - c.at(1.0 + turn * 2.0).origin
	_ok(one.length() > 0.5 and one.distance_to(two) < 0.05,
		"a spring's wire, from the same path: each turn lies as far on (%.2f, %.2f)" % [one.length(), two.length()])
