extends SceneTree

## Does each assistant backend launch the command it claims, and read its own stream?
##
## Both halves fail silently (a wrong command exits at once; a stream read with the wrong backend's rules
## never reports a result), so:
##
## - The command: the argv for a fresh run and for a resume, per backend, with the prompt in none of them;
##   and Subprocess.start_redirected really delivers a hostile prompt on stdin byte for byte (`cat` stands
##   in for the CLI, launched as the dispatch does). An `env` given to the launcher reaches that child
##   alone (control: the same run without it).
## - The model and level the picker holds reach each CLI in its own flags, and a CLI's "Default" is what its
##   writer's picker says (Claude: Opus); control: the same run with them set. Grok, which reads no stdin,
##   is handed its prompt file and the id a fresh run takes.
## - The stream: recorded output (tests/fixtures/assistant/) through what was said and done, session id, final text and
##   usage. Each backend's stream read with the other backend's rules must not come out as a clean result.
## - The tail: the Assistant reads a run's stream while it is written, from a byte offset (lines_since).
##   Two reads of one growing file, with non-ASCII text before the cut: the second sees the line finished
##   since, and each offset is a byte count. A file shorter than the offset (a new run's stream) is read
##   from its start.
##
##   godot --headless --path . --script tests/app/assistant_backend_check.gd

const B := preload("res://src/agent/assistant_backends.gd")
const FIX := "res://tests/fixtures/assistant/"

var _fails: Array = []


func _init() -> void:
	_commands()
	_launcher()
	_claude_stream()
	_codex_stream()
	_grok_stream()
	_muse_stream()
	_tail()
	_crossed()
	if _fails.is_empty():
		print("assistant_backend_check: ALL OK")
		quit(0)
	else:
		print("assistant_backend_check: %d FAILURE(S)" % _fails.size())
		for f: Variant in _fails:
			print("   ", f)
		quit(1)


func _check(ok: bool, msg: String) -> void:
	print(("   ok   " if ok else "   FAIL ") + msg)
	if not ok:
		_fails.append(msg)


# The one step event [param e] holds, as "kind: words"; "" for none.
func _step(key: String, e: Dictionary) -> String:
	var s := B.steps(key, e)
	return "%s: %s" % [s[0]["kind"], s[0]["text"]] if s.size() == 1 else ""


func _events(name: String) -> Array:
	return B.events_in(FileAccess.get_file_as_string(FIX + name))


