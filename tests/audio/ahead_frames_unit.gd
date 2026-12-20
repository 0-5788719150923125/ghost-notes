extends "res://tests/unit_ok_case.gd"

## ahead_frames_unit - a bed's frames rendered ahead ([AheadFrames]) come back while every other job in the pool is stuck: the
## pool filled with low priority work that holds until it is let go, a bed's stretch is made all the same; control: one queued as
## that work is waits for it.

const FRAMES := 64
const TRIES := 4000


static func _made(job: Dictionary) -> Array:
	var ear := PackedFloat32Array()
	ear.resize(int(job["n"]))
	return [ear, ear.duplicate()]


func _init() -> void:
	var gate := Semaphore.new()
	var held := PackedInt64Array()
	for i in OS.get_processor_count() * 2:
		held.append(WorkerThreadPool.add_task(func() -> void: gate.wait(), false, "stuck"))
	var behind := WorkerThreadPool.add_task(func() -> void: pass, false, "behind")
	var ahead := AheadFrames.new()
	ahead.start(FRAMES, func(from: int, n: int) -> Dictionary: return {"from": from, "n": n}, _made)
	for i in TRIES:
		ahead.collect(false)
		if ahead.held() > 0:
			break
		OS.delay_msec(1)
	_ok(ahead.held() == FRAMES, "a bed's stretch waits behind the pool's other work")
	_ok(not WorkerThreadPool.is_task_completed(behind), "THE CONTROL: work queued behind what is stuck was done")
	for i in held.size():
		gate.post()
	for id in held:
		WorkerThreadPool.wait_for_task_completion(id)
	WorkerThreadPool.wait_for_task_completion(behind)
	quit(1 if _fails > 0 else 0)
