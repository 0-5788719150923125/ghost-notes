extends "res://tests/check_case.gd"

## file_watch_check - a file changing on the disk is noticed in one place ([FileWatch]). No renderer.
##
##   godot --headless --path . --script res://tests/platform/file_watch_check.gd
##
## - A watcher is told once when its file changes, when a file not there yet is made, and when it is removed; a file left alone
##   tells nobody (looked at again and again).
## - Two watchers of one file are each told; one that stops watching is not; one that is freed is dropped, and a file nobody
##   watches any more is no longer looked at.
## - The same watcher asking twice is told once.
## - A change in the same second as the last (the disk's times are whole seconds): told at once where its size moved; where it did
##   not, told once that second has settled, and no more after (the control: not told before it settles).
## Control: a change made while nobody watches is not told to a watcher that comes after it.
##
## Writes only under the repo's dist/ (a scratch folder, removed at the end).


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
	Files.remove(b)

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
	Files.remove(b)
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

	_same_second(a)
	Files.remove_tree(root)
	print("file_watch_check: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## Changes to [param path] within one second: one that moves its size, then one that does not.
func _same_second(path: String) -> void:
	# begun just after a second turns, so the writes (a few milliseconds) share it
	while fmod(Time.get_unix_time_from_system(), 1.0) > 0.3:
		OS.delay_msec(20)
	Files.write_text(path, "first")
	var w := Watcher.new()
	FileWatch.watch(path, w, w.on)
	var mt := FileAccess.get_modified_time(path)
	Files.write_text(path, "second words")
	FileWatch.look()
	_ok(w.told.size() == 1, "a change in the same second whose size moved is told at once (%s)" % [w.told])
	Files.write_text(path, "third words!")
	FileWatch.look()
	if FileAccess.get_modified_time(path) != mt:
		print("  the writes crossed a second: the settling is not exercised")
		FileWatch.unwatch("", w)
		return
	_ok(w.told.size() == 1, "THE CONTROL: one of the same size in that second is not told yet")
	var waited := 0
	while w.told.size() == 1 and waited < 5000:
		OS.delay_msec(100)
		waited += 100
		FileWatch.look()
	_ok(w.told.size() == 2, "...and is told once that second has settled (%d ms)" % waited)
	OS.delay_msec(300)
	FileWatch.look()
	_ok(w.told.size() == 2, "settled, it is told no more")
	FileWatch.unwatch("", w)


## [param path] written again with a modified time later than the one it had (the disk's times are whole seconds).
func _touch(path: String, text: String) -> void:
	var was := FileAccess.get_modified_time(path)
	while FileAccess.get_modified_time(path) == was:
		OS.delay_msec(250)
		Files.write_text(path, text)
