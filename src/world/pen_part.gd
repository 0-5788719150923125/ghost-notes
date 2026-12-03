extends FormatPart
class_name PenPart

## PenPart - when a pen does each thing on a page, against the voice's words (next/formats_as_data.md, step 3): the plan, and the
## nib's way through it ([PenWay]). A format with a pen and a page names `pen` in its definition; the page is another part's,
## which lays the actions out and hands them over ([method plan_actions]: dictionaries with a `kind` of [constant
## PenPlan.WRITES], `point`, `strike` or another, the words they keep with - `after`, `span` - and their ink's time, `write`).
## What the plan needs of the page it asks through the format, each the page's to answer: `page_now` (the moment the reading is
## at), `page_point(a, first)` (where an action begins or ends on the page), `target_box(a)` (what a point points at, a box of
## negative size for nothing on its page: the pen leaves it be), `page_during(a, i, start)` (where the nib is as it does it),
## `page_rest_near(p)` (where it settles after writing at `p`), `page_park()` (where it waits off the page while one turns),
## `page_head()` (where it waits with nothing to do), `page_length(i)` (an action's ink, seconds), `page_opening()` (when the
## page is first seen sharp) and `page_in_hand_by(t)` (the pen over the page, the page seen until `t`).
##
## What it keeps to: how long the desk is seen whole before the pen's first stroke (`desk_seen`, after the title has gone; none:
## as soon as its words come), whether a drawing ends with its words (`drawn_with_words`) or runs on through the talk about it at
## the hand's pace, and its `pace` - which of [constant PACES] keeps it with the voice, each answering `due`, `paced_end`,
## `share`, `parks`, `early`, `replanned_end`, `written`, `ink_time_now`, `travel`, `ahead`, `blank`, `first_guess`
## and `quickest`.
##
## A written item starts as its dictation's first word is said (the pen down [constant PEN_LEAD] before it) and ends as the words
## do, between [constant PenPlan.MAX_PACE] and [constant PenPlan.MIN_PACE] of the pen's own pace; a drawing runs on past its
## dictation, through the talk about it (`about`), at the hand's pace ([constant DRAW_PACE]), done [constant DRAW_SETTLE] and the
## nib's way before the pen's next action is due ([method _drawn_by]). A pure function of the voice's time: a live reading's word
## times arrive a sentence at a time, so a plan made again holds the past ([method hold_past]): what has begun keeps its start and
## its page's turn, what is done stays done, a line being written goes on from where it is ([method _ink_time]).
##
## Test: tests/table/episode_desk_check.gd (the desk seen first, a drawing done with its words, the pen kept to its words),
## tests/world/letter_check.gd.

const FIELDS := {
	"pace": {"label": "Pace", "type": "text", "default": "desk",
		"blurb": "How the pen keeps time with the voice: a key of the pen's paces (PenPart.PACES)."},
	"desk_seen": {"label": "Desk seen", "type": "num", "default": null,
		"blurb": "How long the desk is seen whole after the title has gone before the pen's first stroke, the camera's lead and the pick-up after it (seconds; none: as soon as its words come)."},
	"drawn_with_words": {"label": "Drawn with its words", "type": "bool", "default": false,
		"blurb": "Whether a drawing is done with its words, as a line is (an episode's talk after them is about what comes next); off, it runs on through the talk about it at the hand's pace."},
}

## The ways a pen keeps time with the voice, each a script by path: a format's own pacing.
const PACES := {
	"desk": {"label": "As it is said", "script": "res://src/world/desk_pace.gd",
		"blurb": "Each action as its words are said, a little before; a drawing on through the talk about it."},
	"letter": {"label": "Written ahead", "script": "res://src/world/letter_pace.gd",
		"blurb": "A line written a few words ahead of the voice, a paragraph waited for, sketches dashed off or drawn alone."},
	"episode": {"label": "On its way", "script": "res://src/world/episode_pace.gd",
		"blurb": "Each write on a way matched to its words: never behind the voice, never past its quickest."},
	"read": {"label": "As it is read", "script": "res://src/world/read_pace.gd",
		"blurb": "Each line on its way to its words as a reading says them, the hand returning to its margin as a running hand does, the voice resting for it where the walk gives it rests: never behind, never past its quickest."},
}

