extends "res://tests/unit_case.gd"

## MaskSession's typed copies follow every edit made through it ([member MaskSession.version]).
##   a unit of tests/masking/masking_units_check.gd (`-- --only=mask_session_unit`)
##
## - Each field index (`F_*`) names its own column of VECTOR_FIELDS.
## - Each way the session is edited - set_field, add_marker, remove_marker, move_marker, set_track_field, `markers`,
##   `tracks` and `video_path` assigned, changed() after an edit in place - moves the version, and what resolve() and
##   the track reads say is what a session built fresh from the same markers and tracks says, at every moment.
## - The control: a marker and a track edited in place without changed() leave the version where it was, the typed
##   copies stale and the frame drawing what was there before; changed() brings them back.

const MOMENTS := 160

var _fails: PackedStringArray = []


func _init() -> void:
	_fields()
	_edits()
	print("")
	if _fails.is_empty():
		print("mask_session_unit: ALL OK")
		quit(0)
	else:
		for f in _fails:
			print("mask_session_unit: FAIL - ", f)
		quit(1)


func _ok(cond: bool, what: String) -> void:
	print(("  ok    " if cond else "  FAIL  ") + what)
	if not cond:
		_fails.append(what)


func _fields() -> void:
	var named := {"time": MaskSession.F_TIME, "kind": MaskSession.F_KIND, "hue_a": MaskSession.F_HUE_A,
		"hue_b": MaskSession.F_HUE_B, "threshold": MaskSession.F_THRESHOLD, "feather": MaskSession.F_FEATHER,
		"sat_floor": MaskSession.F_SAT_FLOOR, "swap": MaskSession.F_SWAP, "effect_a": MaskSession.F_EFFECT_A,
		"intensity_a": MaskSession.F_INTENSITY_A, "intensity_b": MaskSession.F_INTENSITY_B,
		"duration": MaskSession.F_DURATION, "view_mode": MaskSession.F_VIEW_MODE, "pip_track": MaskSession.F_PIP_TRACK,
		"fx_x": MaskSession.F_FX_X, "fx_y": MaskSession.F_FX_Y, "fx_scale": MaskSession.F_FX_SCALE,
		"fx_density": MaskSession.F_FX_DENSITY, "resonance": MaskSession.F_RESONANCE,
		"fx_contrast": MaskSession.F_FX_CONTRAST, "fx_speed": MaskSession.F_FX_SPEED, "fx_lag": MaskSession.F_FX_LAG,
		"fx_smooth": MaskSession.F_FX_SMOOTH, "fx_stick": MaskSession.F_FX_STICK, "fx_tint": MaskSession.F_FX_TINT,
		"reg_x0": MaskSession.F_REG_X0, "reg_y0": MaskSession.F_REG_Y0, "reg_x1": MaskSession.F_REG_X1,
		"reg_y1": MaskSession.F_REG_Y1, "reg_soft": MaskSession.F_REG_SOFT}
	var wrong := []
	for key: Variant in named:
		if MaskSession.VECTOR_FIELDS[named[key]] != key:
			wrong.append(key)
	_ok(wrong.is_empty() and MaskSession.FIELD_COUNT == MaskSession.VECTOR_FIELDS.size(),
		"each field index names its own column (%d fields, wrong: %s)" % [MaskSession.FIELD_COUNT, wrong])