func _commands() -> void:
	print("-- commands")
	var c := B.argv("claude_cli", "/bin/claude", "", "/repo")
	_check(c == PackedStringArray(["/bin/claude", "-p", "--model", "opus",
		"--dangerously-skip-permissions", "--output-format", "stream-json", "--verbose"]),
		"claude fresh run: -p with no prompt argument (it reads stdin), Default is Opus, no level")
	c = B.argv("claude_cli", "/bin/claude", "", "/repo", {"model": "sonnet", "effort": "high"})
	_check(c.slice(0, 6) == PackedStringArray(["/bin/claude", "-p", "--model", "sonnet", "--effort", "high"]),
		"the control: a chosen model and level are what it runs (%s)" % " ".join(c.slice(1, 6)))
	c = B.argv("claude_cli", "/bin/claude", "sid-1", "/repo")
	_check(c.has("--resume") and c[c.find("--resume") + 1] == "sid-1",
		"claude resume passes --resume <id>")
	var x := B.argv("codex_cli", "/bin/codex", "", "/repo")
	_check(x == PackedStringArray(["/bin/codex", "exec", "--json", "--skip-git-repo-check",
		"--dangerously-bypass-approvals-and-sandbox", "-c", "model_reasoning_effort=medium", "-C", "/repo", "-"]),
		"codex fresh run: exec --json, full access, -C repo, `-` for a stdin prompt")
	x = B.argv("codex_cli", "/bin/codex", "th-9", "/repo")
	_check(x.slice(0, 4) == PackedStringArray(["/bin/codex", "exec", "resume", "th-9"]),
		"codex resume is the `exec resume <id>` subcommand")
	_check(not x.has("-C"), "codex resume does not pass -C (the subcommand has no such flag)")
	_check(x.has("--json") and x[x.size() - 1] == "-", "codex resume still streams JSON, stdin prompt")
	_check(x.has("model_reasoning_effort=medium") and not x.has("-m"),
		"codex with nothing chosen: its writer's Default level (medium), its own model")
	x = B.argv("codex_cli", "/bin/codex", "th-9", "/repo", {"model": "gpt-x", "effort": "high"})
	_check(x.has("model_reasoning_effort=high") and x[x.find("-m") + 1] == "gpt-x" and x[x.size() - 1] == "-",
		"codex resume takes a chosen model and level too, the prompt still on stdin")
	var g := B.argv("grok_cli", "/bin/grok", "", "/repo", {"prompt_path": "/f/0001.prompt.txt", "fresh": "u-1"})
	_check(g == PackedStringArray(["/bin/grok", "--prompt-file", "/f/0001.prompt.txt", "--cwd", "/repo",
		"--always-approve", "--output-format", "streaming-messages-json", "-s", "u-1"]),
		"grok fresh run: its prompt file (it reads no stdin), the repo, every tool approved, Claude's stream, the id it takes")
	g = B.argv("grok_cli", "/bin/grok", "sid-7", "/repo",
		{"prompt_path": "/f/p.txt", "fresh": "u-2", "model": "grok-x", "effort": "low"})
	_check(g.has("--resume") and g[g.find("--resume") + 1] == "sid-7" and not g.has("-s")
		and g[g.find("-m") + 1] == "grok-x" and g[g.find("--effort") + 1] == "low",
		"grok resume: --resume <id>, no fresh id, the chosen model and level")
	var u := B.new_session_id()
	_check(u.length() == 36 and u[14] == "4" and u != B.new_session_id(), "a fresh session id is a random version-4 UUID (%s)"
		% u)
	_check(B.label("nope") == B.label(B.LEGACY) and B.dep("codex_cli") == "codex" and B.writer("grok_cli") == "grok",
		"unknown key falls back to Claude; codex resolves through the codex Deps row; Grok offers the grok writer's models")
	var m := B.argv("muse_cli", "/bin/muse", "", "/repo", {"prompt_path": "/f/0002.prompt.txt"})
	_check(m == PackedStringArray(["/bin/muse", "exec", "--json", "--prompt-file", "/f/0002.prompt.txt",
		"--yolo", "--disable-request-user-input"]),
		"muse fresh run: exec --json, its prompt file (it reads no stdin), unattended, no model or level")
	m = B.argv("muse_cli", "/bin/muse", "ms-1", "/repo",
		{"prompt_path": "/f/p.txt", "model": "muse-ember-1.1", "effort": "low"})
	_check(m.has("--session-id") and m[m.find("--session-id") + 1] == "ms-1" and m[m.find("-m") + 1] == "muse-ember-1.1"
		and m[m.find("--reasoning-effort") + 1] == "low",
		"muse resume: the same session id, a chosen model and level")
	_check(B.writer("muse_cli") == "muse" and B.dep("muse_cli") == "muse",
		"muse resolves through the muse Deps row and offers the muse writer's models")


func _launcher() -> void:
	print("-- launcher (Subprocess.start_redirected)")
	var dir := OS.get_user_data_dir().path_join("assistant_check")
	DirAccess.make_dir_recursive_absolute(dir)
	var out_p := dir.path_join("out.txt")
	var err_p := dir.path_join("err.txt")
	var in_p := dir.path_join("prompt.txt")
	var hostile := "a \"b\" 'c' $(echo INJECTED) `echo X` ; exit 7 \\ $HOME %PATH% & ^\nsecond line"
	var f := FileAccess.open(in_p, FileAccess.WRITE)
	f.store_string(hostile)
	f.close()
	_run("cat", [], {"stdin": in_p, "out": out_p, "err": err_p})
	_check(FileAccess.get_file_as_string(out_p) == hostile,
		"the prompt arrived on stdin, byte for byte")
	# The cd is real: a relative path in the program resolves against the repo root.
	_run("pwd", [], {"cwd": dir, "out": out_p, "err": err_p})
	_check(FileAccess.get_file_as_string(out_p).strip_edges() == dir,
		"the run starts in the repo root")
	# ...and with no stdin file, stdin is empty and closed, or `codex exec` sits waiting.
	var code := _run("cat", [], {"out": out_p, "err": err_p})
	_check(code == 0 and FileAccess.get_file_as_string(out_p).is_empty(),
		"no stdin file: cat returns at once, empty")
	# stdout and stderr land apart - the dispatch parses one and shows the other.
	_run("sh", ["-c", "echo to-out; echo to-err >&2"], {"out": out_p, "err": err_p})
	_check(FileAccess.get_file_as_string(out_p) == "to-out\n"
		and FileAccess.get_file_as_string(err_p) == "to-err\n", "stdout and stderr are separate")
	_check(Subprocess.start_redirected("cat", [], {"out": out_p, "err": out_p}) <= 0,
		"one file for both streams is refused, not silently interleaved")
	#`env` reaches this child alone, value byte for byte; control: the same run without it. This process's
	#own environment stays as it was.
	var probe := "GHOST_ENV_PROBE"
	var value := "a b=c 'd' \"e\" $(echo INJECTED)"
	_run("sh", ["-c", "printf %s \"$" + probe + "\""], {"out": out_p, "err": err_p, "env": {probe: value}})
	_check(FileAccess.get_file_as_string(out_p) == value, "env: the child sees the variable, byte for byte")
	_run("sh", ["-c", "printf %s \"$" + probe + "\""], {"out": out_p, "err": err_p})
	_check(FileAccess.get_file_as_string(out_p).is_empty() and OS.get_environment(probe).is_empty(),
		"the control: without env the child sees none, and this process never had it")
	for p: Variant in [out_p, err_p, in_p]:
		Files.remove(p)


