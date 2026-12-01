extends DeskPace
class_name LetterPace

## LetterPace - a letter's pen ([DeskPace]): a line written ahead of the voice ([constant LetterScript.AHEAD_WORDS] words), a
## paragraph the voice waits for begun as the voice gets to it, a page turned once it is read; sketches dashed off or drawn alone;
## the page blank a while first; the pen out of the way for a still; its line returns quicker.
##
## Test: tests/desk/letter_check.gd.

## The letter this paces.
var letter: LetterPart


func _init(d: DeskPart) -> void:
	super(d)
	letter = d.format.part_by("letter") as LetterPart


## When a line may begin: as the voice begins the word [constant LetterScript.AHEAD_WORDS] before its first; for a
## paragraph the voice waits for, as the voice gets to it (its first word less the rest the voice took there,
## `gate_rest`); for a page to turn, once the voice has read the page and the page is turned. Under a picture, and
## anything but a line, the desk's dictation.
func due(i: int, t0: float) -> float:
	var a: Dictionary = desk._actions[i]
	if String(a["kind"]) != "pad-text" or letter._pictured(a):
		return super.due(i, t0)
	if t0 == INF:
		return INF
	var k0 := int(a["after"])
	var due := t0
	match String(a.get("gate", "")):
		"voice":
			due = t0 - float(a.get("gate_rest", 0.0))
		"turn":
			var read = desk._word_t1(k0 - 1)
			due = read + LetterScript.TURN_REST if read < INF else INF
		_:
			due = desk._word_t0(k0 - LetterScript.AHEAD_WORDS) if k0 >= LetterScript.AHEAD_WORDS else t0
	return maxf(due, letter._resume_floor(k0))


## When a line written ahead ends: as the voice ends the word [constant LetterScript.AHEAD_WORDS] before its last, never
## quicker than [constant LetterScript.QUICKEST] its ink's own time nor slower than the desk's slowest pen; a sketch, as
## its words end, no quicker than [method LetterScript.draw_pace], and one drawn alone, or one its mark gives a time, in
## [method LetterScript.drawn_alone]; one under a picture, and anything else, as the desk's. A line runs on into the
## voice's pause after it ([method _runs_on_to]).
func paced_end(i: int, start: float, end: float) -> float:
	var a: Dictionary = desk._actions[i]
	if String(a["kind"]) == "draw" and (int(a.get("span", 0)) == 0 or a.has("drawn_in")):
		# a sketch drawn alone, in the rest the voice waits for it (a dense one dashed off), or in its mark's own time
		# ([method LetterScript.drawn_in_of])
		return start + LetterScript.drawn_alone(float(a.get("write", 0.0)),
			float(a.get("drawn_in", LetterScript.DRAW_ALONE)))
	if String(a["kind"]) == "draw" and int(a.get("span", 0)) > 0:
		# a sketch dashed off where its ink outruns its words ([method LetterScript.draw_pace], the pace the voice's rest
		# after them was sized by); the desk then draws it as slowly as the next line leaves it time for
		var said = desk._word_t1(int(a["after"]) + int(a["span"]) - 1)
		if said == INF:
			return end
		var ink := float(a.get("write", 0.0))
		return clampf(said, start + ink / LetterScript.draw_pace(ink, said - start), start + ink / DeskScript.MIN_PACE)
	if String(a["kind"]) != "pad-text" or letter._pictured(a) or int(a.get("span", 0)) <= 0:
		return end
	var write := float(a.get("write", 0.0))
	var times := letter._ahead_times(a, start)
	var wanted: float = maxf((times[1] as PackedFloat32Array)[int(a["span"]) - 1], letter._runs_on_to(i))
	return clampf(wanted, start + write / LetterScript.QUICKEST, start + write / DeskScript.MIN_PACE)


## A sketch is drawn up to [constant LetterScript.DRAW_QUICKEST] the hand's pace ([method LetterScript.draw_pace],
## [method LetterScript.drawn_alone]): made again while one is under way, the plan keeps that pace.
func quickest(i: int) -> float:
	return LetterScript.DRAW_QUICKEST if String((desk._actions[i] as Dictionary)["kind"]) == "draw" else super(i)


## The page lies blank before the first thing is written ([constant LetterScript.BLANK_PAGE]).
func blank() -> float:
	return LetterScript.BLANK_PAGE


## How far through its writing action [param i] is at [param t]: a line written ahead by the desk's elastic
## dictation over its words' times [constant LetterScript.AHEAD_WORDS] words back ([method _ahead_times]);
## anything else (a line under a picture too) as the desk's.
func share(i: int, t: float) -> float:
	var a: Dictionary = desk._actions[i]
	if String(a["kind"]) != "pad-text" or letter._pictured(a) or int(a.get("span", 0)) <= 0:
		return super.share(i, t)
	var start := float(desk._plan[i]["start"])
	var times := letter._ahead_times(a, start)
	return desk.elastic(t, start, float(desk._plan[i]["end"]), times[0], times[1])


## The pen gets out of the way for a still too, wherever it begins between the two actions.
func parks(last: int, next: int) -> bool:
	if super.parks(last, next):
		return true
	var a: Dictionary = desk._actions[last]
	var from := int(a.get("after", 0)) + int(a.get("span", 0))
	var to = desk.spine().spoken_n if next < 0 else int((desk._actions[next] as Dictionary).get("after", 0))
	for s in letter._spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "still" and int(sp["from"]) >= from and int(sp["from"]) <= to:
			return true
	return false


func travel(px: float) -> float:
	return maxf(px / LetterPart.LINE_RETURN, LetterScript.RETURN)
