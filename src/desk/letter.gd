extends FormatPart
class_name LetterPart

## LetterPart - somebody writing a letter at a desk, reading it aloud as the pen puts it down (next/letter.md). The
## desk's format ([DeskPart]) with the letter's own hand and moments ([LetterScript]).
##
## Draws from the reading's document (`_subs.document`): `source`, and `letter`, what the Letter's rows on the Format card
## hand the reading ([method LetterRows.document]): the hand's `seed`, each sketch's SVG (`svgs`), the ink step's layout
## (`ink`) and each picture's file (`pictures`). A letter whose sketches and pictures are not made yet plays all the same.
##
## The pen writes two words ahead ([LetterScript]): each word is written while the voice says the one [constant
## LetterScript.AHEAD_WORDS] before it ([method _due], [method _paced_end], [method _share]), on the voice's own times, never
## quicker than [constant LetterScript.QUICKEST] the hand's pace; where the pen cannot be that far ahead the voice waits
## (the rests the script wrote). Under a picture the dictation is the desk's own, unseen. A line's way back to the margin is
## a quick return ([constant LINE_RETURN]).
##
## The pen lies beside the pad's right edge ([method DeskLook.pen_rest]) through the intro, is picked up over the blank
## page ([method _pick_up_pose]) and carried to the first stroke, and set down again a beat after its last action ([method
## _set_down_pose]). While the writer thinks (italics) the pen is lifted. `<!-- tap -->` turns it over and taps its top on
## the pad or desk ([method _tap_pose]); `<!-- point: camera -->` lifts it and turns its nib to the lens ([method
## _camera_pose]), lingering in a thought ([constant LetterScript.POINT_LINGER]).
##
## The camera's arc over a page is the book's and the tablet's ([method _arc]): the whole pad as a page opens, closer as the
## writing gets under way, let go before the turn, between [constant LETTER_WIDE] and [constant LETTER_LOCAL], slowly (its
## format's own follow, [CameraFollow]). Only a point at the camera ([constant CAMERA_K]) and a still change how close it is; a
## thought, a point and a tap move where it looks only.
##
## A picture (`<!-- image (full): -->` ... `<!-- /image -->`) fades up over the desk as its passage begins, moves slowly
## ([constant FramePictures.MOVES]: a pan its length guessed from the script, never from the voice's times) and fades back as it
## ends; the pen writes on under it. A picture whose passage begins where the last one's ends (`blend`) comes up over it, the one
## under held whole, so the page is never seen between them ([method pictures_at]). A hesitation before a picture's mark brings it
## up as the pen is taken up again, [constant RESUME_LEAD] before the voice goes on.
##
## A still (`<!-- still -->`): from the mark to the next written line the camera frames the last drawing on the page, its
## wander stopped, the pen off the pad. The subtitles caption only what cannot be read on the page ([method _captioned]).
## The letter ends when the pen does: an unspoken line after the last word is written before the camera stands back.

## The desk it is a part beside ([DeskPart], found by its question, never its class): what it has laid out and built. This letter
## as its definition makes it, for a test or a tool that drives one by hand ([param desk]: a desk of its own in place of the
## definition's, [method Format.use_part]): the format it stands in is its `format`, the desk beside it its `dk`.
static func made(desk: FormatPart = null) -> LetterPart:
	var f := Format.make("letter")
	if desk != null:
		f.use_part("desk", desk)
	return f.part_by("letter") as LetterPart


var dk: Object:
	get:
		if _dk == null and format != null:
			_dk = format.answerer("the_desk")
		return _dk
var _dk: Object = null
## The pen part beside it ([PenPart], found by its key, never its class): when the pen does each thing - the plan its answers
## read.
var pen_part: Object:
	get:
		if (_pen_part == null or not is_instance_valid(_pen_part)) and format != null:
			_pen_part = format.part_by("pen")
		return _pen_part
var _pen_part: Object = null

## The camera ([method _arc]): close on the writing, nearer than the desk's, which frames a formula (at this the camera sees about
## three fifths of the page's height and all its width); wide, the whole pad with a little desk round it, for the opening, each
## turn and the close. Its springs are the tablet's (the Letter's `follow` row). A page closes in over ARC_IN from ARRIVE after it
## has come up (the first from the intro's end, over the blank page, [constant LetterScript.BLANK_PAGE]) and lets go over ARC_OUT,
## done OUT_BEFORE its turn: the springs run about twice their time behind, so the turn is seen from nearly the whole pad.
const LETTER_LOCAL := {"dist": 0.47, "pitch": 80.0}
const LETTER_WIDE := {"dist": 0.85, "pitch": 77.0}
const ARRIVE := 1.0
const ARC_IN := 9.0
const ARC_OUT := 9.0
const OUT_BEFORE := 7.0
## A line's return to the margin: as fast as a hand's (px of the page a second), and never quicker than
## [constant LetterScript.RETURN], which the voice's rests are sized by.
const LINE_RETURN := 2600.0
## A picture: its fade (seconds) - up, out from just after its passage's last word, the voice resting until it is gone,
## and over the picture before it ([constant LetterScript.IMAGE_FADE]).
const IMAGE_FADE := LetterScript.IMAGE_FADE
## The tap: where the top comes down - by the line last written, where the camera is (px of the page: on the paper a rule
## and a half under it, toward the right; or on the desk beside the pad, level with it), how long it takes to turn the pen
## over and back, how many taps, how high it lifts between them (m), and the pen's lean as it is held upside down (from
## the surface to the nib: up, right, toward the writer).
const TAP_SPOTS := {"pad": Vector2(DeskScript.PW * 0.8, DeskScript.RULE * 1.5),
	"desk": Vector2(DeskScript.PW + 110.0, DeskScript.RULE * 0.5)}
