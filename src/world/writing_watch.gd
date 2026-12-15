extends RefCounted
class_name WritingWatch

## WritingWatch - what a camera over a sheet looks at while it is written on: how close it is, the place on the page it frames,
## when it opens, and what each moment makes of its pace. A pure function of the page, the pen's plan and the words heard
## ([PageState], [PenState], [SpineState]) but for three things it remembers, each forgotten by a jump in time: the turn it has
## begun to let go for, the still it is in and since when.
##
## It looks at the line being written, as far ahead as the camera looks, since its springs are late: a drawing at its middle, a
## line of writing at its baseline, a point at what it points at. Wide before the pen is picked up, as a page turns and once it is
## over. The rest is asked for by the row ([constant SCHEMA]), each off at its default:
##
## - `arc`: close over each page as one slow move, in once the page has come up and out again before it turns, however the pen
##   rests. A turn not planned yet is guessed from the pace the voice has kept and the rests the script writes ([member
##   PageState.rests]); once it has begun to let go it never comes in again for a guess moved later.
## - `catch`: held on a drawing from just before the pen begins it, till the writing under it is too far below; then let go
##   toward the writing no quicker than `let_go`.
## - `away`: turned to what the pen does off the line (a point, a tap) this long before it, and back a little (`lens`) for a pen
##   held up to the lens.
## - `still`: over a still ([member PageState.stills_from]), close on the last drawing on the page, its wander stopped.
##
## Held by [WritingFramingPart]. Test: tests/world/writing_watch_unit.gd, tests/world/letter_check.gd.

## Where a reading of a page is and what it runs from and to, all three on one measure: seconds, or a share of its words; how many
## words there are to it (INF: not asked).
class Reading:
	var at := 0.0
	var from := 0.0
	var to := 1.0
	var words := INF


	static func through(share: float, of_words := INF) -> Reading:
		var r := Reading.new()
		r.at = share
		r.words = of_words
		return r


## How close a page is come to over its reading (0 wide, 1 close): in over `rises` once `arrives` past its start, out over `falls`
## till `before` its end, less for a page under `full` words.
class Arc:
	var arrives := 0.0
	var rises := 0.0
	var falls := 0.0
	var before := 0.0
	var full := 0.0

	static func of(rise: float, fall: float, full_at := 0.0) -> Arc:
		var a := Arc.new()
		a.rises = rise
		a.falls = fall
		a.full = full_at
		return a


	func close(r: Reading) -> float:
		return FlatShot.arc(r.at, r.from + arrives, r.to - before if r.to < INF else INF, rises, falls) \
			* (clampf(r.words / full, 0.25, 1.0) if full > 0.0 else 1.0)


const ARC := {
	"arrive": {"type": "seconds", "default": 1.0, "blurb": "It starts in this long after the page has come up..."},
	"in": {"type": "seconds", "default": 0.0, "blurb": "...over this long (0: no arc; close while the pen is in hand)..."},
	"out": {"type": "seconds", "default": 9.0, "blurb": "...and lets go over this long..."},
	"before": {"type": "seconds", "default": 7.0, "blurb": "...done this long before the page turns."}}
const CATCH := {
	"low": {"type": "number", "default": 0.0,
		"blurb": "How far under a drawing's middle the writing may go while it is held (px of the page; 0: never held on one)."},
	"top": {"type": "fraction", "default": 0.2, "blurb": "How high on the page it may stand for a drawing at its head."},
	"in": {"type": "seconds", "default": 1.0,
		"blurb": "On a page that opens on a drawing it is in this long after the turn's middle, never over the page's slow arc."},
	"spring": {"type": "times", "default": 0.5, "blurb": "Its springs' time while held, a share of their own."},
	"let_go": {"type": "number", "default": 30.0,
		"blurb": "Let go, its aim moves toward the writing this fast at most (px a second)..."},
	"ease": {"type": "seconds", "default": 2.0, "blurb": "...taking this long to get up to it..."},
	"lead": {"type": "seconds", "default": 3.0, "blurb": "...from this long before the line that is too far below begins."}}
