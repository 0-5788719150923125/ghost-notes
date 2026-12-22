extends RefCounted
class_name SpineState

## SpineState - the words as a spine follows them, as the parts round it read them: its spine owns it ([SpinePart]); the pen,
## the page, the desk, a letter, the card table, the opening, the clock, the pictures and the eye read it. The words heard and
## matched ([member follower], a [ReadingFollower]), how many the script says, how many the plan was last made with, when a word
## was said or is likely to be - and what the spine answers of the acts as placed ([method Format.act_plan]): the fades and the
## black, the opening's moment, where the close begins and the focus pull as the black has it. The spine sets [member format] and
## its settings here as its parts are made and as a note sets one.
##
## Test: tests/world/spine_unit.gd, tests/world/letter_check.gd, tests/world/episode_desk_check.gd,
## tests/world/dispatch_check.gd.

## Before this many words are heard, a word not heard yet is guessed at [constant Manuscript.SAID_WORD] ([method kept_pace]).
const PACE_FIRST := 8

var follower := ReadingFollower.new()
var spoken_n := 0
## How many words the plan was last made with (-1: none yet, and set so the plan is made again with the next words).
var built_n := -1
## Whether the reading began part way, whether the show opens in the black, and which spoken words end a sentence.
var midway := false
var dark0 := false
var ends := PackedByteArray()
## The format whose acts are placed and whose feed says the opening and the outro: the spine's.
var format: Format = null
## The spine's settings: a word not heard yet reckoned said this long after the one before it, and a show that opens in the black
## going down to it from `black_lead` before its opening to `black_tail` after it (seconds).
var word_est := 0.4
var black_lead := 0.6
var black_tail := 0.3
var _since := 0.0                # a mid-way start: how far into the reading it starts (s, the scrub bar's scale)
var _est_from := 0.0             # ...and where its first word falls on the steady voice's estimate (s)
var _fades := PackedInt32Array() # which acts are fades ([method fade_at]), for the acts in [member _fades_of]
var _fades_of: Array = []


## The spine's state in format [param f] (its `spine`), null where it has none: taken once by a reader, so a part put in its
## owner's place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> SpineState:
	var p: FormatPart = f.part_by("spine") if f != null else null
	return p.get(&"state") if p != null else null


## The script's words [param spoken] to follow (which of them end a sentence, [param sentence_ends]), from word [param from] where
## a reading started part way (-1 from the top; [param est] each word's moment as a steady voice says them, [param since] how far
## into the reading it starts), [param opens_dark] where the show opens in the black, [param part_way] where the reading began
## part way (its start found or not): nothing planned yet.
func follow_words(spoken: PackedStringArray, sentence_ends: PackedByteArray, from := -1, est := PackedFloat32Array(),
	since := 0.0,
		opens_dark := false, part_way := false) -> void:
	spoken_n = spoken.size()
	ends = sentence_ends
	midway = part_way or from > 0
	dark0 = opens_dark
	built_n = -1
	follower.reset(spoken, from, est)
	_since = maxf(since, 0.0) if from > 0 else 0.0
	_est_from = est[from] if from > 0 and from < est.size() else 0.0


## When spoken word [param si] began and ended being said, INF where it is not heard yet. A word the voice went past without
## matching has the time it was most likely said ([member ReadingFollower.said0]).
func word_t0(si: int) -> float:
	return INF if si < 0 or si >= follower.said0.size() or follower.said0[si] == ReadingFollower.NO_TIME else follower.said0[si]


func word_t1(si: int) -> float:
	return INF if si < 0 or si >= follower.said1.size() or follower.said1[si] == ReadingFollower.NO_TIME else follower.said1[si]


## When spoken word [param si] begins (or ends, [param at_end]): heard, or guessed at the voice's own pace ([method kept_pace]) on
## from the last word heard - and never sooner than [param now], as a word the voice has not reached is not said yet; INF before
## any is.
func guess(si: int, at_end: bool, now: float) -> float:
	var t := word_t1(si) if at_end else word_t0(si)
	if t < INF:
		return t
	var k := mini(si, follower.said1.size()) - 1
	while k >= 0 and follower.said1[k] == ReadingFollower.NO_TIME:
		k -= 1
	if k < 0:
		return INF
	return maxf(follower.said1[k], now) + float(si - k - (0 if at_end else 1)) * kept_pace()


## The pace the voice has kept (seconds a word, its pauses with them): over its last [constant PenPlan.PACE_WORDS] words heard,
## never quicker than [constant Manuscript.VOICE_WORD]; [constant Manuscript.SAID_WORD] before [constant PACE_FIRST] are heard.
func kept_pace() -> float:
	var known := follower.known_last()
	if known < PACE_FIRST:
		return Manuscript.SAID_WORD
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 := word_t0(back)
	var t1 := word_t1(known)
	if t0 == INF or t1 == INF:
		return Manuscript.SAID_WORD
	return clampf((t1 - t0) / float(known - back + 1), Manuscript.VOICE_WORD, 1.5)


## Whether the script's last word has been said by [param now].
func said_all(now: float) -> bool:
	var known := follower.known_last()
	return spoken_n > 0 and known >= spoken_n - 1 and now > follower.st1[known]


## When spoken word [param si] is about to be said, as near as the words heard so far tell: the last heard word's end, and
## [member word_est] a word after it.
func said_by(si: int) -> float:
	var k := mini(si, spoken_n) - 1
	while k >= 0 and word_t1(k) == INF:
		k -= 1
	var from := word_t1(k) if k >= 0 else (format.now() if format != null else 0.0)
	return from + float(si - maxi(k, 0)) * word_est


