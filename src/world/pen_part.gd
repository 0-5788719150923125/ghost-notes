extends FormatPart
class_name PenPart

## PenPart - when a pen does each thing on a page, against the voice's words: the plan, and the
## nib's way through it ([PenWay]). A format with a pen and a page names `pen` in its definition; the page is another part's,
## which lays the actions out and hands them over ([method plan_actions]: dictionaries with a `kind` of [constant
## PenPlan.WRITES], `point`, `strike` or another, the words they keep with - `after`, `span` - and their ink's time, `write`).
## What the plan needs of the page is the page's state's to answer ([PageState]): the moment the reading is at, where an action
## begins or ends on the page ([method PageState.action_point]), what a point points at (a box of negative size for nothing on
## its page: the pen leaves it be), where the nib is as it does it ([method PageState.pen_during]), where it settles after
## writing, where it waits off the page while one turns and with nothing to do, and an action's ink (seconds). A part beside the
## page answers where an action begins or ends and where the nib is in its place where it does more ([member
## PageState.point_of], [member PageState.nib_during]: the pen's gestures'). Through the format it asks when the page is first
## seen sharp (`page_opening`) and how long a camera's framing looks ahead (`camera_lead`): the pen is over the page after it
## ([method PageState.in_hand_by]).
##
## What it keeps to: how long the desk is seen whole before the pen's first stroke (`desk_seen`, after the title has gone; none:
## as soon as its words come), whether a drawing ends with its words (`drawn_with_words`) or runs on through the talk about it at
## the hand's pace, and its `pace`: `way`, each write on a way matched to its words ([method PenPace.path]: never behind the
## voice, never past its quickest), begun as early as its way allows; or `ahead`, a line written [constant PenPlan.AHEAD_WORDS]
## words ahead of the voice, a paragraph waited for, sketches dashed off or drawn alone, the page blank a while first ([method
## ahead_times]). What else it keeps to it asks of the format, where a part answers: where a still begins (the pen
## out of the way, `still_between`), what is read under a picture (no reading along, `pictured_at`) and where the writer hesitates
## (the pen stops too, `hesitates_after`).
##
## A written item starts as its dictation's first word is said (the pen down [member Timing.lead] before it) and ends as the words
## do, between [constant PenPlan.MAX_PACE] and [constant PenPlan.MIN_PACE] of the pen's own pace; a drawing runs on past its
## dictation, through the talk about it (`about`), at the hand's pace ([member Timing.draw_pace]), done [member
## Timing.draw_settle] and the nib's way before the pen's next action is due ([method _drawn_by]). A pure function of the voice's
## time: a live reading's word times arrive a sentence at a time, so a plan made again holds the past ([method hold_past]): what
## has begun keeps its start and its page's turn, what is done stays done, a line being written goes on from where it is ([method
## _ink_time]).
##
## Test: tests/legacy/bespoke/episode_desk_check.gd (the desk seen first, a drawing done with its words, the pen kept to its
## words), tests/legacy/bespoke/letter_check.gd.

const FIELDS := {
	"pace": {"label": "Pace", "type": "choice", "options": ["way", "ahead"], "default": "way",
		"blurb": "How the pen keeps time with the voice: `way`, each write on a way matched to its words, never behind the voice nor past its quickest; `ahead`, a line written a few words ahead of the voice, a paragraph waited for, sketches dashed off or drawn alone."},
	"desk_seen": {"label": "Desk seen", "type": "seconds", "default": null,
		"blurb": "How long the desk is seen whole after the title has gone before the pen's first stroke, the camera's lead and the pick-up after it (seconds; none: as soon as its words come)."},
	"travel": {"label": "Travel", "type": "choice", "options": ["page", "hand"], "default": "page",
		"blurb": "How the nib goes from one thing to the next: `page`, across the page at the pen's own speed (PenPlan.reach); `hand`, back to its margin as a running hand does (PenPlan.hand_reach)."},
	"timing": {"label": "Timing", "type": "map", "fields": TIMING, "default": {},
		"blurb": "How long the pen's small moves take."},
	"drawn_with_words": {"label": "Drawn with its words", "type": "toggle", "default": false,
		"blurb": "Whether a drawing is done with its words, as a line is (an episode's talk after them is about what comes next); off, it runs on through the talk about it at the hand's pace."},
}

