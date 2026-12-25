extends RefCounted
class_name SteadyPace

## SteadyPace - the rate a show is drawn at while it plays: the most a second it can keep to, frame after frame, for a picture
## that comes every 31 ms is smooth and one that comes after 21 and then 37 is not. The rates are the ones its screen shows evenly
## ([method rate]: a screen of 160 a second shows 40 as every fourth of its own).
##
##   pace.step(busy_ms, delta) # each frame drawn: how long it was at work, not waiting for its turn. True: `rate_now` changed
##
## Down as soon as frames keep missing it, up only once they have had room to spare for a good while, for each change is seen.
##
## Pure. Test: tests/platform/steady_pace_unit.gd.

## The slowest it holds to: past it, frames come as they come.
const LEAST := 15
## How long frames are looked at before it goes down, and before it goes up (s); how many of them may be late (a share); and how
## much of a frame's time is to be free at a rate it goes up to.
const DOWN_S := 1.0
const UP_S := 5.0
const LATE := 0.06
const FREE := 0.12

var hz := 60.0
var most := 60
var rate_now := 60
var _busy := PackedFloat32Array()
var _seen := 0.0


## The most a second, [param most_of] at the most, that a screen of [param screen] a second shows evenly and frames of [param ms]
## can keep to; [constant LEAST] or a little over it where none can.
static func rate(ms: float, screen: float, most_of: int) -> int:
	var every := maxi(ceili(screen / maxf(most_of, 1.0) - 0.01), 1)
	while screen / float(every + 1) >= LEAST and 1000.0 * every / screen < ms:
		every += 1
	return mini(floori(screen / float(every)), most_of)


func begin(screen: float, most_of: int) -> void:
	hz = screen
	most = most_of
	rate_now = rate(0.0, hz, most)
	_busy.clear()
	_seen = 0.0


func step(busy_ms: float, delta: float) -> bool:
	_busy.append(busy_ms)
	_seen += delta
	if _seen < DOWN_S:
		return false
	var by := _busy.duplicate()
	by.sort()
	var needs := by[mini(ceili(by.size() * (1.0 - LATE)), by.size() - 1)]
	var to := rate(needs, hz, most)
	if to > rate_now:
		to = rate(needs * (1.0 + FREE), hz, most)
		if _seen < UP_S:
			return false
	_busy.clear()
	_seen = 0.0
	if to == rate_now:
		return false
	rate_now = to
	return true
