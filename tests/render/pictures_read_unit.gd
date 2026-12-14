extends "res://tests/unit_ok_case.gd"

## pictures_read_unit - pictures read from files away from the app's thread ([PicturesRead]): three swatches on a paint shop's
## shelf, by a shelf mark. No renderer.
##
## - One asked for every frame is none until it lands, then there; one asked for now is there at once (control: one with no file
##   is none either way, and asked for again is read no more).
## - Its size is known before it lands. No more than a few land in a frame.
## - A drawing is had as its ink alone, cropped, in the ink asked for.
## - Pictures let go are read again: another file, another picture.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=pictures_read_unit`)

const MANY := 7


func _init() -> void:
	var dir := OS.get_cache_dir().path_join("ghost_pictures_read_unit")
	DirAccess.make_dir_recursive_absolute(dir)
	for i in MANY:
		var swatch := Image.create(16 + i, 8, false, Image.FORMAT_RGBA8)
		swatch.fill(Color(float(i) / MANY, 0.5, 0.2))
		swatch.save_png(dir.path_join("mark_%d.png" % i))
	var shelf := PicturesRead.new(func(mark: String) -> String: return dir.path_join("mark_%s.png" % mark) if mark != "none" else "")
	_ok(shelf.texture_for("0", false) == null and shelf.size_of("1") == Vector2(17.0, 8.0) and shelf.textures.is_empty(),
		"one asked for each frame is not there yet, its size known before it")
	_ok(shelf.texture_for("2").get_width() == 18 and shelf.texture_for("none") == null and shelf.texture_for("99") == null
		and shelf.size_of("99") == Vector2.ZERO, "one asked for now is there at once (control: one with no file is none)")
	shelf.warm(range(MANY).map(func(i: int) -> String: return str(i)))
	for path: String in shelf._loading:
		while not WorkerThreadPool.is_task_completed(int((shelf._loading[path] as Dictionary)["task"])):
			OS.delay_msec(1)
	var before := shelf.textures.size()
	shelf.land()
	shelf.land()
	var landed := shelf.textures.size() - before
	_ok(landed == PicturesRead.LAND_PER_FRAME, "a few land in a frame, the rest in the next (%d)" % landed)
	for i in MANY:
		_ok(shelf.texture_for(str(i)).get_width() == 16 + i, "swatch %d is its own" % i)
	var was := shelf.texture_for("3")
	_ok(shelf.texture_for("3") == was, "one read is kept")
	var other := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	other.fill(Color.WHITE)
	other.fill_rect(Rect2i(10, 10, 12, 20), Color.BLACK)
	other.save_png(dir.path_join("mark_3.png"))
	shelf.forget()
	_ok(shelf.texture_for("3").get_width() == 40, "let go, it is read again as its file is now")
	var ink := shelf.inked("3", Color.RED).get_image()
	_ok(ink.get_width() == 24 and ink.get_height() == 32 and ink.get_pixel(12, 16).is_equal_approx(Color.RED)
		and ink.get_pixel(1, 1).a == 0.0,
		"a drawing is its ink alone, cropped to it (%d by %d)" % [ink.get_width(), ink.get_height()])
	_painted_over(dir.path_join("mark_4.png"))
	shelf.release()
	_ok(shelf._loading.is_empty(), "nothing is left being read")
	Files.remove_tree(dir)
	print("pictures_read_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


## A file asked for by its path, painted again under its own name: what was there stays up until the new one lands, and what its
## owner measures is the new one's (control: asked again with its file unchanged, nothing is read).
func _painted_over(path: String) -> void:
	var shelf := PicturesRead.new(Callable())
	shelf.measure = func(img: Image) -> int: return img.get_width()
	var first := shelf.latest(path)
	_ok(first.get_width() == 20 and shelf.measured(path) == 20 and shelf.latest(path, false) == first and not shelf.reading(),
		"a file is read once while it is as it was, and measured as it is read")
	var again := Image.create(50, 8, false, Image.FORMAT_RGBA8)
	again.fill(Color.WHITE)
	again.save_png(path)
	shelf._times[path] = 0
	_ok(shelf.latest(path, false) == first and shelf.reading(), "painted over, the one before stays up while it is read")
	while not shelf.take():
		OS.delay_msec(1)
	_ok(shelf.latest(path, false).get_width() == 50 and shelf.measured(path) == 50 and not shelf.reading(),
		"then the new one, and its measure")
	shelf.keep_only("/nowhere")
	_ok(shelf.textures.is_empty() and shelf.measured(path, -1) == -1, "let go with its folder")
