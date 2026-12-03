extends FormatPart
class_name LetterPart

## LetterPart - somebody writing a letter at a desk, reading it aloud as the pen puts it down (next/letter.md): the letter's own
## hand and moments ([LetterScript]) laid out on the desk's page, and the camera's arc over it. The rest is the definition's
## generic parts: the desk ([DeskPart]) and its page ([PagePart]), the pen's plan ([PenPart], its pace `letter`: [LetterPace]),
## the pen's gestures ([PenGesturesPart]), the pictures over the frame ([PicturesPart]) and the page camera ([PageCameraPart],
## moving by the letter's row of [Cameras]).
##
## Draws from the reading's document (`_subs.document`): `source`, and `letter`, what the Letter's rows on the Format card
## hand the reading ([method LetterRows.document]): the hand's `seed`, each sketch's SVG (`svgs`), the ink step's layout
## (`ink`) and each picture's file (`pictures`). A letter whose sketches and pictures are not made yet plays all the same.
##
## The pen writes two words ahead ([LetterPace]), and the voice waits where it cannot be (the rests the script wrote). The pen
## lies beside the pad's right edge through the intro, is picked up over the blank page and set down a beat after its last
## action (the page's); `<!-- tap -->`, `<!-- point: camera -->` and a change of ink are its gestures, handed the points at the
## lens and the inks ([method PenGesturesPart.take]). A picture (`<!-- image (full): -->` ... `<!-- /image -->`) is the pictures
## part's, handed the passages: one a hesitation stands before comes up as the pen is taken up again, [constant
## PenPlan.RESUME_LEAD] before the voice goes on.
##
## The camera's arc over a page is the book's and the tablet's ([method _arc]), the letter's answer to how the desk frames its
## page (`desk_framing`): the whole pad as a page opens, closer as the writing gets under way, let go before the turn, between
## the desk's `wide` and `close` framings (the definition's); the page camera moves it, slowly. Only a point at the lens
## ([constant CAMERA_K]) and a still change how close it is; a thought, a point and a tap move where it looks only.
##
## A still (`<!-- still -->`): from the mark to the next written line the camera frames the last drawing on the page, its
## wander stopped, the pen off the pad. The subtitles caption only what cannot be read on the page ([method shown_words]).
## The letter ends when the pen does: an unspoken line after the last word is written before the camera stands back.

## This letter as its definition makes it, for a test or a tool that drives one by hand ([param desk]: a desk of its own in place
## of the definition's, [method Format.use_part]): the format it stands in is its `format`, the desk beside it its `dk`.
static func made(desk: FormatPart = null) -> LetterPart:
	var f := Format.make("letter")
	if desk != null:
		f.use_part("desk", desk)
	return f.part_by("letter") as LetterPart


## The desk it is a part beside ([DeskPart], found by its question, never its class): its document, its camera and its light.
var dk: Object:
	get:
		if _dk == null and format != null:
			_dk = format.answerer("the_desk")
		return _dk
var _dk: Object = null
## The page beside it ([PagePart], found by its key, never its class): what is laid out on it, the moment it is at, its pen.
var pg: Object:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg
var _pg: Object = null
## The pen part beside it ([PenPart], found by its key, never its class): when the pen does each thing - the plan its answers
## read.
var pen_part: Object:
	get:
		if (_pen_part == null or not is_instance_valid(_pen_part)) and format != null:
			_pen_part = format.part_by("pen")
		return _pen_part
var _pen_part: Object = null
## The pen's gestures beside it ([PenGesturesPart], by its key): the taps, the points at the lens and the pens.
var gs: Object:
	get:
		if (_gs == null or not is_instance_valid(_gs)) and format != null:
			_gs = format.part_by("pen_gestures")
		return _gs
var _gs: Object = null
## The pictures over the frame beside it ([PicturesPart], by its key).
var pics: Object:
	get:
		if (_pics == null or not is_instance_valid(_pics)) and format != null:
			_pics = format.part_by("pictures")
		return _pics
