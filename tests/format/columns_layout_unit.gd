extends "res://tests/unit_ok_case.gd"

## columns_layout_unit - a reference work's page as it is typeset ([ColumnsLayout], from tests/fixtures/verses.txt). No renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=columns_layout_unit`)
##
## - Every verse's words are words of the page, in order, and nothing else is: as many as are said, each verse's beginning where
##   [member ColumnsLayout.verse_word] says; the translators' words are italic and carry no bracket.
## - The numbers are labels: each verse's own, a chapter's numeral for its first verse, the book's name over its first chapter.
## - Text runs down two columns of each page, inside the page's block, each column's lines one under another; a long text takes
##   several pages, an even number of them.
## - Each page of text is headed by the book and chapter it opens in and numbered from the number its rows give; a marked
##   layout lays a picture for its marks over each (control: an unmarked one lays none).
## - A page holds some hundreds of words.

const NAMES := {"2SA": "2 Samuel", "MAR": "Mark", "JOH": "John", "JUD": "Jude"}


func _initialize() -> void:
	print("columns_layout_unit")
	var t := VerseText.parse(FileAccess.get_file_as_string("res://tests/fixtures/verses.txt"))
	var lay := ColumnsLayout.new()
	lay.build(_rows(t, 1, 100, true), Callable())
	var said := 0
	var starts := true
	for v in t.lines.size():
		starts = starts and lay.verse_word[v] == said and lay.verse_words[v] == VerseText.printed(t.lines[v]).size()
		said += VerseText.printed(t.lines[v]).size()
	_ok(lay.words.size() == said and starts, "every verse's words are the page's, each verse where it begins (%d of %d)"
		% [lay.words.size(), said])
	var first: Dictionary = lay.words[lay.verse_word[t.find("MAR 11:12").x]]
	_ok(String(first["text"]) == "And" and String(first["norm"]) == "and", "a paragraph mark is no word (%s)" % first["text"])
	var brother := _word(lay, "brother")
	_ok(int(brother["emph"]) == 1 and int((_word(lay, "slew"))["emph"]) == 0
		and String((lay.words[lay.words.find(brother) - 1] as Dictionary)["text"]) == "the",
		"the translators' words are italic and carry no bracket")

	var texts: Array = []
	for pg: Dictionary in lay.pages:
		for l: Dictionary in pg["labels"]:
			texts.append(String(l.get("text", "")))
	_ok(texts.has("13") and texts.has("22") and texts.has("JUDE") and not texts.has("MARK"),
		"a verse's number is a label, and a book's name over its first chapter (control: none over a book entered part way)")
	_ok(texts.has("2 SAMUEL 21") and texts.has("100"), "a page is headed by where it opens and numbered from its rows (%s)"
		% [texts.slice(0, 4)])
	_ok(not texts.has("21:19") and lay.words.all(func(w: Dictionary) -> bool: return not String(w["text"]).is_valid_int()), "no number is a word")
	var marked := (lay.pages[0]["images"] as Array).size() == 1 \
		and bool(((lay.pages[0]["images"] as Array)[0] as Dictionary).get("marks", false))
	var plain := ColumnsLayout.new()
	plain.build(_rows(t, 1, 100, false), Callable())
	_ok(marked and (plain.pages[0]["images"] as Array).is_empty(),
		"a marked layout lays a picture for its marks over a page (control: an unmarked one none)")

	var long := ColumnsLayout.new()
	long.build(_rows(t, 14, 2, false), Callable())
	_ok(long.pages.size() >= 4 and long.pages.size() % 2 == 0, "a long text takes several pages, an even number (%d)"
		% long.pages.size())
	var inside := true
	var ordered := true
	var right := 0
	var last_y := {}
	for i in long.words.size():
		var w: Dictionary = long.words[i]
		var block := long.column(int(w["page"]))
		var r: Rect2 = w["rect"]
		inside = inside and r.position.x >= block.x - 0.5 and r.end.x <= block.y + 0.5 and r.position.y \
			>= ColumnsLayout.BLOCK_TOP - 1.0 \
			and r.end.y <= ColumnsLayout.PAGE.y - ColumnsLayout.BLOCK_BOTTOM + 1.0
		var col := 1 if r.position.x >= long.column_left(int(w["page"]), 1) - 0.5 else 0
		right += col
		# (a word's column never holds a word of the other, and its lines go down the column)
		inside = inside and r.end.x <= long.column_left(int(w["page"]), col) + long.column_width() + 0.5
		var key := "%d|%d" % [int(w["page"]), col]
		ordered = ordered and r.position.y >= float(last_y.get(key, 0.0)) - 0.5
		last_y[key] = r.position.y
	_ok(inside, "every word stands inside its column of the page's block")
	_ok(ordered and right > long.words.size() / 4,
		"text runs down two columns, each line under the last (%d of %d words in the second)" % [right, long.words.size()])
	_ok(long.words_a_page() > 300.0 and long.words_a_page() < 1400.0, "a page holds some hundreds of words (%.0f)"
		% long.words_a_page())
	_ok(int((long.pages[0] as Dictionary)["folio"]) == 2 and int((long.pages[1] as Dictionary)["folio"]) == 3 and long.spreads()
		== long.pages.size() / 2,
		"pages are numbered on from the first")

	print("columns_layout_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## The fixture's verses as rows, [param times] over, numbered from [param folio].
func _rows(t: VerseText, times: int, folio: int, marks: bool) -> String:
	var out := PackedStringArray(["folio\t%d" % folio])
	if marks:
		out.append("marks\t1")
	for _n in times:
		for v in t.lines.size():
			var code := t.books[t.book_of[v]]
			out.append("verse\t%s\t%d\t%d\t%s" % [String(NAMES[code]), t.chapter_of[v], t.verse_of[v], t.lines[v]])
	return "\n".join(out)


func _word(lay: ColumnsLayout, norm: String) -> Dictionary:
	for w: Dictionary in lay.words:
		if String(w["norm"]) == norm:
			return w
	return {}
