extends FormatPart
class_name LetterPart

## LetterPart - somebody writing a letter at a desk, reading it aloud as the pen puts it down: the letter's own
## hand and moments ([LetterScript]) laid out on the desk's page, and the camera's arc over it. The rest is the definition's
## generic parts: the desk ([DeskPart]) and its page ([PagePart]), the pen's plan ([PenPart], its pace `ahead`),
## the pen's gestures ([PenGesturesPart]), the pictures over the frame ([PicturesPart]) and the page camera ([PageCameraPart],
## moving by the letter's row of [Cameras]).
##
## Draws from the reading's document (the desk's, [DeskState]): `source`, and `letter`, what the Letter's rows on the Format card
## hand the reading ([method LetterRows.document]): the hand's `seed`, each sketch's SVG (`svgs`), the ink step's layout
## (`ink`) and each picture's file (`pictures`). A letter whose sketches and pictures are not made yet plays all the same.
##
## The pen writes two words ahead ([method PenPart.ahead_times]), and the voice waits where it cannot be (the rests the script
## wrote). The pen lies beside the pad's right edge through the intro, is picked up over the blank page and set down a beat after
## its last action (the page's); `<!-- tap -->`, `<!-- point: camera -->` and a change of ink are its gestures, handed the points
## at the lens and the inks ([method PenGesturesPart.take]). A picture (`<!-- image (full): -->` ... `<!-- /image -->`) is the
## pictures part's, handed the passages: one a hesitation stands before comes up as the pen is taken up again, [constant
## PenPlan.RESUME_LEAD] before the voice goes on.
##
## The camera's arc over a page is the book's and the tablet's ([method _arc]), the letter's answer to how the desk frames its
## page ([member DeskState.framing]): the whole pad as a page opens, closer as the writing gets under way, let go before the turn,
## between the desk's `wide` and `close` framings (the definition's); the page camera moves it, slowly. Only a point at the lens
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
var dk: FormatPart:
	get:
		if _dk == null and format != null:
			_dk = format.answerer("the_desk")
		return _dk

var _dk: FormatPart = null
## The page beside it ([PagePart], found by its key, never its class): what is laid out on it, the moment it is at, its pen.
var pg: FormatPart:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg

var _pg: FormatPart = null
## The pen part beside it ([PenPart], found by its key, never its class): when the pen does each thing - the plan its answers
## read.
var pen_part: FormatPart:
	get:
		if (_pen_part == null or not is_instance_valid(_pen_part)) and format != null:
			_pen_part = format.part_by("pen")
		return _pen_part

var _pen_part: FormatPart = null
## The pen's gestures beside it ([PenGesturesPart], by its key): the taps, the points at the lens and the pens.
var gs: FormatPart:
	get:
		if (_gs == null or not is_instance_valid(_gs)) and format != null:
			_gs = format.part_by("pen_gestures")
		return _gs

var _gs: FormatPart = null
## The pictures over the frame beside it ([PicturesPart], by its key).
var pics: FormatPart:
	get:
		if (_pics == null or not is_instance_valid(_pics)) and format != null:
			_pics = format.part_by("pictures")
		return _pics

var _pics: FormatPart = null
## What the page, the pen's plan, the spine and the desk share ([PageState], [PenState], [SpineState], [DeskState]), each taken
## once: the moment, what is laid out, when the pen does each thing, the words heard, the desk's document.
var page_st: PageState
var pen_st: PenState
var spine_st: SpineState
var desk_st: DeskState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]); and the desk's opening,
## framing and close answered in its place.
func took_parts() -> void:
	page_st = PageState.of(format)
	pen_st = PenState.of(format)
	spine_st = SpineState.of(format)
	desk_st = DeskState.of(format)
	desk_st.opening = desk_opening
	desk_st.framing = desk_framing
	desk_st.ended = desk_ended
	desk_st.end_fade = desk_end_fade
	desk_st.wander_time = desk_wander_time
	desk_st.camera_pace = desk_camera_pace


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
## A bare hesitation's length (seconds), for that guess: a voice's Hesitations as it comes.
const HESITATE := Delivery.HESITATE_DEFAULT

var _spans: Array = []         # the letter's thoughts, stills, points at the lens and pictures, as it parses them
## Each still's first word, and the first word of the line written next ([method _still_window]).
var _stills_from := PackedInt32Array()
var _stills_to := PackedInt32Array()
var _first_rest := 0.0         # the first action's rest before the voice (`gate_rest`)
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
		pics.call(&"stand_plate", format)