var _pics: Object = null

## The camera ([method _arc]): close on the writing (at the desk's `close` framing the camera sees about three fifths of the
## page's height and all its width); wide, the whole pad with a little desk round it, for the opening, each turn and the close.
## Its springs are the Letter's `follow` row, its pace in a still and on a drawing [method desk_camera_pace]. A page closes in
## over ARC_IN from ARRIVE after it has come up (the first from the intro's end, over the blank page, [constant
## PenPlan.BLANK_PAGE]) and lets go over ARC_OUT, done OUT_BEFORE its turn: the springs run about twice their time behind, so the
## turn is seen from nearly the whole pad.
const ARRIVE := 1.0
const ARC_IN := 9.0
const ARC_OUT := 9.0
const OUT_BEFORE := 7.0
## The camera stands back a little for a point at the lens: this share of the way from wide to close at most.
const CAMERA_K := 0.7
## The camera looks at what the pen does away from the line (a point, a tap) from this long before it (its springs are
## slow, and close it sees three fifths of the page), as close as it was.
const AWAY_LEAD := 3.5
## A still is still from its first moment: the camera heads for the drawing [constant AWAY_LEAD] early, its springs' time this
## share of its own, so it has settled when the still begins.
const STILL_SPRING := 0.23
## The camera catches on a drawing: from [constant AWAY_LEAD] before the pen begins it, the camera is close and holds it at
## the frame's middle ([method _caught]) while the line written under it is no more than CATCH_LOW (px of the page) below
## it. Past that it lets go to exactly where it would be with no drawing, slowly: from LET_GO_LEAD (seconds) before that
## line begins, what it aims at moves from the drawing toward the writing at most LET_GO (px a second), taking LET_GO_EASE
## (seconds) to get up to it, on the camera's own slow springs; a function of the plan and the time, as every framing is.
## Caught, its springs are CATCH_SPRING of its own; on a drawing at the page's head it stands as high as CATCH_TOP of the
## page; on a page that opens on one it comes in from the turn's middle to CATCH_IN (seconds) after it, not over the page's
## slow arc - the pen waits for it ([constant LetterScript.DRAW_SETTLE]).
const CATCH_LOW := 360.0
const CATCH_TOP := 0.2
const CATCH_IN := 1.0
const CATCH_SPRING := 0.5
const LET_GO := 30.0
const LET_GO_EASE := 2.0
const LET_GO_LEAD := 3.0
## A bare hesitation's length (seconds), for that guess: the Voice card's Hesitate row as it comes ([ReadingCast]'s
## default; named there, the format would pull the reading's autoloads into every test that builds it).
const HESITATE := 1.5

var _spans: Array = []         # the letter's thoughts, stills, points at the lens and pictures, as it parses them
var _shown := {}               # a spoken word a line of the letter writes -> true ([method shown_words])
var _pauses := {}              # a spoken word a hesitation follows -> true ([member LetterScript] `pauses`)
var _still_from := -1.0        # when the still up now began (its wander's time), -1 for none
var _rests := PackedFloat32Array()  # a spoken word -> the rest the script writes before it ([method rests_of])
var _let_go := {}              # a page -> the turn to it the camera lets go for, once it has begun to ([method _letting_go])
var _let_go_at := -INF         # ...as of this moment
## The hand's seed, the document's `seed`: how each word wavers and so where every line breaks, and the rests the voice
## takes with them ([LetterRows]). The desk's own is the page's seed, its `desk`, so a desk drawn again changes nothing the
## voice says.
var _hand := 1


## The pictures' plate stood over the world.
func mount(_st: SubViewport) -> void:
	if pics != null:
		pics.stand_plate(format)


# --- the document ------------------------------------------------------------------------------

