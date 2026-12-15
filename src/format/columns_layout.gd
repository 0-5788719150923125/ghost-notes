extends BookLayout
class_name ColumnsLayout

## ColumnsLayout - a reference work set in columns: dense type in two columns, every verse numbered and begun on a line of its
## own, a chapter opened by its numeral two lines tall, a book by its name across the column, and over each page a running head
## (the book and chapter it opens in), its number at the outer corner and a rule under both. The pages' row `columns`
## ([BookPagesPart]); what a scripture, a statute book or a lexicon is set in.
##
## It typesets rows, never prose ([method build]'s source, a row a line, its fields a tab apart):
##
##   folio <n>                          the number its first page carries (its left page: an even number in a bound book)
##   inner <px>                         the margin its text block keeps at the spine (page px), a thick book's wider: the
##                                      binding takes more of its page ([method BoundSection.inner_margin]); none: BLOCK_INNER
##   marks 1                            each page of text carries a picture over all of it, `{marks, page}`, for the part
##                                      beside the pages to draw what is marked on it (`book_draw_image`)
##   verse <head> <chapter> <verse> <words>   one verse: the name its book is headed by, its numbers, its words as printed
##
## In a verse's words, those in [square brackets] are set in italics without the brackets and a `¶` is left out ([VerseText]).
## Each word of a verse is a word of the page, in order, and nothing else is ([member BookLayout.words]): the numbers, the heads
## and the names are labels. [member verse_word] says where each verse's words begin, in the order the rows came.
##
## Test: tests/format/columns_layout_unit.gd.

## The text block's margins (page px): the inner one faces the spine, and is the least a book's is (its rows may ask more).
## Between the two columns, [constant GUTTER].
const BLOCK_TOP := 132.0
const BLOCK_BOTTOM := 92.0
const BLOCK_INNER := 92.0
const BLOCK_OUTER := 70.0
const GUTTER := 38.0
## The body's size and how far apart its lines stand (of the size).
const TYPE_FS := 22
const TYPE_LEADING := 1.2
## A verse's number: its size, how far above the baseline it is raised (of the body's size), and the room after it.
const NUMBER_FS := 14
const NUMBER_RISE := 0.3
const NUMBER_ROOM := 5.0
## A verse's first line is set in this far.
const VERSE_INDENT := 10.0
## A chapter's numeral: its size and how many lines it stands beside.
const CHAPTER_FS := 54
const CHAPTER_LINES := 2
const CHAPTER_ROOM := 9.0
## A book's name over its first chapter: its size, and the lines left over and under it.
const BOOK_FS := 30
const BOOK_OVER := 1.2
const BOOK_UNDER := 0.6
## The running head: its baseline, its size, and how far under it the rule is drawn.
const HEAD_Y := 86.0
const HEAD_FS := 21
const HEAD_RULE := 16.0
## A line is spread to its column's width while its spaces grow no more than this many times.
const SPREAD_MOST := 4.0

## Where each verse's words begin ([member BookLayout.words]), in the order its rows came, and how many it has.
var verse_word := PackedInt32Array()
var verse_words := PackedInt32Array()
## How many columns the rows filled, the last by its share.
var columns_filled := 0.0

var _marked := false             # its pages carry a picture for what is marked on them
var _col := 0                    # the column being filled (0, 1)
var _heads := {}                 # page -> the head it opens under
var _folio := 2
var _inner := BLOCK_INNER        # the margin kept at the spine (page px)