## Launch exactly as the dispatch does, and wait for it. Returns 0 once the child is gone and -1 if it never
## started or overran (the exit code is not observable); the checks read its output.
func _run(prog: String, args: Array, io: Dictionary) -> int:
	var pid := Subprocess.start_redirected(prog, PackedStringArray(args), io, "assistant")
	if pid < 0:
		return -1
	for i in 200:
		if not Subprocess.alive(pid):
			return 0
		OS.delay_msec(25)
	Subprocess.stop(pid)
	return -1


func _claude_stream() -> void:
	print("-- claude stream")
	var ev := _events("claude_run.jsonl")
	_check(B.session_of("claude_cli", ev[0]) == "5b1c0e2a-1111-4222-8333-944455556666",
		"session id from the init event")
	_check(_step("claude_cli", ev[1]) == "read: Reading CLAUDE.md", "a tool used is something done")
	_check(_step("claude_cli", ev[3]) == "said: Fixed the fade in comic.gd.", "its words are said")
	_check(_step("claude_cli", ev[2]) == "answered: ", "a tool's result is only that it answered")
	var r: Dictionary = B.result("claude_cli", ev)
	_check(bool(r.ok) and String(r.response) == "Fixed the fade in comic.gd.", "final result read")
	_check(is_equal_approx(float(r.cost_usd), 0.4213) and String(r.usage) == "$0.421",
		"cost in dollars")


func _grok_stream() -> void:
	print("-- grok stream (Claude Code's format)")
	var ev := _events("grok_not_signed_in.jsonl")
	var r: Dictionary = B.result("grok_cli", ev)
	_check(not bool(r.ok) and String(r.error).contains("Not signed in") and String(r.session).is_empty(),
		"a run not signed in is no result, says why, and has no session to resume ('%s')" % String(r.error).get_slice("\n", 0))
	_check(B.recover_session("grok_cli", FileAccess.get_file_as_string(FIX + "grok_not_signed_in.jsonl")).is_empty(),
		"its empty session ids are not taken for one")
	_check(B.recover_session("grok_cli", "{\"session_id\":\"\"}\n{\"session_id\":\"g-5\"}") == "g-5",
		"the control: the first id that is not empty is found past an empty one")
	# The same stream as Claude's, carrying the reply in its last words where the result has no text of its own
	var said := [{"type": "assistant", "message": {"content": [{"type": "text", "text": "Done: fixed it."}]}},
		{"type": "result", "is_error": false, "session_id": "g-6", "total_cost_usd": 0.02}]
	r = B.result("grok_cli", said)
	_check(bool(r.ok) and String(r.response) == "Done: fixed it." and String(r.session) == "g-6",
		"a result with no text of its own is the last thing said")


func _muse_stream() -> void:
	print("-- muse stream (recorded)")
	var ev := _events("muse_run.jsonl")
	var sid := "7c9e6679-1111-4222-8333-944455556666"
	_check(B.session_of("muse_cli", ev[0]) == sid, "session id from the session stream")
	_check(B.session_of("muse_cli", ev[6]).is_empty(), "no id from the usage stream (its own stream kind)")
	_check(_step("muse_cli", ev[4]).is_empty(), "a delta on the way there is activity, not a step")
	_check(_step("muse_cli", ev[7]) == "said: Fixed the fade in comic.gd.", "the last event holds its words whole")
	var r: Dictionary = B.result("muse_cli", ev)
	_check(bool(r.ok) and String(r.response) == "Fixed the fade in comic.gd." and String(r.session) == sid,
		"final text read, on the run's session")
	_check(String(r.usage) == "1.2k in (800 cached) · 320 out", "usage in tokens: " + String(r.usage))
	var bad: Dictionary = B.result("muse_cli", _events("muse_failed.jsonl"))
	_check(not bool(bad.ok) and String(bad.error).contains("Required MCP server")
		and String(bad.session) == "8d1f7788-2222-4333-9444-055566667777",
		"a failed run is no result, says why, and keeps its session so it can be resumed")
	_check(B.recover_session("muse_cli", FileAccess.get_file_as_string(FIX + "muse_run.jsonl")) == sid,
		"an id is recoverable from raw text")