## The pen's small times ([Timing]).
const TIMING := {
	"lead": {"label": "Pen's lead", "type": "seconds", "default": 0.2,
		"blurb": "The pen comes down this long before its dictation's first word."},
	"catch_up": {"label": "Catch up", "type": "seconds", "default": 0.6,
		"blurb": "A line under way that a plan made again has behind where it should be catches up over this long at the least."},
	"guess_ahead": {"label": "Guess ahead", "type": "seconds", "default": 1.0,
		"blurb": "A write's end guessed from words not heard yet is never sooner than this long from now; overtaken, the plan is made again."},
	"settle_wait": {"label": "Long wait", "type": "seconds", "default": 5.0,
		"blurb": "Where the pen waits this long or longer between two actions, the hand settles; a shorter pause it waits out held up..."},
	"settle_after": {"label": "Settles after", "type": "seconds", "default": 1.5,
		"blurb": "...from this long after the last ends..."},
	"settle_ease": {"label": "Settles over", "type": "seconds", "default": 1.4, "blurb": "...over this long..."},
	"settle_rise": {"label": "Rises over", "type": "seconds", "default": 0.7,
		"blurb": "...and lifts again over this long before it sets off for the next."},
	"draw_pace": {"label": "Drawing's pace", "type": "number", "default": 1.0,
		"blurb": "A drawing is never quicker than its dictation, and goes on past it as slowly as this share of the hand's own pace..."},
	"draw_settle": {"label": "Drawing's rest", "type": "seconds", "default": 1.0,
		"blurb": "...done this long, and the nib's way, before the pen's next action is due."},
	"point_least": {"label": "Least point", "type": "seconds", "default": 1.0, "blurb": "The least time a point is held."},
	"park_after": {"label": "Out of the way after", "type": "seconds", "default": 1.0,
		"blurb": "Out of the way, off the page this long after its last action ends..."},
	"park_ease": {"label": "Out of the way over", "type": "seconds", "default": 2.5, "blurb": "...over this long."},
	"rest_ease": {"label": "Rests over", "type": "seconds", "default": 0.9,
		"blurb": "How long the nib takes to settle beside the end of what it did."},
}

## The pen's small times as its setting has them ([constant TIMING] says each).
class Timing extends RefCounted:
	var lead := 0.0
	var catch_up := 0.0
	var guess_ahead := 0.0
	var settle_wait := 0.0
	var settle_after := 0.0
	var settle_ease := 0.0
	var settle_rise := 0.0
	var draw_pace := 1.0
	var draw_settle := 0.0
	var point_least := 0.0
	var park_after := 0.0
	var park_ease := 0.0
	var rest_ease := 0.0

	func _init(told: Dictionary = {}) -> void:
		for key: String in TIMING:
			set(key, float(told.get(key, (TIMING[key] as Dictionary)["default"])))


## ...this pen's.
var times := Timing.new()
## The actions it places in time, as the page laid them out ([method plan_actions]).
var _actions: Array = []
var _plan: Array = []              # per action: {start, end, turn_at} (seconds), INF while not placed
## The plan as the parts round it read it ([PenState]): each action's times typed ([method _place]), the plans made so far, the
## first and last actions done, the nib's way ([PenWay], walked again as each plan is made) and the pen itself.
var state := PenState.new()
var _held := {}                    # action -> what was shown of it when the plan was made again
var _guessed_until := INF           # the soonest a write's end, guessed from words not heard yet, is overtaken
var _spine: FormatPart = null
var _asks := {}
var _ahead_pace := false            # the `pace` is `ahead`, read as the actions are handed over
var _ways := {}                     # action -> its way ([method write_way]) and the plan and start it was made for
## The moment the reading is at, as the page has it ([member PageState.now]).
var _now: float:
	get:
		return page_st.now if page_st != null else 0.0


## The part that answers question [param q] beside the page, asked of the format once and kept; null where none does.
func _by(q: String) -> Object:
	if not _asks.has(q):
		_asks[q] = format.answerer(q)
	return _asks[q]


## The pen's way through the actions answers to this part (the `way_*` below), with its own numbers.
func _init() -> void:
	state.written = written
	state.ink_now = ink_time_now
	state.first_guess = first_guess
	var w := state.way
	w.src = self
	w.park_clear = PenPlan.PARK_CLEAR
	w.park_back = PenPlan.PARK_BACK
	w.turn_secs = PenPlan.TURN
	w.rest_lift = Pen.REST_LIFT
	w.settled_lift = Pen.SETTLED_LIFT
	_take_times()


## The pen's small times, and its way's, as its setting has them.
func _take_times() -> void:
	var told: Variant = setting("timing")
	times = Timing.new(told if told is Dictionary else {})
	var w := state.way
	w.rest_ease = times.rest_ease
	w.park_after = times.park_after
	w.park_ease = times.park_ease
	w.settle_wait = times.settle_wait
	w.settle_after = times.settle_after
	w.settle_ease = times.settle_ease
	w.settle_rise = times.settle_rise


