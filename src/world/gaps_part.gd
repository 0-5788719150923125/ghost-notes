extends FormatPart
class_name GapsPart

## GapsPart - acts placed in the gaps a voice leaves, a group at a time (next/formats_as_data.md, "The spine"): the actions
## written after the same spoken word go together into the silence before the next, finishing [constant TAIL] before it so the
## slack is spent first, and a group longer than its gap is squeezed rather than talked over ([method ReadingFollower.place]). A
## group whose words are not heard yet waits. The spine asks it to place them ([method place]); the format reads where they fell
## ([method schedule]: `[{a, t0, s}]`, each action, when it starts and its speed). Nothing is held once begun: placed whole each
## time, what has begun is the work's to keep.
##
## Its numbers are constants, never a note's: the script's rests are sized by the same ones ([method TablePlan.make]), so the two
## never disagree ([constant ReadingFollower.GAP_LEAD]).
##
## Test: tests/table/table_work_live_check.gd, tests/table/table_place_check.gd (the table's plan).

## How long after the word before a group begins, and how long before the next word it is done (seconds): the follower's.
const LEAD := ReadingFollower.GAP_LEAD
const TAIL := ReadingFollower.GAP_TAIL
## The soonest a group before the first word may begin (seconds).
const OPENING_LEAST := 0.6

var _acts: Array = []
var _sched: Array = []


## The actions to place ([param acts]: each with its `after` and `dur`, in order): none placed.
func take_acts(acts: Array) -> void:
	_acts = acts
	_sched = []


## Nothing is held once begun: every group is placed whole each time.
func forget_begun() -> void:
	pass


## Every group placed against the words [param follower] has heard.
func place(follower: ReadingFollower, _spoken: int, _now: float) -> void:
	var hold := format.feed.intro_hold if format != null and format.feed != null else 0.0
	_sched = follower.place(_acts, maxf(hold, OPENING_LEAST), LEAD, TAIL)


## Where each action fell, as last placed.
func schedule() -> Array:
	return _sched