func desk_ensure_doc() -> void:
	if dk._subs == null or not is_instance_valid(dk._subs):
		return
	if not dk._doc_key.is_empty() and not dk.doc_changed(dk._subs):
		return
	var d: Dictionary = dk._subs.document
	dk.set_environment(Surroundings.sanitize(Format.environment_of(format, d)))
	var src := String(d.get("source", ""))
	var letter: Dictionary = d.get("letter", {}) if d.get("letter") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	# hashed as they are, never printed first: every sketch's SVG made into one string, every frame
	var key := "%d|%d|%s|%d|%d|%s" % [src.hash(), int(letter.get("seed", 0)), String(letter.get("hand", "")),
		hash(letter.get("svgs", {})), hash(letter.get("pictures", {})), " ".join(start)]
	if key == dk._doc_key:
		# the desk, what is on it and its light, chosen while it plays ([LetterRows]): the desk dressed again, the letter
		# as it is; nothing it writes, and nothing the voice says, depends on them
		var picks := DeskLook.picks_of(letter, dk.environment, _desk_of(letter), DeskLook.told_by(format))
		if picks != dk.picks or _desk_of(letter) != pg._seed:
			_set_desk(picks, _desk_of(letter))
		return
	dk._doc_key = key
	load_letter(src, letter, start, int(d.get("start_index", -1)))


## Load a letter: [param source] (its text, its marks in it) and [param letter] (`{seed, desk, hand, svgs, ink, pictures,
## things, mood}`, any of them missing - `seed` the hand's ([member _hand]), `desk` the desk's (the hand's when missing),
## its things and mood [method DeskLook.picks_of]); for a reading started mid-way its first words [param start]
## (normalized), [param near] the index they are about. Public for a test, which hands it one by hand.
func load_letter(source: String, letter: Dictionary, start := PackedStringArray(), near := -1) -> void:
	_hand = int(letter.get("seed", _hand))
	var svgs: Dictionary = letter.get("svgs", {}) if letter.get("svgs") is Dictionary else {}
	var ink: Dictionary = letter.get("ink", {}) if letter.get("ink") is Dictionary else {}
	var fonts: Dictionary = ink.get("fonts", {}) if ink.get("fonts") is Dictionary else {}
	_let_go = {}
	pg._records = LetterScript.records_of(ink)
	pg._strokes = {}
	var lengths := {}
	for id in pg._records:
		var got := Ink.strokes_of(pg._records[id], _hand, fonts)
		var sched := Ink.schedule(got["strokes"], _hand)
		pg._strokes[id] = sched
		lengths[id] = float(sched["length"])
	var parsed := LetterScript.parse(source, _hand, svgs, lengths, pg._records,
		Handwriting.of(String(letter.get("hand", ""))))
	pg._actions = parsed["actions"]
	_spans = parsed["spans"]
	pg._first_pen = int(parsed.get("first_pen", 0))
	for a in pg._actions:
		if String((a as Dictionary)["kind"]) == "pad-text":
			pg._strokes[String(a["id"])] = a["strokes"]
	# the pen's gestures, its pens laid by the desk as it is dressed; the passages read over a picture
	var lens: Array = []
	var images: Array = []
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "camera":
			lens.append(sp)
		elif String(sp["kind"]) == "image":
			if bool(sp.get("after_hesitation", false)):
				# up as the pen is taken up again: from its first word back, never from the word before
				sp["fwd"] = INF
				sp["back"] = PenPlan.RESUME_LEAD
			images.append(sp)
	gs.take(lens, LetterScript.pens_of(source))
	_set_desk(DeskLook.picks_of(letter, dk.environment, _desk_of(letter), DeskLook.told_by(format)), _desk_of(letter))
	pics.take(images, _hand)
	for p in parsed["ignored"]:
		push_warning("ghost: letter - %s is in a paragraph the pen writes or draws through, and is not made" % p)
	var spoken: PackedStringArray = parsed["spoken"]
	dk.spine().spoken_n = spoken.size()
	_pauses = {}
	for h in parsed.get("pauses", []):
		_pauses[int(h)] = true
	_rests = rests_of(parsed)
	_shown = {}
	for a in pg._actions:
		var act: Dictionary = a
		if String(act["kind"]) == "pad-text":
			for k in range(int(act.get("after", 0)),
				mini(int(act.get("after", 0)) + int(act.get("span", 0)), dk.spine().spoken_n)):
				_shown[k] = true
	pics.load_pictures(_picture_files(images, letter.get("pictures", {}) if letter.get("pictures") is Dictionary else {}))
	dk._begin(spoken, start, near, func() -> PackedFloat32Array: return DeskScript.word_starts(parsed))


