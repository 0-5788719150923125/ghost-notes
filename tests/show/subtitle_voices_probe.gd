extends Node

## subtitle_voices_probe - the voices reveal (Subtitles `voices`) as a picture: three voices each saying a word at the same moment,
## on a portrait frame and a landscape one, each word in its own place. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/show/subtitle_voices_probe.gd 60 [--out=<dir>]

var _out := "dist/subtitle_voices"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if String(a).begins_with("--out="):
			_out = String(a).trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(_out)
	var back := ColorRect.new()
	back.color = Color(0.12, 0.14, 0.2)
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var words: Array = []
	for i in 3:
		var who: String = ["Bright", "Dry", "This one thing you have is what they want"][i]
		var said: Array = [["You're", "not", "even"], ["I'm", "pacing", "myself."], ["Hello,", "beautiful", "soul."]][i]
		for k in 3:
			words.append({"text": said[k], "t0": 0.5 + k * 0.5 + i * 0.05, "t1": 0.9 + k * 0.5 + i * 0.05, "speaker": who,
				"sentence": i})
	words.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.t0) < float(b.t0))
	var subs: Subtitles = preload("res://src/show/subtitles.gd").new()
	subs.words = words
	subs.reveal = "voices"
	add_child(subs)
	Spectrum.virtual_clock = 1.25
	Spectrum.current.time = 1.25
	for size: Vector2i in [Vector2i(540, 960), Vector2i(960, 540)]:
		get_tree().root.size = size
		back.size = Vector2(size)
		for f in 20:
			subs._process(1.0 / 30.0)
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var path := _out.path_join("voices_%dx%d.png" % [size.x, size.y])
		if img != null:
			img.save_png(path)
			print("subtitle_voices_probe: wrote %s (%s)" % [path, subs.heard_names()])
	Spectrum.virtual_clock = -1.0
	get_tree().quit(0)
