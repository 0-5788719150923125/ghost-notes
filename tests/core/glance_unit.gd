extends "res://tests/unit_ok_case.gd"

## glance_unit - one look at how things stand ([Glance]): each thing asked is worked out once while it is open, and again by the
## next.
##
##   a unit of tests/core/core_units_check.gd (`-- --only=glance_unit`)
##
## - Open, a thing is worked out once however often it is asked, and another thing is its own; closed and opened again, it is as
##   it was found.
## - With none open it is worked out each time (the control), and a new look works it out again.
## - A worker asking while one is open works its own out.

var _made := 0


# A held file's stamp is asked of the disk once a look, and again once this process has written.
func _files() -> void:
	var path := "user://glance_unit.txt"
	Files.write_text(path, "one")
	var read := func(p: String) -> String:
		_made += 1
		return FileAccess.get_file_as_string(p)
	var was := _made
	Files.held(path, read)
	Files.held(path, read)
	_ok(_made == was + 2, "CONTROL: a file written just now is read each time")
	var look := Glance.new()
	look.open()
	_ok(Files.held(path, read) == "one" and Files.held(path, read) == "one" and _made == was + 3, "in one look it is asked once")
	Files.write_text(path, "two")
	_ok(Files.held(path, read) == "two", "written while the look is open, it is as it is now")
	look.close()
	Files.remove(path)


func _initialize() -> void:
	var make := func() -> int:
		_made += 1
		return _made
	_ok(int(Glance.once(["a"], make)) == 1 and int(Glance.once(["a"], make)) == 2,
		"CONTROL: with none open it is worked out each time")
	var look := Glance.new()
	look.open()
	_ok(int(Glance.once(["a"], make)) == 3 and int(Glance.once(["a"], make)) == 3, "open, it is worked out once")
	_ok(int(Glance.once(["b"], make)) == 4, "another thing is its own")
	var box := []
	var task := WorkerThreadPool.add_task(func() -> void: box.append(Glance.once(["a"], func() -> int: return -1)))
	WorkerThreadPool.wait_for_task_completion(task)
	_ok(box == [-1], "a worker works its own out (%s)" % str(box))
	look.close()
	_ok(int(Glance.once(["a"], make)) == 5, "closed, it is worked out again")
	look.open()
	_ok(int(Glance.once(["a"], make)) == 3, "opened again, it is as it was found")
	look.close()
	var next := Glance.new()
	next.open()
	_ok(int(Glance.once(["a"], make)) == 6, "a new look works it out again")
	next.close()
	_files()
	print("glance_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ok"))
	quit(1 if _fails > 0 else 0)
