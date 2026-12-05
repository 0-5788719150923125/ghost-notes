extends FormatPart
class_name BookHandPart

## BookHandPart - a book written in a hand: a part any book whose pages are typeset by the `hand` layout ([HandLayout]) names
## beside its pages and page drawn. It draws the session's hand from [constant PageHands.ROWS] (or takes the one the author
## chose, [member ShowFeed.hand], typesetting the open chapter again when it changes), writes each voice in its own ink,
## underlines emphasis (a hand has no italic), and lets the writing drift off its rules letter by letter, a smooth field over the
## page from the session seed, so a render writes what the live reading wrote. The book's cover is lettered in the same hand.
##
## Where a pen writes the book (a writing page on its leaves, the format's `page`), the hand typesets by its strokes (their
## advances at the hand's size, [method Handwriting.advance]) and lays the page out for the pen (`writing_lay_out`): each line,
## heading, margin time and mark the layout hands it ([method HandLayout.written]) written in the hand ([method Handwriting.line])
## where the layout set its words, drifting and slanting as the hand does, emphasis underlined in one stroke a run, each voice in
## its ink, and each sketch swept row by row - the pen's actions ([method writes_of], made on a worker), with the words they keep
## to, handed to the page and the spine. THE VOICE RESTS FOR THE PEN: the reading's walk ([FormatWalk]) asks it for the voice's
## words with hesitations where the pen needs them ([method voiced]: the pages laid out as the session lays them, a leaf's turn
## and a sketch rested for before the words after them, a line it would trail rested for at a stop before it).
##
## It reaches the book through the format, never by class: its pages typeset (`the_pages`), the book bound (`the_bound_book`)
## and the page drawn (`the_page`), answering on what each shares in its place: how the pages are typeset, the cover's font, and
## a word's ink, place, underline and the page drawn whole.
##
## Test: tests/format/notebook_check.gd; its pixels tests/format/book_look_probe.gd (`--format notebook`).

## The pages (the part that answers `the_pages`, typesetting them again where a pen writes them) and what they share
## ([TypesetPages]); the page drawn (the part that answers `the_page`, drawing a page and a line) and what it shares
## ([PageDrawing]: the seed and the ink).
var typeset: FormatPart:
	get:
		if _typeset == null and format != null:
			_typeset = format.answerer("the_pages")
		return _typeset

var _typeset: FormatPart = null
var pages: TypesetPages
var drawn: FormatPart:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn

var _drawn: FormatPart = null
var drawing: PageDrawing


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]); and what it answers in their
## place.
func took_parts() -> void:
	pages = format.asked("the_pages")
	drawing = format.asked("the_page")
	pages.typeset_in = book_typeset_in
	(format.asked("the_bound_book") as OpenBook).cover_font = book_cover_font
	drawing.ink_for = book_ink_for
	drawing.decorate_word = book_decorate_word
	drawing.underline = book_underline
	drawing.draw_page = book_draw_page
	drawing.glyph_xform = book_glyph_xform


var _hand := "kalam"
var _drawn_hand := ""       # this session's draw, used when the setting is "random"


## The pages are typeset in this session's hand - by its strokes where a pen writes them.
func book_typeset_in(lay: BookLayout) -> void:
	if lay is HandLayout:
		set_up(lay as HandLayout, _hand, drawing.seed, format.part_by("page") != null)


## [param lay] set up to typeset in [param hand] seeded [param seed]: measured by the hand's strokes where a pen writes it
## ([param pen]).
static func set_up(lay: HandLayout, hand: String, seed: int, pen: bool) -> void:
	lay.hand = hand
	lay.hand_seed = seed
	lay.body_fs = int(PageHands.ROWS[hand]["size"])
	if pen:
		lay.advance_of = advance_in(hand)


## How wide [param hand] writes a word at a size (`(text, fs) -> px`): its strokes' advances ([method Handwriting.advance]) at
## the hand's own size, scaled.
static func advance_in(hand: String) -> Callable:
	return func(text: String, fs: int) -> float:
		return Handwriting.advance(text, hand) * Handwriting.PX_PER_PT * float(fs) / Handwriting.size_px(hand)


