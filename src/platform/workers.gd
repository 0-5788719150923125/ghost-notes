extends RefCounted
class_name Workers

## Workers - A WORKER IS NEVER WAITED FOR AS ITS OWNER IS FREED: a task its owner lets go of is handed here instead
## ([method release]) and waited for at a safe moment. Work the app goes on drawing through is run by [method away], which hands
## back its answer.
##
## Use: an object that starts a task and may go before it ends releases it from its `NOTIFICATION_PREDELETE`, never
## `wait_for_task_completion` there. The task must write only into what it captured (a box), never into its owner. Before the
## process quits, [method settle] waits for what is left (`Boot` calls it on close; a test's own settle reaches it through
## [PropStudio]).
##
## Why: an object can be freed while the engine holds GDScript's own lock (its last reference dropped as a coroutine's stack is
## cleared). A worker that makes or frees any script object then waits for that lock, and the main thread waits for the worker:
## the app stops. A task whose lambda reads `self` holds its owner, so the owner never goes before that task is waited for. A
## worker asking the rendering server for an answer (a mesh's arrays) waits for the app's thread to flush its queue, so the app's
## thread waiting for a task that may still be running waits with [method wait], which flushes it meanwhile - never with
## `wait_for_task_completion` alone, which then never returns.
##
## An [method away] still awaited as the process quits is never resumed ([method settle] waits for its task, but no frame comes
## after): its coroutine keeps its scripts alive past the engine's end. Work read ahead that nobody awaits is [method release]d.

static var _released: Array[int] = []
## Whether the process is quitting ([method settle] has begun): a long task checks it between its pieces and gives up, so the
## app is never held open by work nobody will see.
static var quitting := false
static var _awaited := {}     # tasks an [method away] is awaiting, each waited for once: by it, or by [method settle] first


## [param make] run on a worker as [param name] while the frames go on, its answer handed back once it is done (`await` it), or
## [param none] where it failed. Should the process quit first, [method settle] waits for it.
static func away(make: Callable, name := "", none: Variant = null) -> Variant:
	var out := [none]
	var task := WorkerThreadPool.add_task(func() -> void: out[0] = make.call(), false, name)
	WorkWatch.moved()
	await until(task)
	WorkWatch.moved()
	return out[0]


## Task [param task] done, the frames going on meanwhile (`await` it), and reclaimed. Should the process quit first, [method
## settle] waits for it.
static func until(task: int) -> void:
	_awaited[task] = true
	var tree := Engine.get_main_loop() as SceneTree
	# (waited for already, and forgotten, where settle took it: a task waited for is gone and may not be asked after)
	while _awaited.has(task) and not WorkerThreadPool.is_task_completed(task):
		await tree.process_frame
	if _awaited.erase(task):
		WorkerThreadPool.wait_for_task_completion(task)


## Task [param task] its owner will not wait for: kept until it is done, and those already done reclaimed now (no wait).
static func release(task: int) -> void:
	if task < 0:
		return
	_released.append(task)
	reclaim()


## The released tasks that are done reclaimed, waiting for none still running.
static func reclaim() -> void:
	var left: Array[int] = []
	for t in _released:
		if WorkerThreadPool.is_task_completed(t):
			WorkerThreadPool.wait_for_task_completion(t)
		else:
			left.append(t)
	_released = left


## Every released or awaited task waited for: before the process quits, never as an object is freed. [param most_ms] bounds it
## for a process about to be killed outright, whose files are each put in place whole ([method Files.write_with]): false where
## some were still at work then.
static func settle(most_ms := -1) -> bool:
	quitting = true
	if most_ms >= 0:
		var until_ms := Time.get_ticks_msec() + most_ms
		for t: int in _released + Array(_awaited.keys(), TYPE_INT, &"", null):
			while not WorkerThreadPool.is_task_completed(t):
				if Time.get_ticks_msec() >= until_ms:
					return false
				RenderingServer.force_sync()
				OS.delay_usec(1000)
	for t in _released:
		wait(t)
	for t: int in _awaited.keys():
		wait(t)
	_released.clear()
	_awaited.clear()
	return true


## What workers ask of the rendering server answered for [param ms] of this frame, as it is asked: otherwise each answer waits for
## the next frame, and a build that asks for thousands takes minutes. The app's thread's to call, each frame while something it
## shows is being built.
static func serve(ms := 6.0) -> void:
	var until_us := Time.get_ticks_usec() + int(ms * 1000.0)
	while Time.get_ticks_usec() < until_us:
		RenderingServer.force_sync()
		OS.delay_usec(50)


## Task [param task] waited for on the app's thread, the rendering server's queue flushed until it is done.
static func wait(task: int) -> void:
	while not WorkerThreadPool.is_task_completed(task):
		RenderingServer.force_sync()
		OS.delay_usec(1000)
	WorkerThreadPool.wait_for_task_completion(task)