const TAP_FLIP := 0.55
const TAP_N := 3
const TAP_RISE := 0.016
const TAP_LEAN := Vector3(0.32, 0.86, 0.4)
## Pointing at the camera: the nib held this high (m) over where the camera looks, the pen turned this far off the lens's
## own line, how long it takes to get there and back, and how long it is held after the sentence. A camera looking all but
## straight down has the pen's body running down from the nib, so the pen is held 20 cm up and 22 degrees off the lens's
## line: aimed at the lens, its top 6 cm over the pad. The camera stands back a little for it ([constant CAMERA_K]: of the
## way from [constant LETTER_WIDE] to [constant LETTER_LOCAL]).
const CAMERA_RISE := 0.2
const CAMERA_OFF := 0.3
const CAMERA_EASE := 0.7
const CAMERA_HOLD := 1.0
const CAMERA_K := 0.7
## The camera looks at what the pen does away from the line (a point, a tap) from this long before it (its springs are
## slow, and close it sees three fifths of the page), as close as it was.
const AWAY_LEAD := 3.5
## The writer hesitates too: through a hesitation the pen stops after the word before it and takes up again this long
## (seconds) before the voice goes on ([method _resume_floor]).
const RESUME_LEAD := 0.9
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

var _spans: Array = []
var _pictures := {}            # an image's key -> its texture
var _written_words := PackedByteArray()  # a spoken word -> 1 when a line of the letter writes it
var _pauses := {}              # a spoken word a hesitation follows -> true ([member LetterScript] `pauses`)
var _plate: FramePictures.Plate
var _still_from := -1.0        # when the still up now began (its wander's time), -1 for none
var _inks := PackedStringArray([""])   # each pen's ink ([method LetterScript.pens_of]); pen 0 the desk's own, [member dk._pen]
var _more_pens: Array = []     # the pens past the desk's own, lying by it ([constant DeskLook.PEN_APART])
var _swaps: Array = []         # the swap actions, in order ([constant LetterScript.SWAP])
var _rests := PackedFloat32Array()  # a spoken word -> the rest the script writes before it ([method rests_of])
var _let_go := {}              # a page -> the turn to it the camera lets go for, once it has begun to ([method _letting_go])
var _let_go_at := -INF         # ...as of this moment
var _picks := {}               # what was chosen for the desk ([method DeskLook.picks_of]) as it was last dressed
## The hand's seed, the document's `seed`: how each word wavers and so where every line breaks, and the rests the voice
## takes with them ([LetterWalk]). The desk's own is [member _seed], its `desk`, so a desk drawn again changes nothing the
## voice says.
var _hand := 1


func mount(st: SubViewport) -> void:
	_plate = FramePictures.Plate.new()
	_plate.material = ShaderMaterial.new()
	(_plate.material as ShaderMaterial).shader = FramePictures.plate_shader()
	add_child(_plate)


# --- the document ------------------------------------------------------------------------------