## Every picture the letter shows ([param images], its passages), by its key: [param paths] (key -> file) first, the painter's
## library for one not handed, none for one not painted.
static func _picture_files(images: Array, paths: Dictionary) -> Dictionary:
	var out := {}
	for s in images:
		var key := String((s as Dictionary)["key"])
		if out.has(key):
			continue
		var path := String(paths.get(key, ""))
		if path.is_empty() or not FileAccess.file_exists(path):
			path = Illustrations.path_for(key)
		if not path.is_empty() and FileAccess.file_exists(path):
			out[key] = ProjectSettings.globalize_path(path)
	return out


# --- the clock ----------------------------------------------------------------------------------

## The pictures up now, over the desk.
func after_advance(_delta: float) -> void:
	pics.show(pg._now)


## The span of [param kind] up at the page's moment, {} for none: `{span, t0, t1}`, its window ([method _window]).
func _span_now(kind: String) -> Dictionary:
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) != kind:
			continue
		var w := _window(sp)
		if w.x < INF and pg._now >= w.x and pg._now <= w.y:
			return {"span": sp, "t0": w.x, "t1": w.y}
	return {}


## When a span is up: a thought from its first word to the end of its last; a still from the end of the word before its
## mark to the first word of the line written next (it holds over no words of its own). Words not heard yet are guessed
## ([method PenPart._guess]); INF before any is.
func _window(sp: Dictionary) -> Vector2:
	var from := int(sp["from"])
	var to := int(sp["to"])
	if String(sp["kind"]) == "still":
		var a = pen_part._guess(from - 1, true) if from > 0 else 0.0
		var b = pen_part._guess(to, false) if to < dk.spine().spoken_n else INF
		return Vector2(a, b)
	return Vector2(pen_part._guess(from, false), pen_part._guess(to - 1, true))


## What this format shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture a passage is
## read over, each over the whole screen - never a sketch, which the pen draws ([Sketches]).
static func pictures_in(body: String) -> Array:
	return Manuscript.images(LetterScript.pictures_only(body))


## The intro ends before the page's blank moment ([constant PenPlan.BLANK_PAGE]): the title and the lens's blur go
## that long before the pen first touches the page (planned, else its first word less the voice's head start for it), so
## the empty pad is seen.
func desk_opening() -> float:
	# (from its first word itself: its blank page is its settle, never the desk's as well)
	var t = pen_part._word_t0(0)
	if t == INF:
		return INF
	var touch := float(pen_part._plan[0]["start"]) if not pen_part._plan.is_empty() else INF
	var first: Dictionary = pg._actions[0] if not pg._actions.is_empty() else {}
	return (touch if touch < INF else t - float(first.get("gate_rest", 0.0))) - PenPlan.BLANK_PAGE


## The words read on the page, which the subtitles leave uncaptioned ([method SpinePart.captioned]): every word a line of the
## letter writes. A thought, a thought said as a sketch is drawn, a word the voice says that no line has is captioned, and so is
## everything while a picture covers the screen.
func shown_words() -> Dictionary:
	return _shown


## The close waits for the pen: down to black over the outro once the last word is said and the last thing written is done.
func desk_end_fade() -> float:
	var last = dk.spine().follower.known_last()
	if dk.spine().spoken_n == 0 or last < dk.spine().spoken_n - 1:
		return 1.0
	var end = dk.spine().follower.st1[last]
	if pg._now < end:
		return 1.0          # nothing fades before the last word is said: the plan is not walked every frame
	for p in pen_part._plan:
		var e := float((p as Dictionary)["end"])
		if e == INF:
			return 1.0
		end = maxf(end, e)
	var o := maxf(dk.feed.tail(), 0.0)
	var beat := minf(0.8, o * 0.15)
	var x := clampf((pg._now - (end + beat)) / maxf(o - beat, 0.05), 0.0, 1.0)
	return 1.0 - x * x * (3.0 - 2.0 * x)


