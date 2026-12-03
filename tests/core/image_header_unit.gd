extends "res://tests/unit_case.gd"

## image_header_unit - a picture's size read from its file's header alone ([ImageHeader]). No renderer.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=image_header_unit`)
##
## - PNG, JPEG and lossy and lossless WebP files of an odd size each say that size, as the decoded image has it.
## - A file that is no picture, a picture cut short and no file say zero (control: the whole picture reads).

const DIR := "user://image_header_unit"

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


func _initialize() -> void:
	print("image_header_unit")
	DirAccess.make_dir_recursive_absolute(DIR)
	var img := Image.create(173, 91, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.4, 0.2, 0.7))
	var files := {"png": img.save_png(DIR.path_join("a.png")), "jpg": img.save_jpg(DIR.path_join("a.jpg")),
		"webp": img.save_webp(DIR.path_join("a.webp"), true, 0.7), "lossless": img.save_webp(DIR.path_join("b.webp"))}
	for k in files:
		var path := DIR.path_join({"png": "a.png", "jpg": "a.jpg", "webp": "a.webp", "lossless": "b.webp"}[k])
		_ok(files[k] == OK and ImageHeader.size_of(path) == Vector2i(173, 91),
			"a %s says its size (%s)" % [k, str(ImageHeader.size_of(path))])
	var f := FileAccess.open(DIR.path_join("words.png"), FileAccess.WRITE)
	f.store_string("not a picture at all, only words long enough to be read as a header")
	f.close()
	var whole := FileAccess.get_file_as_bytes(DIR.path_join("a.png"))
	f = FileAccess.open(DIR.path_join("cut.png"), FileAccess.WRITE)
	f.store_buffer(whole.slice(0, 12))
	f.close()
	_ok(ImageHeader.size_of(DIR.path_join("words.png")) == Vector2i.ZERO
		and ImageHeader.size_of(DIR.path_join("cut.png")) == Vector2i.ZERO
		and ImageHeader.size_of(DIR.path_join("none.png")) == Vector2i.ZERO,
		"no picture, a picture cut short and no file say zero (control: the whole one reads)")
	for n in ["a.png", "a.jpg", "a.webp", "b.webp", "words.png", "cut.png"]:
		DirAccess.remove_absolute(DIR.path_join(n))
	DirAccess.remove_absolute(DIR)
	print("image_header_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
