extends RefCounted
class_name PenPlan

## PenPlan - the numbers a pen's plan ([PenPart]) shares with the scripts whose rests are sized by them ([DeskScript],
## [LetterScript]), and its elastic clock: which actions write, the hand's quickest and slowest pace against its own, a spoken
## word's length, a page's turn. Pure, so a script, a part and a test name one home.
##
## Test: tests/desk/episode_desk_check.gd, tests/desk/letter_check.gd.

## The actions that put ink on the page (a script's pen marks of the same names).
const WRITES := ["pad", "pad-text", "draw"]
## A page turned before the next thing written: the sheet is lifted, goes over the binding and is folded round the back of the
## pad, its head lifted for it and set down again ([LegalPad]) - seconds.
const TURN := 2.2
## How much faster or slower than its own pace the pen may write, on the average over a dictation, to keep with the words.
## Past MAX_PACE it lags, and the voice waits for it at the dictation's end ([method DeskScript.tail_for]). Four times its own
## pace covers nearly every dictation, and the voice is held only for what is left.
const MAX_PACE := 4.0
const MIN_PACE := 0.55
## A spoken word's length, for the rests sized before the voice is heard.
const EST_WORD := 0.33
## A spoken word in a real reading, the voice's pauses between sentences and paragraphs with it (seconds): what [method
## DeskScript.runtime] times a lesson by (0.49 to 0.53 s a word measured on exported lessons, the Narrator at pace 0.9); a voice
## set faster or slower moves it.
const SAID_WORD := 0.52
## A word not heard yet is guessed at the pace the voice has kept over its last this many words heard, its pauses with them
## ([method PenPart._pace]); before this many are heard, at [constant SAID_WORD].
const PACE_WORDS := 40
## Before a page turns the nib goes right first, and is off the pad this long after it sets off: a page never turns sooner after
## the last action before it (the sheet lifts at its foot, where that action was).
const PARK_CLEAR := 1.0
## The pen is elastic ([method elastic]): the voice's progress through a dictation is smoothed over this many seconds, and this
## share of the pen's progress runs steady - the least it ever moves at, against its average pace.
const ELASTIC_WINDOW := 1.5
const ELASTIC_FLOOR := 0.3


## The pen's clock, elastic: how far through its writing (0 to 1) the pen is at [param now], for writing planned from
## [param start] to [param end] across words said at [param t0s] to [param t1s]. A pure function, so a seek lands where the
## pen would be.
##
## The voice's progress through the words is smoothed over [constant ELASTIC_WINDOW], so a pause in it is a slope and not a
## step, and its time is stretched onto the pen's. [constant ELASTIC_FLOOR] of the pen's progress runs steady from its
## start to its end, so the pen never stands still while it writes: over a long pause it slows to about that share of its
## average pace and makes it up over the words after. The result is set to run from 0 at [param start] to 1 at [param end]
## exactly.
static func elastic(now: float, start: float, end: float, t0s: PackedFloat32Array,
		t1s: PackedFloat32Array) -> float:
	if now <= start:
		return 0.0
	if now >= end or t0s.is_empty():
		return clampf((now - start) / maxf(end - start, 0.01), 0.0, 1.0)
	var warp := maxf(t1s[t1s.size() - 1] - start, 0.01) / (end - start)
	var lo := _elastic_mix(start, start, end, warp, t0s, t1s)
	var hi := _elastic_mix(end, start, end, warp, t0s, t1s)
	return clampf((_elastic_mix(now, start, end, warp, t0s, t1s) - lo) / maxf(hi - lo, 1e-6), 0.0, 1.0)


## [method elastic] before it is set to run from 0 to 1: the smoothed voice at the pen's time, mixed
## with the steady share.
static func _elastic_mix(now: float, start: float, end: float, warp: float, t0s: PackedFloat32Array,
		t1s: PackedFloat32Array) -> float:
	var t := start + (now - start) * warp
	var h := ELASTIC_WINDOW * 0.5
	var voice := (_said_area(t + h, t0s, t1s) - _said_area(t - h, t0s, t1s)) / ELASTIC_WINDOW
	return (1.0 - ELASTIC_FLOOR) * voice + ELASTIC_FLOOR * (now - start) / (end - start)


## The share of words [param t0s]..[param t1s] said, summed over time up to [param t]: its integral,
## so that a window's mean is two calls. A word counts evenly across its own time; a word that starts
## before the last has ended starts as it ends.
static func _said_area(t: float, t0s: PackedFloat32Array, t1s: PackedFloat32Array) -> float:
	var step := 1.0 / float(t0s.size())
	var area := 0.0
	var level := 0.0
	var x := t0s[0]
	for j in t0s.size():
		var a := maxf(t0s[j], x)
		var b := maxf(t1s[j], a + 0.001)
		if t <= a:
			return area + level * maxf(t - x, 0.0)
		area += level * (a - x)
		if t <= b:
			var d := t - a
			return area + level * d + 0.5 * step * d * d / (b - a)
		area += (level + 0.5 * step) * (b - a)
		level += step
		x = b
	return area + (t - x)