## The pen comes down this long before its dictation's first word.
const PEN_LEAD := 0.2
## Before this many words are heard, a word not heard yet is guessed at [constant PenPlan.SAID_WORD] ([method _pace]).
const PACE_FIRST := 8
## A line under way that a plan made again has behind where it should be catches up over this long at the least (seconds;
## [method _ink_time]).
const CATCH_UP := 0.6
## A write's end guessed from words not heard yet is never sooner than this long from now ([method _build_plan]): overtaken,
## the plan is made again ([method take_words]).
const GUESS_AHEAD := 1.0
## A long wait: where the pen waits this long or longer between two actions, the hand settles ([constant Pen.SETTLED_LIFT]) -
## from this long after the last ends, over this long - and lifts the pen again over this long before it sets off for the
## next ([method PenWay.settled]). A shorter pause the pen waits out held up.
const SETTLE_WAIT := 5.0
const SETTLE_AFTER := 1.5
const SETTLE_EASE := 1.4
const SETTLE_RISE := 0.7
## A drawing takes its time (see the class note): never quicker than its dictation, and on past it, through the talk about
## it, to as slow as the hand's own pace - done this long, and the nib's way, before the pen's next action is due.
const DRAW_PACE := 1.0
const DRAW_SETTLE := 1.0
## The least time a point is held ([Pen]'s pointing).
const POINT_MIN := 1.0
## Out of the way ([method _parks]): off the page this long after its last action ends, over this long; it comes back over the
## new page once [constant PenPlan.PARK_BACK] of the turn is over.
const PARK_AFTER := 1.0
const PARK_EASE := 2.5
## How long the nib takes to settle beside the end of what it did (s).
const REST_EASE := 0.9

## The actions it places in time, as the page laid them out ([method plan_actions]).
var _actions: Array = []
var _plan: Array = []              # per action: {start, end, turn_at} (seconds), INF while not placed
## ...each as a typed array, what a frame reads ([method _place]).
var plan_start := PackedFloat64Array()
var plan_end := PackedFloat64Array()
var plan_turn_at := PackedFloat64Array()
var _held := {}                    # action -> what was shown of it when the plan was made again
## The plans made so far, which a frame's answers are kept for (the page's, [method _ink_time]).
var _plan_rev := 0
var _guessed_until := INF           # the soonest a write's end, guessed from words not heard yet, is overtaken
var _ink_t := {}                    # [method _ink_time] by moment, then action, for the plan [member _ink_t_rev]
var _ink_t_rev := -1
## The plan the pen's way was last walked for ([method _nib_way]).
var _pen_rev := -1
var _pen_way: PenWay = null
var _pace_of = null
var _spine: FormatPart = null
var _asks := {}
## The moment the reading is at, as the page has it (`page_now`).
var _now: float:
	get:
		var by := _by("page_now")
		return float(by.call("page_now")) if by != null else 0.0


## The part that answers page question [param q], asked of the format once and kept; null where none does.
func _by(q: String) -> Object:
	if not _asks.has(q):
		_asks[q] = format.answerer(q)
	return _asks[q]


## The spine that follows the words ([SpinePart]).
func spine():
	if _spine == null or not is_instance_valid(_spine):
		_spine = format.part_by("spine")
	return _spine


## How the pen keeps time with the voice: the pace [constant PACES] names for its `pace` setting, made once.
func pace():
	if _pace_of == null:
		var key := String(setting("pace"))
		if not PACES.has(key):
			push_error("PenPart: no pace called '%s' (PenPart.PACES)" % key)
			key = "desk"
		var row: Dictionary = PACES[key]
		_pace_of = (load(String(row["script"])) as GDScript).new(self)
	return _pace_of


# --- the words ---------------------------------------------------------------------------------------------------------------

