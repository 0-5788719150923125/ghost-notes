extends RefCounted
class_name Workers

## Workers - A WORKER IS NEVER WAITED FOR AS ITS OWNER IS FREED: a task its owner lets go of is handed here instead
## ([method release]) and waited for at a safe moment.
##
## Use: an object that starts a task and may go before it ends releases it from its `NOTIFICATION_PREDELETE`, never
## `wait_for_task_completion` there. The task must write only into what it captured (a box), never into its owner. Before the
## process quits, [method settle] waits for what is left (`Boot` calls it on close; a test's own settle reaches it through
## [PropStudio]).
##
## Why: an object can be freed while the engine holds GDScript's own lock (its last reference dropped as a coroutine's stack is
## cleared). A worker that makes or frees any script object then waits for that lock, and the main thread waits for the worker:
## the app stops. A task whose lambda reads `self` holds its owner, so the owner never goes before that task is waited for.

static var _released: Array[int] = []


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


## Every released task waited for: before the process quits, never as an object is freed.
static func settle() -> void:
	for t in _released:
		WorkerThreadPool.wait_for_task_completion(t)
	_released.clear()
