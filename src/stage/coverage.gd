extends RefCounted
class_name Coverage

## Coverage - whom a scene's camera is on at each moment, as a television cartoon covers talk (next/animation_study.md): the
## scene's home shot as it comes up, then close on whoever says a line long enough to be seen saying it; the home shot again
## for a line by someone the scene does not show (a narrator), for a quick back-and-forth between those it shows, and once
## the talk has stayed close for [constant CLOSE_MOST]. A line too short to cut for is heard over the shot that is up, and
## no shot is held less than [constant HOLD].
##
## A CUT NEVER SITS ON THE VOICE. An answer after a pause is cut to in that pause, its speaker seen hearing the last line
## land: half the pause ahead of its first word, within [constant BEFORE] and [constant BEFORE_MOST]. A voice on the last
## line's heels is heard over the shot that is up, and the picture follows it by [constant AFTER].
##
## A TURN IS ONE SPEAKER'S LINES WITH NOBODY ELSE'S BETWEEN THEM: three short sentences in a row are one turn, cut to as one,
## never three lines each too short to cut for.
##
## SINGLES, for a frame too narrow to show a group (a portrait one): a turn by someone the scene shows is on them, each held at
## least [constant HOLD_SINGLE]; a quick back-and-forth between two of them is on the two together, a two-shot (`on` both names
## joined by [constant BOTH]); and once the talk has stayed close for [constant CLOSE_MOST_SINGLE] in a scene showing three or
## more, the next change of speaker goes back to the home shot. The home shot is for the scene's opening, for those it does not
## show, and for those returns.
##
## A pure function of who the scene shows, the lines said over it and when it is up, so any player of shots - a picture
## book's pages, a cartoon's stage - covers a scene the same way.
##
## Test: tests/stage/coverage_unit.gd.

## How long the home shot holds as a scene comes up (s).
const OPENS := 2.5
## The shortest line the camera cuts to its speaker for (s).
const LINE_LEAST := 1.4
## The least a shot is held (s).
const HOLD := 1.6
## How long close shots may run one after another before the next change of speaker goes back to the home shot (s).
const CLOSE_MOST := 10.0
## The least pause before a line for it to be an answer, cut to before its first word (s).
const PAUSE := 0.25
## The least and the most a cut to an answer comes ahead of its first word (s).
const BEFORE := 0.45
const BEFORE_MOST := 1.0
## How long a voice on the last line's heels is heard before the picture follows it (s).
const AFTER := 0.35
## A line shorter than this, with another speaker's as short just before or after it, is a quick back-and-forth (s)...
const QUICK := 3.0
## ...when the two are no further apart than this (s).
const EXCHANGE := 1.6
## The least of a line still to come for a cut to its speaker to be worth making (s).
const WORTH := 0.8
## In singles: the shortest turn cut to, the least a shot is held, and the least of a turn still to come for its cut (s).
const LINE_LEAST_SINGLE := 0.6
const HOLD_SINGLE := 1.0
const WORTH_SINGLE := 0.4
## In singles, how long close shots may run before the next change of speaker goes back to the home shot (s), and what joins the
## two names a two-shot is on.
const CLOSE_MOST_SINGLE := 9.0
const BOTH := "|"


