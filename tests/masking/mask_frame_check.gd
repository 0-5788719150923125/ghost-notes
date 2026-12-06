extends Node

## Every way the Masking editor edits a session tells it, and the frame follows ([member MaskSession.version]; the
## frame reads the session's typed copies, never its dictionaries).
##   tests/run_boot_probe.sh tests/masking/mask_frame_check.gd 300
##
## On a clip and a session of its own, each edit path - a panel field on the selected marker, a field touched with
## nothing selected (it plants a marker), Ramp/Damp, the view cycle, the timeline's drag, the region box, delete, undo,
## redo, a track's lane, a track split, the main clip split, a track deleted, the session opened from its file, and a
## marker planted by mask_marker_tool.gd - moves the session's version, leaves its typed copies current, and the
## uniforms the editor pushes are those of a session built fresh from the same markers and tracks, at every moment
## sampled.
##
## The control: a marker edited in place without telling the session leaves the version where it was and the frame
## pushing what was there before, and this check says so.
##
## The fixture is a 4 s clip and its sound, made by ffmpeg under user:// once; the session is the test's own.

const DIR := "user://mask_frame_check"
const CLIP_SECONDS := 4
const MOMENTS := 24
const UNIFORMS := ["u_threshold", "u_feather", "u_sat_floor", "u_l_count", "u_l_hue", "u_l_effect", "u_l_w", "u_l_off",
	"u_l_scale", "u_l_dens", "u_l_con", "u_l_glow", "u_l_speed", "u_l_smooth", "u_l_ew", "u_l_elag", "u_l_lagf",
	"u_l_stick", "u_l_tint", "u_l_accent", "u_l_tdir", "u_l_region", "u_l_regsoft", "u_fade"]

var _fails: PackedStringArray = []
var _ed: MaskEditor


## A shell that takes the transport and gives it no room.
class Stand:
	extends Shell

	func conduct_transport(_owner: Object, _h: Dictionary) -> void:
		pass

	func release_transport(_owner: Object) -> void:
		pass


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DIR))
	var path := _fixture()
	if path.is_empty():
		print("mask_frame_check: could not build the fixture (is ffmpeg on PATH?)")
		get_tree().quit(2)
		return
	get_tree().root.add_child(Stand.new())
	_ed = MaskEditor.new()
	get_tree().root.add_child(_ed)
	await _frames(1)
	_ed.open_source(path)
	await _frames(20)
	var s: MaskSession = _ed.session
	_ok(s != null and s.markers.size() == 4 and _follows(), "opened from its file: %d markers, and the frame follows"
		% (s.markers.size() if s != null else -1))

	print("the markers")
	_ed._select_marker(s.markers[1])
	_path("a panel field on the selected marker", func() -> void: _ed._edit("hue_a", 0.55))
	_path("an effect picked (it bumps the view)", func() -> void: _ed._edit("effect_a", 5.0))
	_ed._selected = null
	_ed._on_scrub(2.6)
	await _frames(3)
	_path("a field touched with nothing selected", func() -> void: _ed._edit("fx_density", 0.8))
	_path("Damp", func() -> void: _ed._add_marker_at_playhead(1))
	_path("the view cycle", func() -> void: _ed._cycle_view_mode())
	var drag := func() -> void:
		_ed._timeline._dragging_marker = s.markers[2]
		_ed._timeline._drag_marker_to_x(_ed._tview.x_of(0.7))
		_ed._timeline._dragging_marker = null
	_path("the timeline's drag", drag)
	_ed._select_marker(s.markers[0])
	_path("the region box", _region)
	_path("delete", func() -> void: _ed._delete_selected())
	_path("undo", func() -> void: _ed._undo.undo())
	_path("redo", func() -> void: _ed._undo.redo())

	print("the tracks")
	var add_track := func() -> void:
		s.tracks.append({"video_path": s.video_path, "source_path": s.video_path, "duration": float(CLIP_SECONDS),
			"clip_in": 0.5, "clip_out": 3.0, "offset": 0.5, "fade_in": 0.2, "fade_out": 0.2, "volume": 1.0})
		s.changed()
		_ed._tracks.build_view(0)
		_ed._tracks.refresh_lanes()
	_path("a track added, then changed()", add_track)
	_path("a track's lane", func() -> void: _ed._tracks._track_setter(0, "offset").call(1.0))
	_path("its volume knob", _pull_knob)
	_ed._on_scrub(2.0)
	await _frames(3)
	_path("a track split", func() -> void: _ed._tracks._split_track(0))
	_ed._on_scrub(1.2)
	await _frames(3)
	_path("the main clip split", func() -> void: _ed._tracks._split_main())
	_path("a track deleted", func() -> void: _ed._tracks._delete_track(1))
	_path("undo of a track edit", func() -> void: _ed._undo.undo())

	print("a marker planted by mask_marker_tool.gd")
	_marker_tool()

	print("the control: a marker edited in place, never told")
	var was := s.version
	(s.markers[0] as Dictionary)["hue_a"] = 0.9
	(s.markers[0] as Dictionary)["fx_scale"] = 2.2
	(s.markers[s.markers.size() - 1] as Dictionary)["intensity_a"] = 0.1
	_ok(s.version == was and not s.typed_is_current(), "the version stays where it was and the typed copies are stale")
	_ok(not _follows(), "and the frame pushes what was there before")
	s.changed()
	_ok(_follows(), "told: the frame follows again")
	_finish()


## Edit through `edit`: the version moves, the typed copies are current and the pushed uniforms follow.
func _path(what: String, edit: Callable) -> void:
	var s: MaskSession = _ed.session
	_ed._apply_frame_state(1.0, 1.0)   # the copies built before the edit
	var was := s.version
	edit.call()
	_ok(s.version != was and s.typed_is_current() and _follows(), "%s: the version moves (%d -> %d) and the frame follows"
		% [what, was, s.version])


