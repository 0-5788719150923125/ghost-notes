extends "res://tests/unit_ok_case.gd"

## passages_unit - a book read from by reference ([PassagesPart], on tests/fixtures/verses.txt and a stand-in for the words
## heard). No renderer, no fetch.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=passages_unit`)
##
## - A book is cut into sections of whole chapters, the same whatever verse asks; a last short one joins the one before.
## - Its rows are numbered as the pages before them make them, a left page's number, and name each verse's book.
## - A work's thickness is its pages' leaves: the fetched text's own count gives a book some hundreds of leaves thick (control:
##   a tenth of the words, a tenth of the block).
## - As the words are heard: before any, the book lies at the script's first passage; a word read off the page is its printed
##   word and the speaker's own are none (control: the same words with no reading are none); the book lies open where the
##   reading is, a leaf on while the script has turned one, back again after; the block lies open as far through the work as the
##   passage is.
## - The subtitles are told which words are read off the page: the passage's, never the speaker's own round them.
## - The book stays at a passage while its last word is read and opens elsewhere as that word ends (control: after the speaker's
##   own word a mark is reached as the word is said).
## - A passage far off is opened ahead of its words by what the leaves take to go over (control: further ahead, not yet), and
##   its pages are typeset only once the pages open are kept for the leap, the block shared as it was until then (control: a
##   book with no leap to make is typeset at once; a leap nobody answers is not waited for).
## - A tab is stuck at each page the script opens, on the left page of the two open there: under the left block's top for the
##   pages open, right of them for a later page, left for an earlier one.
## - A reading begun part way lies open where it starts before its first word is heard (control: from the top, at the script's
##   first passage).
## - The framing is close on the words read and through an aside of at most `aside_words`, while the book lies where it was read
##   (control: a longer aside has the whole desk); out as a leaf lifts.
## - What is marked: a passage read leaves its page as clean as it was, and a word is underlined only once its mark is reached -
##   the page's state changes with it.
## - Its reader is told the marks and the books' names, the same words whatever is planned elsewhere; with work planned, the
##   words of each passage it names, copied from the text (control: none named, none copied).
## - The framing is let in to the page for the words read off it, and a moment before and after.
## - The voice is handed the page's italics as an author's (control: the note says not to, or the script reads nothing).
## - The study format's definition is made of this part and reads from an address, its book on the desk a set generates; its desk
##   has no things of its own, so a plan is expected to list them.

const NAMES := {"2SA": "2 Samuel", "MAR": "Mark", "JOH": "John", "JUD": "Jude"}

## A passage read, then the book opened far from it.
const AWAY := """<!-- open: Mark 11 -->
Okay. <!-- read: Mark 11:12 -->And on the morrow, when they were come from Bethany, he was hungry<!-- /read -->
<!-- open: Mark 80 -->
Anyway, moving on.
"""

## A passage read, some words of the speaker's own, then another book opened.
const FAR := """<!-- open: Mark 11 -->
Okay. <!-- read: Mark 11:12 -->And on the morrow<!-- /read --> Nice one there. Really nice words. So moving along now.
<!-- open: Jude 1:3 -->
Here it is.
"""

const SCRIPT := """Okay so turn with me.
<!-- open: Mark 11 -->
I love this one. <!-- read: Mark 11:12-13 -->And on the morrow, when they were come from Bethany, he was hungry: And
seeing a fig tree<!-- /read --> Wow. <!-- mark: fig tree -->
<!-- turn: forward -->
Huh. Okay.
<!-- turn: back -->
Anyway.
"""


## What stands in for the words heard: every word of the script said, a second each, and where the voice is among them.
class Heard:
	extends RefCounted
	var words: Array = []
	var at := 0.0
	var on_page := Callable()
	var cut := 0

	func recut() -> void:
		cut += 1

	func cursor() -> float:
		return at

	func now() -> float:
		return at


