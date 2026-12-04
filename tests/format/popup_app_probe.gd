extends Node

## popup_app_probe - a pop-up book note as the app plays it: opened on main the way a click opens it, played, stopped and played
## again as the transport's buttons do, every long frame of the app's thread said with the show's clock, whether it is paused and
## what holds its time. In roots of its own: the note is a copy of `--note` (with the design kept beside it, `popup.json`); its
## pictures are read from the library, never written. For looking; nothing is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/format/popup_app_probe.gd 300 --note=<note.md> [--design=<popup.json>]
##       [--play=S] [--again=S] [--with=<note.md>] [--seek=S] [--marks] [--shadows=<folder>]
##
## `--seek` then scrubs the playing reading to that show time and watches it as long as `--again`. `--with` copies another note
## beside it, with its folder (a song the pop-up's Sound lays under the reading). `--play` is how long the first play runs (wall
## seconds), `--again` the play after the stop. A frame of the app's thread over [constant LONG_MS] is printed as it ends, with
## how far the show's clock moved over it (sound heard while nothing was drawn), what held the show and where its time went; what
## holds it is said as it changes; each second the show's clock, its pause and its waits. `--marks` names the subtree of the app a
## long frame was spent in (a [Mark] after every node, nine levels down), and a look at each Props section is timed. `--shadows`
## (after `--seek`) holds the show there and photographs its stage by each shadow-casting light alone and with each standing
## piece taken away ([method _lit]).

const ROOT := "user://popup_app_probe"
## A frame this long or longer (ms) is said.
const LONG_MS := 150
## Past this much of the machine's memory (MB) the probe stops itself: a runaway is said, never left to take the machine.
const MOST_MB := 6000

var _note := ""
var _design := ""
var _play := 12.0
var _again := 20.0
var _with := ""
var _seek := -1.0
var _shadows := ""
var _last_us := 0
var _last_show := 0.0
## When the frame under way began, its autoloads had run, the app under this node had, and it was handed to the renderer
## (ticks, microseconds), and the same of the frame before.
var _at := [0, 0, 0, 0]
var _was := [0, 0, 0, 0]


## Stamps when the node before it and all under that have run (`--marks`): the gap to the stamp before is that subtree's cost.
class Mark extends Node:
	var of := ""
	var at := 0

	func _process(_delta: float) -> void:
		at = Time.get_ticks_usec()


var _marks: Array = []


## A mark after every child of [param node], and so on down [param deep] levels: each named by its path and its script.
func _mark(node: Node, label: String, deep := 0) -> void:
	for c in node.get_children():
		if c is Mark:
			continue
		var sc: Script = c.get_script()
		var name := "%s/%s%s" % [label, c.name, " (%s)" % sc.resource_path.get_file() if sc != null else ""]
		if deep > 0:
			_mark(c, name, deep - 1)
		var m := Mark.new()
		m.of = name
		node.add_child(m, false, Node.INTERNAL_MODE_DISABLED)
		node.move_child(m, c.get_index() + 1)
		_marks.append(m)


## Where the frame before spent its time, by the marks: each subtree that took 20 ms or more.
func _say_marks() -> void:
	var by_at := _marks.filter(func(m: Variant) -> bool: return is_instance_valid(m) and (m as Mark).is_inside_tree())
	by_at.sort_custom(func(a: Mark, b: Mark) -> bool: return a.at < b.at)
	var before: int = _was[1]
	for m in by_at:
		if (m as Mark).at < before:
			continue
		if (m as Mark).at - before >= 20000:
			print("popup_app_probe:       %s %d ms" % [(m as Mark).of, ((m as Mark).at - before) / 1000])
		before = (m as Mark).at


## Stamps when the app's nodes have all run: the last child of this node.
class After extends Node:
	var at: Array

	func _process(_delta: float) -> void:
		at[2] = Time.get_ticks_usec()
var _last_held := "[]"


