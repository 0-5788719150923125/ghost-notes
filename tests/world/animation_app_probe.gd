extends Node

## animation_app_probe - a voiced cartoon's note as the app opens it ([AnimationPart], [AnimationRows]; next/animation_study.md):
## a copy of the note opened on main the way a click opens it, in roots of its own, nothing of the author's written. It prints
## the cards its panel built, the Pipeline's rows, the format in use and what the Animation part says over its frame; with
## `--play`, it plays that many seconds (the voices made as Play makes them) and photographs the window. For looking; nothing
## is held.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/world/animation_app_probe.gd 300 --note=<file.md> [--play=S] [--out=<dir>]
##       [--stand-in=juna:PUPPET,pell:PUPPET] [--set=SET] [--frames=3,6,9]
##
## `--stand-in` plays a character as another puppet on the library's shelf (read, never written), and `--set` the set as another
## of the `sets` shelf, to see the show before its own are made; `--frames` writes the stage at those show times
## (`frame_<t>.png`), and `--play` runs that far, both on the time heard ([method FormatPart.heard_now]): what the stage draws,
## which waits where a voice is late.

const ROOT := "user://animation_app_probe"

var _out := "user://animation_app_probe/look"
var _note := ""
var _play := 0.0
var _stand_in := {}
var _set := ""
var _frames: Array = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.trim_prefix("--out=")
		elif a.begins_with("--note="):
			_note = a.trim_prefix("--note=")
		elif a.begins_with("--play="):
			_play = float(a.trim_prefix("--play="))
		elif a.begins_with("--stand-in="):
			for pair: String in a.trim_prefix("--stand-in=").split(","):
				_stand_in[pair.get_slice(":", 0)] = pair.get_slice(":", 1)
		elif a.begins_with("--set="):
			_set = a.trim_prefix("--set=")
		elif a.begins_with("--frames="):
			for t: String in a.trim_prefix("--frames=").split(","):
				_frames.append(float(t))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(_out))
	NoteStore.root = ROOT + "/notes"
	NoteUpload.root = ROOT + "/folders"
	get_tree().root.size = Vector2i(1600, 900)
	var raw := FileAccess.get_file_as_string(_note)
	var blocks := NoteStore.blocks_of(_note)
	var title := FrontMatter.field_of(raw, "title")
	var note := NoteStore.create(title if not title.is_empty() else "Animation probe", String(FrontMatter.split(raw)["body"]),
		blocks)
	print("animation_app_probe: blocks %s" % str(blocks.keys()))
	var main_node: Node = preload("res://scenes/main.tscn").instantiate()
	add_child(main_node)
	for i in 30:
		await get_tree().process_frame
	main_node.get("_list").call("_open", note)
	for i in 90:
		await get_tree().process_frame
	var panel: Node = main_node.get("_generative")
	var cards: Dictionary = panel.get("_block_cards") if panel != null else {}
	print("animation_app_probe: cards %s" % str(cards.keys()))
	print("animation_app_probe: format %s" % Director.resolved_format())
	var pipe: Object = panel.get("_pipeline") if panel != null else null
	if pipe != null and pipe.has_method("names"):
		print("animation_app_probe: pipeline rows %s" % str(pipe.call("names")))
	if _play > 0.0:
		# (Play does nothing until the voice host is up, as the transport's button stays gray till then)
		var w0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - w0 < 120000:
			var host: Object = panel.get("_host")
			if host != null and bool(host.call(&"is_up")):
				break
			await get_tree().process_frame
		print("animation_app_probe: voice host up after %.0f s" % ((Time.get_ticks_msec() - w0) / 1000.0))
		var cast: Object = panel.get("_cast")
		var pick: OptionButton = cast.get("voice_pick") if cast != null else null
		while pick != null and pick.selected < 0 and Time.get_ticks_msec() - w0 < 180000:
			await get_tree().process_frame
		print("animation_app_probe: voices listed after %.0f s (%d)" % [(Time.get_ticks_msec() - w0) / 1000.0,
			pick.item_count if pick != null else -1])
		panel.call(&"_transport_play")
		for i in 10:
			await get_tree().process_frame
		var stream: Object = panel.get("_stream")
		print("animation_app_probe: pressed Play: live %s, status \"%s\"" % [stream.call(&"live") if stream != null else "?",
			(panel.get("_status") as Label).text if panel.get("_status") is Label else ""])
		var t0 := Time.get_ticks_msec()
		var told := 0
		var stood := false
		while (not Director.is_attached() or _heard(main_node) < _play) \
				and Time.get_ticks_msec() - t0 < int(_play * 1000.0) + 200000:
			await get_tree().process_frame
			var part: Node = _part()
			if part != null and not stood and (not _stand_in.is_empty() or not _set.is_empty()) \
					and not (part.get("_cast") as PackedStringArray).is_empty():
				stood = true
				_stand(part)
			if not _frames.is_empty() and _heard(main_node) >= float(_frames[0]) and Director.is_attached():
				await _shot(main_node, float(_frames.pop_front()))
			if Time.get_ticks_msec() - t0 > told:
				told += 10000
				print("animation_app_probe: %.0f s in: attached %s, show time %.1f s, format %s" % [
					(Time.get_ticks_msec() - t0) / 1000.0, Director.is_attached(), Spectrum.current.time,
					str(main_node.get("_format"))])
	else:
		for i in 30:
			await get_tree().process_frame
	var part: Node = _part()
	if part != null and main_node.get("_subtitles") != null:
		var sp := Speech.new()
		var subs: Object = main_node.get("_subtitles")
		sp.take(subs.get("words"), subs.get("phones"))
		for l: Dictionary in sp.lines():
			print("animation_app_probe: line %-8s %5.2f - %5.2f" % [String(l["who"]), float(l["t0"]), float(l["t1"])])
		for sh: Dictionary in Coverage.shots(part.get("_cast"), sp.lines(), 0.0, INF):
			print("animation_app_probe: shot at %5.2f on %s" % [float(sh["at"]), String(sh["on"])])
	if part != null:
		var said: Label = part.get("_note")
		print("animation_app_probe: the part says \"%s\"; cast %s; keys %s" % [said.text if said.visible else "",
			str(part.get("_cast")), "made" if part.get("_keys") != null else "none"])
	else:
		print("animation_app_probe: no Animation part mounted")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		if img != null:
			img.save_png(ProjectSettings.globalize_path(_out).path_join("app.png"))
	print("animation_app_probe: show time %.1f s, wrote %s" % [Spectrum.current.time,
		ProjectSettings.globalize_path(_out).path_join("app.png")])
	Spectrum.transport_stop()
	for i in 10:
		await get_tree().process_frame
	get_tree().quit(0)


