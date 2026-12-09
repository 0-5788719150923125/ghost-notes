extends RefCounted
class_name PenPlan

## PenPlan - the numbers a pen's plan ([PenPart]) and its paces share with the scripts whose rests are sized by them
## ([DeskScript], [LetterScript]), and its elastic clock: which actions write, the hand's quickest and slowest pace against its
## own, a spoken word's length, a page's turn, the nib's reach between two actions, a line written ahead, a sketch dashed off or
## drawn alone, a line's return, a pen changed for another. Pure,
## so a script, a part, a pace and a test name one home.
##
## Test: tests/legacy/bespoke/episode_desk_check.gd, tests/legacy/bespoke/letter_check.gd.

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
## the last action before it (the sheet lifts at its foot, where that action was); it comes back over the new page once this share
## of the turn is over.
const PARK_CLEAR := 1.0
const PARK_BACK := 0.93
## How fast the nib travels to its next action between two (px of the page a second, on the average), and the least it takes
## ([method reach]).
const REACH_SPEED := 1000.0
const REACH_EASE := 0.45
## The pen is elastic ([method elastic]): the voice's progress through a dictation is smoothed over this many seconds, and this
## share of the pen's progress runs steady - the least it ever moves at, against its average pace.
const ELASTIC_WINDOW := 1.5
const ELASTIC_FLOOR := 0.3
## The page lies blank a moment first: the voice rests this long (seconds) before its first word, and nothing is written
## before it, while the camera comes in over the empty pad ([LetterPart]).
const BLANK_PAGE := 4.0
## A page turned between two lines: the pen goes off the pad, the sheet goes over, the pen comes back
## ([DeskPart]'s turn, [constant PARK_CLEAR] and the turn itself).
const TURN_REST := TURN + 1.3
## The pen ahead of the voice: each word written while the voice says the one this many words before it - and where the
## voice must wait for the pen (a new paragraph, a turn, a dense sentence) until a sentence's first that many words are on
## the page ([constant LetterScript.OVERTAKE]).
const AHEAD_WORDS := 2
## A drawing dashed off: a sketch with more ink than its words leave time for at the desk's quickest ([constant
## MAX_PACE]) is drawn quicker, up to DRAW_QUICKEST the hand's pace, to be done DRAW_TAIL (seconds) after them
## ([method draw_pace]).
const DRAW_QUICKEST := 7.0
const DRAW_TAIL := 1.5
## A sketch drawn alone, the voice waiting it out: done in this long (seconds), or at the hand's pace if that is sooner
## ([method drawn_alone]) - unless its mark says how long, `<!-- sketch (10s): ... -->`, which it then takes, the words
## over it or not ([method LetterScript.drawn_in_of]).
const DRAW_ALONE := 5.0
## The pen at its quickest, against the hand's own pace ([constant Handwriting.PACE]): past a quick voice's 180 words a
## minute, so the pen keeps with the voice it has.
const QUICKEST := 2.5
## A line's return to the margin, at the least (seconds) - [LetterPart]'s pen, and the walk's guess of it.
const RETURN := 0.28
## A line's return to the margin: as fast as a hand's (px of the page a second), and never quicker than
## [constant RETURN], which the voice's rests are sized by.
const LINE_RETURN := 2600.0
## A pen each ink: the writer changes ink by putting down the pen in hand at its place by the pad (SWAP_DOWN, seconds) and
## picking up the other (SWAP_UP), the voice resting through it ([PenGesturesPart]).
const SWAP_DOWN := 1.0
const SWAP_UP := 1.6
const SWAP := SWAP_DOWN + SWAP_UP
## The writer hesitates too: through a hesitation the pen stops after the word before it and takes up again this long
## (seconds) before the voice goes on ([method PenPart.resume_floor]), and a picture after it comes up as it is taken up.
const RESUME_LEAD := 0.9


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


## How fast a sketch is drawn, against the hand's pace: [param work] seconds of ink at the hand's own, to be done
## [constant DRAW_TAIL] after the [param said] seconds of its words - never slower than the desk's quickest, which a
## drawing with room is drawn at, nor quicker than [constant DRAW_QUICKEST] ([LetterPart] draws one as slowly as the
## next line leaves it time for).
static func draw_pace(work: float, said: float) -> float:
	return clampf(work / maxf(said + DRAW_TAIL, 0.1), MAX_PACE, DRAW_QUICKEST)


## How long a sketch drawn alone takes, the voice waiting it out: its [param work] seconds of ink at the hand's own pace
## while that is done within [param most] (its mark's own time, else [constant DRAW_ALONE]), else that long, never quicker
## than [constant DRAW_QUICKEST] the hand's pace - the rest the voice is given, and what [LetterPart] draws it in.
static func drawn_alone(work: float, most := DRAW_ALONE) -> float:
	return work / clampf(work / maxf(most, 0.01), 1.0, DRAW_QUICKEST)


## How long the nib takes over [param px] of the page between two actions: at [constant REACH_SPEED], never under [constant
## REACH_EASE].
static func reach(px: float) -> float:
	return maxf(px / REACH_SPEED, REACH_EASE)


## ...where a hand writes on as a running hand does (a letter's, a book written as it is read): as fast as its line's return
## ([constant LINE_RETURN]), never under [constant RETURN].
static func hand_reach(px: float) -> float:
	return maxf(px / LINE_RETURN, RETURN)