func _tail() -> void:
	print("-- the tail (a stream read while it grows)")
	var lines := FileAccess.get_file_as_string(FIX + "claude_run.jsonl").split("\n", false)
	var path := OS.get_temp_dir().path_join("assistant_tail_%d.jsonl" % OS.get_process_id())
	var said := "Faded it\u2026 caf\u00e9."    # three bytes, then two, for one character each
	var wide := JSON.stringify({"type": "assistant", "session_id": "s",
		"message": {"content": [{"type": "text", "text": said}]}})
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(lines[0] + "\n" + lines[1] + "\n" + wide + "\n" + lines[3].substr(0, 40))
	f.close()
	var one: Dictionary = B.lines_since(path, 0)
	var got: PackedStringArray = one.lines
	_check(got.size() == 3 and _step("claude_cli", B.json_object(got[2])) == "said: " + said,
		"first read: the complete lines, the half-written one held back (%d)" % got.size())
	var first := (lines[0] + "\n" + lines[1] + "\n" + wide + "\n").to_utf8_buffer().size()
	_check(int(one.offset) == first, "the offset counts BYTES (%d, want %d)" % [int(one.offset), first])
	f = FileAccess.open(path, FileAccess.READ_WRITE)
	f.seek_end()
	f.store_string(lines[3].substr(40) + "\n")
	f.close()
	var two: Dictionary = B.lines_since(path, int(one.offset))
	got = two.lines
	_check(got.size() == 1 and _step("claude_cli", B.json_object(got[0])) == "said: Fixed the fade in comic.gd.",
		"second read, from the offset: the line finished since (%d line(s))" % got.size())
	_check(int(two.offset) == FileAccess.get_file_as_bytes(path).size(), "and the offset is at the end")
	_check((B.lines_since(path, int(two.offset)).lines as PackedStringArray).is_empty(),
		"a third read with nothing new reads nothing")
	#A file replaced under the reader (a new run's stream): shorter than the offset, so read from its start
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(lines[0] + "\n")
	f.close()
	var three: Dictionary = B.lines_since(path, int(two.offset))
	_check((three.lines as PackedStringArray).size() == 1 and int(three.offset) == lines[0].length() + 1,
		"a file shorter than the offset is read from its start")
	Files.remove(path)


func _codex_stream() -> void:
	print("-- codex stream (recorded)")
	var ev := _events("codex_run.jsonl")
	var tid := "01a0cc10-5ce8-7e32-80fc-003396cd996e"
	_check(B.session_of("codex_cli", ev[0]) == tid, "thread id from thread.started")
	_check(B.session_of("codex_cli", ev[2]) == "", "no id from other events")
	_check(_step("codex_cli", ev[3]) == "run: Running a command", "a command is something done")
	_check(_step("codex_cli", ev[1]).is_empty(), "a turn begun is nothing done")
	var r: Dictionary = B.result("codex_cli", ev)
	_check(bool(r.ok) and String(r.response) == "ok", "final text is the LAST agent message")
	_check(String(r.session) == tid, "result carries the thread id")
	_check(String(r.usage).contains("27.2k in") and String(r.usage).contains("112 out"),
		"usage in tokens: " + String(r.usage))
	var res: Dictionary = B.result("codex_cli", _events("codex_resume.jsonl"))
	_check(bool(res.ok) and String(res.response) == "again" and String(res.session) == tid,
		"a resumed run continues the same thread")
	var bad: Dictionary = B.result("codex_cli", _events("codex_failed.jsonl"))
	_check(not bool(bad.ok) and String(bad.error).contains("not supported"),
		"a failed turn is not a result, and says why")
	_check(String(bad.session) != "", "...but keeps its thread id, so it can be resumed")
	var retry: Array = ev.duplicate()
	retry.insert(2, {"type": "error", "message": "Reconnecting... 1/5"})
	_check(bool(B.result("codex_cli", retry).ok), "a retry notice alone does not fail a completed turn")
	var raw := FileAccess.get_file_as_string(FIX + "codex_failed.jsonl")
	_check(B.recover_session("codex_cli", raw) == "01a0cc10-9c5d-70d2-a2c5-c6b16abf4a80",
		"id recoverable from raw text")


func _crossed() -> void:
	print("-- crossed (each stream read by the wrong rules)")
	_check(not bool(B.result("claude_cli", _events("codex_run.jsonl")).ok),
		"a codex stream is not a clean claude result")
	_check(not bool(B.result("codex_cli", _events("claude_run.jsonl")).ok),
		"a claude stream is not a clean codex result")
	_check(not bool(B.result("muse_cli", _events("claude_run.jsonl")).ok),
		"a claude stream is not a clean muse result")
	_check(not bool(B.result("claude_cli", _events("muse_run.jsonl")).ok),
		"a muse stream is not a clean claude result")
	_check(not bool(B.result("codex_cli", _events("muse_run.jsonl")).ok),
		"a muse stream is not a clean codex result")
	_check(not bool(B.result("muse_cli", _events("codex_run.jsonl")).ok),
		"a codex stream is not a clean muse result")
