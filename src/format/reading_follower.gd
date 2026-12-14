extends RefCounted
class_name ReadingFollower

## ReadingFollower - where the voice is in a document, and when each of its words was said.
##
## A format that performs a reading (a hand on a tablet, cards at a table) knows its document as the
## words it will speak and learns the voice only as words arrive (the Subtitles overlay's growing
## `words`, each with `t0`/`t1`). This lines the two up: every spoken word gets the time it began and
## ended, and [method place] turns actions anchored to "after word n" into a schedule that fits the
## rests the voice left for them.
##
## The match is sequential with a resync window, against the spoken words only: each voice word is
## looked for a few words ahead of the last match, so a word the voice spells differently (a number
## read out, a dash) costs one word, never the pointer. A voice word that is the start of a document
## word ("e" of "e.g.") leaves the rest to be matched by the words that follow. A one-letter voice
## word starts the next word it begins (the page's "c's" is `cs`, the voice says "c" and "'s"), since
## looking further ahead would match a later `c` and skip the words between.
##
## A reading started mid-way (a scrub) begins at [member start_si]: earlier words get times in the far
## past, spaced as a voice would have said them, so every action anchored there has already happened
## by the first frame.
##
## A scrub can be a seek ([method seek]): the reading started again from a word keeps the clock of the
## one before it. Every word heard so far keeps its time (so what the format planned from them still
## stands) and the new reading's words come on that clock, [member offset] added; a word heard again
## takes its new time.
##
## A word the voice went past is said all the same: [member said0] / [member said1] give it its share
## of the time between the matched words either side, and the words past the last match the voice's
## unmatched words after it, one each - so a pen that waits on a word's time waits
## only for what the voice has not reached.

## A word's time is unknown only at exactly this; every other value, negative included, is a time.
const NO_TIME := -1.0
## The past a mid-way start's earlier words are placed in. Nothing counts time from one of them to a word heard (a
## radar's sweeps, a clock's minutes): there are tens of thousands of either in between.
const START_PAST := -100000.0
## ...or, near ([member near_past]), how long before 0 the last of them ends (seconds).
const PAST_GAP := 1.0

## A mid-way start's past, near: its earlier words placed just before 0, spaced as the estimate
## spaces them and ending PAST_GAP before it, so what they cue is done before the show begins and a
## table's physics bakes it before the first frame ([member WorkPhysics._t0]). The table's follower
## asks for it; a desk's keeps its past long ago.
var near_past := false
## A word's length where nothing heard gives one (seconds).
const A_WORD := 0.4

## subtitle word index -> spoken index (or -1 for a word that matched nothing)
var map := PackedInt32Array()
## spoken index -> when it began / ended (NO_TIME until heard)
var st0 := PackedFloat32Array()
var st1 := PackedFloat32Array()
## spoken index -> when it was said, as [member st0] / [member st1], a word the voice went past
## unmatched included (see the class note); NO_TIME only for what the voice has not reached
var said0 := PackedFloat32Array()
var said1 := PackedFloat32Array()
## The spoken index a mid-way start begins at, -1 for a reading from the top.
var start_si := -1
## The clock this reading's words come on, past their own ([method seek]): 0 for a reading of its own.
var offset := 0.0

var _norms := PackedStringArray()
var _match := WordMatch.new()        # where the voice's words are matched to (its cursor, a split word's rest)
var _est := PackedFloat32Array()     # the estimate the reading was begun with, kept for a restart
var _loose: Array = []              # [t0, t1] of each voice word since the last one matched
var _gaps := {}                     # spoken index -> [t0, t1] of the voice's loose words just before it
var _known := -2                    # [method known_last], kept until a word is matched (-2: not worked out)
var _heard := PackedByteArray()     # spoken index -> 1 once heard in this reading (its first part brings its start)
var _was0 := PackedFloat32Array()   # a seek's: each word's start as heard before it, which its first word is put at
var _placing := false               # a seek's clock not yet put where its first word was heard before


## Start over against [param norms] (the document's spoken words, normalized - see
## [method WordMatch.norm]). [param est] is each spoken word's estimated time along the
## reading, used only to space the past of a mid-way start at [param from_si].
func reset(norms: PackedStringArray, from_si := -1, est := PackedFloat32Array()) -> void:
	_norms = norms
	_est = est
	map = PackedInt32Array()
	_match.reset(0)
	_loose = []
	_gaps = {}
	_known = -2
	var n := norms.size()
	st0 = PackedFloat32Array()
	st0.resize(n)
	st0.fill(NO_TIME)
	st1 = st0.duplicate()
	_heard = PackedByteArray()
	_heard.resize(n)
	offset = 0.0
	_placing = false
	start_si = from_si
	if from_si > 0:
		_match.reset(from_si)
		var base := START_PAST
		if near_past:
			var last := mini(from_si, n) - 1
			base = -PAST_GAP - 0.3 - (est[last] if last >= 0 and last < est.size() else float(maxi(last, 0)) * A_WORD)
		for j in mini(from_si, n):
			var e := est[j] if j < est.size() else float(j) * A_WORD
			st0[j] = base + e
			st1[j] = st0[j] + 0.3
	said0 = st0.duplicate()
	said1 = st1.duplicate()


