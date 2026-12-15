extends FormatPart
class_name PassagesPart

## PassagesPart - a long text read from by reference: a work kept a verse a line ([VerseText], fetched once from its address and kept,
## [UrlCache]) lies open as a bound book, and the script says where it is opened, which of its words are read aloud, when a leaf
## is turned by hand and what is marked on its pages ([PassageMarks]). A part of a book's definition beside its pages, bound book
## and page drawn (data/formats/study.json), whose questions it answers - it names none of them:
##
##   - WHAT IS TYPESET (`book_text`, `book_typeset`): the pages round the passage open, in two columns ([ColumnsLayout]) - never
##     the whole work: the section of whole chapters the passage is in ([method section_of], `section_words`), numbered as the
##     pages they would be in the whole, their margin at the spine what a press asks of a book of that many pages ([method
##     BoundSection.inner_margin]).
##   - WHICH WORDS ARE THE PAGE'S (`book_printed`): the script's words are followed as they are heard ([WordMatch]); those inside
##     a reading are the printed words of their verse and light as they are said, the speaker's own are no word of the page.
##     A word read off the page is never a subtitle as well ([method read_off], [member Subtitles.on_page]).
##   - WHERE THE BOOK LIES OPEN (`book_spread_wanted`): at the passage last opened or the word last read, a leaf on or back
##     where the script turns one by hand. Opened at a passage far off, the leaves between go over ([LeafLeap], [member
##     OpenBook.leap]): its pages are typeset for the passage a frame after the pages open are kept as drawn.
##   - HOW THICK IT IS (`book_block`): the whole work's words over the words a page holds are its pages; its leaves, each `sheet`
##     thick on a page `page_width` wide, are the block - shared between the two sides by how far through the work it lies open.
##   - HOW CLOSE IT IS SEEN (`book_attention`, `book_place`): close on the words read and through the speaker's short asides
##     (`aside_words`), the whole desk while their own words run longer.
##   - WHAT IS TABBED (`tabs`): a flag at each page its script opens ([LeafTabs]), on the left page of the two open there,
##     stuck from the first frame, lying where its leaf does - left of the pages open, right of them, or going over with the
##     leaves.
##   - WHAT IS MARKED (`book_draw_image`, `book_page_state`): words the script marks are underlined from then on. Nothing else is
##     left on the paper: words read are lit as they are said, and the page is clean again after them.
##
## Where the script lies is a pure function of the words heard: a render draws what the live reading drew.
##
## FOR THE AGENTS WHO WRITE AN EPISODE IN ITS FORMAT it answers as a format's parts do ([method Format.answer]): the marks a
## passage may carry ([method reader_marks]), what its reader is told of them - with the words of every passage its planned work
## names, copied from the text ([method reader_rules], rules/table/study.md) - and what is wrong with a written passage's marks
## ([method reader_check]: a reference the text has not, words read that are not the passage's own).
##
## Test: tests/world/passages_unit.gd (the section, the rows, the block, what its reader is told).

const FIELDS := {
	"source": {"label": "Text from", "type": "text", "default": "",
		"blurb": "The web address the work is fetched from, once: a file a verse a line (`BOOK C:V words`), or a zip archive holding one."},
	"file": {"label": "File", "type": "text", "default": "",
		"blurb": "Where the address is an archive, the name of the file inside it (none: its largest)."},
	"books": {"label": "Books", "type": "map", "default": {}, "of": {"type": "text"},
		"blurb": "Each book's name by its code in the text (`MAR`: Mark): what a reference may call it and what its pages are headed."},
	"section_words": {"label": "Section", "type": "whole", "default": 4000,
		"blurb": "About how many words are typeset round the passage open: whole chapters, a book of fewer words whole."},
	"page_words": {"label": "Words a page", "type": "whole", "default": 700,
		"blurb": "How many words a page is reckoned to hold where its pages are numbered (the block's thickness is from the pages as typeset)."},
	"page_width": {"label": "Page width", "type": "meters", "default": 0.14,
		"blurb": "How wide one page of the real book is: what its leaves' thickness and a set beside it are measured against."},
	"aside_words": {"label": "Short aside", "type": "whole", "default": 40, "note": true, "range": [0, 200], "step": 5,
		"blurb": "The most words of the speaker's own, between two readings, that the camera stays close on the page through; past it, it pulls back to the whole desk until the next (0: for any)."},
	"sheet": {"label": "Leaf", "type": "number", "default": 0.05,
		"blurb": "How thick one leaf of its paper is, in millimeters (thin paper: 0.04 to 0.06)."},
	"italics": {"label": "Stress its italics", "type": "toggle", "default": true, "note": true,
		"blurb": "Words printed in italics on the page are stressed as they are read aloud, as your own italics are. In a King James Bible those are words its translators supplied, not words they meant to stress: turn it off for them read as plainly as the rest."},
	"tabs": {"label": "Page tabs", "type": "toggle", "default": true,
		"blurb": "A flag stuck at each page its script opens, on the left page of the two open there, its end out past the page's head from the first frame: on the left of the pages open for an earlier page, on the right for a later one."},
}

