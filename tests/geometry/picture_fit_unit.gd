extends "res://tests/unit_ok_case.gd"

## picture_fit_unit - a picture fitted to a place ([PictureFit]): a poster for a hoarding, a map unrolled over a table.
##
## - Covering, it keeps the place's shape and its own middle, whole one way; whole inside, it keeps its own shape and the place's
##   middle (control: one of the place's own shape is uncut either way).
## - Swept over, the rows above the hand's are whole and its own as far as it has come, from the right on a row going back; the
##   parts never lie over each other, and what is swept only grows (control: at the start, nothing).
## - A part shows its own part of the picture: the parts of a swept picture, put together, are the picture.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=picture_fit_unit`)


func _init() -> void:
	var tall := PictureFit.cover(Vector2(600, 900), Vector2(400, 100))
	var wide := PictureFit.cover(Vector2(900, 300), Vector2(100, 100))
	_ok(tall.is_equal_approx(Rect2(0, 375, 600, 150)) and wide.is_equal_approx(Rect2(300, 0, 300, 300)),
		"over a place, cut evenly off both ends")
	_ok(PictureFit.cover(Vector2(50, 20), Vector2(5, 2)).is_equal_approx(Rect2(0, 0, 50, 20)),
		"control: one of its shape is uncut")
	var hung := PictureFit.contain(Vector2(600, 900), Rect2(10, 20, 300, 300))
	_ok(hung.is_equal_approx(Rect2(60, 20, 200, 300)), "inside a place, whole and in its middle (%s)" % hung)
	var table := Rect2(0, 0, 400, 200)
	var map := Rect2(50, 0, 300, 200)
	_ok(PictureFit.swept(map, table, Vector2(0, 0), 4).is_empty(), "control: nothing swept at the start")
	var going := PictureFit.swept(map, table, Vector2(150, 25), 4)
	var back := PictureFit.swept(map, table, Vector2(150, 75), 4)
	_ok(going.size() == 1 and going[0].is_equal_approx(Rect2(50, 0, 100, 50)), "a row as far as the hand has come (%s)" % [going])
	_ok(back.size() == 2 and back[0].is_equal_approx(Rect2(50, 0, 300, 50)) and back[1].is_equal_approx(Rect2(150, 50, 200, 50)),
		"a row going back, from the right, under the rows done (%s)" % [back])
	var most := 0.0
	var grows := true
	var apart := true
	for row in 4:
		for step in 21:
			var x := 400.0 * float(step) / 20.0
			var parts := PictureFit.swept(map, table, Vector2(x if row % 2 == 0 else 400.0 - x, 50.0 * float(row) + 25.0), 4)
			var area := 0.0
			for part in parts:
				area += part.get_area()
			grows = grows and area >= most - 0.01
			most = area
			apart = apart and (parts.size() < 2 or not parts[0].intersects(parts[1]))
	_ok(grows and apart and is_equal_approx(most, map.get_area()), "it only grows, to the whole")
	var shown := PictureFit.part_of(Vector2(600, 400), map, back[1])
	_ok(shown.is_equal_approx(Rect2(200, 100, 400, 100)), "a part shows its own part of the picture (%s)" % shown)
	quit(0 if _fails == 0 else 1)
