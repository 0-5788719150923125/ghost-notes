extends RefCounted
class_name StageWindow

## StageWindow - where the stage process ([StageMain]) has its window, which nobody is to meet and which draws all the same: on
## Linux a display of its own where the machine has `xvfb-run` ([method Exporter.virtual_display]), as an export's render is - unless
## that one turned out to be drawn by another card than this process's ([member apart]) - else a few pixels off the screens, kept
## off the taskbar where the desktop can be told ([OutOfSight]).

## Whether a display of its own is to be tried.
static var apart := true


## What is run for [param exe] with [param args]: the program, then its arguments.
static func argv(exe: String, args: PackedStringArray) -> PackedStringArray:
	if OS.get_name() == "Linux" and apart:
		var on := Exporter.virtual_display(exe, args, Vector2i(64, 64))
		if not on.is_empty():
			return on
	apart = false
	return PackedStringArray([exe]) + args


## The windows of process [param pid] out of sight, one not up yet as it comes up.
static func hide(pid: int) -> void:
	if apart or not OutOfSight.here() or pid <= 0:
		return
	var dir := ProjectSettings.globalize_path("user://cache")
	DirAccess.make_dir_recursive_absolute(dir)
	OutOfSight.hide(pid, dir)