func desk_ensure_doc() -> void:
	if dk._subs == null or not is_instance_valid(dk._subs):
		return
	if not dk._doc_key.is_empty() and not dk.doc_changed(dk._subs):
		return
	var d: Dictionary = dk._subs.document
	dk.set_environment(Surroundings.sanitize(d.get("environment")))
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
		var picks := DeskLook.picks_of(letter, dk.environment)
		if picks != _picks or _desk_of(letter) != dk._seed:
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
	var pens := LetterScript.pens_of(source)
	if pens != _inks:
		dk._dressed = -1
	_inks = pens
	_set_desk(DeskLook.picks_of(letter, dk.environment), _desk_of(letter))
	_let_go = {}
	var svgs: Dictionary = letter.get("svgs", {}) if letter.get("svgs") is Dictionary else {}
	var ink: Dictionary = letter.get("ink", {}) if letter.get("ink") is Dictionary else {}
	var fonts: Dictionary = ink.get("fonts", {}) if ink.get("fonts") is Dictionary else {}
	dk._records = LetterScript.records_of(ink)
	dk._strokes = {}
	var lengths := {}
	for id in dk._records:
		var got := Ink.strokes_of(dk._records[id], _hand, fonts)
		var sched := Ink.schedule(got["strokes"], _hand)
		dk._strokes[id] = sched
		lengths[id] = float(sched["length"])
	var parsed := LetterScript.parse(source, _hand, svgs, lengths, dk._records,
		Handwriting.of(String(letter.get("hand", ""))))
	dk._actions = parsed["actions"]
	_spans = parsed["spans"]
	dk._first_pen = int(parsed.get("first_pen", 0))
	_swaps = []
	for i in dk._actions.size():
		if String((dk._actions[i] as Dictionary)["kind"]) == "swap":
			_swaps.append(i)
	var moves := FramePictures.moves_of(_spans, _hand)
	for i in moves.size():
		if not (moves[i] as Dictionary).is_empty():
			(_spans[i] as Dictionary)["move"] = moves[i]
	var last_y := DeskScript.FIRST_RULE
	var last_page := 0
	for a in dk._actions:
		var act: Dictionary = a
		match String(act["kind"]):
			"pad-text", "draw":
				if act.has("at"):
					last_y = (act["at"] as Vector2).y + float(act.get("d", 0.0))
					last_page = int(act["page"])
				if String(act["kind"]) == "pad-text":
					dk._strokes[String(act["id"])] = act["strokes"]
			"tap":
				var spot: Vector2 = TAP_SPOTS.get(String(act.get("target", "pad")), TAP_SPOTS["pad"])
				act["spot"] = Vector2(spot.x, clampf(last_y + spot.y, DeskScript.FIRST_RULE, DeskScript.PH - 60.0))
				act["page"] = last_page
	for p in parsed["ignored"]:
		push_warning("ghost: letter - %s is in a paragraph the pen writes or draws through, and is not made" % p)
	var spoken: PackedStringArray = parsed["spoken"]
	dk.spine().spoken_n = spoken.size()
	_written_words = PackedByteArray()
	_written_words.resize(dk.spine().spoken_n)
	_pauses = {}
	for h in parsed.get("pauses", []):
		_pauses[int(h)] = true
	_rests = rests_of(parsed)
	for a in dk._actions:
		var act: Dictionary = a
		if String(act["kind"]) == "pad-text":
			for k in range(int(act.get("after", 0)),
				mini(int(act.get("after", 0)) + int(act.get("span", 0)), dk.spine().spoken_n)):
				_written_words[k] = 1
	_load_pictures(letter.get("pictures", {}) if letter.get("pictures") is Dictionary else {})
	dk._begin(spoken, start, near, func() -> PackedFloat32Array: return DeskScript.word_starts(parsed))


## Every picture the letter shows, read now (at the session's start, so a render's frames find them made): [param paths]
## (key -> file) first, the painter's library for one not handed.
func _load_pictures(paths: Dictionary) -> void:
	_pictures = {}
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) != "image" or _pictures.has(String(sp["key"])):
			continue
		var path := String(paths.get(String(sp["key"]), ""))
		if path.is_empty() or not FileAccess.file_exists(path):
			path = Illustrations.path_for(String(sp["key"]))
		if path.is_empty() or not FileAccess.file_exists(path):
			continue
		var img := Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			_pictures[String(sp["key"])] = ImageTexture.create_from_image(img)


# --- the clock ----------------------------------------------------------------------------------

func after_advance(_delta: float) -> void:
	_show_picture()


## The span of [param kind] up at [member _now], {} for none: `{span, t0, t1}`, its window ([method _window]).
func _span_now(kind: String) -> Dictionary:
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) != kind:
			continue
		var w := _window(sp)
		if w.x < INF and dk._now >= w.x and dk._now <= w.y:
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


## The pictures up now, on the plate over the desk ([method pictures_at]).
func _show_picture() -> void:
	var layers: Array = []
	for p in pictures_at():
		var tex: Texture2D = _pictures.get(String(p["key"]))
		if tex != null and float(p["alpha"]) > 0.0:
			layers.append({"tex": tex, "alpha": float(p["alpha"]), "grow": float(p["grow"]), "drift": p["drift"]})
	if layers != _plate.layers:
		_plate.layers = layers
		_plate.queue_redraw()


## What the screen shows of the pictures at [member _now], bottom first: each `{key, alpha, grow, drift}` - faded in as it comes
## up ([method _comes_up]), over the desk or over the picture before it (which is held whole under it until it is in), and out
## after the passage's last word, unless the next comes up over it there; grown and drifted along its move ([constant
## FramePictures.MOVES]) by how far through the passage the script says it is. Only a picture there is a file for is shown. Pure:
## a function of the voice's times.
func pictures_at() -> Array:
	var shown: Array = []
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "image" and _pictures.has(String(sp["key"])) and int(sp["to"]) > int(sp["from"]):
			shown.append(sp)
	var out: Array = []
	for i in shown.size():
		var sp: Dictionary = shown[i]
		var from := int(sp["from"])
		var to := int(sp["to"])
		var nxt: Dictionary = shown[i + 1] if i + 1 < shown.size() else {}
		var under := not nxt.is_empty() and bool(nxt.get("blend", false)) and int(nxt["from"]) == to
		var t0 := _comes_up(sp)
		# under the next, its fade begins as the next comes up over it: the same moment, so a dissolve has no gap
		var t1 = _comes_up(nxt) if under else pen_part._guess(to - 1, true) + LetterScript.IMAGE_AFTER
		if t0 == INF or dk._now < t0 or dk._now > t1 + IMAGE_FADE:
			continue
		var a := clampf((dk._now - t0) / IMAGE_FADE, 0.0, 1.0)
		if not under:
			a = minf(a, 1.0 - clampf((dk._now - t1) / IMAGE_FADE, 0.0, 1.0))
		var u := clampf((dk._now - t0) / maxf(float(to - from) * PenPlan.SAID_WORD + IMAGE_FADE * 2.0, 1.0), 0.0, 1.0)
		var mv: Dictionary = sp.get("move", {"grow": Vector2(1.04, 1.16), "way": Vector2.RIGHT, "drift": 0.5})
		var grow: Vector2 = mv["grow"]
		out.append({"key": String(sp["key"]), "alpha": a * a * (3.0 - 2.0 * a), "grow": lerpf(grow.x, grow.y, u),
			"drift": (mv["way"] as Vector2) * lerpf(-float(mv["drift"]), float(mv["drift"]), u)})
	return out


