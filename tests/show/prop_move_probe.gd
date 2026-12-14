extends Node

## prop_move_probe - how long a prop placed on the Props card takes to show in the world, in the real app: a copy of a table show's
## note and its episode opened on main in roots of their own (nothing of the author's written), its show put up and paused, then
## one thing of its set moved as the card moves it - twice, then Play pressed. Any format whose card places things will do. Says
## for each: when the thing is drawn moved, when the set stood again with it lands, every app-thread frame of `--long` ms or more,
## and after Play when the clock first moves. The sets, the table and the acts' places are made on workers as the app makes them
## ([member SetPart.away_in_tests], [member EpisodeSetPart.away_in_tests], [member SpinePart.away_in_tests]): built on this thread, as a
## test builds them, they leave work to the frames that the app has done ahead. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/show/prop_move_probe.gd 400 --note=<file.md> --episode=<folder>
##       [--thing=desk_thing_14] [--field=x] [--by=12] [--at=4] [--long=60] [--watch=60] [--again=40] [--shots]
##
## `--thing` is an entry of the Props card by its key (none: the first its card moves by `--field`, `--by` as much in the field's
## own unit), `--at` how far into the show it is paused (s). `--again` then stops the show and plays it from the top that many
## seconds. `--shots` saves the window before the first move, as it is first drawn and once the set lands.

const ROOT := "user://prop_move_probe"
const App := preload("res://tests/app_reach.gd")

var _note := ""
var _episode := ""
var _thing := ""
var _field := "x"
var _at := 4.0
var _by := 12.0
var _long := 60
var _watch := 60.0
var _shots := false
var _again := 0.0
var _main: App.Main = null


func _ready() -> void:
	_go.call_deferred()


func _go() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--note="):
			_note = a.trim_prefix("--note=")
		elif a.begins_with("--episode="):
			_episode = a.trim_prefix("--episode=").trim_suffix("/")
		elif a.begins_with("--thing="):
			_thing = a.trim_prefix("--thing=")
		elif a.begins_with("--field="):
			_field = a.trim_prefix("--field=")
		elif a.begins_with("--by="):
			_by = float(a.trim_prefix("--by="))
		elif a.begins_with("--at="):
			_at = float(a.trim_prefix("--at="))
		elif a.begins_with("--long="):
			_long = int(a.trim_prefix("--long="))
		elif a.begins_with("--watch="):
			_watch = float(a.trim_prefix("--watch="))
		elif a.begins_with("--again="):
			_again = float(a.trim_prefix("--again="))
		elif a == "--shots":
			_shots = true
	if not FileAccess.file_exists(_note):
		print("prop_move_probe: no note at '%s' (--note=<file.md>)" % _note)
		get_tree().quit(1)
		return
	Files.remove_tree(ROOT)
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	Episode.root = ROOT + "/table"
	SetPart.away_in_tests = true
	EpisodeSetPart.away_in_tests = true
	SpinePart.away_in_tests = true
	if not _episode.is_empty():
		_copy_dir(_episode, ProjectSettings.globalize_path(Episode.root).path_join(
			_episode.get_base_dir().get_file()).path_join(_episode.get_file()))
	get_tree().root.size = Vector2i(1280, 720)
	var raw := FileAccess.get_file_as_string(_note)
	var title := FrontMatter.field_of(raw, "title")
	var note := NoteStore.create(title if not title.is_empty() else _note.get_file().get_basename(),
		String(FrontMatter.split(raw)["body"]), NoteStore.blocks_of(_note))
	_main = App.made()
	add_child(_main)
	for i in 30:
		await get_tree().process_frame
	App.open(_main, note)
	var t0 := Time.get_ticks_msec()
	# (a table built on its worker is out of the tree until it stands)
	while _stage_set() == null or _stage_set().stood.is_empty() or not (_stage_set().stood["root"] as Node).is_inside_tree():
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > 150000:
			print("prop_move_probe: no set stood in 150 s (format %s, attached %s)"
				% [Director.resolved_format(), Director.is_attached()])
			get_tree().quit(1)
			return
	print("prop_move_probe: %s open, its set stood after %.1f s"
		% [Director.resolved_format(), (Time.get_ticks_msec() - t0) / 1000.0])
	await _frames_for(5.0)
	Spectrum.transport_play()
	var asked := Time.get_ticks_msec()
	while Spectrum.current.time < _at and Time.get_ticks_msec() - asked < 120000:
		await get_tree().process_frame
	Spectrum.set_paused(true)
	await _frames_for(2.0)
	print("prop_move_probe: paused at %.2f s" % Spectrum.current.time)
	if _shots:
		await _shoot("before")
	await _move("moved while paused", _by)
	await _move("moved again", -_by * 0.6)
	print("prop_move_probe: Play")
	var at := Spectrum.current.time
	var since := Time.get_ticks_usec()
	var last := since
	Spectrum.transport_play()
	while Spectrum.current.time <= at and Time.get_ticks_usec() - since < 90 * 1000000:
		await get_tree().process_frame
		last = _said_long(since, last)
	print("prop_move_probe: the clock moved %.0f ms after Play" % ((Time.get_ticks_usec() - since) / 1000.0))
	await _watched(5.0)
	if _again > 0.0:
		print("prop_move_probe: stopped, and Play from the top")
		Spectrum.transport_stop()
		await _frames_for(3.0)
		since = Time.get_ticks_usec()
		Spectrum.transport_play()
		while not (Spectrum.transport_playing() and Spectrum.current.time > 0.0 and Spectrum.current.time < at) \
				and Time.get_ticks_usec() - since < 90 * 1000000:
			await get_tree().process_frame
		print("prop_move_probe: playing from the top %.0f ms after Play" % ((Time.get_ticks_usec() - since) / 1000.0))
		await _watched(_again)
	get_tree().quit(0)


