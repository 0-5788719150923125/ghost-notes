extends RefCounted
class_name FramePace

## FramePace - how evenly pictures come while a show plays: the time between one and the next, kept as it plays and said in the
## log once it stops. An average says nothing of smoothness: a show of 30 a second with one in ten late stutters.
##
##   pace.came()                     # a picture, now
##   var said := pace.end()          # what is told of them, "" of too few; begun again
##
## Test: tests/platform/frame_pace_unit.gd.

## Fewer say nothing.
const LEAST := 30
## A gap this much longer than the usual one is seen as a stutter.
const LATE := 1.5
## One longer is a stop, not a frame (ms).
const STOP_MS := 2000.0

var _gaps := PackedFloat32Array()
var _last := 0


func came(at_usec := Time.get_ticks_usec()) -> void:
	if _last > 0 and at_usec > _last:
		var gap := float(at_usec - _last) * 0.001
		if gap < STOP_MS:
			_gaps.append(gap)
	_last = at_usec


## `{count, rate (a second), usual, most (19 of 20 are under it), longest (ms), late (the share of them seen as a stutter)}`, {}
## of too few.
func told() -> Dictionary:
	if _gaps.size() < LEAST:
		return {}
	var by := _gaps.duplicate()
	by.sort()
	var n := by.size()
	var sum := 0.0
	var late := 0
	for g in by:
		sum += g
		late += int(g > by[n / 2] * LATE)
	return {"count": n, "rate": 1000.0 * n / sum, "usual": by[n / 2], "most": by[n * 19 / 20], "longest": by[n - 1],
		"late": float(late) / n}


func end() -> String:
	var t := told()
	_gaps.clear()
	_last = 0
	return "" if t.is_empty() \
		else ("%.0f a second; usually %.0f ms apart, 19 of 20 under %.0f, the longest %.0f; %.0f%% late enough to see"
		% [t["rate"], t["usual"], t["most"], t["longest"], float(t["late"]) * 100.0])
