extends "res://tests/check_case.gd"

## successor_check - a fresh Ghost Notes taking up the place of the one before ([Successor]), both halves by the files they speak
## by:
##
##   godot --headless --path . --script tests/app/successor_check.gd
##
## - The fresh one says it is ready once what was open is open, shows only when the place is handed to it (control: never before),
##   and begins what a writing session begins only when the other has said it is gone.
## - A test's launch that takes over still writes nothing of the author's.
## - The one before says it is gone only where it handed over.
##
## Two real ones, on a display and a copy of the data of their own: tests/app/successor_probe.sh.

var _took := 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var dir := OS.get_temp_dir().path_join("ghost_successor_check_%d" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	var settings := root.get_node("Settings")
	settings.set("successor", dir)
	var state := {"pid": OS.get_process_id(), "note": "", "t": 0.0, "timed": false, "playing": false, "at": [0, 0],
		"size": [640, 400],
		"mode": 0, "scroll": 0}
	Files.write_json(dir.path_join("state"), state)
	var fresh: Node = (load("res://src/app/successor.gd") as GDScript).new()
	fresh.set("main", Node.new())
	fresh.set("taken", func() -> void: _took += 1)
	root.add_child(fresh)
	_ok(not FileAccess.file_exists(dir.path_join("ready")), "CONTROL: not ready as it starts")
	_ok(await _comes(dir.path_join("ready")), "it says it is ready")
	for i in 20:
		await process_frame
	_ok(not FileAccess.file_exists(dir.path_join("up")), "CONTROL: it does not show before the place is its")
	Files.write_json(dir.path_join("go"), state)
	_ok(await _comes(dir.path_join("up")), "told to, it shows")
	_ok(_took == 0, "...and begins nothing while the other is still there")
	Files.write_text(dir.path_join("gone"), "gone")
	var until := Time.get_ticks_msec() + 5000
	while _took == 0 and Time.get_ticks_msec() < until:
		await process_frame
	_ok(_took == 1, "the other gone, it begins to write (%d)" % _took)
	_ok(bool(settings.call("is_read_only")), "a test's launch stays read-only all the same")
	_ok(not DirAccess.dir_exists_absolute(dir), "the folder they spoke by is taken away")
	var script: GDScript = fresh.get_script()
	script.call("left")
	_ok(not DirAccess.dir_exists_absolute(dir), "one that handed nothing over says nothing")
	(fresh.get("main") as Node).free()
	fresh.free()
	quit(0 if _fails == 0 else 1)


## Whether file [param path] is there within five seconds.
func _comes(path: String) -> bool:
	var until := Time.get_ticks_msec() + 5000
	while Time.get_ticks_msec() < until:
		if FileAccess.file_exists(path):
			return true
		await process_frame
	return false
