extends RefCounted
class_name FileWatch

## FileWatch - the one place a file changing on the disk is noticed. Whoever needs to know asks to be told ([method watch]) and is
## called back once the file changes, is made, or is removed (a folder: once an entry in it comes, goes or is renamed); the disk
## is looked at for every watched file together, at most once each [constant EVERY] seconds, on the main loop's frame - never by a
## format's or a card's own frame, and never by re-reading the file to compare it. A change in the same second as the last is told
## by the size or the count of entries it moved, or else as that second settles ([constant FRESH_S]). A watcher that is freed is
## dropped.
##
## Test: tests/platform/file_watch_check.gd.

## How often the watched files are looked at (seconds).
const EVERY := 1.0
## How long after its modified time a file or folder may still change unseen by that time alone (the disk's times are whole
## seconds): a stamp taken within it holds the size or the count of entries too, and its watchers are told once more as it
## settles.
const FRESH_S := 2.0

static var _watched := {}         # absolute path -> {stamp: String, subs: [{owner: WeakRef, call: Callable}]}
static var _hooked := false
static var _next_ms := 0


## [param on_change] (`func(path: String) -> void`) called whenever the file at [param path] changes from now, for as long as
## [param owner] lives (or until [method unwatch]). The file need not be there yet.
static func watch(path: String, owner: Object, on_change: Callable) -> void:
	if path.is_empty() or owner == null:
		return
	var key := ProjectSettings.globalize_path(path)
	if not _watched.has(key):
		_watched[key] = {"stamp": stamp(key), "subs": []}
	var subs: Array = (_watched[key] as Dictionary)["subs"]
	for s: Variant in subs:
		if (s["owner"] as WeakRef).get_ref() == owner and (s["call"] as Callable) == on_change:
			return
	subs.append({"owner": weakref(owner), "call": on_change})
	_hook()


## [param owner] no longer told of [param path] ("" for every file it watches).
static func unwatch(path: String, owner: Object) -> void:
	var keys := _watched.keys() if path.is_empty() else [ProjectSettings.globalize_path(path)]
	for key: Variant in keys:
		if not _watched.has(key):
			continue
		var subs: Array = (_watched[key] as Dictionary)["subs"]
		_watched[key]["subs"] = subs.filter(func(s: Dictionary) -> bool: return (s["owner"] as WeakRef).get_ref() != owner)
		if (_watched[key]["subs"] as Array).is_empty():
			_watched.erase(key)


## What a watcher keeps to tell a change to the file or folder at [param path] by: when it last changed (its modified time), and
## while that time is fresh ([constant FRESH_S]) its size, or a folder's count of entries, too. "" where there is none.
static func stamp(path: String) -> String:
	if path.is_empty():
		return ""
	var folder := DirAccess.dir_exists_absolute(path)
	if not folder and not FileAccess.file_exists(path):
		return ""
	var mt := FileAccess.get_modified_time(path)
	if Time.get_unix_time_from_system() - float(mt) >= FRESH_S:
		return str(mt)
	var n := DirAccess.get_files_at(path).size() + DirAccess.get_directories_at(path).size() if folder \
		else FileAccess.get_size(path)
	return "%d|%d" % [mt, n]


## Every watched file looked at now, whatever the time: those changed tell their watchers. A test's, and the frame's once due.
static func look() -> void:
	for key: Variant in _watched.keys():
		if not _watched.has(key):
			continue
		var w: Dictionary = _watched[key]
		var subs: Array = (w["subs"] as Array).filter(func(s: Dictionary) -> bool: return (s["owner"] as WeakRef).get_ref() != null)
		if subs.is_empty():
			_watched.erase(key)
			continue
		w["subs"] = subs
		var now := stamp(key)
		if now == String(w["stamp"]):
			continue
		w["stamp"] = now
		for s: Variant in subs:
			(s["call"] as Callable).call(key)


## How many files are watched.
static func count() -> int:
	return _watched.size()


static func _hook() -> void:
	if _hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	tree.process_frame.connect(_on_frame)


static func _on_frame() -> void:
	var ms := Time.get_ticks_msec()
	if ms < _next_ms or _watched.is_empty():
		return
	_next_ms = ms + int(EVERY * 1000.0)
	look()