## The actions the pen does from now on, as the page laid them out: nothing placed, nothing held.
func plan_actions(actions: Array) -> void:
	_actions = actions
	_held = {}
	_plan = []
	_plan_rev += 1
	plan_start.resize(_actions.size())
	plan_end.resize(_actions.size())
	plan_turn_at.resize(_actions.size())
	for i in _actions.size():
		_plan.append({})
		_place(i, INF, INF, INF)


## The voice's words so far, matched by the spine, and the plan made again when more came - or, with none new, where a write's end
## guessed from words not heard yet is overtaken in a pause before they come.
func take_words(words: Array, _again: bool) -> void:
	var grown = words.size() != spine().built_n
	spine().take_words(words, false)
	if not grown and _now >= _guessed_until:
		_hold_past()
		_build_plan()


## The plan made again from where the spine has heard to ([SpinePart]): when each action happens.
func planned_first() -> void:
	_build_plan()


## More of the same reading is about to be taken: what has begun is kept as it is ([method _hold_past]).
func hold_past() -> void:
	_hold_past()


## A new reading, or a jump back: nothing of the past is kept.
func forget_past() -> void:
	_held = {}


# --- the plan ----------------------------------------------------------------------------------------------------------------

## When each action happens. A written item starts as its dictation's first word is said (the pen down [constant PEN_LEAD]
## before it) and ends as the words do, between [constant PenPlan.MAX_PACE] and [constant PenPlan.MIN_PACE] of the pen's own
## pace, never before the one before it has ended; a drawing goes on past its words ([method _drawn_by]). An item with no
## dictation, and a strike, are performed in the rest before the next words. A point is there as its word is said, held to its
## sentence's end. A page turn comes in the rest before the item that needs it, never over writing still going on nor before
## the pen is off the page ([constant PenPlan.PARK_CLEAR]). No action begins before the nib can get there from the last ([method
## _way]); an action whose words have not arrived waits. What [member _held] keeps of the past is kept: a start, a turn, a done
## action's end; one under way ends no sooner than the pen can finish it from where it is.
func _build_plan() -> void:
	_plan_rev += 1
	_guessed_until = INF
	var prev_end := -INF
	var last := -1                  # the last action the pen does
	for i in _actions.size():
		_place(i, INF, INF, INF)
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		var held: Dictionary = _held.get(i, {})
		if held.has("start") and held.has("end"):
			# done before the plan was made again, and kept as it was: all that is worked out below for it is overwritten
			# (a live reading makes the plan again as each sentence's words arrive)
			_place(i, float(held["start"]), float(held["end"]), float(held.get("turn_at", INF)))
			prev_end = float(held["end"])
			if not _skips(a):
				last = i
			continue
		var ready := prev_end + (_way(last, i) if last >= 0 else 0.0)
		if last < 0:
			ready = maxf(ready, _first_floor())
		var after := int(a.get("after", 0))
		var span := int(a.get("span", 0))
		var write := float(a.get("write", 0.0))
		var start := INF
		var end := INF
		if String(a["kind"]) in PenPlan.WRITES and span > 0:
			# ...ahead of the voice by what its own first words take to say, where the format's pen leads ([method _lead_of])
			var lead := _lead_of(i)
			var due := _due(i, _word_t0(after))
			if due == INF:
				break
			start = float(held.get("start", maxf(due - lead - _early(i), ready)))
			var said := _word_t1(after + span - 1)
			end = clampf(said - lead if said < INF else maxf(_guess(after + span - 1, true) - lead, _now + GUESS_AHEAD),
				start + write / PenPlan.MAX_PACE, start + write / PenPlan.MIN_PACE)
			end = _paced_end(i, start, end)
			if String(a["kind"]) == "draw":
				end = maxf(end, minf(start + write / DRAW_PACE, _drawn_by(i)))
			if said == INF and end < start + write / PenPlan.MIN_PACE - 0.01:
				# (made again a little before it comes, so the guess is never taken for the write being done)
				_guessed_until = minf(_guessed_until, end - GUESS_AHEAD * 0.5)
		elif String(a["kind"]) == "point":
			var t0 := _word_t0(after)
			if t0 == INF:
				break
			start = float(held.get("start", maxf(t0, ready)))
			var said := _word_t1(after + maxi(span, 1) - 1)
			# held its `linger` past its words, where the script rests the voice for it (a letter's, LetterScript.POINT_LINGER)
			end = maxf((said if said < INF else start + float(span) * PenPlan.EST_WORD) + float(a.get("linger", 0.0)),
				start + POINT_MIN)
			if i + 1 < _actions.size():
				var next := _word_t0(int((_actions[i + 1] as Dictionary).get("after", 0)))
				if next < INF:
					end = maxf(minf(end, next - PEN_LEAD - PenPlan.REACH_EASE), start + 0.3)
		else:
			var before := _word_t1(after - 1) if after > 0 else maxf(format.feed.intro_hold, 0.6) + _blank() - 0.25
			if before == INF:
				break
			# an action the writer decides on first (a letter's strike, [constant LetterScript.DECIDE]): the
			# voice and the pen both done, then that long, the pen held still
			var decide := float(a.get("decide", 0.0))
			var due := maxf(before, prev_end) + decide if decide > 0.0 else before + 0.25
			start = float(held.get("start", maxf(due, ready)))
			end = _paced_end(i, start, start + write)
		var turn_at := float(held.get("turn_at", INF))
		if bool(a.get("turn", false)) and not held.has("start"):
			var back := PenPlan.TURN * PenPlan.PARK_BACK + _travel(_park().distance_to(_point(a, true)))
			if not held.has("turn_at"):
				turn_at = maxf(start - back - 0.1, prev_end + PenPlan.PARK_CLEAR)
			# ...and what waits a while once the page is over (a letter's drawing, for the camera: its `settle`)
			var late := maxf(turn_at + PenPlan.TURN + 0.05 + float(a.get("settle", 0.0)), turn_at + back) - start
			if late > 0.0:
				start += late
				end = _replanned_end(i, start, end + late)
		if held.has("end"):
			end = float(held["end"])
		elif held.has("at"):
			end = maxf(end, float(held["at"]) + maxf((1.0 - float(held.get("u", 0.0))) * write / _quickest(i), 0.3))
		_place(i, start, end, turn_at)
		prev_end = end
		if not _skips(a):
			last = i


