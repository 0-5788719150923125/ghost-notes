extends SceneTree

## The agent tool server's test: [AgentTools] spoken to over a real socket, as an agent CLI speaks to it,
## with no agent and no model.
##
##   godot --headless --path . --script res://tests/agent/agent_tools_check.gd
##
## - A job's URL is its own: an unknown token is not found, a closed one stops answering.
## - The handshake: initialize echoes the client's protocol version and names the toolset's instructions;
##   a notification is accepted with nothing to say; an id comes back as sent.
## - A call reaches the toolset and comes back as content: words, then pictures as JPEGs that decode to the
##   picture made. A tool that takes frames is waited for. Every call is logged in the job's folder and
##   every picture kept there.
## - The wire: a request split across writes is answered only once whole (the first half alone is
##   incomplete); a chunked body reads as the same request; a batch gets a batch; GET is not served; a
##   browser's Origin is refused and a local one is not; junk is a parse error.
## - A REPORT: every job is offered `report` after its own tools and told of it after its instructions; a report is kept as a
##   feedback record from the agent ([FeedbackFile]) with the last picture it was shown, its number answered, told on the feed and
##   counted for its job once (CONTROL: a read-only process keeps none in the author's feedback; an empty report keeps nothing).
## - WHAT A JOB WOULD HAVE HAD DIFFERENT: asked of one with an end (CONTROL: not of a conversation), a line in one list.
## - A runaway loop ends: past the most calls a job may make, a call is refused.
## - A call's arguments are held to the types its tool declares: a list where text is declared is refused in words and never
##   reaches the toolset, however deep in a list of objects; a number where text is declared is its text, and text that is a
##   number where a number is (the control: arguments of the declared types come through as they are).
## - A read-only process serves nothing.

const DIR := "user://agent_tools_check"

var _fails := 0


class Toolset:
	extends RefCounted
	const RESUME_FIELDS := ["seen"]

	var tree: SceneTree
	var seen: Array = []

	func instructions() -> String:
		return "Tools for the gate."

	func list_tools() -> Array:
		return [{"name": "echo", "description": "Say it back.", "inputSchema": {"type": "object",
				"properties": {"say": {"type": "string"}}}},
			{"name": "picture", "description": "A picture.", "inputSchema": {"type": "object", "properties": {}}},
			{"name": "slow", "description": "Takes a few frames.", "inputSchema": {"type": "object", "properties": {}}}]

	func call_tool(name: String, args: Dictionary) -> Dictionary:
		seen.append(name)
		match name:
			"echo":
				return {"text": "you said: %s" % String(args.get("say", ""))}
			"picture":
				var img := Image.create(64, 36, false, Image.FORMAT_RGB8)
				img.fill(Color(0.1, 0.8, 0.2))
				return {"text": "a green picture", "images": [img]}
			"slow":
				for i in 3:
					await tree.process_frame
				return {"text": "done after three frames"}
			#An error in words, and none in words: what a toolset may say
			"fails":
				return {"text": "", "error": "the disk is full"}
			"fine":
				return {"text": "kept", "error": ""}
		return {"text": "no tool called %s" % name, "error": true}


