class_name AgentTally
extends RefCounted

## AgentTally - what an agent has changed so far, counted where it lands: "code +40 −3 lines in 2 files, script +12 lines,
## sounds +2", so a person sees at a glance whether a run changed code, a note's data or an episode, and where. Fed the same
## events as its [AgentLog] ([method read]), as they come.
##
## Each file changed is sorted by the first row of [constant AREAS] whose `under` its path has in it (a folder of the repository,
## or of the app's own data in user://); its lines are counted where the edit says them (an Edit's old and new words, a whole
## file written), else the file alone. A command can change files it never names: those are counted as commands, never as
## changes ([constant RAN]). A tool of ghost's own ([AgentTools]) is counted by its name.
##
##   var t := AgentTally.new()
##   t.read("claude_code", evt)      # each event of the run
##   t.said()                        # "code +40 −3 lines in 2 files · script +12 lines"
##
## Test: tests/agent/agent_tally_unit.gd.

## Where a change lands, the first that matches: `under` (a piece of the path), what it is called, and whether its lines count.
const AREAS := {
	"script": {"under": ["/script.md"], "label": "script", "lines": true,
		"blurb": "An episode's script: its words, voiced again on Generate."},
	"direction": {"under": ["/direction.md"], "label": "direction", "lines": true,
		"blurb": "An episode's direction: its brief and name."},
	"episode": {"under": ["/own.json"], "label": "episode settings", "lines": false,
		"blurb": "What an episode keeps of its own: its sounds, props, Environment and their padlocks."},
	"layout": {"under": ["/distributions.json"], "label": "city layout", "lines": false,
		"blurb": "Where a city's things stand and go."},
	"note": {"under": ["/notes/"], "label": "note", "lines": true, "blurb": "A note's settings and words."},
	"props": {"under": ["/library/things/", "/library/props/"], "label": "props", "lines": false,
		"blurb": "The Dex's props."},
	"voices": {"under": ["/library/voices/"], "label": "voices", "lines": false, "blurb": "The Dex's voices."},
	"actors": {"under": ["/library/actors/"], "label": "actors", "lines": false, "blurb": "Sampled actors and their lines."},
	"sounds": {"under": ["/library/sounds/", "/library/sound"], "label": "sounds", "lines": false,
		"blurb": "The Dex's sounds."},
	"library": {"under": ["/library/"], "label": "library", "lines": false, "blurb": "Anything else on a Dex shelf."},
	"rules": {"under": ["/rules/"], "label": "agent rules", "lines": true, "blurb": "What agents are told."},
	"tests": {"under": ["/tests/"], "label": "tests", "lines": true, "blurb": "The app's tests."},
	"code": {"under": ["/src/", "/shaders/", "/hosts/", "/scripts/", ".gd", ".py", ".gdshader"], "label": "code",
		"lines": true, "blurb": "The app's own code."},
	"data": {"under": ["/data/"], "label": "app data", "lines": true, "blurb": "The rows the app is built from."},
	"other": {"under": [""], "label": "other files", "lines": false, "blurb": "Anything else."},
}
## What a command is counted as: it may change files it never names.
const RAN := "commands"

## Each area's count: `{files: {path: true}, added, taken}`, said in the order of [constant AREAS].
var areas := {}
## Ghost's own tools called, by what they are called, and commands run.
var tools := {}
var commands := 0


## Event [param evt] of backend [param key]'s stream ([AssistantBackends]).
func read(key: String, evt: Dictionary) -> void:
	if key == "codex_cli":
		var item: Dictionary = evt["item"] if evt.get("item") is Dictionary else {}
		if String(evt.get("type", "")) == "item.completed":
			match String(item.get("type", "")):
				"command_execution":
					commands += 1
				"file_change":
					for c: Variant in item.get("changes", []):
						if c is Dictionary:
							changed(String((c as Dictionary).get("path", "")), 0, 0)
		return
	if String(evt.get("type", "")) != "assistant" or not evt.get("message") is Dictionary:
		return
	for b: Variant in (evt["message"] as Dictionary).get("content", []):
		if b is Dictionary and String((b as Dictionary).get("type", "")) == "tool_use":
			var input: Dictionary = (b as Dictionary)["input"] if (b as Dictionary).get("input") is Dictionary else {}
			used(String((b as Dictionary).get("name", "")), input)


