extends FormatPart
class_name SpinePart

## SpinePart - what every scripted format repeats (next/formats_as_data.md, "The spine"): it follows the heard words ([member
## follower]), has the acts placed by the placing part the definition names (the part answering `place` and `forget_begun`, e.g.
## [RestsPart]) and asks the format what follows from where they fell (its `planned()`), again only as more is heard; and it
## answers the opening and the close: the fades and the black (`fade` acts: `to` black or up, over `secs`), the opening's moment
## (a settle before the first word or the first act, [method Openings.settle]), where the close begins (the last word and what is
## done after it) and the focus pull as the black has it. The format hands it the words its document says ([method begin]).
##
## A pure function of the acts as placed ([method Format.act_plan]) and the words heard: a render draws what the live reading
## drew. More heard far ahead of the show's time changes nothing seen or heard yet: in the app the plan is made again as the
## reading comes within `plan_ahead` of what it knows, never for every sentence a paused reading makes; a render and a test make
## it at once.
##
## Test: tests/dispatch/dispatch_check.gd, tests/dispatch/dispatch_seek_check.gd (the Dispatch desk's plan and its blacks).

const FIELDS := {
	"plan_ahead": {"label": "Plan ahead", "type": "num", "default": 60.0,
		"blurb": "How far ahead of the show's time the plan knows the reading before more heard makes it again (seconds)."},
	"word_est": {"label": "A word", "type": "num", "default": 0.4,
		"blurb": "A word not heard yet is reckoned said this long after the one before it (seconds)."},
	"black_lead": {"label": "Black from", "type": "num", "default": 0.6,
		"blurb": "A show that opens in the black goes down to it from this long before its opening, as its title goes (seconds)."},
	"black_tail": {"label": "Black by", "type": "num", "default": 0.3,
		"blurb": "...and is black this long after it (seconds)."},
}

## The plan made at once in a test running in the tree, as in the app (a test that times what a live reading holds back).
static var away_in_tests := false

## The words as heard and matched to the script's.
var follower := ReadingFollower.new()
## How many words the script says, whether the reading began part way, whether the show opens in the black, which spoken words end
## a sentence.
var spoken_n := 0
var midway := false
var dark0 := false
var ends := PackedByteArray()
## How many words the plan was last made with (-1: none yet), and the end of the last word heard then.
var built_n := -1
var known_to := -INF
var _since := 0.0                # a mid-way start: how far into the reading it starts (s, the scrub bar's scale)
var _est_from := 0.0             # ...and where its first word falls on the steady voice's estimate (s)
var _fades := PackedInt32Array() # which acts are fades ([method fade_at]), for the acts in [member _fades_of]
var _fades_of: Array = []


## The script's words [param spoken] to follow (which of them end a sentence, [param sentence_ends]), from word [param from] where
## a reading started part way (-1 from the top; [param est] each word's moment as a steady voice says them, [param since] how far
## into the reading it starts), [param opens_dark] where the show opens in the black, [param part_way] where the reading began
## part way (its start found or not): nothing planned yet.
func begin(spoken: PackedStringArray, sentence_ends: PackedByteArray, from := -1, est := PackedFloat32Array(), since := 0.0,
		opens_dark := false, part_way := false) -> void:
	spoken_n = spoken.size()
	ends = sentence_ends
	midway = part_way or from > 0
	dark0 = opens_dark
	built_n = -1
	follower.reset(spoken, from, est)
	_since = maxf(since, 0.0) if from > 0 else 0.0
	_est_from = est[from] if from > 0 and from < est.size() else 0.0


## The words heard so far, matched, and the plan made again where more came ([param again]: the show was sought back, and what had
## begun lets go).
func take_words(words: Array, again: bool) -> void:
	var placer := _placer()
	if again:
		if placer != null:
			placer.call("forget_begun")
		built_n = -1
	var grown := words.size() != built_n
	var more := built_n > 0 and words.size() > built_n
	if grown and not more and placer != null:
		placer.call("forget_begun")
	follower.extend(words)
	if not grown:
		return
	var now := format.now() if format != null else 0.0
	if more and is_inside_tree() and (away_in_tests or not ShowFeed.render_waits()) \
			and known_to - now > float(setting("plan_ahead")):
		return
	built_n = words.size()
	plan()


## The plan made again: every act placed by the placing part against the words heard, then what follows from where they fell, the
## format's (its `planned()`).
func plan() -> void:
	var known := follower.known_last()
	var heard := word_t1(known) if known >= 0 else INF
	known_to = heard if heard < INF else -INF
	var placer := _placer()
	if placer != null:
		placer.call("place", follower, spoken_n, format.now() if format != null else 0.0)
	if format != null and format.has_method("planned"):
		format.call("planned")


func _placer() -> FormatPart:
	if format == null:
		return null
	for p in format.parts:
		if p.has_method("place") and p.has_method("forget_begun"):
			return p
	return null


## When spoken word [param si] began and ended being said, INF where it is not heard yet.
func word_t0(si: int) -> float:
	return INF if si < 0 or si >= follower.said0.size() or follower.said0[si] == ReadingFollower.NO_TIME else follower.said0[si]


