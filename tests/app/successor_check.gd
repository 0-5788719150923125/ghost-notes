extends "res://tests/check_case.gd"

## successor_check - a fresh Ghost Notes taking up the place of the one before ([Successor]), both halves by the files they speak
## by:
##
##   godot --headless --path . --script tests/app/successor_check.gd
##
## - The fresh one says it is ready once what was open is open, shows only when the place is handed to it (control: never before),
##   and begins what a writing session begins only when the other has said it is gone.
## - A test's launch that takes over still writes nothing of the author's.
## - Asked for before the note's show was up, it is ready only once that stands.
## - The one before says it is gone only where it handed over.
## - The one before leaves the fresh one running as it goes (control: one it did not hand over to is ended with it).
## - One asked for while an export is made begins once that is over, and one getting ready as an export begins is let go
##   (control: with none being made it begins at once).
## - One is begun only where there is memory for a second show, and let go where the machine runs short (control: with room it
##   begins, and goes on).
##
## Two real ones, on a display and a copy of the data of their own: tests/app/out_of_sight_probe.sh.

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
	_ok(not OS.is_process_running(_left_by("getting")), "CONTROL: one still getting ready is ended as the one before closes")
	await _late_show(settings)
	var kept := _left_by("showing")
	_ok(OS.is_process_running(kept), "one that shows goes on as the one before closes")
	OS.kill(kept)
	_beside_an_export(settings)
	_short_of_memory()
	quit(0 if _fails == 0 else 1)


## Asked for before the note's show was up: not ready while nothing has come of it, nor while it is being made, and then it is.
func _late_show(settings: Node) -> void:
	var dir := OS.get_temp_dir().path_join("ghost_successor_check_%d_late" % OS.get_process_id())
	DirAccess.make_dir_recursive_absolute(dir)
	settings.set("successor", dir)
	Files.write_json(dir.path_join("state"), {"pid": OS.get_process_id(), "note": "/a/note.md", "t": 0.0, "timed": false})
	var show := {"length": 0.0, "held": PackedStringArray()}
	var spectrum := root.get_node("Spectrum")
	var by := Node.new()
	spectrum.call("conduct", by, {"length": func() -> float: return show["length"],
		"held": func() -> PackedStringArray: return show["held"], "position": func() -> float: return 0.0})
	var fresh: Node = (load("res://src/app/successor.gd") as GDScript).new()
	fresh.set("main", Node.new())
	root.add_child(fresh)
	await create_timer(4.0).timeout
	_ok(not FileAccess.file_exists(dir.path_join("ready")), "asked for before its show was up, it waits for one to come")
	show["length"] = 60.0
	show["held"] = PackedStringArray(["the city"])
	await create_timer(3.5).timeout
	_ok(not FileAccess.file_exists(dir.path_join("ready")), "...and while that is made")
	show["held"] = PackedStringArray()
	_ok(await _comes(dir.path_join("ready"), 12.0), "...and is ready once it stands")
	spectrum.call("release_conductor", by)
	(fresh.get("main") as Node).free()
	fresh.free()
	by.free()
	settings.set("successor", "")
	Files.remove_tree(dir)


## Whether file [param path] is there within [param most] seconds.
func _comes(path: String, most := 8.0) -> bool:
	var until := Time.get_ticks_msec() + int(most * 1000.0)
	while Time.get_ticks_msec() < until:
		if FileAccess.file_exists(path):
			return true
		await process_frame
	return false