## The spine that follows the words ([SpinePart]).
func spine() -> FormatPart:
	if _spine == null or not is_instance_valid(_spine):
		_spine = format.part_by("spine")
	return _spine


## ...and the words as it follows them ([SpineState]) and the page it writes on ([PageState]), each taken once.
var spine_st: SpineState
var page_st: PageState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)
	page_st = PageState.of(format)
	_take_times()


# --- the words ---------------------------------------------------------------------------------------------------------------

## The actions the pen does from now on, as the page laid them out: nothing placed, nothing held; the first and last it does
## found, its way parked where the page says and its pace read.
func plan_actions(actions: Array) -> void:
	_actions = actions
	_held = {}
	_plan = []
	_replanned()
	state.start.resize(_actions.size())
	state.end.resize(_actions.size())
	state.turn_at.resize(_actions.size())
	state.first = -1
	state.last = -1
	for i in _actions.size():
		_plan.append({})
		_place(i, INF, INF, INF)
		if not _skips(_actions[i]):
			state.last = i
			state.first = i if state.first < 0 else state.first
	state.way.park = _park()
	_ahead_pace = String(setting("pace")) == "ahead"


## A plan made: counted, and the nib's way walked again from the first action.
func _replanned() -> void:
	state.rev += 1
	state.way.forget()


## The voice's words so far, matched by the spine, and the plan made again when more came - or, with none new, where a write's end
## guessed from words not heard yet is overtaken in a pause before they come.
func take_words(words: Array, _again: bool) -> void:
	var grown := words.size() != spine_st.built_n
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

## When each action happens. A written item starts as its dictation's first word is said (the pen down [member Timing.lead]
## before it) and ends as the words do, between [constant PenPlan.MAX_PACE] and [constant PenPlan.MIN_PACE] of the pen's own
## pace, never before the one before it has ended; a drawing goes on past its words ([method _drawn_by]). An item with no
## dictation, and a strike, are performed in the rest before the next words. A point is there as its word is said, held to its
## sentence's end. A page turn comes in the rest before the item that needs it, never over writing still going on nor before
## the pen is off the page ([constant PenPlan.PARK_CLEAR]). No action begins before the nib can get there from the last ([method
## _way]); an action whose words have not arrived waits. What [member _held] keeps of the past is kept: a start, a turn, a done
## action's end; one under way ends no sooner than the pen can finish it from where it is.
func _build_plan() -> void:
	_replanned()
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
			end = clampf(said - lead if said < INF else maxf(_guess(after + span - 1, true) - lead, _now + times.guess_ahead),
				start + write / PenPlan.MAX_PACE, start + write / PenPlan.MIN_PACE)
			end = _paced_end(i, start, end)
			if String(a["kind"]) == "draw":
				end = maxf(end, minf(start + write / times.draw_pace, _drawn_by(i)))
			if said == INF and end < start + write / PenPlan.MIN_PACE - 0.01:
				# (made again a little before it comes, so the guess is never taken for the write being done)
				_guessed_until = minf(_guessed_until, end - times.guess_ahead * 0.5)
		elif String(a["kind"]) == "point":
			var t0 := _word_t0(after)
			if t0 == INF:
				break
			start = float(held.get("start", maxf(t0, ready)))
			var said := _word_t1(after + maxi(span, 1) - 1)
			# held past its words where the script rests the voice for it
			end = maxf((said if said < INF else start + float(span) * Manuscript.VOICE_WORD) + float(a.get("linger", 0.0)),
				start + times.point_least)
			if i + 1 < _actions.size():
				var next := _word_t0(int((_actions[i + 1] as Dictionary).get("after", 0)))
				if next < INF:
					end = maxf(minf(end, next - times.lead - PenPlan.REACH_EASE), start + 0.3)
		else:
			var before := _word_t1(after - 1) if after > 0 else maxf(format.feed.intro_hold, 0.6) + _blank() - 0.25
			if before == INF:
				break
			# an action the writer decides on first (a strike, its `decide`): the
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
			# ...and what waits a while once the page is over (a drawing, for the camera: its `settle`)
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


## How long the nib needs to get from action [param last] to action [param next]: its way at the pen's travel, none for a
## point at nothing on its page, which the pen leaves be. [method _build_plan] leaves it between them, so no reach is squeezed
## into nothing.
func _way(last: int, next: int) -> float:
	var b: Dictionary = _actions[next]
	if _skips(b):
		return 0.0
	var from := _park() if _parks(last, next) else _point(_actions[last], false)
	return _travel(from.distance_to(_point(b, true)))


## How long the nib takes over [param px] of the page between two actions (its `travel`).
func _travel(px: float) -> float:
	return PenPlan.hand_reach(px) if String(setting("travel")) == "hand" else PenPlan.reach(px)