## [param secs] seconds of frames, every long one said.
func _watched(secs: float) -> void:
	var since := Time.get_ticks_usec()
	var last := since
	while Time.get_ticks_usec() - since < int(secs * 1e6):
		await get_tree().process_frame
		last = _said_long(since, last)


## The thing moved [param by] cm across by its card, then watched until a set stood again with it has landed.
func _move(what: String, by: float) -> void:
	var sec := _props()
	if sec == null:
		print("prop_move_probe: no entry of the Props card is moved by its %s here" % _field)
		return
	var row := _row_of(sec)
	var key := String(row["key"])
	var name := key if not key.contains(":") else key.get_slice(":", 1)
	if sec is SetRoles:
		name = (sec as SetRoles).thing_of(key)
	var node := _node_of(name)
	var was := node.global_transform if node != null else Transform3D.IDENTITY
	var before: Variant = _stage_set().stood["root"]
	var values: Dictionary = row.get("values", {})
	var now: Variant = values.get(_field)
	if now == null:
		now = ((row["fields"] as Dictionary)[_field] as Dictionary).get("default", 0.0)
	var since := Time.get_ticks_usec()
	var last := since
	var err := sec.set_field(key, _field, float(now if now is float or now is int else 0.0) + by)
	print("prop_move_probe: %s - %s's %s from %s by %.1f%s (the call %.1f ms)" % [what, name, _field, now, by,
		"" if err.is_empty() else " REFUSED: " + err, (Time.get_ticks_usec() - since) / 1000.0])
	var shown := false
	while Time.get_ticks_usec() - since < int(_watch * 1e6):
		await get_tree().process_frame
		last = _said_long(since, last)
		var stood: Dictionary = _stage_set().stood
		node = _node_of(name)
		if not shown and node != null and not node.global_transform.is_equal_approx(was):
			shown = true
			print("prop_move_probe:   drawn moved after %.0f ms" % ((Time.get_ticks_usec() - since) / 1000.0))
			if _shots:
				await _shoot(what + " shown")
				last = Time.get_ticks_usec()
		if stood["root"] != before:
			print("prop_move_probe:   the set stood again landed after %.0f ms (waiting %s)" % [
				(Time.get_ticks_usec() - since) / 1000.0, Spectrum.waiting()])
			await _frames_for(1.0)
			if _shots:
				await _shoot(what + " landed")
			return
	print("prop_move_probe:   no set stood again within %.0f s (waiting %s)" % [_watch, Spectrum.waiting()])


func _said_long(since: int, last: int) -> int:
	var now := Time.get_ticks_usec()
	if (now - last) / 1000 >= _long:
		print("prop_move_probe:   %7.0f ms  a frame of %d ms" % [(now - since) / 1000.0, (now - last) / 1000])
	return now


func _stage_set() -> SetPart:
	var f: Format = Director._format
	return f.part(SetPart) as SetPart if f != null and is_instance_valid(f) else null


## The node of thing [param name] of the set standing, null where it has none.
func _node_of(name: String) -> Node3D:
	var rig := (_stage_set().stood.get("rigs", {}) as Dictionary).get(name) as PropRig
	return rig.node if rig != null and is_instance_valid(rig.node) else null


## The Props card's section with an entry the probe moves ([method _row_of]).
func _props() -> PropSection:
	for s: Variant in App.reading(_main).prop_sections:
		if not _row_of(s).is_empty():
			return s
	return null


func _row_of(sec: PropSection) -> Dictionary:
	for r: Dictionary in sec.rows():
		if (r.get("fields", {}) as Dictionary).has(_field) and (_thing.is_empty() or String(r["key"]) == _thing):
			return r
	return {}


func _frames_for(secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame


func _shoot(what: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(ProjectSettings.globalize_path(ROOT).path_join("%s.png" % what.replace(" ", "_")))


func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))
