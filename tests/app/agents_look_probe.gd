extends "res://tests/probe_case.gd"

## agents_look_probe - the Agents panel photographed over a stand-in show, its jobs made up: the Assistant's notes open with one
## of them at work, its messages listed, and then two more entries open; and what the note makes, by role, with things to look at;
## and the Assistant with no note. For looking.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/app/agents_look_probe.gd 60 --out=dist/agents_look


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := "dist/agents_look"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://" + out))
	get_window().size = Vector2i(1600, 900)
	var show := TextureRect.new()
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(0.9, 0.55, 0.3), Color(0.25, 0.5, 0.8)])
	g.fill_to = Vector2(1, 1)
	show.texture = g
	show.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(show)
	var dir := ProjectSettings.globalize_path("user://agents_look_probe")
	DirAccess.make_dir_recursive_absolute(dir)
	_jobs(dir)
	for i in range(1, 4):
		_put(dir.path_join("%04d.json" % i), {"query": "The windmills on the hill should stand on level ground."})
		_put(dir.path_join("%04d.assistant.json" % i),
			{"index": i, "query": "The windmills on the hill should stand on level ground.",
			"status": "done", "session_id": "s", "response": "They stand level now.", "backend": "claude_cli"})
	Assistant.root = dir
	_pipeline()
	var a: Assistant = preload("res://src/app/assistant.gd").new()
	a.hold = true
	add_child(a)
	a._set_expanded(true)
	_at_work(a)
	await _shot(out, "rest")
	(a._entries[0] as Dictionary).expanded = true
	a._refresh_list()
	get_window().size = Vector2i(1600, 420)
	await _shot(out, "foot")
	get_window().size = Vector2i(1600, 900)
	a._work.open("painter")
	a._work.open("designer")
	a._work.open("assistant", false)
	for e: Dictionary in a._entries:
		e.status = "done"
	a._refresh_list()
	await _shot(out, "open")
	a._work.open("painter", false)
	a._work.open("designer", false)
	a._work.open(PipelineRow.BUILDER)
	a._work.open("writer")
	var well: Dictionary = PipelineCard.open_one.row("old stone well")
	(well["entry"] as EntryCard).open = true
	(well["entry"] as EntryCard).toggled.emit(true)
	await _shot(out, "pipeline")
	for role: String in AgentsAtWork.roles():
		a._work.open(role, false)
	a._entries.clear()
	a._refresh_list()
	await _shot(out, "noteless")
	a.queue_free()
	Assistant.root = ""
	AgentJobs.lately_path = AgentJobs.LATELY_PATH
	AgentJobs._running.clear()
	AgentJobs._queue.clear()
	Files.remove_tree(dir)
	print("agents_look_probe: wrote its pictures in ", out)
	get_tree().quit(0)


func _jobs(dir: String) -> void:
	var now := int(Time.get_unix_time_from_system())
	var img := Image.create(640, 360, false, Image.FORMAT_RGB8)
	img.fill(Color(0.4, 0.6, 0.5))
	img.save_png(dir.path_join("made.png"))
	AgentJobs.lately_path = dir.path_join("lately.json")
	_put(AgentJobs.lately_path, {"jobs": [
		{"id": "a", "role": "painter", "label": "table picture:3", "agent": "codex", "state": "done", "started": now - 400,
			"ended": now - 310, "picture": dir.path_join("made.png")},
		{"id": "b", "role": "designer", "label": "prop design", "agent": "claude", "model": "opus", "effort": "high",
			"state": "failed", "started": now - 4000, "ended": now - 3700, "error": "the usage limit was reached"},
		{"id": "c", "role": "designer", "label": "head phrases", "agent": "claude", "state": "done", "started": now - 9000,
			"ended": now - 8800, "said": "Twelve phrases, four of them slow.\nThe nod is a little deeper than before."}]})
	AgentJobs._running = {"r": {"id": "r", "kind": "text", "role": "writer", "label": "city script", "backend": "claude",
		"model": "opus", "started": now - 95, "pid": -1, "_status_at": now + 3, "_status": "writing (~4K tokens) · 1:35"}}
	AgentJobs._queue = [{"id": "q", "kind": "image", "label": "table picture:4", "backend": "codex"}]


func _at_work(a: Assistant) -> void:
	var now := int(Time.get_unix_time_from_system())
	var e: Dictionary = a._entries[0]
	e.merge({"status": "running", "expanded": true, "started_at": Time.get_ticks_msec() - 431000}, true)
	var log := AgentLog.new()
	log.begin()
	for step: Array in [["", "You want the rocks off the shore lighter and scattered."], ["Read", {"file_path": "/a/rocks.gd"}],
			["Read", {"file_path": "/a/layouts.gd"}], ["Read", {"file_path": "/a/shore.gd"}],
				["WebSearch", {"query": "sea stacks"}],
			["", "Found it: the rocks are laid along three straight lines, and each is twice as wide as it is tall, so they read as a wall."],
			["Edit", {"file_path": "/a/layouts.gd"}], ["Edit", {"file_path": "/a/sea_stack.prop.json"}],
			["Bash", {"command": "x", "description": "Compare the shore at three moments"}]]:
		log.read("claude_cli", {"type": "assistant", "message": {"content": [{"type": "text", "text": step[1]} if step[0] == ""
			else {"type": "tool_use", "name": step[0], "input": step[1]}]}})
	e.log = log
	var other: Dictionary = a._entries[1]
	other.merge({"status": "running", "started_at": Time.get_ticks_msec() - 61000, "log": AgentLog.of([{"at": 9,
		"text": "The trees are drawn from three pictures each; I'm adding depth to the nearest ones."}])}, true)
	a._refresh_list()


## A section of made-up rows.
class Rows extends PipelineSection:
	func rows() -> Array[PipelineRow]:
		var out: Array[PipelineRow] = []
		for d: Array in [["Script", "made", "", ""], ["old stone well", "unplaced", "In the plan, and nowhere in the place.",
				"The village well, standing on the green. About 2.4 cm across its roof."],
				["oil lamp", "left_over", "Episode #671212's, not in this one's plan. Generate takes it off.", "An oil lamp."],
				["harbor crane", "missing", "In the plan. Generate designs it.", "A crane."]]:
			var r := PipelineRow.new(String(d[0]), String(d[0]))
			r.state = d[1]
			r.said = d[2]
			r.about = d[3]
			r.again = "Design it again"
			r.role = "writer" if d[0] == "Script" else ""
			out.append(r)
		return out


func _pipeline() -> void:
	var panel := SidePanel.new()
	add_child(panel)
	var card := PipelineCard.new()
	card.put_on(panel)
	card.add(Rows.new())
	card.refresh()


func _put(path: String, d: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()


func _shot(out: String, name: String) -> void:
	for i in 50:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://%s/%s.png" % [out, name])