## The shots of a scene up from [param from] to [param to] (INF where its end is not known yet): `[{at, on}]` in order, `on`
## the speaker it is close on (one of [param shown], their names as [param said] give them), two of them joined by [constant BOTH]
## for a two-shot (in singles), or "" for the home shot. [param said] are `[{who, t0, t1}]` ([method Speech.lines]), in the
## order they began; [param singles] covers it in singles.
static func shots(shown: PackedStringArray, said: Array, from: float, to: float, singles := false) -> Array:
	var lines := turns(said)
	var least := LINE_LEAST_SINGLE if singles else LINE_LEAST
	var hold := HOLD_SINGLE if singles else HOLD
	var worth := WORTH_SINGLE if singles else WORTH
	var out: Array = [{"at": from, "on": ""}]
	var on := ""
	var last_at := from
	var close_since := INF
	var ended := -INF
	for i in lines.size():
		var d: Dictionary = lines[i]
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		var pause := t0 - ended
		ended = maxf(ended, t1)
		if t1 <= from + OPENS or t0 >= to:
			continue
		if t1 - t0 < least:
			continue
		var who := String(d["who"])
		var other := _quick(shown, lines, i)
		var want := ""
		if shown.has(who):
			if not singles:
				want = who if other.is_empty() else ""
			else:
				want = who if other.is_empty() else both(shown, who, other)
		if want == on:
			continue
		var most := CLOSE_MOST_SINGLE if singles else CLOSE_MOST
		if not want.is_empty() and not on.is_empty() and t0 - close_since >= most and (not singles or shown.size() >= 3):
			want = ""
		var cue := t0 + AFTER if pause < PAUSE else t0 - clampf(pause * 0.5, BEFORE, BEFORE_MOST)
		var at := maxf(maxf(cue, last_at + hold), from + OPENS)
		if at >= to or (not want.is_empty() and t1 - at < worth):
			continue
		out.append({"at": at, "on": want})
		if on.is_empty() and not want.is_empty():
			close_since = at
		elif want.is_empty():
			close_since = INF
		on = want
		last_at = at
	return out


## Shots [param shots] ([method shots]) with the shots a script marks laid over them ([param marks]: `[{at, on}]`, `on` as a
## shot's): each from its time until the next turn after it begins - cut to [constant BEFORE] ahead of its first word, as a cut
## to an answer is, and held at least [constant HOLD] - coverage's shots between left out and the one up by then taken up again.
static func marked(shots: Array, marks: Array, said: Array) -> Array:
	if marks.is_empty():
		return shots
	var out := shots.duplicate()
	var ts := turns(said)
	var list := marks.duplicate()
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	for m: Dictionary in list:
		var t0 := float(m["at"])
		var end := INF
		for tr: Dictionary in ts:
			if float(tr["t0"]) > t0 + HOLD:
				end = maxf(float(tr["t0"]) - BEFORE, t0 + HOLD)
				break
		var resume := String((out[at(out, end)] as Dictionary)["on"]) if end < INF else ""
		out = out.filter(func(s: Dictionary) -> bool: return float(s["at"]) < t0 or float(s["at"]) >= end)
		out.append({"at": t0, "on": String(m["on"])})
		if end < INF and not out.any(func(s: Dictionary) -> bool: return is_equal_approx(float(s["at"]), end)):
			out.append({"at": end, "on": resume})
		out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	return out


## [param lines] (`[{who, t0, t1}]`, in the order they began) as turns: each speaker's lines in a row, with nobody else's between
## them, one line from the first's start to the last's end.
static func turns(lines: Array) -> Array:
	var out: Array = []
	for l: Dictionary in lines:
		if not out.is_empty() and String((out.back() as Dictionary)["who"]) == String(l["who"]):
			out.back()["t1"] = maxf(float((out.back() as Dictionary)["t1"]), float(l["t1"]))
		else:
			out.append({"who": String(l["who"]), "t0": float(l["t0"]), "t1": float(l["t1"])})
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


## The two-shot of [param a] and [param b]: their names in the order [param shown] stands them, joined by [constant BOTH].
static func both(shown: PackedStringArray, a: String, b: String) -> String:
	return (a + BOTH + b) if shown.find(a) <= shown.find(b) else (b + BOTH + a)


# Who else line [param i] is a quick back-and-forth with, among the speakers the scene shows; "" where it is none.
static func _quick(shown: PackedStringArray, lines: Array, i: int) -> String:
	var d: Dictionary = lines[i]
	if float(d["t1"]) - float(d["t0"]) >= QUICK:
		return ""
	for j: int in [i - 1, i + 1]:
		if j < 0 or j >= lines.size():
			continue
		var e: Dictionary = lines[j]
		var first: Dictionary = e if j < i else d
		var then: Dictionary = d if j < i else e
		if String(e["who"]) != String(d["who"]) and shown.has(String(e["who"])) and shown.has(String(d["who"])) \
				and float(e["t1"]) - float(e["t0"]) < QUICK and float(then["t0"]) - float(first["t1"]) < EXCHANGE:
			return String(e["who"])
	return ""