## When picture [param sp] begins to come up: just after the word before its passage; for one a hesitation stands before,
## as the pen is taken up again ([constant RESUME_LEAD] before its passage's first word; INF until that word is heard);
## for one that opens the letter, so it is whole at its first word.
func _comes_up(sp: Dictionary) -> float:
	var from := int(sp["from"])
	if from <= 0:
		return pen_part._guess(from, false) - IMAGE_FADE
	var t = pen_part._guess(from - 1, true) + LetterScript.IMAGE_AFTER
	if bool(sp.get("after_hesitation", false)):
		t = maxf(t, pen_part._word_t0(from) - RESUME_LEAD)
	return t


## The picture on top at [member _now] ([method pictures_at]): `{key, alpha, grow, drift}`, key "" for none.
func picture_at() -> Dictionary:
	var up := pictures_at()
	return up.back() if not up.is_empty() else {"key": "", "alpha": 0.0, "grow": 1.0, "drift": Vector2.ZERO}


## What this format shows as pictures ([method Format.pictures_of], the note's Pictures card): every picture a passage is
## read over, each over the whole screen - never a sketch, which the pen draws ([LetterSketches]).
static func pictures_in(body: String) -> Array:
	return Manuscript.images(LetterScript.pictures_only(body))


## The writer hesitates too: the soonest the pen may write spoken word [param k] - [constant RESUME_LEAD] before the voice
## goes on from a hesitation that comes between the word the voice is on as the pen writes it ([constant
## LetterScript.AHEAD_WORDS] back) and the word itself; -INF for none.
func _resume_floor(k: int) -> float:
	var soonest := -INF
	for h in range(maxi(k - LetterScript.AHEAD_WORDS, 0), k):
		if _pauses.has(h):
			var on = pen_part._word_t0(h + 1)
			if on == INF:
				on = pen_part._guess(h + 1, false)
			soonest = maxf(soonest, on - RESUME_LEAD)
	return soonest


## The times the pen writes line [param a]'s spoken words by, begun at [param start]: `[t0s, t1s]` - each word the voice's
## word [constant LetterScript.AHEAD_WORDS] before it, never before the line may begin (the first words of a paragraph the
## voice waits for, written as it gets there), nor past a hesitation before the pen is taken up again ([method
## _resume_floor]). A word said before the line begins is written at the pen's quickest: no sooner than [constant
## LetterScript.QUICKEST] the ink's time from the line's start (given the start for all of them, the elastic pen would
## smooth them over its window and write the first words of a line behind the voice).
func _ahead_times(a: Dictionary, start: float) -> Array:
	var t0s := PackedFloat32Array()
	var t1s := PackedFloat32Array()
	var k0 := int(a["after"])
	var last := start
	var ends: PackedFloat32Array = a.get("ends", PackedFloat32Array())
	for j in int(a["span"]):
		var k := k0 + j - LetterScript.AHEAD_WORDS
		var w0 = pen_part._word_t0(k) if k >= 0 and (String(a.get("gate", "")) == "" or k >= k0) else -INF
		var w1 = pen_part._word_t1(k) if w0 > -INF else -INF
		if w0 == INF or w1 == INF:
			w0 = last + 0.05
			w1 = w0 + PenPlan.EST_WORD * 0.9
		var resume := _resume_floor(k0 + j)
		if resume > w0:
			w1 = maxf(w1, resume + (w1 - w0))
			w0 = resume
		if w0 < start:
			w0 = maxf(w0, start + (ends[j - 1] if j > 0 and j - 1 < ends.size() else 0.0) / LetterScript.QUICKEST)
			w1 = maxf(w1, start + (ends[j] if j < ends.size() else 0.0) / LetterScript.QUICKEST)
		t0s.append(maxf(w0, start))
		t1s.append(maxf(w1, start + 0.01))
		last = t1s[t1s.size() - 1]
	return [t0s, t1s]


## Is line [param a] read under a picture ([method LetterScript._pictured]) - where nobody reads along, and
## the desk's dictation keeps the pen with the voice?
func _pictured(a: Dictionary) -> bool:
	return LetterScript._pictured(int(a.get("after", 0)), _spans)


