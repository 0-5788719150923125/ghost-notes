extends Node

## Test for the show settings an export render is handed ([method Director.write_show_settings], `--show-settings`):
##
##   - Handed, the render shows what was handed: every show setting ([method Director.show_values]) set off its default, written
##     out, then all changed again, comes back from the file exactly as written. Two-sided: loaded from the shared settings
##     instead, the changed values come back, not the written ones.
##   - Every key written is a key read: each value written is one the load takes (none left at its default for want of a read).
##   - A file that cannot be read is said and the shared settings used, never a show of defaults in silence.
##   - The picture comes into focus over the first seconds asked ([method Director.set_focus_in]): the stage is thrown out of
##     focus inside them and the blur is off after, never past the intro hold, and never over a show begun part way (a scrub).
##     Two-sided: asked for none, it is never blurred; from the top again, it is.
##   - A live reading's length is the show's once its end is made ([member Spectrum.stream_length]), and its picture goes out
##     over the outro hold. Two-sided: while the stream is being made it has none, and nothing goes out.
##   - A note starts from nothing: [method Director.reset_show] puts the subtitle style back to karaoke, as it does the look and
##     the camera. Two-sided: the style was taken before the reset.
##
##   tests/run_boot_probe.sh tests/show/show_settings_check.gd 60
##

var _fails := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _apply(values: Dictionary) -> void:
	Director.set_pacing(float(values["pacing"]))
	Director.set_flourish(float(values["flourish"]))
	Director.set_camera(float(values["camera"]))
	Director.set_camera_follow(values["camera_follow"])
	Director.set_cameras(values["cameras"])
	Director.set_hand(String(values["hand"]))
	Director.set_intro_hold(float(values["intro"]))
	Director.set_outro_hold(float(values["outro"]))
	Director.set_video_length(float(values["length"]))
	Director.take_value("played", values["played"])
	Director.take_value("played_fade", values["played_fade"])
	Director.set_focus_in(float(values["focus"]))
	Director.set_opening(String(values["opening"]))
	Director.set_format(String(values["format"]))
	Director.set_frame(String(values["frame"]))
	Director.see_as(String(values["seen_as"]))
	for k: Variant in Filters.REGISTRY:
		Director.set_filter(String(k), float((values["filters"] as Dictionary).get(k, 0.0)))
	Director.set_subtitle_reveal(String(values["subtitle_reveal"]))
	Director.set_subtitle_voices(int(values["subtitle_voices"]))
	Director.set_tonemap_all(String(values["tonemap"]), values["tonemap_adjust"])
	Director.set_world_look(values["world_look"] as Dictionary)
	Director.set_camera_profile(values["camera_profile"] as Dictionary)
	Director.set_videos(values["videos"] as Array)