## The latest drawing [param i] may end: as the talk about it ends (a drawing with none, the next mark right after its
## line, has the voice's rest before it), and [member Timing.draw_settle] and the nib's way before the pen's next action is due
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
			due -= times.lead
		elif kind != "point":
			due = _guess(after - 1, true) + 0.25
		if bool(b.get("turn", false)):
			var back := PenPlan.TURN * PenPlan.PARK_BACK + _travel(_park().distance_to(_point(b, true)))
			due = minf(due - _way(i, j), due - back - 0.1 - PenPlan.PARK_CLEAR)
		else:
			due -= _way(i, j)
		return minf(by, due - times.draw_settle)
	return by


## When spoken word [param si] begins (or [param ends]): heard, or guessed at the voice's own pace on from the last word heard,
## never sooner than now; INF before any is ([method SpineState.guess]).
func _guess(si: int, ends: bool) -> float:
	return spine_st.guess(si, ends, _now)


## The pace the voice has kept, seconds a word ([method SpineState.kept_pace]).
func _pace() -> float:
	return spine_st.kept_pace()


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
				h["u"] = written(i)
		if not h.is_empty():
			held[i] = h
	_held = held


## When spoken word [param si] began and ended: INF while the voice has not reached it ([method SpineState.word_t0]).
func _word_t0(si: int) -> float:
	return spine_st.word_t0(si)


func _word_t1(si: int) -> float:
	return spine_st.word_t1(si)


## How far through its writing action [param i] is now, as the ink's own clock (seconds of [method Ink.schedule]): [method
## ink_time_now]'s, worked out once a moment. One under way when the plan was made again ([member _held]) goes on from what was
## written then, so the ink never goes back or jumps: ahead of the new plan, the rest of it spread over what the plan has left of
## it; behind it, catching up over [member Timing.catch_up] or what its quickest pace takes, whichever is longer.
func _ink_time(i: int) -> float:
	return state.ink_time(i, _now)


## How long action [param i] takes the pen: its ink's, else what the script gave it (the page's).
func _length(i: int) -> float:
	return page_st.length_of(i)


## The times of the [param span] words from [param after]: [t0s, t1s], a word not heard yet placed after the last that was
## and never sooner than now - the voice has not said it - a word of the voice's own pace apart ([method _pace]).
func _dictation(after: int, span: int, start: float) -> Array:
	var t0s := PackedFloat32Array()
	var t1s := PackedFloat32Array()
	var last := start + times.lead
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
## desk is seen first, that long after the title has gone and the pen over the page after it ([method PageState.in_hand_by]).
func _first_floor() -> float:
	var seen: Variant = setting("desk_seen")
	var opened := float(_by("page_opening").call("page_opening")) if seen != null else INF
	return page_st.in_hand_by(opened + float(seen), float(format.asked("camera_lead", [], 0.0))) if opened < INF else -INF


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
		return float(n) * Manuscript.VOICE_WORD
	return clampf(tn - t0, 0.0, float(n) * Manuscript.VOICE_WORD * 2.0)


# --- the pace ----------------------------------------------------------------------------------------------------------------

## When dictated action [param i] may begin, its first word said at [param t0] (INF while it is not): as it is said, a little
## before (the pen's lead). Written ahead, a line begins as the voice begins the word [constant PenPlan.AHEAD_WORDS] before its
## first; a paragraph the voice waits for, as the voice gets to it (its first word less the rest the voice took there,
## `gate_rest`); a page to turn, once the voice has read the page and the page is turned. Under a picture, and anything but a
## line, as it is said. INF holds the plan there until it is known.
func _due(i: int, t0: float) -> float:
	var a: Dictionary = _actions[i]
	if not _ahead_pace or String(a["kind"]) != "pad-text" or pictured(a):
		return t0 - times.lead if t0 < INF else INF
	if t0 == INF:
		return INF
	var k0 := int(a["after"])
	var due := t0
	match String(a.get("gate", "")):
		"voice":
			due = t0 - float(a.get("gate_rest", 0.0))
		"turn":
			var read := _word_t1(k0 - 1)
			due = read + PenPlan.TURN_REST if read < INF else INF
		_:
			due = _word_t0(k0 - PenPlan.AHEAD_WORDS) if k0 >= PenPlan.AHEAD_WORDS else t0
	return maxf(due, resume_floor(k0))


