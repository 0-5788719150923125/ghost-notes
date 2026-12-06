extends RefCounted
class_name WorkWatch

## WorkWatch - the one place work beginning or ending is told: a child process started or found ended ([Subprocess]), a task
## run away from the app's thread begun or done ([Workers]), an agent's job asked for, cancelled or ended ([AgentJobs]). Whoever
## shows what is being made asks to be told ([method follow]) and looks again then, never on a timer of its own. Told from any
## thread ([method moved]); its followers are called on the app's thread, once a frame at most, and one that is freed is
## dropped.
##
## Test: tests/platform/work_watch_unit.gd.

static var _told: Array[Callable] = []
static var _moved := false
static var _lock := Mutex.new()
static var _hooked := false


## [param on_change] called at the frame after work begins or ends, for as long as its object lives.
static func follow(on_change: Callable) -> void:
	if not _told.has(on_change):
		_told.append(on_change)
	_hook()


## Work began or ended: the followers are told at the next frame. Safe from any thread.
static func moved() -> void:
	_lock.lock()
	_moved = true
	_lock.unlock()


## The followers told, where work began or ended since they were last: once a frame, from the main loop.
static func tell() -> void:
	_lock.lock()
	var was := _moved
	_moved = false
	_lock.unlock()
	if not was:
		return
	_told = _told.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in _told.duplicate():
		c.call()


static func _hook() -> void:
	if _hooked:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_hooked = true
	tree.process_frame.connect(tell)
