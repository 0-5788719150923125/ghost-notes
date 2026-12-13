extends "res://tests/unit_ok_case.gd"

## printed_across_unit - one picture printed across two pages ([PrintedAcross]). Held: the halves meet at the fold, the same size,
## inside the picture and undistorted, whatever its shape; moved all the way left or down they show its edge; printed larger they
## show less of it (control: as large as covers, they show all its width or all its height).


func _init() -> void:
	var page := Rect2(0.0, 0.0, 100.0, 60.0)
	for size: Vector2 in [Vector2(400.0, 100.0), Vector2(90.0, 300.0)]:
		for place: Vector3 in [Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 1.0, 1.0), Vector3(0.4, -0.2, 2.0)]:
			var l := PrintedAcross.half(size, page, 0, place)
			var r := PrintedAcross.half(size, page, 1, place)
			_ok(is_equal_approx(l.end.x, r.position.x) and l.size.is_equal_approx(r.size)
				and is_equal_approx(l.position.y, r.position.y)
				and l.position.x > -1e-3 and l.position.y > -1e-3 and r.end.x < size.x + 1e-3 and r.end.y < size.y + 1e-3
				and is_equal_approx(l.size.x / l.size.y, page.size.x / page.size.y),
				"the halves do not meet inside the picture at its own shape: %s and %s of %s" % [l, r, size])
	var wide := Vector2(400.0, 100.0)
	_ok(is_zero_approx(PrintedAcross.half(wide, page, 0, Vector3(-1.0, 0.0, 1.0)).position.x)
		and is_equal_approx(PrintedAcross.half(wide, page, 0, Vector3(0.0, 1.0, 2.0)).end.y, 100.0),
			"it is not moved to the picture's edge")
	_ok(is_equal_approx(PrintedAcross.half(wide, page, 0).size.y, 100.0)
		and is_equal_approx(PrintedAcross.half(wide, page, 0, Vector3(0.0, 0.0, 2.0)).size.y, 50.0),
			"printed larger it shows as much")
	quit(0 if _fails == 0 else 1)
