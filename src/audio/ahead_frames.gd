extends RefCounted
class_name AheadFrames

## AheadFrames - what a bed renders ahead and hands out in order ([SongBed], [ChorusBed]): a block of frames made on a worker
## while the bed is asked for none ([method start]), taken in once done ([method collect]), and whatever a mix lacks made at once
## ([method fill]). The bed hands its job's copies and the pure function that renders one (`(job) -> [left, right]`); the worker
## holds only those and its box, so it is let go, never waited for, as its bed is freed ([method release]).
##
## ITS WORK IS HIGH PRIORITY: the pool gives the rest (a city being built, pictures read) a few threads between them, and a
## stretch queued behind those comes back after its moment, unheard.
##
## Test: tests/audio/ahead_frames_unit.gd.

## Frames made and not yet handed out, from [member at].
var left := PackedFloat32Array()
var right := PackedFloat32Array()
var at := 0
## Frames made so far, from the bed's first.
var done := 0
var _task := -1
var _box := {}


## How many frames are made and not yet handed out.
func held() -> int:
	return left.size() - at


## [param n] frames handed out: what is behind let go now and then.
func handed(n: int) -> void:
	at += n
	if at >= 8192:
		left = left.slice(at)
		right = right.slice(at)
		at = 0


## A block of [param n] frames from those made so far begun on a worker, where none is under way and fewer are held: [param
## job_of] (`(from, n) -> Dictionary`, copies only) is what it is made from, [param made] (`(job) -> Array`, pure) makes it.
func start(n: int, job_of: Callable, made: Callable) -> void:
	collect(false)
	if _task >= 0 or held() >= n:
		return
	var job: Dictionary = job_of.call(done, n)
	var box := {}
	_box = box
	_task = WorkerThreadPool.add_task(func() -> void: box["out"] = made.call(job), true, "a bed ahead")


## The worker's block taken in once it is done ([param wait]: waited for).
func collect(wait: bool) -> void:
	if _task < 0 or (not wait and not WorkerThreadPool.is_task_completed(_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	var got: Array = _box.get("out", [PackedFloat32Array(), PackedFloat32Array()])
	_box = {}
	left.append_array(got[0])
	right.append_array(got[1])
	done += (got[0] as PackedFloat32Array).size()


## At least [param n] frames held: the worker's taken in, and what is still short made now ([method start]'s arguments).
func fill(n: int, job_of: Callable, made: Callable) -> void:
	if held() < n:
		collect(true)
	var short := n - held()
	if short > 0:
		var got: Array = made.call(job_of.call(done, short))
		left.append_array(got[0])
		right.append_array(got[1])
		done += short


## The worker let go, never waited for ([method Workers.release]).
func release() -> void:
	Workers.release(_task)
	_task = -1