## When action [param i], begun at [param start], ends, [param end] as the plan has it. On its way, a write is done when its way
## is ([method write_way]), its words all heard; until they are, as the plan guesses - and never before its way has done what
## the words heard so far allow; a write with no words of its own (a sketch, a mark) is made at its quickest, done
## when its ink is. Written ahead, as [method _ahead_end].
func _paced_end(i: int, start: float, end: float) -> float:
	if _ahead_pace:
		return _ahead_end(i, start, end)
	var a: Dictionary = _actions[i]
	if String(a["kind"]) in PenPlan.WRITES and (a.get("own", PackedInt32Array()) as PackedInt32Array).is_empty():
		return start + maxf(_length(i) / (PenPace.PACE_MOST if String(a["kind"]) == "draw" else PenPace.PACE_MOST_WORDS), 0.3)
	var w := write_way(i, start)
	return maxf(float(w["done"]), start + 0.3) if bool(w.get("whole", false)) else maxf(end, float(w["done"]))


## When a line written ahead ends: as the voice ends the word [constant PenPlan.AHEAD_WORDS] before its last, never quicker
## than [constant PenPlan.QUICKEST] its ink's own time nor slower than the slowest pen; a sketch, as its words end, no quicker
## than [method PenPlan.draw_pace], and one drawn alone, or one its mark gives a time, in [method PenPlan.drawn_alone]; one
## under a picture, and anything else, [param end] as the plan has it. A line runs on into the voice's pause after it ([method
## runs_on_to]).
func _ahead_end(i: int, start: float, end: float) -> float:
	var a: Dictionary = _actions[i]
	if String(a["kind"]) == "draw" and (int(a.get("span", 0)) == 0 or a.has("drawn_in")):
		# a sketch drawn alone, in the rest the voice waits for it (a dense one dashed off), or in its mark's own time
		# (its `drawn_in`)
		return start + PenPlan.drawn_alone(float(a.get("write", 0.0)), float(a.get("drawn_in", PenPlan.DRAW_ALONE)))
	if String(a["kind"]) == "draw" and int(a.get("span", 0)) > 0:
		# a sketch dashed off where its ink outruns its words ([method PenPlan.draw_pace], the pace the voice's rest after
		# them was sized by); then drawn as slowly as the next line leaves it time for
		var said := _word_t1(int(a["after"]) + int(a["span"]) - 1)
		if said == INF:
			return end
		var ink := float(a.get("write", 0.0))
		return clampf(said, start + ink / PenPlan.draw_pace(ink, said - start), start + ink / PenPlan.MIN_PACE)
	if String(a["kind"]) != "pad-text" or pictured(a) or int(a.get("span", 0)) <= 0:
		return end
	var write := float(a.get("write", 0.0))
	var times: Array = ahead_times(a, start)
	var wanted: float = maxf((times[1] as PackedFloat32Array)[int(a["span"]) - 1], runs_on_to(i))
	return clampf(wanted, start + write / PenPlan.QUICKEST, start + write / PenPlan.MIN_PACE)


## How much sooner than its words written action [param i] may begin, the pen free: on its way, as early as [constant
## PenPace.AHEAD_MOST] words before its own (its way says when its ink does); written ahead, none.
func _early(i: int) -> float:
	if _ahead_pace:
		return 0.0
	var after := int((_actions[i] as Dictionary).get("after", 0))
	var first: Variant = _word_t0(after)
	var soonest: Variant = _word_t0(maxi(after - int(PenPace.AHEAD_MOST), 0))
	if first == INF or soonest == INF:
		return 0.0
	return maxf(_due(i, first) - _lead_of(i) - soonest, 0.0)


## When action [param i] ends now that a page turned for it has moved its start to [param start]: on its way, paced again;
## written ahead, [param end], moved with it.
func _replanned_end(i: int, start: float, end: float) -> float:
	return end if _ahead_pace else _paced_end(i, start, end)


## The quickest action [param i] is ever done, against the hand's pace: one under way when the plan is made again ends no
## sooner than the rest of it takes at this. Written ahead, a sketch is drawn up to [constant PenPlan.DRAW_QUICKEST] ([method
## PenPlan.draw_pace], [method PenPlan.drawn_alone]).
func _quickest(i: int) -> float:
	return PenPlan.DRAW_QUICKEST if _ahead_pace and String((_actions[i] as Dictionary)["kind"]) == "draw" \
		else PenPlan.MAX_PACE


## How many words a written line keeps ahead of the voice by its lead ([method _lead_of]): on its way, [constant
## PenPlan.AHEAD_WORDS], where the pen is meanwhile its way's; written ahead, none - its words' times are the voice's that many
## words back ([method ahead_times]).
func _ahead() -> int:
	return 0 if _ahead_pace else PenPlan.AHEAD_WORDS


## How long the page lies blank after the intro before anything is done on it (seconds): on its way, the settle the voice rests
## on at the desk ([constant Openings.SETTLE]); written ahead, [constant PenPlan.BLANK_PAGE].
func _blank() -> float:
	return PenPlan.BLANK_PAGE if _ahead_pace else Openings.SETTLE