## The rules its reader is told ([Rules]).
const RULES := "table/study"
## The most of one passage a reader is handed (letters), and of all a passage's work names.
const TOLD_MOST := 2400
const TOLD_ALL_MOST := 9000
## The pen a word is underlined in.
const PEN := Color(0.1, 0.16, 0.5, 0.85)

## The bound book (what the part that answers `the_bound_book` shares).
var book: OpenBook
var _text: VerseText = null
var _names := {}
var _source := ""
var _file := ""
var _section_words := 0
var _folio_words := 0
var _sheet := 0.05
var _aside_words := 40
var _page_width := 0.14
var _doc := {}
var _script := ""
var _read: PassageMarks.Read = null
var _subs: Object = null
var _match := WordMatch.new()
var _said_at := PackedInt32Array()       # each word heard -> the script's word it is (-1: none)
var _reach := PackedInt32Array()         # ...the furthest script word heard by then
var _read_reach := PackedInt32Array()    # ...and the furthest of them read off the page
var _now := -1                           # the script word the voice has reached
var _read_now := -1                      # ...and the last read off the page by then
var _said := false                       # ...and whether the word the voice is in has been said to its end
var _heard_t0 := PackedFloat64Array()    # each word heard -> when it begins
var _heard_t1 := PackedFloat64Array()    # ...and ends
var _at := -1                            # the word heard the voice is in
var _from := -1                          # the script word a reading begun part way starts at ([method _started_at])
var _win := Vector2i(-1, -1)             # the verses typeset, first and last
var _open_at := -1                       # the verse the book's block is shared at: the passage open, once its pages are typeset
var _asked := 0                          # frames the pages open have been asked kept for a leap
var _tabs := LeafTabs.new()              # the flags on the pages its script opens
var _tabs_of: Array = []                 # ...the reading and the book they were made for
var _tabbed := true
var _rows := ""                          # ...as the layout's rows
var _lay: ColumnsLayout = null
var _page_words := 0.0                   # the words a page holds, as first typeset
var _sections := {}                      # a book's code -> its sections, each a Vector2i of verses
var _read_t0 := PackedFloat64Array()     # when each word read off the page begins, in the order heard
var _read_t1 := PackedFloat64Array()     # ...and ends
var _read_at := PackedInt32Array()       # ...and the script's word it is
var _task := -1
var _box := {}


func took_parts() -> void:
	book = format.asked("the_bound_book")
	if book != null:
		book.leap = LeafLeap.new()
	_take_settings()
	UrlCache.want(_source, _file)


func settings_changed() -> void:
	super.settings_changed()
	_take_settings()


## Its settings, read once: a frame reads these.
func _take_settings() -> void:
	_names = setting("books") if setting("books") is Dictionary else {}
	_source = String(setting("source"))
	_file = String(setting("file"))
	_section_words = int(setting("section_words"))
	_folio_words = int(setting("page_words"))
	_sheet = float(setting("sheet"))
	_aside_words = int(setting("aside_words"))
	_page_width = float(setting("page_width"))
	_tabbed = bool(setting("tabs"))
	_sections.clear()


func bind_captions(subs: Variant) -> bool:
	super.bind_captions(subs)
	_subs = subs as Object
	if _subs != null and "on_page" in _subs:
		_subs.set(&"on_page", read_off)
	_forget_heard()
	return false


## Whether word [param i] heard is read off the page: it is a verse's, or a word the script has not, heard between two that are.
func read_off(i: int) -> bool:
	if _read == null or i < 0:
		return false
	if i >= _said_at.size():
		_follow()        # (a word just heard, asked of before this frame's own advance)
	if i >= _said_at.size():
		return false
	var j := _reach[i]
	if j < 0 or _read.verse_of[j] < 0:
		return false
	return _said_at[i] >= 0 or (j + 1 < _read.verse_of.size() and _read.verse_of[j + 1] >= 0)


## The subtitles told that which words are the page's has changed.
func _recut() -> void:
	if _subs != null and is_instance_valid(_subs) and _subs.has_method(&"recut"):
		_subs.call(&"recut")


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	_doc = doc
	if changed.has("source") or _read == null:
		_script = String(doc.get("source", ""))
		_reread()
	_from = _started_at()


func release() -> void:
	super.release()
	_subs = null
	_tabs.clear()
	_tabs_of = []
	_let_go()


func _exit_tree() -> void:
	_let_go()


