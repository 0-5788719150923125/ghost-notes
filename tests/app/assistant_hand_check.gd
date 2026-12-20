extends "res://tests/probe_case.gd"

## assistant_hand_check - an agent's run that goes on while one Ghost Notes gives its place to a fresh one ([method
## Assistant.hand_on], [method Assistant.take_on]): here both are in one process, the run a program that says one thing and waits.
##
##   tests/run_boot_probe.sh tests/app/assistant_hand_check.gd 60
##
## - The fresh one, begun while the run went on, lists it as broken off (THE CONTROL: that is what it is without being handed on).
## - Taken on, it is running there, by the same process, for as long as it had been, and what it says from then on is heard; the
##   one before neither stops it nor saves it as anything else.
## - A note left meanwhile is listed, what was being typed and which entries were open are as they were.
## - What it has said is kept as it is said, and stands once on the fresh one's list, though its stream is read again there.
## - Ended, it is finished there: its answer kept.

const DIR := "user://assistant_hand_check"


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ProjectSettings.globalize_path(DIR)
	Files.remove_tree(dir)
	DirAccess.make_dir_recursive_absolute(dir)
	Subprocess.handed_dir = dir.path_join("handed")
	Assistant.root = dir
	for i: int in [1, 2]:
		Files.write_json(dir.path_join("%04d.json" % i), {"query": "note %d" % i})
		Files.write_json(dir.path_join("%04d.assistant.json" % i), {"index": i, "query": "note %d" % i,
			"status": "done", "session_id": "s%d" % i, "response": "done", "backend": "claude_cli"})
	var before := _one()
	var e: Dictionary = before._entries[0]
	var out := dir.path_join("0002.out.json")
	var go := dir.path_join("go")
	var words := '''echo '{"type":"system","subtype":"init","session_id":"s2"}'; echo '{"type":"assistant","message":{"content":[{"type":"text","text":"The hills are level."},{"type":"tool_use","name":"Edit","input":{"file_path":"/a/hills.gd"}}]}}'; while [ ! -e "$1" ]; do sleep 0.1; done; echo '{"type":"result","subtype":"success","is_error":false,"result":"All level now.","session_id":"s2","total_cost_usd":0}' '''
	e.pid = Subprocess.start_redirected("sh", PackedStringArray(["-c", words, "sh", go]),
		{"out": out, "err": dir.path_join("0002.err.log"), "kept": true}, "assistant")
	e.merge({"status": "running", "out_path": out, "err_path": dir.path_join("0002.err.log"), "read_offset": 0,
		"started_at": Time.get_ticks_msec() - 65000, "expanded": true}, true)
	before._running_count = 1
	before._save_entry(e)
	(before._entries[1] as Dictionary)["draft_followup"] = "and the hills"
	await _frames(5)
	var pid := int(e.pid)

	var from := Time.get_ticks_msec()
	while (not e.get("log") is AgentLog or (e.log as AgentLog).lines.is_empty()) and Time.get_ticks_msec() - from < 10000:
		await get_tree().process_frame
	_ok((e.log as AgentLog).lines.size() == 1 and FileAccess.get_file_as_string(dir.path_join("0002.assistant.json")).contains(
		"The hills are level."), "what it says is kept as it is said")
	before.hold = false
	_ok(before.is_busy() and before.can_hand(), "a run under way holds nothing up")
	before.hold = true
	var fresh := _one()
	_ok(String(_entry(fresh, 2).status) == "interrupted", "THE CONTROL: not handed on, it is broken off for the fresh one")
	Files.write_json(dir.path_join("0003.json"), {"query": "left meanwhile"})
	var told: Dictionary = JSON.parse_string(JSON.stringify(before.hand_on(OS.get_process_id())))
	before.queue_free()
	await _frames(3)
	fresh.take_on(told)
	var now := _entry(fresh, 2)
	_ok(String(now.status) == "running" and int(now.pid) == pid and Subprocess.alive(pid),
		"handed on, the same process runs there")
	_ok(absi(Time.get_ticks_msec() - int(now.started_at) - 65000) < 8000, "...for as long as it had")
	await _frames(5)
	var log: AgentLog = now.log
	_ok(log.lines.size() == 1 and log.lines[0].text == "The hills are level." and log.lines[0].tally() == "changed hills.gd"
		and log.doing == "Changing hills.gd",
		"what it had said is there once, with what it did (%s)" % str(log.told()))
	_ok(bool(now.expanded) and String(_entry(fresh, 1).get("draft_followup", "")) == "and the hills",
		"what was open and being typed is as it was")
	_ok(not _entry(fresh, 3).is_empty(), "a note left meanwhile is listed")
	await _frames(5)
	Files.write_text(go, "go")
	var t0 := Time.get_ticks_msec()
	while String(now.status) == "running" and Time.get_ticks_msec() - t0 < 10000:
		await get_tree().process_frame
	_ok(String(now.status) == "done" and String(now.response) == "All level now." and not fresh.is_busy(),
		"ended, its answer is kept (%s: %s)" % [now.status, now.response])
	fresh.queue_free()
	Assistant.root = ""
	await _frames(3)
	Files.remove_tree(dir)
	print("assistant_hand_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _one() -> Assistant:
	var a: Assistant = preload("res://src/app/assistant.gd").new()
	a.hold = true
	add_child(a)
	return a


func _entry(a: Assistant, index: int) -> Dictionary:
	for e: Dictionary in a._entries:
		if int(e.index) == index:
			return e
	return {}


func _frames(k: int) -> void:
	for _i in k:
		await get_tree().process_frame
