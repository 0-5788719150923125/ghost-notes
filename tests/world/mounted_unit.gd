extends "res://tests/unit_ok_case.gd"

## mounted_unit - a picture mounted on a plate ([Mounted]), with no tree, on a print in a wide white frame:
##
## - a picture painted to its edges stands whole on its plate, filling it one way, its frame as wide as its row says all round;
##   moved, it goes to the plate's edge and no farther (the control: unmoved, it is in the middle);
## - one on a plain ground lies on that ground, its subject no more of the plate than asked, so a small subject is not a small
##   picture (the control: read as painted to its edges, the same picture is framed);
## - what a picture is, read from its pixels: a mark on a plain ground found where it is, a gradient no ground;
## - with no picture it is hidden.
##
##     a unit of tests/world/world_units_check.gd (`-- --only=mounted_unit`)

const PRINT := {"label": "Print", "blurb": "A print in a wide white frame.", "frame": "#ffffff", "frame_wide": 0.05, "rough": 0.9}


func _init() -> void:
	_ok(Schema.problems(PRINT, Mounted.SCHEMA, "row").is_empty(), "the print's row reads")
	var m := Mounted.new(PRINT)
	var size := Vector2(0.6, 0.4)
	var tex := ImageTexture.create_from_image(Image.create(300, 300, false, Image.FORMAT_RGB8))
	m.lay(size, tex, null, 1.0, 1.0, Vector2.ZERO, 0.001)
	var pic: Vector2 = m.picture_now()["size"]
	var mid: Vector3 = m.picture_now()["at"]
	var under := m.under_now()
	_ok(pic.is_equal_approx(Vector2(0.4, 0.4)) and (under["size"] as Vector2).is_equal_approx(pic + Vector2.ONE * 0.06)
		and (under["color"] as Color) == Color.WHITE,
		"painted to its edges, it stands whole, framed as its row says (%s in %s)" % [pic, under["size"]])
	m.lay(size, tex, null, 1.0, 1.0, Vector2(9.0, 0.0), 0.001)
	_ok(absf((m.picture_now()["at"] as Vector3).x - 0.1) < 1e-5 and absf(mid.x) < 1e-6,
		"moved, it goes to the plate's edge and no farther")
	var img := Image.create(400, 400, false, Image.FORMAT_RGB8)
	img.fill(Color(0.8, 0.7, 0.5))
	img.fill_rect(Rect2i(100, 50, 100, 300), Color(0.1, 0.1, 0.3))
	var seen := Mounted.Seen.of(img)
	_ok(seen.plain and absf(seen.ground.g - 0.7) < 0.01 and seen.subject.position.distance_to(Vector2(0.25, 0.125)) < 0.03
		and seen.subject.size.distance_to(Vector2(0.25, 0.75)) < 0.06,
		"a mark on a plain ground is found where it is (%s)" % seen.subject)
	m.lay(size, tex, seen, 0.5, 1.0, Vector2.ZERO, 0.001)
	_ok((m.under_now()["size"] as Vector2) == size and (m.under_now()["color"] as Color) == seen.ground
		and absf((m.picture_now()["size"] as Vector2).y * seen.subject.size.y - 0.2) < 1e-4,
			"on a plain ground it lies on that ground, its subject as much of the plate as asked")
	for y in 400:
		img.fill_rect(Rect2i(0, y, 400, 1), Color(float(y) / 400.0, 0.3, 0.6))
	_ok(not Mounted.Seen.of(img).plain and not Mounted.Seen.of(null).plain, "a gradient is no ground, nor is nothing")
	m.lay(size, null, seen, 1.0, 1.0, Vector2.ZERO, 0.001)
	_ok(not m.visible, "with no picture it is hidden")
	m.free()
	print("mounted_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