## Moment [param x] of act [param i] on the show's clock as the reading runs: a mid-way start places its earlier acts far in the
## past ([constant ReadingFollower.START_PAST], spaced by the steady voice's estimate), so one of those is put back before the
## start by its distance on the estimate, stretched to the reading's own time to the start.
func on_reading(i: int, x: float) -> float:
	var acts: Array = format.act_plan().get("acts", []) if format != null else []
	if follower.start_si <= 0 or i >= acts.size() or int((acts[i] as Dictionary)["after"]) >= follower.start_si:
		return x
	var on_est := x - ReadingFollower.START_PAST
	if _since > 0.0 and _est_from > 0.0:
		return (on_est - _est_from) * _since / _est_from
	return on_est - _est_from


## How long the show goes on after the voice's last word: the end of the rests held there (0 for none, or before the last word is
## heard).
func after_last() -> float:
	var last := word_t1(spoken_n - 1)
	if last == INF:
		return 0.0
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var out := 0.0
	for i in acts.size():
		var a: Dictionary = acts[i]
		if int(a["after"]) >= spoken_n and t0[i] < INF:
			out = maxf(out, t0[i] + float(a["rest"]) / sp[i] + float(a["back"]) - last)
	return out


## The show opens on the world at rest: the title and the blur clear a settle ([method Openings.settle]) before the first word or
## the first act, so the world is seen whole first, never under the title; INF until either is placed. A show whose words no part
## follows, or with none ([method unscripted]), opens as its intro's hold ends: it waits for no word.
func opening() -> float:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var first := word_t0(0)
	for i in mini(t0.size(), acts.size()):
		if int((acts[i] as Dictionary)["after"]) == 0 and t0[i] < first:
			first = t0[i]
	if first == INF and unscripted() and format != null and format.feed != null:
		return format.feed.lead()
	return first - Openings.settle(first) if first < INF else INF


## Whether the words have been handed on with no script to match them to: nobody speaks in the show, or no part of its format
## follows what is said (a city).
func unscripted() -> bool:
	return spoken_n == 0 and built_n >= 0


## Where the close begins: the last word and what is done after it ([method after_last]); INF until the last word is heard. Where
## nobody speaks, where the outro's hold begins; INF while the show's length is not known.
func close_from() -> float:
	if unscripted() and built_n == 0 and format != null and format.feed != null and format.feed.show_length() > 0.0:
		return maxf(format.feed.show_length() - format.feed.tail(), 0.0)
	var last := follower.known_last()
	if spoken_n == 0 or last < spoken_n - 1:
		return INF
	return follower.st1[last] + after_last()


## Where the end's fade is, its outro after the last word and what is done after it ([method ShowOpening.end_fade]).
func end_fade() -> float:
	var now := format.now() if format != null else 0.0
	return ShowOpening.end_fade(now - after_last(), follower, spoken_n, format.feed.tail() if format.feed != null else 0.0)


## How black the picture is at [param t] (0 up, 1 black): down over a fade's seconds, up over another's. A show that opens in the
## black is black until its first fade up - from the start where it opens with no title, else from the title's going ([method
## opened_black]), the title standing over the blurred world as any show's does.
func fade_at(t: float) -> float:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	var black := opened_black(t) if dark0 else 0.0
	# the fades alone, found once for the acts in hand: this is asked every frame and of every act as the plan is made
	if not is_same(_fades_of, acts):
		_fades_of = acts
		_fades = PackedInt32Array()
		for i in acts.size():
			if String((acts[i] as Dictionary)["kind"]) == "fade":
				_fades.append(i)
	for i in _fades:
		if i >= t0.size():
			continue
		var a: Dictionary = acts[i]
		if t0[i] > t or t0[i] == INF:
			continue
		var u := clampf((t - t0[i]) * sp[i] / maxf(float(a["secs"]), 0.01), 0.0, 1.0)
		black = u if bool(a["to"]) else 1.0 - u
	return black


## How black a show that opens in the black is at [param t], before its first fade up: with a title or a blur to open on, up under
## them and down to black as the title goes (from [member black_lead] before the opening to [member black_tail] after it), and up
## while the opening is not known; with neither, black from the start. A reading started part way is past it: its fades decide.
func opened_black(t: float) -> float:
	if midway:
		return 0.0
	if not Openings.titled(format.feed.opening) and not Openings.blurred(format.feed.opening):
		return 1.0
	var at := opening()
	if at == INF:
		return 0.0
	return smoothstep(0.0, 1.0, (t - (at - black_lead)) / (black_lead + black_tail))


## How far the opening's focus pull is at [param t] ([method ShowOpening.pull]), its opening at [param at]. Where the show opens
## in the black the title's blur never lifts on the world: it holds as the picture goes down to black, and is gone once it is
## black, so the world comes up sharp.
func pull(t: float, at: float) -> float:
	var p := ShowOpening.pull(ShowOpening.style_of(format.feed.opening, midway), t, at, built_n > 0)
	if midway or not dark0 or at == INF:
		return p
	return 1.0 if opened_black(t) >= 1.0 else 0.0


## When the black before fade up [param i] is whole: the fade down's end; where the show opens in the black, when the title has
## gone ([method opened_black]) - the show's start with no title.
func black_from(i: int) -> float:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var sp: PackedFloat32Array = plan.get("sp", PackedFloat32Array())
	for k in range(i - 1, -1, -1):
		var b: Dictionary = acts[k]
		if String(b["kind"]) == "fade" and bool(b["to"]):
			return t0[k] + float(b["len"]) / sp[k] if t0[k] < INF else t0[i]
	if not dark0:
		return t0[i]
	if not Openings.titled(format.feed.opening) and not Openings.blurred(format.feed.opening):
		return 0.0
	var at := opening()
	return minf(at + black_tail, t0[i]) if at < INF else t0[i]