const SCHEMA := {"type": "record", "fields": {
	"opens": {"type": "choice", "options": ["settle", "blank"], "default": "settle",
		"blurb": "When the page is first seen sharp: `settle`, a settle before the first word; `blank`, its empty page a while before the pen first touches it."},
	"over": {"type": "choice", "options": ["words", "pen"], "default": "words",
		"blurb": "When it stands back for good: once the last `words` are said, or the `pen` has done its last too."},
	"across": {"type": "choice", "options": ["line", "column"], "default": "line",
		"blurb": "What it follows across the page: the `line`'s own middle, or the `column`'s, so it moves down the page alone."},
	"sides": {"type": "pair", "default": [0.35, 0.65], "blurb": "How far to either side it may aim, shares of the page..."},
	"down": {"type": "pair", "default": [0.3, 0.72], "blurb": "...and how high and how low."},
	"under": {"type": "number", "default": 60.0,
		"blurb": "It aims this far under the line, so the line is over the frame's middle (px)."},
	"whole": {"type": "fraction", "default": 0.45, "blurb": "Where its wide look aims, a share down the page."},
	"turn": {"type": "map", "fields": {
		"back": {"type": "seconds", "default": 3.0, "blurb": "It stands back this long before a page turns..."},
		"after": {"type": "seconds", "default": 0.3, "blurb": "...till this long after..."},
		"whole": {"type": "fraction", "default": 0.36,
			"blurb": "...and aims this far down the page, where the page goes round."}},
		"default": {}, "blurb": "A page turn is seen whole."},
	"arc": {"type": "map", "fields": ARC, "default": {}, "blurb": "One slow move over each page."},
	"catch": {"type": "map", "fields": CATCH, "default": {}, "blurb": "Held on a drawing as it is made."},
	"away": {"type": "seconds", "default": 0.0,
		"blurb": "How early it turns to what the pen does off the line (0: only as it is done)."},
	"lens": {"type": "fraction", "default": 1.0, "blurb": "How close it stays at most while a pen is held up to it."},
	"still": {"type": "times", "default": 1.0,
		"blurb": "Its springs' time over a still and the run-up to it, a share of their own."}}}

## The row, read once into typed fields.
var opens_blank := false
var over_with_pen := false
var by_column := false
var side_from := 0.35
var side_to := 0.65
var down_from := 0.3
var down_to := 0.72
var under := 60.0
var whole := 0.45
var turn_back := 3.0
var turn_after := 0.3
var turn_whole := 0.36
var arc_arrive := 1.0
var arc_in := 0.0
var arc_out := 9.0
var arc_before := 7.0
var catch_low := 0.0
var catch_top := 0.2
var catch_in := 1.0
var catch_spring := 0.5
var let_go := 30.0
var let_go_ease := 2.0
var let_go_lead := 3.0
var away := 0.0
var lens := 1.0
var still_spring := 1.0

## What it watches, set by its owner: the page, the pen's plan and the words; how long the show holds its opening (s), for a page
## whose first word is not heard yet; and whether a pen is held up to the lens by then or soon.
var page: PageState
var pen: PenState
var words: SpineState
var held_for := 0.0
var lens_near: Callable = func(_now: float, _ahead: float) -> bool: return false
var _still_since := -1.0         # when the still it is in began (its wander's time), -1 for none
var _letting := {}                # a page -> the turn to it the camera lets go for, once it has begun to
var _letting_at := -INF          # ...as of this moment...
var _letting_of: Array = []      # ...for the actions then laid on the page

var _reading := Reading.new()    # where the page up now's is, in seconds, and how it is come close to: over its words, and
var _over_page: Arc              # held on a drawing from the turn's middle
var _onto_drawing: Arc
var _closes_rev := -1            # the plan the pen's last end was found in, and that end ([method closes])
var _pen_ends := -INF


## The drawing it is held on: the page's y it holds at the frame's middle, and when it begins to let go (NAN before then).
class Held:
	extends RefCounted
	var aim := 0.0
	var from := NAN