## When line [param i] may end at the latest and the next still begin on time: as the nib must leave for it, where the
## next line of the paragraph begins as the voice begins the word [constant LetterScript.AHEAD_WORDS] before its first;
## -INF where it begins otherwise (a turn, a paragraph the voice waits for, under a picture), across a hesitation (the
## writer stops there too, [method _resume_floor]), or before that word is heard. A line ends as the voice ends the word
## two before its last; where that word ends a sentence, the line is written on into the pause after it so the pen does
## not stand at the line's end through it (inside a line the elastic pen slows through the same pause, [method
## PenPlan.elastic]).
func _runs_on_to(i: int) -> float:
	if i + 1 >= dk._actions.size():
		return -INF
	var a: Dictionary = dk._actions[i]
	var b: Dictionary = dk._actions[i + 1]
	if String(b["kind"]) != "pad-text" or int(b.get("span", 0)) <= 0 or bool(b.get("turn", false)) \
			or bool(b.get("para", false)) or not String(b.get("gate", "")).is_empty() or _pictured(b):
		return -INF
	var k1 := int(b["after"])
	if k1 != int(a["after"]) + int(a["span"]) or k1 < LetterScript.AHEAD_WORDS:
		return -INF
	for h in range(maxi(k1 - LetterScript.AHEAD_WORDS - 1, 0), k1):
		if _pauses.has(h):
			return -INF
	var due = pen_part._word_t0(k1 - LetterScript.AHEAD_WORDS)
	return due - pen_part._way(i, i + 1) if due < INF else -INF


## The intro ends before the page's blank moment ([constant LetterScript.BLANK_PAGE]): the title and the lens's blur go
## that long before the pen first touches the page (planned, else its first word less the voice's head start for it), so
## the empty pad is seen.
func desk_opening() -> float:
	# (from its first word itself: its blank page is its settle, never the desk's as well)
	var t = pen_part._word_t0(0)
	if t == INF:
		return INF
	var touch := float(pen_part._plan[0]["start"]) if not pen_part._plan.is_empty() else INF
	var first: Dictionary = dk._actions[0] if not dk._actions.is_empty() else {}
	return (touch if touch < INF else t - float(first.get("gate_rest", 0.0))) - LetterScript.BLANK_PAGE


## The subtitles are the letter's to caption ([method _captioned]); the desk's own binding otherwise.
func bind_captions(subs) -> bool:
	# (the desk binds its own beside it; neither shows the words itself)
	var own := false
	# asked by name: a test that builds the format has no overlay's autoloads to compile it against
	if subs != null and "captions" in subs:
		subs.captions = _captioned
	return own


## Is the line from subtitle word [param w0] to [param w1] captioned at [param _t]? While a picture covers the screen,
## yes (the page is not seen); else only when some word of it is not written on the page (a thought, a thought said as a
## sketch is drawn, a word the voice says that no line has).
func _captioned(w0: int, w1: int, _t: float) -> bool:
	if FramePictures.cover_of(pictures_at()) >= 0.5:
		return true
	var map: Array = dk.spine().follower.map
	for w in range(w0, w1 + 1):
		var si := int(map[w]) if w >= 0 and w < map.size() else -1
		if si < 0:
			continue
		if si >= _written_words.size() or _written_words[si] == 0:
			return true
	return false


## The close waits for the pen: down to black over the outro once the last word is said and the last thing written is done.
func desk_end_fade() -> float:
	var last = dk.spine().follower.known_last()
	if dk.spine().spoken_n == 0 or last < dk.spine().spoken_n - 1:
		return 1.0
	var end = dk.spine().follower.st1[last]
	if dk._now < end:
		return 1.0          # nothing fades before the last word is said: the plan is not walked every frame
	for p in pen_part._plan:
		var e := float((p as Dictionary)["end"])
		if e == INF:
			return 1.0
		end = maxf(end, e)
	var o := maxf(dk.feed.tail(), 0.0)
	var beat := minf(0.8, o * 0.15)
	var x := clampf((dk._now - (end + beat)) / maxf(o - beat, 0.05), 0.0, 1.0)
	return 1.0 - x * x * (3.0 - 2.0 * x)


## The letter is over once its last word is said and the pen has done its last.
func desk_ended() -> bool:
	if not dk._ended_own():
		return false
	for p in pen_part._plan:
		if float((p as Dictionary)["end"]) > dk._now:
			return false
	return true


# --- the pen ------------------------------------------------------------------------------------

func desk_action_point(a: Dictionary, first: bool) -> Vector2:
	if String(a["kind"]) == "tap":
		return a.get("spot", TAP_SPOTS["pad"])
	if String(a["kind"]) == "swap":
		var i := int(a.get("i", -1))
		if first and i > 0:
			return dk.page_point(dk._actions[i - 1], false)
		if not first and i >= 0 and i + 1 < dk._actions.size():
			return dk.page_point(dk._actions[i + 1], true)
	return dk._action_point_own(a, first)


func desk_pen_during(a: Dictionary, i: int, start: float) -> Dictionary:
	if String(a["kind"]) == "tap":
		return {"p": dk.page_point(a, true), "lift": Pen.REST_LIFT}
	if String(a["kind"]) == "swap":
		return {"p": dk.page_point(a, dk._now - start < LetterScript.SWAP_DOWN), "lift": Pen.REST_LIFT}
	return dk._pen_during_own(a, i, start)


