extends FormatPart
class_name BookPagesPart

## BookPagesPart - a reading's pages typeset from its document, and the voice followed across them: a part of every book's
## definition (data/formats/book.json, notebook.json, popup.json), before the bound book ([BoundBookPart]) and the page drawn
## ([BookPagePart]), which read what it has laid out through the format (`the_pages`: [TypesetPages], what the pages share).
##
## The chapter is typeset once per change into real pages by the layout its row names (`layout`: [BookLayout] print, [HandLayout]
## a hand on ruled paper, [PopupLayout] a pop-up book's scenes), the part that answers `book_typeset_in` setting the layout up
## first (a session's hand). The spoken words are matched onto the printed ones as they arrive ([WordMatch]): where the reading is
## ([method TypesetPages.reading]) and when each printed word was said. It shows the words itself, so the karaoke line is
## hidden ([method bind_captions] answers true).
##
## Pages a part beside it lays out itself (the part that answers `book_layout`: a page of frames, [FramedScenesPart]) are
## that part's, never typeset: they print no words, so the karaoke line stays.
##
## How the note's citations are printed is the note's to set (`citations`, `citation_marks`, `references`: [Citations]), handed
## to the layout ([member BookLayout.citations]) and typeset again when the note changes them. The voice reads none of them in
## any mode ([TextWalk]).
##
## Test: tests/format/format_parts_check.gd, tests/format/notebook_check.gd, tests/format/popup_check.gd,
## tests/format/comic_motion_check.gd; its pixels tests/format/book_look_probe.gd, tests/format/comic_look_probe.gd.

## How the document is typeset - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"layout": {"label": "Layout", "type": "text", "default": "print",
		"blurb": "How the document is typeset: `print` a novel's type, `hand` handwriting on ruled paper, `popup` a pop-up book's scenes."},
	"citations": {"label": "Citations", "type": "choice", "options": ["inline", "footnotes", "off"], "default": "inline",
		"note": true,
		"blurb": "How a source cited in parentheses, (Author, 2015), is printed: `inline` as written, `footnotes` a small mark where it stood and its reference at the foot of the page, `off` taken out. Never read aloud. A page written by hand takes footnotes as off."},
	"citation_marks": {"label": "Footnote marks", "type": "choice", "options": ["numbers", "letters"], "default": "numbers",
		"note": true,
		"blurb": "What a footnote is marked with, counted afresh on each page: `numbers` 1, 2, 3 or `letters` a, b, c."},
	"references": {"label": "References", "type": "choice", "options": ["hidden", "printed"], "default": "hidden", "note": true,
		"blurb": "With footnotes, the references section at the end of the note (found by its shape): `hidden`, its footnotes carrying it, or `printed` as written."},
	"lead": {"label": "Lit words lead", "type": "num", "default": 0.3, "note": true, "range": [0.0, 1.0], "step": 0.05,
		"blurb": "How far ahead of the voice the words light on the page (seconds). The eye that lights them is eased and trails the voice by about 0.2: at that a word lights as it is said, past it a little before."},
}

## What the pages share with the parts beside them ([TypesetPages]): the layout, the subtitles, the voice matched onto it, its
## pictures.
var pages := TypesetPages.new()
var _title := ""                 # the chapter title the layout was built with
var _rev := -1                   # Illustrations.revision it was built against
var _retype := false             # the note set how its citations are printed: typeset again
var _fallback_n := -1            # word count a caption-only layout was built from
var _match := WordMatch.new()         # where the voice's words are matched to on the page (its cursor, a split word's rest)
var _norms := PackedStringArray()     # every printed word, normalized, for the layout [member _norms_seen]
var _norms_seen: Object = null
var _seen := -1                       # how many spoken words were mapped ([method _extend_map]); -1 none yet

## The layout, when each printed word began and the subtitles, by the names a probe and a test reach them by.
var _layout: BookLayout:
	get: return pages.layout
var _lay_t0: Dictionary:
	get: return pages.lay_t0
var _subs: Object:
	get: return pages.subs
	set(v): pages.subs = v


## What the pages share, for a part that reads what has been laid out.
func the_pages() -> TypesetPages:
	return pages


