extends SceneTree

## file_watch_check - a file changing on the disk is noticed in one place ([FileWatch]). No renderer.
##
##   godot --headless --path . --script res://tests/platform/file_watch_check.gd
##
## - A watcher is told once when its file changes, when a file not there yet is made, and when it is removed; a file left alone
##   tells nobody (looked at again and again).
## - Two watchers of one file are each told; one that stops watching is not; one that is freed is dropped, and a file nobody
##   watches any more is no longer looked at.
## - The same watcher asking twice is told once.
## Control: a change made while nobody watches is not told to a watcher that comes after it.
##
## Writes only under the repo's dist/ (a scratch folder, removed at the end).

var _fails := 0


func _ok(cond: bool, what: String) -> void:
	if cond:
		print("  ok   ", what)
	else:
		_fails += 1
		print("  FAIL ", what)


class Watcher extends RefCounted:
	var told: Array = []

	func on(path: String) -> void:
		told.append(path)


func _initialize() -> void:
	print("file_watch_check")
	var root := ProjectSettings.globalize_path("res://dist/file_watch_check")
	DirAccess.make_dir_recursive_absolute(root)
	var a := root.path_join("a.txt")
	var b := root.path_join("b.txt")
	Files.write_text(a, "one")
	DirAccess.remove_absolute(b)

	var w1 := Watcher.new()
	var w2 := Watcher.new()
	FileWatch.watch(a, w1, w1.on)
	FileWatch.watch(a, w1, w1.on)
	FileWatch.watch(a, w2, w2.on)
	FileWatch.watch(b, w1, w1.on)
	FileWatch.look()
	FileWatch.look()
	_ok(w1.told.is_empty() and w2.told.is_empty(), "a file left alone tells nobody")

	_touch(a, "two")
	FileWatch.look()
	_ok(w1.told.count(a) == 1 and w2.told.count(a) == 1, "both watchers are told once of a change (%s, %s)" % [w1.told, w2.told])
	FileWatch.look()
	_ok(w1.told.count(a) == 1, "looked at again, nothing new is told")

	Files.write_text(b, "made")
	FileWatch.look()
	_ok(w1.told.count(b) == 1, "a file made where there was none is told")
	DirAccess.remove_absolute(b)
	FileWatch.look()
	_ok(w1.told.count(b) == 2, "a file removed is told")

	FileWatch.unwatch(a, w2)
	_touch(a, "three")
	FileWatch.look()
	_ok(w1.told.count(a) == 2 and w2.told.count(a) == 1, "one that stopped watching is not told")

	w1 = null
	w2 = null
	FileWatch.look()
	_ok(FileWatch.count() == 0, "freed watchers are dropped and their files no longer looked at (%d left)" % FileWatch.count())

	# control: a change before anyone watches is not told to the one who comes after
	_touch(a, "four")
	var w3 := Watcher.new()
	FileWatch.watch(a, w3, w3.on)
	FileWatch.look()
	_ok(w3.told.is_empty(), "control: a change made before watching was told")
	FileWatch.unwatch("", w3)

	DirAccess.remove_absolute(a)
	DirAccess.remove_absolute(root)
	print("file_watch_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## [param path] written again with a modified time later than the one it had (the disk's times are whole seconds).
func _touch(path: String, text: String) -> void:
	var was := FileWatch.stamp(path)
	while FileWatch.stamp(path) == was:
		OS.delay_msec(250)
		Files.write_text(path, text)
