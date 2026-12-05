extends DeskPace
class_name LetterPace

## LetterPace - a letter's pen ([DeskPace]): a line written ahead of the voice ([constant PenPlan.AHEAD_WORDS] words), a
## paragraph the voice waits for begun as the voice gets to it, a page turned once it is read; sketches dashed off or drawn alone;
## the page blank a while first, the first stroke guessed at its end; the pen out of the way for a still; its line returns
## quicker. The writer hesitates too: through a hesitation the pen stops after the word before it and takes up again [constant
## PenPlan.RESUME_LEAD] before the voice goes on ([method resume_floor]).
##
## What it reads of the letter it paces (the format's `letter` part, by its key): `_spans` (its thoughts, stills and pictures,
## `{kind, from, to}`) and `_pauses` (each spoken word a hesitation follows).
##
## Test: tests/world/letter_check.gd.

## The letter this paces: the format's `letter` part.
var letter: LetterPart


func _init(p: PenPart) -> void:
	super(p)
	letter = p.format.part_by("letter") as LetterPart


## When a line may begin: as the voice begins the word [constant PenPlan.AHEAD_WORDS] before its first; for a
## paragraph the voice waits for, as the voice gets to it (its first word less the rest the voice took there,
## `gate_rest`); for a page to turn, once the voice has read the page and the page is turned. Under a picture, and
## anything but a line, the desk's dictation.
func due(i: int, t0: float) -> float:
	var a: Dictionary = pen._actions[i]
	if String(a["kind"]) != "pad-text" or pictured(a):
		return super.due(i, t0)
	if t0 == INF:
		return INF
	var k0 := int(a["after"])
	var due := t0
	match String(a.get("gate", "")):
		"voice":
			due = t0 - float(a.get("gate_rest", 0.0))
		"turn":
			var read := pen._word_t1(k0 - 1)
			due = read + PenPlan.TURN_REST if read < INF else INF
		_:
			due = pen._word_t0(k0 - PenPlan.AHEAD_WORDS) if k0 >= PenPlan.AHEAD_WORDS else t0
	return maxf(due, resume_floor(k0))


## When a line written ahead ends: as the voice ends the word [constant PenPlan.AHEAD_WORDS] before its last, never
## quicker than [constant PenPlan.QUICKEST] its ink's own time nor slower than the desk's slowest pen; a sketch, as
## its words end, no quicker than [method PenPlan.draw_pace], and one drawn alone, or one its mark gives a time, in
## [method PenPlan.drawn_alone]; one under a picture, and anything else, as the desk's. A line runs on into the
## voice's pause after it ([method runs_on_to]).
func paced_end(i: int, start: float, end: float) -> float:
	var a: Dictionary = pen._actions[i]
	if String(a["kind"]) == "draw" and (int(a.get("span", 0)) == 0 or a.has("drawn_in")):
		# a sketch drawn alone, in the rest the voice waits for it (a dense one dashed off), or in its mark's own time
		# ([method LetterScript.drawn_in_of])
		return start + PenPlan.drawn_alone(float(a.get("write", 0.0)),
			float(a.get("drawn_in", PenPlan.DRAW_ALONE)))
	if String(a["kind"]) == "draw" and int(a.get("span", 0)) > 0:
		# a sketch dashed off where its ink outruns its words ([method PenPlan.draw_pace], the pace the voice's rest
		# after them was sized by); the desk then draws it as slowly as the next line leaves it time for
		var said := pen._word_t1(int(a["after"]) + int(a["span"]) - 1)
		if said == INF:
			return end
		var ink := float(a.get("write", 0.0))
		return clampf(said, start + ink / PenPlan.draw_pace(ink, said - start), start + ink / PenPlan.MIN_PACE)
	if String(a["kind"]) != "pad-text" or pictured(a) or int(a.get("span", 0)) <= 0:
		return end
	var write := float(a.get("write", 0.0))
	var times: Array = ahead_times(a, start)
	var wanted: float = maxf((times[1] as PackedFloat32Array)[int(a["span"]) - 1], runs_on_to(i))
	return clampf(wanted, start + write / PenPlan.QUICKEST, start + write / PenPlan.MIN_PACE)


## A sketch is drawn up to [constant PenPlan.DRAW_QUICKEST] the hand's pace ([method PenPlan.draw_pace],
## [method PenPlan.drawn_alone]): made again while one is under way, the plan keeps that pace.
func quickest(i: int) -> float:
	return PenPlan.DRAW_QUICKEST if String((pen._actions[i] as Dictionary)["kind"]) == "draw" else super(i)


## The page lies blank before the first thing is written ([constant PenPlan.BLANK_PAGE]).
func blank() -> float:
	return PenPlan.BLANK_PAGE


## A first stroke not placed yet is guessed at the end of the letter's blank page, from when the page is first seen sharp.
func first_guess() -> float:
	var opening := float(pen._by("page_opening").call("page_opening"))
	return opening + PenPlan.BLANK_PAGE if opening < INF else INF


