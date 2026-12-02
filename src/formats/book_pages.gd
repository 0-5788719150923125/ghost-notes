extends FormatPart
class_name BookPagesPart

## BookPagesPart - a reading's pages typeset from its document, and the voice followed across them: a part of every book's
## definition (data/formats/book.json, notebook.json, popup.json), before the bound book ([BoundBookPart]) and the page drawn
## ([BookPagePart]), which read what it has laid out through the format (`the_pages`).
##
## The chapter is typeset once per change into real pages by the layout its row names (`layout`: [BookLayout] print,
## [NotebookLayout] a hand, [PopupLayout] a pop-up book's scenes), the part that answers `book_typeset_in` setting the layout up
## first (a notebook's hand). The spoken words are matched onto the printed ones as they arrive ([WordMatch]): where the reading
## is ([method _reading]) and when each printed word was said. It shows the words itself, so the karaoke line is hidden
## ([method bind_captions] answers true).
##
## A comic's pages are paged by the show's cuts instead (`panels`, [PanelLayout] in [member panels]): a cut moves the reading to
## the next panel of the spread's plan, or turns the leaf ([method take_over]), and the page drawn (`the_page`: its panels cast,
## `panels_reset`, `panels_turned`, `panels_film`, `panel_read`, `panels_turn_done`) and the framing (`the_framing`: `reset`,
## `new_spread`, `begin_shot`) are told. The words are no comic's to print, so the karaoke line stays.
##
## Test: tests/formats/format_parts_check.gd, tests/formats/notebook_check.gd, tests/formats/popup_check.gd,
## tests/formats/comic_motion_check.gd; its pixels tests/formats/book_look_probe.gd, tests/formats/comic_look_probe.gd.

## How the document is typeset - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"layout": {"label": "Layout", "type": "text", "default": "print",
		"blurb": "How the document is typeset: `print` a novel's type, `hand` a notebook's handwriting, `popup` a pop-up book's scenes, `panels` a comic's spreads of panels, paged by the show's cuts."},
}

var _subs = null                 # the Subtitles node: words, clock and the eased cursor
var _layout: BookLayout = null
var _reflowed := false           # the last typeset was of the same text (a picture or the title changed)
var _source := ""                # what the layout was built from
var _title := ""                 # ...and the chapter title it was built with
var _rev := -1                   # Illustrations.revision it was built against
var _fallback_n := -1            # word count a caption-only layout was built from
var _textures := {}              # path -> Texture2D

var _map: Array = []             # subtitle word index -> layout word index (or -1)
var _match := WordMatch.new()         # where the voice's words are matched to on the page (its cursor, a split word's rest)
var _norms := PackedStringArray()     # every printed word, normalized, for the layout [member _norms_of]
var _norms_of: Object = null
var _lay_t := {}                 # layout word -> when it finished being spoken (show time)
var _lay_t0 := {}                # ...and when it began
var _char0 := PackedInt32Array() # layout word -> its first character's index in the text
var _voice_of := PackedInt32Array() # layout word -> its voice's place among the chapter's (Scheme.voice_hue)


## The pages, for a part that reads what has been laid out ([method _reading], [member _layout]).
func the_pages() -> Object:
	return self


## The bound book the pages are in (the part that answers `the_bound_book`): the cover's words go to it.
var bound: Object:
	get:
		if _bound == null and format != null:
			_bound = format.answerer("the_bound_book")
		return _bound
var _bound: Object = null

## The page drawn (the part that answers `the_page`): a sketch's ink is its, and a comic's panels.
var drawn: Object:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn
var _drawn: Object = null

## How the pages are seen, where that is told of each cut (the part that answers `the_framing`: a comic's).
var framing: Object:
	get:
		if _framing == null and format != null:
			_framing = format.answerer("the_framing")
		return _framing
var _framing: Object = null

## The pages paged by the show's cuts, where the row's layout is `panels` ([PanelLayout]); null for a typeset layout.
var panels: PanelLayout:
	get:
		if not _panels_asked:
			_panels_asked = true
			if String(setting("layout")) == "panels":
				_panels = PanelLayout.new()
		return _panels
var _panels: PanelLayout = null
var _panels_asked := false


## The part that answers book question [param q] (a notebook's, a pop-up book's: its method of that name), null where none does
## - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


func begin_session() -> void:
	super.begin_session()
	_reset_map()
	if panels != null:
		_close_panels()
		_turn(0)


## The session is over: the book let go, nothing opened (a cut at teardown would cast a panel through a Director already
## detached).
func release() -> void:
	super.release()
	_subs = null
	_reset_map()
	if panels != null:
		_close_panels()


## The page prints the words, so the karaoke overlay must not print them again (a comic's pages print none).
func bind_captions(subs) -> bool:
	super.bind_captions(subs)
	if panels != null:
		return false
	_subs = subs
	_source = ""
	_fallback_n = -1
	format.doc_forget()
	_reset_map()
	return true


