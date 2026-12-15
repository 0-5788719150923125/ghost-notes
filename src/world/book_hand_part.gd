extends FormatPart
class_name BookHandPart

## BookHandPart - a book written in a hand: a part any book whose pages are typeset by the `hand` layout ([HandLayout]) names
## beside its pages and page drawn. It draws the session's hand from [constant WritingHands.ROWS] (or takes the one the author
## chose, [member ShowFeed.hand], typesetting the open chapter again when it changes), writes each voice in its own ink,
## underlines emphasis (a hand has no italic), and lets the writing drift off its rules letter by letter ([HandDrift], its row
## `drift`). The book's cover is lettered in the same hand.
##
## Where a pen writes the book (a writing page on its leaves, the format's `page`), the hand typesets by its strokes ([method
## PenLines.measure]) and lays the page out for the pen (`writing_lay_out`): each line, heading, margin time, mark and sketch the
## layout hands it ([method HandLayout.written]) written as [PenLines] has it, its row `pen` - the pen's actions, made on a
## worker, with the words they keep to, handed to the page and the spine. THE VOICE RESTS FOR THE PEN: the reading's walk
## ([FormatWalk]) asks it for the voice's words with hesitations where the pen needs them ([method voiced], [VoiceRests]: the
## pages laid out as the session lays them, a leaf's turn and a sketch rested for before the words after them, a line it would
## trail rested for at a stop before it).
##
## It reaches the book through the format, never by class: its pages typeset (`the_pages`), the book bound (`the_bound_book`)
## and the page drawn (`the_page`), answering on what each shares in its place: how the pages are typeset, the cover's font, and
## a word's ink, place, underline and the page drawn whole.
##
## Test: tests/format/notebook_check.gd; its pixels tests/format/book_look_probe.gd (`--format notebook`).

const FIELDS := {
	"drift": {"label": "Drift", "type": "map", "fields": HandDrift.SCHEMA["fields"], "default": {},
		"blurb": "How the writing wanders off its rules."},
	"pen": {"label": "Pen's lines", "type": "map", "fields": PenLines.SCHEMA["fields"], "default": {},
		"blurb": "How a pen writes the book's lines and sweeps its sketches."},
}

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
	lay.body_fs = int(WritingHands.ROWS[hand]["size"])
	if pen:
		lay.advance_of = PenLines.measure(hand)


func book_cover_font() -> Font:
	return HandLayout.hand_face(_hand, 0)


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	_follow_hand()


## The hand the author chose, or this session's draw on "random". Checked every frame so a change in the panel typesets the
## open chapter again at once.
func _follow_hand() -> void:
	var want: String = format.feed.hand if WritingHands.ROWS.has(format.feed.hand) else _drawn_hand
	if want.is_empty() or want == _hand:
		return
	_hand = want
	pages.source = ""             # typeset again, in this hand


## This session's hand, drawn before the book is dressed (the cover is lettered in it).
func begin_session() -> void:
	_drawn_hand = WritingHands.drawn("", format.feed.session_seed())
	_follow_hand()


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


## A pen line under the writing, riding its drift.
func book_underline(ci: CanvasItem, at: Vector2, width: float, col: Color, salt: int) -> void:
	ci.draw_polyline(_drift().bar(at, width, _draw_page, at.y, [salt]), col, 2.0, true)


# --- the hand ---------------------------------------------------------------------

var _draw_page := -1
var _wander: HandDrift
## Where each letter is written, kept: it is a function of the layout and the seed, and a page is redrawn as its light moves.
var _letters := {}
var _letters_of: Object = null


func book_draw_page(ci: CanvasItem, page: int, read: int, lit: LitWords) -> void:
	_draw_page = page
	drawn.call(&"draw_page_own", ci, page, read, lit)


## How this session's writing wanders.
func _drift() -> HandDrift:
	if _wander == null or _wander.seed != drawing.seed:
		_wander = drift_of(setting("drift"), drawing.seed)
		_letters = {}
	return _wander


## ...by row [param row], seeded [param seed], on the hand layout's rules from where its lines begin.
static func drift_of(row: Dictionary, seed: int) -> HandDrift:
	return HandDrift.new(row, seed, HandLayout.RULE, HandLayout.MARGIN_X + HandLayout.PAST_MARGIN)


func book_glyph_xform(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var drift := _drift()
	if _letters_of != pages.layout:
		_letters_of = pages.layout
		_letters = {}
	var key := Vector2i(i, k)
	if not _letters.has(key):
		_letters[key] = drift.letter(i, k, at, page)
	return _letters[key]


# --- the pen writing the book ---------------------------------------------------------------------------------------------

var _write_task := -1
var _write_box := {}
var _written_of: Object = null      # the pages the page was last laid out for (or is being laid out for)


## The page laid out again where the pages were typeset again (the writing page asks it each frame, [PagePart]): the pen's
## actions made on a worker ([PenLines]) - at once where a render waits for what it draws - and handed to the page as
## they land.
func writing_lay_out() -> void:
	typeset.call(&"_ensure_layout")
	_land_writes(false)
	var lay := pages.layout
	if lay == null or lay == _written_of or not (lay is HandLayout) or _write_task >= 0:
		return
	_written_of = lay
	var lines := (lay as HandLayout).written()
	var pen := PenLines.new(setting("pen"), _hand, drift_of(setting("drift"), drawing.seed), _inks(), "book")
	var box := {"of": lay}
	_write_box = box
	_write_task = WorkerThreadPool.add_task(func() -> void: box["out"] = pen.written(lines), false, "a book's pen")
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
		est.append(float(est.size()) * Manuscript.SAID_WORD)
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


# --- the voice's rests for the pen ([method Format.answer]: with the format's key first) ----------------------------------------

## [param body], what the voice reads of a note shown in format [param key], with the rests its pen needs ([method
## PenPace.voice_rests]) as hesitations before the words they come before - where the format's pen writes its pages in a hand (a
## `page` part and the `hand` layout), else as it is. [param doc] is the session it is read in: `seed`, `hand` (the author's
## choice, or "random" for the seed's draw, [method WritingHands.drawn]), and the note's words the pages are typeset from
## (`source`, else [param body]) with its `title`, and what the note sets of the format's parts (`parts`: how its citations are
## printed). The pages and the pen's lines are laid out as the format lays them for that session.
static func voiced(key: String, body: String, doc: Dictionary = {}) -> String:
	var written := false
	for p: Variant in (Format.REGISTRY.get(key, {}) as Dictionary).get("parts", []):
		written = written or (p is Dictionary and String((p as Dictionary).get("part", "")) == "page")
	if not written or String(Format.part_settings(key, "book_pages").get("layout", "")) != "hand":
		return body
	var seed := int(doc.get("seed", 0))
	var hand := WritingHands.drawn(String(doc.get("hand", "")), seed)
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
	var own: Dictionary = Format.part_settings(key, "book_hand")
	var pen := PenLines.new(own.get("pen", {}), hand, drift_of(own.get("drift", {}), seed), {}, "book")
	var leaves := String(Format.part_settings(key, "page").get("leaves", FormatPart.default_of("page", "leaves")))
	var rests := PenPace.voice_rests(pen.written(lines)["actions"], VoiceRests.stops(lines, n, false),
		VoiceRests.stops(lines, n, true), {}, OpenLeaves.new(Data.read("leaves", leaves)).park(), true)
	var norms := PackedStringArray()
	for w: Dictionary in lay.words:
		norms.append(String(w["norm"]))
	return VoiceRests.rested(body, norms, rests)