## The same reading again from spoken index [param from_si] (0: from its top), on the same clock: a new
## list of voice words to come, every word heard so far keeping its time, and [member offset] the clock
## that puts the new reading's first word where it was heard before ([param at] until it is heard).
## Skipped-ahead words are said all the same: each is given a time before [param at], spaced as the
## estimate [param est] spaces them, so what they cue is done before the reading lands.
func seek(from_si: int, at: float, est := PackedFloat32Array()) -> void:
	var last := -1
	for k in mini(from_si, st0.size()):
		if st1[k] != NO_TIME:
			last = k
	for k in range(last + 1, mini(from_si, st0.size())):
		var e0 := est[k] if k < est.size() else float(k) * A_WORD
		var e1 := est[from_si] if from_si < est.size() else float(from_si) * A_WORD
		st0[k] = at - maxf(e1 - e0, 0.0)
		st1[k] = st0[k] + 0.3
	map = PackedInt32Array()
	_match.reset(clampi(from_si, 0, _norms.size()))
	_loose = []
	_gaps = {}
	_known = -2
	_heard = PackedByteArray()
	_heard.resize(_norms.size())
	_was0 = st0.duplicate()
	offset = at
	_placing = true
	_fill()


## Take in every voice word not yet seen. A list that shrank is a new reading - start over.
func extend(words: Array) -> void:
	if words.size() < map.size():
		reset(_norms, start_si, _est)
	if words.size() == map.size():
		return
	for i in range(map.size(), words.size()):
		var w: Dictionary = words[i]
		var got := _match.step(WordMatch.norm(String(w.get("text", ""))), _norms)
		if _match.fresh() and not _loose.is_empty():
			_gaps[got] = [float(_loose[0][0]), float(_loose.back()[1])]
		# ...a seek's clock put where its first word was heard before, once that word is matched
		if got >= 0 and _placing:
			_placing = false
			if got < _was0.size() and _was0[got] != NO_TIME:
				offset = _was0[got] - float(w.get("t0", 0.0))
		map.append(got)
		if got >= 0:
			_known = -2
			st1[got] = float(w.get("t1", 0.0)) + offset
			# ...its start from its first part heard in this reading (a word the voice says in two keeps the first's)
			if got < _heard.size() and _heard[got] == 0:
				_heard[got] = 1
				st0[got] = float(w.get("t0", 0.0)) + offset
			_loose = []
		else:
			_loose.append([float(w.get("t0", 0.0)) + offset, float(w.get("t1", 0.0)) + offset])
	_fill()


## [member said0] / [member said1] from what is matched: a run of words never matched, before the last
## one that was, is spread evenly over what the voice said in its place (its loose words, "seven" for
## "7"), else the time between its neighbors (a run at the very start ends at the first word matched);
## the words after the last match get the voice's loose words after it, one each, once anything is
## matched (words before it may be no part of the page).
func _fill() -> void:
	said0 = st0.duplicate()
	said1 = st1.duplicate()
	var last := known_last()
	if last >= 0:
		for j in mini(_loose.size(), st0.size() - 1 - last):
			said0[last + 1 + j] = float(_loose[j][0])
			said1[last + 1 + j] = float(_loose[j][1])
	var k := 0
	while k < last:
		if st0[k] != NO_TIME:
			k += 1
			continue
		var a := k
		while st0[k] == NO_TIME:
			k += 1
		var to := st0[k]
		var from := said1[a - 1] if a > 0 else to - float(k - a) * A_WORD
		var said: Array = _gaps.get(k, [])
		if said.size() == 2:
			from = float(said[0])
			to = float(said[1])
		var step := maxf(to - from, 0.0) / float(k - a)
		for j in range(a, k):
			said0[j] = from + step * float(j - a)
			said1[j] = said0[j] + step


## The last spoken index whose end is known, -1 for none.
func known_last() -> int:
	# Kept until a word is matched: a format asks every frame and early in a reading the search walks
	# back over every word not heard yet.
	if _known != -2:
		return _known
	_known = -1
	for i in range(st1.size() - 1, -1, -1):
		if st1[i] != NO_TIME:
			_known = i
			break
	return _known


