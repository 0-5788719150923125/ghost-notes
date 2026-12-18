extends "res://tests/unit_ok_case.gd"

## Where the eye stands in a world seen through another's back ([WindowEye]): in the long street nearest its place, along the band
## on a ribbon; inside that street for the whole of any show, drifting one way; turned as far as the show's eye has turned, level
## over its ground wherever the band has got to. CONTROLS: no street, and it holds still; on level ground the street across wins
## where it is the nearer.


static func _line(a: Vector3, b: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in 41:
		out.append(a.lerp(b, float(i) / 40.0))
	return out


func _init() -> void:
	var down := _line(Vector3(0.2, 0.0, -3.0), Vector3(0.2, 0.0, 3.0))
	var across := _line(Vector3(-2.0, 0.0, 0.05), Vector3(2.0, 0.0, 0.05))
	var band := Ribbon.of({"width": 440, "thick": 10, "ahead": [{"length": 2400, "bend": 340, "aside": 500}],
		"behind": [{"length": 2400, "bend": 340, "aside": 500}]})
	var spec := {"at": [0.0, 0.0], "height": 4.0, "speed": 2.0, "rise": 0.0}
	var e := WindowEye.of(spec, [across, down], band)
	var start := band.frame(-100.0)
	var first := e.seen(0.0, 100.0, Vector2.ZERO)
	_ok(first.origin.distance_to(start * Vector3(0.2, 0.04, 0.0)) < 0.02,
		"in the street along the band, its place passed halfway through the show (%s)" % first.origin)
	_ok((-first.basis.z).dot(start.basis.z) > 0.999 and first.basis.y.dot(start.basis.y) > 0.999,
		"looking along the band, its ground down")
	var last := e.seen(100.0, 100.0, Vector2.ZERO)
	_ok(last.origin.distance_to(band.frame(100.0) * Vector3(0.2, 0.04, 0.0)) < 0.02, "at its speed the whole show")
	var long := e.seen(5000.0, 5000.0, Vector2.ZERO)
	_ok(long.origin.distance_to(band.frame(270.0) * Vector3(0.2, 0.04, 0.0)) < 0.05,
		"a show too long for its street: slower, never out of it")
	var round := e.seen(0.0, 100.0, Vector2(PI * 0.5, 0.0))
	_ok(absf((-round.basis.z).dot(start.basis.z)) < 0.001 and round.basis.y.dot(start.basis.y) > 0.999,
		"turned a quarter round as the show's eye is, and level still")
	var flat := WindowEye.of(spec, [across, down], null).seen(50.0, 100.0, Vector2.ZERO)
	_ok(absf(flat.basis.z.x) > 0.999, "CONTROL: on level ground the nearer street, across")
	var none := WindowEye.of(spec, [], band)
	_ok(none.seen(0.0, 100.0, Vector2.ZERO).is_equal_approx(none.seen(90.0, 100.0, Vector2.ZERO)),
		"CONTROL: no street, and it holds still")
	var a := EyeShot.of(Vector3.ZERO, Vector3(0.0, 0.0, 1.0), 50.0)
	var b := EyeShot.of(Vector3.ZERO, Vector3(1.0, 0.0, 1.0), 50.0)
	var by := WindowEye.turn(WindowEye.facing(a), WindowEye.facing(b))
	var turned := Basis(Vector3.UP, by.x) * Vector3(0.0, 0.0, 1.0)
	_ok(turned.is_equal_approx(Vector3(1.0, 0.0, 1.0).normalized()), "what is told is the turn from the one to the other (%s)"
		% by)
	quit(0 if _fails == 0 else 1)
