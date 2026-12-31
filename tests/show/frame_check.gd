extends Node

## frame_check - three frames, landscape, standard 4:3 and portrait: the exporter, the stage and the
## subtitles, measured.
##
##   tests/run_boot_probe.sh tests/show/frame_check.gd 120
##
## The exporter: a landscape override written byte for byte as it always was; a portrait one shapes its
## window like the frame (270x480) and says `aspect="keep"` (a portrait render in a landscape window is
## widened by the project's `expand` aspect); every preset's render size even (yuv420p refuses odd); the
## portrait presets the landscape ones turned and 1440 x 2560, up to 4K (tests/export/qualities_unit.gd holds them); a
## standard override's window 4:3, its presets 4:3; the thumbnail cut at the frame's shape.
##
## The frame: portrait only where the format has one (full frame), standard where it has one (most); a format
## without one plays landscape whatever was asked.
##
## The stage is the frame: through the real main scene, a song note's stage (a note of the test's own, with a Format, opened from
## the list) is the frame's shape (16:9, or 9:16 in portrait), as large as the room right of the open side panel holds it,
## touching the panel's edge, centered there, black beside it - and the whole window's once the panel is hidden (the control); the
## filters are sized to the stage; the subtitles told the frame. Measured against the window as it is (headless Godot's window is
## 64x64, so its view is square and the landscape stage sits between bars), the panel's edge read off the panel itself. How many
## pixels the stage has is the Graphics menu's Resolution: a pixel to a unit of the window's canvas at 1080p, twice the lines at
## 4K, and only the stage changes.
##
## The subtitles' safe area: a portrait frame's last line sits above its bottom 35% and its lines keep
## off the right 17.8% (Google's safe zones for 1080x1920), type sized off the short side; a landscape
## frame's lines and their plates keep to its middle Subtitles.WIDE, 70 px up at 1080.

const SONG_DIR := "user://frame_check"
var _fails: Array = []


const App := preload("res://tests/app_reach.gd")

func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_exporter()
	_frames()
	_subtitles()
	await _stage()
	if _fails.is_empty():
		print("frame_check: ALL OK")
		get_tree().quit(0)
		return
	print("frame_check: %d FAILURE(S)" % _fails.size())
	for f: Variant in _fails:
		print("   ", f)
	get_tree().quit(1)


func _ok(cond: bool, msg: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + msg)
	if not cond:
		_fails.append(msg)


func _exporter() -> void:
	print("-- the exporter")
	var old := "[display]\n\nwindow/size/viewport_width=%d\nwindow/size/viewport_height=%d\nwindow/size/window_width_override=480\nwindow/size/window_height_override=270\nwindow/stretch/mode=\"viewport\"\n" % [2880, 1620] \
		+ "\n[editor]\n\nmovie_writer/video_quality=1.0\n"
	_ok(Exporter.override_text(2880, 1620) == old, "a landscape override is written byte for byte as before")
	var p := Exporter.override_text(1620, 2880)
	_ok(p.contains("viewport_width=1620") and p.contains("viewport_height=2880"), "a portrait override records the portrait size")
	_ok(p.contains("window_width_override=270") and p.contains("window_height_override=480"),
		"...in a window shaped like the frame")
	_ok(p.contains("window/stretch/aspect=\"keep\""), "...and keeps its aspect")
	var std := Exporter.override_text(2160, 1620)
	_ok(std.contains("window_width_override=360") and std.contains("window_height_override=270")
		and std.contains("window/stretch/aspect=\"keep\""),
		"a standard (4:3) override shapes its window 4:3 and keeps its aspect")
	_ok(Exporter.qualities_for("standard") == Exporter.STANDARD_QUALITIES and Exporter.STANDARD_QUALITIES.all(
		func(q: Dictionary) -> bool: return int(q.w) * 3 == int(q.h) * 4), "a standard show's presets are 4:3")
	for list: Variant in [Exporter.QUALITIES, Exporter.PORTRAIT_QUALITIES, Exporter.STANDARD_QUALITIES]:
		for q: Dictionary in list:
			var w := int(int(q.w) * float(q.get("ss", 1.0)))
			var h := int(int(q.h) * float(q.get("ss", 1.0)))
			_ok(w % 2 == 0 and h % 2 == 0, "%s renders at even sizes (%dx%d)" % [q.tag, w, h])
	var turned := Exporter.qualities_for("portrait")
	_ok(turned.all(func(q: Dictionary) -> bool: return int(q.w) * 16 == int(q.h) * 9)
		and int((turned.back() as Dictionary).h) == 3840, "the portrait presets are 9:16, up to 2160x3840")
	for land: Dictionary in Exporter.QUALITIES:
		var twins := 0
		for q: Dictionary in turned:
			if int(q.w) == int(land.h) and int(q.h) == int(land.w) and int(q.fps) == int(land.fps):
				twins += 1
		_ok(twins == 1, "%s has its portrait twin, turned" % land.tag)
	_ok(Exporter.qualities_for("landscape") == Exporter.QUALITIES, "a landscape show keeps its presets")
	_ok(" ".join(Exporter.thumbnail_args("v.mp4", "t.jpg", 2.0, true)).contains("scale=720:1280"),
		"a portrait thumbnail is cut at the frame's shape")
	_ok(" ".join(Exporter.thumbnail_args("v.mp4", "t.jpg", 2.0)).contains("scale=1280:720"), "a landscape one as before")


