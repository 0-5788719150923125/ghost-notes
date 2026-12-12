extends RefCounted
class_name StageFit

## StageFit - when the stage's pixels follow the room it is shown in: once that room has stopped moving, never as it moves.
##
## A stage given another size is every one of its buffers made again (multisampled, at 4K, over a gigabyte), and the
## renderer lets the old ones go only some frames later. A window's edge dragged, or a panel's, says a new size many times a
## frame: followed each time, the buffers pile up until the graphics card has no memory left, for this app or the desktop.
## So while the room moves the picture already drawn is scaled to it, and the stage is sized once at the end.
##
## Use: [method moved] whenever the room changes, [method step] every frame - true on the one frame to size the stage on -
## and [method fitted] when the stage was sized for another reason.
##
## Still is both a time and a count of frames: where frames are slow a time alone passes between two of them, and the buffers
## of the size before are not let go yet.

## The room is still once it has not moved for this long (seconds)...
const STILL_S := 0.2
## ...and for this many frames: more than the renderer holds a freed buffer for.
const STILL_FRAMES := 4

## Whether the stage is still to be sized to the room.
var due := false
var _still_s := 0.0
var _still_frames := 0


## The room changed: the stage waits for it to be still.
func moved() -> void:
	due = true
	_still_s = 0.0
	_still_frames = 0


## The stage has the room's size: nothing is waited for.
func fitted() -> void:
	due = false


## A frame [param delta] seconds long has passed. True once, when the stage is to be sized now.
func step(delta: float) -> bool:
	if not due:
		return false
	_still_s += delta
	_still_frames += 1
	if _still_s < STILL_S or _still_frames < STILL_FRAMES:
		return false
	due = false
	return true
