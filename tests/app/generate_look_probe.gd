extends "res://tests/probe_case.gd"

## generate_look_probe - the open note's button over the row, photographed in each of its states, and with the Agents panel open
## above it ([StateButton], [method Shell.over_row]). For looking.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/generate_look_probe.gd 60 --out=dist/generate_look

const Stub := preload("res://tests/ui/pipeline_stub_section.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "dist/generate_look"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	get_window().size = Vector2i(1280, 720)
	var show := ColorRect.new()
	show.color = Color(0.13, 0.25, 0.32)
	show.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(show)
	var ch: Chrome = preload("res://src/app/chrome.gd").new()
	add_child(ch)
	ch.set_environment_open(false, false)
	ch.set_home(func() -> String: return "")
	var panel := SidePanel.new()
	panel.visible = false
	add_child(panel)
	var card := PipelineCard.new()
	card.put_on(panel)
	var s := Stub.new("Episode")
	card.add(s)
	for look: Array in [["unfinished", ["made", "missing", "missing", "stale"], true, false],
		["active", ["made", "running", "missing"], true,
			true], ["failed", ["made", "failed"], true, false], ["idle", ["made", "made"], false, false]]:
		s.listed.clear()
		for i: int in (look[1] as Array).size():
			var r := PipelineRow.new("r%d" % i, "Step %d" % i)
			r.state = look[1][i]
			s.listed.append(r)
		s.has_missing = look[2]
		s.is_busy = look[3]
		s.again = PackedStringArray(["Step 0"])
		card.refresh()
		await _shot(out, String(look[0]))
	(ch._row_buttons[&"assistant"] as Button).pressed.emit()
	await _shot(out, "panel")
	print("generate_look_probe: wrote its pictures in ", out)
	get_tree().quit(0)


func _shot(out: String, name: String) -> void:
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://%s/%s.png" % [out, name])