func advance(_features, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if panels != null:
		if panels.advance(delta) and drawn != null:
			drawn.panels_turn_done()
		return
	_ensure_layout()
	if _layout != null:
		_extend_map()


# --- the panels ----------------------------------------------------------------

## A cut moves the reading to the next panel of the plan, or turns the leaf when the plan is read; the page drawn casts the panel
## owed and hands back the scene now read. Null for a typeset layout (its cuts are the Director's own).
func take_over(_outgoing: GhostScene) -> GhostScene:
	if panels == null or panels.spread == null:
		return null
	if panels.plan_done():
		_turn(panels.spread_i + 1)
	elif panels.spread_i >= 0:
		panels.step_on()
		if framing != null:
			framing.begin_shot(panels.read)
	return drawn.panel_read() if drawn != null else null


## A new book: nothing open, planned or turning, the page drawn letting its panels go and the framing put back.
func _close_panels() -> void:
	panels.feed = format.feed
	panels.reset()
	if drawn != null:
		drawn.panels_reset()
	if framing != null:
		framing.reset()


## The leaf turned to spread [param idx] (or the book opened on it): the page drawn casts the panel read and the framing takes the
## new spread's set-up.
func _turn(idx: int) -> void:
	panels.turn(idx, drawn)
	if drawn != null:
		drawn.panels_turned()
	if framing != null:
		framing.new_spread(panels.read)


func _reset_map() -> void:
	_map = []
	_match.reset(0)
	_lay_t = {}
	_lay_t0 = {}


# --- the text ------------------------------------------------------------------

## (Re)typeset when the document, the pictures or (with no document) the words change.
func _ensure_layout() -> void:
	if _layout != null and _fallback_n < 0 and _rev == Illustrations.revision and _subs != null and is_instance_valid(_subs) \
			and not format.doc_changed(_subs):
		return
	var src := ""
	var title := ""
	var words: Array = _subs.words if _subs != null and is_instance_valid(_subs) else []
	if _subs != null and is_instance_valid(_subs):
		var doc: Dictionary = _subs.document
		src = String(doc.get("source", ""))
		# The title and the book's name travel beside the text: in sync mode the text arrives without its
		# frontmatter.
		title = String(doc.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
		var bk := String(doc.get("book", ""))
		var au := String(doc.get("author", ""))
		var sub := String(doc.get("subtitle", ""))
		if sub.is_empty():
			sub = FrontMatter.field_of(src, "subtitle")
		bound._cover_sub = sub
		bound._set_cover(bk if not bk.is_empty() else FrontMatter.field_of(src, "book"),
			au if not au.is_empty() else FrontMatter.field_of(src, "author"))
	if src.is_empty() and not words.is_empty():
		# No manuscript, only words: a take without a book block (an older sidecar, the fishing voice).
		# Print what is spoken, a paragraph every few sentences, and reset as it grows (a live take only
		# appends).
		if words.size() == _fallback_n and _layout != null:
			src = _source
		elif _layout == null or words.size() - _fallback_n >= 40 or _layout.words.size() < 40:
			src = _words_to_source(words)
			_fallback_n = words.size()
		else:
			src = _source
	if _layout != null and src == _source and title == _title and _rev == Illustrations.revision:
		return
	_reflowed = _layout != null and src == _source
	if _rev != Illustrations.revision:
		_textures = {}              # a reroll is a new file; let the old pictures go
		_sketches = {}
	_source = src
	_rev = Illustrations.revision
	var lay := _make_layout()
	_title = title
	lay.build(src, _image_size, title)
	_layout = lay
	# Every word's first character as an index into the running text, so each letter has a hue of its own
	# that never depends on where a line or sentence breaks.
	_char0 = PackedInt32Array()
	_voice_of = PackedInt32Array()
	var c := 0
	var voices := {}
	for w in lay.words:
		_char0.append(c)
		c += String((w as Dictionary)["text"]).length() + 1
		var who := String((w as Dictionary).get("speaker", ""))
		if not voices.has(who):
			voices[who] = voices.size()
		_voice_of.append(int(voices[who]))
	_reset_map()
	print("ghost: book typeset - %d pages, %d words" % [lay.pages.size(), lay.words.size()])


## The layout its row names (`layout`), set up by the part that answers `book_typeset_in` (a notebook's hand).
func _make_layout() -> BookLayout:
	var lay: BookLayout
	var name := String(setting("layout"))
	match name:
		"print":
			lay = BookLayout.new()
		"hand":
			lay = NotebookLayout.new()
		"popup":
			lay = PopupLayout.new()
		_:
			push_error("BookPagesPart: \"%s\" is no typeset layout (print, hand, popup)" % name)
			lay = BookLayout.new()
	var by := _answer("book_typeset_in")
	if by != null:
		by.call("book_typeset_in", lay)
	return lay


static func _words_to_source(words: Array) -> String:
	var out := ""
	var last := -1
	var sentences := 0
	for w in words:
		var si := int((w as Dictionary).get("sentence", 0))
		if si != last and last >= 0:
			sentences += 1
			if sentences % 4 == 0:
				out += "\n\n"
		last = si
		out += String((w as Dictionary).get("text", "")) + " "
	return out


func _image_size(key: String) -> Vector2:
	# a sketch is laid out at the size of its ink, which is what is drawn
	var t := _sketch_texture_for(key) if String(Illustrations.entry(key).get("placement", "")) == "sketch" \
		else _texture_for(key)
	return Vector2(t.get_size()) if t != null else Vector2.ZERO


func _texture_for(key: String) -> Texture2D:
	if key.is_empty():
		return null
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_textures[path] = null
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_textures[path] = tex
	return tex


## [param key]'s picture as ink: white taken out, what is left drawn in the page's ink. A sketch is generated black on white
## (an image model draws that reliably, not transparency), so the page needs only the lines. Darkness becomes coverage, so a
## hatched gray is a lighter stroke. Cached per file and ink; shrunk first (a GDScript pass over every pixel; the page never
## shows it larger than half its width).
var _sketches := {}

func _sketch_texture_for(key: String) -> Texture2D:
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return null
	var ink: Color = drawn._ink
	var ck := "%s|%s" % [path, ink.to_html()]
	if _sketches.has(ck):
		return _sketches[ck]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_sketches[ck] = null
		return null
	_sketches[ck] = ink_texture(img, ink)
	return _sketches[ck]


## [param img] as ink of color [param ink] on transparency: white (>= 235) is paper, black
## (<= 60) is full ink, between is a lighter stroke. Static, so a test can hold it to that.
static func ink_texture(img: Image, ink: Color) -> ImageTexture:
	img = img.duplicate()
	var s := minf(1.0, 900.0 / float(maxi(img.get_width(), img.get_height())))
	if s < 1.0:
		img.resize(int(img.get_width() * s), int(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_L8)
	var lum := img.get_data()
	var out := PackedByteArray()
	out.resize(lum.size() * 4)
	var r := ink.r8
	var g := ink.g8
	var b := ink.b8
	for i in lum.size():
		out[i * 4] = r
		out[i * 4 + 1] = g
		out[i * 4 + 2] = b
		out[i * 4 + 3] = clampi((235 - int(lum[i])) * 255 / 175, 0, 255)
	var ink_img := Image.create_from_data(img.get_width(), img.get_height(), false,
		Image.FORMAT_RGBA8, out)
	# Cropped to the ink, with a hair of margin: the white border the model draws would otherwise make
	# every sketch look small in its space.
	var used := ink_img.get_used_rect()
	if used.size.x > 8 and used.size.y > 8:
		ink_img = ink_img.get_region(used.grow(6).intersection(Rect2i(Vector2i.ZERO, ink_img.get_size())))
	ink_img.generate_mipmaps()
	return ImageTexture.create_from_image(ink_img)


## Map the spoken words onto the printed ones, as far as they have arrived. Sequential with resync: both
## lists are the same text in the same order, so a match is normally the next printed word, and the
## window absorbs what voice and page spell differently (a numeral read as three words shows one display
## word, a dash-joined word may arrive in pieces). A spoken word matching nothing nearby is left unmapped.
func _extend_map() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var words: Array = _subs.words
	if words.size() < _map.size():
		_reset_map()                 # the take restarted in place
	if _norms_of != _layout:
		_norms_of = _layout
		_norms = PackedStringArray()
		for w in _layout.words:
			_norms.append(String((w as Dictionary)["norm"]))
	# A reading started mid-way (a scrub): match from where it starts, so the book opens at that spread.
	if _map.is_empty() and _match.j == 0:
		var sw: Variant = (_subs.document as Dictionary).get("start_words", PackedStringArray())
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty():
			_match.reset(TabletScript.find_run(_norms, sw))
	for i in range(_map.size(), words.size()):
		var got := _match.step(_layout.norm(String((words[i] as Dictionary).get("text", ""))), _norms)
		_map.append(got)
		if got >= 0:
			_lay_t[got] = float((words[i] as Dictionary).get("t1", 0.0))
			if not _lay_t0.has(got):
				_lay_t0[got] = float((words[i] as Dictionary).get("t0", 0.0))


## Where the reading is: `{sub, layout, frac, next, sentence, alpha}`, or empty before any.
func _reading() -> Dictionary:
	if _subs == null or not is_instance_valid(_subs) or _map.is_empty():
		return {}
	var c: float = _subs.cursor()
	var i := clampi(int(floor(c)), 0, _map.size() - 1)
	var li := int(_map[i])
	var k := i
	while li < 0 and k > 0:
		k -= 1
		li = int(_map[k])
	if li < 0:
		return {}
	var nxt := int(_map[i + 1]) if i + 1 < _map.size() else -1
	# A spoken word with no printed one leaves the last printed word fully lit (handing its progress on
	# would re-light that word from its first letter).
	var frac := clampf(c - float(i), 0.0, 1.0) if k == i else 1.0
	return {"sub": i, "layout": li, "frac": frac, "next": nxt,
		"sentence": int((_subs.words[i] as Dictionary).get("sentence", 0)),
		"alpha": clampf(float(_subs.presence), 0.0, 1.0)}