## When a first stroke not placed yet is due ([method PageState.pick_up]): written ahead, at the end of the page's blank, from
## when the page is first seen sharp; INF on its way (the pen lies until the first action is placed).
func first_guess() -> float:
	if not _ahead_pace:
		return INF
	var opening := float(_by("page_opening").call("page_opening"))
	return opening + PenPlan.BLANK_PAGE if opening < INF else INF


## Does the pen get out of the way between action [param last] and action [param next] (-1: the lesson's end)? For a page [param
## next] turns, and for a still wherever it begins between the two (`still_between`): a hand waiting, however long, rests where it
## stopped, the way back to the page shortest from there. Read off the script, never the voice's times, so it never changes its
## mind as a voice's words arrive.
func _parks(last: int, next: int) -> bool:
	if next >= 0 and bool((_actions[next] as Dictionary).get("turn", false)):
		return true
	var still := _by("still_between")
	if still == null:
		return false
	var a: Dictionary = _actions[last]
	var to := spine_st.spoken_n if next < 0 else int((_actions[next] as Dictionary).get("after", 0))
	return bool(still.call("still_between", int(a.get("after", 0)) + int(a.get("span", 0)), to))


## How far through its writing action [param i] is at [param t] by the plan alone, 0 to 1: on its way, a write on its way
## ([method write_way]); written ahead, a line by the elastic dictation over its words' times [constant PenPlan.AHEAD_WORDS]
## words back ([method ahead_times]); anything else (a line under a picture too) as it is said ([method _said_share]).
func _share(i: int, t: float) -> float:
	var a: Dictionary = _actions[i]
	if _ahead_pace:
		if String(a["kind"]) == "pad-text" and not pictured(a) and int(a.get("span", 0)) > 0:
			var start := float(_plan[i]["start"])
			var times: Array = ahead_times(a, start)
			return PenPlan.elastic(t, start, float(_plan[i]["end"]), times[0], times[1])
	elif a.has("map"):
		return PenPace.at(write_way(i, float(_plan[i]["start"])), t)
	return _said_share(i, t)


## How far through action [param i] is at [param t] as its words are said: the elastic pen keeping time with them, that much
## early where it leads ([method _lead_of]); one with no words, over its time.
func _said_share(i: int, t: float) -> float:
	var a: Dictionary = _actions[i]
	var start := float(_plan[i]["start"])
	var end := float(_plan[i]["end"])
	var span := int(a.get("span", 0))
	if span <= 0:
		return clampf((t - start) / maxf(end - start, 0.01), 0.0, 1.0)
	var lead := _lead_of(i)
	var times := _dictation(int(a["after"]), span, start + lead)
	if lead > 0.0:
		var t0s: PackedFloat32Array = times[0]
		var t1s: PackedFloat32Array = times[1]
		for j in t0s.size():
			t0s[j] -= lead
			t1s[j] -= lead
		times = [t0s, t1s]
	return PenPlan.elastic(t, start, end, times[0], times[1])


## How much of action [param i] is written now, 0 to 1. A write on its way, its way's - all of it once the plan has it done and
## the way has too, so no ink is put down at once; a strike over its ink's time; anything else, done once past its end (asked of
## every action on the page every frame, where the dictation is worked out word by word), else its ink so far.
func written(i: int) -> float:
	var a: Dictionary = _actions[i]
	if not _ahead_pace and a.has("map"):
		return clampf(_share(i, _now), 0.0, 1.0)
	if String(a["kind"]) == "strike":
		return clampf((_now - float(_plan[i]["start"])) / maxf(float(a["write"]), 0.01), 0.0, 1.0)
	if _now >= float(_plan[i]["end"]):
		return 1.0
	var length := _length(i)
	return 1.0 if length <= 0.0 else clampf(_ink_time(i) / length, 0.0, 1.0)


## How far through its writing action [param i]'s ink the pen is now (seconds), worked out for [method PenState.ink_time]. A
## write on its way, on its way, which a plan made again starts where the pen was ([method write_way]) - nothing to catch up.
## Else one under way when the plan was made again ([member _held]) goes on from what was written then: behind where the plan
## made again has it (words came that it was waiting for), it catches up, eased, at most at its quickest, and keeps with the
## plan from there; ahead of it, the rest spread over what the plan has left of it.
func ink_time_now(i: int) -> float:
	var u := _share(i, _now)
	if not _ahead_pace and (_actions[i] as Dictionary).has("map"):
		return _length(i) * u
	var h: Dictionary = _held.get(i, {})
	if h.has("u"):
		var at := float(h["at"])
		var u0 := float(h["u"])
		var from := _share(i, at)
		if u0 < from - 0.001:
			var catch := maxf((from - u0) * _length(i) / PenPlan.MAX_PACE, times.catch_up)
			return _length(i) * lerpf(u0, maxf(u, from), PenWay.smooth(clampf((_now - at) / catch, 0.0, 1.0)))
		var rest := (u - from) / (1.0 - from) if from < 0.98 else (_now - at) / maxf(float(_plan[i]["end"]) - at, 0.01)
		u = u0 + (1.0 - u0) * clampf(rest, 0.0, 1.0)
	return _length(i) * u


