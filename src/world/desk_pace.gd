extends RefCounted
class_name DeskPace

## DeskPace - how a pen keeps time with the voice (next/formats_as_data.md, step 3): when a dictated action may begin, how it is
## paced to its end, how far through it the pen is, when the pen gets out of the way, how long it takes to reach the next. A
## pen's plan ([PenPart]) asks its pace; which pace is its definition's pen part's (`pace`, [constant PenPart.PACES]), never a
## subclass's override. This is the desk's own: as it is said, a little before.
##
## Test: tests/table_show/episode_desk_check.gd, tests/world/letter_check.gd (each desk's pen against its voice).

## The pen part this paces: its plan, the actions it places and the words it follows.
var pen: PenPart


func _init(p: PenPart) -> void:
	pen = p


## When dictated action [param i] may begin, its first word said at [param t0] (INF while it is not): at the
## desk, as it is said - a little before, the pen's lead. INF holds the plan there until it is known.
## A format whose pen writes ahead (a letter's, [LetterPace]) answers for itself.
func due(_i: int, t0: float) -> float:
	return t0 - PenPart.PEN_LEAD if t0 < INF else INF


## When action [param i], begun at [param start], ends: [param end], the desk's - a dictated one's the elastic
## pen's, keeping time with its words, and one done in silence its ink's at the hand's pace. A format that paces
## its pen otherwise answers for itself ([LetterPace]).
func paced_end(_i: int, _start: float, end: float) -> float:
	return end


## How much sooner than its words written action [param i] may begin, the pen free ([method PenPart._build_plan]): none here - a
## format whose pen has room to keep an even pace answers for itself ([EpisodePace]).
func early(_i: int) -> float:
	return 0.0


## When action [param i] ends now that a page turned for it has moved its start to [param start] ([method PenPart._build_plan]):
## [param end], moved with it. A format whose pen keeps to the voice rather than its start answers for itself ([EpisodePace]).
func replanned_end(_i: int, _start: float, end: float) -> float:
	return end


## The quickest action [param i] is ever done, against the hand's pace: one under way when the plan is made again ends no
## sooner than the rest of it takes at this ([method PenPart._build_plan]). A format that dashes some off quicker answers for
## itself ([LetterPace]'s sketches).
func quickest(_i: int) -> float:
	return PenPlan.MAX_PACE


## How long the page lies blank after the intro before anything is done on it (seconds): the settle the voice rests on at the desk
## ([constant Openings.SETTLE], [method DeskScript.parse]) - the desk seen sharp, its name gone, before the teacher speaks.
func blank() -> float:
	return Openings.SETTLE


## When a first stroke not placed yet is due: INF here (the pen lies until the first action is placed). A format whose page lies
## blank a known while first guesses it ([LetterPace]).
func first_guess() -> float:
	return INF


## How far through its writing action [param i] is at [param t] by the plan alone, 0 to 1.
func share(i: int, t: float) -> float:
	var a: Dictionary = pen._actions[i]
	var start := float(pen._plan[i]["start"])
	var end := float(pen._plan[i]["end"])
	var span := int(a.get("span", 0))
	if span <= 0:
		return clampf((t - start) / maxf(end - start, 0.01), 0.0, 1.0)
	var lead := pen._lead_of(i)
	var times := pen._dictation(int(a["after"]), span, start + lead)
	if lead > 0.0:
		# ...the pen keeping time with the words that much early
		var t0s: PackedFloat32Array = times[0]
		var t1s: PackedFloat32Array = times[1]
		for j in t0s.size():
			t0s[j] -= lead
			t1s[j] -= lead
		times = [t0s, t1s]
	return PenPlan.elastic(t, start, end, times[0], times[1])


## Does the pen get out of the way between action [param _last] and action [param next] (-1: the lesson's
## end)? Only for a page [param next] turns: a hand waiting, however long, rests where it stopped, the way
## back to the page shortest from there. Read off the script, never the voice's times, so it never changes
## its mind as a voice's words arrive. A format with more reasons answers for itself ([LetterPace]).
func parks(_last: int, next: int) -> bool:
	return next >= 0 and bool((pen._actions[next] as Dictionary).get("turn", false))


## How long the nib takes over [param px] of the page between two actions: at [constant REACH_SPEED],
## never under [constant REACH_EASE].
func travel(px: float) -> float:
	return maxf(px / PenPart.REACH_SPEED, PenPart.REACH_EASE)


## How many words a written line keeps ahead of the voice saying it: none here - the pen writes each word as it is said. A
## format whose pen leads answers for itself ([EpisodePace]).
func ahead() -> int:
	return 0


## How much of action [param i] is written at [member _now], 0 to 1.
func written(i: int) -> float:
	var a: Dictionary = pen._actions[i]
	if String(a["kind"]) == "strike":
		return clampf((pen._now - float(pen._plan[i]["start"])) / maxf(float(a["write"]), 0.01), 0.0, 1.0)
	# done is done: past its end its share is 1 whatever the dictation ([method _share], held or not); this is asked of
	# every action on the page every frame, where the dictation is worked out word by word
	if pen._now >= float(pen._plan[i]["end"]):
		return 1.0
	var length := pen._length(i)
	return 1.0 if length <= 0.0 else clampf(pen._ink_time(i) / length, 0.0, 1.0)


func ink_time_now(i: int) -> float:
	var u := pen._share(i, pen._now)
	var h: Dictionary = pen._held.get(i, {})
	if h.has("u"):
		var at := float(h["at"])
		var u0 := float(h["u"])
		var from := pen._share(i, at)
		if u0 < from - 0.001:
			# ...behind where the plan made again has it (words came that it was waiting for): it catches up, eased, at most at
			# its quickest, and keeps with the plan from there
			var catch := maxf((from - u0) * pen._length(i) / PenPlan.MAX_PACE, PenPart.CATCH_UP)
			return pen._length(i) * lerpf(u0, maxf(u, from), PenWay.smooth(clampf((pen._now - at) / catch, 0.0, 1.0)))
		var rest := (u - from) / (1.0 - from) if from < 0.98 \
			else (pen._now - at) / maxf(float(pen._plan[i]["end"]) - at, 0.01)
		u = u0 + (1.0 - u0) * clampf(rest, 0.0, 1.0)
	return pen._length(i) * u