## The letter is over once its last word is said and the pen has done its last.
func desk_ended() -> bool:
	if not dk._ended_own():
		return false
	for p in pen_part._plan:
		if float((p as Dictionary)["end"]) > pg._now:
			return false
	return true


## The desk's seed a document's `letter` names: its `desk`, or the hand's where it names none.
func _desk_of(letter: Dictionary) -> int:
	return int(letter.get("desk", letter.get("seed", _hand)))


## The desk's look from its seed ([param desk]) and what was chosen for it ([param picks]), a pen by it for each ink, dressed
## again when they changed - and its pens laid by it.
func _set_desk(picks: Dictionary, desk: int) -> void:
	dk.set_look(picks, desk, gs.pens())
	gs.lay_pens()


# --- the camera ---------------------------------------------------------------------------------

## How close the camera is meant to be at the page's moment, 0 wide to 1 close: the page's arc - in over [constant ARC_IN] once
## it has come up ([param caught] on a drawing, from the turn's middle to [constant CATCH_IN] after it), out over
## [constant ARC_OUT] before its turn - wide before the letter opens and once it is over. A turn not planned yet (a live
## reading's words arrive a sentence at a time) is guessed from its first word's ([method PenPart._guess]), so the
## camera lets go in time.
func _arc(caught := false) -> float:
	if dk._ended():
		return 0.0
	var page = pg._pages().x
	var opening = dk._opening()
	var opened = opening if opening < INF else maxf(dk.feed.intro_hold, 0.0)
	var turns := INF
	for i in pg._turn_actions():
		var a: Dictionary = pg._actions[i]
		var ta := float(pen_part._plan[i]["turn_at"])
		if ta == INF:
			ta = _turn_guess(int(a.get("after", 0))) - PenPlan.TURN
		if int(a["page"]) == page:
			opened = ta + PenPlan.TURN
		elif int(a["page"]) > page:
			turns = _letting_go(int(a["page"]), ta)
			break
	var k := smoothstep(opened + ARRIVE, opened + ARRIVE + ARC_IN, pg._now)
	if caught:
		k = smoothstep(opened - PenPlan.TURN * 0.5, opened + CATCH_IN, pg._now)
	if turns < INF:
		k = minf(k, 1.0 - smoothstep(turns - OUT_BEFORE - ARC_OUT, turns - OUT_BEFORE, pg._now))
	return k


## The turn the camera lets go for only ever comes sooner: a turn not planned yet is a guess at a word not heard yet
## ([method _turn_guess]), and a live reading's words arrive a sentence at a time, each moving it later, so the camera
## letting go would come in again. Once it has begun to let go for the turn to [param page], it lets go for the soonest
## [param ta] it has been told; a jump in time forgets it. An export knows every word's time, and is only ever told one.
func _letting_go(page: int, ta: float) -> float:
	if absf(pg._now - _let_go_at) > 1.0:
		_let_go = {}
	_let_go_at = pg._now
	var held := float(_let_go.get(page, INF))
	var t := minf(held, ta)
	if held < INF or pg._now >= ta - OUT_BEFORE - ARC_OUT:
		_let_go[page] = t
	return t