func _init(row: Dictionary = {}) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	var fields: Dictionary = SCHEMA["fields"]
	opens_blank = String(r["opens"]) == "blank"
	over_with_pen = String(r["over"]) == "pen"
	by_column = String(r["across"]) == "column"
	side_from = float(r["sides"][0])
	side_to = float(r["sides"][1])
	down_from = float(r["down"][0])
	down_to = float(r["down"][1])
	under = float(r["under"])
	whole = float(r["whole"])
	var turn: Dictionary = Schema.filled(r["turn"], fields["turn"])
	turn_back = float(turn["back"])
	turn_after = float(turn["after"])
	turn_whole = float(turn["whole"])
	var arc_row: Dictionary = Schema.filled(r["arc"], fields["arc"])
	arc_arrive = float(arc_row["arrive"])
	arc_in = float(arc_row["in"])
	arc_out = float(arc_row["out"])
	arc_before = float(arc_row["before"])
	_over_page = Arc.of(arc_in, arc_out)
	_over_page.arrives = arc_arrive
	_over_page.before = arc_before
	var held: Dictionary = Schema.filled(r["catch"], fields["catch"])
	catch_low = float(held["low"])
	catch_top = float(held["top"])
	catch_in = float(held["in"])
	_onto_drawing = Arc.of(catch_in + PenPlan.TURN * 0.5, arc_out)
	_onto_drawing.before = arc_before
	catch_spring = float(held["spring"])
	let_go = float(held["let_go"])
	let_go_ease = float(held["ease"])
	let_go_lead = float(held["lead"])
	away = float(r["away"])
	lens = float(r["lens"])
	still_spring = float(r["still"])


# --- the opening and the close ------------------------------------------------------------------------------------------------

## When the page is first seen sharp: a settle before the first word ([method Openings.settle]), or - opening on the blank page -
## [constant PenPlan.BLANK_PAGE] before the pen first touches it (as planned, else its first word less the voice's rest for it),
## which is its settle. INF until the first word is heard.
func opening() -> float:
	var t := words.word_t0(0)
	if t == INF:
		return INF
	if not opens_blank:
		return t - Openings.settle(t)
	var touch := pen.start[0] if not pen.start.is_empty() else INF
	var rest := float((page.actions[0] as Dictionary).get("gate_rest", 0.0)) if not page.actions.is_empty() else 0.0
	return (touch if touch < INF else t - rest) - PenPlan.BLANK_PAGE


## Is it over at the page's moment: the last word said, and (`over: pen`) the pen's last done.
func over() -> bool:
	var now := page.now
	if not words.said_all(now):
		return false
	if over_with_pen:
		for e: float in pen.end:
			if e > now:
				return false
	return true


## Where the close begins: where the words have it ([method SpineState.close_from]), or (`over: pen`) the pen's last done after
## them; INF while either is not known.
func closes() -> float:
	var t := words.close_from()
	if not over_with_pen or t == INF:
		return t
	if _closes_rev != pen.rev:
		_closes_rev = pen.rev
		_pen_ends = -INF
		for e: float in pen.end:
			_pen_ends = maxf(_pen_ends, e)
	return maxf(t, _pen_ends)


# --- the framing --------------------------------------------------------------------------------------------------------------

## What it frames at the page's moment, looking [param lead] seconds ahead.
func framing(lead: float) -> FlatShot.Framing:
	var f := _on_the_line(lead)
	var held := _held() if catch_low > 0.0 else null
	if arc_in > 0.0:
		f.k = arc(held != null)
	if by_column:
		f.line = Vector2(page.sheet.left + page.sheet.room(page.sheet.left) * 0.5, f.line.y)
	if held != null:
		_hold(f, held)
	if _still(f):
		return f
	if away > 0.0:
		_off_the_line(f)
	return f


## The line being written ([param lead] seconds on), and how close the pen alone would have it: wide until it is picked up,
## through a turn and once it is over.
func _on_the_line(lead: float) -> FlatShot.Framing:
	var f := FlatShot.Framing.new()
	f.top = down_from
	f.line = Vector2(page.sheet.px.x * 0.5, page.sheet.px.y * 0.5)
	var now := page.now
	var opened := opening()
	if opened < INF and now > opened - 1.0 and now > page.pick_up(pen).x - lead:
		f.k = 1.0
	var ahead := now + lead
	var up := page.pages(pen).x
	# the page's actions and the next's - an earlier page's frame nothing and turned long ago
	var near: Array = page.page_actions(up) + page.page_actions(up + 1)
	for i: int in near:
		var ta := pen.turn_at[i]
		if ta < INF and now > ta - turn_back and now < ta + PenPlan.TURN + turn_after:
			f.k = 0.0        # a turn, though what it turns for begins further ahead
			f.turn = true
		if pen.start[i] == INF or pen.start[i] > ahead:
			break
		if page.action_on_point[i]:
			var b := page.target_box(page.actions[i])
			if b.size.x >= 0.0 and page.action_page[i] == up:
				f.line = b.get_center()
		elif page.action_page[i] == up and page.action_on_line[i]:
			f.line = page.action_line[i]
	if over():
		f.k = 0.0
	return f


