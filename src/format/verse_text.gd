extends RefCounted
class_name VerseText

## VerseText - a text kept a verse a line, read whole and asked by reference: a scripture, a statute book, any work whose parts
## are numbered. Each line is `BOOK C:V words` - the book's code, its chapter and verse, a space, the verse as printed; a line of
## any other shape is passed over. Within a verse, words in [square brackets] are the translators' own (printed in italics) and a
## `¶` opens a paragraph: both are kept as written and left out of what is said ([method said]).
##
## A reference names a book by its code or by a name the caller gives for it ([param names], `{code: name}`: "Mark", "1 Samuel";
## a plural name is found by its singular too), then a chapter (`Mark 11`), a verse (`Mark 11:13`), a run of verses (`Mark
## 11:12-14`, `Mark 11:20-12:3`) or of chapters (`Mark 11-12`); in a book of one chapter a number alone is a verse ([method
## find]).
##
## Use: [method held] for the file at a path (read once, shared: never changed), [method parse] for a text in hand. It counts
## its words as they would be printed ([member words_before], [member words_total]): how far through the work a verse lies, and
## how many pages the whole takes at so many words a page.
##
## Test: tests/format/verse_text_unit.gd.

## A reference's shape: the book, a chapter, a verse, and the end of a run (a chapter and a verse, or the one number).
const REF := "^\\s*(.+?)\\s+(\\d+)(?:\\s*:\\s*(\\d+))?(?:\\s*-\\s*(?:(\\d+)\\s*:\\s*)?(\\d+))?\\s*$"

## Each book's code, in the order the text has them.
var books := PackedStringArray()
## Every verse, in order: its book's place in [member books], its chapter, its verse, and its words as written.
var book_of := PackedInt32Array()
var chapter_of := PackedInt32Array()
var verse_of := PackedInt32Array()
var lines := PackedStringArray()
## How many printed words stand before each verse, and how many the whole text has.
var words_before := PackedInt32Array()
var words_total := 0
## How many letters and spaces the whole text prints.
var chars_total := 0
var _at := {}                    # "CODE c:v" -> its verse
var _chapters := {}              # "CODE c" -> Vector2i(its first verse, its last)
var _book_span := {}             # code -> Vector2i(its first verse, its last)
var _ref_rx := RegEx.create_from_string(REF)


## The text at [param path] read ([method parse]) once and held while the file stands as it is; one with no verses where there is
## no such file. What it hands back is shared: read it, never change it.
static func held(path: String) -> VerseText:
	return Files.held(path, _read) as VerseText


static func _read(path: String) -> VerseText:
	return parse(FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else "")


## [param text] read a verse a line.
static func parse(text: String) -> VerseText:
	var out := VerseText.new()
	var book := ""
	var book_i := -1
	for raw in text.split("\n", false):
		var line := raw.strip_edges().trim_prefix("﻿")
		var a := line.find(" ")
		var b := line.find(" ", a + 1) if a > 0 else -1
		if b < 0:
			continue
		var cv := line.substr(a + 1, b - a - 1)
		var colon := cv.find(":")
		if colon <= 0 or not cv.left(colon).is_valid_int() or not cv.substr(colon + 1).is_valid_int():
			continue
		var code := line.left(a)
		if code != book:
			book = code
			book_i = out.books.find(code)
			if book_i < 0:
				book_i = out.books.size()
				out.books.append(code)
		var i := out.lines.size()
		var c := int(cv.left(colon))
		var v := int(cv.substr(colon + 1))
		var words := line.substr(b + 1).strip_edges()
		out.book_of.append(book_i)
		out.chapter_of.append(c)
		out.verse_of.append(v)
		out.lines.append(words)
		out.words_before.append(out.words_total)
		out.words_total += printed(words).size()
		out.chars_total += words.length() + 1
		out._at["%s %d:%d" % [code, c, v]] = i
		var ck := "%s %d" % [code, c]
		out._chapters[ck] = Vector2i((out._chapters[ck] as Vector2i).x, i) if out._chapters.has(ck) else Vector2i(i, i)
		out._book_span[code] = Vector2i((out._book_span[code] as Vector2i).x, i) if out._book_span.has(code) else Vector2i(i, i)
	return out


## Whether the text has no verses (no file, or one of another shape).
func is_empty() -> bool:
	return lines.is_empty()


## A verse's words as they are printed, each a word of the page: `¶` left out, the brackets round the translators' words kept on
## the words they open and close.
static func printed(words: String) -> PackedStringArray:
	return words.replace("¶", " ").split(" ", false)


## Which of [param words] are the translators' own, printed in italics: for each word as it is said ([method plain]), 1 where it
## is.
static func italics(words: String) -> PackedByteArray:
	var out := PackedByteArray()
	var inside := false
	for w in printed(words):
		var any := inside
		var letters := false
		for ch in w:
			if ch == "[":
				inside = true
				any = true
			elif ch == "]":
				inside = false
			else:
				letters = true
		if letters:
			out.append(1 if any else 0)
	return out


