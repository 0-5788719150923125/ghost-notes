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
## - What is marked: a passage marked long ago from the start, a word underlined only once its mark is reached - the page's
##   state changes with it.
## - Its reader is told the marks and the books' names, the same words whatever is planned elsewhere; with work planned, the
##   words of each passage it names, copied from the text (control: none named, none copied).
## - The framing is let in to the page for the words read off it, and a moment before and after.
## - The study format's definition is made of this part and reads from an address, its book on the desk a set generates; its desk
##   has no things of its own, so a plan is expected to list them.

const NAMES := {"2SA": "2 Samuel", "MAR": "Mark", "JOH": "John", "JUD": "Jude"}

const SCRIPT := """Okay so turn with me.
<!-- open: Mark 11 -->
<!-- loved: Mark 11:22 -->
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

	func cursor() -> float:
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
	var first_spread := int(lay.word_page[lay.verse_word[0]] / 2.0)
	_ok(part.book_spread_wanted(7) == first_spread, "the book lies open at the passage opened, whatever spread it lay at")
	var state0 := part.book_page_state(0)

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

	var def: Dictionary = Format.REGISTRY.get("study", {})
	_ok(Format.mode_of("study") == "table"
		and String(Format.part_settings("study", "passages").get("source", "")).begins_with("https://")
		and (Format.part_settings("study", "passages").get("books", {}) as Dictionary).size() == 66 and not def.is_empty(),
		"the study format reads from an address and names its 66 books")
	_ok(String(Format.part_settings("study", "book_pages").get("layout", "")) == "columns", "...its pages typeset in columns")
	var t0 := PackedFloat64Array([10.0, 10.4, 10.8, 30.0])
	var t1 := PackedFloat64Array([10.3, 10.7, 11.2, 30.4])
	_ok(PassagesPart.attention(2.0, t0, t1) == 0.0 and PassagesPart.attention(10.5, t0, t1) == 1.0
		and PassagesPart.attention(9.0, t0, t1) == 1.0 and PassagesPart.attention(13.0, t0, t1) == 1.0
		and PassagesPart.attention(20.0, t0, t1) == 0.0 and PassagesPart.attention(29.0, t0, t1) == 1.0
		and PassagesPart.attention(60.0, t0, t1) == 0.0,
		"the framing comes in for the words read and a moment round them (control: the whole desk while the speaker talks)")
	_ok(Format.part_settings("study", "book_desk").has("page_m") and String(Format.part_settings("study", "set")["generator"])
		== "desk",
		"...its book lies on the desk a set generates")
	var offers := SetPart.adds_of("study")
	_ok(offers.size() == 1 and bool((offers[0] as Dictionary)["many"]) and bool((offers[0] as Dictionary)["expected"])
		and not bool((SetPart.adds_of("studio")[0] as Dictionary)["expected"]),
		"...and its desk's things are a plan's to list, every one (control: the studio's set has its own)")
	_ok(FormatCard._card_of("study").ends_with("world_rows.gd") and not FormatCard._card_of("popup").ends_with("world_rows.gd"),
		"...designed by the set's own rows (control: a generated set that asks an episode for nothing brings none)")

	print("passages_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)
