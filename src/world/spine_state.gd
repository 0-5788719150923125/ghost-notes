extends RefCounted
class_name SpineState

## SpineState - the words as a spine follows them, as the parts round it read them: its spine owns it ([SpinePart]); the pen,
## the page, the desk, a letter and the card table read it. The words heard and matched ([member follower], a [ReadingFollower]),
## how many the script says, how many the plan was last made with, and when a word was said or is likely to be.
##
## Test: tests/world/spine_unit.gd, tests/world/letter_check.gd, tests/table/episode_desk_check.gd.

## Before this many words are heard, a word not heard yet is guessed at [constant PenPlan.SAID_WORD] ([method kept_pace]).
const PACE_FIRST := 8

var follower := ReadingFollower.new()
var spoken_n := 0
## How many words the plan was last made with (-1: none yet, and set so the plan is made again with the next words).
var built_n := -1


## The spine's state in format [param f] (its `spine`), null where it has none: taken once by a reader, so a part put in its
## owner's place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> SpineState:
	var p: FormatPart = f.part_by("spine") if f != null else null
	return p.get(&"state") if p != null else null


## When spoken word [param si] began and ended being said, INF where it is not heard yet. A word the voice went past without
## matching has the time it was most likely said ([member ReadingFollower.said0]).
func word_t0(si: int) -> float:
	return INF if si < 0 or si >= follower.said0.size() or follower.said0[si] == ReadingFollower.NO_TIME else follower.said0[si]


func word_t1(si: int) -> float:
	return INF if si < 0 or si >= follower.said1.size() or follower.said1[si] == ReadingFollower.NO_TIME else follower.said1[si]


## When spoken word [param si] begins (or [param ends]): heard, or guessed at the voice's own pace ([method kept_pace]) on from
## the last word heard - and never sooner than [param now], as a word the voice has not reached is not said yet; INF before any
## is.
func guess(si: int, ends: bool, now: float) -> float:
	var t := word_t1(si) if ends else word_t0(si)
	if t < INF:
		return t
	var k := mini(si, follower.said1.size()) - 1
	while k >= 0 and follower.said1[k] == ReadingFollower.NO_TIME:
		k -= 1
	if k < 0:
		return INF
	return maxf(follower.said1[k], now) + float(si - k - (0 if ends else 1)) * kept_pace()


## The pace the voice has kept (seconds a word, its pauses with them): over its last [constant PenPlan.PACE_WORDS] words heard,
## never quicker than [constant PenPlan.EST_WORD]; [constant PenPlan.SAID_WORD] before [constant PACE_FIRST] are heard.
func kept_pace() -> float:
	var known := follower.known_last()
	if known < PACE_FIRST:
		return PenPlan.SAID_WORD
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 := word_t0(back)
	var t1 := word_t1(known)
	if t0 == INF or t1 == INF:
		return PenPlan.SAID_WORD
	return clampf((t1 - t0) / float(known - back + 1), PenPlan.EST_WORD, 1.5)


## Whether the script's last word has been said by [param now].
func said_all(now: float) -> bool:
	var known := follower.known_last()
	return spoken_n > 0 and known >= spoken_n - 1 and now > follower.st1[known]