func _ready() -> void:
	get_tree().process_frame.connect(func() -> void:
		_was = _at.duplicate()
		_at[0] = Time.get_ticks_usec())
	RenderingServer.frame_pre_draw.connect(func() -> void: _at[3] = Time.get_ticks_usec())
	_run.call_deferred()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var held := str(Spectrum._waits.keys())
	if _last_us > 0 and now - _last_us >= LONG_MS * 1000:
		print("popup_app_probe: LONG FRAME %d ms at show %.2f s, which it moved %.2f s over (paused %s, held for %s)"
			% [(now - _last_us) / 1000, Spectrum.current.time, Spectrum.current.time - _last_show, Spectrum.paused, held])
		print("popup_app_probe:     of it: the autoloads %d ms, the app's nodes %d, to the renderer %d, drawn and waited %d"
			% [(_was[1] - _was[0]) / 1000, (_was[2] - _was[1]) / 1000, (_was[3] - _was[2]) / 1000, (_at[0] - _was[3]) / 1000])
		_say_marks()
	_at[1] = now
	if held != _last_held:
		print("popup_app_probe:   at show %.2f s held for %s" % [Spectrum.current.time, held])
	_last_held = held
	_last_show = Spectrum.current.time
	_last_us = now


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a)
		if s.begins_with("--note="):
			_note = s.trim_prefix("--note=")
		elif s.begins_with("--design="):
			_design = s.trim_prefix("--design=")
		elif s.begins_with("--play="):
			_play = float(s.trim_prefix("--play="))
		elif s.begins_with("--again="):
			_again = float(s.trim_prefix("--again="))
		elif s.begins_with("--with="):
			_with = s.trim_prefix("--with=")
		elif s.begins_with("--seek="):
			_seek = float(s.trim_prefix("--seek="))
		elif s.begins_with("--shadows="):
			_shadows = s.trim_prefix("--shadows=")
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	get_tree().root.size = Vector2i(1280, 720)
	var text := FileAccess.get_file_as_string(_note)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(NoteStore.root))
	var note := ProjectSettings.globalize_path(NoteStore.root).path_join(_note.get_file())
	var f := FileAccess.open(note, FileAccess.WRITE)
	f.store_string(text)
	f.close()
	if not _design.is_empty():
		var dir := NoteUpload.folder_of(note)
		DirAccess.make_dir_recursive_absolute(dir)
		var d := FileAccess.open(dir.path_join("popup.json"), FileAccess.WRITE)
		d.store_string(FileAccess.get_file_as_string(_design))
		d.close()
	if not _with.is_empty():
		var other := ProjectSettings.globalize_path(NoteStore.root).path_join(_with.get_file())
		var w := FileAccess.open(other, FileAccess.WRITE)
		w.store_string(FileAccess.get_file_as_string(_with))
		w.close()
		_copy_dir(NoteUpload.folder_of(_with).replace(ProjectSettings.globalize_path(NoteUpload.root),
			ProjectSettings.globalize_path("user://readings")), NoteUpload.folder_of(other))
	var main_node: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main_node)
	var after := After.new()
	after.at = _at
	add_child(after)
	for i in 30:
		await get_tree().process_frame
	main_node._list._open(note)
	for i in 60:
		await get_tree().process_frame
	var panel: Node = main_node.get("_generative")
	var secs: Array = (panel.get("prop_sections") as Array) if panel != null else []
	print("popup_app_probe: opened; format %s; the Props card's sections %s" % [Director.resolved_format(),
		str(secs.map(func(x: Object) -> String: return (x.get_script() as Script).resource_path.get_file()))])
	for sec in secs:
		print("popup_app_probe:   %s lists %s" % [(sec.get_script() as Script).resource_path.get_file(),
			str((sec.call("rows") as Array).map(func(r: Dictionary) -> String: return String(r["key"])))])
	# what a look at each section costs this thread: as it stands, and after the note's words are said to have changed
	for sec in secs:
		var t := Time.get_ticks_usec()
		sec.call("rows")
		var plain := Time.get_ticks_usec() - t
		if sec.has_method("words_changed"):
			sec.call("words_changed")
		t = Time.get_ticks_usec()
		sec.call("rows")
		print("popup_app_probe:   %s looked at in %d ms; its words changed, %d ms" % [(sec.get_script() as
			Script).resource_path.get_file(), plain / 1000, (Time.get_ticks_usec() - t) / 1000])
	if OS.get_cmdline_user_args().has("--marks"):
		_mark(main_node, "main", 9)
	await _played("first play", _play)
	print("popup_app_probe: stop")
	Spectrum.transport_stop()
	for i in 30:
		await get_tree().process_frame
	await _played("play again", _again)
	if _seek >= 0.0:
		print("popup_app_probe: seek to %.1f s" % _seek)
		Spectrum.seek(_seek)
		await _watched("after the seek", _again)
	if not _shadows.is_empty():
		await _lit(main_node)
	Spectrum.transport_stop()
	for i in 10:
		await get_tree().process_frame
	get_tree().quit(0)


## Play pressed, then [param secs] wall seconds watched: the clock, its pause and its waits each second.
func _played(what: String, secs: float) -> void:
	print("popup_app_probe: %s" % what)
	Spectrum.transport_play()
	await _watched(what, secs)