# The stand-ins and the set put in for the cast's own and the place's, looked for at once.
func _stand(part: Node) -> void:
	var names: Dictionary = part.get("_names")
	for k: Variant in _stand_in:
		if names.has(k):
			names[k] = _stand_in[k]
	part.set("_puppets", {})
	if not _set.is_empty():
		part.set("_set_file", PuppetRig.set_file(_set))
	part.set("_looked_ms", -100000)
	print("animation_app_probe: standing in %s, set %s" % [str(names), str(part.get("_set_file"))])


# The stage as it is drawn at show time [param t], written.
func _shot(main_node: Node, t: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var stage: SubViewport = main_node.get("_stage")
	var img := stage.get_texture().get_image() if stage != null else null
	if img != null:
		var f := ProjectSettings.globalize_path(_out).path_join("frame_%04.1f.png" % t)
		img.save_png(f)
		print("animation_app_probe: at %.1f s heard (asked %.1f) wrote %s" % [_heard(main_node), t, f])


# The show time heard: the subtitles' clock, which waits for a late voice; the show's where there are none.
func _heard(main_node: Node) -> float:
	return FormatPart.heard_now(main_node.get("_subtitles"), Spectrum.current.time)


func _part() -> Node:
	var f: Variant = get_child(0).get("_format") if get_child_count() > 0 else null
	if f is Format:
		return (f as Format).part_by("animation")
	return null