func _run() -> void:
	var path := ProjectSettings.globalize_path("res://dist/show_settings_check.cfg")
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var was := Director.show_values().duplicate(true)
	Director.reset_show()
	var plain := Director.show_values().duplicate(true)
	var handed := {"pacing": 1.6, "flourish": 0.4, "camera": 1.3, "camera_follow": {"settle": 2.7, "top_speed": 60.0},
		"cameras": [{"sort": "behind"}], "hand": "caveat", "intro": 12.0, "outro": 9.0, "length": 200.0, "played": 260.0,
			"played_fade": 1.5,
			"focus": 3.5,
			"opening": "title",
			"format": "dispatch",
		"frame": "portrait", "seen_as": "vertical", "filters": {"noir": 0.2, "vignette": 0.3}, "subtitle_reveal": "word",
			"subtitle_voices": 5,
			"tonemap": "agx",
		"tonemap_adjust": {"agx": {"exposure": 0.75, "contrast": 0.95, "saturation": 0.9}},
		"world_look": {"contours": 0.4, "hatching": 0.3, "ink": "#201040", "flare": 0.2},
		"camera_profile": {"tilt_shift": 0.6, "tilt_band": 0.2, "macro": 0.1, "macro_depth": 0.5},
		"videos": [{"fps": 25.0, "secs": 12.5, "size": [1920, 1080], "sound": "", "start": 3.0, "video": "/a/film.mkv"}]}
	_apply(handed)
	var wrote := Director.show_values().duplicate(true)
	_ok(wrote.keys() == plain.keys(), "the show settings' keys change with their values")
	for key: Variant in wrote:
		_ok(str(wrote[key]) != str(plain[key]), "the check never moves %s off its default (%s), so its reading back is untested"
			% [key, str(plain[key])])
	_ok(Director.write_show_settings(path) == OK, "the show settings could not be written")
	# another note opened since: everything changed again
	Director.reset_show()
	Director.set_subtitle_reveal("glitch")
	Director.set_pacing(0.7)
	var other := Director.show_values().duplicate(true)
	var cfg := Director.show_file(path)
	_ok(cfg != null, "the written show settings do not load")
	Director._load_pacing(cfg)
	var got := Director.show_values()
	for key: Variant in wrote:
		_ok(str(got[key]) == str(wrote[key]), "handed %s = %s, the render shows %s" % [key, str(wrote[key]), str(got[key])])
	# control: from the shared settings the render shows the note opened since
	Director._load_pacing(null)
	var shared := Director.show_values()
	_ok(String(shared["subtitle_reveal"]) == "glitch" and is_equal_approx(float(shared["pacing"]), 0.7),
		"control: the shared settings do not hold the note opened since (%s, %s)" % [shared["subtitle_reveal"], shared["pacing"]])
	# (how long the Upload card has it played is in no settings file)
	shared.erase("played")
	shared.erase("played_fade")
	other.erase("played")
	other.erase("played_fade")
	_ok(str(shared) == str(other), "control: loading the shared settings does not give the note opened since")
	# unreadable: said, and the shared settings used
	_ok(Director._given_show() == null, "a run handed nothing finds show settings")
	# a reset puts the subtitle style back
	Director.set_subtitle_reveal("word")
	_ok(Director.subtitle_reveal == "word", "control: the word reveal was not taken")
	Director.reset_show()
	_ok(Director.subtitle_reveal == "karaoke", "a note opened after one with the word reveal keeps it (%s)"
		% Director.subtitle_reveal)
	_ok(Director.played_past == 0.0, "a note opened after one with a longer length is played as long (%.1f)"
		% Director.played_past)
	_unreadable()
	_focus()
	_live_length()
	_apply(was)
	Files.remove(path)
	print("show_settings_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)


## The picture comes into focus over the first of the intro: the Director throws its stage out of focus while it does and takes
## the blur off after.
func _focus() -> void:
	var stage := Node2D.new()
	add_child(stage)
	var was_host: Node = Director._host
	var was_t := Spectrum.current.time
	Director._host = stage
	Director.set_intro_hold(6.0)
	var blurs := func() -> Array: return stage.get_children().filter(func(c: Node) -> bool: return c is IntroBlur and (c as
		IntroBlur).visible)
	Spectrum.current.time = 1.0
	Director._tick_focus()
	_ok((blurs.call() as Array).is_empty(), "control: a show that takes no time to come into focus is thrown out of it")
	Director.set_focus_in(3.0)
	Director._tick_focus()
	_ok((blurs.call() as Array).size() == 1, "a second into three of focus, the stage is not out of focus")
	# a show begun part way (a scrub: its clock starts again) has its opening behind it
	Director.part_way = true
	Director._tick_focus()
	_ok((blurs.call() as Array).is_empty(), "a show begun part way opens out of focus")
	Director.part_way = false
	Director._tick_focus()
	_ok((blurs.call() as Array).size() == 1, "control: from the top again, a second in, the stage is not out of focus")
	Spectrum.current.time = 3.2
	Director._tick_focus()
	_ok((blurs.call() as Array).is_empty(), "past its three seconds the stage is still out of focus")
	# never more of the intro than there is
	Director.set_intro_hold(1.0)
	Spectrum.current.time = 1.5
	Director._tick_focus()
	_ok((blurs.call() as Array).is_empty(), "the focus runs past a one-second intro")
	Spectrum.current.time = 0.5
	Director._tick_focus()
	_ok((blurs.call() as Array).size() == 1, "control: inside that intro the stage is out of focus")
	Director.set_focus_in(0.0)
	Director._tick_focus()
	if Director._focus != null and is_instance_valid(Director._focus):
		Director._focus.free()
	Director._focus = null
	Director._host = was_host
	Spectrum.current.time = was_t
	stage.free()


## A live reading's length is the show's once its end is made: none while the stream is being made, then the stream's, and the
## picture goes out over the outro hold as a render's does.
func _live_length() -> void:
	Spectrum.begin_stream(1, 24000)
	Director.take_value("played", 0.0)
	Director.take_value("played_fade", 0.0)
	Director.set_outro_hold(8.0)
	Spectrum.current.time = 36.0
	_ok(Director.show_length() == 0.0 and is_equal_approx(Director._bookend_fade(), 1.0),
		"control: a stream still being made has a length (%.1f) or is going out (%.2f)"
			% [Director.show_length(), Director._bookend_fade()])
	Spectrum.stream_length = 40.0
	_ok(is_equal_approx(Director.show_length(), 40.0), "a stream whose end is made is not the show's length: %.1f"
		% Director.show_length())
	_ok(is_equal_approx(Director._bookend_fade(), 0.5), "half way through its outro hold the picture is not half out: %.2f"
		% Director._bookend_fade())
	Spectrum.current.time = 30.0
	_ok(is_equal_approx(Director._bookend_fade(), 1.0), "before its outro hold the picture is going out: %.2f"
		% Director._bookend_fade())
	Spectrum.stop()
	_ok(Spectrum.stream_length == 0.0 and Director.show_length() == 0.0, "a stream ended leaves its length to the next show")


## A path handed that cannot be read: the load says so (one script error, counted in the header) and falls back.
func _unreadable() -> void:
	_ok(Director.show_file(ProjectSettings.globalize_path("res://dist/no_such_show_settings.cfg")) == null,
		"a missing file reads as show settings")
