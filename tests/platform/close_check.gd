extends "res://tests/probe_case.gd"

## close_check - A CLOSE IS NOT HELD BY WORK STILL GOING ([Boot], [Workers]): the close button's word comes back at once while a
## worker is busy, the long tasks told to give up, and the wait before the process ends is bounded.
##
##   tests/run_boot_probe.sh tests/platform/close_check.gd 60
##
## - the request: back within a moment, the worker still at it (control: an unbounded settle waits for it to the end).
## - the bounded settle: false at its limit, true once the work is done.

const WORK_MS := 3000

var _done := false


func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	get_tree().auto_accept_quit = false
	_work()
	await get_tree().process_frame
	var t := Time.get_ticks_msec()
	get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)
	_ok(Time.get_ticks_msec() - t < WORK_MS / 3.0 and not _done, "the close's word is back while a worker is busy (%d ms)"
		% (Time.get_ticks_msec() - t))
	_ok(Workers.quitting, "long tasks are told to give up")
	t = Time.get_ticks_msec()
	_ok(not Workers.settle(200) and Time.get_ticks_msec() - t < WORK_MS / 3.0, "a bounded settle ends at its limit (%d ms)"
		% (Time.get_ticks_msec() - t))
	var long: int = Workers._awaited.keys()[0]
	_ok(Workers.settle(), "control: an unbounded one waits for the work")
	_ok(Time.get_ticks_msec() - t > WORK_MS / 3.0 and not Workers._awaited.has(long), "...to its end (%d ms)"
		% (Time.get_ticks_msec() - t))
	_ok(Workers.settle(0), "with nothing going it is done at once")
	print("close_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(1 if _fails > 0 else 0)


func _work() -> void:
	await Workers.away(func() -> void: OS.delay_msec(WORK_MS), "long")
	_done = true