func build(source: String, _image_size: Callable, title_override := "") -> void:
	pages = []
	words = []
	verse_word = PackedInt32Array()
	verse_words = PackedInt32Array()
	_heads = {}
	_folio = 2
	_inner = BLOCK_INNER
	_marked = false
	title = title_override
	body_fs = TYPE_FS
	_p = -1
	var last_book := ""
	var last_chapter := -1
	for row in source.split("\n", false):
		var f := row.split("\t")
		if f.size() >= 2 and f[0] == "folio":
			_folio = maxi(int(f[1]), 1)
		elif f.size() >= 2 and f[0] == "inner":
			_inner = clampf(float(f[1]), BLOCK_INNER, PAGE.x * 0.25)
		elif f.size() >= 2 and f[0] == "marks":
			_marked = int(f[1]) > 0
		elif f.size() >= 5 and f[0] == "verse":
			var chapter := int(f[2])
			if _p < 0:
				_page()
			if f[1] != last_book and chapter == 1 and int(f[3]) == 1:
				_book_name(f[1])
			_verse(f[1], chapter, int(f[3]), f[4], f[1] != last_book or chapter != last_chapter)
			last_book = f[1]
			last_chapter = chapter
	if _p < 0:
		_page()
	columns_filled = float(_p * 2 + _col) + clampf((_y - _top()) / (_bottom() - _top()), 0.0, 1.0)
	if pages.size() % 2 == 1:
		_blank_page()
	_head_pages()
	_index_words()


## How many words a full page of these rows holds, as they were set: 0 where none were.
func words_a_page() -> float:
	return float(words.size()) * 2.0 / columns_filled if columns_filled > 0.0 else 0.0


func column(p: int) -> Vector2:
	if _side(p) == 0:
		return Vector2(BLOCK_OUTER, PAGE.x - _inner)
	return Vector2(_inner, PAGE.x - BLOCK_OUTER)


func _top() -> float:
	return BLOCK_TOP


func _bottom() -> float:
	return PAGE.y - BLOCK_BOTTOM


func _lh(fs: int) -> float:
	return float(fs) * TYPE_LEADING


## How wide one column is, and where column [param c] of page [param p] begins.
func column_width() -> float:
	return (PAGE.x - _inner - BLOCK_OUTER - GUTTER) * 0.5


func column_left(p: int, c: int) -> float:
	return column(p).x + float(c) * (column_width() + GUTTER)


func _page() -> void:
	_new_page("text")
	_p = pages.size() - 1
	_col = 0
	_y = _top()


## The next column: the page's second, else the next page's first.
func _next_column() -> void:
	if _col == 0:
		_col = 1
		_y = _top()
	else:
		_page()


## Room for [param lines] lines in the column, a new one begun where it has not.
func _room(lines: float) -> void:
	if _y + _lh(TYPE_FS) * lines > _bottom() + 0.5:
		_next_column()


func _book_name(name: String) -> void:
	var lh := _lh(TYPE_FS)
	_room(BOOK_OVER + 1.6 + BOOK_UNDER + float(CHAPTER_LINES))
	if _y > _top():
		_y += lh * BOOK_OVER
	(pages[_p]["labels"] as Array).append({"text": name.to_upper(), "pos": Vector2(column_left(_p, _col), _y + float(BOOK_FS)),
		"fs": BOOK_FS, "emph": 0, "align_w": column_width(), "halign": HORIZONTAL_ALIGNMENT_CENTER, "tone": 0.95})
	_y += float(BOOK_FS) * 1.25 + lh * BOOK_UNDER


## How wide [param word] is in the text's type, measured once for every layout: a work says the same few thousand words over
## and over, and shaping each is most of what a section costs to set.
func _wide(word: String, emph: int) -> float:
	var key := word if emph == 0 else "\t" + word
	if not _widths.has(key):
		_widths[key] = measure(word, emph, TYPE_FS)
	return _widths[key]


static var _widths: Dictionary[String, float] = {}


## [param word] as it is matched ([method BookLayout.norm]), worked out once.
func _normed(word: String) -> String:
	if not _norms.has(word):
		_norms[word] = norm(word)
	return _norms[word]


static var _norms: Dictionary[String, String] = {}