## The schedule. Place every group of actions in the gap the voice left for it: `actions` are
## `{after, dur, ...}` (anchored after spoken word `after`, in order); the result is `[{a, t0, s}]` -
## each action, when it starts, and the speed it is performed at (1, or less when the gap is short).
## A group finishes [param tail] before the next word, so slack is spent before it starts; a gap
## shorter than the group squeezes it rather than talking over it. A group whose words have not
## arrived is left for a later call. [param opening] is when a group before the first word may begin.
## How long after the word before a group of actions begins, and how long before the next word it is done, as a placing part
## places them ([GapsPart]) and a plan sizes the rests it leaves for them (seconds).
const GAP_LEAD := 0.25
const GAP_TAIL := 0.2


## Each of [param n] spoken words' time along a reading as a voice would say it, [param parse] its script ([method
## MarkedScript.parse]) and [param hold] its intro (s): the settle the voice rests after that, then a word each [constant A_WORD],
## each action's own rest and each silence where it falls. What a mid-way start's past is spaced by, and what is planned before a
## word is heard.
static func guessed(parse: Dictionary, n: int, hold: float) -> PackedFloat32Array:
	var rests := {}
	for a: Variant in parse.get("actions", []):
		var k := int((a as Dictionary)["after"])
		rests[k] = float(rests.get(k, 0.0)) + float((a as Dictionary)["dur"]) + GAP_LEAD + GAP_TAIL
	for q: Variant in parse.get("quiets", []):
		var k := int((q as Dictionary)["si"])
		rests[k] = float(rests.get(k, 0.0)) + float((q as Dictionary)["s"])
	var out := PackedFloat32Array()
	out.resize(n)
	var t := maxf(hold, 0.0) + float(parse.get("settle", 0.0))
	for j in n:
		t += float(rests.get(j, 0.0))
		out[j] = t
		t += A_WORD
	return out


## Each of [param spoken]'s times as the recording [param take] says them (a sound file, its timed words in the JSON beside it),
## [param est] where there is none.
static func timed(spoken: PackedStringArray, est: PackedFloat32Array, take: String) -> PackedFloat32Array:
	var beside := take.get_basename() + ".json"
	if take.is_empty() or not FileAccess.file_exists(beside):
		return est
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(beside))
	var words: Variant = (side as Dictionary).get("words") if side is Dictionary else null
	return timed_by(spoken, est, words if words is Array else [])


## ...as the timed words [param words] say them, matched as a reading's are: one they do not place moves with the nearest they do,
## at [param est]'s spacing. So a plan, a live show and an export of one recording read the same times.
static func timed_by(spoken: PackedStringArray, est: PackedFloat32Array, words: Array) -> PackedFloat32Array:
	var out := est.duplicate()
	if words.is_empty():
		return out
	var f := ReadingFollower.new()
	f.reset(spoken, -1, est)
	f.extend(words)
	# (before the first placed, by the first's offset; after one, by that one's)
	var n := mini(out.size(), f.st0.size())
	var by := 0.0
	for j in n:
		if f.st0[j] != NO_TIME:
			by = f.st0[j] - est[j]
			break
	for j in n:
		if f.st0[j] != NO_TIME:
			out[j] = f.st0[j]
			by = f.st0[j] - est[j]
		else:
			out[j] = est[j] + by
	return out


func place(actions: Array, opening: float, lead: float, tail: float) -> Array:
	var out: Array = []
	var n_s := st0.size()
	var known := known_last()
	var i := 0
	while i < actions.size():
		var n := int((actions[i] as Dictionary)["after"])
		var group: Array = []
		while i < actions.size() and int((actions[i] as Dictionary)["after"]) == n:
			group.append(actions[i])
			i += 1
		if n > 0 and known < 0 or n - 1 > known:
			break
		var prev := (st0[0] - 1.0 if near_past and n_s > 0 else START_PAST) if start_si > 0 else opening - lead
		for k in range(mini(n - 1, n_s - 1), -1, -1):
			if st1[k] != NO_TIME:
				prev = st1[k]
				break
		var next := INF
		for k in range(n, n_s):
			if st0[k] != NO_TIME:
				next = st0[k]
				break
		var total := 0.0
		# ...before a silence its passage opens on (`lead`, [method MarkedScript.quiet_at_start]): set
		# against the next word it would wait out the whole of it
		var quiet := 0.0
		for a: Variant in group:
			total += float((a as Dictionary)["dur"])
			quiet += float((a as Dictionary).get("lead", 0.0))
		var start := prev + lead
		var s := 1.0
		if next < INF:
			var room := next - quiet - tail - start
			if room >= total:
				start = next - quiet - tail - total
			else:
				s = maxf(room, total * 0.25) / total
		var t := start
		for a: Variant in group:
			out.append({"a": a, "t0": t, "s": s})
			t += float((a as Dictionary)["dur"]) * s
	return out