## Is action [param a] a point at nothing on its page, which the pen leaves be?
func _skips(a: Dictionary) -> bool:
	return String(a["kind"]) == "point" and _target(a).size.x < 0.0


## How long the nib needs to get from action [param last] to action [param next]: its way at the pace's travel, none for a
## point at nothing on its page, which the pen leaves be. [method _build_plan] leaves it between them, so no reach is squeezed
## into nothing.
func _way(last: int, next: int) -> float:
	var b: Dictionary = _actions[next]
	if _skips(b):
		return 0.0
	var from := _park() if _parks(last, next) else _point(_actions[last], false)
	return _travel(from.distance_to(_point(b, true)))


## How long the nib takes over [param px] of the page between two actions (the pace's).
func _travel(px: float) -> float:
	return pace().travel(px)


## The latest drawing [param i] may end: as the talk about it ends (a drawing with none, the next mark right after its
## line, has the voice's rest before it), and [constant DRAW_SETTLE] and the nib's way before the pen's next action is due
## (a write's pen down, a point's word, a page's turn early enough for the pen to come back behind the sheet; [method
## _build_plan] gives each the same time). A word not heard yet is guessed a steady word on from the last that was
## ([method _guess]). None past its words where `drawn_with_words` says a drawing is done with them.
func _drawn_by(i: int) -> float:
	if bool(setting("drawn_with_words")):
		return -INF
	var a: Dictionary = _actions[i]
	var about := int(a.get("about", 0))
	var by := _guess(int(a["after"]) + int(a["span"]) + about - 1, true) if about > 0 else INF
	for j in range(i + 1, _actions.size()):
		var b: Dictionary = _actions[j]
		var kind := String(b["kind"])
		if _skips(b):
			continue
		var after := int(b.get("after", 0))
		var due := _guess(after, false)
		if kind in PenPlan.WRITES and int(b.get("span", 0)) > 0:
			due -= PEN_LEAD
		elif kind != "point":
			due = _guess(after - 1, true) + 0.25
		if bool(b.get("turn", false)):
			var back := PenPlan.TURN * PenPlan.PARK_BACK + _travel(_park().distance_to(_point(b, true)))
			due = minf(due - _way(i, j), due - back - 0.1 - PenPlan.PARK_CLEAR)
		else:
			due -= _way(i, j)
		return minf(by, due - DRAW_SETTLE)
	return by