## One verse set: its number (a chapter's first verse by the chapter's numeral, [param opens]), then its words, line by line.
func _verse(head: String, chapter: int, verse: int, text: String, opens: bool) -> void:
	var lh := _lh(TYPE_FS)
	var toks: Array[Dictionary] = []
	var italic := false
	for raw in VerseText.printed(text):
		var word := raw
		var em := italic
		if word.begins_with("["):
			em = true
			italic = true
			word = word.substr(1)
		if word.contains("]"):
			italic = false
			word = word.replace("]", "")
		if not word.is_empty():
			toks.append({"text": word, "emph": 1 if em else 0, "w": _wide(word, 1 if em else 0)})
	verse_word.append(words.size())
	verse_words.append(toks.size())
	if toks.is_empty():
		return
	_room(float(CHAPTER_LINES) if opens else 1.0)
	var sp := measure(" ", 0, TYPE_FS)
	var numeral := str(chapter) if opens else str(verse)
	var numeral_fs := CHAPTER_FS if opens else NUMBER_FS
	var lead := measure(numeral, 2, numeral_fs) + (CHAPTER_ROOM if opens else NUMBER_ROOM)
	var numbered := false
	var line := 0
	var i := 0
	while i < toks.size():
		if _y + lh > _bottom() + 0.5:
			_next_column()
		if not _heads.has(_p):
			_heads[_p] = "%s %d" % [head, chapter]
		var x0 := column_left(_p, _col)
		var inset := 0.0
		if opens and line < CHAPTER_LINES:
			inset = lead
		elif not opens and line == 0:
			inset = VERSE_INDENT + lead
		var width := column_width() - inset
		var j := i
		var used := 0.0
		while j < toks.size() and (j == i or used + sp + float(toks[j]["w"]) <= width):
			used += (sp if j > i else 0.0) + float(toks[j]["w"])
			j += 1
		var gap := sp
		if j < toks.size() and j - i > 1:
			gap = minf(sp + (width - used) / float(j - i - 1), sp * SPREAD_MOST)
		var base_y := _baseline(_y, lh)
		if not numbered:
			numbered = true
			var at := Vector2(x0, _y + float(CHAPTER_FS) * 0.86) if opens \
				else Vector2(x0 + VERSE_INDENT, base_y - float(TYPE_FS) * NUMBER_RISE)
			(pages[_p]["labels"] as Array).append({"text": numeral, "pos": at, "fs": numeral_fs, "emph": 2, "align_w": -1.0,
				"halign": HORIZONTAL_ALIGNMENT_LEFT, "tone": 0.92 if opens else 0.78})
		var x := x0 + inset
		for k in range(i, j):
			var t := toks[k]
			var w := float(t["w"])
			words.append({"page": _p, "text": String(t["text"]), "norm": _normed(String(t["text"])), "emph": int(t["emph"]),
				"fs": TYPE_FS, "base": Vector2(x, base_y), "speaker": "", "rect": Rect2(x, _y + lh * 0.08, w, lh * 0.86)})
			(pages[_p]["words"] as Array).append(words.size() - 1)
			x += w + gap
		_y += lh
		line += 1
		i = j


## Each page's running head, its number and the rule under them.
func _head_pages() -> void:
	var head := ""
	for p in pages.size():
		var pg: Dictionary = pages[p]
		pg["folio"] = _folio + p
		if String(pg["kind"]) != "text":
			continue
		head = String(_heads.get(p, head))
		var c := column(p)
		var labels: Array = pg["labels"]
		labels.append({"text": head.to_upper(), "pos": Vector2(c.x, HEAD_Y), "fs": HEAD_FS, "emph": 0, "align_w": c.y - c.x,
			"halign": HORIZONTAL_ALIGNMENT_CENTER, "tone": 0.85})
		labels.append({"text": str(_folio + p), "pos": Vector2(c.x, HEAD_Y), "fs": HEAD_FS, "emph": 0, "align_w": c.y - c.x,
			"halign": HORIZONTAL_ALIGNMENT_LEFT if _side(p) == 0 else HORIZONTAL_ALIGNMENT_RIGHT, "tone": 0.85})
		labels.append({"pos": Vector2(c.x, HEAD_Y + HEAD_RULE), "rule": c.y - c.x, "emph": 0, "tone": 0.55})
		if _marked:
			(pg["images"] as Array).append({"rect": Rect2(Vector2.ZERO, PAGE), "key": "", "prompt": "", "full": false,
				"marks": true, "page": p})
