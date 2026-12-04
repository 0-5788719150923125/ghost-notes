extends FormatPart
class_name BookPagesPart

## BookPagesPart - a reading's pages typeset from its document, and the voice followed across them: a part of every book's
## definition (data/formats/book.json, notebook.json, popup.json), before the bound book ([BoundBookPart]) and the page drawn
## ([BookPagePart]), which read what it has laid out through the format (`the_pages`).
##
## The chapter is typeset once per change into real pages by the layout its row names (`layout`: [BookLayout] print, [HandLayout]
## a hand on ruled paper, [PopupLayout] a pop-up book's scenes), the part that answers `book_typeset_in` setting the layout up
## first (a session's hand). The spoken words are matched onto the printed ones as they arrive ([WordMatch]): where the reading is
## ([method _reading]) and when each printed word was said. It shows the words itself, so the karaoke line is hidden ([method
## bind_captions] answers true).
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

var _subs = null                 # the Subtitles node: words, clock and the eased cursor
var _layout: BookLayout = null
var _reflowed := false           # the last typeset was of the same text (a picture or the title changed)
var _source := ""                # what the layout was built from
var _title := ""                 # ...and the chapter title it was built with
var _rev := -1                   # Illustrations.revision it was built against
var _retype := false             # the note set how its citations are printed: typeset again
var _fallback_n := -1            # word count a caption-only layout was built from
var _textures := {}              # path -> Texture2D
## Pictures read on a worker ([method _texture_for] with `wait` false, [method warm]): path -> `{box, task}`, the task writing
## its decoded image (mipmaps made) into its box; each lands as a texture where it is next asked for, a few a frame.
var _loading := {}
var _sizes := {}                 # path -> its picture's size as its header says it ([method _image_size])
var _landed_frame := -1
var _landed_n := 0
## How many decoded pictures become textures in one frame (each an upload to the graphics card).
const LAND_PER_FRAME := 3

var _map: Array = []             # subtitle word index -> layout word index (or -1)
var _match := WordMatch.new()         # where the voice's words are matched to on the page (its cursor, a split word's rest)
var _norms := PackedStringArray()     # every printed word, normalized, for the layout [member _norms_seen]
var _norms_seen: Object = null
var _seen := -1                       # how many spoken words were mapped ([method _extend_map]); -1 none yet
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

## The page drawn (the part that answers `the_page`): a sketch's ink is its.
var drawn: Object:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn
var _drawn: Object = null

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
	if _subs != null and is_instance_valid(_subs) and "lead" in _subs:
		_subs.lead = secs


func begin_session() -> void:
	super.begin_session()
	_reset_map()
	if laid_by != null:
		_layout = laid_by.call("book_layout")


## The session is over: the book let go.
func release() -> void:
	super.release()
	_lead(0.0)
	_subs = null
	_reset_map()
	for path in _loading:
		Workers.release(int((_loading[path] as Dictionary)["task"]))
	_loading = {}


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		for path in _loading:
			Workers.release(int((_loading[path] as Dictionary)["task"]))


## The page prints the words, so the karaoke overlay must not print them again (pages laid out by a part beside it print none).
func bind_captions(subs) -> bool:
	super.bind_captions(subs)
	if laid_by != null:
		return false
	_subs = subs
	_lead(float(setting("lead")))
	_source = ""
	_fallback_n = -1
	format.doc_forget()
	_reset_map()
	return true