func book_cover_font() -> Font:
	return HandLayout.hand_face(_hand, 0)


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_follow_hand()


## The hand the author chose, or this session's draw on "random". Checked every frame so a change in the panel typesets the
## open chapter again at once.
func _follow_hand() -> void:
	var want: String = format.feed.hand if PageHands.ROWS.has(format.feed.hand) else _drawn_hand
	if want.is_empty() or want == _hand:
		return
	_hand = want
	pages.source = ""             # typeset again, in this hand


## This session's hand, drawn before the book is dressed (the cover is lettered in it).
func begin_session() -> void:
	_drawn_hand = hand_for("", format.feed.session_seed())
	_follow_hand()


## A session's hand: [param chosen] where it is one of [constant PageHands.ROWS], else the one drawn from the session's
## [param seed] - what the book is written in and what the reading's walk rests the voice by ([method voiced]).
static func hand_for(chosen: String, seed: int) -> String:
	if PageHands.ROWS.has(chosen):
		return chosen
	var r := RandomNumberGenerator.new()
	r.seed = seed ^ 0x40E7
	var keys := PageHands.ROWS.keys()
	keys.sort()
	return String(keys[r.randi() % keys.size()])


## Each voice writes in its own ink, from `ink:` on the voice in the frontmatter, carried beside the text
## as the document's `inks` ({speaker: ink}); a voice naming none writes in the page's ink.
func book_ink_for(w: Dictionary) -> Color:
	var who := String(w.get("speaker", ""))
	var subs := pages.subs
	if subs == null or not is_instance_valid(subs) or who.is_empty():
		return drawing.ink
	var inks: Variant = (subs.get(&"document") as Dictionary).get("inks", {})
	if not (inks is Dictionary) or not (inks as Dictionary).has(who):
		return drawing.ink
	var v := String((inks as Dictionary)[who])
	return drawing.ink if v.strip_edges().is_empty() else HandLayout.ink_color(v)


## A hand has no italic: an emphasized word is underlined, and the line runs on under the next
## word when that one is emphasized too, so a phrase gets one stroke rather than a dashed one.
func book_decorate_word(ci: CanvasItem, i: int, w: Dictionary, ink_col: Color) -> void:
	if not _underlined(w):
		return
	var rect: Rect2 = w["rect"]
	var base: Vector2 = w["base"]
	var width := rect.size.x
	if i + 1 < pages.layout.words.size():
		var nx: Dictionary = pages.layout.words[i + 1]
		if _underlined(nx) and int(nx["page"]) == int(w["page"]) \
				and absf((nx["base"] as Vector2).y - base.y) < 6.0:
			width = (nx["base"] as Vector2).x - base.x
	drawing.underline.call(ci, Vector2(base.x, base.y + 6.0), width, ink_col, i)


## Emphasis, or a heading marked for it.
static func _underlined(w: Dictionary) -> bool:
	return (int(w["emph"]) & 1) != 0 or bool(w.get("underline", false))


## A pen line: not quite straight, and riding the same drift as the writing above it.
func book_underline(ci: CanvasItem, at: Vector2, width: float, col: Color, salt: int) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var f := float(k) / 6.0
		var x := at.x + width * f
		var jy := (float(hash([drawing.seed, salt, k]) & 0xFF) / 255.0 - 0.5) * 1.2
		pts.append(Vector2(x, at.y + _drift(_draw_page, x, at.y) + jy + f * 0.8))
	ci.draw_polyline(pts, col, 2.0, true)


# --- the hand ---------------------------------------------------------------------

## How the writing wanders off the line, as a smooth field over the page rather than a jitter per word:
## letters rise gradually toward the end of a line (a hand drifts up going right) by a slope that changes
## slowly from line to line; a very slow wave rides along each line; the slant wanders down the page; and
## each letter differs by a hair in size and slant and sits a fraction off (the pen's tremor). Every term
## is a function of place and the session seed, so a render writes what the live reading wrote.
const DRIFT_SLOPE := -0.005        # mean rise per px along a line (negative is up)
const DRIFT_SLOPE_VARY := 0.0045   # ...and how far a cluster of lines strays from it
const DRIFT_CLUSTER := 5.0         # lines over which the slope changes
const DRIFT_WAVE := 1.1            # px of the slow wave along a line
## The slant, as skew in radians: positive leans the letters right, as most hands lean. Wanders from
## nearly upright to a clear right lean.
const SLANT := 0.08
const SLANT_VARY := 0.06
const LETTER_SCALE := 0.035        # a letter's size varies by this much either way
const LETTER_SLANT := 0.03
const TREMOR := 0.45               # px
var _draw_page := -1


