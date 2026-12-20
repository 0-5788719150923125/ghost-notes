extends "res://tests/unit_ok_case.gd"

## agent_log_unit - what an agent said and did, as a person reads it ([AgentLog], [AgentLogView]). No agent runs: its events are
## written here as its CLI writes them.
##
##   a unit of tests/agent/agent_units_check.gd (`-- --only=agent_log_unit`)
##
## - Each message is kept whole, timed from its run's start, and each thing done is a step after it, in order.
## - The same thing done again is one step (control: what another kind of thing stands between is two).
## - What it is doing is the call under way, "Thinking" once all are answered (control: one of two answered is not).
## - A command is told by its description, else by what it does, and never shown itself.
## - A handed-off agent's words are left out and its acts told.
## - Kept as data and read again, it is the same.
## - The view shows the last five, the newest at the foot, the one under way in its own color; a click stands one whole.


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
	var words := log.steps.map(func(st: AgentLog.Step) -> String: return st.words())
	_ok(words == ["Read CLAUDE.md", long, "Read rocks.gd", "Looked at a picture", "Edited props.gd, rocks.gd", "Searched for “x”"]
		and log.steps[1].at == 70, "kept in order, a message whole, one thing done again one step (%s)" % str(words))
	log.read("claude_cli", _event("02:20", [_use("Edit", {"file_path": "/a/props.gd"})]))
	_ok(log.steps[-1].words() == "Edited props.gd" and log.steps.size() == 7,
		"THE CONTROL: what stands between makes two of them")
	log.read("claude_cli", _event("02:30", [_use("WebSearch", {"query": "tides"}), _use("WebFetch", {"url": "https://a.org/x"}),
		_use("Bash", {"command": "ls", "description": "Find the rocks"}), _use("Bash", {"command": "ls"}),
			_use("Grep", {"pattern": "y"})]))
	words = log.steps.slice(7).map(func(st: AgentLog.Step) -> String: return st.words())
	_ok(words == ["Searched the web for “tides”", "Read a.org", "Find the rocks", "Searched the files 2 times"],
		"the web, and a command in its own words alone (%s)" % str(words))
	log.ask("and the hills")
	_ok(log.steps[-1].who == AgentLog.YOU and log.latest() == "Searching for “y”", "what the person said is not its latest")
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
	var view := AgentLogView.new()
	view.tell(log, true)
	_ok(view.shown() == PackedStringArray(["Starting"]), "before anything is done: starting")
	log.read("claude_cli", _event("00:00", [_text("one")]))
	log.read("claude_cli", _event("01:05", [_text("two\nlines"), _use("Edit", {"file_path": "/a/b.gd"})]))
	view.tell(log, true)
	_ok(view.shown() == PackedStringArray(["one", "two lines", "Edited b.gd"]), "the newest is the foot (%s)" % str(view.shown()))
	_ok(_color(view, -1) == AgentLogView.NOW and _color(view, -2) != AgentLogView.NOW, "what is under way has its color, alone")
	log.answered()
	view.tell(log, true)
	_ok(_color(view, -1) != AgentLogView.NOW, "THE CONTROL: answered, it has not")
	for i in 28:
		log.read("claude_cli", _event("02:%02d" % i, [_text("word %d" % i)]))
	view.tell(log, true)
	_ok(view.shown() == PackedStringArray(["word 23", "word 24", "word 25", "word 26", "word 27"]), "of many, the last five")
	var press := InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	view._clicked(press, 3)
	_ok(view._rows[3].max_lines_visible == -1 and view._rows[4].max_lines_visible == 1, "a click stands one whole, alone")
	log.read("claude_cli", _event("03:00", [_text("new")]))
	view.tell(log, true)
	_ok(view._rows[2].max_lines_visible == -1 and view._rows[3].max_lines_visible == 1, "...and it stays so as more comes")
	view.free()
	view = AgentLogView.new(1)
	view.tell(log, false)
	_ok(view.shown() == PackedStringArray(["new"]), "one line where one is asked for")
	view.free()


static func _color(view: AgentLogView, i: int) -> Color:
	return view._rows[i].get_theme_color("font_color")