## [param secs] wall seconds watched: the clock, its pause, its waits and the memory each second.
func _watched(what: String, secs: float) -> void:
	var t0 := Time.get_ticks_msec()
	var said := 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await get_tree().process_frame
		var s := (Time.get_ticks_msec() - t0) / 1000
		if s > said:
			said = s
			var mem := _rss_mb()
			print("popup_app_probe:   %s +%d s: show %.2f s, playing %s, paused %s, waiting %s, memory %d MB (Godot's own %d MB)"
				% [what, s, Spectrum.current.time, Spectrum.transport_playing(), Spectrum.paused, Spectrum.waiting(), mem,
					OS.get_static_memory_usage() / 1048576])
			if mem > MOST_MB:
				print("popup_app_probe: STOPPED - the process holds %d MB" % mem)
				get_tree().quit(1)
				return
	# the window as it stands at the end of the play, and how bright the stage is
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		var file := ProjectSettings.globalize_path(ROOT).path_join("%s.png" % what.replace(" ", "_"))
		img.save_png(file)
		var sum := 0.0
		for i in 400:
			sum += img.get_pixel(int(img.get_width() * (0.35 + 0.6 * float(i % 20) / 20.0)),
				int(img.get_height() * (0.05 + 0.85 * float(i / 20) / 20.0))).get_luminance()
		print("popup_app_probe: %s ends at show %.2f s, the stage's mean light %.3f -> %s" % [what, Spectrum.current.time,
			sum / 400.0, file])



## The show held where it is and its stage photographed into `--shadows`' folder: as it is lit, by each light that casts a
## shadow alone, and with each piece standing on the spread taken away in turn (as lit, and by each of those lights alone) - what
## each light's shadow of each piece is, told apart. Every light and every piece standing is listed first.
func _lit(main_node: Node) -> void:
	Spectrum.transport_pause()
	for i in 20:
		await get_tree().process_frame
	Director.hold(true)
	main_node.process_mode = Node.PROCESS_MODE_DISABLED
	var stage: SubViewport = main_node.get("_stage")
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	DirAccess.make_dir_recursive_absolute(_shadows)
	var lights: Array = stage.find_children("*", "Light3D", true, false).filter(func(l: Light3D) -> bool:
		return l.is_visible_in_tree() and l.light_energy > 0.0)
	for i in lights.size():
		var l: Light3D = lights[i]
		print("popup_app_probe: light %d %s at %s toward %s, energy %.2f, color %s, shadow %s, range %s, size %s, under %s" % [i,
			l.get_class(), str(l.global_position), str(-l.global_basis.z), l.light_energy, str(l.light_color), l.shadow_enabled,
			str(l.get("omni_range") if l is OmniLight3D else l.get("spot_range")), str(l.light_size), str(l.get_parent().name)])
	var pp := (Director._format as Format).part(PopupPart) as PopupPart
	var pieces: Array = pp._pool.filter(func(m: MeshInstance3D) -> bool: return m.visible)
	for i in pieces.size():
		var mat := (pieces[i] as MeshInstance3D).material_override as ShaderMaterial
		var tex: Texture2D = mat.get_shader_parameter("tex")
		print("popup_app_probe: piece %d %s, height %s, crease %s, casts %d" % [i, tex.resource_path.get_file() if tex != null
			else "", str(mat.get_shader_parameter("height")), str(mat.get_shader_parameter("crease")),
			(pieces[i] as MeshInstance3D).cast_shadow])
	var cam := stage.get_camera_3d()
	print("popup_app_probe: the eye at %s, fov %.1f, show %.2f s" % [str(cam.global_position), cam.fov, Spectrum.current.time])
	var casting: Array = lights.filter(func(l: Light3D) -> bool: return l.shadow_enabled)
	var looks := [["lit", lights]]
	for l in casting:
		looks.append(["light%d" % lights.find(l), [l]])
	for look in looks:
		for l in lights:
			(l as Light3D).visible = (look[1] as Array).has(l)
		await _photo(stage, "%s" % look[0])
		for i in pieces.size():
			(pieces[i] as MeshInstance3D).visible = false
			await _photo(stage, "%s_less%d" % [look[0], i])
			(pieces[i] as MeshInstance3D).visible = true
	for l in lights:
		(l as Light3D).visible = true


func _photo(stage: SubViewport, name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := stage.get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_LANCZOS)
	img.save_png(_shadows.path_join(name + ".png"))


## The folder [param from] copied whole to [param to].
func _copy_dir(from: String, to: String) -> void:
	DirAccess.make_dir_recursive_absolute(to)
	for f in DirAccess.get_files_at(from):
		DirAccess.copy_absolute(from.path_join(f), to.path_join(f))
	for d in DirAccess.get_directories_at(from):
		_copy_dir(from.path_join(d), to.path_join(d))


## The process's resident memory (MB), read from the kernel.
func _rss_mb() -> int:
	for line in FileAccess.get_file_as_string("/proc/self/status").split("\n"):
		if line.begins_with("VmRSS:"):
			return int(line.split(":")[1].strip_edges().split(" ")[0]) / 1024
	return 0
