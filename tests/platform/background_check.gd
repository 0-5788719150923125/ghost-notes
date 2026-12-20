extends "res://tests/check_case.gd"

## background_check - a program that gives way until it is to be the one used ([Background]):
##
##   godot --headless --path . --script tests/platform/background_check.gd
##
## - Started so, it is lowered under the number it was started with, and so is what it starts (control: one started plainly is
##   not).
## - Raised, every thread of it and of what it started is as it was before, all but what had lowered itself further.
## - One held to its own memory ([method Background.within]) has a limit the system keeps (control: this one has not).
## - It is this process's own asking that raises: the shell's line is run here for the one started.

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var own := _nice(OS.get_process_id())
	var run := Background.lower(PackedStringArray(["sh", "-c", "sleep 20 & nice -n 4 sleep 20 & wait"]))
	var pid := OS.create_process(run[0], run.slice(1))
	var plain := OS.create_process("sleep", PackedStringArray(["20"]))
	await create_timer(0.8).timeout
	_ok(_nice(plain) == own, "THE CONTROL: one started plainly is as this one (%d)" % own)
	_ok(OS.get_name() != "Linux" or own < 20, "a process's priority can be read")
	var can := own < Background.GIVES and _may(own)
	if not can:
		_ok(_nice(pid) == own, "where it could not be raised again it is never lowered")
	else:
		var of := _below(pid)
		_ok(_nice(pid) == Background.GIVES and of.size() == 2, "it gives way (%d)" % _nice(pid))
		var each: Array = of.map(_nice)
		each.sort()
		_ok(each == [Background.GIVES, mini(Background.GIVES + 4, 19)], "and so does what it starts (%s)" % [each])
		# (started as the app starts it: OS.execute has a shell of its own read the $s first)
		var up := Subprocess.start_detached("sh",
			PackedStringArray(["-c", Background._RAISE % Background.GIVES, "sh", str(pid), str(own)]))
		var t0 := Time.get_ticks_msec()
		while OS.is_process_running(up) and Time.get_ticks_msec() - t0 < 8000:
			await create_timer(0.1).timeout
		each = of.map(_nice)
		each.sort()
		_ok(_nice(pid) == own and each == [own, mini(Background.GIVES + 4, 19)], "raised, all but what lowered itself (%s)"
			% [each])
	_ok(OS.get_name() != "Linux" or (Background.room() > 0.0 and Background.room() < 99.0), "the memory free is told (%.1f GB)"
		% Background.room())
	await _within()
	for p: int in _below(pid) + [pid, plain]:
		OS.kill(p)
	print("background_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILURE(S)" % _fails))
	quit(0 if _fails == 0 else 1)


# One held to its own memory is in a group of its own with a limit, under the number it was started with.
func _within() -> void:
	if OS.execute("systemd-run", PackedStringArray(["--user", "--scope", "-q", "--collect", "true"])) != 0:
		print("  (no systemd of this person's here: nothing is held)")
		return
	var run := Background.within(PackedStringArray(["sleep", "20"]))
	var pid := OS.create_process(run[0], run.slice(1))
	await create_timer(0.8).timeout
	var limit := func(of: int) -> String:
		var group := "".join(Background.told("/proc/%d/cgroup" % of)).get_slice("::", 1)
		return "".join(Background.told("/sys/fs/cgroup%s/memory.max" % group))
	_ok("".join(Background.told("/proc/%d/comm" % pid)) == "sleep" and String(limit.call(pid)).is_valid_int(),
		"held to its own memory, under its own number (%s)" % limit.call(pid))
	_ok(limit.call(OS.get_process_id()) != limit.call(pid), "THE CONTROL: this one is not")
	OS.kill(pid)


func _stat(pid: int) -> PackedStringArray:
	return "\n".join(Background.told("/proc/%d/stat" % pid)).get_slice(") ", 1).split(" ")


func _nice(pid: int) -> int:
	var s := _stat(pid)
	return int(s[16]) if s.size() > 16 else 99


func _below(pid: int) -> Array:
	return Array(DirAccess.get_directories_at("/proc")).filter(func(d: String) -> bool:
		return d.is_valid_int() and _stat(int(d)).size() > 16 and int(_stat(int(d))[1]) == pid).map(func(d: String) -> int: return int(d))


func _may(own: int) -> bool:
	for line in Background.told("/proc/self/limits"):
		if line.begins_with("Max nice priority"):
			var most := line.trim_prefix("Max nice priority").strip_edges().get_slice(" ", 0)
			return most == "unlimited" or int(most) >= 20 - own
	return false
