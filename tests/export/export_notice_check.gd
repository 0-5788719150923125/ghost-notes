extends "res://tests/probe_case.gd"

## export_notice_check - a line saying how an export ended stays while the window is not looked at, counts down once it is, and
## goes ([Exporter], [RowStatus]; the control: looked at from the start, the same time takes it away).
##
##   tests/run_boot_probe.sh tests/export/export_notice_check.gd 300


## The exporter, its window looked at or not as the test says.
class Watched extends Exporter:
	var seen := true

	func _window_seen() -> bool:
		return seen


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var settings := get_tree().root.get_node_or_null("Settings")
	if settings != null:
		settings.set("_read_only", true)
	var ex := _ended(false)
	var held: bool = ex._state == "done" and ex._status.visible
	ex.seen = true
	_tick(ex)
	_ok(held and ex._state == "idle" and not ex._status.visible,
		"the ending line stays while the window is not looked at, and goes once it is")
	var looked := _ended(true)
	_ok(looked._state == "idle" and not looked._status.visible, "the control: looked at all along, it has gone by then")
	ex.free()
	looked.free()
	print("export_notice_check: %s (%d failure%s)" % ["ALL OK" if _fails == 0 else "FAILED", _fails, "" if _fails == 1 else "s"])
	get_tree().quit(1 if _fails > 0 else 0)


## An exporter whose export has just ended, its window [param seen] or not, after a while.
func _ended(seen: bool) -> Watched:
	# built by hand (the exporter's _ready would clear a live render's override.cfg), its frame kept off the Export button
	var ex := Watched.new()
	ex._build_ui()
	ex.suppressed = true
	ex.seen = seen
	ex._set_status("✓  Saved", ex.SAID_DONE)
	ex._status.visible = true
	ex._state = "done"
	ex._done_t = 0.5
	_tick(ex)
	return ex


func _tick(ex: Watched) -> void:
	for i in 5:
		ex._process(0.25)