func book_draw_page(ci: CanvasItem, page: int, hl: Dictionary) -> void:
	_draw_page = page
	drawn.call(&"draw_page_own", ci, page, hl)


## ...of the hand seeded [param seed].
static func noise_at(seed: int, t: float, salt: int) -> float:
	var i := floori(t)
	var f := t - float(i)
	var a := float(hash([seed, salt, i]) & 0xFFFF) / 65535.0
	var b := float(hash([seed, salt, i + 1]) & 0xFFFF) / 65535.0
	return lerpf(a, b, f * f * (3.0 - 2.0 * f))


## How far the writing sits off the line at page point ([param x], [param y]), in px.
func _drift(page: int, x: float, y: float) -> float:
	return drift_at(drawing.seed, page, x, y)


## ...in the hand seeded [param seed].
static func drift_at(seed: int, page: int, x: float, y: float) -> float:
	var line := y / HandLayout.RULE
	var slope := DRIFT_SLOPE + DRIFT_SLOPE_VARY * (noise_at(seed, line / DRIFT_CLUSTER, page * 17 + 1) - 0.5) * 2.0
	var dx := maxf(0.0, x - (HandLayout.MARGIN_X + 16.0))
	var phase := TAU * noise_at(seed, line / 3.0, page * 17 + 2)
	return slope * dx + DRIFT_WAVE * sin(x / 170.0 + phase)


## The slant the hand seeded [param seed] writes at down page [param page] at [param y] (skew, radians): wandering from nearly
## upright to a clear right lean.
static func slant_at(seed: int, page: int, y: float) -> float:
	return SLANT + SLANT_VARY * (noise_at(seed, y / HandLayout.RULE / 7.0, page * 17 + 3) - 0.5) * 2.0


## Cached per letter: a letter's place is a function of the layout and the seed, and a page is redrawn
## every frame its highlight moves.
var _xf_cache := {}
var _xf_key := ""

