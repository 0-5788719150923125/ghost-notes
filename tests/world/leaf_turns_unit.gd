extends "res://tests/unit_ok_case.gd"

## leaf_turns_unit - how a book's leaves go over as its reading moves on ([LeafTurns]): a hymnal of thirty spreads, nothing drawn.
##
## - The next spread is turned to, over its turn's own length, the book lying at it once it is over; a step back lands at once, or
##   turns the leaf back where it may (control: told it may not).
## - While something on the spread must settle, no leaf turns.
## - Without leaps a page far off is simply lain at; with them a few leaves are fanned, and more go over as a heap once the pages
##   open are kept, ending at the page wanted.
## - A turn somebody plans is laid as planned.
## - Each turn's length is its own and within its share, the same every time.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=leaf_turns_unit`)

const LAST := 29
const STEP := 0.05

var _book: OpenBook
var _turns: LeafTurns


func _init() -> void:
	_fresh()
	var took := _until(1, false)
	_ok(absf(took - 2.0) < 0.11 and _book.spread == 1, "the next, over its turn (%.2f s)" % took)
	_ok(_until(0, false) < 0.06 and _book.spread == 0, "back, at once (control)")
	_until(1, false)
	_turns.goes_back = true
	_turns.go(0, LAST, false)
	_ok(_book.turning_back and _book.spread == 0 and _turns.over() > 0.99, "told it may, the leaf turns back")
	_fresh()
	_book.turn_ready = func() -> bool: return false
	_turns.go(1, LAST, false)
	_ok(_book.turn_t < 0.0 and _book.spread == 0, "nothing turns while something must settle")
	_fresh()
	_turns.go(20, LAST, false)
	_ok(_book.spread == 20 and _book.turn_t < 0.0, "a page far off, lain at")
	_fresh()
	_book.leap = LeafLeap.new()
	var quick := _until(3, true)
	_ok(_book.spread == 3 and quick > 0.3 and quick < 2.0, "three on, fanned (%.2f s)" % quick)
	_turns.go(3, LAST, true)
	_turns.go(20, LAST, true)
	_ok(_book.leap.asked and _book.spread == 3, "further, the pages open are asked to be kept")
	_book.leap.held = true
	_turns.go(20, LAST, true)
	_ok(_book.leap.running(), "...then a heap goes over")
	_until(20, true)
	_ok(_book.spread == 20 and not _book.leap.running(), "...and lands at the page wanted (%d)" % _book.spread)
	_fresh()
	var plan := BookKit.LeafTurn.new()
	plan.spread = 4
	plan.to = 5
	plan.k = 0.25
	_turns.planned(plan, 1.2, LAST)
	_ok(_book.spread == 4 and absf(_book.turn_t - 0.3) < 1e-5 and _book.turn_to == 5, "as planned")
	_turns.varies = 0.3
	var seen := {}
	var within := true
	for s in 20:
		var secs := _turns.secs_from(s)
		seen[snappedf(secs, 0.001)] = true
		within = within and absf(secs - 2.0) <= 0.6 + 1e-4 and secs == LeafTurns.secs_of(2.0, 0.3, 9, s)
	_ok(within and seen.size() > 10, "each turn its own length (%d of 20)" % seen.size())
	quit(0 if _fails == 0 else 1)


func _fresh() -> void:
	_book = OpenBook.new()
	_book.stack_depth = Vector4(0.02, 0.02, 0.05, 0.05)
	_turns = LeafTurns.new(_book, func() -> Vector2: return Vector2(0.04, 0.03))
	_turns.secs = 2.0
	_turns.seed = 9


## Seconds until the book lies at spread [param want], nothing under way.
func _until(want: int, leaps: bool) -> float:
	var t := 0.0
	while t < 20.0:
		if not _turns.leaping(STEP, true) and not _turns.turning(STEP):
			if _book.spread == want:
				return t
			_turns.go(want, LAST, leaps)
		t += STEP
	return INF