## When the line a turn is for begins, its first word [param si] not heard yet: from the last word heard, at the pace the
## voice has kept over its last [constant PenPlan.PACE_WORDS] words (less the rests the script wrote among them), and with the
## rests the script writes before the words to come ([method rests_of]) - never quicker than the desk's steady guess
## ([constant PenPlan.EST_WORD] a word), which counts no rest.
func _turn_guess(si: int) -> float:
	var known = dk.spine().follower.known_last()
	if known < 1 or si <= known or si >= _rests.size():
		return pen_part._guess(si, false)
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 = pen_part._word_t0(back)
	var t1 = pen_part._word_t1(known)
	if t0 == INF or t1 == INF:
		return pen_part._guess(si, false)
	var rested := 0.0
	for j in range(back + 1, known + 1):
		rested += _rests[j]
	var pace := maxf((t1 - t0 - rested) / float(known - back + 1), PenPlan.EST_WORD)
	var t = t1 + float(si - known - 1) * pace
	for j in range(known + 1, si + 1):
		t += _rests[j]
	return t


## The rests the script writes the voice, before each of [param parsed]'s spoken words (seconds): the rests its marks hold
## for ([LetterScript]'s `action-hold`: the blank page, a picture clearing, a strike decided...) and the writer's
## hesitations (a bare one at [constant HESITATE]), read off the text the voice reads, word by word as [method
## DeskScript.rehearsal] reads it.
static func rests_of(parsed: Dictionary) -> PackedFloat32Array:
	var n := (parsed["spoken"] as PackedStringArray).size()
	var out := PackedFloat32Array()
	out.resize(n + 1)
	var token := RegEx.create_from_string("<!--\\s*action-hold\\s*:\\s*([0-9.]+)\\s*-->|<!--\\s*hesitation\\s*(?::\\s*([0-9.]+))?\\s*-->|<!--.*?-->|\\S+")
	var k := 0
	var rest := 0.0
	for m in token.search_all(String(parsed["speakable"])):
		if not m.get_string(1).is_empty():
			rest += float(m.get_string(1))
		elif m.get_string().contains("hesitation") and m.get_string().begins_with("<!--"):
			rest += float(m.get_string(2)) if not m.get_string(2).is_empty() else HESITATE
		elif not m.get_string().begins_with("<!--") and not WordMatch.norm(m.get_string()).is_empty() and k < n:
			out[k] = rest
			rest = 0.0
			k += 1
	return out


## The framing: the desk's place on the page, the column's middle across, as close as the page's arc ([method _arc]),
## caught on a drawing ([method _caught]), and for a still, close on the last drawing on the page.
func desk_framing() -> Dictionary:
	var f = dk._framing_own()
	var caught := _caught()
	f["k"] = _arc(not caught.is_empty())
	f["line"] = Vector2(LegalPad.TEXT_X + LetterScript.LINE_W * 0.5, (f["line"] as Vector2).y)
	if not caught.is_empty():
		# (the desk aims 60 px under the line it is handed) - letting go, toward the writing no quicker than LET_GO
		var natural := (f["line"] as Vector2).y + 60.0
		var held := float(caught["aim"])
		if caught.has("from"):
			held = minf(natural, held + let_go_travel(pg._now - float(caught["from"])))
		if held < natural - 0.01 or not caught.has("from"):
			f["line"] = Vector2((f["line"] as Vector2).x, held - 60.0)
			f["top"] = CATCH_TOP
	var still := _span_now("still")
	if still.is_empty() and _still_soon():
		var box := _last_drawn()
		if box.size.x > 0.0:
			f["line"] = box.get_center() - Vector2(0.0, 60.0)
			f["k"] = 1.0
			return f
	if not still.is_empty():
		var box := _last_drawn()
		if box.size.x > 0.0:
			f["line"] = box.get_center() - Vector2(0.0, 60.0)
			f["k"] = 1.0
		if _still_from < 0.0:
			_still_from = pg._now
		return f
	_still_from = -1.0
	# a point at the lens, under way or soon: stood back, so the pen held up reads as a pen
	if gs.lens_near(pg._now, AWAY_LEAD):
		f["k"] = minf(float(f["k"]), CAMERA_K)
	# a point or a tap, under way or soon: framed on what it is about, as close as it was
	var page = pg._pages().x
	for i in pg._page_actions(page):
		var a: Dictionary = pg._actions[i]
		var start := float(pen_part._plan[i]["start"])
		if start == INF or start > pg._now + AWAY_LEAD:
			break
		if float(pen_part._plan[i]["end"]) < pg._now:
			continue
		if String(a["kind"]) == "point":
			var b = pg.target_box(a)
			if b.size.x >= 0.0:
				f["line"] = b.get_center() - Vector2(0.0, 60.0)
				# ...and one under way keeps it there till it is done, lingering (LetterScript.POINT_LINGER), never
				# taken off to the next thing before it is
				if start <= pg._now:
					break
		elif String(a["kind"]) == "tap":
			f["line"] = (a["spot"] as Vector2) - Vector2(0.0, 60.0)
	return f