## Tool [param tool] called with [param input].
func used(tool: String, input: Dictionary) -> void:
	var path := String(input.get("file_path", input.get("notebook_path", "")))
	match tool:
		"Edit":
			changed(path, _lines(String(input.get("new_string", ""))), _lines(String(input.get("old_string", ""))))
		"MultiEdit":
			var added := 0
			var taken := 0
			for e: Variant in input.get("edits", []):
				if e is Dictionary:
					added += _lines(String((e as Dictionary).get("new_string", "")))
					taken += _lines(String((e as Dictionary).get("old_string", "")))
			changed(path, added, taken)
		"Write":
			changed(path, _lines(String(input.get("content", ""))), 0)
		"NotebookEdit":
			changed(path, 0, 0)
		"Bash":
			commands += 1
		_:
			if tool.begins_with("mcp__ghost__") or tool.begins_with("mcp__ghost_"):
				var called := tool.get_slice("__", 2).replace("_", " ")
				tools[called] = int(tools.get(called, 0)) + 1


## File [param path] changed by [param added] lines and [param taken] lines.
func changed(path: String, added: int, taken: int) -> void:
	if path.is_empty():
		return
	var area := area_of(path)
	var a: Dictionary = areas.get_or_add(area, {"files": {}, "added": 0, "taken": 0})
	(a["files"] as Dictionary)[path] = true
	a["added"] = int(a["added"]) + added
	a["taken"] = int(a["taken"]) + taken


## Which of [constant AREAS] [param path] is in.
static func area_of(path: String) -> String:
	var p := path.replace("\\", "/")
	for key: String in AREAS:
		for under: String in AREAS[key]["under"]:
			if p.contains(under):
				return key
	return "other"


## What has changed, in a line: each area, then ghost's tools and the commands run. "" before anything has.
func said() -> String:
	var out := PackedStringArray()
	for key: String in AREAS:
		if not areas.has(key):
			continue
		var a: Dictionary = areas[key]
		var label := String(AREAS[key]["label"])
		var files := (a["files"] as Dictionary).size()
		var added := int(a["added"])
		var taken := int(a["taken"])
		if bool(AREAS[key]["lines"]) and added + taken > 0:
			var lines := ("+%d" % added if added > 0 else "") + (" −%d" % taken if taken > 0 else "")
			out.append("%s %s lines%s" % [label, lines.strip_edges(), " in %d files" % files if files > 1 else ""])
		else:
			out.append("%s +%d" % [label, files])
	for called: String in tools:
		out.append("%s ×%d" % [called, int(tools[called])])
	if commands > 0:
		out.append("%d %s" % [commands, RAN if commands > 1 else "command"])
	return " · ".join(out)


## As plain data, kept beside the run ([method of]).
func told() -> Dictionary:
	return {"areas": areas.duplicate(true), "tools": tools.duplicate(), "commands": commands}


static func of(data: Variant) -> AgentTally:
	var out := AgentTally.new()
	if data is Dictionary:
		out.areas = ((data as Dictionary).get("areas", {}) as Dictionary).duplicate(true) \
			if (data as Dictionary).get("areas") is Dictionary else {}
		out.tools = ((data as Dictionary).get("tools", {}) as Dictionary).duplicate() \
			if (data as Dictionary).get("tools") is Dictionary else {}
		out.commands = int((data as Dictionary).get("commands", 0))
	return out


static func _lines(text: String) -> int:
	return 0 if text.is_empty() else text.count("\n") + (0 if text.ends_with("\n") else 1)