# --- the document ------------------------------------------------------------------------------

func desk_ensure_doc() -> void:
	var ds := desk_st
	if ds.subs == null or not is_instance_valid(ds.subs):
		return
	if not ds.doc_key.is_empty() and not format.doc_changed(ds.subs):
		return
	var d: Dictionary = ds.subs.get(&"document")
	dk.call(&"set_environment", Surroundings.sanitize(Format.environment_of(format, d)))
	var src := String(d.get("source", ""))
	var letter: Dictionary = d.get("letter", {}) if d.get("letter") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	# hashed as they are, never printed first: every sketch's SVG made into one string, every frame
	var key := "%d|%d|%s|%d|%d|%s" % [src.hash(), int(letter.get("seed", 0)), String(letter.get("hand", "")),
		hash(letter.get("svgs", {})), hash(letter.get("pictures", {})), " ".join(start)]
	if key == ds.doc_key:
		# the desk, what is on it and its light, chosen while it plays ([LetterRows]): the desk dressed again, the letter
		# as it is; nothing it writes, and nothing the voice says, depends on them
		var picks := DeskLook.picks_of(letter, ds.environment, _desk_of(letter), DeskLook.told_by(format))
		if picks != ds.picks or _desk_of(letter) != page_st.seed:
			_set_desk(picks, _desk_of(letter))
		return
	ds.doc_key = key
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
	var ps := page_st
	ps.records = LetterScript.records_of(ink)
	ps.strokes = {}
	var lengths := {}
	for id: Variant in ps.records:
		var got := Ink.strokes_of(ps.records[id], _hand, fonts)
		var sched := Ink.schedule(got["strokes"], _hand)
		ps.strokes[id] = sched
		lengths[id] = float(sched["length"])
	var parsed := LetterScript.parse(source, _hand, svgs, lengths, ps.records, Handwriting.of(String(letter.get("hand", ""))))
	ps.actions = parsed["actions"]
	_spans = parsed["spans"]
	ps.first_pen = int(parsed.get("first_pen", 0))
	for a: Variant in ps.actions:
		if String((a as Dictionary)["kind"]) == "pad-text":
			ps.strokes[String(a["id"])] = a["strokes"]
	# the pen's gestures, its pens laid by the desk as it is dressed; the passages read over a picture
	var lens: Array = []
	var images: Array = []
	_stills_from = PackedInt32Array()
	_stills_to = PackedInt32Array()
	_first_rest = float((ps.actions[0] as Dictionary).get("gate_rest", 0.0)) if not ps.actions.is_empty() else 0.0
	for sp: Dictionary in _spans:
		if String(sp["kind"]) == "still":
			_stills_from.append(int(sp["from"]))
			_stills_to.append(int(sp["to"]))
		if String(sp["kind"]) == "camera":
			lens.append(sp)
		elif String(sp["kind"]) == "image":
			if bool(sp.get("after_hesitation", false)):
				# up as the pen is taken up again: from its first word back, never from the word before
				sp["fwd"] = INF
				sp["back"] = PenPlan.RESUME_LEAD
			images.append(sp)
	gs.call(&"take", lens, LetterScript.pens_of(source))
	_set_desk(DeskLook.picks_of(letter, desk_st.environment, _desk_of(letter), DeskLook.told_by(format)), _desk_of(letter))
	pics.call(&"take", images, _hand)
	for p: Variant in parsed["ignored"]:
		push_warning("ghost: letter - %s is in a paragraph the pen writes or draws through, and is not made" % p)
	var spoken: PackedStringArray = parsed["spoken"]
	spine_st.spoken_n = spoken.size()
	_pauses = {}
	for h: Variant in parsed.get("pauses", []):
		_pauses[int(h)] = true
	_rests = rests_of(parsed)
	_shown = {}
	for act: Dictionary in ps.actions:
		if String(act["kind"]) == "pad-text":
			for k in range(int(act.get("after", 0)), mini(int(act.get("after", 0)) + int(act.get("span", 0)), spoken.size())):
				_shown[k] = true
	pics.call(&"load_pictures",
		_picture_files(images, letter.get("pictures", {}) if letter.get("pictures") is Dictionary else {}))
	dk.call(&"_begin", spoken, start, near, func() -> PackedFloat32Array: return DeskScript.word_starts(parsed))


