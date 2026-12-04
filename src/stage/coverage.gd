extends RefCounted
class_name Coverage

## Coverage - whom a scene's camera is on at each moment, as a television cartoon covers talk (next/cartoon.md): the scene's
## home shot as it comes up, then close on whoever says a line long enough to be seen saying it, and back to the home shot
## for a line by someone the scene does not show (a narrator) or once the talk has stayed close for [constant CLOSE_MOST]. A
## line too short to cut for is heard over the shot that is up, and no shot is held less than [constant HOLD]. A pure
## function of who the scene shows, the lines said over it and when it is up, so any player of shots - a picture book's
## pages, a cartoon's stage - covers a scene the same way.
##
## Test: tests/stage/coverage_unit.gd.

## How long the home shot holds as a scene comes up (s).
const OPENS := 2.5
## The shortest line the camera cuts to its speaker for (s).
const LINE_LEAST := 1.4
## The least a shot is held (s).
const HOLD := 1.6
## How long close shots may run one after another before the next change of speaker goes back to the home shot (s).
const CLOSE_MOST := 14.0
## How far ahead of a line's first word the cut to its speaker comes (s).
const LEAD := 0.12
## The least of a line still to come for a cut to its speaker to be worth making (s).
const WORTH := 0.8


## The shots of a scene up from [param from] to [param to] (INF where its end is not known yet): `[{at, on}]` in order, `on`
## the speaker it is close on (one of [param shown], their names as [param lines] give them) or "" for the home shot. [param
## lines] are `[{who, t0, t1}]` ([method Speech.lines]), in the order they began.
static func shots(shown: PackedStringArray, lines: Array, from: float, to: float) -> Array:
	var out: Array = [{"at": from, "on": ""}]
	var on := ""
	var last_at := from
	var close_since := INF
	for l in lines:
		var d: Dictionary = l
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		if t1 <= from + OPENS or t0 >= to:
			continue
		if t1 - t0 < LINE_LEAST:
			continue
		var who := String(d["who"])
		var want := who if shown.has(who) else ""
		if want == on:
			continue
		if not want.is_empty() and not on.is_empty() and t0 - close_since >= CLOSE_MOST:
			want = ""
		var at := maxf(maxf(t0 - LEAD, last_at + HOLD), from + OPENS)
		if at >= to or (not want.is_empty() and t1 - at < WORTH):
			continue
		out.append({"at": at, "on": want})
		if on.is_empty() and not want.is_empty():
			close_since = at
		elif want.is_empty():
			close_since = INF
		on = want
		last_at = at
	return out


## The shot of [param shots] ([method shots]) up at [param t]: its place in them, 0 before the second.
static func at(shots: Array, t: float) -> int:
	var k := 0
	for i in shots.size():
		if float((shots[i] as Dictionary)["at"]) <= t:
			k = i
		else:
			break
	return k
