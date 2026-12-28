extends "res://tests/unit_ok_case.gd"

## A sheet drawn for print (src/render/print_sheet.gd): a unit of tests/render/render_units_check.gd (`--
## --only=print_sheet_unit`)
##
## - a box inside another in one fill cuts it (control: put down on its own, it covers it).
## - a picture stands where it is put, cropped to its place at its middle, and what is put down after it is over it.
## - y runs up: what is at the sheet's foot is at a picture's bottom.
## - a PDF says the sheet's own size, and every place its list gives is an object's.


func _init() -> void:
	var s := PrintSheet.new(Vector2(100, 50))
	var red := Color(1, 0, 0)
	s.fill([PrintSheet.ring_of(Rect2(0, 0, 40, 40)), PrintSheet.ring_of(Rect2(10, 10, 20, 20))] as Array[PackedVector2Array], red)
	var img := s.image(200)
	_ok(img != null and img.get_size() == Vector2i(200, 100), "a picture as wide as asked, in the sheet's shape")
	_ok(_is(img, 10, 90, red) and _is(img, 40, 60, Color.WHITE), "a box inside another in one fill cuts it")
	_ok(_is(img, 10, 10, Color.WHITE), "...and y runs up from the foot")
	s.box(Rect2(10, 10, 20, 20), red)
	_ok(_is(s.image(200), 40, 60, red), "control: put down on its own it covers it")
	var p := Image.create(4, 2, false, Image.FORMAT_RGB8)
	p.fill(Color(0, 0, 1))
	p.fill_rect(Rect2i(1, 0, 2, 2), Color(0, 1, 0))
	s.put(p, Rect2(60, 10, 20, 20))
	s.box(Rect2(60, 10, 5, 20), red)
	img = s.image(200)
	_ok(_is(img, 150, 60, Color(0, 1, 0)), "a picture where it is put, its middle kept")
	_ok(_is(img, 124, 60, red), "...and what comes after it over it")
	var pdf := s.pdf("Tëst")
	var text := _ascii(pdf)
	_ok(text.begins_with("%PDF-1.4") and text.contains("/MediaBox [0 0 100.0000 50.0000]"), "a PDF of the sheet's own size")
	var at := int(text.get_slice("startxref\n", 1).get_slice("\n", 0))
	_ok(text.substr(at, 4) == "xref", "its list is where it says")
	var right := true
	var n := 0
	for m in RegEx.create_from_string("(\\d{10}) 00000 n").search_all(text):
		n += 1
		right = right and text.substr(int(m.get_string(1))).begins_with("%d 0 obj" % n)
	_ok(right and n == 6, "every place in it is an object's (%d)" % n)
	print("print_sheet_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _is(img: Image, x: int, y: int, c: Color) -> bool:
	var p := img.get_pixel(x, y)
	return absf(p.r - c.r) + absf(p.g - c.g) + absf(p.b - c.b) < 0.05


# (a letter a byte, whatever the bytes are)
static func _ascii(bytes: PackedByteArray) -> String:
	var out := PackedStringArray()
	for b in bytes:
		out.append(char(b) if b > 0 and b < 128 else "?")
	return "".join(out)
