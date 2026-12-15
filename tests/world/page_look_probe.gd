extends SceneTree

## page_look_probe - the stills the art director's look sees (data/toolsets/pages.json), drawn from an episode's laid book, for
## looking. Not a test: it asserts nothing, and writes only into `--out`. It needs a real renderer.
##
##     env -u WAYLAND_SOCKET WAYLAND_DISPLAY=none xvfb-run -a -s "-screen 0 640x480x24" nice -n 19 godot --path . \
##         --log-file <scratch>/look.log --audio-driver Dummy --script tests/world/page_look_probe.gd -- --dir <episode
##         folder> \ --out <dir> [--pages 1,2,3] [--restage '{"page": 2, "angle": "high", "why": "a look"}'] [--portrait]
##
## It says the pages as the look reads them, writes `page_N.png` for each asked, and with `--restage` restages one first and
## writes it again as `page_N_restaged.png`.


## The most stills one look may ask for.
const AT_ONCE := 6


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := {}
	var argv := OS.get_cmdline_user_args()
	for i in argv.size():
		if String(argv[i]).begins_with("--") and i + 1 < argv.size() and not String(argv[i + 1]).begins_with("--"):
			args[String(argv[i]).trim_prefix("--")] = String(argv[i + 1])
		elif String(argv[i]) == "--portrait":
			args["portrait"] = "1"
	var dir := String(args.get("dir", ""))
	var out := String(args.get("out", ""))
	var game: Variant = JSON.parse_string(FileAccess.get_file_as_string(dir.path_join("game.json")))
	if not (game is Dictionary) or out.is_empty():
		printerr("page_look_probe: --dir <episode folder> --out <dir>")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(out)
	var t := DraftTools.of("pages", out.path_join("job"),
		{"stage": CutoutShow.stills_of(dir, args.has("portrait")), "played": game,
		"heard": PlayedTold.heard_over("board", game, FileAccess.get_file_as_string(dir.path_join("script.md")))})
	print((await t.run("pages", {}) as Dictionary).get("text", ""))
	var pages: Array = []
	for v: String in String(args.get("pages", "1,2,3")).split(",", false):
		pages.append(v.to_int())
	await _shoot(t, pages, out, "")
	if args.has("restage"):
		var r: Variant = JSON.parse_string(String(args["restage"]))
		var said: Dictionary = await t.run("restage", r if r is Dictionary else {})
		print(said.get("text", ""))
		await _shoot(t, [int((r as Dictionary).get("page", 1))] if r is Dictionary else [], out, "_restaged")
	quit(0)


func _shoot(t: DraftTools, pages: Array, out: String, tail: String) -> void:
	for k in range(0, pages.size(), AT_ONCE):
		var some := pages.slice(k, k + AT_ONCE)
		var got: Dictionary = await t.run("look", {"pages": some})
		print(got.get("text", ""))
		var images: Array = got.get("images", [])
		for i in images.size():
			var path := out.path_join("page_%d%s.png" % [int(some[i]), tail])
			(images[i] as Image).save_png(path)
			print("page_look_probe: wrote %s" % path)