## The process of a stand-in for a fresh one, as the one before leaves with it at [param step], its window told to be up.
func _left_by(step: String) -> int:
	var stub := GDScript.new()
	stub.source_code = "extends Node\nfunc _shutdown() -> void:\n\tpass\n"
	stub.reload()
	var dir := OS.get_temp_dir().path_join("ghost_successor_check_%d_%s" % [OS.get_process_id(), step])
	DirAccess.make_dir_recursive_absolute(dir)
	Files.write_text(dir.path_join("up"), "up")
	var settings := root.get_node("Settings")
	settings.set("successor", "")
	var before: Node = (load("res://src/app/successor.gd") as GDScript).new()
	before.set("main", stub.new())
	root.add_child(before)
	var pid := OS.create_process("sleep", ["30"])
	before.set("_pid", pid)
	before.set("_dir", dir)
	before.set("_step", step)
	before.call("_lead")
	(before.get("main") as Node).free()
	before.free()
	OS.delay_msec(200)
	Files.remove_tree(dir)
	return pid


func _beside_an_export(settings: Node) -> void:
	settings.set("successor", "")
	var stub := GDScript.new()
	stub.source_code = "extends Node\nfunc _say_for_a_moment(_text: String) -> void:\n\tpass\n"
	stub.reload()
	var one: Node = (load("res://src/app/successor.gd") as GDScript).new()
	one.set("main", stub.new())
	var made := {"export": true, "asked": 0}
	one.set("exporting", func() -> bool: return made["export"])
	root.add_child(one)
	var ask := func() -> void: made["asked"] += 1
	_ok(one.call("_put_off", ask), "asked for under an export, it waits")
	one.call("_take_up_later")
	_ok(made["asked"] == 0, "...for as long as that is made")
	made["export"] = false
	one.call("_take_up_later")
	one.call("_take_up_later")
	_ok(made["asked"] == 1, "...and begins once, when it is over (%d)" % made["asked"])
	_ok(not one.call("_put_off", ask), "CONTROL: with no export it begins at once")
	made["export"] = true
	var pid := OS.create_process("sleep", ["30"])
	one.set("_pid", pid)
	one.set("_step", "getting")
	one.call("_lead")
	OS.delay_msec(200)
	_ok(not OS.is_process_running(pid) and String(one.get("_step")).is_empty(), "one getting ready as an export begins is let go")
	(one.get("main") as Node).free()
	one.free()


## Two shows stand at once while one is taken up: with no room for a second as large it waits, and one that runs the machine short
## is let go.
func _short_of_memory() -> void:
	var stub := GDScript.new()
	stub.source_code = "extends Node\nvar said := []\nfunc _say_for_a_moment(text: String) -> void:\n\tsaid.append(text)\n"
	stub.reload()
	var one: Node = (load("res://src/app/successor.gd") as GDScript).new()
	var main: Node = stub.new()
	one.set("main", main)
	var machine := {"free": 6.0, "asked": 0}
	one.set("exporting", func() -> bool: return false)
	one.set("room", func() -> float: return machine["free"])
	one.set("holds", func() -> float: return 5.0)
	root.add_child(one)
	var ask := func() -> void: machine["asked"] += 1
	_ok(one.call("_put_off", ask) and (main.get("said") as Array).size() == 1,
		"with no memory for a second show it waits, and says so: %s" % [main.get("said")])
	one.call("_take_up_later")
	_ok(machine["asked"] == 0, "...for as long as there is none")
	machine["free"] = 12.0
	one.call("_take_up_later")
	_ok(machine["asked"] == 1 and not one.call("_put_off", ask),
		"...and begins once there is; CONTROL: with room it begins at once")
	var pid := OS.create_process("sleep", ["30"])
	one.set("_pid", pid)
	one.set("_step", "getting")
	one.set("_from", "/nowhere")
	one.call("_lead")
	_ok(OS.is_process_running(pid), "CONTROL: with room one getting ready goes on")
	one.set("_pid", pid)
	one.set("_step", "getting")
	machine["free"] = 1.0
	one.call("_lead")
	OS.delay_msec(200)
	_ok(not OS.is_process_running(pid) and String(one.get("_step")).is_empty(), "one that runs the machine short is let go")
	machine["free"] = 10.0
	_ok(not String(one.call("_short")).is_empty(), "...and more is asked for the next time")
	(one.get("main") as Node).free()
	one.free()
