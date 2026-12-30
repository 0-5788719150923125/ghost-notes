extends "res://tests/check_case.gd"

## muse_agent_check - Meta's Muse through the Muse CLI as a writer ([TextGen.Muse]), with no agent
## run: argv and the message are pure, and the stream is shaped as the CLI writes it.
##
##   godot --headless --path . --script res://tests/agent/muse_agent_check.gd
##
## - The command: flags and paths only; the prompt's words are in no argument. A stateless run logs
##   no session; a job keeping one names it. The tier is the model (Spark for what is heard, Ember
##   for the bookkeeping) and the lightest effort for designs; a chosen model and level win. No web
##   unasked (control: asked, the flag stays off). Ghost's tools are one server named in a per-run
##   override, its token in the environment, never argv (control: no tools, no override and no session kept).
## - The message: what an agent with tools is told first, the system prompt, which picture is which,
##   then the prompt; a resumed turn sends only the new message, since the session holds the rest.
##   An unreadable picture is refused, never sent as a promise.
## - The reply: the words of the run's last event when it ended done. A failed run says why, from its
##   reason; with no stream at all, from the CLI's last complaint (control: neither, and it says so).
## - The session, the cost and the doing: the session id rides the stream, else the job's own; tokens
##   are summed off the usage event, dollars never; words arriving are writing, the last event finishing.

const WORDS := "THE-AUTHOR'S \"WORDS\" $(echo no)"

