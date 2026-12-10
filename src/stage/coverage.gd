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
## APART, for a scene whose cast stands a frame apart (a sticker book's `waist` angle): there is no home shot - it opens on
## whoever of those it shows speaks first in it (the first of them where nobody does), every turn of theirs is on them alone,
## never a two-shot, and a line by someone it does not show (a narrator) holds the single that is up: we watch someone hear it.
##
## A CHANGE TRAVELS OR CUTS (each shot's `pan`): the camera travels to its speaker from the one before, standing next to them in
## the scene, when the pause before the line leaves it room ([constant PAN_ROOM]) and the change before was a cut - never two
## travels running. A travel takes [constant PAN_TAKES] and starts in the pause, as late as lands it [constant PAN_LANDS] after
## the voice: a pause shorter than that leaves it landing later, up to `PAN_TAKES - PAN_ROOM` in. A cut keeps its timing.
##
## HOW CLOSE EACH SHOT IS ([method sizes]): by the turn it is cut to - a short one on the head and shoulders, the first very
## short one on the eyes, every third close the head and shoulders anyway, the rest from the waist up; apart, from the waist up
## and a short turn on the head and shoulders, never the eyes.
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
## A travel to the next speaker: the least pause before their line that leaves it room, how long it takes, and how long after
## their first word it lands (s).
const PAN_ROOM := 0.35
const PAN_TAKES := 0.7
const PAN_LANDS := 0.05
## How close a shot is ([method sizes]): a turn this short (s) is seen close, the first this short in a scene from its eyes alone.
const SHORT_TURN := 1.6
const EXTREME_TURN := 0.8


## The shots of a scene up from [param from] to [param to] (INF where its end is not known yet): `[{at, on, pan}]` in order,
## `on` the speaker it is close on (one of [param shown], their names as [param said] give them, left to right as the scene stands
## them), two of them joined by [constant BOTH] for a two-shot (in singles), or "" for the home shot; `pan` whether the camera
## travels to it from the shot before (from `at`, for [constant PAN_TAKES]) rather than cutting. [param said] are `[{who, t0,
## t1}]` ([method Speech.lines]), in the order they began; [param singles] covers it in singles, [param apart] as a cast standing
## a frame apart.
static func shots(shown: PackedStringArray, said: Array, from: float, to: float, singles := false, apart := false) -> Array:
	var lines := turns(said)
	singles = singles or apart
	var least := LINE_LEAST_SINGLE if singles else LINE_LEAST
	var hold := HOLD_SINGLE if singles else HOLD
	var worth := WORTH_SINGLE if singles else WORTH
	var opens := 0.0 if apart else OPENS
	var on := _first(shown, lines, from, to) if apart else ""
	var out: Array = [{"at": from, "on": on, "pan": false}]
	var last_at := from
	var last_pan := false
	var close_since := INF
	var ended := -INF
	for i in lines.size():
		var d: Dictionary = lines[i]
		var t0 := float(d["t0"])
		var t1 := float(d["t1"])
		var pause := t0 - ended
		ended = maxf(ended, t1)
		if t1 <= from + opens or t0 >= to:
			continue
		if t1 - t0 < least:
			continue
		var who := String(d["who"])
		var other := "" if apart else _quick(shown, lines, i)
		var want := ""
		if shown.has(who):
			if not singles:
				want = who if other.is_empty() else ""
			else:
				want = who if other.is_empty() else both(shown, who, other)
		elif apart:
			continue
		if want == on:
			continue
		var most := CLOSE_MOST_SINGLE if singles else CLOSE_MOST
		if not apart and not want.is_empty() and not on.is_empty() and t0 - close_since >= most \
				and (not singles or shown.size() >= 3):
			want = ""
		var cue := t0 + AFTER if pause < PAUSE else t0 - clampf(pause * 0.5, BEFORE, BEFORE_MOST)
		var at := maxf(maxf(cue, last_at + hold), from + opens)
		# ...a travel to the one standing next to whoever is up, in a pause with room, never two running
		var pan := not last_pan and pause >= PAN_ROOM and absi(shown.find(on) - shown.find(want)) == 1 \
			and shown.has(on) and shown.has(want)
		var start := maxf(t0 + PAN_LANDS - PAN_TAKES, t0 - pause)
		if pan and start >= last_at + hold and start >= from + opens:
			at = start
		else:
			pan = false
		if at >= to or (not want.is_empty() and t1 - at < worth):
			continue
		out.append({"at": at, "on": want, "pan": pan})
		if on.is_empty() and not want.is_empty():
			close_since = at
		elif want.is_empty():
			close_since = INF
		on = want
		last_at = at
		last_pan = pan
	return out


## How close each of [param shots] ([method shots]) is, by the turn ([method turns] of [param said]) it is cut to: `medium`
## from the waist up, `close` the head and shoulders, `extreme` the eyes alone, "" for a shot of the whole. A short turn is
## close, the first very short one in a scene on the eyes, every third close the head and shoulders anyway so two closes on one
## never look alike; a two-shot is from the waist up. [param apart]: from the waist up, a short turn close, never the eyes.
static func sizes(shots: Array, said: Array, apart := false) -> Array:
	var out: Array = []
	var eyes := false
	var n := 0
	for d: Variant in shots:
		var who := String((d as Dictionary)["on"])
		if who.is_empty():
			out.append("")
			continue
		if who.contains(BOTH):
			out.append("medium")
			continue
		var at := float((d as Dictionary)["at"])
		var long := INF
		for tn: Dictionary in turns(said):
			if String(tn["who"]) == who and float(tn["t1"]) > at:
				long = float(tn["t1"]) - float(tn["t0"])
				break
		var size := "medium"
		if long <= EXTREME_TURN and not eyes and not apart:
			size = "extreme"
			eyes = true
		elif long < SHORT_TURN or (n % 3 == 2 and not apart):
			size = "close"
		n += 1
		out.append(size)
	return out


# Whom a scene whose cast stands apart opens on: the first of [param shown] to speak in it from [param from] to [param to], else
# the first of them; "" where it shows nobody.
static func _first(shown: PackedStringArray, lines: Array, from: float, to: float) -> String:
	for d: Dictionary in lines:
		if shown.has(String(d["who"])) and float(d["t1"]) > from and float(d["t0"]) < to:
			return String(d["who"])
	return shown[0] if not shown.is_empty() else ""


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