func advance(_features, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if laid_by != null:
		return
	_ensure_layout()
	if _layout != null:
		_extend_map()


func _reset_map() -> void:
	_map = []
	_seen = -1
	_match.reset(0)
	_lay_t = {}
	_lay_t0 = {}


# --- the text ------------------------------------------------------------------

## (Re)typeset when the document, the pictures or (with no document) the words change.
func _ensure_layout() -> void:
	if _layout != null and _fallback_n < 0 and _rev == Illustrations.revision and _subs != null and is_instance_valid(_subs) \
			and not format.doc_changed(_subs) and not _retype:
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
		var said: Dictionary = bound.cover_words(doc)
		bound._cover_sub = String(said["subtitle"])
		bound._set_cover(String(said["title"]), String(said["author"]))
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
	if _layout != null and src == _source and title == _title and _rev == Illustrations.revision and not _retype:
		return
	_retype = false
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
	if String(Illustrations.entry(key).get("placement", "")) == "sketch":
		var st := _sketch_texture_for(key)
		return Vector2(st.get_size()) if st != null else Vector2.ZERO
	# ...a picture at its file's own size, read from its header: the layout never waits for every picture to be decoded
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return Vector2.ZERO
	if _textures.get(path) != null:
		return Vector2((_textures[path] as Texture2D).get_size())
	if _sizes.has(path):
		return _sizes[path]
	var size := ImageHeader.size_of(path)
	if size != Vector2i.ZERO:
		warm([key])
		_sizes[path] = Vector2(size)
		return _sizes[path]
	var t := _texture_for(key)
	return Vector2(t.get_size()) if t != null else Vector2.ZERO


## Picture [param key]'s texture, null for none, a cut-out's ground kept out of every size of it ([PictureMips]). With [param
## wait] false it is never read here: a picture not yet read is started on a worker and null comes back until it has landed (what
## is drawn each frame asks so, and draws it once it is there); with it true one not read yet is read now, one on its way waited
## for.
func _texture_for(key: String, wait := true) -> Texture2D:
	if key.is_empty():
		return null
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return null
	if not wait:
		_land_some()
	if _textures.has(path):
		return _textures[path]
	if _loading.has(path):
		var l: Dictionary = _loading[path]
		var done := WorkerThreadPool.is_task_completed(int(l["task"]))
		if not wait and (not done or not _may_land()):
			return null
		if done:
			WorkerThreadPool.wait_for_task_completion(int(l["task"]))
			_loading.erase(path)
			var got: Variant = (l["box"] as Dictionary).get("img")
			_textures[path] = ImageTexture.create_from_image(got) if got is Image else null
			return _textures[path]
		# ...one asked for now whose read is still queued behind others is read here, never waited for (the queue may be long);
		# its worker's read is let go when it lands
	elif not wait:
		_read_away(path)
		return null
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_textures[path] = null
		return null
	PictureMips.make(img)
	var tex := ImageTexture.create_from_image(img)
	_textures[path] = tex
	return tex


## Pictures [param keys] started on a worker where they are not read yet, so they are there before they are shown.
func warm(keys: Array) -> void:
	for k in keys:
		var path := Illustrations.path_for(String(k)) if not String(k).is_empty() else ""
		if not path.is_empty() and not _textures.has(path):
			_read_away(path)


func _read_away(path: String) -> void:
	if _loading.has(path):
		return
	var box := {}
	var task := WorkerThreadPool.add_task(func() -> void:
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			PictureMips.make(img)
			box["img"] = img, false, "a book's picture")
	_loading[path] = {"box": box, "task": task}


## Pictures read away and done become textures, a few a frame, whether or not they are asked for yet: a decoded picture is
## never held waiting for its spread.
func _land_some() -> void:
	if _loading.is_empty() or Engine.get_process_frames() == _landed_frame and _landed_n >= LAND_PER_FRAME:
		return
	for path in _loading.keys():
		var l: Dictionary = _loading[path]
		if not WorkerThreadPool.is_task_completed(int(l["task"])):
			continue
		if _textures.has(path):
			WorkerThreadPool.wait_for_task_completion(int(l["task"]))
			_loading.erase(path)           # read here meanwhile: the worker's copy is let go
			continue
		if not _may_land():
			return
		WorkerThreadPool.wait_for_task_completion(int(l["task"]))
		_loading.erase(path)
		var got: Variant = (l["box"] as Dictionary).get("img")
		_textures[path] = ImageTexture.create_from_image(got) if got is Image else null


## Whether another decoded picture may become a texture this frame ([constant LAND_PER_FRAME]).
func _may_land() -> bool:
	var f := Engine.get_process_frames()
	if f != _landed_frame:
		_landed_frame = f
		_landed_n = 0
	_landed_n += 1
	return _landed_n <= LAND_PER_FRAME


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


## [param img] as ink of color [param ink] on transparency, cropped to the ink ([method BookKit.ink_image]). Static, so a test can
## hold it to that.
static func ink_texture(img: Image, ink: Color) -> ImageTexture:
	var ink_img := BookKit.ink_image(img, ink)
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
	if words.size() == _seen:
		return                       # (nothing heard since)
	_seen = words.size()
	if _norms_seen != _layout:
		_norms_seen = _layout
		_norms = PackedStringArray()
		for w in _layout.words:
			_norms.append(String((w as Dictionary)["norm"]))
	# A reading started mid-way (a scrub): match from where it starts, so the book opens at that spread.
	if _map.is_empty() and _match.j == 0:
		var sw: Variant = (_subs.document as Dictionary).get("start_words", PackedStringArray())
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty():
			_match.reset(WordMatch.find_run(_norms, sw))
	for i in range(_map.size(), words.size()):
		var got := _match.step(_layout.norm(String((words[i] as Dictionary).get("text", ""))), _norms)
		_map.append(got)
		if got >= 0:
			_lay_t[got] = float((words[i] as Dictionary).get("t1", 0.0))
			if not _lay_t0.has(got):
				_lay_t0[got] = float((words[i] as Dictionary).get("t0", 0.0))


## Whether the reading began part way (a scrub, a play from a sentence): its document names the words it starts at, which a
## reading from the top never does ([method ReadingStream.start_words]).
func started_part_way() -> bool:
	if _subs == null or not is_instance_valid(_subs) or not (_subs.document is Dictionary):
		return false
	var sw: Variant = (_subs.document as Dictionary).get("start_words", PackedStringArray())
	return sw is PackedStringArray and not (sw as PackedStringArray).is_empty()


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