## Every picture the letter shows ([param images], its passages), by its key: [param paths] (key -> file) first, the painter's
## library for one not handed, none for one not painted.
static func _picture_files(images: Array, paths: Dictionary) -> Dictionary:
	var out := {}
	for s: Variant in images:
		var key := String((s as Dictionary)["key"])
		if out.has(key):
			continue
		var path := String(paths.get(key, ""))
		if path.is_empty() or not FileAccess.file_exists(path):
			path = Illustrations.path_for(key)
		if not path.is_empty() and FileAccess.file_exists(path):
			out[key] = ProjectSettings.globalize_path(path)
	return out


## What the pen asks of the letter ([PenPart]): whether a still begins between spoken words [param from] and [param to] (the
## pen out of the way for it), whether word [param k] is read under a picture (nobody reads along), and whether a hesitation
## follows it (the writer stops there too).
func still_between(from: int, to: int) -> bool:
	for sp: Dictionary in _spans:
		if String(sp["kind"]) == "still" and int(sp["from"]) >= from and int(sp["from"]) <= to:
			return true
	return false


func pictured_at(k: int) -> bool:
	return FramePictures.over(k, _spans)


func hesitates_after(k: int) -> bool:
	return _pauses.has(k)


# --- the clock ----------------------------------------------------------------------------------

## The pictures up now, over the desk.
func after_advance(_delta: float) -> void:
	pics.call(&"show", page_st.now)


## Whether a still is up at the page's moment ([method _still_window]).
func _still_up() -> bool:
	for k in _stills_from.size():
		var w := _still_window(k)
		if w.x < INF and page_st.now >= w.x and page_st.now <= w.y:
			return true
	return false


## When still [param k] is up: from the end of the word before its mark to the first word of the line written next (it holds
## over no words of its own). Words not heard yet are guessed ([method SpineState.guess]); INF before any is.
func _still_window(k: int) -> Vector2:
	var from := _stills_from[k]
	var to := _stills_to[k]
	var ws := spine_st
	var now := page_st.now
	return Vector2(ws.guess(from - 1, true, now) if from > 0 else 0.0, ws.guess(to, false, now) if to < ws.spoken_n else INF)


## What this format shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture a passage is
## read over, each over the whole screen - never a sketch, which the pen draws ([Sketches]).
static func pictures_in(body: String) -> Array:
	return Manuscript.images(LetterScript.pictures_only(body))


## The intro ends before the page's blank moment ([constant PenPlan.BLANK_PAGE]): the title and the lens's blur go
## that long before the pen first touches the page (planned, else its first word less the voice's head start for it), so
## the empty pad is seen.
func desk_opening() -> float:
	# (from its first word itself: its blank page is its settle, never the desk's as well)
	var t := spine_st.word_t0(0)
	if t == INF:
		return INF
	var touch := pen_st.start[0] if not pen_st.start.is_empty() else INF
	return (touch if touch < INF else t - _first_rest) - PenPlan.BLANK_PAGE


## The words read on the page, which the subtitles leave uncaptioned ([method SpinePart.captioned]): every word a line of the
## letter writes. A thought, a thought said as a sketch is drawn, a word the voice says that no line has is captioned, and so is
## everything while a picture covers the screen.
func shown_words() -> Dictionary:
	return _shown


## The close waits for the pen: down to black over the outro once the last word is said and the last thing written is done.
func desk_end_fade() -> float:
	var ws := spine_st
	var now := page_st.now
	var last := ws.follower.known_last()
	if ws.spoken_n == 0 or last < ws.spoken_n - 1:
		return 1.0
	var end := ws.follower.st1[last]
	if now < end:
		return 1.0          # nothing fades before the last word is said: the plan is not walked every frame
	for e: float in pen_st.end:
		if e == INF:
			return 1.0
		end = maxf(end, e)
	var o := maxf(format.feed.tail(), 0.0)
	var beat := minf(0.8, o * 0.15)
	var x := clampf((now - (end + beat)) / maxf(o - beat, 0.05), 0.0, 1.0)
	return 1.0 - x * x * (3.0 - 2.0 * x)


## The letter is over once its last word is said and the pen has done its last.
func desk_ended() -> bool:
	var now := page_st.now
	if not spine_st.said_all(now):
		return false
	for e: float in pen_st.end:
		if e > now:
			return false
	return true