func _edits() -> void:
	var s := _session()
	_ok(_follows(s), "a session as built: the frame is a fresh session's at every moment")
	var m: Dictionary = s.markers[3]
	_path(s, "set_field", func() -> void: s.set_field(m, "hue_a", 0.61))
	_path(s, "add_marker", func() -> void: s.add_marker(7.3, 1))
	_path(s, "remove_marker", func() -> void: s.remove_marker(s.markers[1]))
	_path(s, "move_marker", func() -> void: s.move_marker(m, 2.2))
	var snap: Array = s.markers.duplicate(true)
	_path(s, "markers assigned (undo)", func() -> void: s.markers = snap)
	_path(s, "set_track_field", func() -> void: s.set_track_field(0, "offset", 6.0))
	_path(s, "tracks assigned (undo)", func() -> void: s.tracks = s.tracks.duplicate(true))
	var append := func() -> void:
		s.tracks.append({"video_path": s.video_path, "clip_in": 1.0, "clip_out": 4.0, "offset": 1.0, "fade_in": 0.5})
		s.changed()
	_path(s, "an append, then changed()", append)
	_path(s, "video_path assigned", func() -> void: s.video_path = "res://masks/_session_unit/other.ogv")

	print("the control: edits in place that never tell the session")
	var was := s.version
	(s.markers[2] as Dictionary)["hue_a"] = 0.93
	(s.markers[2] as Dictionary)["fx_scale"] = 2.4
	(s.markers[4] as Dictionary)["view_mode"] = 4.0
	(s.tracks[0] as Dictionary)["clip_out"] = 0.0
	_ok(s.version == was, "the version stays where it was (%d)" % s.version)
	_ok(not s.typed_is_current(), "the typed copies are stale")
	_ok(not _follows(s), "and the frame draws what was there before")
	s.changed()
	_ok(s.typed_is_current() and _follows(s), "changed(): the frame follows again")


## Edit `s` through `edit`: the version moves, the typed copies are current and the frame follows.
func _path(s: MaskSession, what: String, edit: Callable) -> void:
	var was := s.version
	s.resolve(1.0, MaskSession.Frame.new())   # the copies built before the edit
	edit.call()
	_ok(s.version != was and s.typed_is_current() and _follows(s), "%s: the version moves (%d -> %d) and the frame follows"
		% [what, was, s.version])


## Whether `s` resolves, and reads its tracks, as a session built fresh from its markers and tracks does.
func _follows(s: MaskSession) -> bool:
	var fresh := MaskSession.new()
	fresh.video_path = s.video_path
	fresh.duration = s.duration
	fresh.clip_in = s.clip_in
	fresh.clip_out = s.clip_out
	fresh.markers = s.markers.duplicate(true)
	fresh.tracks = s.tracks.duplicate(true)
	var a := MaskSession.Frame.new()
	var b := MaskSession.Frame.new()
	for k in MOMENTS:
		var t := s.duration * float(k) / float(MOMENTS - 1) * 1.05 - 0.1
		s.resolve(t, a)
		fresh.resolve(t, b)
		if not _same(a, b) or s.continuation_track_at(t) != fresh.continuation_track_at(t) \
				or s.track_owns_audio_at(t) != fresh.track_owns_audio_at(t) or s.content_end() != fresh.content_end():
			return false
	return true


static func _same(a: MaskSession.Frame, b: MaskSession.Frame) -> bool:
	if [a.view_mode, a.pip_track, a.main_fx, a.inset_show, a.inset_fx, a.threshold, a.feather, a.sat_floor, a.count] \
			!= [b.view_mode, b.pip_track, b.main_fx, b.inset_show, b.inset_fx, b.threshold, b.feather, b.sat_floor, b.count]:
		return false
	var n := a.count * MaskSession.FIELD_COUNT
	return a.vals.slice(0, n) == b.vals.slice(0, n) and a.env.slice(0, a.count) == b.env.slice(0, b.count)


## Markers of several effects, kinds and views, with continuations and a restore, and a track continuing the clip.
func _session() -> MaskSession:
	var s := MaskSession.new()
	s.video_path = "res://masks/_session_unit/video.ogv"
	s.duration = 12.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 9:
		var m: Dictionary = s.add_marker(rng.randf() * 11.0, i % 2)
		m["view_mode"] = float([1, 4, 0, 2, 5][i % 5])
		m["duration"] = [0.3, 1.0, 2.0][i % 3]
		if i % 3 != 0:
			m["effect_a"] = float([1, 5, 10, 4][i % 4])
			m["hue_a"] = rng.randf()
		m["fx_density"] = rng.randf()
	s.tracks.append({"video_path": s.video_path, "clip_in": 8.0, "clip_out": 11.0, "offset": 8.0, "fade_in": 0.3,
		"fade_out": 0.3})
	s.changed()
	return s
