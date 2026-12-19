extends RefCounted
class_name ScriptsAhead

## ScriptsAhead - the scripts the app opens by path compiled before they are asked for, on one of the engine's loader threads, so
## opening a note does not compile them on the app's thread.
##
## One at a time, in the order asked: the engine compiles one script at a time however many are requested, and a `load()` on the
## app's thread waits for every one already begun, so a queue of them begun at once holds up whoever opens a note early for all of
## it. What is wanted now goes to the front ([method first]), and is polled for ([method are_done]) while the frames go on.
##
## Use: [method ask] for what may be opened, then [method first] and [method are_done] for what is about to be. A script that does
## not compile is done: the engine has said why, and whoever loads it says what it goes without.

static var _queue: Array[String] = []
static var _now := ""
static var _going := false
static var _held: Array[Resource] = []


## Scripts [param paths] compiled when their turn comes, after those asked for already.
static func ask(paths: Array[String]) -> void:
	for path in paths:
		if path != _now and not _queue.has(path) and not ResourceLoader.has_cached(path):
			_queue.append(path)
	if not _going:
		_go()


## Scripts [param paths] next, before all that waits.
static func first(paths: Array[String]) -> void:
	var ahead: Array[String] = []
	for path in paths:
		if path != _now and not ahead.has(path) and not ResourceLoader.has_cached(path):
			ahead.append(path)
	for path in _queue:
		if not ahead.has(path):
			ahead.append(path)
	_queue = ahead
	if not _going:
		_go()


## Whether none of [param paths] is still waiting or being compiled.
static func are_done(paths: Array[String]) -> bool:
	for path in paths:
		if path == _now or _queue.has(path):
			return false
	return true


## Whether every script asked for is compiled.
static func idle() -> bool:
	return not _going


static func _go() -> void:
	_going = true
	var tree := Engine.get_main_loop() as SceneTree
	while not _queue.is_empty():
		_now = _queue.pop_front()
		if not ResourceLoader.has_cached(_now) and ResourceLoader.load_threaded_request(_now) == OK:
			while ResourceLoader.load_threaded_get_status(_now) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				await tree.process_frame
			# (taken and held: one left with the loader, or let go, is still in use as the app ends)
			_held.append(ResourceLoader.load_threaded_get(_now))
	_now = ""
	_going = false