## The pen, as the desk places it (lying on the desk until it is picked up and once it is set down, [method
## DeskPart._pen_xf]), and changed for another, turned over to tap, or lifted to point at the lens.
func desk_pen_xf() -> Transform3D:
	var base = dk._pen_xf_own()
	var pose := _swap_pose(base)
	if pose.is_empty():
		pose = _tap_pose(base)
	if pose.is_empty():
		pose = _camera_pose(base)
	return base if pose.is_empty() else dk._blend(base, pose["xf"], float(pose["f"]))


## A first stroke not placed yet is guessed at the end of the letter's blank page ([method _opening]).
func desk_first_guess() -> float:
	var opening = dk._opening()
	return opening + LetterScript.BLANK_PAGE if opening < INF else INF


## The pen stays in hand until a point at the camera past its last action has let go ([method _camera_until]).
func desk_released_by(end: float) -> float:
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "camera":
			end = maxf(end, _camera_until(sp) + CAMERA_EASE)
	return end





























## The desk's seed a document's `letter` names: its `desk`, or the hand's where it names none.
func _desk_of(letter: Dictionary) -> int:
	return int(letter.get("desk", letter.get("seed", _hand)))


## The desk's look from its seed ([param desk], the desk's [member _seed]) and what was chosen for it ([param picks]),
## dressed again when they changed - and its pens laid by it.
func _set_desk(picks: Dictionary, desk: int) -> void:
	if picks != _picks:
		dk._dressed = -1
	_picks = picks
	dk._seed = desk
	dk.look = DeskLook.of(dk._seed, picks, DeskLook.told_by(format))
	dk.look["pens"] = _inks.size()
	dk._dress()
	_lay_pens()


## The pens past the desk's own ([member _inks]): each built as [DeskPart] builds its pen, its body lacquered in its
## ink, and lying at its place till it is picked up.
func _lay_pens() -> void:
	for p in _more_pens:
		(p as Node3D).queue_free()
	_more_pens = []
	if dk._pen == null:
		return
	for k in range(1, _inks.size()):
		var body := StandardMaterial3D.new()
		body.metallic = 0.3
		body.roughness = 0.28
		body.albedo_color = NotebookLayout.ink_color(_inks[k]).darkened(0.1)
		var pen := Node3D.new()
		pen.add_child(dk._cyl(DeskKit.PEN_R * 0.85, 0.0005, 0.02, 0.01, dk._trim))
		pen.add_child(dk._cyl(DeskKit.PEN_R, DeskKit.PEN_R * 0.92, DeskKit.PEN_LEN, 0.02 + DeskKit.PEN_LEN * 0.5, body))
		pen.add_child(dk._cyl(DeskKit.PEN_R * 1.04, DeskKit.PEN_R * 1.04, 0.006, 0.02 + DeskKit.PEN_LEN * 0.62, dk._trim))
		dk._pen.get_parent().add_child(pen)
		_more_pens.append(pen)


## Which pen is in hand at [member _now]: the first, then each swap's once it has put the last one down.
func desk_pen_in_hand() -> int:
	var hand = dk._first_pen
	for i in _swaps:
		var start := float(pen_part._plan[i]["start"]) if i < pen_part._plan.size() else INF
		if start == INF or dk._now < start + LetterScript.SWAP_DOWN:
			break
		hand = int((dk._actions[i] as Dictionary)["pen"])
	return hand


## While a pen is changed ([constant LetterScript.SWAP]): the pen in hand put down at its place over
## [constant LetterScript.SWAP_DOWN], then the other picked up and brought to the next stroke - `{xf, f}`, {} when
## no change is under way.
func _swap_pose(base: Transform3D) -> Dictionary:
	for i in _swaps:
		var start := float(pen_part._plan[i]["start"]) if i < pen_part._plan.size() else INF
		if start == INF or dk._now < start:
			break
		var t = dk._now - start
		if t >= LetterScript.SWAP:
			continue
		var a: Dictionary = dk._actions[i]
		if t < LetterScript.SWAP_DOWN:
			return {"xf": dk._lift(base, int(a["from"]), 1.0 - t / LetterScript.SWAP_DOWN), "f": 1.0}
		return {"xf": dk._lift(base, int(a["pen"]), (t - LetterScript.SWAP_DOWN) / LetterScript.SWAP_UP), "f": 1.0}
	return {}


## Every pen placed: the one in hand as the desk places it, with the poses over it ([method _pen_xf]), and the rest
## lying where they were put down.
func desk_place_pen() -> void:
	var hand = dk._pen_in_hand()
	var held = dk._pen_xf()
	for k in _inks.size():
		var node: Node3D = dk._pen if k == 0 else _more_pens[k - 1] if k - 1 < _more_pens.size() else null
		if node != null:
			node.global_transform = held if k == hand else dk._lying(k)


