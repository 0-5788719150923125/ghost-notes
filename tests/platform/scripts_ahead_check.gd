extends "res://tests/check_case.gd"

## scripts_ahead_check - scripts compiled before they are asked for ([ScriptsAhead]), on scripts made here.
##
## - What is asked for is compiled in the order asked, while the frames go on; what is wanted first goes before all that waits
##   (CONTROL: not wanted first, the last asked for is the last compiled).
## - Nothing is said to be done that is not, and a script that does not compile is done, not waited for for ever.
##
##   godot --headless --path . --script tests/platform/scripts_ahead_check.gd
##   script errors: 1

const DIR := "user://scripts_ahead_test"
const MANY := 6


func _init() -> void:
	_run.call_deferred()


func _made(set_of: String) -> Array[String]:
	var out: Array[String] = []
	for i in MANY:
		var path := "%s/%s_%d.gd" % [DIR, set_of, i]
		Files.write_text(path, "extends RefCounted\nconst N := %d\n" % i)
		out.append(path)
	return out


## The order [param paths] were compiled in, once all are done: read off what was kept, for many may be done in one frame.
func _order(paths: Array[String]) -> Array[String]:
	for frame in 2000:
		if ScriptsAhead.are_done(paths):
			break
		await process_frame
	return _compiled(paths)


func _compiled(paths: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for script in ScriptsAhead._held:
		if script != null and paths.has(script.resource_path):
			out.append(script.resource_path)
	return out


func _run() -> void:
	Files.remove_tree(DIR)
	var asked := _made("asked")
	ScriptsAhead.ask(asked)
	var said := asked.filter(func(path: String) -> bool: return ScriptsAhead.are_done([path] as Array[String]))
	_ok(said.all(func(path: String) -> bool: return ResourceLoader.has_cached(path)), "none is said to be done that is not")
	var order := await _order(asked)
	_ok(order == asked and ResourceLoader.has_cached(asked[MANY - 1]), "CONTROL: compiled in the order asked, the last one last")

	var wanted := _made("wanted")
	ScriptsAhead.ask(wanted)
	var begun := _compiled(wanted).size() + 1
	ScriptsAhead.first([wanted[MANY - 1]] as Array[String])
	order = await _order(wanted)
	# (what was begun already goes before it)
	_ok(order.size() == MANY and order.find(wanted[MANY - 1]) <= begun,
		"one wanted now goes before all that waits (done number %d of %d)"
		% [order.find(wanted[MANY - 1]) + 1, MANY])

	var broken: Array[String] = [DIR + "/broken.gd"]
	Files.write_text(broken[0], "extends RefCounted\nfunc f() -> void:\n\treturn nothing_here\n")
	ScriptsAhead.ask(broken)
	await _order(broken)
	_ok(ScriptsAhead.are_done(broken), "one that does not compile is done, not waited for")
	Files.remove_tree(DIR)
	print("scripts_ahead_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