func _frames() -> void:
	print("-- the frame")
	var keep_m := Director.format
	var keep_f := Director.frame
	Director.set_format("full")
	Director.set_frame("portrait")
	_ok(Director.resolved_frame() == "portrait", "full frame shows in portrait")
	Director.set_format("comic")
	_ok(Director.resolved_frame() == "landscape", "the comic has no portrait frame: landscape whatever was asked")
	_ok(Director.frame == "portrait", "...and the asking is kept for a format that has one")
	for key: Variant in Format.REGISTRY:
		_ok(Format.supports(String(key), "landscape"), "%s shows in landscape" % key)
	Director.set_format("dispatch")
	Director.set_frame("standard")
	_ok(Director.resolved_frame() == "standard", "the Dispatch desk shows in standard 4:3")
	Director.set_format("full")
	_ok(Director.resolved_frame() == "standard", "...and so does full frame")
	print("-- the view")
	var by := RefCounted.new()
	Director.set_frame("portrait")
	_ok(Director.shown_view() == "ghosted" and Director.frame_aspect() < 1.0,
		"a vertical show is watched ghosted until another is picked")
	Director.see_as("horizontal", by)
	_ok(Director.shown_frame() == "landscape" and Director.frame_aspect() > 1.0 and Director.resolved_frame() == "portrait",
		"watched horizontal, it is still made, and exported, vertical")
	Director.see_as("vertical", by)
	_ok(Director.shown_view() == "vertical" and Director.shown_frame() == "portrait", "watched vertical, with nothing beside it")
	Director.set_format("comic")
	_ok(Director.shown_view() == "horizontal", "a format with no vertical frame is watched horizontal whatever was picked")
	Director.set_format("full")
	Director.unsee(self)
	_ok(Director.shown_view() == "vertical", "a view is let go of by the one that said it alone")
	Director.unsee(by)
	_ok(Director.shown_view() == "ghosted" and not Director.show_values().is_empty(), "...and the frame's own is back")
	Director.set_frame("landscape")
	_ok(Director.shown_view() == "horizontal", "a landscape show is watched horizontal")
	Director.set_format(keep_m)
	Director.set_frame(keep_f)


func _subtitles() -> void:
	print("-- the subtitles' safe area")
	var land := Subtitles.text_area(Rect2(0, 0, 1920, 1080))
	_ok(is_equal_approx(float(land["base_y"]), 1010.0)
		and is_equal_approx(float(land["max_w"]), 1920.0 * Subtitles.WIDE - 2.0 * Subtitles.PAD)
		and is_equal_approx(float(land["cx"]), 960.0) and is_equal_approx(float(land["k"]), 1.0),
		"a landscape frame does not keep its lines and plates to its middle %d%%, 70 px up" % roundi(Subtitles.WIDE * 100.0))
	var f := Rect2(656, 0, 608, 1080)
	var port := Subtitles.text_area(f)
	_ok(float(port["base_y"]) <= f.position.y + f.size.y * 0.65 + 0.5, "the last line sits above the bottom 35%")
	var area: Rect2 = port["area"]
	_ok(area.end.x <= f.end.x - f.size.x * 0.178 + 0.5 and area.position.y >= f.position.y + f.size.y * 0.15 - 0.5,
		"lines keep off the right 17.8% and the top 15%")
	_ok(is_equal_approx(float(port["k"]), 608.0 / 1080.0), "type sized off the frame's short side")
	_ok(is_equal_approx(float(port["cx"]), f.get_center().x) and is_equal_approx(area.get_center().x, f.get_center().x),
		"a portrait line is centered on the frame, not off to one side: %.1f against %.1f"
			% [float(port["cx"]), f.get_center().x])
	var full := Subtitles.text_area(Rect2(0, 0, 1080, 1920))
	_ok(is_equal_approx(float(full["k"]), 1.0), "a 1080x1920 frame sets type as a 1080-tall landscape one does")