## Where the reading is ([method TypesetPages.reading]), for a probe.
func _reading() -> Dictionary:
	return pages.reading()


## The bound book the pages are in (the part that answers `the_bound_book`): the cover's words go to it, and what it shares
## ([OpenBook]) the subtitle.
var bound: FormatPart:
	get:
		if _bound == null and format != null:
			_bound = format.answerer("the_bound_book")
		return _bound

var _bound: FormatPart = null
var book: OpenBook

## How the pages are drawn (the page drawn's, `the_page`): a sketch is laid out at the size of its ink.
var drawing: PageDrawing


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	book = format.asked("the_bound_book")
	drawing = format.asked("the_page")


## The part that lays the pages out itself, where one does (`book_layout`): they are its, never typeset.
var laid_by: Object:
	get:
		return _answer("book_layout")


## The part that answers book question [param q] (a hand's, a pop-up book's: its method of that name), null where none does
## - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


## How the note's citations are printed, as its rows say: [member BookLayout.citations].
func citations_how() -> Dictionary:
	return {"citations": String(setting("citations")), "marks": String(setting("citation_marks")),
		"references": String(setting("references"))}


func settings_changed() -> void:
	super.settings_changed()
	_retype = true
	_lead(float(setting("lead")))


## The eye that lights the words reads [param secs] ahead of the voice ([member Subtitles.lead]), where what was bound has one.
func _lead(secs: float) -> void:
	var subs := pages.subs
	if subs != null and is_instance_valid(subs) and "lead" in subs:
		subs.set(&"lead", secs)


func begin_session() -> void:
	super.begin_session()
	_reset_map()
	if laid_by != null:
		pages.layout = laid_by.call("book_layout")


## The session is over: the book let go.
func release() -> void:
	super.release()
	_lead(0.0)
	pages.subs = null
	_reset_map()
	pages.pictures.release()


## The page prints the words, so the karaoke overlay must not print them again (pages laid out by a part beside it print none).
func bind_captions(subs: Variant) -> bool:
	super.bind_captions(subs)
	if laid_by != null:
		return false
	pages.subs = subs
	_lead(float(setting("lead")))
	pages.source = ""
	_fallback_n = -1
	format.doc_forget()
	_reset_map()
	return true