## When spoken word [param si] begins (or [param ends]): heard, or guessed at the voice's own pace ([method _pace]) on from
## the last word heard - and never sooner than now, as a word the voice has not reached is not said yet; INF before any is.
func _guess(si: int, ends: bool) -> float:
	var t := _word_t1(si) if ends else _word_t0(si)
	if t < INF:
		return t
	var k := mini(si, spine().follower.said1.size()) - 1
	while k >= 0 and spine().follower.said1[k] == ReadingFollower.NO_TIME:
		k -= 1
	if k < 0:
		return INF
	return maxf(spine().follower.said1[k], _now) + float(si - k - (0 if ends else 1)) * _pace()


## The pace the voice has kept (seconds a word, its pauses with them): over its last [constant PenPlan.PACE_WORDS] words heard,
## never quicker than [constant PenPlan.EST_WORD]; [constant PenPlan.SAID_WORD] before [constant PACE_FIRST] are heard.
func _pace() -> float:
	var known = spine().follower.known_last()
	if known < PACE_FIRST:
		return PenPlan.SAID_WORD
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 := _word_t0(back)
	var t1 := _word_t1(known)
	if t0 == INF or t1 == INF:
		return PenPlan.SAID_WORD
	return clampf((t1 - t0) / float(known - back + 1), PenPlan.EST_WORD, 1.5)


## What the page has shown, taken as the plan is about to be made again now: for each action begun, its start and when it began
## to be held; its end once done, else how much of it is written; and a page turn begun. [method _build_plan] keeps them, and
## [method _ink_time] goes on from them.
func _hold_past() -> void:
	var held := {}
	for i in _actions.size():
		var p: Dictionary = _plan[i]
		var h := {}
		if float(p["turn_at"]) <= _now:
			h["turn_at"] = float(p["turn_at"])
		if float(p["start"]) <= _now:
			h["start"] = float(p["start"])
			h["at"] = _now
			if float(p["end"]) <= _now:
				h["end"] = float(p["end"])
			else:
				h["u"] = _written(i)
		if not h.is_empty():
			held[i] = h
	_held = held


## When spoken word [param si] began and ended: INF while the voice has not reached it. A word it went past without
## matching has the time it was most likely said ([member ReadingFollower.said0]), so a word that waited for one does not
## hold every action after it.
func _word_t0(si: int) -> float:
	if si < 0 or si >= spine().follower.said0.size() or spine().follower.said0[si] == ReadingFollower.NO_TIME:
		return INF
	return spine().follower.said0[si]


func _word_t1(si: int) -> float:
	if si < 0 or si >= spine().follower.said1.size() or spine().follower.said1[si] == ReadingFollower.NO_TIME:
		return INF
	return spine().follower.said1[si]


## How far through its writing action [param i] is now, as the ink's own clock (seconds of [method Ink.schedule]): the pace's,
## worked out once a moment. One under way when the plan was made again ([member _held]) goes on from what was written then, so
## the ink never goes back or jumps: ahead of the new plan, the rest of it spread over what the plan has left of it; behind it,
## catching up over [constant CATCH_UP] or what its quickest pace takes, whichever is longer.
func _ink_time(i: int) -> float:
	# asked of the line being written four or five times a frame (the page, its wet ink, the pen now and a moment before),
	# and each works the dictation out word by word
	if _ink_t_rev != _plan_rev or _ink_t.size() > 8:
		_ink_t = {}
		_ink_t_rev = _plan_rev
	# by the moment exactly (a float key is the whole double), then the action
	var at_now: Dictionary = _ink_t.get_or_add(_now, {})
	if at_now.has(i):
		return at_now[i]
	var got := _ink_time_now(i)
	at_now[i] = got
	return got