func _stage() -> void:
	print("-- the stage is the frame")
	var keep_m := Director.format
	var keep_f := Director.frame
	Director.set_format("full")
	Director.set_frame("landscape")
	var song := _captioned_song()
	var main := App.made()
	add_child(main)
	for _i in 10:
		await get_tree().process_frame
	var keep_root := NoteStore.root
	NoteStore.root = SONG_DIR
	var note := NoteStore.create("frame check", "", {"song": {"path": song}, "format": {"use": "full"}})
	NoteStore.root = keep_root
	App.open(main, note)
	for _i in 10:
		await get_tree().process_frame
	var vis := get_viewport().get_visible_rect().size
	var sv: Control = main._stage_view
	var side: Control = null
	for n in get_tree().get_nodes_in_group(SidePanel.GROUP):
		if (n as Control).is_visible_in_tree():
			side = n
	var left := side.get_global_rect().end.x if side != null else 0.0
	var room := Rect2(left, 0.0, vis.x - left, vis.y)
	var land := _fit(room, Vector2(16, 9))
	_ok(side != null and sv != null and _near(sv.get_rect(), land),
		"landscape: the stage is 16:9, as large as the room right of the open panel holds it, centered there (%s in %s, want %s)"
			% [sv.get_rect() if sv != null else "none", room, land])
	if sv == null or side == null:
		return
	side.visible = false
	await get_tree().process_frame
	_ok(_near(sv.get_rect(), _fit(Rect2(Vector2.ZERO, vis), Vector2(16, 9))),
		"the panel hidden, the stage is as large as the whole window holds it, centered (%s; the control: open, %s)"
			% [sv.get_rect(), land])
	side.visible = true
	await get_tree().process_frame
	var subs := main._subtitles
	_ok(subs != null and is_instance_valid(subs) and subs.frame_rect == sv.get_rect(),
		"the subtitles come up told the frame (%s)" % (subs.frame_rect if subs != null else "no subtitles"))
	Director.set_frame("portrait")
	await get_tree().process_frame
	var port := _fit(room, Vector2(9, 16))
	_ok(_near(sv.get_rect(), port), "portrait: the stage is 9:16, centered, black beside it (%s, want %s)"
		% [sv.get_rect(), port])
	# How many pixels it has is the Graphics menu's: from 1080p, whatever the author chose, a pixel to a
	# unit of the window's canvas. At another resolution the stage alone changes.
	var authors: Variant = Settings.read(Graphics.SECTION, "live_resolution", Graphics.LINES_AS_DRAWN)
	Settings.write(Graphics.SECTION, "live_resolution", Graphics.LINES_AS_DRAWN)
	Graphics.apply()
	_ok(Vector2(main._stage.size).is_equal_approx(sv.size), "the stage renders at the frame's size, not the window's")
	Settings.write(Graphics.SECTION, "live_resolution", 2160)
	Graphics.apply()
	_ok(Vector2(main._stage.size).is_equal_approx(sv.size * 2.0) and _near(sv.get_rect(), port) and subs.frame_rect
		== sv.get_rect(),
		"at 4K the stage has twice the lines and is shown where it was (%s px in %s)" % [main._stage.size, sv.get_rect()])
	Settings.write(Graphics.SECTION, "live_resolution", authors)
	Graphics.apply()
	_ok(subs != null and is_instance_valid(subs) and subs.frame_rect == sv.get_rect(),
		"...and told again when it turns")
	Director.set_format("auto")
	await get_tree().process_frame
	_ok(_near(sv.get_rect(), land), "a format without a portrait frame (Auto) refits the stage to landscape (%s)" % sv.get_rect())
	main._end_session(false)
	Director.set_format(keep_m)
	Director.set_frame(keep_f)
	main.queue_free()
	for _i in 5:
		await get_tree().process_frame
	var dir := ProjectSettings.globalize_path(SONG_DIR)
	Files.remove_tree(dir)


## The fixture's silence, copied into a folder of the test's own with a captions file beside it (the
## fixture is shared, and a sidecar next to it would caption every other test's song).
func _captioned_song() -> String:
	var dir := ProjectSettings.globalize_path(SONG_DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	var song := dir.path_join("song.wav")
	DirAccess.copy_absolute(preload("res://tests/fixture_audio.gd").silence(6.0), song)
	var side := FileAccess.open(dir.path_join("song.json"), FileAccess.WRITE)
	side.store_string(JSON.stringify({"words": [
		{"text": "Two", "t0": 0.2, "t1": 0.6, "sentence": 0, "emph": 0},
		{"text": "frames.", "t0": 0.6, "t1": 1.2, "sentence": 0, "emph": 0}]}))
	side.close()
	return song


## The largest rect of [param shape]'s proportions that [param room] holds, centered in it; worked out here,
## not asked of main, so the test does not grade main's sums with main's sums.
static func _fit(room: Rect2, shape: Vector2) -> Rect2:
	var vis := room.size
	var wide := vis.x / vis.y > shape.x / shape.y      # the room is wider than the frame: bars beside it
	var size := Vector2(vis.y * shape.x / shape.y, vis.y) if wide else Vector2(vis.x, vis.x * shape.y / shape.x)
	return Rect2(room.position + (vis - size) * 0.5, size)


static func _near(a: Rect2, b: Rect2) -> bool:
	return a.position.distance_to(b.position) <= 1.0 and a.size.distance_to(b.size) <= 1.0