## The verses of the books [param codes] alone, of the text at [param path] ([method parse]): a book asked by itself costs its own
## verses, never the whole work's. A book's verses are in one run. The last books asked are held.
static func of_books(path: String, codes: PackedStringArray) -> VerseText:
	var of := "%s|%s|%d" % [path, ",".join(codes), FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else 0]
	_books_lock.lock()
	var kept: VerseText = _books if _books_of == of else null
	_books_lock.unlock()
	if kept != null:
		return kept
	var raw := "\n" + FileAccess.get_file_as_string(path).replace("\r", "") if FileAccess.file_exists(path) else ""
	var runs := PackedStringArray()
	for code in codes:
		var head := "%s " % code
		var from := raw.find("\n" + head) + 1
		if from == 0:
			continue
		var to := from
		while to < raw.length() and raw.substr(to, head.length()) == head:
			var end := raw.find("\n", to)
			to = end + 1 if end >= 0 else raw.length()
		runs.append(raw.substr(from, to - from).strip_edges())
	kept = parse("\n".join(runs))
	_books_lock.lock()
	_books_of = of
	_books = kept
	_books_lock.unlock()
	return kept

static var _books_lock := Mutex.new()
static var _books_of := ""
static var _books: VerseText = null


## [param words] as they are said: no paragraph marks and no brackets.
static func plain(words: String) -> String:
	return " ".join(words.replace("¶", " ").replace("[", "").replace("]", "").split(" ", false))


## Verses [param from] to [param to] as they are said, a space between ([method plain]).
func said(from: int, to: int) -> String:
	var out := PackedStringArray()
	for i in range(maxi(from, 0), mini(to, lines.size() - 1) + 1):
		out.append(plain(lines[i]))
	return " ".join(out)


## Verse [param i]'s reference by its book's code: `MAR 11:13`.
func ref_of(i: int) -> String:
	return "%s %d:%d" % [books[book_of[i]], chapter_of[i], verse_of[i]] if i >= 0 and i < lines.size() else ""


## The book [param said] names, by its code or by its name in [param names] (`{code: name}`), "" for none: letters and digits
## alone are compared, whatever the case, and a plural name answers to its singular (`Psalm` for `Psalms`).
func book_named(said_as: String, names: Dictionary = {}) -> String:
	var want := _bare(said_as)
	if want.is_empty():
		return ""
	for code in books:
		var name := _bare(String(names.get(code, "")))
		if want == _bare(code) or (not name.is_empty() and (want == name or want + "s" == name or want == name + "s")):
			return code
	return ""


static func _bare(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return out


## The verses reference [param ref] names, first and last (x and y), (-1, -1) where the text has none such: a chapter whole, a
## verse, a run of either (the header's forms). A run's end past its chapter's last verse ends there.
func find(ref: String, names: Dictionary = {}) -> Vector2i:
	var none := Vector2i(-1, -1)
	var m := _ref_rx.search(ref)
	if m == null:
		# (a book alone: the whole of it)
		var whole := book_named(ref, names)
		return _book_span[whole] if not whole.is_empty() else none
	var code := book_named(m.get_string(1), names)
	if code.is_empty():
		return none
	var c1 := int(m.get_string(2))
	var has_v := not m.get_string(3).is_empty()
	var has_end := not m.get_string(5).is_empty()
	# (a number alone, in a book of one chapter, is a verse of it)
	if not has_v and not _chapters.has("%s %d" % [code, c1]) and _chapters.has("%s 1" % code) \
			and not _chapters.has("%s 2" % code):
		var from1 := int(_at.get("%s 1:%d" % [code, c1], -1))
		var to1 := int(_at.get("%s 1:%d" % [code, int(m.get_string(5))], -1)) if has_end else from1
		return Vector2i(from1, maxi(to1, from1)) if from1 >= 0 else none
	if not has_v:
		var c2 := int(m.get_string(5)) if has_end else c1
		if not _chapters.has("%s %d" % [code, c1]) or not _chapters.has("%s %d" % [code, c2]) or c2 < c1:
			return none
		return Vector2i((_chapters["%s %d" % [code, c1]] as Vector2i).x, (_chapters["%s %d" % [code, c2]] as Vector2i).y)
	var from := int(_at.get("%s %d:%d" % [code, c1, int(m.get_string(3))], -1))
	if from < 0:
		return none
	if not has_end:
		return Vector2i(from, from)
	var c_end := int(m.get_string(4)) if not m.get_string(4).is_empty() else c1
	if not _chapters.has("%s %d" % [code, c_end]):
		return none
	var last: Vector2i = _chapters["%s %d" % [code, c_end]]
	var to := int(_at.get("%s %d:%d" % [code, c_end, int(m.get_string(5))], last.y))
	return Vector2i(from, to) if to >= from else none


## The chapter verse [param i] is in, its first verse and its last (x and y).
func chapter_span(i: int) -> Vector2i:
	if i < 0 or i >= lines.size():
		return Vector2i(-1, -1)
	return _chapters["%s %d" % [books[book_of[i]], chapter_of[i]]]


## The book verse [param i] is in, its first verse and its last (x and y).
func book_span(i: int) -> Vector2i:
	if i < 0 or i >= lines.size():
		return Vector2i(-1, -1)
	return _book_span[books[book_of[i]]]