func _ink_time_now(i: int) -> float:
	return pace().ink_time_now(i)


## How far through its writing action [param i] is at [param t] by the plan alone, 0 to 1.
func _share(i: int, t: float) -> float:
	return pace().share(i, t)


## How much of action [param i] is written now, 0 to 1.
func _written(i: int) -> float:
	return pace().written(i)


## How long action [param i] takes the pen: its ink's, else what the script gave it (the page's).
func _length(i: int) -> float:
	return float(_by("page_length").call("page_length", i))


## The times of the [param span] words from [param after]: [t0s, t1s], a word not heard yet placed after the last that was
## and never sooner than now - the voice has not said it - a word of the voice's own pace apart ([method _pace]).
func _dictation(after: int, span: int, start: float) -> Array:
	var t0s := PackedFloat32Array()
	var t1s := PackedFloat32Array()
	var last := start + PEN_LEAD
	var pace := -1.0
	for j in span:
		var t0 := _word_t0(after + j)
		var t1 := _word_t1(after + j)
		if t0 == INF or t1 == INF:
			if pace < 0.0:
				pace = _pace()
			t0 = maxf(last, _now) + 0.05
			t1 = t0 + pace * 0.9
		t0s.append(t0)
		t1s.append(t1)
		last = t1
	return [t0s, t1s]


## The soonest the pen's first action begins ([method _build_plan]): whenever its words come, or, where `desk_seen` says the
## desk is seen first, that long after the title has gone and the pen over the page after it (`page_in_hand_by`).
func _first_floor() -> float:
	var seen: Variant = setting("desk_seen")
	var opened := float(_by("page_opening").call("page_opening")) if seen != null else INF
	return float(_by("page_in_hand_by").call("page_in_hand_by", opened + float(seen))) if opened < INF else -INF


## How far ahead of the voice written action [param i] keeps, seconds: what its own first [method _ahead] words take to say
## (estimated until they are heard, and at most twice the estimate), so a lead never reaches back across a pause before its
## line; none where the pen writes each word as it is said, and none for a line of a word.
func _lead_of(i: int) -> float:
	var a: Dictionary = _actions[i]
	var n := mini(_ahead(), int(a.get("span", 0)) - 1)
	if n <= 0:
		return 0.0
	var t0 := _word_t0(int(a.get("after", 0)))
	var tn := _word_t0(int(a.get("after", 0)) + n)
	if t0 == INF or tn == INF:
		return float(n) * PenPlan.EST_WORD
	return clampf(tn - t0, 0.0, float(n) * PenPlan.EST_WORD * 2.0)


# the pace's answers ([constant PACES]): when a dictated action may begin and how it ends, how much sooner than its words it may
# begin, its end once a page's turn moved its start, its quickest, how many words a line keeps ahead, how long the page lies
# blank first, when a first stroke not placed yet is due, and whether the pen gets out of the way between two actions
func _due(i: int, t0: float) -> float:
	return pace().due(i, t0)


func _paced_end(i: int, start: float, end: float) -> float:
	return pace().paced_end(i, start, end)


func _early(i: int) -> float:
	return pace().early(i)


func _replanned_end(i: int, start: float, end: float) -> float:
	return pace().replanned_end(i, start, end)


func _quickest(i: int) -> float:
	return pace().quickest(i)


func _ahead() -> int:
	return pace().ahead()


func _blank() -> float:
	return pace().blank()


func _first_guess() -> float:
	return pace().first_guess()


func _parks(last: int, next: int) -> bool:
	return pace().parks(last, next)


# the page's answers
func _point(a: Dictionary, first: bool) -> Vector2:
	return _by("page_point").call("page_point", a, first)


func _target(a: Dictionary) -> Rect2:
	return _by("target_box").call("target_box", a)


func _park() -> Vector2:
	return _by("page_park").call("page_park")


# --- the nib -----------------------------------------------------------------------------------------------------------------

