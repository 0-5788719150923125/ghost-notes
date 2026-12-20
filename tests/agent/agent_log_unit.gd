extends "res://tests/unit_ok_case.gd"

## agent_log_unit - what an agent said and did, as a person reads it ([AgentLog], [AgentLogView]). No agent runs: its events are
## written here as its CLI writes them.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=agent_log_unit`)
##
## - Each message is kept whole, timed from its run's start, with what was done after it counted in words.
## - What it is doing is the call under way, "Thinking" once all are answered (control: one of two answered is not).
## - A command is told by its description, else by what it does, and never shown itself.
## - A handed-off agent's words are left out and its acts counted.
## - Kept as data and read again, it is the same.
## - The view adds a row a message, the newest first, and leaves out the one that is shown elsewhere.


func _init() -> void:
	_read()
	_commands()
	_view()
	print("agent_log_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _event(at: String, blocks: Array, more := {}) -> Dictionary:
	var e := {"type": "assistant", "timestamp": "2026-01-02T03:%s.500Z" % at, "message": {"content": blocks}}
	e.merge(more)
	return e


static func _use(tool: String, input: Dictionary) -> Dictionary:
	return {"type": "tool_use", "name": tool, "input": input}


static func _text(words: String) -> Dictionary:
	return {"type": "text", "text": words}


func _read() -> void:
	var long := "The rocks stand in lines because their layout is a grid. " + "x".repeat(400)
	var log := AgentLog.new()
	log.begin()
	_ok(log.latest() == "Starting", "before it says anything: starting")
	log.read("claude_cli", _event("00:00", [_use("Read", {"file_path": "/a/CLAUDE.md"})]))
	log.answered()
	_ok(log.read("claude_cli", _event("01:10", [_text(long), _use("Read", {"file_path": "/a/rocks.gd"}),
		_use("Read", {"file_path": "/a/shot.png"})])), "a message is something new said")
	log.answered()
	_ok(log.doing == "Looking at shot.png" and log.raw == "/a/shot.png", "THE CONTROL: one of two answered, it is still at it")
	log.answered()
	_ok(log.doing == "Thinking", "all answered: thinking")
	for f: String in ["props.gd", "rocks.gd", "props.gd"]:
		log.read("claude_cli", _event("02:00", [_use("Edit", {"file_path": "/a/" + f})]))
	log.read("claude_cli", _event("02:10", [_text("a helper's own words"), _use("Grep", {"pattern": "x"})],
		{"parent_tool_use_id": "t"}))
	_ok(log.lines.size() == 2 and log.lines[1].text == long and log.lines[1].at == 70,
		"kept whole, timed from the run's start, a handed-off agent's words left out")
	_ok(log.lines[0].tally() == "read a file" and log.lines[1].tally()
		== "changed props.gd, rocks.gd, looked at a picture, read a file, searched once",
		"what was done after each is counted (%s)" % log.lines[1].tally())
	log.ask("and the hills")
	_ok(log.lines[-1].who == AgentLog.YOU and log.latest() == "Changing props.gd", "what the person said is not its latest")
	var again := AgentLog.of(JSON.parse_string(JSON.stringify(log.told())))
	_ok(JSON.stringify(again.told()) == JSON.stringify(log.told()), "kept and read again, it is the same")


func _commands() -> void:
	var want := {
		"cd /r; grep -n \"a\\|b\" x | head": "search: Searching the files",
		"cd /r; S=/tmp/x; sed -n 1,20p src/world/props.gd": "read: Reading props.gd",
		"cd /r && timeout 60 tests/run_boot_probe.sh tests/app/row_check.gd 50": "test: Running row_check",
		"godot --headless --script /tmp/x/rocks.gd": "run: Running rocks",
		"/bin/bash -lc 'rg hills'": "search: Searching the files",
		"cd /r; python3 - <<'X'\nprint(1)\nX": "run: Running a script",
		"cd /r; python3 -c \"\nimport json\nprint(1)\"; ls": "run: Running a script",
		"cat > x <<'E'\nrg hills\nE\nnice -n 19 timeout 170 magick a b": "read: Reading files",
		"nice -n 19 timeout 170 magick a b": "run: Working on a picture",
		"": "run: Running a command",
	}
	for line: String in want:
		var got := AgentLog.command(line)
		_ok("%s: %s" % [got["kind"], got["text"]] == want[line], "%s (%s)" % [line.c_escape().left(50), got["text"]])
	var told := AgentLog.command("cd /r; grep -n a x", "Find where rocks are laid")
	_ok(told["text"] == "Find where rocks are laid" and told["kind"] == "search", "told by its description where it has one")


func _view() -> void:
	var log := AgentLog.new()
	log.begin()
	log.read("claude_cli", _event("00:00", [_text("one")]))
	var view := AgentLogView.new()
	view.tell(log, true)
	log.read("claude_cli", _event("01:05", [_text("two"), _use("Edit", {"file_path": "/a/b.gd"})]))
	var kept := view._rows[0]
	view.tell(log, true)
	_ok(view.count() == 2 and view._rows[0] == kept and kept.get_index() < view._rows[1].get_index()
		and _words(view._rows[1]) == "1:05|two|changed b.gd", "a row is added under those there (%s)" % _words(view._rows[1]))
	_ok((view.get_child(-1) as Label).text.begins_with("▸ Changing b.gd") and (view.get_child(-1) as Label).visible,
		"what it does now is the foot")
	view.tell(log, false, "two")
	_ok(view.count() == 1 and not (view.get_child(-1) as Label).visible and not view._rows[1].visible and view.being_read() == 0,
		"at rest, the answer shown elsewhere is not said twice")
	for i in 28:
		log.read("claude_cli", _event("02:%02d" % i, [_text("word ".repeat(200))]))
	view.tell(log, true)
	var lines := func() -> int: return view._words.reduce(func(n: int, l: Label) -> int:
		return n + (l.max_lines_visible if (l.get_parent().get_parent() as Control).visible else 0), 0)
	var most := int(AgentLogView.FALLS.reduce(func(n: int, f: Dictionary) -> int: return n + int(f["lines"]), 0))
	_ok(view.being_read() == 29 and int(lines.call()) == most and view._before.visible and view._before.text == "25 before"
		and not view._after.visible, "of thirty, the newest stands whole, four fall away from it and the rest are a line")
	view.read(14)
	_ok(int(lines.call()) == most * 2 - int(AgentLogView.FALLS[0]["lines"]) and view._words[14].max_lines_visible
		== int(AgentLogView.FALLS[0]["lines"]) and view._after.text == "11 after" and view._before.text == "10 before",
		"one in the middle read: as many lines whichever it is, and those past them both ways")
	log.read("claude_cli", _event("03:00", [_text("three")]))
	view.tell(log, true)
	_ok(view.being_read() == 14, "what comes meanwhile does not take it away")
	view.read(30)
	log.read("claude_cli", _event("03:10", [_text("four")]))
	view.tell(log, true)
	_ok(view.being_read() == 31, "THE CONTROL: the newest read, the next one is followed")
	view.free()


static func _words(n: Node) -> String:
	return "|".join(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))
