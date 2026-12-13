extends SceneTree

## sticker_look_probe - a sticker book's pages seen ([CutoutBook], next/tabletop.md): its pages laid one after another, every
## `--every` seconds, and frames written at the moments asked - a page held, the glide between two on one set, a wipe to another.
## A probe, for looking: it needs a real renderer.
##
##     tests/run_quiet.sh -- tests/legacy/bespoke/sticker_look_probe.gd --dir <folder with game.json and its pictures> --out <dir>
##         [--every 3] [--times 0.5,3.2,6.1] [--portrait] [--lines Juno:12.5:15.5,Karma:16.3:19.5]
##
## The folder is an episode's (`set_K.png`, `model_K.png`, `pose_K.png`, `thing_K.png`, `poses_K.json`, `game.json`) or one made
## by hand like it. `--lines` are lines heard, `who:from:to` in show time, so the book covers its talk ([Coverage]) and mouths
## move; a speaker is a voice of the game's `people` (the first runs the game).

var _args := {}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var argv := OS.get_cmdline_user_args() + OS.get_cmdline_args()
	for i in argv.size():
		if String(argv[i]).begins_with("--") and i + 1 < argv.size() and not String(argv[i + 1]).begins_with("--"):
			_args[String(argv[i]).trim_prefix("--")] = String(argv[i + 1])
		elif String(argv[i]) == "--portrait":
			_args["portrait"] = "1"
	var dir := String(_args.get("dir", ""))
	var out := String(_args.get("out", ""))
	var game: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("game.json")))
	if not (game is Dictionary) or out.is_empty():
		printerr("sticker_look_probe: --dir <folder with game.json> --out <dir>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var every := float(_args.get("every", "3"))
	var book := CutoutBook.new(game, dir, PageStaging.of("front_row", 9.0 / 16.0 if _args.has("portrait") else 16.0 / 9.0))
	book.build()
	if _args.has("lines"):
		book.speech = _heard(String(_args["lines"]))
	root.add_child(book.viewport)
	book.show(true)
	var pages: int = ((game as Dictionary).get("pages", []) as Array).size()
	var times: Array = []
	if _args.has("times"):
		for v in String(_args["times"]).split(","):
			times.append(float(v))
	else:
		for i in pages:
			times.append_array([i * every + 0.05, i * every + 0.25, i * every + every - 0.1])
	for t: Variant in times:
		var i := clampi(int(floor(float(t) / every)), 0, pages - 1)
		book.pose_at(float(t), i, i * every, i - 1, (i - 1) * every)
		await process_frame
		await process_frame
		var img := book.viewport.get_texture().get_image()
		var path := out.path_join("t%06.2f_p%d.png" % [float(t), i + 1])
		if img != null:
			img.save_png(path)
			print("sticker_look_probe: %s" % path)
	book.viewport.queue_free()
	await process_frame
	quit(0)


# The lines `who:from:to,...` as heard words, a phone every quarter second.
func _heard(lines: String) -> Speech:
	var words: Array = []
	var phones: Array = []
	for one in lines.split(",", false):
		var w := one.split(":")
		var t0 := float(w[1])
		var t1 := float(w[2])
		words.append({"text": "aa", "t0": t0, "t1": t1, "speaker": w[0]})
		var t := t0
		while t < t1 - 0.01:
			phones.append({"p": "a" if int(t * 4.0) % 2 == 0 else "m", "t0": t, "t1": t + 0.25})
			t += 0.25
	var speech := Speech.new()
	speech.take(words, phones)
	return speech