## Where the nib is now, on the page (px), and how high above it (m): its way through the actions ([PenWay]) - writing, the
## page's nib; between strokes it lifts and travels; between actions it waits and reaches the next as it begins; before the
## first, it waits over its first stroke ([method _before_first]).
func pen_at() -> Dictionary:
	return _nib_way().at(_now)


## The pen's way through the actions ([PenWay]): this part answers it (the `way_*` below), with its own numbers; walked again
## from the first action whenever the plan is made again.
func _nib_way() -> PenWay:
	if _pen_way == null:
		_pen_way = PenWay.new()
		_pen_way.src = self
		_pen_way.rest_ease = REST_EASE
		_pen_way.park = _park()
		_pen_way.park_after = PARK_AFTER
		_pen_way.park_ease = PARK_EASE
		_pen_way.park_clear = PenPlan.PARK_CLEAR
		_pen_way.park_back = PenPlan.PARK_BACK
		_pen_way.turn_secs = PenPlan.TURN
		_pen_way.settle_wait = SETTLE_WAIT
		_pen_way.settle_after = SETTLE_AFTER
		_pen_way.settle_ease = SETTLE_EASE
		_pen_way.settle_rise = SETTLE_RISE
		_pen_way.rest_lift = Pen.REST_LIFT
		_pen_way.settled_lift = Pen.SETTLED_LIFT
	if _pen_rev != _plan_rev:
		_pen_rev = _plan_rev
		_pen_way.forget()
	return _pen_way


# what the pen's way asks ([PenWay]): the actions, where each begins and ends, and the way between them
func way_count() -> int:
	return _actions.size()


## Action [param i] placed: it starts at [param start], ends at [param end] and turns its page at [param turn_at] (seconds, INF
## while not placed), in the plan's dictionary and its typed arrays alike.
func _place(i: int, start: float, end: float, turn_at: float) -> void:
	_plan[i] = {"start": start, "end": end, "turn_at": turn_at}
	plan_start[i] = start
	plan_end[i] = end
	plan_turn_at[i] = turn_at


func way_skip(i: int) -> bool:
	return _skips(_actions[i])


func way_start(i: int) -> float:
	return plan_start[i]


func way_end(i: int) -> float:
	return plan_end[i]


func way_point(i: int, first: bool) -> Vector2:
	return _point(_actions[i], first)


func way_down(i: int) -> float:
	return Pen.POINT_LIFT if String((_actions[i] as Dictionary)["kind"]) == "point" else 0.0


func way_turn(i: int) -> bool:
	return bool((_actions[i] as Dictionary).get("turn", false))


func way_turn_at(i: int) -> float:
	return plan_turn_at[i]


func way_parks(last: int, next: int) -> bool:
	return _parks(last, next)


func way_travel(px: float) -> float:
	return _travel(px)


func way_rest_near(p: Vector2) -> Vector2:
	return _by("page_rest_near").call("page_rest_near", p)


func way_during(i: int, start: float) -> Dictionary:
	return _by("page_during").call("page_during", _actions[i], i, start)


func way_before() -> Dictionary:
	return _before_first()


## How long the nib takes to reach action [param next] after action [param last] (-1: none came) ([method PenWay.reach]).
func _reach(last: int, next: int) -> float:
	return _nib_way().reach(last, next)


## Before the first thing is done the nib waits over its first stroke; with nothing to do at all, where the page says
## (`page_head`).
func _before_first() -> Dictionary:
	var i := _first_done()
	if i < 0:
		return {"p": _by("page_head").call("page_head"), "lift": Pen.REST_LIFT}
	return {"p": _point(_actions[i], true), "lift": Pen.REST_LIFT}


## The first action the pen does - a point at nothing on its page it leaves be, as [method pen_at] does; -1 for none.
func _first_done() -> int:
	for i in _actions.size():
		if not _skips(_actions[i]):
			return i
	return -1


## The last action the pen does, as [method _first_done]; -1 for none.
func _last_done() -> int:
	for i in range(_actions.size() - 1, -1, -1):
		if not _skips(_actions[i]):
			return i
	return -1