func book_glyph_xform(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var ck := "%d|%d" % [pages.layout.get_instance_id(), drawing.seed]
	if ck != _xf_key:
		_xf_cache = {}
		_xf_key = ck
	var gk := Vector2i(i, k)
	if _xf_cache.has(gk):
		return _xf_cache[gk]
	var xf := _glyph_xform_uncached(i, k, at, page)
	_xf_cache[gk] = xf
	return xf


func _glyph_xform_uncached(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var h := hash([drawing.seed, i, k])
	var u1 := float(h & 0xFF) / 255.0 - 0.5
	var u2 := float((h >> 8) & 0xFF) / 255.0 - 0.5
	var u3 := float((h >> 16) & 0xFF) / 255.0 - 0.5
	var slant := slant_at(drawing.seed, page, at.y)
	var s := 1.0 + LETTER_SCALE * u1 * 2.0
	return Transform2D(0.0, Vector2(s, s), slant + LETTER_SLANT * u2 * 2.0,
		at + Vector2(0.0, _drift(page, at.x, at.y) + TREMOR * u3 * 2.0))


# --- the pen writing the book ---------------------------------------------------------------------------------------------

## A bold run's nib (a heading, the title), against the hand's own.
const BOLD := 1.6
## An underline: how far under the baseline (px) and how far past its words at either end (of the size).
const UNDER_Y := 6.0
const UNDER_PAST := 0.03
## A sketch swept row by row: about this far apart (px), and so much ink in all at the hand's pace (seconds; the pen's way
## takes a third of it at its quickest, [constant PenPace.PACE_MOST]).
const SWEEP := 40.0
const SKETCH_INK := 4.0

var _write_task := -1
var _write_box := {}
var _written_of: Object = null      # the pages the page was last laid out for (or is being laid out for)


## The page laid out again where the pages were typeset again (the writing page asks it each frame, [PagePart]): the pen's
## actions made on a worker ([method writes_of]) - at once where a render waits for what it draws - and handed to the page as
## they land.
func writing_lay_out() -> void:
	typeset.call(&"_ensure_layout")
	_land_writes(false)
	var lay := pages.layout
	if lay == null or lay == _written_of or not (lay is HandLayout) or _write_task >= 0:
		return
	_written_of = lay
	var lines := (lay as HandLayout).written()
	var hand := _hand
	var seed := drawing.seed
	var inks := _inks()
	var box := {"of": lay}
	_write_box = box
	_write_task = WorkerThreadPool.add_task(func() -> void: box["out"] = BookHandPart.writes_of(lines, hand, seed, inks),
		false, "the notebook's pen")
	if ShowFeed.render_waits():
		_land_writes(true)


## The pen's actions handed to the page once made ([param wait]: waited for): the page begun on them and the spine on the words
## they keep to, the pages' words in order - from where a reading started part way begins. Made for pages typeset again since,
## they are made again.
func _land_writes(wait: bool) -> void:
	if _write_task < 0 or not (wait or WorkerThreadPool.is_task_completed(_write_task)):
		return
	WorkerThreadPool.wait_for_task_completion(_write_task)
	_write_task = -1
	var lay := pages.layout
	if _write_box.get("of") != lay:
		_written_of = null
		return
	var out: Dictionary = _write_box.get("out", {})
	var pg := format.part_by("page")
	var spine_st := SpineState.of(format)
	if out.is_empty() or pg == null or spine_st == null:
		return
	PageState.of(format).actions = out["actions"]
	PageState.of(format).strokes = out["strokes"]
	PageState.of(format).records = {}
	var norms := PackedStringArray()
	var est := PackedFloat32Array()
	for w: Variant in lay.words:
		norms.append(String((w as Dictionary)["norm"]))
		est.append(float(est.size()) * PenPlan.SAID_WORD)
	var subs := pages.subs
	var doc: Dictionary = subs.get(&"document") if subs != null and is_instance_valid(subs) else {}
	var start: PackedStringArray = doc.get("start_words", PackedStringArray()) \
		if doc.get("start_words") is PackedStringArray else PackedStringArray()
	var from := WordMatch.find_run(norms, start, int(doc.get("start_index", -1))) if not start.is_empty() else -1
	spine_st.follow_words(norms, PackedByteArray(), from, est if from > 0 else PackedFloat32Array(), 0.0, false,
		not start.is_empty())
	pg.call(&"begin")


## Each voice's ink as the document names it (`inks`, {speaker: ink}).
func _inks() -> Dictionary:
	var subs := pages.subs
	if subs == null or not is_instance_valid(subs):
		return {}
	var inks: Variant = (subs.get(&"document") as Dictionary).get("inks", {})
	return (inks as Dictionary).duplicate() if inks is Dictionary else {}


## The worker let go, never waited for, as this goes: it writes only into its box ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_write_task)


## What the pen writes, as a writing page's actions ([PagePart], [PenPart]): each of [param lines] ([method
## HandLayout.written]) written in [param hand] seeded [param seed], each voice in its ink by [param inks]. Returns `{actions,
## strokes}`: a line's action a `pad-text` on its spread (`page`; `leaf` its leaf, `at` its baseline in the spread's pixels, `k`
## its size against the hand's), its words (`after`, `span`, `own`) and what of its ink goes with how many of them (`map`,
## [method PenPace.align]); a mark's, written in the rest before its word; a sketch's a `draw` swept row by row (`sketch`,
## `rect`, `rows`); `turn` where a spread begins; each one's strokes ([method Ink.schedule]) by its id. Pure and worker-safe.
static func writes_of(lines: Array, hand: String, seed: int, inks: Dictionary) -> Dictionary:
	var actions: Array = []
	var strokes := {}
	var spread_was := 0
	for ln: Variant in lines:
		var l: Dictionary = ln
		var n := actions.size()
		var a := _sketch_write(l, n) if String(l["kind"]) == "sketch" else _line_write(l, hand, seed, n)
		if a.is_empty():
			continue
		var leaf := int(l["page"])
		a["leaf"] = leaf
		a["page"] = leaf / 2
		a["turn"] = leaf / 2 != spread_was
		spread_was = leaf / 2
		var ink := String(inks.get(String(l.get("speaker", "")), ""))
		if not ink.strip_edges().is_empty() and String(l["kind"]) != "sketch":
			a["ink"] = ink
		strokes[String(a["id"])] = a["strokes"]
		a.erase("strokes")
		actions.append(a)
	return {"actions": actions, "strokes": strokes}


## Line or mark [param l]: its words written where the layout set them, as an action ([method writes_of]; its strokes under
## `strokes`).
static func _line_write(l: Dictionary, hand: String, seed: int, n: int) -> Dictionary:
	var ws: Array = l.get("words", [{"text": String(l.get("text", "")), "x": 0.0, "under": false, "index": -1}])
	var texts := PackedStringArray()
	for w: Variant in ws:
		texts.append(String((w as Dictionary)["text"]))
	var fs := float(l["fs"])
	var k := fs / Handwriting.size_px(hand)
	var ppt := Handwriting.PX_PER_PT * k
	var at: Vector2 = l["at"]
	var leaf := int(l["page"])
	var got := Handwriting.line(texts, [], seed, "book-%d-%d-%d" % [leaf, roundi(at.y), roundi(at.x)], hand)
	# each word where the layout set it: Handwriting's own place for it (an advance and a space on from the last), moved there
	var shift := PackedFloat32Array()
	var ends := PackedFloat32Array()
	var hx := 0.0
	for w: Variant in ws:
		var adv := Handwriting.advance(String((w as Dictionary)["text"]), hand)
		shift.append(float(w["x"]) / ppt - hx)
		ends.append(float(w["x"]) + adv * ppt)
		hx += adv + Handwriting.space(hand)
	var by_word := {}
	for st: Variant in got["strokes"]:
		(by_word.get_or_add(int((st as Dictionary)["k"]), []) as Array).append(st)
	var slant := slant_at(seed, leaf, at.y)
	var bold := BOLD if bool(l.get("bold", false)) else 1.0
	var out: Array = []
	var run := -1                     # where the underlined run being written began
	for wi in ws.size():
		for st: Variant in by_word.get(wi, []):
			var pts := PackedVector2Array()
			for q in (st as Dictionary)["points"] as PackedVector2Array:
				pts.append(_hand_at(Vector2(q.x + shift[wi], q.y), at, ppt, leaf, seed, slant))
			out.append({"name": "letter", "k": wi, "points": pts, "width": float(st["width"]) * bold})
		var under := bool((ws[wi] as Dictionary).get("under", false))
		if under and run < 0:
			run = wi
		if under and (wi + 1 >= ws.size() or not bool((ws[wi + 1] as Dictionary).get("under", false))):
			out.append(_underline(float((ws[run] as Dictionary)["x"]) - UNDER_PAST * fs, ends[wi] + UNDER_PAST * fs, at, ppt,
				leaf, seed, wi, Handwriting.nib(hand)))
			run = -1
	var sched := Ink.schedule(out, seed, Handwriting.PACE)
	var own := PackedInt32Array()
	var said := PackedStringArray()
	for w: Dictionary in ws:
		if int((w as Dictionary).get("index", -1)) >= 0:
			own.append(int(w["index"]))
			said.append(String(w.get("norm", "")))
	var a := {"kind": "pad-text", "id": "book-%d" % n, "text": " ".join(texts), "strokes": sched,
		"write": float(sched["length"]), "at": at + Vector2(BookLayout.PAGE.x * float(leaf % 2), 0.0), "k": k,
		"w": ends[ends.size() - 1] if not ends.is_empty() else 0.0, "h": fs * 0.6,
		"d": Handwriting.descent_px(hand) * k * 0.5, "about": 0}
	if own.is_empty():
		a["after"] = int(l.get("after", 0))
		a["span"] = 0
	else:
		a["after"] = own[0]
		a["span"] = own.size()
		a["own"] = own
		a["map"] = PenPace.align(texts, PenPace.part_starts(sched, false), said, float(sched["length"]))
	return a


## Point [param q] of a line's strokes (its points from the line's start) as the hand writes it: on the page at [param at] at
## [param ppt] px a point, drifted off its rule and slanted about its baseline as the hand is ([method drift_at], [method
## slant_at]), and back in the line's points.
static func _hand_at(q: Vector2, at: Vector2, ppt: float, leaf: int, seed: int, slant: float) -> Vector2:
	var p := at + q * ppt
	p.y += drift_at(seed, leaf, p.x, at.y)
	p.x += (at.y - p.y) * sin(slant)
	return (p - at) / ppt


## One pen stroke under a run of words from [param x0] to [param x1] (px from the line's start): not quite straight, riding the
## writing's drift, in the line's points ([param k] the run's last word, written after it).
static func _underline(x0: float, x1: float, at: Vector2, ppt: float, leaf: int, seed: int, k: int, nib: float) -> Dictionary:
	var pts := PackedVector2Array()
	for j in 7:
		var f := float(j) / 6.0
		var x := at.x + lerpf(x0, x1, f)
		var jy := (float(hash([seed, roundi(at.y), roundi(x0), j]) & 0xFF) / 255.0 - 0.5) * 1.2
		var p := Vector2(x, at.y + UNDER_Y + drift_at(seed, leaf, x, at.y) + jy + f * 0.8)
		pts.append((p - at) / ppt)
	return {"name": "under", "k": k, "points": pts, "width": nib}


## Sketch [param l]: swept row by row, left to right and back ([constant SWEEP] apart), the drawing laid on under the nib as it
## goes ([BookPagePart]), as an action ([method writes_of]): `at` its foot's left in the spread's pixels, its strokes in pixels.
static func _sketch_write(l: Dictionary, n: int) -> Dictionary:
	var rect: Rect2 = l["rect"]
	var leaf := int(l["page"])
	var rows := clampi(roundi(rect.size.y / SWEEP), 2, 24)
	var row_h := rect.size.y / float(rows)
	var out: Array = []
	var length := 0.0
	for r in rows:
		var y := (float(r) + 0.5) * row_h - rect.size.y
		var pts := PackedVector2Array()
		for j in 9:
			var f := float(j) / 8.0
			var x := rect.size.x * (f if r % 2 == 0 else 1.0 - f)
			pts.append(Vector2(x, y + sin(f * TAU + float(r)) * row_h * 0.12))
		out.append({"name": "sweep", "k": r, "points": pts, "width": 0.0, "speed": 1.0})
		length += rect.size.x
	# swept at whatever pace takes the drawing's ink ([constant SKETCH_INK]) at the hand's
	for st: Variant in out:
		(st as Dictionary)["speed"] = length / (Ink.PEN_SPEED * SKETCH_INK * Handwriting.PACE)
	var sched := Ink.schedule(out, n, Handwriting.PACE)
	var shift := Vector2(BookLayout.PAGE.x * float(leaf % 2), 0.0)
	return {"kind": "draw", "id": "book-%d" % n, "sketch": String(l["key"]), "rect": Rect2(rect.position + shift, rect.size),
		"rows": rows, "strokes": sched, "write": float(sched["length"]),
		"at": rect.position + shift + Vector2(0.0, rect.size.y), "k": 1.0 / Handwriting.PX_PER_PT, "w": rect.size.x,
		"h": rect.size.y, "d": 0.0, "after": int(l.get("after", 0)), "span": 0, "about": 0}


# --- the voice's rests for the pen ([method Format.answer]: with the format's key first) ----------------------------------------

## The voice the rests are sized for: seconds a word, and its pause after a sentence, a heading, the title or a margin time - a
## quick reader's, so a slower one finds the pen a little further ahead.
const VOICE_WORD := 0.32
const VOICE_PAUSE := 0.3
## A rest shorter than this is not taken (seconds).
const REST_LEAST := 0.5
## A word that ends a sentence.
const STOP := "[.?!…][\"'’”)\\]*_]*$"


## [param body], what the voice reads of a note shown in format [param key], with the rests its pen needs ([method rests_of]) as
## hesitations before the words they come before - where the format's pen writes its pages in a hand (a `page` part and the
## `hand` layout), else as it is. [param doc] is the session it is read in: `seed`, `hand` (the author's choice, or "random" for
## the seed's draw, [method hand_for]), and the note's words the pages are typeset from (`source`, else [param body]) with its
## `title`, and what the note sets of the format's parts (`parts`: how its citations are printed). The pages and the pen's lines
## are laid out as the format lays them for that session.
static func voiced(key: String, body: String, doc: Dictionary = {}) -> String:
	var written := false
	for p: Variant in (Format.REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		written = written or (p is Dictionary and String((p as Dictionary).get("part", "")) == "page")
	if not written or String(Format.part_settings(key, "book_pages").get("layout", "")) != "hand":
		return body
	var seed := int(doc.get("seed", 0))
	var hand := hand_for(String(doc.get("hand", "")), seed)
	var src := String(doc.get("source", body))
	var title := String(doc.get("title", ""))
	var lay := HandLayout.new()
	set_up(lay, hand, seed, true)
	var parts: Dictionary = doc.get("parts", {}) if doc.get("parts") is Dictionary else {}
	var told: Dictionary = parts.get("book_pages", {}) if parts.get("book_pages") is Dictionary else {}
	lay.citations = {"citations": String(told.get("citations", Format.part_settings(key, "book_pages").get("citations",
		FormatPart.default_of("book_pages", "citations"))))}
	# (a sketch's size is where the writing goes on; a photo is clipped over it, whatever its size)
	var sketches := {}
	for im: Variant in Manuscript.images(src):
		if bool((im as Dictionary).get("sketch", false)):
			sketches[String(im["key"])] = true
	lay.build(src, func(k: String) -> Vector2: return BookKit.laid_size(k) if sketches.has(k) else Vector2.ZERO,
		title if not title.is_empty() else FrontMatter.field_of(src, "title"))
	var lines := lay.written()
	var n := lay.words.size()
	var rests := rests_of(writes_of(lines, hand, seed, {})["actions"], stops_of(lines, n, false), stops_of(lines, n, true),
		VOICE_WORD, VOICE_PAUSE)
	return rested(body, lay.words, rests)


## Each of [param n] words, true where it ends a sentence (the voice's pause) - and, with [param blocks], where it is the last of
## the title, a heading or a margin time too ([param lines], [method HandLayout.written]'s): where a rest for the pen may go.
static func stops_of(lines: Array, n: int, blocks: bool) -> Array:
	var out: Array = []
	out.resize(n)
	out.fill(false)
	var stop := RegEx.create_from_string(STOP)
	for ln: Variant in lines:
		var l: Dictionary = ln
		if String(l["kind"]) != "line" or (l["words"] as Array).is_empty():
			continue
		for w: Variant in l["words"]:
			if int((w as Dictionary)["index"]) >= 0 and stop.search(String(w["text"])) != null:
				out[int(w["index"])] = true
		var last := int(((l["words"] as Array).back() as Dictionary)["index"])
		if blocks and last >= 0 and (bool(l.get("bold", false)) or bool(l.get("margin", false))):
			out[last] = true
	return out


## The rests the voice takes for the pen writing [param acts] ([method writes_of]), word -> seconds before it, on a voice of
## [param word] seconds a word and [param pause] after each of [param stops], a rest after any of [param rest_at] (its stops and a
## heading's, a margin time's and the title's end, [method stops_of]): before the words a leaf is turned for, the pen's way off
## the page, the turn and its way back to the new one ([constant PenPlan.PARK_CLEAR], [constant PenPlan.TURN], [constant
## PenPlan.PARK_BACK]), and before the words after a sketch or a mark with no words of its own, its ink at its quickest and the
## nib's way to it ([method PenPlan.hand_reach], the `read` pace's) - each less the voice's time since the pen's last words, so it
## falls where the hand reaches it, mid-sentence where a page ends there; then, where a line's pen would still be behind its
## words, a short rest at a stop before it ([method PenPace.rests], told each line's way from the line before and what the pen
## does between). Pure.
static func rests_of(acts: Array, stops: Array, rest_at: Array, word: float, pause: float) -> Dictionary:
	var owed := {}
	var writes: Array = []
	var wait := 0.0                  # from the pen's last line to the soonest its next may begin
	var free := 0                    # the first word after the pen's last line's words
	var nib := BookSurface.PARK      # where the nib was last
	for a: Variant in acts:
		var d: Dictionary = a
		var after := int(d.get("after", 0))
		var own: PackedInt32Array = d.get("own", PackedInt32Array())
		var most := PenPace.PACE_MOST if String(d["kind"]) == "draw" else PenPace.PACE_MOST_WORDS
		var ends := _ends_of(d)
		var way := PenPlan.hand_reach(nib.distance_to(ends[0]))
		if bool(d.get("turn", false)):
			way = PenPlan.PARK_CLEAR + maxf(PenPlan.TURN + 0.05,
				PenPlan.TURN * PenPlan.PARK_BACK + PenPlan.hand_reach(BookSurface.PARK.distance_to(ends[0])))
		nib = ends[1]
		var busy := way + float(d.get("write", 0.0)) / most if own.is_empty() else 0.0
		if bool(d.get("turn", false)) or own.is_empty():
			var owes := busy if own.is_empty() else way
			if after > 0 and after < stops.size() and owes > 0.0:
				if not owed.has(after):
					var since := float(after - free) * word
					for k in range(free, after):
						since += pause if bool(stops[k]) else 0.0
					owed[after] = -since
				owed[after] = float(owed[after]) + owes
		if own.is_empty():
			wait += busy
			continue
		writes.append({"map": d["map"], "own": own, "ink": float(d["write"]), "after": after, "most": most, "wait": wait + way})
		wait = 0.0
		free = maxi(free, after + own.size())
	var out := {}
	for k: Variant in owed:
		if float(owed[k]) >= REST_LEAST:
			out[k] = float(owed[k])
	var given := PenPace.rests(writes, stops.size(), stops, out, word, pause, rest_at)
	for k: Variant in given:
		if float(given[k]) >= REST_LEAST or out.has(int(k) + 1):
			out[int(k) + 1] = float(out.get(int(k) + 1, 0.0)) + float(given[k])
	return out


## Where action [param a]'s ink begins and ends on the spread (px): a line from its baseline's start to its end, a sketch swept
## from its head's left, row by row, to the side its last row ends on.
static func _ends_of(a: Dictionary) -> Array:
	var at: Vector2 = a.get("at", Vector2.ZERO)
	var w := float(a.get("w", 0.0))
	if String(a["kind"]) == "draw":
		return [at - Vector2(0.0, float(a.get("h", 0.0))), at + Vector2(w if int(a.get("rows", 1)) % 2 == 1 else 0.0, 0.0)]
	return [at, at + Vector2(w, 0.0)]


## [param body] with each of [param rests] (a word of the pages, [param words], -> seconds) a hesitation before the word the
## voice says for it, matched in order as the page follows the voice ([WordMatch]); a word the voice does not say, before the
## next it does.
static func rested(body: String, words: Array, rests: Dictionary) -> String:
	if rests.is_empty():
		return body
	var norms := PackedStringArray()
	for w: Variant in words:
		norms.append(String((w as Dictionary)["norm"]))
	var at := {}                     # a word of the pages -> where the voice's word for it begins in the body
	var follow := WordMatch.new()
	var said := RegEx.create_from_string("%s|\\S+" % Manuscript.COMMENT)
	for m in said.search_all(body, body.length() - Manuscript.strip_frontmatter(body).length()):
		if m.get_string().begins_with("<!--"):
			continue
		var k := follow.step(WordMatch.norm(m.get_string()), norms)
		if follow.fresh() and not at.has(k):
			at[k] = m.get_start()
	var cuts := {}                   # where in the body -> seconds
	for k: Variant in rests:
		for j in range(int(k), norms.size()):
			if at.has(j):
				cuts[int(at[j])] = float(cuts.get(int(at[j]), 0.0)) + float(rests[k])
				break
	var keys := cuts.keys()
	keys.sort()
	keys.reverse()
	var out := body
	for c: Variant in keys:
		out = out.insert(int(c), "<!-- hesitation: %s --> " % String.num(float(cuts[c]), 1))
	return out
