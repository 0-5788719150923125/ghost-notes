extends RefCounted
class_name PenWay

## PenWay - a pen's nib through the things it does on a page, one after another (next/formats_as_data.md, "One writing engine"):
## before the first it waits where its owner says; it reaches each thing as it begins, from where it waited, at the owner's pace
## and never longer than the wait; through it, it is where the owner's strokes have it; after it, it settles beside the end, a
## little lifted, and where the owner says a page is to turn it parks off the page first; through a long wait the hand settles,
## the nib lowered onto the paper, and lifts again before it sets off. A pure function of the time asked and what its owner
## answers, so a render, a scrub and a test agree.
##
## Its owner (`src`) answers for each thing `i` it does: `way_count()`, `way_skip(i)` (nothing to do there: the nib stays),
## `way_start(i)` / `way_end(i)` (INF where not placed yet), `way_point(i, first)` (where it begins or ends, on the page),
## `way_down(i)` (how high the nib is as it begins and ends), `way_turn(i)` and `way_turn_at(i)` (a page turned for it, and
## when), and for the way between: `way_parks(last, next)`, `way_travel(px)` (seconds over that much of the page),
## `way_rest_near(p)` (where the nib settles after writing at `p`), `way_during(i, start)` (where the strokes have it as it
## does it) and `way_before()` (where it is before the first), the last two a [Nib]. The numbers are the owner's (a pen part's
## tuning, [PenPart]).
##
## Test: tests/legacy/bespoke/letter_check.gd, tests/legacy/bespoke/episode_desk_check.gd (a pen part's pen, which this is).


## Where a nib is: [member p] on the page (its owner's units), [member lift] above it (m), how settled the hand is ([member
## still], 0 to 1, [method settled]), and the sheet it is on where its owner writes on several ([WorkWriting]; -1 for none).
class Nib:
	extends RefCounted
	var p := Vector2.ZERO
	var lift := 0.0
	var still := 0.0
	var sheet := -1

	func _init(on := Vector2.ZERO, up := 0.0, calm := 0.0, of := -1) -> void:
		p = on
		lift = up
		still = calm
		sheet = of


## How long the nib takes to settle beside the end of what it did (s).
var rest_ease := 0.9
## Where a parked nib goes (the page's units), how soon after an action it sets off there and how long it takes (s), the share of
## that it spends clearing right off the written lines first, and the share of a page's turn that must be over before the nib
## reaches the page again.
var park := Vector2.ZERO
var park_after := 1.0
var park_ease := 2.5
var park_clear := 1.0
var park_back := 0.93
## How long a page's turn takes (s).
var turn_secs := 1.0
## A hand waiting this long or longer settles (s): from this long after the action ends, over this long, and up again over this
## long before it sets off.
var settle_wait := 5.0
var settle_after := 1.5
var settle_ease := 1.4
var settle_rise := 0.7
## How high a waiting nib is, and a settled one (m).
var rest_lift := 0.0
var settled_lift := 0.0

## Its owner: what it does, and the way between.
var src: Object = null

# from where the last walk found all done: a thing done stays done as time goes on ([method at])
var _k := 0
var _last := -1
var _upto := -INF


## Everything walked again from the first thing (what the owner does changed).
func forget() -> void:
	_k = 0
	_last = -1
	_upto = -INF


## Where the nib is at [param now]: writing, the owner's strokes' nib; between things, waiting and reaching the next; before the
## first, where the owner says.
func at(now: float) -> Nib:
	var rest: Nib = src.call("way_before")
	var last := -1
	var from := 0
	if now >= _upto:
		from = _k
		last = _last
	for i in range(from, int(src.call("way_count"))):
		if bool(src.call("way_skip", i)):
			if i == _k:
				_k += 1
			continue        # nothing to do there: the pen stays where it is
		var start := float(src.call("way_start", i))
		if start == INF:
			return waiting(last, i, now) if last >= 0 else rest
		if now < start:
			var wait := waiting(last, i, now) if last >= 0 else rest
			var u := Ease.smooth(1.0 - (start - now) / reach(last, i))
			return approach(wait, src.call("way_point", i, true), float(src.call("way_down", i)), u)
		var end := float(src.call("way_end", i))
		if now < end:
			return src.call("way_during", i, start)
		last = i
		if i == _k:
			_k += 1
			_last = i
			_upto = maxf(_upto, end)
	return waiting(last, -1, now) if last >= 0 else rest


