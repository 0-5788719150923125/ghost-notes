extends SceneTree

## table_pictures_check - what an episode's painters land while the table plays ([CardsPart]): never read on the app's thread,
## never looked for each second. It holds:
##
## - a picture asked for while the table plays (in the tree, a worker's to build) is read on a worker: none at first, then it
##   lands - a texture, its foil key and its small linear copy - and the table is told to look again; asked again, it is the same
##   texture and no read (control: where a render or a test waits for nothing, it is read at once);
## - the episode's files are watched ([FileWatch]): one of them changed tells the table to look again (control: a file it does not
##   read, changed, does not).
##
##   godot --headless --path . --script tests/world/table_pictures_check.gd

const DIR := "user://table_pictures_check"

var _fails := 0


func _initialize() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails += 1


func _run() -> void:
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var card := dir.path_join("card_1.png")
	_painted(card, 0.2)
	var tf := CardsPart.made()
	root.add_child(tf.format)
	CardsPart.away_in_tests = true
	var at_once: Texture2D = tf._picture(card)
	var asked := tf._loading.has(card)
	tf._pics_dirty = false
	var landed := false
	for i in 300:
		await process_frame
		tf._take_pictures()
		if tf._textures.has(card):
			landed = true
			break
	var tex: Texture2D = tf._textures.get(card)
	var small: Variant = tf._textures.get(card + "|small")
	_ok(at_once == null and asked and landed and tex != null and tf._pics_dirty and tf._textures.get(card + "|key") is Vector2
		and small is Image and (small as Image).get_size() == Vector2i(96, 64),
		"a picture asked for while the table plays is read on a worker: none at first, then a texture, its key and its small copy, and the table looks again")
	_ok(tf._picture(card) == tex and tf._loading.is_empty(), "...asked again, the same texture and no read")
	CardsPart.away_in_tests = false
	var back := dir.path_join("back.png")
	_painted(back, 0.6)
	var now: Texture2D = tf._picture(back)
	_ok(now != null and tf._loading.is_empty(), "the control: where a test waits for nothing, it is read at once")
	# watched: a file the table reads, changed, tells it to look again; one it does not read, not
	tf._watch_files(dir)
	FileWatch.look()
	tf._pics_dirty = false
	var other := dir.path_join("notes.txt")
	var f := FileAccess.open(other, FileAccess.WRITE)
	f.store_string("not the table's")
	f.close()
	FileWatch.look()
	var stray := tf._pics_dirty
	_painted(dir.path_join("surface.png"), 0.4)
	FileWatch.look()
	_ok(tf._pics_dirty and not stray,
		"a file of the episode the table reads, landed, tells it to look again (control: another file, not)")
	tf.format.queue_free()
	for name in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(name))
	DirAccess.remove_absolute(dir)
	print("table_pictures_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A small painting at [param path]: a ramp from [param lo] up.
static func _painted(path: String, lo: float) -> void:
	var img := Image.create(64, 96, false, Image.FORMAT_RGB8)
	for y in 96:
		for x in 64:
			var v := lo + (1.0 - lo) * float(x + y) / 160.0
			img.set_pixel(x, y, Color(v, v * 0.9, v * 0.7))
	img.save_png(path)