func _initialize() -> void:
	print("passages_unit")
	var t := VerseText.parse(FileAccess.get_file_as_string("res://tests/fixtures/verses.txt"))
	var mark := t.book_span(t.find("MAR 11:12").x)
	var cut := PassagesPart.sections_of(t, mark, 150)
	_ok(cut.size() == 1 and cut[0] == mark, "a last short section joins the one before (%s)" % [cut])
	var small := PassagesPart.sections_of(t, mark, 60)
	_ok(small.size() == 2 and small[0] == t.find("Mark 11", NAMES) and small[1] == t.find("Mark 12", NAMES),
		"a book is cut into sections of whole chapters (%s)" % [small])

	var rows := PassagesPart.rows_of(t, NAMES, t.find("Mark 12", NAMES), 30).split("\n")
	var before := t.words_before[t.find("MAR 12:1").x]
	_ok(rows[0] == "folio\t%d" % (2 + 2 * int(int(before / 30.0) / 2.0)) and int(rows[0].get_slice("\t", 1)) % 2 == 0 and rows[1]
		== "marks\t1",
		"its rows are numbered as the pages before them make them, a left page's number (%s)" % rows[0])
	_ok(rows.size() == 4 and rows[2].begins_with("verse\tMark\t12\t1\tAnd he began"), "each verse under its book's name")

	var thick := PassagesPart.thickness(793677, 660.0, 0.05, 0.14)
	_ok(PassagesPart.pages_of(793677, 660.0) == 1203 and thick > 0.15 and thick < 0.3,
		"a work of 793,677 words is 1,203 pages, a block %.3f of a page wide thick" % thick)
	_ok(absf(PassagesPart.thickness(79368, 660.0, 0.05, 0.14) - thick * 0.1) < 0.002,
		"control: a tenth of the words, a tenth of the block")

	var part := PassagesPart.new()
	part.settings = {"books": NAMES, "section_words": 100000, "page_words": 30}
	part.settings_changed()
	# (the book made long enough to have leaves to turn: the same verse, chapter after chapter)
	var long := FileAccess.get_file_as_string("res://tests/fixtures/verses.txt")
	for c in range(13, 90):
		long += "MAR %d:1 %s\n" % [c, t.lines[t.find("MAR 11:13").x]]
	t = VerseText.parse(long)
	var heard := Heard.new()
	var said := PackedStringArray()
	var plain := RegEx.create_from_string("<!--[\\s\\S]*?-->").sub(SCRIPT, " ", true)
	for w in plain.split("\n", false):
		said.append_array(w.split(" ", false))
	for i in said.size():
		heard.words.append({"text": said[i], "t0": float(i), "t1": float(i) + 0.9})
	part.bind_captions(heard)
	part.took_document({"source": SCRIPT}, PackedStringArray(["source"]))
	part.take_text(t)
	heard.at = 0.0
	part.advance(null, 0.016, 0.0)
	var lay := ColumnsLayout.new()
	lay.build(part.book_text(), Callable())
	part.book_typeset(lay)
	_ok(part.book_text().contains("verse\tMark\t11\t11\t") and lay.words.size() > 100,
		"before any reading the pages round the script's first passage are typeset")
	var morrow := said.find("morrow,")
	var li := part.book_printed(morrow, heard.words[morrow])
	_ok(li >= 0 and String((lay.words[li] as Dictionary)["norm"]) == "morrow", "a word read off the page is its printed word")
	_ok(part.book_printed(said.find("Okay"), {}) == -1 and part.book_printed(said.find("Wow."), {}) == -1,
		"the speaker's own words are no word of the page")
	# (asked of a word just heard, before the part's own frame)
	part._forget_heard()
	_ok(part.read_off(morrow), "a word just heard is known for the page's at once")
	var off := PackedStringArray()
	for i in said.size():
		if part.read_off(i):
			off.append(said[i])
	_ok(" ".join(off).begins_with("And on the morrow,") and " ".join(off).ends_with("a fig tree")
		and heard.cut > 0 and bool(heard.on_page.call(morrow)) and not bool(heard.on_page.call(said.find("Wow."))),
		"the subtitles are told which words are read off the page, the speaker's own none of them (%s)" % " ".join(off))
	var first_spread := int(lay.word_page[lay.verse_word[0]] / 2.0)
	_ok(part.book_spread_wanted(7) == first_spread, "the book lies open at the passage opened, whatever spread it lay at")
	var state0 := part.book_page_state(0)

	heard.at = float(said.find("tree")) + 0.95
	part.advance(null, 0.016, 0.0)
	_ok(part.book_page_state(0) == state0, "a passage read to its end leaves its page clean")
	heard.at = float(said.find("Huh.")) + 0.5
	part.advance(null, 0.016, 0.0)
	var spreads := lay.spreads()
	_ok(spreads >= 3 and part.book_spread_wanted(first_spread) == first_spread + 1,
		"a leaf on while the script has turned one (%d of %d)" % [
		part.book_spread_wanted(first_spread), spreads])
	_ok(part.book_page_state(0) != state0, "a word's mark reached changes what its page shows (%s to %s)"
		% [state0, part.book_page_state(0)])
	heard.at = float(said.size() - 1) + 0.5
	part.advance(null, 0.016, 0.0)
	_ok(part.book_spread_wanted(first_spread) == first_spread, "...and back again after it is turned back")
	var block := part.book_block()
	var through := float(t.words_before[t.find("MAR 11:13").x]) / float(t.words_total)
	_ok(block.x > 0.0 and absf(block.y - through) < 0.001,
		"the block lies open as far through the work as the word last read (%.2f)" % block.y)

	var bare := PassagesPart.new()
	bare.settings = {"books": NAMES, "section_words": 100000}
	bare.bind_captions(heard)
	bare.took_document({"source": plain}, PackedStringArray(["source"]))
	bare.take_text(t)
	bare.advance(null, 0.016, 0.0)
	bare.book_typeset(lay)
	_ok(bare.book_text().is_empty() and bare.book_printed(morrow, heard.words[morrow]) == -1 and bare.book_block().y == 0.5,
		"control: the same words with no reading open no page and are no word of one")
	part.free()
	bare.free()
	_check_leaving(t)
	_check_leap()

	var nothing := PassagesPart.rules_with(NAMES, "", null)
	_ok(nothing.contains("<!-- read: Mark 11:12-14 -->") and nothing.contains("2 Samuel, Mark, John, Jude")
		and not nothing.contains("{{"),
		"its reader is told the marks and the books' names")
	var planned := PassagesPart.rules_with(NAMES, "Open at Mark 11:12-14 and read it.", t)
	_ok(planned.begins_with(nothing.left(nothing.length() - 1))
		and planned.contains("Mark 11:12-14: And on the morrow, when they were come from Bethany, he was hungry:")
		and planned.contains("Open at Mark 11:12-14 and read it."),
			"with work planned, the words of each passage it names, copied from the text")
	var unnamed := PassagesPart.rules_with(NAMES, "She reads something.", t)
	_ok(unnamed.contains("She reads something.") and not unnamed.contains("THE TEXT, copied"), "control: none named, none copied")
	_ok(PassagesPart.reader_rules("study", {}) == PassagesPart.reader_rules("study", {"show": "x", "episode": ""}),
		"with nothing planned its words are the same")
	_ok(RegEx.create_from_string(PassagesPart.reader_marks("study")).search("<!-- /read -->") != null
		and RegEx.create_from_string(PassagesPart.reader_marks("study")).search("<!-- delivery: fast -->") == null,
			"its marks are known from the voice's")

	var slanted := "<!-- read: Mark 12:1 -->A certain man planted a vineyard<!-- /read -->"
	_ok(PassagesPart.leaned(slanted, "res://tests/fixtures/verses.txt", NAMES) == slanted.replace("certain", "*certain*"),
		"the voice is handed the page's italics as an author's")
	_ok(PassagesPart.voiced("study", slanted, {"parts": {"passages": {"italics": false}}}) == slanted
		and PassagesPart.voiced("study", "A certain man.") == "A certain man.",
		"control: the note says not to, or nothing is read off the page")
	_ok(Format.note_rows("study").any(func(r: Dictionary) -> bool: return r["part"] == "passages" and r["field"] == "italics"),
		"...and the note may say")

	var def: Dictionary = Format.REGISTRY.get("study", {})
	_ok(Format.mode_of("study") == "table"
		and String(Format.part_settings("study", "passages").get("source", "")).begins_with("https://")
		and (Format.part_settings("study", "passages").get("books", {}) as Dictionary).size() == 66 and not def.is_empty(),
		"the study format reads from an address and names its 66 books")
	_ok(String(Format.part_settings("study", "book_pages").get("layout", "")) == "columns", "...its pages typeset in columns")
	_check_attention(t)
	_check_aside_end()
	_ok(Format.part_settings("study", "laid_book").has("page_m") and String(Format.part_settings("study", "set")["generator"])
		== "dressed_top",
		"...its book lies on the desk a set generates")
	var offers := SetPart.adds_of("study")
	_ok(offers.size() == 1 and bool((offers[0] as Dictionary)["many"]) and bool((offers[0] as Dictionary)["expected"])
		and not bool((SetPart.adds_of("studio")[0] as Dictionary)["expected"]),
		"...and its desk's things are a plan's to list, every one (control: the studio's set has its own)")
	_ok(FormatCard._card_of("study").ends_with("world_rows.gd") and not FormatCard._card_of("popup").ends_with("world_rows.gd"),
		"...designed by the set's own rows (control: a generated set that asks an episode for nothing brings none)")

	print("passages_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)


## The framing close on what is read and through a short aside, the whole desk through a long one and as a leaf is to turn.
func _check_attention(t: VerseText) -> void:
	_ok(PassagesPart.attention(INF, 8.0, false) == 0.0 and PassagesPart.attention(0.2, 0.2, false) == 1.0
		and PassagesPart.attention(INF, 1.0, false) == 1.0 and PassagesPart.attention(1.8, 17.0, false) == 1.0
		and PassagesPart.attention(8.8, 10.0, false) == 0.0 and PassagesPart.attention(30.0, INF, false) == 0.0,
		"the framing comes in for the words read and a moment round them (control: the whole desk while the speaker talks)")
	_ok(PassagesPart.attention(8.8, 10.0, true) == 1.0 and PassagesPart.attention(8.8, 10.0, true, 0.0) == 0.0,
		"...stays through an aside it holds, and is out as a leaf lifts")
	for own: int in [5, 30]:
		var part := PassagesPart.new()
		part.settings = {"books": NAMES, "section_words": 100000, "page_words": 30, "aside_words": 12}
		part.settings_changed()
		part.book = OpenBook.new()
		var first := "And on the morrow, when they were come from Bethany, he was hungry"
		var talk := " ".join(PackedStringArray(range(own).map(func(i: int) -> String: return "well%d" % i)))
		var heard := Heard.new()
		for w in (first + " " + talk + " " + first).split(" ", false):
			heard.words.append({"text": w, "t0": float(heard.words.size()), "t1": float(heard.words.size()) + 0.9})
		part.bind_captions(heard)
		part.took_document({"source": "<!-- read: Mark 11:12 -->%s<!-- /read --> %s <!-- read: Mark 11:12 -->%s<!-- /read -->"
			% [first, talk, first]}, PackedStringArray(["source"]))
		part.take_text(t)
		part.advance(null, 0.016, 0.0)
		var lay := ColumnsLayout.new()
		lay.build(part.book_text(), Callable())
		part.book_typeset(lay)
		part.book.spread = part.book_spread_wanted(0)
		var read := first.split(" ", false).size()
		var least := 1.0
		for i in range(read * 10, (read + own) * 10):
			heard.at = float(i) * 0.1
			part.advance(null, 0.1, 0.0)
			least = minf(least, part.book_attention())
		_ok(least == (1.0 if own == 5 else 0.0),
			("a %d-word aside within `aside_words` is held through, close on the page" if own == 5
			else "control: one of %d words has the camera back on the whole desk") % own)
		if own == 5:
			heard.at = float(read) + 2.5
			part.book.spread += 1
			part.advance(null, 0.1, 0.0)
			_ok(part.book_attention() == 0.0, "...never over pages neither read last nor next (a leaf turned by hand)")
		part.free()


## An aside's end as the script has it: the next word read, the script's own end, none where it runs past the most.
func _check_aside_end() -> void:
	var read := PassageMarks.Read.new()
	read.verse_of = PackedInt32Array([4, 4, -1, -1, -1, 5, -1, -1])
	_ok(PassagesPart._aside_end(read, 1, 3) == 5 and PassagesPart._aside_end(read, 5, 2) == 8
		and PassagesPart._aside_end(read, 1, 2) == -1 and PassagesPart._aside_end(read, 5, 1) == -1
		and PassagesPart._aside_end(read, 0, 0) == 1,
		"an aside ends at the next word read or the script's end (control: past the most words it has none)")


## A part hearing [constant FAR] a word a second from its first, its book [param book], its first section typeset - on leaves
## thick enough for the few verses of the fixture to be a block.
func _far(t: VerseText, heard: Heard, book: OpenBook) -> PassagesPart:
	heard.at = 0.0
	var part := PassagesPart.new()
	part.settings = {"books": NAMES, "section_words": 100000, "page_words": 30, "sheet": 60.0}
	part.settings_changed()
	part.book = book
	part.bind_captions(heard)
	part.took_document({"source": FAR}, PackedStringArray(["source"]))
	part.take_text(t)
	part.advance(null, 0.016, 0.0)
	var lay := ColumnsLayout.new()
	lay.build(part.book_text(), Callable())
	part.book_typeset(lay)
	return part


## A passage far off: opened ahead of its words, its pages typeset once the pages open are kept for the leap, and the tabs.
func _check_leap() -> void:
	var t := VerseText.parse(FileAccess.get_file_as_string("res://tests/fixtures/verses.txt"))
	var heard := Heard.new()
	var said := PackedStringArray()
	for w in RegEx.create_from_string("<!--[\\s\\S]*?-->").sub(FAR, " ", true).split("\n", false):
		said.append_array(w.split(" ", false))
	for i in said.size():
		heard.words.append({"text": said[i], "t0": float(i), "t1": float(i) + 0.9})
	var here := float(said.find("Here"))
	var jude := t.find("JUD 1:3").x
	var book := OpenBook.new()
	book.leap = LeafLeap.new()
	book.open = 1.0
	book.stack_least = 0.012
	book.node = Node3D.new()
	book.pivot = Node3D.new()
	book.node.add_child(book.pivot)
	var part := _far(t, heard, book)
	var mark_rows := part.book_text()
	heard.at = here - PassagesPart.OPEN_LEAD - 1.0
	part.advance(null, 0.016, 0.0)
	var before: Array = part._focus()
	var share := part.book_block().y
	part.after_advance(0.016)
	var tabs := part._tabs.tabs
	var open_at := 0.012 + maxf(part.book_block().x - 0.024, 0.0) * share
	_ok(tabs.size() == 2 and tabs[0].node != null and tabs[0].at < open_at and open_at - tabs[0].at <= PageTabs.PAGE
		and tabs[1].at > open_at + PageTabs.PAGE * 4.0,
		"a tab is stuck at each page the script opens: on the left page of the two open, and right of them for a later page")
	heard.at = here - PassagesPart.OPEN_LEAD + 0.5
	part.advance(null, 0.016, 0.0)
	var ahead: Array = part._focus()
	_ok(int(before[0]) != jude and int(ahead[0]) == jude,
		"a passage far off is opened %.1f s ahead of its words (control: a second before that, not yet)" % PassagesPart.OPEN_LEAD)
	_ok(book.leap.asked and part.book_text() == mark_rows and is_equal_approx(part.book_block().y, share),
		"...its pages wait a frame for the pages open to be kept, the block shared as it was")
	book.leap.asked = false
	book.leap.held = true
	part.advance(null, 0.016, 0.0)
	_ok(part.book_text() != mark_rows and part.book_block().y > share + 0.05,
		"...and are typeset once they are, the block shared at the passage opened (%.2f to %.2f)" % [share, part.book_block().y])
	book.leap.held = false
	var lay := ColumnsLayout.new()
	lay.build(part.book_text(), Callable())
	part.book_typeset(lay)
	part.after_advance(0.016)
	var now_at := 0.012 + maxf(part.book_block().x - 0.024, 0.0) * part.book_block().y
	_ok(tabs.size() == 2 and tabs[0].at < now_at - PageTabs.PAGE * 4.0 and tabs[1].at < now_at
		and now_at - tabs[1].at <= PageTabs.PAGE,
		"...and the tab of the page left is on the left of the pages open now, the other on the left page of the two")
	part.free()
	book.node.free()

	var plain := OpenBook.new()
	plain.open = 1.0
	var at_once := _far(t, heard, plain)
	var rows := at_once.book_text()
	heard.at = here - 1.0
	at_once.advance(null, 0.016, 0.0)
	_ok(at_once.book_text() != rows, "control: a book with no leap to make is typeset at once")
	at_once.free()

	var deaf := OpenBook.new()
	deaf.leap = LeafLeap.new()
	deaf.open = 1.0
	var unanswered := _far(t, heard, deaf)
	rows = unanswered.book_text()
	heard.at = here - 1.0
	var waited := 0
	while unanswered.book_text() == rows and waited < 20:
		deaf.leap.asked = false
		unanswered.advance(null, 0.016, 0.0)
		waited += 1
	_ok(waited == PassagesPart.ASKED_MOST + 1, "control: a leap nobody answers is waited for %d frames, no more (%d)"
		% [PassagesPart.ASKED_MOST, waited])
	unanswered.free()


## The book stays at a passage until its last word has been said: opened elsewhere straight after, it lies there through that
## word and goes as it ends.
func _check_leaving(t: VerseText) -> void:
	var part := PassagesPart.new()
	part.settings = {"books": NAMES, "section_words": 100000, "page_words": 30}
	part.settings_changed()
	var heard := Heard.new()
	var said := PackedStringArray()
	for w in RegEx.create_from_string("<!--[\\s\\S]*?-->").sub(AWAY, " ", true).split("\n", false):
		said.append_array(w.split(" ", false))
	for i in said.size():
		heard.words.append({"text": said[i], "t0": float(i), "t1": float(i) + 0.9})
	part.bind_captions(heard)
	part.took_document({"source": AWAY}, PackedStringArray(["source"]))
	part.take_text(t)
	part.advance(null, 0.016, 0.0)
	var lay := ColumnsLayout.new()
	lay.build(part.book_text(), Callable())
	part.book_typeset(lay)
	var last := said.find("hungry")
	heard.at = float(last) - 0.5
	part.advance(null, 0.016, 0.0)
	var reading := part.book_spread_wanted(0)
	heard.at = float(last) + 0.5
	part.advance(null, 0.016, 0.0)
	var during := part.book_spread_wanted(0)
	heard.at = float(last) + 0.95
	part.advance(null, 0.016, 0.0)
	var after := part.book_spread_wanted(0)
	_ok(during == reading and after > reading,
		"the book stays at a passage while its last word is read, and opens elsewhere as that word ends (spread %d, %d, then %d)"
			% [reading, during, after])
	heard.at = float(said.find("Okay.")) + 0.5
	part.advance(null, 0.016, 0.0)
	var early := part._reached(1)
	_ok(early, "control: a mark after the speaker's own word is reached as that word is said")
	part.free()
	# a reading begun part way, none of its words heard yet: the book where it starts
	for began: Array in [[PackedStringArray(["anyway", "moving", "on"]), after], [PackedStringArray(), reading]]:
		var late := PassagesPart.new()
		late.settings = {"books": NAMES, "section_words": 100000, "page_words": 30}
		late.settings_changed()
		var quiet := Heard.new()
		late.bind_captions(quiet)
		late.took_document({"source": AWAY, "start_words": began[0], "start_index": said.find("Anyway,")},
			PackedStringArray(["source", "start_words"]))
		late.take_text(t)
		late.advance(null, 0.016, 0.0)
		late.book_typeset(lay)
		_ok(late.book_spread_wanted(0) == int(began[1]), ("a reading begun part way lies open where it starts before its first "
			+ "word is heard (spread %d)" if not (began[0] as PackedStringArray).is_empty()
			else "control: read from the top, at the script's first passage (spread %d)") % late.book_spread_wanted(0))
		late.free()