## The text being read let go, never waited for ([Workers.release]): what the worker read is held for the next to ask.
func _let_go() -> void:
	if _task >= 0:
		Workers.release(_task)
	_task = -1


func advance(_features: Variant, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	_take_text()
	if _text == null or _read == null:
		return
	_follow()
	_window()


# --- the tabs ---------------------------------------------------------------------------------

func after_advance(_delta: float) -> void:
	if book == null or book.node == null or _text == null or _read == null or not _tabbed:
		if not _tabs.tabs.is_empty():
			_tabs.clear()
			_tabs_of = []
		return
	if _tabs_of != [_read, book.node]:
		_tabs_of = [_read, book.node]
		_stick_tabs()
	_lay_tabs()


## A tab for every page the script opens, one where two passages are on one page (the pages reckoned as its pages are
## numbered, `page_words`): known from the script, so they are there before a word is said.
func _stick_tabs() -> void:
	var shares := PackedFloat32Array()
	var verses := PackedInt32Array()
	var pages := {}
	for e in _read.events:
		var page := int(float(_text.words_before[e.from]) / float(maxi(_folio_words, 1))) if e.from >= 0 else -1
		if e.verb != "open" or page < 0 or pages.has(page):
			continue
		pages[page] = true
		shares.append(float(_text.words_before[e.from]) / float(maxi(_text.words_total, 1)))
		verses.append(e.from)
	_tabs.stand(LeafTabs.plan(shares, verses, format.feed.session_seed() if format != null and format.feed != null else 0),
		book)


## Where each tab's leaf lies through the book this frame ([member LeafTabs.Tab.at]): as far as its page is through the work
## ([method OpenBook.stacks]) - a page of the pages typeset, as many pages from the spread open as the left page of its
## spread is, the leaf a tab is stuck on - and the tabs laid there.
func _lay_tabs() -> void:
	var block := book_block()
	var grows := maxf(block.x - book.stack_least * 2.0, 0.0)
	var open_at := book.stack_least + grows * block.y
	for tab in _tabs.tabs:
		var li := _printed(tab.key, 0)
		tab.on_leaf = false
		if li < 0:
			tab.at = book.stack_least + grows * tab.share
			continue
		var page := LeafTabs.stuck_on(_lay.word_page[li])
		tab.at = open_at + (float(page - book.spread * 2) - 0.5) * LeafTabs.PAGE
		tab.on_leaf = book.turn_t >= 0.0 and page == book.turn_to * 2
	_tabs.place(book, BookKit.PAGE_H * 0.5)


## The text, once it is fetched: read on a worker and taken as it lands; at once where pictures wait for what is built (a render,
## a test).
func _take_text() -> void:
	if _text != null:
		return
	if _task >= 0:
		if not WorkerThreadPool.is_task_completed(_task):
			return
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_took(_box.get("text") as VerseText)
		return
	var landed := UrlCache.has(_source, _file)
	if landed:
		_read_text()


## The fetched text read: on a worker, or at once where pictures wait for what is built.
func _read_text() -> void:
	var path := UrlCache.path_of(_source, _file)
	if ShowFeed.render_waits():
		_took(VerseText.held(path))
		return
	_box = {}
	_task = WorkerThreadPool.add_task(_read_away.bind(path, _box), false, "read a text")


## A worker's: the text at [param path] read into [param into].
static func _read_away(path: String, into: Dictionary) -> void:
	into["text"] = VerseText.held(path)


func _took(text: VerseText) -> void:
	if text == null or text.is_empty():
		return
	_text = text
	_sections.clear()
	_reread()


## A text put in its hands: a test's, in place of the one its address names.
func take_text(text: VerseText) -> void:
	_took(text)


## The script read again against the text, and the words heard followed from the first.
func _reread() -> void:
	_read = PassageMarks.read(_script, _text, _names) if _text != null else null
	_from = _started_at()
	_forget_heard()


func _forget_heard() -> void:
	_said_at = PackedInt32Array()
	_reach = PackedInt32Array()
	_read_reach = PackedInt32Array()
	_match.reset(0)
	_now = -1
	_read_now = -1
	_read_t0 = PackedFloat64Array()
	_read_t1 = PackedFloat64Array()
	_read_at = PackedInt32Array()
	_heard_t0 = PackedFloat64Array()
	_heard_t1 = PackedFloat64Array()
	_at = -1
	_recut()


## The words heard followed onto the script's as far as they have come, and where the voice is among them.
func _follow() -> void:
	var words := heard_words(_subs)
	if words.size() < _said_at.size():
		_forget_heard()
	# (a reading begun part way: followed from the words it starts at)
	var from := _from if _said_at.is_empty() else -1
	if from >= 0 and not words.is_empty():
		_match.reset(from)
	var landed := words.size() - _said_at.size()
	if landed > 0:
		_follow_on(words)
	_now = -1
	_read_now = -1
	_said = false
	_at = -1
	if _said_at.is_empty() and from > 0:
		# ...and before its first word is heard the book lies where it starts, never back at the script's first passage
		_now = from - 1
		_said = true
		for k in range(_now, -1, -1):
			if _read.verse_of[k] >= 0:
				_read_now = k
				break
	if _said_at.is_empty() or _subs == null or not is_instance_valid(_subs) or not _subs.has_method(&"cursor"):
		return
	var at := clampi(int(floor(float(_subs.call(&"cursor")))), 0, _said_at.size() - 1)
	_at = at
	_now = _reach[at]
	_read_now = _read_reach[at]
	_said = heard_now(_subs, 0.0) >= _heard_t1[at]


## The script word a reading begun part way starts at (the document's `start_words`, the nearest such run to its `start_index`),
## -1 for one from the top or whose words the script has not.
func _started_at() -> int:
	var sw: Variant = _doc.get("start_words", PackedStringArray())
	if _read == null or not (sw is PackedStringArray) or (sw as PackedStringArray).is_empty():
		return -1
	return WordMatch.find_run(_read.spoken, sw, int(_doc.get("start_index", -1)))


## The words heard since the last followed, each onto the script's word it is.
func _follow_on(words: Array) -> void:
	for i in range(_said_at.size(), words.size()):
		var got := _match.step(PassageMarks.norm(String((words[i] as Dictionary).get("text", ""))), _read.spoken)
		_said_at.append(got)
		_heard_t0.append(float((words[i] as Dictionary).get("t0", 0.0)))
		_heard_t1.append(float((words[i] as Dictionary).get("t1", 0.0)))
		_reach.append(maxi(got, _reach[i - 1] if i > 0 else -1))
		var was := _read_reach[i - 1] if i > 0 else -1
		_read_reach.append(got if got >= 0 and _read.verse_of[got] >= 0 and got > was else was)
		if got >= 0 and _read.verse_of[got] >= 0:
			_read_t0.append(float((words[i] as Dictionary).get("t0", 0.0)))
			_read_t1.append(float((words[i] as Dictionary).get("t1", 0.0)))
			_read_at.append(got)
	_recut()


## Whether a mark with [param at] words said before it has been reached: as the word before it is said - and where that word is
## read off the page, only once it has been said. THE BOOK NEVER LEAVES A PASSAGE WHILE ITS LAST WORD IS BEING READ.
func _reached(at: int) -> bool:
	if at <= _now:
		return true
	return at == _now + 1 and (_said or _now < 0 or _read.verse_of[_now] < 0)


## How long before the words after it a passage is opened (seconds): what the leaves between take to go over ([LeafLeap]).
const OPEN_LEAD := 2.0


## Whether a passage opened with [param at] words said before it is opened ahead of them: the word after it is heard within
## [constant OPEN_LEAD], and no word before it is still to be read off the page. From the words handed so far: a voice heard
## only as it speaks opens it as the word before is said ([method _reached]).
func _opens_ahead(at: int) -> bool:
	if _at < 0 or (_now >= 0 and not _said and _read.verse_of[_now] >= 0):
		return false
	var now := heard_now(_subs, 0.0)
	for k in range(_at + 1, _said_at.size()):
		if _heard_t0[k] - now > OPEN_LEAD:
			return false
		var j := _said_at[k]
		if j >= at:
			return true
		if j >= 0 and _read.verse_of[j] >= 0:
			return false
	return false


## Where the book lies open: `[verse, word, script word]` - the passage last opened ([method _opens_ahead]) or read from by
## now, or the word last read where that is later; the script's first passage before any; [] where it names none.
func _focus() -> Array:
	var out: Array = []
	for e in _read.events:
		var verb := e.verb
		if verb != "open" and verb != "read":
			continue
		var here := _reached(e.at) or (verb == "open" and _opens_ahead(e.at))
		if here or out.is_empty():
			out = [e.from, 0, e.at]
		if not here:
			break
	if _read_now >= 0 and (out.is_empty() or _read_now >= int(out[2])):
		out = [_read.verse_of[_read_now], _read.word_of[_read_now], _read_now]
	return out


## The pages typeset: the section the open passage is in, its rows made again only where it is another.
func _window() -> void:
	var focus := _focus()
	if focus.is_empty():
		return
	var sec := section_of(int(focus[0]))
	if sec == _win:
		_open_at = int(focus[0])
		return
	if _leaps_first():
		return
	_asked = 0
	_open_at = int(focus[0])
	_win = sec
	_rows = rows_of(_text, _names, sec, _folio_words,
		BoundSection.inner_margin(pages_of(_text.words_total, float(_folio_words)), _page_width) * BookLayout.PAGE.x)


## Whether another section's pages wait to be typeset: for a leaf still turning or a leap under way, and a frame for the
## pages open to be kept as drawn, so the leaves between go over them ([LeafLeap]). Never where the book has no leap to make
## (it is shut, nothing is typeset yet), nor past [constant ASKED_MOST] frames unanswered.
func _leaps_first() -> bool:
	var leap := book.leap if book != null else null
	if leap == null or _win.x < 0 or _lay == null or book.open < 1.0 or leap.held or _asked >= ASKED_MOST:
		return false
	if leap.running() or leap.fanning or book.turn_t >= 0.0:
		return true
	_asked += 1
	leap.asked = true
	var now := heard_now(_subs, 0.0)
	var k := _read_t0.bsearch(now, false)
	leap.within = _read_t0[k] - now if k < _read_t0.size() else INF
	return true


const ASKED_MOST := 4


## The section verse [param v] is typeset in: whole chapters of its book, cut from the book's first into runs of about
## `section_words` words - the same sections whatever passage asks, so a page is the same page each time it is opened.
func section_of(v: int) -> Vector2i:
	var code := _text.books[_text.book_of[v]]
	if not _sections.has(code):
		_sections[code] = sections_of(_text, _text.book_span(v), _section_words)
	for s: Vector2i in _sections[code]:
		if v >= s.x and v <= s.y:
			return s
	return _text.chapter_span(v)


## Book [param span] of [param text] cut into sections of whole chapters, each about [param most] words: a last one under half
## that joins the one before.
static func sections_of(text: VerseText, span: Vector2i, most: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var from := span.x
	var v := span.x
	while v <= span.y:
		var ch := text.chapter_span(v)
		var words := (text.words_before[ch.y + 1] if ch.y + 1 < text.lines.size() else text.words_total) - text.words_before[from]
		if words >= most or ch.y >= span.y:
			out.append(Vector2i(from, ch.y))
			from = ch.y + 1
		v = ch.y + 1
	if out.size() > 1:
		var last := out[out.size() - 1]
		var n := (text.words_before[last.y + 1] if last.y + 1 < text.lines.size() else text.words_total) \
			- text.words_before[last.x]
		if n * 2 < most:
			out.remove_at(out.size() - 1)
			out[out.size() - 1] = Vector2i(out[out.size() - 1].x, last.y)
	return out


## Verses [param span] of [param text] as [ColumnsLayout]'s rows: the number their first page carries (a left page's, by the
## words before them at [param page_words] a page), the margin its pages keep at the spine where [param inner] says one (page
## px: what a press asks of a book of its page count), that its pages are marked, then each verse under its book's name.
static func rows_of(text: VerseText, names: Dictionary, span: Vector2i, page_words: int, inner := 0.0) -> String:
	var before := int(float(text.words_before[span.x]) / float(maxi(page_words, 1)))
	var out := PackedStringArray(["folio\t%d" % (2 + 2 * int(before / 2.0)), "marks\t1"])
	if inner > 0.0:
		out.append("inner\t%d" % roundi(inner))
	for v in range(span.x, span.y + 1):
		var code := text.books[text.book_of[v]]
		out.append("verse\t%s\t%d\t%d\t%s" % [String(names.get(code, code)), text.chapter_of[v], text.verse_of[v],
			text.lines[v].replace("\t", " ")])
	return "\n".join(out)


# --- what the book's parts ask --------------------------------------------------------------

## The rows its pages are typeset from, "" until the text is here and the script names a passage.
func book_text() -> String:
	return _rows


## The pages as they were typeset from its rows.
func book_typeset(lay: BookLayout) -> void:
	_lay = lay as ColumnsLayout
	# (measured once: a block that changed its thickness with the section typeset would be seen to)
	if _lay != null and _page_words <= 0.0 and _lay.words_a_page() > 0.0:
		_page_words = _lay.words_a_page()
	# (other pages lie in the book now: it lies open at its passage, no leaf of the pages before left turning - the bound book
	# takes the leaves between over to it where it may)
	if book != null and _lay != null:
		book.turn_t = -1.0
		book.turning_back = false
		book.spread = clampi(book_spread_wanted(0), 0, maxi(_lay.spreads() - 1, 0))


## The printed word that word [param i] heard is, -1 where it is the speaker's own or its verse is not on the pages typeset.
func book_printed(i: int, _word: Dictionary) -> int:
	if _read == null or _lay == null:
		return -1
	if i >= _said_at.size():
		_follow()
	var j := _said_at[i] if i < _said_at.size() else -1
	return _printed(_read.verse_of[j], _read.word_of[j]) if j >= 0 else -1


## Word [param k] of verse [param v] among the words typeset, -1 where it is not.
func _printed(v: int, k: int) -> int:
	if _lay == null or v < _win.x or v > _win.y or v - _win.x >= _lay.verse_word.size() or k < 0 \
			or k >= _lay.verse_words[v - _win.x]:
		return -1
	return _lay.verse_word[v - _win.x] + k


## The spread the book lies open at: the open passage's, a leaf on or back where the script has turned one since; the bound
## book's own [param want] where it turns a moment early for the next word read.
func book_spread_wanted(want: int) -> int:
	if _read == null or _lay == null:
		return want
	var focus := _focus()
	var li := _printed(int(focus[0]), int(focus[1])) if not focus.is_empty() else -1
	if li < 0:
		return want
	var mine := _lay.word_page[li] / 2
	var turned := 0
	for e in _read.events:
		if e.verb == "turn" and e.at > int(focus[2]) and _reached(e.at):
			turned += e.by
	if turned == 0 and want == mine + 1 and _read_now == int(focus[2]):
		return want
	return clampi(mine + turned, 0, maxi(_lay.spreads() - 1, 0))


## How long before a reading the framing comes in to the page, how long after one it stays, and how long it takes either way.
const LOOK_AHEAD := 2.0
const LOOK_HELD := 3.5
const LOOK_EASE := 2.5


## How close the framing may come to the page now ([method Format.asked] `book_attention`), 0 the whole desk to 1 the words read
## ([method attention]): in for a reading, out as the speaker's own words run long or a leaf is about to turn. THE CAMERA HOLDS
## THROUGH A SHORT ASIDE ([method _aside_end]) while the book lies where it was last read or where it is read next.
func book_attention() -> float:
	if _read == null or _lay == null or book == null:
		return 0.0
	if book.leap != null and book.leap.busy():
		return 0.0                  # leaves going over: the whole book is the subject
	var now := heard_now(_subs, 0.0)
	var k := _read_t0.bsearch(now, false)
	var here := _read_now >= 0 and _shown(_read_now)
	var since := maxf(now - _read_t1[k - 1], 0.0) if k > 0 and here else INF
	var until := _read_t0[k] - now if k < _read_t0.size() and _shown(_read_at[k]) else INF
	# the next word read past a leaf: it lifts for it a turn's lead before - and the leaves go over to a passage opened elsewhere
	var lead := float(format.asked("book_turn_lead", [], BookKit.TURN_LEAD)) if format != null else BookKit.TURN_LEAD
	var leaves := INF
	while k < _read_t0.size() and _read_t0[k] - now < lead + LOOK_EASE:
		if not _shown(_read_at[k]) and _printed(_read.verse_of[_read_at[k]], _read.word_of[_read_at[k]]) >= 0:
			leaves = _read_t0[k] - lead - now
			break
		k += 1
	leaves = minf(leaves, _open_due(now))
	var next := _aside_end(_read, _read_now, _aside_words) if _read_now >= 0 else -1
	return attention(since, until, next >= 0 and (here or (next < _read.verse_of.size() and _shown(next))), leaves)


## How long before the leaves go over the framing is out to the whole book (seconds): what a lazy camera takes to follow it.
const OUT_AHEAD := 1.0


## How long until the framing is out for the leaves going over to the next passage opened elsewhere (seconds from [param now],
## INF where none is known to come within the time it takes to pull out): [constant OUT_AHEAD] before they go, [constant
## OPEN_LEAD] before the word after its mark - from the words handed so far.
func _open_due(now: float) -> float:
	var next: PassageMarks.Event = null
	for e in _read.events:
		if e.verb == "open" and e.at > _now and not _reached(e.at):
			next = e
			break
	if next == null or next.from < 0:
		return INF
	var li := _printed(next.from, 0)
	if li >= 0 and _lay.word_page[li] / 2 == book.spread:
		return INF
	for k in range(maxi(_at + 1, 0), _said_at.size()):
		var due := _heard_t0[k] - OPEN_LEAD - OUT_AHEAD - now
		if due > LOOK_EASE:
			return INF
		if _said_at[k] >= next.at:
			return maxf(due, 0.0)
	return INF


## [method book_attention] from how long ago a word on these pages was last read ([param since]), how long until the next is
## ([param until]), whether what is said between is short enough to hold through ([param held]), and how long until a leaf lifts
## for the words read next ([param leaves]) - seconds, INF for none. Pure.
static func attention(since: float, until: float, held: bool, leaves := INF) -> float:
	var near := 1.0 if held else maxf(1.0 - smoothstep(LOOK_HELD, LOOK_HELD + LOOK_EASE, since),
		1.0 - smoothstep(LOOK_AHEAD, LOOK_AHEAD + LOOK_EASE, until))
	return near * (smoothstep(0.0, LOOK_EASE, leaves) if leaves < INF else 1.0)


## Where what the speaker says of their own after script word [param last] of [param read], read off the page, ends: the next
## word read, or the script's end (its count of words); -1 where that is more than [param most] words. From the script, so a
## voice still streaming holds as a finished take.
static func _aside_end(read: PassageMarks.Read, last: int, most: int) -> int:
	var size := read.verse_of.size()
	for i in range(last + 1, mini(last + most + 2, size)):
		if read.verse_of[i] >= 0:
			return i
	return size if size - last - 1 <= most else -1


## Whether script word [param j], read off the page, is printed on the spread that lies open.
func _shown(j: int) -> bool:
	var li := _printed(_read.verse_of[j], _read.word_of[j])
	return li >= 0 and _lay.word_page[li] / 2 == book.spread


## The printed word the book lies open at (-1 for none typeset): what the framing looks at before a word of these pages is heard.
func book_place() -> int:
	var focus := _focus() if _read != null else []
	return _printed(int(focus[0]), int(focus[1])) if not focus.is_empty() else -1


## The book's block: how thick all its leaves are together (the book's units: a page is 1 wide) and how far through the work it
## lies open (0 to 1). ZERO until the text is here.
func book_block() -> Vector2:
	if _text == null or _text.words_total <= 0:
		return Vector2.ZERO
	var through := 0.5
	if _open_at >= 0 and _open_at < _text.words_before.size():
		through = float(_text.words_before[_open_at]) / float(_text.words_total)
	return Vector2(thickness(_text.words_total, _page_words if _page_words > 0.0 else float(_folio_words), _sheet, _page_width),
		through)


## How thick a book of [param words] words is, [param page_words] to a page, each leaf [param sheet_mm] thick, on pages
## [param page_m] wide - in page widths. And how many pages that is ([method pages_of]).
static func thickness(words: int, page_words: float, sheet_mm: float, page_m: float) -> float:
	return BoundSection.block_thick(pages_of(words, page_words), sheet_mm, page_m)


static func pages_of(words: int, page_words: float) -> int:
	return int(ceil(float(words) / maxf(page_words, 1.0)))


## What page [param page]'s picture depends on beyond its words: the section typeset and how many of the script's marks show.
func book_page_state(_page: int) -> String:
	var shown := 0
	if _read != null:
		for e in _read.events:
			if e.verb == "mark" and _reached(e.at):
				shown += 1
	return "%d|%d" % [_win.x, shown]


## A page's marks drawn over its words ([param im]: the picture [ColumnsLayout] lays over a marked page): the words marked
## underlined, each from the moment the script reaches its mark.
func book_draw_image(ci: CanvasItem, im: Dictionary) -> void:
	if not im.has("marks") or _read == null or _lay == null:
		return
	var page := int(im.get("page", -1))
	for e in _read.events:
		if e.verb == "mark" and _reached(e.at):
			var vs := e.verses
			var ws := e.words
			for r in _lines_of(page, vs.x, ws.x, vs.y, ws.y):
				ci.draw_line(Vector2(r.position.x, r.end.y - 2.0), Vector2(r.end.x, r.end.y - 2.0), PEN, 2.0, true)


## The lines of page [param page] that the words from word [param k0] of verse [param v0] to word [param k1] of verse [param v1]
## stand on (-1: the verse's last), each the box round those words on it.
func _lines_of(page: int, v0: int, k0: int, v1: int, k1: int) -> Array[Rect2]:
	var out: Array[Rect2] = []
	var line := Rect2()
	for v in range(maxi(v0, _win.x), mini(v1, _win.y) + 1):
		var row := v - _win.x
		if row >= _lay.verse_word.size():
			break
		var last := _lay.verse_words[row] - 1
		for k in range(k0 if v == v0 else 0, (mini(k1, last) if v == v1 and k1 >= 0 else last) + 1):
			var w: Dictionary = _lay.words[_lay.verse_word[row] + k]
			if int(w["page"]) != page:
				continue
			var r: Rect2 = w["rect"]
			if line.size.x > 0.0 and absf(r.position.y - line.position.y) < 1.0 and r.position.x >= line.position.x:
				line = line.merge(r)
			else:
				if line.size.x > 0.0:
					out.append(line)
				line = r
	if line.size.x > 0.0:
		out.append(line)
	return out


# --- what the agents who write an episode are told ------------------------------------------------

## What format [param key]'s definition tells this part, over its rows' defaults.
static func _told(key: String) -> Dictionary:
	var out := {}
	for f: String in FIELDS:
		out[f] = (FIELDS[f] as Dictionary)["default"]
	out.merge(Format.part_settings(key, "passages"), true)
	return out


## The text format [param key] reads from, as kept: one with no verses while it is not fetched yet (and the fetch is begun).
static func text_of(key: String) -> VerseText:
	var told := _told(key)
	var url := String(told["source"])
	var member := String(told["file"])
	if not UrlCache.has(url, member):
		UrlCache.want(url, member)
		return VerseText.parse("")
	return VerseText.held(UrlCache.path_of(url, member))


## [param text] as format [param key] has its voice read it: the words printed in italics on the page it reads from written so
## (`*was*`), unless the note ([param doc] `parts`) says not to (`italics`). Only the books its readings name are read of the
## work, and nothing is changed while the work is not fetched.
static func voiced(key: String, text: String, doc: Dictionary = {}) -> String:
	var told := _told(key)
	var parts: Dictionary = doc.get("parts", {}) if doc.get("parts") is Dictionary else {}
	var mine: Dictionary = parts.get("passages", {}) if parts.get("passages") is Dictionary else {}
	var url := String(told["source"])
	var member := String(told["file"])
	if not bool(mine.get("italics", told["italics"])) or not PassageMarks.marked(text):
		return text
	if not UrlCache.has(url, member):
		UrlCache.want(url, member)
		return text
	return leaned(text, UrlCache.path_of(url, member), told["books"] if told["books"] is Dictionary else {})


## What the reading of [param text] leans on that its words do not say, for a take to be told apart by: the page's italics, where
## they change it.
static func leans(key: String, text: String, doc: Dictionary = {}) -> Array:
	var said := voiced(key, text, doc)
	return ["page italics", said.sha256_text().left(16)] if said != text else []


## [param text] with the words it reads that are in italics in the work at [param path] written so ([method PassageMarks.leaned]),
## the last one asked held: a reading is asked for many times as it stands.
static func leaned(text: String, path: String, names: Dictionary) -> String:
	var of := [text, path, names]
	_leaned_lock.lock()
	var held: String = _leaned if of == _leaned_of else ""
	_leaned_lock.unlock()
	if not held.is_empty():
		return held
	var work := VerseText.of_books(path, PassageMarks.books_read(text, names)) if not names.is_empty() else VerseText.held(path)
	var got := PassageMarks.read(text, work, names)
	var out := PassageMarks.leaned(text, got, PassageMarks.italics(got, work))
	_leaned_lock.lock()
	_leaned_of = of
	_leaned = out
	_leaned_lock.unlock()
	return out

static var _leaned_lock := Mutex.new()
static var _leaned_of: Array = []
static var _leaned := ""


## The marks a reader may write in its passages in format [param key] ([constant PassageMarks.EITHER]).
static func reader_marks(_key: String) -> String:
	return PassageMarks.EITHER


## What format [param key]'s reader is told of its marks ([constant RULES]), and, from [param told] (its passage's planned
## `work`, and `before`, the work planned ahead of it, where a verse written with no book finds its book), the words of every
## passage that work names, copied from the text. With nothing planned the words are the same whatever is fetched: they are
## every episode's fingerprint.
static func reader_rules(key: String, told: Dictionary = {}) -> String:
	var mine := _told(key)
	var planned := String(told.get("work", "")).strip_edges()
	return rules_with(mine["books"] if mine["books"] is Dictionary else {}, planned,
		text_of(key) if not planned.is_empty() else null, String(told.get("before", "")))


## [method reader_rules] for a work whose books are named [param names], its passage's work [param planned] after [param
## before], read from [param text] (null: nothing copied).
static func rules_with(names: Dictionary, planned: String, text: VerseText, before := "") -> String:
	var passages: Array[Dictionary] = []
	var all := 0
	for ref in PassageMarks.references_in(planned, text, names, before) if text != null else PackedStringArray():
		var span := text.find(ref, names)
		var words := text.said(span.x, span.y)
		var cut := words.length() > TOLD_MOST or all + words.length() > TOLD_ALL_MOST
		if cut:
			words = words.left(maxi(mini(TOLD_MOST, TOLD_ALL_MOST - all), 0))
		all += words.length()
		passages.append({"ref": ref, "words": words, "cut": cut})
	return Rules.say(RULES + ".reader", {"books": ", ".join(PackedStringArray(names.values())), "has_books": not names.is_empty(),
		"work": not planned.is_empty(), "planned": planned, "passages": passages, "has_passages": not passages.is_empty()})


## What is wrong with the marks of passage [param text] in format [param key], "" for nothing ([member PassageMarks.Read.faults]).
static func reader_check(key: String, text: String, _told_of: Dictionary = {}) -> String:
	if not PassageMarks.marked(text):
		return ""
	var mine := _told(key)
	return "; ".join(PassageMarks.read(text, text_of(key), mine["books"] if mine["books"] is Dictionary else {}).faults)
