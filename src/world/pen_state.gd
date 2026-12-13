extends RefCounted
class_name PenState

## PenState - a pen's plan as the parts round it read it: its pen part makes the plan ([PenPart]); the page shows it, and the
## desk, a letter and the pen's gestures frame and pose by it. Each action's start, end and page turn, how many plans have been
## made, the first and last actions the pen does, its nib's way ([PenWay]) - and what only whoever keeps the pen with the voice
## can say: how much of an action is written, how far its ink has come, when a first stroke not placed yet is guessed to begin.
##
## Test: tests/world/page_state_unit.gd, tests/legacy/bespoke/letter_check.gd, tests/legacy/bespoke/episode_desk_check.gd.

## Each action's start, end and page turn (seconds), INF while not placed.
var start := PackedFloat64Array()
var end := PackedFloat64Array()
var turn_at := PackedFloat64Array()
## The plans made so far: what an answer worked out from one is kept for.
var rev := 0
## The first and the last action the pen does (a point at nothing on its page it leaves be); -1 for none.
var first := -1
var last := -1
## The nib's way through the actions, walked again from the first as each plan is made.
var way := PenWay.new()
## What the pen's part answers, set as it is made: how much of an action is written now (0 to 1), how far through its writing
## its ink is (seconds of [method Ink.schedule]), and when the first is guessed to begin while no plan has placed it (INF: no
## guess).
var written: Callable                    # (i: int) -> float
var ink_now: Callable                    # (i: int) -> float
var first_guess: Callable                # () -> float
var _ink_t := {}                    # [method ink_time] by moment, then action, for the plan [member _ink_t_rev]
var _ink_t_rev := -1


## The plan of format [param f]'s pen (its `pen`), null where it has none: taken once by a reader, so a part put in its owner's
## place after ([method Format.use_part]) goes unseen.
static func of(f: Format) -> PenState:
	var p: FormatPart = f.part_by("pen") if f != null else null
	return p.get(&"state") if p != null else null


## How far through its writing action [param i] is at [param now], as the ink's own clock (seconds of [method Ink.schedule]): the
## pen's ([member ink_now]), worked out once a moment - asked of the line being written four or five times a frame
## (the page, its wet ink, the pen now and a moment before), each working the dictation out word by word.
func ink_time(i: int, now: float) -> float:
	if _ink_t_rev != rev or _ink_t.size() > 8:
		_ink_t = {}
		_ink_t_rev = rev
	# by the moment exactly (a float key is the whole double), then the action
	var at_now: Dictionary = _ink_t.get_or_add(now, {})
	if at_now.has(i):
		return at_now[i]
	var got: float = ink_now.call(i)
	at_now[i] = got
	return got