## Write [param i]'s way from [param start] ([method PenPace.path]): its map, its own words' times as heard (INF not yet), the
## words before its first, its ink and its quickest (a line of words' or a drawing's) - and, under way when the plan was made
## again ([member _held]), from where the pen was then. Kept for the plan it was made for.
func write_way(i: int, start: float) -> Dictionary:
	var held: Dictionary = _held.get(i, {})
	var drawn := 0.0
	if held.has("u") and held.has("at"):
		start = float(held["at"])
		drawn = float(held["u"])
	var kept: Dictionary = _ways.get(i, {})
	if int(kept.get("rev", -1)) == state.rev and float(kept.get("start", NAN)) == start:
		return kept["way"]
	var a: Dictionary = _actions[i]
	var own: PackedInt32Array = a.get("own", PackedInt32Array())
	var said: Array = []
	for k in own:
		var t0: Variant = _word_t0(k)
		var t1: Variant = _word_t1(k)
		said.append(Vector2(t0, t1) if t0 < INF and t1 < INF else Vector2(INF, INF))
	var before := PackedFloat32Array()
	var first := own[0] if not own.is_empty() else int(a.get("after", 0))
	for b in int(PenPace.AHEAD_MOST):
		before.append(_word_t0(first - 1 - b) if first - 1 - b >= 0 else INF)
	var got := PenPace.path(a.get("map", PackedVector2Array([Vector2.ZERO, Vector2(1.0, 1.0)])), said, before, _length(i), start,
		drawn, PenPace.PACE_MOST if String(a["kind"]) == "draw" else PenPace.PACE_MOST_WORDS)
	_ways[i] = {"rev": state.rev, "start": start, "way": got}
	return got


## Is line [param a] read under a picture (`pictured_at`) - where nobody reads along, and the pen keeps
## with the voice as it is said?
func pictured(a: Dictionary) -> bool:
	var by := _by("pictured_at")
	return by != null and bool(by.call("pictured_at", int(a.get("after", 0))))


## Does a hesitation follow spoken word [param k] (`hesitates_after`)?
func _hesitates(k: int) -> bool:
	var by := _by("hesitates_after")
	return by != null and bool(by.call("hesitates_after", k))


## The soonest the pen may write spoken word [param k]: [constant PenPlan.RESUME_LEAD] before the voice goes on from a
## hesitation that comes between the word the voice is on as the pen writes it ([constant PenPlan.AHEAD_WORDS] back) and the
## word itself; -INF for none.
func resume_floor(k: int) -> float:
	var soonest := -INF
	for h in range(maxi(k - PenPlan.AHEAD_WORDS, 0), k):
		if _hesitates(h):
			var on := _word_t0(h + 1)
			if on == INF:
				on = _guess(h + 1, false)
			soonest = maxf(soonest, on - PenPlan.RESUME_LEAD)
	return soonest


## The times the pen writes line [param a]'s spoken words by, begun at [param start]: `[t0s, t1s]` - each word the voice's word
## [constant PenPlan.AHEAD_WORDS] before it, never before the line may begin (the first words of a paragraph the voice waits
## for, written as it gets there), nor past a hesitation before the pen is taken up again ([method resume_floor]). A word said
## before the line begins is written at the pen's quickest: no sooner than [constant PenPlan.QUICKEST] the ink's time from the
## line's start (given the start for all of them, the elastic pen would smooth them over its window and write the first words
## of a line behind the voice).
func ahead_times(a: Dictionary, start: float) -> Array:
	var t0s := PackedFloat32Array()
	var t1s := PackedFloat32Array()
	var k0 := int(a["after"])
	var last := start
	var ends: PackedFloat32Array = a.get("ends", PackedFloat32Array())
	for j in int(a["span"]):
		var k := k0 + j - PenPlan.AHEAD_WORDS
		var w0 := _word_t0(k) if k >= 0 and (String(a.get("gate", "")) == "" or k >= k0) else -INF
		var w1 := _word_t1(k) if w0 > -INF else -INF
		if w0 == INF or w1 == INF:
			w0 = last + 0.05
			w1 = w0 + Manuscript.VOICE_WORD * 0.9
		var resume := resume_floor(k0 + j)
		if resume > w0:
			w1 = maxf(w1, resume + (w1 - w0))
			w0 = resume
		if w0 < start:
			w0 = maxf(w0, start + (ends[j - 1] if j > 0 and j - 1 < ends.size() else 0.0) / PenPlan.QUICKEST)
			w1 = maxf(w1, start + (ends[j] if j < ends.size() else 0.0) / PenPlan.QUICKEST)
		t0s.append(maxf(w0, start))
		t1s.append(maxf(w1, start + 0.01))
		last = t1s[t1s.size() - 1]
	return [t0s, t1s]