## While a tap lasts: the pen upside down over its spot, its top coming down on it [constant TAP_N]
## times - `{xf, f}` (the pose, and how far into it the pen is: 0 as the tap begins and ends, 1 between).
## {} when no tap is under way.
func _tap_pose(_base: Transform3D) -> Dictionary:
	for i in dk._of_kind("tap"):
		var a: Dictionary = dk._actions[i]
		var s := float(pen_part._plan[i]["start"])
		var e := float(pen_part._plan[i]["end"])
		if s == INF or dk._now < s or dk._now > e:
			continue
		var f := minf(clampf((dk._now - s) / TAP_FLIP, 0.0, 1.0), clampf((e - dk._now) / TAP_FLIP, 0.0, 1.0))
		var v := clampf((dk._now - s - TAP_FLIP) / maxf(e - s - 2.0 * TAP_FLIP, 0.1), 0.0, 1.0) * float(TAP_N)
		var h := TAP_RISE * pow(sin(PI * fposmod(v, 1.0)), 0.6) if v > 0.0 and v < float(TAP_N) else TAP_RISE
		var spot = dk._world(dk.page_point(a, true), 0.0)
		if String(a.get("target", "pad")) == "desk":
			spot.y += LegalPad.DESK_Y
		var lean := TAP_LEAN.normalized()
		var top = spot + Vector3.UP * h
		return {"xf": Pen.frame(top + lean * DeskKit.PEN_TOP, -lean), "f": f * f * (3.0 - 2.0 * f)}
	return {}


## While a point at the camera lasts: the nib held up over the page and turned to the lens - `{xf, f}`
## as [method _tap_pose] gives it, {} when none is.
func _camera_pose(_base: Transform3D) -> Dictionary:
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) != "camera":
			continue
		var t0 = pen_part._guess(int(sp["after"]), false)
		var t1 := _camera_until(sp)
		if t0 == INF or t1 == INF or dk._now < t0 - CAMERA_EASE or dk._now > t1 + CAMERA_EASE:
			continue
		var f := minf(clampf((dk._now - (t0 - CAMERA_EASE)) / CAMERA_EASE, 0.0, 1.0),
			clampf((t1 + CAMERA_EASE - dk._now) / CAMERA_EASE, 0.0, 1.0))
		var nib = dk._c_aim + Vector3.UP * CAMERA_RISE
		var eye = dk._cam.global_position if dk._cam != null and dk._cam.is_inside_tree() else dk._c_aim + Vector3(0.0, 1.4, 0.25)
		var to_lens = (eye - nib).normalized()
		# the body behind the nib, away from the lens, turned a little off its line so it reads as a pen
		var up = (-to_lens + Vector3(CAMERA_OFF, CAMERA_OFF * 0.4, -CAMERA_OFF * 0.6)).normalized()
		return {"xf": Pen.frame(nib, up), "f": f * f * (3.0 - 2.0 * f)}
	return {}


## When a point at the camera lets go ([param sp], its span): [constant CAMERA_HOLD] after its words - or, lingered
## on ([constant LetterScript.POINT_LINGER]), as the voice's rest for it ends, the pen back by then.
func _camera_until(sp: Dictionary) -> float:
	var said = pen_part._guess(int(sp["after"]) + int(sp["span"]) - 1, true)
	return said + maxf(CAMERA_HOLD, float(sp.get("linger", 0.0)) - CAMERA_EASE)





# --- the camera ---------------------------------------------------------------------------------

func desk_local_frame() -> Dictionary:
	return LETTER_LOCAL


func desk_wide_frame() -> Dictionary:
	return LETTER_WIDE


## How close the camera is meant to be at [member _now], 0 wide to 1 close: the page's arc - in over [constant ARC_IN] once
## it has come up ([param caught] on a drawing, from the turn's middle to [constant CATCH_IN] after it), out over
## [constant ARC_OUT] before its turn - wide before the letter opens and once it is over. A turn not planned yet (a live
## reading's words arrive a sentence at a time) is guessed from its first word's ([method PenPart._guess]), so the
## camera lets go in time.
func _arc(caught := false) -> float:
	if dk._ended():
		return 0.0
	var page = dk._pages().x
	var opening = dk._opening()
	var opened = opening if opening < INF else maxf(dk.feed.intro_hold, 0.0)
	var turns := INF
	for i in dk._turn_actions():
		var a: Dictionary = dk._actions[i]
		var ta := float(pen_part._plan[i]["turn_at"])
		if ta == INF:
			ta = _turn_guess(int(a.get("after", 0))) - PenPlan.TURN
		if int(a["page"]) == page:
			opened = ta + PenPlan.TURN
		elif int(a["page"]) > page:
			turns = _letting_go(int(a["page"]), ta)
			break
	var k := smoothstep(opened + ARRIVE, opened + ARRIVE + ARC_IN, dk._now)
	if caught:
		k = smoothstep(opened - PenPlan.TURN * 0.5, opened + CATCH_IN, dk._now)
	if turns < INF:
		k = minf(k, 1.0 - smoothstep(turns - OUT_BEFORE - ARC_OUT, turns - OUT_BEFORE, dk._now))
	return k


