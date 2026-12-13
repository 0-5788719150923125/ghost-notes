extends RefCounted
class_name LeafTurns

## LeafTurns - how a book's leaves go over as its reading moves on: one leaf to the next spread (or back, where it may), each turn
## its own length; a page far off reached by a heap of leaves and a few fanned after it ([LeafLeap]) where the book has leaps,
## else the book simply lies there; nothing turned while something on the open spread must settle first. It moves an [OpenBook] -
## its `spread`, the turn under way - and draws nothing.
##
## Each frame, in order: [method leaping] and [method turning] carry on what is under way and say whether anything is; then
## [method go] with the spread wanted begins the next. A turn somebody plans (a pen's) is laid as planned ([method planned]).
##
## Test: tests/world/leaf_turns_unit.gd, tests/format/book_leap_check.gd.

var book: OpenBook
## How long a turn takes (seconds), how far each strays from it (a share, either way), and the seed each one's own length is drawn
## from; whether a step back of one spread turns a leaf back over.
var secs := 1.0
var varies := 0.0
var seed := 0
var goes_back := false
## How long the turn under way takes.
var long := 1.0
## How thick the two blocks stand with the book open where it is, `() -> Vector2`: what a heap of leaves goes between.
var blocks: Callable
var _known := -1                 # the spread a turn's length was last worked out for...
var _known_secs := 0.0


func _init(of_book: OpenBook, stands: Callable) -> void:
	book = of_book
	blocks = stands


## Everything forgotten: nothing turning, the book at its first spread.
func reset() -> void:
	_known = -1
	book.spread = 0
	book.turn_t = -1.0
	if book.leap != null:
		book.leap.drop()


## How long the leaf leaving [param spread] takes to turn.
func secs_from(spread: int) -> float:
	if _known != spread:
		_known = spread
		_known_secs = secs_of(secs, varies, seed, spread)
	return _known_secs


## A turn of [param secs] that strays [param varies] of it either way, as the leaf leaving [param spread] takes it under seed
## [param seed]: a pure function, so a render turns each leaf as the live show did, and a scrub finds it turning the same.
static func secs_of(secs: float, varies: float, seed: int, spread: int) -> float:
	if varies <= 0.0:
		return secs
	var u := float(hash([seed, "leaf turn", spread]) & 0xFFFF) / 65535.0
	return secs * (1.0 + clampf(varies, 0.0, 0.9) * (2.0 * u - 1.0))


## How far over the turn under way is, eased: 0 flat, 1 over.
func over() -> float:
	return smoothstep(0.0, 1.0, book.turn_t / long) if book.turn_t >= 0.0 else 0.0


## A heap of leaves going over carried on by [param delta], dropped where the show does not [param play] on: whether one is.
func leaping(delta: float, play: bool) -> bool:
	if book.leap == null or not book.leap.running():
		return false
	if play:
		book.leap.on(delta)
		return true
	book.leap.drop()
	return false


## The leaf turning carried on by [param delta]: whether one is.
func turning(delta: float) -> bool:
	if book.turn_t < 0.0:
		return false
	book.turn_on(delta, long)
	return true


## The leaf where [param turn] has it, planned by somebody else, a whole turn [param takes] long, in a book whose last spread is
## [param last].
func planned(turn: BookKit.LeafTurn, takes: float, last: int) -> void:
	book.spread = clampi(turn.spread, 0, last)
	long = takes
	book.turn_t = turn.k * long if turn.k >= 0.0 and turn.to == book.spread + 1 and book.spread < last else -1.0
	book.turn_to = book.spread + 1


## The book on its way to spread [param want], its last [param last]; [param leaps] where leaves may go over to one far off now.
func go(want: int, last: int, leaps: bool) -> void:
	var leap := book.leap
	if want == book.spread:
		if leap != null:
			leap.fanning = false
		return
	var back_one := want == book.spread - 1 and goes_back
	if leaps and not ((want == book.spread + 1 or back_one) and not leap.fanning):
		_leap(clampi(want, 0, last), last)
	elif want == book.spread + 1:
		if book.turn_ready.call():       # (else something on the open spread must settle first)
			_turn(secs_from(book.spread))
	elif back_one and book.turn_ready.call():
		long = secs_from(want)
		book.turn_back(want, long)
	else:
		book.spread = clampi(want, 0, last)
		if leap != null:
			leap.drop()


func _turn(takes: float) -> void:
	long = takes
	book.turn_to = book.spread + 1
	book.turn_t = 0.0
	book.turning_back = false


## Further off than a leaf: a few leaves are fanned over one by one, quickly; more go over as a heap first, once the pages lying
## open are kept as they are drawn (its `asked`, then its `held`, a frame on).
func _leap(want: int, last: int) -> void:
	var leap := book.leap
	if not leap.fanning and absi(want - book.spread) > LeafLeap.FAN_MOST + 1:
		if leap.held:
			leap_to(want, Vector2(book.stack_depth.y, book.stack_depth.w), want < book.spread, last)
		else:
			leap.asked = true
	elif want > book.spread:
		_turn(leap.fan())
	elif want < book.spread:
		long = leap.fan()
		book.turn_back(book.spread - 1, long)


## A heap begun to spread [param target] from blocks [param was] thick, back to an earlier page where [param back]: the book lies
## at the spread its heap lands on, the leaves after it fanned on from there.
func leap_to(target: int, was: Vector2, back: bool, last: int) -> void:
	book.spread = target
	# (never landing on the last spread, where the pages typeset run out, unless it is the one wanted)
	book.leap.begin(was, blocks.call(), target, maxi(target, last - 1), back)
	book.spread = book.leap.at
	book.turn_t = -1.0
	book.turning_back = false
