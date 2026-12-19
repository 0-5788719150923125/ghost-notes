extends "res://tests/check_case.gd"

## hushed_check - a run on a display no one sees makes no sound ([method Boot.hushed]), once everything that shapes the buses has:
##
##   xvfb-run -d godot --path . --script tests/platform/hushed_check.gd
##
## Headless it plays nothing anyway (the Dummy driver), and only what is said of each kind of run is held.


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	for i in 3:
		await process_frame
	var boot: GDScript = load("res://src/platform/boot.gd")
	var unseen := "/tmp/xvfb-run.FrpcGF/Xauthority.XbfJTu"
	_ok(boot.call("hushed", unseen, "PulseAudio", false), "one on a display of its own is silent")
	_ok(not boot.call("hushed", "/run/user/1000/xauth_BwtKXd", "PulseAudio", false), "CONTROL: the person's own is heard")
	_ok(not boot.call("hushed", "", "PulseAudio", false), "...and one on a desktop that names no such file")
	_ok(not boot.call("hushed", unseen, "PulseAudio", true), "a recording keeps its sound")
	_ok(not boot.call("hushed", unseen, "Dummy", false), "one that plays nothing keeps its mix to be read")
	var now := bool(boot.call("hushed", OS.get_environment("XAUTHORITY"), AudioServer.get_driver_name(), false))
	_ok(AudioServer.is_bus_mute(0) == now, "this run (%s) is %s"
		% [AudioServer.get_driver_name(), "silent" if now else "as it was"])
	quit(0 if _fails == 0 else 1)