var _scratch := ""


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := root.get_node_or_null("Settings")
	if settings != null:
		settings.set("_read_only", true)
	_scratch = ProjectSettings.globalize_path("user://muse_agent_check")
	Files.remove_tree(_scratch)
	DirAccess.make_dir_recursive_absolute(_scratch)
	for check: Callable in [_command, _message, _reply, _sessions]:
		if not bool(check.call()):
			_ok(false, "a check stopped part way (script error?)")
	Files.remove_tree(_scratch)
	print("muse_agent_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


static func _after(args: PackedStringArray, flag: String) -> String:
	var at := args.find(flag)
	return args[at + 1] if at >= 0 and at + 1 < args.size() else ""


func _command() -> bool:
	print("-- the command")
	var dir := _scratch.path_join("job")
	var job := {"dir": dir, "tier": "best", "prompt": WORDS, "system": WORDS}
	var w: PackedStringArray = TextGen.Muse.argv(job, [])
	_ok(not " ".join(w).contains("WORDS"), "the writer's argv holds no word of the prompt or the system prompt")
	_ok(w.slice(0, 4) == PackedStringArray(["exec", "--json", "--prompt-file", dir.path_join("prompt.txt")]),
		"exec --json, the prompt from its file")
	_ok(w.has("--yolo") and w.has("--disable-request-user-input") and w.has("--no-session-log"),
		"unattended with no setup, and stateless: no session logged")
	_ok(_after(w, "-m") == "muse-spark-1.3" and not w.has("--reasoning-effort"),
		"best, unasked: Spark, the CLI's own effort")
	_ok(w.has("--disable-web-tools"), "no web unasked")
	var web := TextGen.Muse.argv({"dir": dir, "web": true, "prompt": "x"}, [])
	_ok(not web.has("--disable-web-tools"), "the control: asked, the flag stays off")
	var fast := TextGen.Muse.argv({"dir": dir, "tier": "fast", "prompt": "x"}, [])
	_ok(_after(fast, "-m") == "muse-ember-1.1" and _after(fast, "--reasoning-effort") == "low",
		"fast: Ember at the lightest effort")
	var chosen := TextGen.Muse.argv({"dir": dir, "model": "muse-wonder-1.0", "effort": "xhigh", "prompt": "x"}, [])
	_ok(_after(chosen, "-m") == "muse-wonder-1.0" and _after(chosen, "--reasoning-effort") == "xhigh",
		"a chosen model and level win")
	var kept := TextGen.Muse.argv({"dir": dir, "session": {"id": "ms-1"}, "prompt": "x"}, [])
	_ok(kept.has("--session-id") and _after(kept, "--session-id") == "ms-1" and not kept.has("--no-session-log"),
		"a kept session is named, never logged away")
	var tools := TextGen.Muse.argv({"dir": dir, "prompt": "x", "tools_url": "http://127.0.0.1:9/mcp/abc"}, [])
	_ok(_after(tools, "-c") == "mcpServers.ghost.url=${GHOST_TOOLS_URL}"
		and not " ".join(tools).contains("abc"), "ghost's tools: one server in a per-run override, its token never argv")
	_ok(not TextGen.Muse.argv({"dir": dir, "prompt": "x"}, []).has("-c"), "the control: no tools, no override")
	var pic := _scratch.path_join("card.jpg")
	var img := Image.create(8, 6, false, Image.FORMAT_RGB8)
	img.save_jpg(pic)
	var m := TextGen.Muse.compose({"dir": dir, "prompt": "Write.", "images": [{"path": pic, "label": "The card:"}]})
	var with_pic := TextGen.Muse.argv({"dir": dir, "prompt": "x"}, m["pictures"])
	_ok(with_pic.has("--image=" + dir.path_join("picture_1.jpg")), "a picture goes as an --image file the job prepares")
	return true


func _message() -> bool:
	print("-- the message")
	var dir := _scratch.path_join("msg")
	var pic := _scratch.path_join("look.jpg")
	var img := Image.create(8, 6, false, Image.FORMAT_RGB8)
	img.save_jpg(pic)
	var m := TextGen.Muse.compose({"dir": dir, "prompt": "Write.", "system": "Be brief.",
		"images": [{"path": pic, "label": "The card:", "flip": true}]})
	_ok(String(m["error"]).is_empty() and String(m["prompt"]).begins_with(TextGen.Muse.ONLY_THIS),
		"an agent with tools is told to work from the message alone")
	_ok(String(m["prompt"]).contains("Be brief.") and String(m["prompt"]).ends_with("Write."),
		"the system prompt leads the message, then the prompt")
	_ok(String(m["prompt"]).contains("Attached picture 1 - The card"),
		"each picture named by its prepared file, in order")
	_ok((m["pictures"] as Array).size() == 1 and bool((m["pictures"] as Array)[0]["flip"]),
		"the turn-over kept for the prepared copy")
	var again := TextGen.Muse.compose({"dir": dir, "prompt": "More.", "system": "Be brief.",
		"session": {"id": "ms-1", "resume": true}})
	_ok(String(again["prompt"]) == "More.", "a resumed turn sends only the new message")
	_ok(String(TextGen.Muse.compose({"dir": dir, "prompt": "Write.",
		"images": [{"path": dir.path_join("nope.jpg")}]} )["error"]).contains("nope.jpg"),
		"a picture that cannot be read is refused")
	return true


func _reply() -> bool:
	print("-- the reply")
	var dir := _scratch.path_join("reply")
	var g := TextGen.Muse.new()
	var sid := "7c9e6679-1111-4222-8333-944455556666"
	var run := [
		{"stream": {"kind": "session", "id": sid}, "payload_type": "run.output.delta",
			"payload": {"kind": "run_output_delta", "text": "Fixed"}},
		{"stream": {"kind": "session", "id": sid}, "payload_type": "run.lifecycle.started",
			"payload": {"kind": "run_started"}},
		{"stream": {"kind": "session", "id": sid}, "payload_type": "run.output.delta",
			"payload": {"kind": "run_output_delta", "text": " the fade."}},
		{"stream": {"kind": "exec.usage", "id": "other"}, "payload_type": "run.usage",
			"payload": {"kind": "run_usage",
				"models": [{"input_tokens": 1000, "cached_tokens": 400, "output_tokens": 60}]}},
		{"stream": {"kind": "session", "id": sid}, "payload_type": "run.terminal.completed",
			"payload": {"kind": "run_terminal", "terminal": "completed", "text": "  Fixed the fade.  "}}]
	_put(dir.path_join("reply.jsonl"),
		"\n".join(run.map(func(e: Dictionary) -> String: return JSON.stringify(e))) + "\n")
	var job := {"dir": dir}
	_ok(g.resolve(job) == "Fixed the fade.", "an ended run: the last event's words, stripped")
	_ok(g.session_of(job) == sid, "the session id rides the stream")
	var usage := g.usage_of(job)
	_ok(int(usage.get("fresh", -1)) == 600 and int(usage.get("cached", -1)) == 400
		and int(usage.get("out", -1)) == 60 and float(usage.get("usd", -1.0)) == 0.0,
		"tokens summed off the usage event, dollars never")
	var now := g.activity(job)
	_ok(String(now.get("doing", "")) == "finishing" and int(now.get("chars", 0)) == len("Fixed the fade."),
		"words arriving are writing, the last event finishing")
	var kept := {"dir": dir, "session": {"id": "ms-9"}}
	_put(dir.path_join("reply.jsonl"), "")
	_ok(g.resolve(kept).is_empty() and g.session_of(kept) == "ms-9",
		"the control: no stream, the job's own session")
	_put(dir.path_join("reply.jsonl"), JSON.stringify({"payload_type": "run.terminal.failed",
		"payload": {"kind": "run_terminal", "terminal": "failed", "reason": "Required MCP server `ghost` failed"}}) + "\n")
	_ok(g.resolve(job).is_empty() and g.failure(job).contains("Required MCP server"),
		"a failed run says why, from its reason")
	_put(dir.path_join("stderr.log"), "muse: exploded\nlast complaint\n")
	_put(dir.path_join("reply.jsonl"), "")
	_ok(g.resolve(job).is_empty() and g.failure(job) == "last complaint",
		"with no stream at all, the CLI's last complaint")
	Files.remove(dir.path_join("stderr.log"))
	_ok(g.resolve(job).is_empty() and g.failure(job) == "muse finished without a reply",
		"with neither, it says so")
	return true


func _sessions() -> bool:
	print("-- sessions, models and levels")
	var g := TextGen.Muse.new()
	_ok(g.sessions() and g.takes_tools() and g.searches(), "a writer with tools, the web and kept sessions")
	_ok(TextGen.Muse.model_of({"tier": "best"}) == "muse-spark-1.3"
		and TextGen.Muse.model_of({"tier": "fast"}) == "muse-ember-1.1"
		and TextGen.Muse.model_of({"model": "muse-wonder-1.0"}) == "muse-wonder-1.0",
		"the tier is the model; a chosen one wins")
	_ok(TextGen.Muse.effort_of({"tier": "best"}).is_empty()
		and TextGen.Muse.effort_of({"tier": "fast"}) == "low"
		and TextGen.Muse.effort_of({"effort": "max"}) == "max",
		"best runs at the CLI's own effort, fast at low, a chosen one wins")
	var models := TextGen.Muse.models()
	_ok((models[0] as Dictionary)["key"] == "" and (models as Array).size() == 6, "Default first, then every model")
	var levels := TextGen.Muse.efforts()
	_ok((levels[0] as Dictionary)["key"] == "" and (levels as Array).size() == 8, "Default first, then every level")
	return true