## The desk's seed a document's `letter` names: its `desk`, or the hand's where it names none.
func _desk_of(letter: Dictionary) -> int:
	return int(letter.get("desk", letter.get("seed", _hand)))


## The desk's look from its seed ([param desk]) and what was chosen for it ([param picks]), a pen by it for each ink, dressed
## again when they changed - and its pens laid by it.
func _set_desk(picks: Dictionary, desk: int) -> void:
	dk.call(&"set_look", picks, desk, gs.call(&"pens"))
	gs.call(&"lay_pens")


# --- the camera ---------------------------------------------------------------------------------

## How close the camera is meant to be at the page's moment, 0 wide to 1 close: the page's arc - in over [constant ARC_IN] once
## it has come up ([param caught] on a drawing, from the turn's middle to [constant CATCH_IN] after it), out over
## [constant ARC_OUT] before its turn - wide before the letter opens and once it is over. A turn not planned yet (a live
## reading's words arrive a sentence at a time) is guessed from its first word's ([method PenPart._guess]), so the
## camera lets go in time.
func _arc(caught := false) -> float:
	if desk_ended():
		return 0.0
	var ps := page_st
	var now := ps.now
	var page := ps.pages(pen_st).x
	var opening := desk_opening()
	var opened := opening if opening < INF else maxf(format.feed.intro_hold, 0.0)
	var turns := INF
	for i: int in ps.turn_actions():
		var ta := pen_st.turn_at[i]
		if ta == INF:
			ta = _turn_guess(ps.action_after[i]) - PenPlan.TURN
		if ps.action_page[i] == page:
			opened = ta + PenPlan.TURN
		elif ps.action_page[i] > page:
			turns = _letting_go(ps.action_page[i], ta)
			break
	var from := opened - PenPlan.TURN * 0.5 if caught else opened + ARRIVE
	var rise := CATCH_IN + PenPlan.TURN * 0.5 if caught else ARC_IN
	return PageShot.arc(now, from, turns - OUT_BEFORE if turns < INF else INF, rise, ARC_OUT)


## The turn the camera lets go for only ever comes sooner: a turn not planned yet is a guess at a word not heard yet
## ([method _turn_guess]), and a live reading's words arrive a sentence at a time, each moving it later, so the camera
## letting go would come in again. Once it has begun to let go for the turn to [param page], it lets go for the soonest
## [param ta] it has been told; a jump in time forgets it. An export knows every word's time, and is only ever told one.
func _letting_go(page: int, ta: float) -> float:
	var now := page_st.now
	if absf(now - _let_go_at) > 1.0:
		_let_go = {}
	_let_go_at = now
	var held := float(_let_go.get(page, INF))
	var t := minf(held, ta)
	if held < INF or now >= ta - OUT_BEFORE - ARC_OUT:
		_let_go[page] = t
	return t