## When line [param i] may end at the latest and the next still begin on time: as the nib must leave for it, where the next
## line of the paragraph begins as the voice begins the word [constant PenPlan.AHEAD_WORDS] before its first; -INF where it
## begins otherwise (a turn, a paragraph the voice waits for, under a picture), across a hesitation (the writer stops there
## too, [method resume_floor]), or before that word is heard. A line ends as the voice ends the word two before its last; where
## that word ends a sentence, the line is written on into the pause after it so the pen does not stand at the line's end
## through it (inside a line the elastic pen slows through the same pause, [method PenPlan.elastic]).
func runs_on_to(i: int) -> float:
	if i + 1 >= _actions.size():
		return -INF
	var a: Dictionary = _actions[i]
	var b: Dictionary = _actions[i + 1]
	if String(b["kind"]) != "pad-text" or int(b.get("span", 0)) <= 0 or bool(b.get("turn", false)) \
			or bool(b.get("para", false)) or not String(b.get("gate", "")).is_empty() or pictured(b):
		return -INF
	var k1 := int(b["after"])
	if k1 != int(a["after"]) + int(a["span"]) or k1 < PenPlan.AHEAD_WORDS:
		return -INF
	for h in range(maxi(k1 - PenPlan.AHEAD_WORDS - 1, 0), k1):
		if _hesitates(h):
			return -INF
	var due := _word_t0(k1 - PenPlan.AHEAD_WORDS)
	return due - _way(i, i + 1) if due < INF else -INF


# the page's answers: where an action begins or ends ([member PageState.point_of])
func _point(a: Dictionary, first: bool) -> Vector2:
	return page_st.point_of.call(a, first)


func _target(a: Dictionary) -> Rect2:
	return page_st.target_box(a)


func _park() -> Vector2:
	return page_st.park()


# --- the nib -----------------------------------------------------------------------------------------------------------------

## Where the nib is now, on the page (px), and how high above it (m): its way through the actions ([PenWay]) - writing, the
## page's nib; between strokes it lifts and travels; between actions it waits and reaches the next as it begins; before the
## first, it waits over its first stroke ([method way_before]).
func pen_at() -> PenWay.Nib:
	return state.way.at(_now)


# what the pen's way asks ([PenWay]): the actions, where each begins and ends, and the way between them
func way_count() -> int:
	return _actions.size()


## Action [param i] placed: it starts at [param start], ends at [param end] and turns its page at [param turn_at] (seconds, INF
## while not placed), in the plan's dictionary and its typed arrays alike.
func _place(i: int, start: float, end: float, turn_at: float) -> void:
	_plan[i] = {"start": start, "end": end, "turn_at": turn_at}
	state.start[i] = start
	state.end[i] = end
	state.turn_at[i] = turn_at


func way_skip(i: int) -> bool:
	return _skips(_actions[i])


func way_start(i: int) -> float:
	return state.start[i]


func way_end(i: int) -> float:
	return state.end[i]


func way_point(i: int, first: bool) -> Vector2:
	return _point(_actions[i], first)


func way_down(i: int) -> float:
	return Pen.POINT_LIFT if String((_actions[i] as Dictionary)["kind"]) == "point" else 0.0


func way_turn(i: int) -> bool:
	return bool((_actions[i] as Dictionary).get("turn", false))


func way_turn_at(i: int) -> float:
	return state.turn_at[i]


func way_parks(last: int, next: int) -> bool:
	return _parks(last, next)


func way_travel(px: float) -> float:
	return _travel(px)


func way_rest_near(p: Vector2) -> Vector2:
	return page_st.rest_near(p)


## Where the nib is as it does action [param i] ([member PageState.nib_during]).
func way_during(i: int, start: float) -> PenWay.Nib:
	return page_st.nib_during.call(_actions[i], i, start, state)


## Before the first thing is done the nib waits over its first stroke; with nothing to do at all, where the page says
## ([method PageState.head]).
func way_before() -> PenWay.Nib:
	var i := state.first
	return PenWay.Nib.new(page_st.head() if i < 0 else _point(_actions[i], true), Pen.REST_LIFT)