## How far through its writing action [param i] is at [param t]: a line written ahead by the desk's elastic
## dictation over its words' times [constant PenPlan.AHEAD_WORDS] words back ([method ahead_times]);
## anything else (a line under a picture too) as the desk's.
func share(i: int, t: float) -> float:
	var a: Dictionary = pen._actions[i]
	if String(a["kind"]) != "pad-text" or pictured(a) or int(a.get("span", 0)) <= 0:
		return super.share(i, t)
	var start := float(pen._plan[i]["start"])
	var times: Array = ahead_times(a, start)
	return PenPlan.elastic(t, start, float(pen._plan[i]["end"]), times[0], times[1])


## The pen gets out of the way for a still too, wherever it begins between the two actions.
func parks(last: int, next: int) -> bool:
	if super.parks(last, next):
		return true
	var a: Dictionary = pen._actions[last]
	var from := int(a.get("after", 0)) + int(a.get("span", 0))
	var to := pen.spine_st.spoken_n if next < 0 else int((pen._actions[next] as Dictionary).get("after", 0))
	for s: Variant in letter._spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "still" and int(sp["from"]) >= from and int(sp["from"]) <= to:
			return true
	return false


func travel(px: float) -> float:
	return PenPlan.hand_reach(px)


## Is line [param a] read under a picture ([method FramePictures.over]) - where nobody reads along, and the desk's dictation keeps
## the pen with the voice?
func pictured(a: Dictionary) -> bool:
	return FramePictures.over(int(a.get("after", 0)), letter._spans)


## The soonest the pen may write spoken word [param k]: [constant PenPlan.RESUME_LEAD] before the voice goes on from a
## hesitation that comes between the word the voice is on as the pen writes it ([constant PenPlan.AHEAD_WORDS] back) and the word
## itself; -INF for none.
func resume_floor(k: int) -> float:
	var soonest := -INF
	for h in range(maxi(k - PenPlan.AHEAD_WORDS, 0), k):
		if letter._pauses.has(h):
			var on := pen._word_t0(h + 1)
			if on == INF:
				on = pen._guess(h + 1, false)
			soonest = maxf(soonest, on - PenPlan.RESUME_LEAD)
	return soonest


## The times the pen writes line [param a]'s spoken words by, begun at [param start]: `[t0s, t1s]` - each word the voice's
## word [constant PenPlan.AHEAD_WORDS] before it, never before the line may begin (the first words of a paragraph the
## voice waits for, written as it gets there), nor past a hesitation before the pen is taken up again ([method
## resume_floor]). A word said before the line begins is written at the pen's quickest: no sooner than [constant
## PenPlan.QUICKEST] the ink's time from the line's start (given the start for all of them, the elastic pen would
## smooth them over its window and write the first words of a line behind the voice).
func ahead_times(a: Dictionary, start: float) -> Array:
	var t0s := PackedFloat32Array()
	var t1s := PackedFloat32Array()
	var k0 := int(a["after"])
	var last := start
	var ends: PackedFloat32Array = a.get("ends", PackedFloat32Array())
	for j in int(a["span"]):
		var k := k0 + j - PenPlan.AHEAD_WORDS
		var w0 := pen._word_t0(k) if k >= 0 and (String(a.get("gate", "")) == "" or k >= k0) else -INF
		var w1 := pen._word_t1(k) if w0 > -INF else -INF
		if w0 == INF or w1 == INF:
			w0 = last + 0.05
			w1 = w0 + PenPlan.EST_WORD * 0.9
		var resume := resume_floor(k0 + j)
		if resume > w0:
			w1 = maxf(w1, resume + (w1 - w0))
			w0 = resume
		if w0 < start:
			w0 = maxf(w0, start + (ends[j - 1] if j > 0 and j - 1 < ends.size() else 0.0) / PenPlan.QUICKEST)
			w1 = maxf(w1, start + (ends[j] if j < ends.size() else 0.0) / PenPlan.QUICKEST)
		t0s.append(maxf(w0, start))
		t1s.append(maxf(w1, start + 0.01))
		last = t1s[t1s.size() - 1]
	return [t0s, t1s]


## When line [param i] may end at the latest and the next still begin on time: as the nib must leave for it, where the
## next line of the paragraph begins as the voice begins the word [constant PenPlan.AHEAD_WORDS] before its first;
## -INF where it begins otherwise (a turn, a paragraph the voice waits for, under a picture), across a hesitation (the
## writer stops there too, [method resume_floor]), or before that word is heard. A line ends as the voice ends the word
## two before its last; where that word ends a sentence, the line is written on into the pause after it so the pen does
## not stand at the line's end through it (inside a line the elastic pen slows through the same pause, [method
## PenPlan.elastic]).
func runs_on_to(i: int) -> float:
	if i + 1 >= pen._actions.size():
		return -INF
	var a: Dictionary = pen._actions[i]
	var b: Dictionary = pen._actions[i + 1]
	if String(b["kind"]) != "pad-text" or int(b.get("span", 0)) <= 0 or bool(b.get("turn", false)) \
			or bool(b.get("para", false)) or not String(b.get("gate", "")).is_empty() or pictured(b):
		return -INF
	var k1 := int(b["after"])
	if k1 != int(a["after"]) + int(a["span"]) or k1 < PenPlan.AHEAD_WORDS:
		return -INF
	for h in range(maxi(k1 - PenPlan.AHEAD_WORDS - 1, 0), k1):
		if letter._pauses.has(h):
			return -INF
	var due := pen._word_t0(k1 - PenPlan.AHEAD_WORDS)
	return due - pen._way(i, i + 1) if due < INF else -INF