## The drawing the camera is caught on ([constant CATCH_LOW]): `{aim}` - the page's y it holds at the frame's middle, the
## drawing's - or {} for none: the last drawing on the page up now begun, or to be within [constant AWAY_LEAD]; and from
## [constant LET_GO_LEAD] before the first line under it past CATCH_LOW begins, `from` - when it lets go ([method
## let_go_travel]).
func _caught() -> Dictionary:
	var page = pg._pages().x
	var drawn := -1
	for i in pg._page_actions(page):
		var a: Dictionary = pg._actions[i]
		var start := float(pen_part._plan[i]["start"])
		if String(a["kind"]) == "draw" and a.has("at") and start <= pg._now + AWAY_LEAD:
			drawn = i
		elif start > pg._now:
			break
	if drawn < 0:
		return {}
	var d: Dictionary = pg._actions[drawn]
	var at: Vector2 = d["at"]
	var mid := (at.y - float(d["h"]) + at.y + float(d["d"])) * 0.5
	for i in pg._page_actions(page):
		var a: Dictionary = pg._actions[i]
		if i > drawn and String(a["kind"]) == "pad-text" and a.has("at") and (a["at"] as Vector2).y - mid > CATCH_LOW:
			var from := float(pen_part._plan[i]["start"]) - LET_GO_LEAD
			return {"aim": mid, "from": from} if pg._now >= from else {"aim": mid}
	return {"aim": mid}


## How far the camera's aim has gone [param s] seconds after it began to let go of a drawing (px of the page): up to
## [constant LET_GO] a second over [constant LET_GO_EASE], then at it.
static func let_go_travel(s: float) -> float:
	if s <= 0.0:
		return 0.0
	if s < LET_GO_EASE:
		return LET_GO * s * s / (2.0 * LET_GO_EASE)
	return LET_GO * (s - LET_GO_EASE * 0.5)


## Is a still about to begin - within [constant AWAY_LEAD]?
func _still_soon() -> bool:
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "still":
			var w := _window(sp)
			if w.x < INF and pg._now < w.x and pg._now > w.x - AWAY_LEAD:
				return true
	return false


## What the camera's follow makes of this moment: its own slow pace, quicker caught on a drawing ([constant CATCH_SPRING]),
## quick through a still and the run-up to it ([constant STILL_SPRING]).
func desk_camera_pace() -> float:
	if _still_soon() or not _span_now("still").is_empty():
		return STILL_SPRING
	var caught := _caught()
	return CATCH_SPRING if not caught.is_empty() and not caught.has("from") else 1.0


## The time the camera's wander is read at: frozen through a still, where it began.
func desk_wander_time() -> float:
	return _still_from if _still_from >= 0.0 else pg._now


## The box of the last drawing begun on the page up now (px), a box of negative size for none.
func _last_drawn() -> Rect2:
	var page = pg._pages().x
	var out := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	for i in pg._page_actions(page):
		var a: Dictionary = pg._actions[i]
		if float(pen_part._plan[i]["start"]) > pg._now:
			break
		if String(a["kind"]) == "draw" and a.has("at"):
			var at: Vector2 = a["at"]
			out = Rect2(at.x, at.y - float(a["h"]), float(a["w"]), float(a["h"]) + float(a["d"]))
	return out
