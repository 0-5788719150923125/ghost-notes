extends RefCounted
class_name StudioPlan

## StudioPlan - what the studio plays, worked out ONE way for its card and its scene: [StudioRows] makes the acts' sounds from the
## episode's take ([method of_take]) and [StudioFormat] plays them as the voice is heard, both through these - the acts a script and
## its Format block give ([method acts_of]), where each begins and ends on the voice's words ([method placed]) and how long one that
## goes on is made ([method horizon]). So a sound the card made is the one the scene plays, and an export hears what was made.
##
## Pure: the same script, block, words and bookend give the same plan. Gate: tests/studio/studio_track_check.gd.

## An act placed before the next words by at least this much (s), and one that goes on under the words begun this much before them.
const TAIL := 0.3
const UNDER_LEAD := 0.15
## How far past the show an act that goes on is made before it is made longer (s), and in what steps.
const HORIZON_SPARE := 20.0
const HORIZON_STEP := 30.0


## The acts of [param script] as its Format block's words [param marks] ([method StudioFormat.marks_of]) and takes [param takes] have
## them: `{parsed, acts}` ([method StudioScript.parse], [method StudioScript.with_takes]).
static func acts_of(script: String, marks: Dictionary, takes: Dictionary) -> Dictionary:
	var parsed := StudioScript.parse(script, marks)
	return {"parsed": parsed, "acts": StudioScript.with_takes(parsed["acts"], takes)}


## Where each of [param acts] begins and ends as follower [param f] has heard the voice so far (of [param spoken_n] words), the show's
## intro [param intro] and outro [param tail] long (s): `{t0, t1}`, INF where it is not known yet. One that goes on under the words
## begins as the word after its mark does and ends as the word it ends at does (its closing mark's, or where another act takes its
## hand), its seconds, or past the last word; one said `alone` is placed in the rest the voice leaves for it
## ([method ReadingFollower.place]). [param held]: acts already begun, each kept where it began (`{i: t0}`).
static func placed(acts: Array, f: ReadingFollower, spoken_n: int, intro: float, tail: float, held := {}) -> Dictionary:
	var t0 := PackedFloat32Array()
	t0.resize(acts.size())
	t0.fill(INF)
	var holding: Array = []
	for a in acts:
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
	var opening := maxf(intro, 0.0) + StudioScript.OPENING * 0.4
	for p in f.place(holding, opening, 0.2, TAIL):
		var k := int((p["a"] as Dictionary)["i"])
		if not held.has(k):
			t0[k] = float(p["t0"])
	var t1 := PackedFloat32Array()
	t1.resize(acts.size())
	for a in acts:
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
		out = f.st1[spoken_n - 1] + StudioScript.PAST_LAST
	if bool(a["timed"]):
		out = minf(out, t0 + float(a["secs"]))
	# every act ends with the outro at the latest, faded out with the picture
	if spoken_n > 0 and last >= spoken_n - 1:
		out = minf(out, f.st1[spoken_n - 1] + maxf(tail, 0.5))
	return maxf(out, t0 + 0.5)


## How long an act that goes on is made, begun at [param t0] and ending at [param t1] (INF while unknown) with the show at [param now]:
## to its end where that is known, else well past the show - with [constant HORIZON_SPARE] to spare, in steps of [constant
## HORIZON_STEP], so a longer one made later keeps every window of the shorter.
static func horizon(t0: float, t1: float, now: float) -> float:
	var need := StudioSounds.OPEN_LEAST
	if t1 < INF and t0 < INF:
		need = t1 - t0 + StudioSounds.RELEASE + 1.0
	elif t0 < INF:
		need = maxf(StudioSounds.OPEN_LEAST, now - t0 + StudioSounds.AHEAD * 2.0)
	return ceilf((need + HORIZON_SPARE) / HORIZON_STEP) * HORIZON_STEP


## The plan for a take: script [param script] with its block's [param marks] and [param takes], the voice's [param words] (each `{text,
## t0, t1}`) with the show's [param intro] and [param tail] - `{acts, t0, t1, horizons}`: what [method StudioSounds.make_all] makes, as
## the scene would make it for that take.
static func of_take(script: String, marks: Dictionary, takes: Dictionary, words: Array, intro: float, tail: float) -> Dictionary:
	var got := acts_of(script, marks, takes)
	var parsed: Dictionary = got["parsed"]
	var acts: Array = got["acts"]
	var spoken: PackedStringArray = parsed["spoken"]
	var f := ReadingFollower.new()
	f.reset(spoken)
	f.extend(words)
	var p := placed(acts, f, spoken.size(), intro, tail)
	var t0: PackedFloat32Array = p["t0"]
	var t1: PackedFloat32Array = p["t1"]
	var horizons := {}
	var lengths := StudioScript.lengths(parsed)
	for a in acts:
		var i := int((a as Dictionary)["i"])
		if not bool((a as Dictionary)["timed"]):
			# (one the take does not place yet made as long as a steady voice would take to reach where it ends)
			horizons[i] = horizon(t0[i], t1[i], 0.0) if t0[i] < INF else maxf(horizon(INF, INF, 0.0),
				ceilf((float(lengths.get(i, 0.0)) + HORIZON_SPARE) / HORIZON_STEP) * HORIZON_STEP)
	return {"acts": acts, "t0": t0, "t1": t1, "horizons": horizons}