## [param f] turned to what the pen does off the line, under way or soon, as close as it was; and stood back for a pen held up to
## the lens, so it reads as a pen.
func _off_the_line(f: FlatShot.Framing) -> void:
	var now := page.now
	if bool(lens_near.call(now, away)):
		f.k = minf(f.k, lens)
	for i: int in page.page_actions(page.pages(pen).x):
		var start := pen.start[i]
		if start == INF or start > now + away:
			break
		if pen.end[i] < now:
			continue
		if page.action_kind[i] == "point":
			var b := page.target_box(page.actions[i])
			if b.size.x >= 0.0:
				f.line = b.get_center() - Vector2(0.0, under)
				# (one under way keeps it till it is done, never taken off to the next thing before it is)
				if start <= now:
					break
		elif page.action_kind[i] == "tap":
			f.line = page.action_spot[i] - Vector2(0.0, under)


# --- the arc over a page ------------------------------------------------------------------------------------------------------

## How close it is over the page up now (0 wide, 1 close), its arc's: in once the page has come up - [param held] on a drawing,
## from the turn's middle - and out before it turns; wide before the page opens and once it is over.
func arc(held := false) -> float:
	if over():
		return 0.0
	var up := page.pages(pen).x
	var at := opening()
	var opened := at if at < INF else maxf(held_for, 0.0)
	var turns := INF
	for i: int in page.turn_actions():
		var ta := pen.turn_at[i]
		if ta == INF:
			ta = _turn_guess(page.action_after[i]) - PenPlan.TURN
		if page.action_page[i] == up:
			opened = ta + PenPlan.TURN
		elif page.action_page[i] > up:
			turns = _letting_go(page.action_page[i], ta)
			break
	_reading.at = page.now
	_reading.from = opened - PenPlan.TURN * 0.5 if held else opened
	_reading.to = turns
	return (_onto_drawing if held else _over_page).close(_reading)


## The turn it lets go for only ever comes sooner: a turn not planned yet is a guess at a word not heard yet, and a live reading's
## words arrive a sentence at a time, each moving it later. Once it has begun to let go for the turn to [param to], it lets go for
## the soonest [param ta] it has been told; a jump in time forgets it. An export knows every word's time, and is told one.
func _letting_go(to: int, ta: float) -> float:
	var now := page.now
	if absf(now - _letting_at) > 1.0 or not is_same(_letting_of, page.actions):
		_letting = {}
		_letting_of = page.actions
	_letting_at = now
	var told := float(_letting.get(to, INF))
	var t := minf(told, ta)
	if told < INF or now >= ta - arc_before - arc_out:
		_letting[to] = t
	return t


## When the line a turn is for begins, its first word [param si] not heard yet: from the last word heard, at the pace the voice
## has kept over its last [constant PenPlan.PACE_WORDS] words less the rests written among them, and with the rests written before
## the words to come ([member PageState.rests]) - never quicker than [constant Manuscript.VOICE_WORD] a word.
func _turn_guess(si: int) -> float:
	var rests := page.rests
	var known := words.follower.known_last()
	if known < 1 or si <= known or si >= rests.size():
		return words.guess(si, false, page.now)
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 := words.word_t0(back)
	var t1 := words.word_t1(known)
	if t0 == INF or t1 == INF:
		return words.guess(si, false, page.now)
	var rested := 0.0
	for j in range(back + 1, known + 1):
		rested += rests[j]
	var pace := maxf((t1 - t0 - rested) / float(known - back + 1), Manuscript.VOICE_WORD)
	var t := t1 + float(si - known - 1) * pace
	for j in range(known + 1, si + 1):
		t += rests[j]
	return t