## Where the nib waits at [param now], after thing [param last] and before thing [param next] (-1: none comes): it settles
## beside the end of what it did, a little lifted; and where the owner says a page is to turn, it drifts on from there to
## [member park] - before a turn at once, as the sheet will lift. One continuous way from where the thing left the nib.
## Its `still`: how settled the hand is ([method settled]), the nib lowered that much.
func waiting(last: int, next: int, now: float) -> Nib:
	var end := float(src.call("way_end", last))
	var from: Vector2 = src.call("way_point", last, false)
	var s := Ease.smooth((now - end) / rest_ease)
	var nib := settling(from, src.call("way_rest_near", from), float(src.call("way_down", last)), rest_lift, s)
	if bool(src.call("way_parks", last, next)):
		var turning := next >= 0 and bool(src.call("way_turn", next))
		var v := (now - end - (0.0 if turning else park_after)) / park_ease
		# right first, off the written lines (and out from under a sheet about to turn), then up the page's edge
		var cleared := park_clear / park_ease
		nib.p = Vector2(lerpf(nib.p.x, park.x, Ease.smooth(v / cleared)),
			lerpf(nib.p.y, park.y, Ease.smooth((v - cleared * 0.75) / (1.0 - cleared * 0.75))))
	nib.still = settled(last, next, now)
	nib.lift = lerpf(nib.lift, settled_lift, nib.still)
	return nib


## How settled the hand is at [param now] in the wait after thing [param last] (0 to 1): where the pen waits [member
## settle_wait] or longer before it sets off for thing [param next] (-1: none comes), from [member settle_after] after the last
## ends, over [member settle_ease], and up again over [member settle_rise] before it sets off.
func settled(last: int, next: int, now: float) -> float:
	var end := float(src.call("way_end", last))
	var go := INF
	if next >= 0 and float(src.call("way_start", next)) < INF:
		go = float(src.call("way_start", next)) - reach(last, next)
	if go - end < settle_wait:
		return 0.0
	return Ease.smooth((now - end - settle_after) / settle_ease) * Ease.smooth((go - now) / settle_rise)


## How long the nib takes to reach thing [param next] after thing [param last] (-1: none came): its way from where it waits, at
## the owner's pace, never longer than the wait, so it sets off from where the last thing left it (over a page being turned,
## once [member park_back] of the turn is over).
func reach(last: int, next: int) -> float:
	var to: Vector2 = src.call("way_point", next, true)
	if last < 0:
		return float(src.call("way_travel", (src.call("way_before") as Nib).p.distance_to(to)))
	var from: Vector2 = park if bool(src.call("way_parks", last, next)) \
		else src.call("way_rest_near", src.call("way_point", last, false))
	var free := float(src.call("way_end", last))
	var turn_at := float(src.call("way_turn_at", next))
	if turn_at < INF:
		free = maxf(free, turn_at + turn_secs * park_back)
	return minf(float(src.call("way_travel", from.distance_to(to))), maxf(float(src.call("way_start", next)) - free, 0.01))


## The nib [param u] of the way (0 to 1, eased) from where it waits ([param wait]) to [param to], coming down to [param down] as
## it arrives. A nib already over where it begins (a table's pen, brought there by its hand) only comes down.
static func approach(wait: Nib, to: Vector2, down: float, u: float) -> Nib:
	return Nib.new(wait.p.lerp(to, u), lerpf(wait.lift, down, u), wait.still * (1.0 - u))


## The nib [param s] of the way (0 to 1, eased) from where it stopped writing ([param from], at [param down]) to where it settles
## ([param near], lifted [param lift]).
static func settling(from: Vector2, near: Vector2, down: float, lift: float, s: float) -> Nib:
	return Nib.new(from.lerp(near, s), lerpf(down, lift, s))


## A smooth step, 0 to 1 ([method Ease.smooth]).
static func smooth(u: float) -> float:
	return Ease.smooth(u)