func advance(_features: Variant, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if laid_by != null:
		return
	_ensure_layout()
	if pages.layout != null:
		_extend_map()


func _reset_map() -> void:
	pages.map = PackedInt32Array()
	_seen = -1
	_match.reset(0)
	pages.lay_t = {}
	pages.lay_t0 = {}


# --- the text ------------------------------------------------------------------

## (Re)typeset when the document, the pictures or (with no document) the words change.
func _ensure_layout() -> void:
	var subs := pages.subs
	if pages.layout != null and _fallback_n < 0 and _rev == Illustrations.revision and subs != null and is_instance_valid(subs) \
			and not format.doc_changed(subs) and not _retype:
		return
	var src := ""
	var title := ""
	var words := heard_words(subs)
	if subs != null and is_instance_valid(subs):
		var doc: Dictionary = subs.get(&"document")
		src = String(doc.get("source", ""))
		# The title and the book's name travel beside the text: in sync mode the text arrives without its
		# frontmatter.
		title = String(doc.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
		var said: Dictionary = bound.call(&"cover_words", doc)
		book.cover_sub = String(said["subtitle"])
		bound.call(&"_set_cover", String(said["title"]), String(said["author"]))
	if src.is_empty() and not words.is_empty():
		# No manuscript, only words: a take without a book block (an older sidecar, the fishing voice).
		# Print what is spoken, a paragraph every few sentences, and reset as it grows (a live take only
		# appends).
		if words.size() == _fallback_n and pages.layout != null:
			src = pages.source
		elif pages.layout == null or words.size() - _fallback_n >= 40 or pages.layout.words.size() < 40:
			src = _words_to_source(words)
			_fallback_n = words.size()
		else:
			src = pages.source
	if pages.layout != null and src == pages.source and title == _title and _rev == Illustrations.revision and not _retype:
		return
	_retype = false
	pages.reflowed = pages.layout != null and src == pages.source
	if _rev != Illustrations.revision:
		pages.pictures.forget()             # a reroll is a new file; let the old pictures go
	pages.source = src
	_rev = Illustrations.revision
	var lay := _make_layout()
	_title = title
	# (a sketch is laid out at the size of its ink, which is what is drawn)
	lay.build(src, func(key: String) -> Vector2: return pages.pictures.size_of(key, drawing.ink), title)
	pages.layout = lay
	# Every word's first character as an index into the running text, so each letter has a hue of its own
	# that never depends on where a line or sentence breaks.
	var char0 := PackedInt32Array()
	var voice_of := PackedInt32Array()
	var c := 0
	var voices := {}
	for w: Variant in lay.words:
		char0.append(c)
		c += String((w as Dictionary)["text"]).length() + 1
		var who := String((w as Dictionary).get("speaker", ""))
		if not voices.has(who):
			voices[who] = voices.size()
		voice_of.append(int(voices[who]))
	pages.char0 = char0
	pages.voice_of = voice_of
	_reset_map()
	print("ghost: book typeset - %d pages, %d words" % [lay.pages.size(), lay.words.size()])


## The layout its row names (`layout`), set up by the part that answers `book_typeset_in` (a session's hand).
func _make_layout() -> BookLayout:
	var lay: BookLayout
	var name := String(setting("layout"))
	match name:
		"print":
			lay = BookLayout.new()
		"hand":
			lay = HandLayout.new()
		"popup":
			lay = PopupLayout.new()
		_:
			push_error("BookPagesPart: \"%s\" is no typeset layout (print, hand, popup)" % name)
			lay = BookLayout.new()
	lay.citations = citations_how()
	var by := _answer("book_typeset_in")
	if by != null:
		by.call("book_typeset_in", lay)
	return lay


static func _words_to_source(words: Array) -> String:
	var out := ""
	var last := -1
	var sentences := 0
	for w: Variant in words:
		var si := int((w as Dictionary).get("sentence", 0))
		if si != last and last >= 0:
			sentences += 1
			if sentences % 4 == 0:
				out += "\n\n"
		last = si
		out += String((w as Dictionary).get("text", "")) + " "
	return out


## [param img] as ink of color [param ink] on transparency, cropped to the ink ([method BookPictures.ink_texture]). Static, so a
## test can hold it to that.
static func ink_texture(img: Image, ink: Color) -> ImageTexture:
	return BookPictures.ink_texture(img, ink)


## Map the spoken words onto the printed ones, as far as they have arrived. Sequential with resync: both
## lists are the same text in the same order, so a match is normally the next printed word, and the
## window absorbs what voice and page spell differently (a numeral read as three words shows one display
## word, a dash-joined word may arrive in pieces). A spoken word matching nothing nearby is left unmapped.
func _extend_map() -> void:
	var subs := pages.subs
	if subs == null or not is_instance_valid(subs):
		return
	var words := heard_words(subs)
	if words.size() < pages.map.size():
		_reset_map()                 # the take restarted in place
	if words.size() == _seen:
		return                       # (nothing heard since)
	_seen = words.size()
	var lay := pages.layout
	if _norms_seen != lay:
		_norms_seen = lay
		_norms = PackedStringArray()
		for w: Variant in lay.words:
			_norms.append(String((w as Dictionary)["norm"]))
	var map := pages.map
	# A reading started mid-way (a scrub): match from where it starts, so the book opens at that spread.
	if map.is_empty() and _match.j == 0:
		var sw: Variant = (subs.get(&"document") as Dictionary).get("start_words", PackedStringArray())
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty():
			_match.reset(WordMatch.find_run(_norms, sw))
	for i in range(map.size(), words.size()):
		var got := _match.step(lay.norm(String((words[i] as Dictionary).get("text", ""))), _norms)
		map.append(got)
		if got >= 0:
			pages.lay_t[got] = float((words[i] as Dictionary).get("t1", 0.0))
			if not pages.lay_t0.has(got):
				pages.lay_t0[got] = float((words[i] as Dictionary).get("t0", 0.0))
	pages.map = map