# --- held on a drawing --------------------------------------------------------------------------------------------------------

## The drawing it is held on, null for none: the last on the page up now begun, or about to be.
func _held() -> Held:
	var now := page.now
	var on_page := page.page_actions(page.pages(pen).x)
	var drawn := -1
	for i: int in on_page:
		var start := pen.start[i]
		if page.action_kind[i] == "draw" and page.action_on_line[i] and start <= now + away:
			drawn = i
		elif start > now:
			break
	if drawn < 0:
		return null
	var at := page.action_at[drawn]
	var out := Held.new()
	out.aim = (at.y - page.action_h[drawn] + at.y + page.action_d[drawn]) * 0.5
	for i: int in on_page:
		if i > drawn and page.action_kind[i] == "pad-text" and page.action_on_line[i] and page.action_at[i].y - out.aim \
			> catch_low:
			var from := pen.start[i] - let_go_lead
			if now >= from:
				out.from = from
			return out
	return out


## [param f] held on drawing [param held]: at the frame's middle, or - letting go - on its way to the writing.
func _hold(f: FlatShot.Framing, held: Held) -> void:
	var natural := f.line.y + under
	var aim := held.aim
	if not is_nan(held.from):
		aim = minf(natural, aim + let_go_travel(page.now - held.from))
	if aim < natural - 0.01 or is_nan(held.from):
		f.line = Vector2(f.line.x, aim - under)
		f.top = catch_top


## How far its aim has gone [param s] seconds after it began to let go of a drawing (px of the page).
func let_go_travel(s: float) -> float:
	if s <= 0.0:
		return 0.0
	if s < let_go_ease:
		return let_go * s * s / (2.0 * let_go_ease)
	return let_go * (s - let_go_ease * 0.5)


# --- stills -------------------------------------------------------------------------------------------------------------------

## Whether a still has [param f] (it is up, or about to be and there is a drawing to be still on): close on the last drawing on
## the page.
func _still(f: FlatShot.Framing) -> bool:
	var up := _still_up()
	if not up:
		_still_since = -1.0
		if not _still_soon():
			return false
	elif _still_since < 0.0:
		_still_since = page.now
	var box := _last_drawn()
	if box.size.x > 0.0:
		f.line = box.get_center() - Vector2(0.0, under)
		f.k = 1.0
		return true
	return up


## When still [param k] is up: from the end of the word before its mark to the first word of the line written next (it holds over
## no words of its own). Words not heard yet are guessed ([method SpineState.guess]); INF before any is.
func _still_window(k: int) -> Vector2:
	var from := page.stills_from[k]
	var to := page.stills_to[k]
	return Vector2(words.guess(from - 1, true, page.now) if from > 0 else 0.0,
		words.guess(to, false, page.now) if to < words.spoken_n else INF)


func _still_up() -> bool:
	for k in page.stills_from.size():
		var w := _still_window(k)
		if w.x < INF and page.now >= w.x and page.now <= w.y:
			return true
	return false


func _still_soon() -> bool:
	for k in page.stills_from.size():
		var w := _still_window(k)
		if w.x < INF and page.now < w.x and page.now > w.x - away:
			return true
	return false


## The box of the last drawing begun on the page up now (px), of negative size for none.
func _last_drawn() -> Rect2:
	var out := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	for i: int in page.page_actions(page.pages(pen).x):
		if pen.start[i] > page.now:
			break
		if page.action_kind[i] == "draw" and page.action_on_line[i]:
			var at := page.action_at[i]
			out = Rect2(at.x, at.y - page.action_h[i], page.action_w[i], page.action_h[i] + page.action_d[i])
	return out


# --- what the moment makes of the camera --------------------------------------------------------------------------------------

## What its follow makes of this moment ([method CameraFollow.step], under 1 quicker): its own pace, quicker held on a drawing and
## over a still.
func pace() -> float:
	if _still_soon() or _still_up():
		return still_spring
	var held := _held() if catch_low > 0.0 else null
	return catch_spring if held != null and is_nan(held.from) else 1.0


## The time its wander is read at: frozen through a still, where it began.
func wander_at() -> float:
	return _still_since if _still_since >= 0.0 else page.now