## The turn the camera lets go for only ever comes sooner: a turn not planned yet is a guess at a word not heard yet
## ([method _turn_guess]), and a live reading's words arrive a sentence at a time, each moving it later, so the camera
## letting go would come in again. Once it has begun to let go for the turn to [param page], it lets go for the soonest
## [param ta] it has been told; a jump in time forgets it. An export knows every word's time, and is only ever told one.
func _letting_go(page: int, ta: float) -> float:
	if absf(dk._now - _let_go_at) > 1.0:
		_let_go = {}
	_let_go_at = dk._now
	var held := float(_let_go.get(page, INF))
	var t := minf(held, ta)
	if held < INF or dk._now >= ta - OUT_BEFORE - ARC_OUT:
		_let_go[page] = t
	return t


## When the line a turn is for begins, its first word [param si] not heard yet: from the last word heard, at the pace the
## voice has kept over its last [constant PACE_WORDS] words (less the rests the script wrote among them), and with the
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
		elif not m.get_string().begins_with("<!--") and not TabletScript.norm(m.get_string()).is_empty() and k < n:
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
	f["line"] = Vector2(DeskScript.TEXT_X + LetterScript.LINE_W * 0.5, (f["line"] as Vector2).y)
	if not caught.is_empty():
		# (the desk aims 60 px under the line it is handed) - letting go, toward the writing no quicker than LET_GO
		var natural := (f["line"] as Vector2).y + 60.0
		var held := float(caught["aim"])
		if caught.has("from"):
			held = minf(natural, held + let_go_travel(dk._now - float(caught["from"])))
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
			_still_from = dk._now
		return f
	_still_from = -1.0
	# a point at the camera, under way or soon: stood back, so the pen held up reads as a pen
	for s in _spans:
		var sp: Dictionary = s
		if String(sp["kind"]) == "camera":
			var t0 = pen_part._guess(int(sp["after"]), false)
			var t1 := _camera_until(sp)
			if t0 < INF and dk._now > t0 - AWAY_LEAD and dk._now < t1 + CAMERA_EASE:
				f["k"] = minf(float(f["k"]), CAMERA_K)
	# a point or a tap, under way or soon: framed on what it is about, as close as it was
	var page = dk._pages().x
	for i in dk._page_actions(page):
		var a: Dictionary = dk._actions[i]
		var start := float(pen_part._plan[i]["start"])
		if start == INF or start > dk._now + AWAY_LEAD:
			break
		if float(pen_part._plan[i]["end"]) < dk._now:
			continue
		if String(a["kind"]) == "point":
			var b = dk.target_box(a)
			if b.size.x >= 0.0:
				f["line"] = b.get_center() - Vector2(0.0, 60.0)
				# ...and one under way keeps it there till it is done, lingering (LetterScript.POINT_LINGER), never
				# taken off to the next thing before it is
				if start <= dk._now:
					break
		elif String(a["kind"]) == "tap":
			f["line"] = (a["spot"] as Vector2) - Vector2(0.0, 60.0)
	return f


## The drawing the camera is caught on ([constant CATCH_LOW]): `{aim}` - the page's y it holds at the frame's middle, the
## drawing's - or {} for none: the last drawing on the page up now begun, or to be within [constant AWAY_LEAD]; and from
## [constant LET_GO_LEAD] before the first line under it past CATCH_LOW begins, `from` - when it lets go ([method
## let_go_travel]).
func _caught() -> Dictionary:
	var page = dk._pages().x
	var drawn := -1
	for i in dk._page_actions(page):
		var a: Dictionary = dk._actions[i]
		var start := float(pen_part._plan[i]["start"])
		if String(a["kind"]) == "draw" and a.has("at") and start <= dk._now + AWAY_LEAD:
			drawn = i
		elif start > dk._now:
			break
	if drawn < 0:
		return {}
	var d: Dictionary = dk._actions[drawn]
	var at: Vector2 = d["at"]
	var mid := (at.y - float(d["h"]) + at.y + float(d["d"])) * 0.5
	for i in dk._page_actions(page):
		var a: Dictionary = dk._actions[i]
		if i > drawn and String(a["kind"]) == "pad-text" and a.has("at") and (a["at"] as Vector2).y - mid > CATCH_LOW:
			var from := float(pen_part._plan[i]["start"]) - LET_GO_LEAD
			return {"aim": mid, "from": from} if dk._now >= from else {"aim": mid}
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
			if w.x < INF and dk._now < w.x and dk._now > w.x - AWAY_LEAD:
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
	return _still_from if _still_from >= 0.0 else dk._now


## The box of the last drawing begun on the page up now (px), a box of negative size for none.
func _last_drawn() -> Rect2:
	var page = dk._pages().x
	var out := Rect2(Vector2.ZERO, Vector2(-1.0, -1.0))
	for i in dk._page_actions(page):
		var a: Dictionary = dk._actions[i]
		if float(pen_part._plan[i]["start"]) > dk._now:
			break
		if String(a["kind"]) == "draw" and a.has("at"):
			var at: Vector2 = a["at"]
			out = Rect2(at.x, at.y - float(a["h"]), float(a["w"]), float(a["h"]) + float(a["d"]))
	return out
