extends "res://tests/check_case.gd"

## subprocess_hand_check - a child that goes on as the ghost that started it ends, in another ghost's hands ([method
## Subprocess.hand], [method Subprocess.adopt]). Linux alone.
##
##   godot --headless --path . --script tests/platform/subprocess_hand_check.gd
##
## A ghost of its own starts two children, each with one of its own under it, hands the first to this process and is killed
## outright.
## - the one handed goes on, and what it started; THE CONTROL: the other, and what that started, is gone with its ghost.
## - taken over, it is alive here and stopped here, all of it; a word that was given to another is not taken.

const ROOT := "user://subprocess_hand_check"


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var dir := ProjectSettings.globalize_path(ROOT)
	Subprocess.handed_dir = dir.path_join("handed")
	var args := OS.get_cmdline_user_args()
	if args.has("--before"):
		_before(dir, int(args[-1]))
		return
	if OS.get_name() != "Linux":
		print("subprocess_hand_check: ALL OK (nothing to hand on here)")
		quit(0)
		return
	Files.remove_tree(dir)
	DirAccess.make_dir_recursive_absolute(dir.path_join("handed"))
	var before := OS.create_process(OS.get_executable_path(), PackedStringArray(["--headless", "--path",
		ProjectSettings.globalize_path("res://"), "--log-file", dir.path_join("before.log"), "--script",
		"tests/platform/subprocess_hand_check.gd", "--", "--before", str(OS.get_process_id())]))
	await _until(func() -> bool: return FileAccess.file_exists(dir.path_join("told")), 30.0)
	var told: Dictionary = Files.json(dir.path_join("told")) as Dictionary
	OS.kill(before)
	var other := int(told["other"])
	await _until(func() -> bool: return not _there(other) and not _there(_under(dir, "b")), 10.0)
	_ok(not _there(other) and not _there(_under(dir, "b")),
		"THE CONTROL: one not handed on ends with its ghost, and what it started")
	var pid := int(told["pid"])
	_ok(_there(pid) and _there(_under(dir, "a")), "the one handed on goes on, and what it started")
	_ok(not Subprocess.alive(pid), "not this ghost's before it is taken")
	_ok(not Subprocess.adopt(other, String(told["not"])), "one that was not given is not taken")
	_ok(Subprocess.adopt(pid, String(told["word"]), "a run") and Subprocess.alive(pid) and Subprocess.can_hand(pid),
		"taken, it is this ghost's, to hand on again")
	Subprocess.stop(pid)
	await _until(func() -> bool: return not _there(_under(dir, "a")), 10.0)
	_ok(not _there(pid) and not _there(_under(dir, "a")), "stopped here, all of it ends")
	Files.remove_tree(dir)
	print("subprocess_hand_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(0 if _fails == 0 else 1)


## The ghost before: two children, the first handed to [param to], and then nothing until it is killed.
func _before(dir: String, to: int) -> void:
	var pids: Array[int] = []
	for which: String in ["a", "b"]:
		pids.append(Subprocess.start_redirected("sh", PackedStringArray(["-c", "sleep 60 & echo $!; wait"]),
			{"out": dir.path_join(which), "err": dir.path_join(which + ".err"), "kept": true}))
	await _until(func() -> bool: return _under(dir, "a") > 0 and _under(dir, "b") > 0, 10.0)
	var not_given := String(Subprocess._marks[pids[1]])
	var word := Subprocess.hand(pids[0], to)
	Files.write_json(dir.path_join("told"), {"pid": pids[0], "other": pids[1], "word": word, "not": not_given})


func _under(dir: String, which: String) -> int:
	return int(FileAccess.get_file_as_string(dir.path_join(which)).strip_edges()) \
		if FileAccess.file_exists(dir.path_join(which)) else 0


func _there(pid: int) -> bool:
	return pid > 0 and not Subprocess._exited(pid)


func _until(done: Callable, most: float) -> void:
	var from := Time.get_ticks_msec()
	while not done.call() and Time.get_ticks_msec() - from < most * 1000.0:
		await create_timer(0.05).timeout
