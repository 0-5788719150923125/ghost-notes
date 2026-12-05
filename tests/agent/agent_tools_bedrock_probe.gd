extends SceneTree

## Not a test: it spends a little of the author's AWS account (two short Converse calls of one of Amazon's own models, which
## subscribe the account to nothing). It checks that the Bedrock writer ([TextGen]'s `bedrock`), run exactly as a job runs it,
## calls ghost's own tools ([AgentTools], through its in-process door) and sees the pictures they return: the toolset's one tool
## hands back a swatch of a single color, and the model is asked to name it. The system prompt is long enough to be cached, so
## the log's second call says how much it read from the cache.
##
##   godot --headless --path . --script res://tests/agent/agent_tools_bedrock_probe.gd [-- --model amazon.nova-lite-v1:0]
##
## Run it again after a change to the Converse loop or the AWS CLI: the unit (bedrock_unit) holds the request and the turns to
## their shape, and this is the only check that Bedrock takes them.

const DIR := "user://agent_tools_bedrock_probe"
const COLOR := Color(0.1, 0.75, 0.15)


class Swatch:
	extends RefCounted

	func instructions() -> String:
		return "One tool: swatch."

	func list_tools() -> Array:
		return [{"name": "swatch", "description": "Shows a swatch: a picture of one solid color.",
			"inputSchema": {"type": "object", "properties": {}}}]

	func call_tool(name: String, _args: Dictionary) -> Dictionary:
		if name != "swatch":
			return {"text": "no such tool", "error": true}
		var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
		img.fill(COLOR)
		return {"text": "Here is the swatch.", "images": [img]}


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--model")
	var model := args[i + 1] if i >= 0 and i + 1 < args.size() else "amazon.nova-2-lite-v1:0"
	if not model.begins_with("amazon."):
		print("agent_tools_bedrock_probe: only Amazon's own models here - another provider's may subscribe the account to it")
		quit(1)
		return
	AgentJobs.allow_for_tool()
	var dir := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(dir)
	if FileAccess.file_exists(dir.path_join("tools.jsonl")):
		Files.remove(dir.path_join("tools.jsonl"))
	var url := AgentTools.open(dir, Swatch.new())
	var rules := PackedStringArray()
	for n in 160:
		rules.append("%d. Keep every answer short, plain and in lowercase." % (n + 1))
	var id := AgentJobs.submit({"kind": "text", "backend": "bedrock", "model": model, "dir": dir,
		"system": "You are checking a tool. Use it as asked and answer briefly.\n" + "\n".join(rules),
		"prompt": "Call the `swatch` tool once. It returns a picture of one solid color. Reply with only the name of that color, in one lowercase word.",
		"tools_url": url, "timeout": 300, "label": "bedrock tools probe"})
	print("agent_tools_bedrock_probe: %s" % model)
	var t0 := Time.get_ticks_msec()
	while AgentJobs.state(id) in ["queued", "running"] and Time.get_ticks_msec() - t0 < 320000:
		AgentJobs.pump()
		await process_frame
	var res := AgentJobs.result(id)
	var said := String(res.get("text", "")).strip_edges().to_lower()
	print("  reply: '%s'%s" % [said, ("  (error: %s)" % res.get("error", "")) if not bool(res.get("ok", false)) else ""])
	print("  tool calls: %d" % AgentTools.calls(url))
	for line in FileAccess.get_file_as_string(dir.path_join("tools.jsonl")).strip_edges().split("\n"):
		if not String(line).is_empty():
			print("    " + String(line).substr(0, 200))
	var ok := AgentTools.calls(url) >= 1 and said.contains("green")
	print("agent_tools_bedrock_probe: %s" % ("OK - the tool was called and its picture seen" if ok else "FAILED"))
	quit(0 if ok else 1)