## The first track's volume knob pulled to silence.
func _pull_knob() -> void:
	var lane: Node = _ed._lanes_col.get_child(1)
	for c in lane.get_children():
		if c is VolumeKnob:
			(c as VolumeKnob).set_v.call(0.0)
			return


## The region box dragged across the frame, through the overlay's own drag.
func _region() -> void:
	var r := _ed._region
	var sz: Vector2 = r._region_overlay.size if r._region_overlay != null else Vector2.ZERO
	if sz.x <= 0.0 or sz.y <= 0.0:
		sz = Vector2(320, 180)
		r._region_overlay.size = sz
	_ed._region_drag = "se"
	r._region_drag_from = sz
	r._region_drag_box = Rect2(Vector2.ZERO, sz)
	r._region_apply_drag(sz * 0.6)
	_ed._region_drag = ""


## The tool run on a copy of the session's file: the session it saved, opened, follows.
func _marker_tool() -> void:
	var src := ProjectSettings.globalize_path(DIR + "/session.json")
	var copy := ProjectSettings.globalize_path(DIR + "/tool.json")
	_ed.session.save(copy)
	var before := MaskSession.load(copy).markers.size()
	var out := []
	var code := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"),
		"--log-file", ProjectSettings.globalize_path(DIR + "/tool.log"), "--script", "res://src/masking/mask_marker_tool.gd",
		"--", copy, "1.7", "effect_a=1", "view_mode=1", "fx_density=0.9"], out, true)
	var planted := MaskSession.load(copy)
	_ok(code == 0 and planted != null and planted.markers.size() == before + 1 and planted.typed_is_current(),
		"it planted one marker (%d -> %d, exit %d), and the session it saved reads current"
		% [before, planted.markers.size() if planted != null else -1, code])
	var was: MaskSession = _ed.session
	_ed.session = planted
	_ok(_follows(), "the frame follows it")
	_ed.session = was
	Files.remove(copy)
	print("  (session file %s)" % src.get_file())


## Whether the uniforms the editor pushes are a fresh session's, built from the same markers and tracks, at every moment.
func _follows() -> bool:
	var s: MaskSession = _ed.session
	var fresh := MaskSession.new()
	fresh.video_path = s.video_path
	fresh.audio_path = s.audio_path
	fresh.duration = s.duration
	fresh.clip_in = s.clip_in
	fresh.clip_out = s.clip_out
	fresh.main_fade_in = s.main_fade_in
	fresh.main_fade_out = s.main_fade_out
	fresh.main_volume = s.main_volume
	fresh.markers = s.markers.duplicate(true)
	fresh.tracks = s.tracks.duplicate(true)
	for k in MOMENTS:
		var t := s.duration * float(k) / float(MOMENTS - 1)
		var live := _pushed(t)
		_ed.session = fresh
		var want := _pushed(t)
		_ed.session = s
		if live != want:
			return false
	return true


func _pushed(t: float) -> Array:
	_ed._apply_frame_state(t, t)
	_ed._apply_main_fade(t)
	var vals := []
	for mat: ShaderMaterial in [_ed._mat_main, _ed._mat_inset]:
		for u: Variant in UNIFORMS:
			vals.append(mat.get_shader_parameter(u))
	return vals


func _finish() -> void:
	_ed.queue_free()
	print("")
	if _fails.is_empty():
		print("mask_frame_check: ALL OK")
		get_tree().quit(0)
	else:
		for f in _fails:
			print("mask_frame_check: FAIL - ", f)
		get_tree().quit(1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


## The clip, its sound and the test's own session with four markers on it; the session's path, or "" when ffmpeg is
## missing.
func _fixture() -> String:
	var video := DIR + "/clip.ogv"
	var audio := DIR + "/clip.wav"
	var abs_video := ProjectSettings.globalize_path(video)
	var abs_audio := ProjectSettings.globalize_path(audio)
	if not FileAccess.file_exists(abs_video):
		OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-f", "lavfi",
			"-i", "testsrc=size=320x180:rate=25:duration=%d" % CLIP_SECONDS,
			"-c:v", "libtheora", "-q:v", "6", "-g", "25", "-f", "ogg", abs_video], [])
		if not FileAccess.file_exists(abs_video):
			return ""
	if not FileAccess.file_exists(abs_audio):
		OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-f", "lavfi", "-i", "sine=frequency=220:duration=%d" % CLIP_SECONDS,
			"-c:a", "pcm_s16le", "-ar", "44100", "-ac", "2", "-f", "wav", abs_audio], [])
		OS.execute("ffmpeg", ["-y", "-loglevel", "error", "-i", abs_audio, "-c:a", "libvorbis", "-q:a", "5", "-f", "ogg",
			abs_audio.get_basename() + ".ogg"], [])
	var session := MaskSession.new()
	session.video_path = video
	session.audio_path = audio
	session.duration = float(CLIP_SECONDS)
	for i in 4:
		var m := session.add_marker(0.4 + 0.9 * float(i), i % 2)
		session.set_field(m, "effect_a", float([1, 3, 6, 10][i]))
		session.set_field(m, "hue_a", 0.15 * float(i + 1))
		session.set_field(m, "view_mode", float([1, 4, 0, 1][i]))
		session.set_field(m, "duration", 0.5)
	var path := DIR + "/session.json"
	# A fresh session every run: the editor saves its own on the way out.
	return path if session.save(ProjectSettings.globalize_path(path)) else ""