func word_t1(si: int) -> float:
	return INF if si < 0 or si >= follower.said1.size() or follower.said1[si] == ReadingFollower.NO_TIME else follower.said1[si]


## When spoken word [param si] is about to be said, as near as the words heard so far tell: the last heard word's end, and
## `word_est` a word after it.
func said_by(si: int) -> float:
	var k := mini(si, spoken_n) - 1
	while k >= 0 and word_t1(k) == INF:
		k -= 1
	var from := word_t1(k) if k >= 0 else (format.now() if format != null else 0.0)
	return from + float(si - maxi(k, 0)) * float(setting("word_est"))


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


## The words as followed ([method Format.words_followed]).
func followed() -> Dictionary:
	return {"follower": follower, "spoken_n": spoken_n, "midway": midway, "heard_n": maxi(built_n, 0), "ends": ends}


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
## the first act, so the world is seen whole first, never under the title; INF until either is placed.
func opening() -> float:
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var first := word_t0(0)
	for i in mini(t0.size(), acts.size()):
		if int((acts[i] as Dictionary)["after"]) == 0 and t0[i] < first:
			first = t0[i]
	return first - Openings.settle(first) if first < INF else INF


## The opening part's answers ([OpeningPart], through [method Format.asked]): the settle before the world opens, its focus pull as
## the black has it, where the close begins (the last word and what is done after it), and its own blacks over the fades.
func opening_at() -> float:
	return opening()


func pull_at(t: float, at: float, _pull_was: float) -> float:
	return pull(t, at)


func close_from() -> float:
	var last := follower.known_last()
	if spoken_n == 0 or last < spoken_n - 1:
		return INF
	return follower.st1[last] + after_last()


func brightness_scale(t: float) -> float:
	return 1.0 - fade_at(t)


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
## them and down to black as the title goes (from `black_lead` before the opening to `black_tail` after it), and up while the
## opening is not known; with neither, black from the start. A reading started part way is past it: its fades decide.
func opened_black(t: float) -> float:
	if midway:
		return 0.0
	if not Openings.titled(format.feed.opening) and not Openings.blurred(format.feed.opening):
		return 1.0
	var at := opening()
	if at == INF:
		return 0.0
	var lead := float(setting("black_lead"))
	return smoothstep(0.0, 1.0, (t - (at - lead)) / (lead + float(setting("black_tail"))))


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
	return minf(at + float(setting("black_tail")), t0[i]) if at < INF else t0[i]


## Where the eye turns, made again from where the acts fell: every part's looks for each act ([method Format.part_looks]) and the
## format's own (its `looks_for(i, spot)`), what happens in the black unseen (a fade up aside); settled and handed to the part
## that turns the eye (answering `settle` and `look_at`, e.g. [AttentionPart]), the format's last word on them first (its
## `looks_settled(looks)`). [param spot]: where to look for a key ([method Format.part_looks]'s).
func looks(spot: Callable) -> void:
	var eye: FormatPart = null
	for p in format.parts:
		if p.has_method("settle") and p.has_method("look_at"):
			eye = p
	if eye == null:
		return
	var plan := format.act_plan()
	var acts: Array = plan.get("acts", [])
	var t0: PackedFloat32Array = plan.get("t0", PackedFloat32Array())
	var out: Array = []
	for i in mini(acts.size(), t0.size()):
		var a: Dictionary = acts[i]
		var t := t0[i]
		# what happens in the black is unseen (the clock it comes up on aside): it turns the eye to nothing
		if t == INF or bool(a.get("dark", false)) or (String(a["kind"]) != "fade" and fade_at(t) >= 0.999):
			continue
		var n0 := out.size()
		out.append_array(format.part_looks(i, spot))
		if format.has_method("looks_for"):
			out.append_array(format.call("looks_for", i, spot))
		if out.size() > n0:
			(out.back() as Dictionary)["kind"] = String(a["kind"])
			(out.back() as Dictionary)["i"] = i
	var home: Dictionary = spot.call("home", 0.0)
	out = eye.call("settle", out, home)
	if format.has_method("looks_settled"):
		format.call("looks_settled", out)
	eye.call("look_at", out, home)


## The words' captions are the spine's to say ([method captioned]): handed to the subtitles where they ask.
func bind_captions(subs) -> bool:
	if subs != null and "captions" in subs:
		subs.captions = captioned
	return false


## Whether the words [param w0] to [param w1] (the subtitles' own) are captioned: speech is, unless a picture covers the frame
## (the format's `covered()`) or every word of it is shown elsewhere - each part's `shown_words()` (`{spoken word: true}`: typed
## on a glass as it is said, lit on a page as it is read off it).
func captioned(w0: int, w1: int, _t: float) -> bool:
	if bool(format.asked("covered", [], false)):
		return true
	var map: Array = follower.map
	var shown := {}
	var asked := false
	for w in range(w0, w1 + 1):
		var si := int(map[w]) if w >= 0 and w < map.size() else -1
		if si < 0:
			continue
		if not asked:
			for p in format.parts:
				if p.has_method("shown_words"):
					shown.merge(p.call("shown_words"))
			asked = true
		if not shown.has(si):
			return true
	return false
