extends FormatPart
class_name WordsPart

## WordsPart - acts placed on the voice's words (next/formats_as_data.md, "The spine": the placing part the definition names, as
## [RestsPart] places them in the voice's rests): one that goes on under the words begins as the word after its mark does and ends
## as the word it ends at does (its closing mark's, or where another act takes its hand), its seconds, or past the last word; one
## said `alone` is placed in the rest the voice leaves for it ([method ReadingFollower.place]). What has begun is kept where it
## began. The acts are a script's ([method take_acts]: each `{i, after, under, secs, timed, end, ends}`, [ActMarks]).
##
## Test: tests/world/words_part_unit.gd, tests/studio/studio_live_check.gd (the studio's acts on its words).

## An act placed before the next words by at least this much (s), and one that goes on under the words begun this much before
## them.
const TAIL := 0.3
const UNDER_LEAD := 0.15


var _acts: Array = []
var _t0 := PackedFloat32Array()
var _t1 := PackedFloat32Array()
var _held := {}                 # an act begun -> its start, kept


## The acts to place, none placed yet.
func take_acts(acts: Array) -> void:
	_acts = acts
	_t0 = PackedFloat32Array()
	_t0.resize(acts.size())
	_t0.fill(INF)
	_t1 = _t0.duplicate()
	_held = {}


## Every act's place let go, begun or not: the words were heard again from the start.
func forget_begun() -> void:
	_held = {}


## Whether act [param i] has begun (and so is kept where it began).
func begun(i: int) -> bool:
	return _held.has(i)


## Every act placed again against the words [param follower] has heard (the first [param spoken] the script's), what has begun by
## show time [param now] kept where it began; the show's intro and outro the feed's.
func place(follower: ReadingFollower, spoken: int, now: float) -> void:
	var p := placed(_acts, follower, spoken, format.feed.intro_hold if format.feed != null else 0.0,
		format.feed.tail() if format.feed != null else 0.0, _held)
	_t0 = p["t0"]
	_t1 = p["t1"]
	for i in _t0.size():
		if _t0[i] < INF and now >= _t0[i]:
			_held[i] = _t0[i]


## Each act's start and end as last placed (INF where not known yet).
func starts() -> PackedFloat32Array:
	return _t0


func ends() -> PackedFloat32Array:
	return _t1


## Where each of [param acts] begins and ends as follower [param f] has heard the voice so far (of [param spoken_n] words), the
## show's intro [param intro] and outro [param tail] long (s): `{t0, t1}`, INF where it is not known yet. One that goes on under
## the words begins as the word after its mark does and ends as the word it ends at does (its closing mark's, or where another act
## takes its hand), its seconds, or past the last word; one said `alone` is placed in the rest the voice leaves for it ([method
## ReadingFollower.place]). [param held]: acts already begun, each kept where it began (`{i: t0}`).
static func placed(acts: Array, f: ReadingFollower, spoken_n: int, intro: float, tail: float, held := {}) -> Dictionary:
	var t0 := PackedFloat32Array()
	t0.resize(acts.size())
	t0.fill(INF)
	var holding: Array = []
	for a: Variant in acts:
		var i := int((a as Dictionary)["i"])
		if held.has(i):
			t0[i] = float(held[i])
			continue
		if bool((a as Dictionary)["under"]):
			var w := int((a as Dictionary)["after"])
			if w < f.said0.size() and f.said0[w] != ReadingFollower.NO_TIME:
				t0[i] = f.said0[w] - UNDER_LEAD
			elif w >= spoken_n and spoken_n > 0 and f.known_last() >= spoken_n - 1:
				# written after the last word: as it ends
				t0[i] = f.st1[spoken_n - 1] + 0.3
		else:
			holding.append({"after": int((a as Dictionary)["after"]), "dur": float((a as Dictionary)["secs"]), "i": i})
	var opening := maxf(intro, 0.0) + ActMarks.OPENING * 0.4
	for p: Variant in f.place(holding, opening, 0.2, TAIL):
		var k := int((p["a"] as Dictionary)["i"])
		if not held.has(k):
			t0[k] = float(p["t0"])
	var t1 := PackedFloat32Array()
	t1.resize(acts.size())
	for a: Variant in acts:
		var i := int((a as Dictionary)["i"])
		t1[i] = end_of(a, t0[i], f, spoken_n, tail)
	return {"t0": t0, "t1": t1}


## When act [param a] (begun at [param t0]) ends, as far as follower [param f]'s words say: INF while that is not known.
static func end_of(a: Dictionary, t0: float, f: ReadingFollower, spoken_n: int, tail: float) -> float:
	if t0 == INF:
		return INF
	if not bool(a["under"]):
		return t0 + float(a["secs"])
	var out := INF
	var e := int(a["end"])
	var last := f.known_last()
	if e >= 0:
		if e < f.said0.size() and f.said0[e] != ReadingFollower.NO_TIME:
			out = f.said0[e] - UNDER_LEAD
		elif e >= spoken_n and spoken_n > 0 and last >= spoken_n - 1:
			out = f.st1[spoken_n - 1] + 0.3
	elif String(a["ends"]) == "end" and spoken_n > 0 and last >= spoken_n - 1:
		out = f.st1[spoken_n - 1] + ActMarks.PAST_LAST
	if bool(a["timed"]):
		out = minf(out, t0 + float(a["secs"]))
	# every act ends with the outro at the latest, faded out with the picture
	if spoken_n > 0 and last >= spoken_n - 1:
		out = minf(out, f.st1[spoken_n - 1] + maxf(tail, 0.5))
	return maxf(out, t0 + 0.5)