## When the line a turn is for begins, its first word [param si] not heard yet: from the last word heard, at the pace the
## voice has kept over its last [constant PenPlan.PACE_WORDS] words (less the rests the script wrote among them), and with the
## rests the script writes before the words to come ([method rests_of]) - never quicker than the desk's steady guess
## ([constant Manuscript.VOICE_WORD] a word), which counts no rest.
func _turn_guess(si: int) -> float:
	var ws := spine_st
	var known := ws.follower.known_last()
	if known < 1 or si <= known or si >= _rests.size():
		return ws.guess(si, false, page_st.now)
	var back := maxi(known - PenPlan.PACE_WORDS, 0)
	var t0 := ws.word_t0(back)
	var t1 := ws.word_t1(known)
	if t0 == INF or t1 == INF:
		return ws.guess(si, false, page_st.now)
	var rested := 0.0
	for j in range(back + 1, known + 1):
		rested += _rests[j]
	var pace := maxf((t1 - t0 - rested) / float(known - back + 1), Manuscript.VOICE_WORD)
	var t := t1 + float(si - known - 1) * pace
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
func desk_framing() -> PageShot.Framing:
	var f: PageShot.Framing = dk.call(&"_framing_own")
	var caught := _caught()
	f.k = _arc(caught != null)
	f.line = Vector2(Pad.page("legal").left + LetterScript.line_w() * 0.5, f.line.y)
	if caught != null:
		# (the desk aims 60 px under the line it is handed) - letting go, toward the writing no quicker than LET_GO
		var natural := f.line.y + 60.0
		var held := caught.aim
		if not is_nan(caught.from):
			held = minf(natural, held + let_go_travel(page_st.now - caught.from))
		if held < natural - 0.01 or is_nan(caught.from):
			f.line = Vector2(f.line.x, held - 60.0)
			f.top = CATCH_TOP
	var still := _still_up()
	if not still and _still_soon():
		var box := _last_drawn()
		if box.size.x > 0.0:
			f.line = box.get_center() - Vector2(0.0, 60.0)
			f.k = 1.0
			return f
	if still:
		var box := _last_drawn()
		if box.size.x > 0.0:
			f.line = box.get_center() - Vector2(0.0, 60.0)
			f.k = 1.0
		if _still_from < 0.0:
			_still_from = page_st.now
		return f
	_still_from = -1.0
	var ps := page_st
	var now := ps.now
	# a point at the lens, under way or soon: stood back, so the pen held up reads as a pen
	if gs.call(&"lens_near", now, AWAY_LEAD):
		f.k = minf(f.k, CAMERA_K)
	# a point or a tap, under way or soon: framed on what it is about, as close as it was
	for i: int in ps.page_actions(ps.pages(pen_st).x):
		var start := pen_st.start[i]
		if start == INF or start > now + AWAY_LEAD:
			break
		if pen_st.end[i] < now:
			continue
		if ps.action_kind[i] == "point":
			var b := ps.target_box(ps.actions[i])
			if b.size.x >= 0.0:
				f.line = b.get_center() - Vector2(0.0, 60.0)
				# ...and one under way keeps it there till it is done, lingering (LetterScript.POINT_LINGER), never
				# taken off to the next thing before it is
				if start <= now:
					break
		elif ps.action_kind[i] == "tap":
			f.line = ps.action_spot[i] - Vector2(0.0, 60.0)
	return f


## The drawing the camera is caught on ([constant CATCH_LOW]): the page's y it holds at the frame's middle, the drawing's, and
## from [constant LET_GO_LEAD] before the first line under it past CATCH_LOW begins, when it lets go ([method let_go_travel];
## NAN before then).
class Caught:
	extends RefCounted
	var aim := 0.0
	var from := NAN


## The drawing the camera is caught on ([Caught]), null for none: the last drawing on the page up now begun, or to be within
## [constant AWAY_LEAD].
func _caught() -> Caught:
	var ps := page_st
	var now := ps.now
	var on_page := ps.page_actions(ps.pages(pen_st).x)
	var drawn := -1
	for i: int in on_page:
		var start := pen_st.start[i]
		if ps.action_kind[i] == "draw" and ps.action_on_line[i] and start <= now + AWAY_LEAD:
			drawn = i
		elif start > now:
			break
	if drawn < 0:
		return null
	var at := ps.action_at[drawn]
	var out := Caught.new()
	out.aim = (at.y - ps.action_h[drawn] + at.y + ps.action_d[drawn]) * 0.5
	for i: int in on_page:
		if i > drawn and ps.action_kind[i] == "pad-text" and ps.action_on_line[i] and ps.action_at[i].y - out.aim > CATCH_LOW:
			var from := pen_st.start[i] - LET_GO_LEAD
			if now >= from:
				out.from = from
			return out
	return out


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
	for k in _stills_from.size():
		var w := _still_window(k)
		if w.x < INF and page_st.now < w.x and page_st.now > w.x - AWAY_LEAD:
			return true
	return false


## What the camera's follow makes of this moment: its own slow pace, quicker caught on a drawing ([constant CATCH_SPRING]),
## quick through a still and the run-up to it ([constant STILL_SPRING]).
func desk_camera_pace() -> float:
	if _still_soon() or _still_up():
		return STILL_SPRING
	var caught := _caught()
	return CATCH_SPRING if caught != null and is_nan(caught.from) else 1.0


## The time the camera's wander is read at: frozen through a still, where it began.
func desk_wander_time() -> float:
	return _still_from if _still_from >= 0.0 else page_st.now


## The box of the last drawing begun on the page up now (px), a box of negative size for none.
func _last_drawn() -> Rect2:
	var ps := page_st
	var out := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	for i: int in ps.page_actions(ps.pages(pen_st).x):
		if pen_st.start[i] > ps.now:
			break
		if ps.action_kind[i] == "draw" and ps.action_on_line[i]:
			var at := ps.action_at[i]
			out = Rect2(at.x, at.y - ps.action_h[i], ps.action_w[i], ps.action_h[i] + ps.action_d[i])
	return out