func _init() -> void:
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _run() -> void:
	_typed()
	var dir := ProjectSettings.globalize_path(DIR)
	Files.remove_tree(dir)
	AgentJobs.allow_for_tool(false)
	var ts := Toolset.new()
	ts.tree = self
	_ok(AgentTools.open(dir, ts).is_empty(), "a read-only process opened a tool server")
	AgentJobs.allow_for_tool()
	var url := AgentTools.open(dir, ts)
	var m := RegEx.create_from_string("^http://127\\.0\\.0\\.1:(\\d+)/mcp/([0-9a-f]{32})$").search(url)
	_ok(m != null and int(m.get_string(1)) == AgentTools.port() and AgentTools.port() > 0,
		"the job's URL is not a local one with its own token: %s" % url)
	var path := "/mcp/" + url.get_file()

	# The handshake
	var r := await _post(path, {"jsonrpc": "2.0", "id": 1, "method": "initialize", "params": {
		"protocolVersion": "2025-06-18", "capabilities": {}, "clientInfo": {"name": "gate", "version": "1"}}})
	var res: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	_ok(int(r["status"]) == 200 and String((r["headers"] as Dictionary).get("content-type", "")) == "application/json",
		"initialize was answered %d (%s)" % [r["status"], (r["headers"] as Dictionary).get("content-type", "")])
	_ok(String(res.get("protocolVersion", "")) == "2025-06-18", "initialize did not echo the client's version: %s" % str(res))
	_ok((res.get("capabilities", {}) as Dictionary).has("tools")
		and String((res.get("serverInfo", {}) as Dictionary).get("name", "")) == "ghost",
		"initialize did not offer tools as ghost: %s" % str(res))
	_ok(String(res.get("instructions", "")).begins_with("Tools for the gate.\n\n")
		and String(res.get("instructions", "")).ends_with(AgentToolset.shared("report.told") + "\n\n"
			+ AgentToolset.shared("suggest.told")),
		"the toolset's instructions, then the report's and what is asked as it ends, were not passed on: %s"
			% res.get("instructions", ""))
	_ok(String(r["text"]).contains("\"id\":1,") or String(r["text"]).contains("\"id\":1}"),
		"the id did not come back as the integer sent: %s" % r["text"])
	#The token as a bearer, to the bare endpoint - the way Codex sends it, from an environment variable
	var bare := "/mcp/"
	var hello := JSON.stringify({"jsonrpc": "2.0", "id": 9, "method": "ping"})
	_ok(AgentTools.endpoint(url) == "http://127.0.0.1:%d/mcp/" % AgentTools.port() and AgentTools.token_of(url) == url.get_file(),
		"the endpoint and token a bearer client is given are not the URL's halves: %s %s"
			% [AgentTools.endpoint(url), AgentTools.token_of(url)])
	r = await _send(_raw("POST", bare, hello, {"Authorization": "Bearer " + url.get_file()}))
	_ok(int(r["status"]) == 200 and r["json"] is Dictionary and (r["json"] as Dictionary).has("result"),
		"the job's token as a bearer was not answered: %d %s" % [r["status"], r["text"]])
	r = await _send(_raw("POST", bare, hello, {"Authorization": "Bearer " + "0".repeat(32)}))
	_ok(int(r["status"]) == 404, "a bearer token no job holds was answered: %d" % r["status"])
	r = await _send(_raw("POST", bare, hello))
	_ok(int(r["status"]) == 404, "the control: the bare endpoint with no token was answered: %d" % r["status"])
	r = await _post(path, {"jsonrpc": "2.0", "method": "notifications/initialized"})
	_ok(int(r["status"]) == 202 and String(r["text"]).is_empty(), "a notification was answered %d '%s'"
		% [r["status"], r["text"]])
	r = await _post(path, {"jsonrpc": "2.0", "id": "a", "method": "tools/list"})
	var names: Array = []
	for t: Variant in ((r["json"] as Dictionary).get("result", {}) as Dictionary).get("tools", []):
		names.append(String((t as Dictionary)["name"]))
	_ok(names == ["echo", "picture", "slow", "report", "screen", "suggest"] and String((r["json"] as Dictionary)["id"]) == "a",
		"tools/list gave %s" % str(names))

	# A call, its content, its log
	r = await _post(path,
		{"jsonrpc": "2.0", "id": 3, "method": "tools/call", "params": {"name": "echo", "arguments": {"say": "hi"}}})
	var content: Array = ((r["json"] as Dictionary).get("result", {}) as Dictionary).get("content", [])
	_ok(content.size() == 1 and String(content[0]["text"]) == "you said: hi"
		and not bool(((r["json"] as Dictionary)["result"] as Dictionary).get("isError", true)), "echo came back as %s"
			% str(r["json"]))
	r = await _post(path, {"jsonrpc": "2.0", "id": 4, "method": "tools/call", "params": {"name": "picture", "arguments": {}}})
	content = ((r["json"] as Dictionary).get("result", {}) as Dictionary).get("content", [])
	var pic := Image.new()
	var decoded := content.size() == 2 and String((content[1] as Dictionary).get("type", "")) == "image" \
		and String((content[1] as Dictionary).get("mimeType", "")) == "image/jpeg" \
		and pic.load_jpg_from_buffer(Marshalls.base64_to_raw(String(content[1]["data"]))) == OK
	_ok(decoded and pic.get_size() == Vector2i(64, 36) and pic.get_pixel(32, 18).g > 0.6 and pic.get_pixel(32, 18).r < 0.3,
		"the picture did not come back as the JPEG made: %s" % str(content.slice(0, 1)))
	_ok(FileAccess.file_exists(dir.path_join("look_01.jpg")), "the picture was not kept in the job's folder")
	r = await _post(path, {"jsonrpc": "2.0", "id": 5, "method": "tools/call", "params": {"name": "slow", "arguments": {}}})
	content = ((r["json"] as Dictionary).get("result", {}) as Dictionary).get("content", [])
	_ok(content.size() == 1 and String(content[0]["text"]) == "done after three frames",
		"a tool taking frames was not waited for: %s" % str(r))
	var log := FileAccess.get_file_as_string(dir.path_join("tools.jsonl")).strip_edges().split("\n")
	var tools: Array = []
	for line in log:
		var j := JSON.new()
		if j.parse(String(line)) == OK and j.data is Dictionary:
			tools.append(String((j.data as Dictionary)["tool"]))
	_ok(tools == ["echo", "picture", "slow"], "the calls were not logged in order: %s" % str(tools))
	_ok(log.size() >= 2 and String(log[1]).contains("look_01.jpg"), "the log does not name the picture kept")
	_ok(AgentTools.calls(url) == 3, "the job's calls were counted as %d" % AgentTools.calls(url))
	var checkpoint := AgentResume.read_checkpoint(dir)
	var restored := Toolset.new()
	_ok(AgentResume.restore(restored, checkpoint) and restored.seen == ts.seen
		and int(checkpoint.get("calls", -1)) == 3 and int(checkpoint.get("images", -1)) == 1,
		"completed socket calls did not commit their state and budgets before answering")
	var resumed_url := AgentTools.open(dir, restored, checkpoint)
	_ok(AgentTools.calls(resumed_url) == 3, "opening restored tools reset the call budget")
	AgentTools.close(resumed_url)

	# The wire
	var body := JSON.stringify({"jsonrpc": "2.0", "id": 6, "method": "tools/call",
		"params": {"name": "echo", "arguments": {"say": "in two"}}})
	var raw := _raw("POST", path, body)
	var half := raw.slice(0, raw.size() / 2 + 7)
	_ok(HttpWire.parse_request(half).is_empty(), "control: half a request read as a whole one")
	r = await _send(raw, 2)
	_ok(not bool(r["early"]), "a request split in two was answered before its second half came")
	_ok(int(r["status"]) == 200 and String(r["text"]).contains("you said: in two"), "a request sent in two parts was answered %s"
		% str(r["text"]))
	r = await _send(_chunked(path, body))
	_ok(int(r["status"]) == 200 and String(r["text"]).contains("you said: in two"), "a chunked request was answered %d %s"
		% [r["status"], r["text"]])
	r = await _send(_raw("POST", path, JSON.stringify([{"jsonrpc": "2.0", "id": 7, "method": "ping"},
		{"jsonrpc": "2.0", "method": "notifications/cancelled"}, {"jsonrpc": "2.0", "id": 8, "method": "ping"}])))
	_ok(r["json"] is Array and (r["json"] as Array).size() == 2 and int(r["json"][1]["id"]) == 8,
		"a batch was answered %s" % str(r["text"]))
	r = await _post(path, {"jsonrpc": "2.0", "id": 9, "method": "resources/list"})
	_ok(int(((r["json"] as Dictionary).get("error", {}) as Dictionary).get("code", 0)) == -32601,
		"an unknown method was answered %s"
		% str(r["text"]))
	r = await _send(_raw("POST", path, "{not json"))
	_ok(int(r["status"]) == 400 and int(((r["json"] as Dictionary).get("error", {}) as Dictionary).get("code", 0)) == -32700,
		"junk was answered %d %s" % [r["status"], r["text"]])
	r = await _send(_raw("GET", path, ""))
	_ok(int(r["status"]) == 405, "GET was answered %d" % r["status"])
	r = await _send(_raw("POST", path, body, {"Origin": "http://evil.example"}))
	_ok(int(r["status"]) == 403, "a browser page's request was answered %d" % r["status"])
	r = await _send(_raw("POST", path, body, {"Origin": "http://localhost:6274"}))
	_ok(int(r["status"]) == 200, "a local origin was refused (%d)" % r["status"])
	r = await _send(_raw("POST", "/mcp/" + "0".repeat(32), body))
	_ok(int(r["status"]) == 404, "an unknown token was answered %d" % r["status"])

	#An error said in words reaches the agent as one; "" is no error
	r = await _post(path, {"jsonrpc": "2.0", "id": 8, "method": "tools/call", "params": {"name": "fails", "arguments": {}}})
	var failed: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	_ok(bool(failed.get("isError", false)) and String((failed.get("content", [{}])[0] as Dictionary).get("text", ""))
		== "the disk is full",
		"an error in words was answered %s" % str(r))
	r = await _post(path, {"jsonrpc": "2.0", "id": 9, "method": "tools/call", "params": {"name": "fine", "arguments": {}}})
	var fine: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	_ok(not bool(fine.get("isError", true)) and String((fine.get("content", [{}])[0] as Dictionary).get("text", "")) == "kept",
		"the control: an empty error is no error, answered %s" % str(r))

	# A REPORT: what the agent could not do kept as feedback, with the last picture it was shown, and counted for its job
	FeedbackFile.root = ""
	r = await _post(path, {"jsonrpc": "2.0", "id": 12, "method": "tools/call", "params": {"name": "report",
		"arguments": {"what": "no tool bends a sleeve"}}})
	var refused: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	_ok(bool(refused.get("isError", false)) and AgentTools.take_reports(dir).is_empty(),
		"CONTROL: a read-only process keeps no report in the author's feedback: %s" % str(refused))
	var fb := DIR.path_join("feedback")
	FeedbackFile.root = fb
	var told := []
	var on_written := func(i: int, _q: String, _s: String) -> void: told.append(i)
	FeedbackFile.feed().written.connect(on_written)
	r = await _post(path, {"jsonrpc": "2.0", "id": 13, "method": "tools/call", "params": {"name": "report",
		"arguments": {"what": "  ", "pictures": 1}}})
	var empty: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	_ok(bool(empty.get("isError", false)) and not FileAccess.file_exists(fb.path_join("0001.json")),
		"CONTROL: a report that says nothing is refused and keeps nothing")
	r = await _post(path, {"jsonrpc": "2.0", "id": 14, "method": "tools/call", "params": {"name": "report",
		"arguments": {"what": "no tool bends a sleeve", "pictures": 2}}})
	var made: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	var record: Variant = JSON.parse_string(FileAccess.get_file_as_string(fb.path_join("0001.json")))
	var shot := Image.load_from_file(ProjectSettings.globalize_path(fb.path_join("0001.png")))
	_ok(not bool(made.get("isError", true))
		and String((made.get("content", [{}])[0] as Dictionary).get("text", "")).contains("#0001"),
		"the report was not answered with its number: %s" % str(made))
	_ok(record is Dictionary and String(record["query"]) == "no tool bends a sleeve" and String(record["from"]) == "agent"
		and String((record["agent"] as Dictionary)["job"]) == dir and String((record as Dictionary).get("screenshot", ""))
			== "0001.png",
		"the report was not kept as a feedback record from the agent: %s" % str(record))
	_ok(shot != null and shot.get_size() == Vector2i(64, 36) and shot.get_pixel(32, 18).g > 0.6,
		"the report did not keep the last picture the agent was shown")
	_ok(told == [1], "the report was not told on the feedback feed: %s" % str(told))
	_ok(AgentTools.take_reports(dir) == [1] and AgentTools.take_reports(dir).is_empty(),
		"the job's reports were not counted once")
	_ok(AgentJobs.reports_said([1, 2]) == "2 feedback reports (#0001, #0002)", "reports are said as %s"
		% AgentJobs.reports_said([1, 2]))
	# WHAT IT WOULD HAVE HAD DIFFERENT: a line in one list, and no record
	for what: String in ["place takes one thing at a time", "  "]:
		r = await _post(path, {"jsonrpc": "2.0", "id": 15, "method": "tools/call", "params": {"name": "suggest",
			"arguments": {"what": what}}})
	var none: Dictionary = (r["json"] as Dictionary).get("result", {}) if r["json"] is Dictionary else {}
	var list := FileAccess.get_file_as_string(fb.path_join(FeedbackFile.SUGGESTIONS))
	_ok(bool(none.get("isError", false)) and list.count("place takes one thing at a time") == 1 and list.count(" calls, `") == 1
		and not FileAccess.file_exists(fb.path_join("0002.json")), "a suggestion was not kept once, or an empty one was: %s"
			% list)
	_ok(not AgentTools._told_with(AgentToolset.new(), false).contains(AgentToolset.shared("suggest.told")),
		"CONTROL: a conversation is asked after every reply")
	FeedbackFile.feed().written.disconnect(on_written)
	FeedbackFile.root = ""

	# A runaway loop ends
	AgentTools._the._jobs[url.get_file()]["calls"] = AgentTools.MAX_CALLS
	var echoes := ts.seen.count("echo")
	r = await _post(path,
		{"jsonrpc": "2.0", "id": 10, "method": "tools/call", "params": {"name": "echo", "arguments": {"say": "more"}}})
	var over: Dictionary = (r["json"] as Dictionary).get("result", {})
	_ok(bool(over.get("isError", false))
		and String((over.get("content", [{}])[0] as Dictionary).get("text", "")).begins_with("No calls left"),
		"a call past the most a job may make was answered %s" % str(over))
	_ok(ts.seen.count("echo") == echoes, "a call past the most a job may make reached its tool")

	# A closed JOB stops answering
	AgentTools.close(url)
	r = await _post(path, {"jsonrpc": "2.0", "id": 11, "method": "ping"})
	_ok(int(r["status"]) == 404, "a closed job was answered %d" % r["status"])
	# A stopped call that returns later cannot overwrite the resumed job's journal or checkpoint.
	var late_dir := dir.path_join("late")
	var late := Toolset.new()
	late.tree = self
	var late_url := AgentTools.open(late_dir, late)
	var late_job: Dictionary = AgentTools._the._jobs[late_url.get_file()]
	var pending := {}
	_late_call(late_job, pending)
	_ok(AgentTools.working(late_dir), "a call taking frames was not marked in flight")
	AgentTools.close(late_url)
	for i in 5:
		await process_frame
	_ok(pending.has("reply") and (pending["reply"] as Dictionary).has("error") and not AgentTools.working(late_dir)
		and not FileAccess.file_exists(late_dir.path_join("tools.jsonl")) and AgentResume.read_checkpoint(late_dir).is_empty(),
		"a call returning after Stop wrote progress over a continuation")

	print("agent_tools_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(1 if _fails > 0 else 0)


## A call's arguments held to their tool's declared types ([method AgentTools.typed]).
func _typed() -> void:
	var schema := {"type": "object",
		"properties": {"say": {"type": "string"}, "n": {"type": "number"}, "loose": {"description": "anything"},
		"cast": {"type": "array",
			"items": {"type": "object", "properties": {"who": {"type": "string"}, "tall": {"type": "number"}}}}}}
	var good := {"say": "hi", "n": 3, "loose": [1, 2], "cast": [{"who": "Bea", "tall": 170}]}
	var g := AgentTools.typed(good, schema)
	_ok(String(g["error"]).is_empty() and g["args"] == good,
		"control: arguments of the declared types come through as they are: %s" % str(g))
	var bad := AgentTools.typed({"say": ["a", "b"]}, schema)
	_ok(String(bad["error"]).contains("`say` is text"), "a list where text is declared is refused in words: %s" % bad["error"])
	var deep := AgentTools.typed({"cast": [{"who": "Bea"}, {"who": {"name": "Milo"}}]}, schema)
	_ok(String(deep["error"]).contains("`cast[1].who`"), "however deep in a list of objects: %s" % deep["error"])
	var made := AgentTools.typed({"say": 15, "n": "2.5"}, schema)
	_ok(String(made["error"]).is_empty() and (made["args"] as Dictionary)["say"] == "15"
		and is_equal_approx(float((made["args"] as Dictionary)["n"]), 2.5),
		"a number where text is declared is its text, and a number written as text a number: %s" % str(made))


func _late_call(job: Dictionary, pending: Dictionary) -> void:
	pending["reply"] = await AgentTools._the._rpc(job, {"id": 99, "method": "tools/call", "params": {"name": "slow"}})


func _raw(method: String, path: String, body: String, extra := {}) -> PackedByteArray:
	var lines := PackedStringArray(["%s %s HTTP/1.1" % [method, path], "Host: 127.0.0.1:%d" % AgentTools.port(),
		"Accept: application/json, text/event-stream", "Content-Type: application/json"])
	for k: Variant in extra:
		lines.append("%s: %s" % [k, extra[k]])
	var b := body.to_utf8_buffer()
	lines.append("Content-Length: %d" % b.size())
	var out := ("\r\n".join(lines) + "\r\n\r\n").to_utf8_buffer()
	out.append_array(b)
	return out


func _chunked(path: String, body: String) -> PackedByteArray:
	var lines := PackedStringArray(["POST %s HTTP/1.1" % path, "Host: 127.0.0.1", "Content-Type: application/json",
		"Transfer-Encoding: chunked"])
	var out := ("\r\n".join(lines) + "\r\n\r\n").to_utf8_buffer()
	var b := body.to_utf8_buffer()
	var at := 0
	while at < b.size():
		var piece := b.slice(at, mini(at + 17, b.size()))
		out.append_array(("%x\r\n" % piece.size()).to_utf8_buffer())
		out.append_array(piece)
		out.append_array("\r\n".to_utf8_buffer())
		at += piece.size()
	out.append_array("0\r\n\r\n".to_utf8_buffer())
	return out


func _post(path: String, msg: Variant) -> Dictionary:
	return await _send(_raw("POST", path, JSON.stringify(msg)))


## Send [param raw] in [param parts] writes, the server polled between them, and read the reply to
## the end. `early` is whether any reply came before the last part was sent.
func _send(raw: PackedByteArray, parts := 1) -> Dictionary:
	var c := StreamPeerTCP.new()
	c.connect_to_host("127.0.0.1", AgentTools.port())
	var t0 := Time.get_ticks_msec()
	while c.get_status() == StreamPeerTCP.STATUS_CONNECTING and Time.get_ticks_msec() - t0 < 3000:
		c.poll()
		AgentTools.poll()
		await process_frame
	var got := PackedByteArray()
	var early := false
	var step := ceili(raw.size() / float(parts))
	for i in parts:
		c.put_data(raw.slice(i * step, mini((i + 1) * step, raw.size())))
		for k in 4:
			AgentTools.poll()
			await process_frame
			c.poll()
			if i < parts - 1 and c.get_available_bytes() > 0:
				early = true
	# (over at the server's last word: the limit is for a reply that never comes, not for a busy machine)
	while Time.get_ticks_msec() - t0 < 60000:
		AgentTools.poll()
		c.poll()
		if c.get_status() != StreamPeerTCP.STATUS_CONNECTED:
			break
		var n := c.get_available_bytes()
		if n > 0:
			got.append_array(c.get_partial_data(n)[1] as PackedByteArray)
		await process_frame
	var text := got.get_string_from_utf8()
	var split := text.find("\r\n\r\n")
	var head := text.substr(0, split).split("\r\n") if split >= 0 else PackedStringArray([text])
	var headers := {}
	for i in range(1, head.size()):
		var colon := String(head[i]).find(":")
		if colon > 0:
			headers[String(head[i]).substr(0, colon).to_lower()] = String(head[i]).substr(colon + 1).strip_edges()
	var body := text.substr(split + 4) if split >= 0 else ""
	var j := JSON.new()
	var parsed: Variant = j.data if not body.is_empty() and j.parse(body) == OK else null
	return {"status": int(String(head[0]).get_slice(" ", 1)), "headers": headers, "text": body, "json": parsed, "early": early}
