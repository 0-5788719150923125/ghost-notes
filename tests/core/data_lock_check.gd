extends "res://tests/check_case.gd"

## data_lock_check - [Data] holds its lock across no script's load: a loader thread compiling a script whose `static var` reads
## its data waits for that lock under the engine's own script lock, so a reader loading a script while it held it would never
## return. No renderer.
##
##   godot --headless --path . --script tests/core/data_lock_check.gd
##
## A loader put before the engine's own is asked for every script loaded, and tries the lock from another thread each time, then
## leaves the script to the engine's. Held: a kind read with no schema handed, and the catalogs' scripts, each load with the lock
## free. CONTROL: a script loaded while this test holds the lock is seen to be. In a process of its own: a script already loaded
## is asked of no loader.


## Asked for each script loaded: whether [member Data._lock] could be taken from another thread then.
class Watch extends ResourceFormatLoader:
	var held := {}          # a script's path -> whether the lock was held as it was loaded

	func _get_recognized_extensions() -> PackedStringArray:
		return PackedStringArray(["gd"])

	func _handles_type(_type: StringName) -> bool:
		return true

	func _get_resource_type(_path: String) -> String:
		return ""

	func _load(path: String, _original: String, _threads: bool, _cache: int) -> Variant:
		var free := [false]
		var t := Thread.new()
		t.start(func() -> void:
			free[0] = Data._lock.try_lock()
			if free[0]:
				Data._lock.unlock())
		t.wait_to_finish()
		held[path] = not free[0]
		return ERR_SKIP


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	print("data_lock_check")
	var watch := Watch.new()
	ResourceLoader.add_resource_format_loader(watch, true)
	# (the kinds whose schema's script the boot has not loaded: only those ask a loader)
	var fresh := Data.KINDS.keys().filter(func(k: String) -> bool: return not ResourceLoader.has_cached(_schema(k)))
	_ok(fresh.size() >= 2, "two kinds at least have a schema not loaded yet (%s)" % ", ".join(PackedStringArray(fresh)))
	if fresh.size() < 2:
		quit(1)
		return
	var control := _schema(String(fresh[-1]))
	Data._lock.lock()
	load(control)
	Data._lock.unlock()
	_ok(watch.held.get(control) == true, "CONTROL: a script loaded under the lock is seen to be (%s)" % control)
	var kind := ""
	for k: String in fresh:
		if not ResourceLoader.has_cached(_schema(k)):
			kind = k
			break
	watch.held.clear()
	var rows := Data.read(kind, Data.keys(kind)[0]) if not kind.is_empty() else {}
	_ok(not rows.is_empty() and watch.held.get(_schema(kind)) == false, "a kind's schema is loaded with the lock free (%s)"
		% kind)
	var cats := Data.catalogs(true)
	var under := watch.held.keys().filter(func(p: String) -> bool: return watch.held[p])
	_ok(not (cats["fonts"] as Array).is_empty() and under.is_empty(),
		"and so is all a read and the catalogs load (%d loaded; under it: %s)"
			% [watch.held.size(), ", ".join(PackedStringArray(under))])
	ResourceLoader.remove_resource_format_loader(watch)
	quit(1 if _fails > 0 else 0)


## The script that holds kind [param kind]'s schema.
func _schema(kind: String) -> String:
	return String((Data.KINDS.get(kind, {}) as Dictionary).get("schema", ""))
