extends "res://tests/unit_ok_case.gd"

## What an agent changed, counted where it lands ([AgentTally]): an edit to a script counts its lines there, code its own, a
## file of a Dex shelf its shelf, ghost's tools by name and commands as commands, all from the events of a run; kept and read
## again whole. Control: a file nobody changed counts nowhere.


func _init() -> void:
	var t := AgentTally.new()
	_ok(t.said().is_empty(), "CONTROL: nothing changed says nothing")
	var home := "/home/x/.local/share/godot/app_userdata/ghost/"
	t.read("claude_cli", _uses([
		["Edit", {"file_path": home + "table/show/764609/script.md", "old_string": "a\nb", "new_string": "a\nb\nc\nd"}],
		["Edit", {"file_path": "/repo/src/world/traffic.gd", "old_string": "x", "new_string": "y\nz"}],
		["Write", {"file_path": "/repo/src/agent/new_thing.gd", "content": "one\ntwo\nthree\n"}],
		["Write", {"file_path": home + "library/sounds/rain/sound.json", "content": "{}"}],
		["Write", {"file_path": home + "library/sounds/hail/sound.json", "content": "{}"}],
		["Read", {"file_path": "/repo/src/world/flights.gd"}],
		["Bash", {"command": "ls"}],
		["mcp__ghost__make_voice", {"name": "Halloran"}]]))
	var said := t.said()
	_ok(said.contains("script +4 −2 lines"), "an episode's script counts the lines its edit says (%s)" % said)
	_ok(said.contains("code +5 −1 lines in 2 files"), "code counts its lines and files together (%s)" % said)
	_ok(said.contains("sounds +2"), "a Dex shelf counts the files changed on it (%s)" % said)
	_ok(said.contains("make voice ×1") and said.contains("1 command"), "ghost's tools by name, commands as commands (%s)" % said)
	_ok(not said.contains("flights"), "CONTROL: a file only read counts nowhere")
	var again := AgentTally.of(JSON.parse_string(JSON.stringify(t.told())))
	_ok(again.said() == said, "kept and read again, it says the same (%s)" % again.said())
	print("agent_tally_unit: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	quit(0 if _fails == 0 else 1)


# An assistant event calling each of `calls`, `[tool, input]`.
func _uses(calls: Array) -> Dictionary:
	var content: Array = []
	for c: Array in calls:
		content.append({"type": "tool_use", "name": c[0], "input": c[1]})
	return {"type": "assistant", "message": {"content": content}}
