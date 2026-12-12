extends "res://tests/unit_ok_case.gd"

## verse_text_unit - a text kept a verse a line, read and asked by reference ([VerseText]). No renderer.
##
##   a unit of tests/format/format_units_check.gd (`-- --only=verse_text_unit`)
##
## - The fixture (tests/fixtures/verses.txt: a few verses of four books) reads as its books in order and every verse; a line of
##   another shape is passed over (control: the same text with one added reads no more verses).
## - A reference finds its verses by the book's code or its name, whatever the case: a verse, a run, a chapter whole, a run
##   over a chapter's end, a plural name by its singular; in a book of one chapter a number alone is a verse (control: a book
##   the text has not, a verse past the chapter's last, finds none).
## - What is said has no brackets and no paragraph mark, and what is printed keeps the brackets on its words: the same count
##   of words either way.
## - A word in brackets is in italics, as many flags as words said (control: a verse with none has none).
## - Some of its books read alone have their verses as the whole has them (control: one it has not adds none).
## - The words before each verse add up to the whole.

const FIXTURE := "res://tests/fixtures/verses.txt"
const NAMES := {"2SA": "2 Samuel", "MAR": "Mark", "JOH": "John", "JUD": "Jude", "PSA": "Psalms"}


func _initialize() -> void:
	print("verse_text_unit")
	var raw := FileAccess.get_file_as_string(FIXTURE)
	var t := VerseText.parse(raw)
	_ok(t.books == PackedStringArray(["2SA", "MAR", "JOH", "JUD"]) and t.lines.size() == 15,
		"the fixture reads as four books, 15 verses (%s, %d)" % [t.books, t.lines.size()])
	_ok(VerseText.parse(raw + "\nabout this text\nMAR eleven\n").lines.size() == 15, "a line of another shape is passed over")
	_ok(VerseText.parse("").is_empty() and not t.is_empty(), "a text with no verses is empty")

	_ok(t.ref_of(t.find("MAR 11:13").x) == "MAR 11:13" and t.find("MAR 11:13").y == t.find("MAR 11:13").x, "a verse by its code")
	_ok(t.find("mark 11:12-14", NAMES) == Vector2i(t.find("MAR 11:12").x, t.find("MAR 11:14").x),
		"a run by its name, whatever the case")
	_ok(t.find("Mark 11", NAMES) == Vector2i(t.find("MAR 11:11").x, t.find("MAR 11:22").x), "a chapter whole")
	_ok(t.find("Mark 11:21-12:2", NAMES) == Vector2i(t.find("MAR 11:21").x, t.find("MAR 12:2").x), "a run over a chapter's end")
	_ok(t.find("Mark 11-12", NAMES) == Vector2i(t.find("MAR 11:11").x, t.find("MAR 12:2").x), "a run of chapters")
	_ok(t.find("2 Samuel 21:19", NAMES).x == 0 and t.find("2sa 21:19").x == 0, "a book whose name begins with a number")
	_ok(t.find("Jude 2", NAMES) == Vector2i(t.find("JUD 1:2").x, t.find("JUD 1:2").x),
		"a number alone is a verse in a book of one chapter")
	_ok(t.find("Jude", NAMES) == Vector2i(t.find("JUD 1:1").x, t.find("JUD 1:3").x), "a book alone is the whole of it")
	_ok(t.book_named("Psalm", {"JOH": "Psalms"}) == "JOH", "a plural name answers to its singular")
	_ok(t.find("Luke 2:1", NAMES).x < 0 and t.find("Mark 11:99", NAMES).x < 0 and t.find("Mark 40", NAMES).x < 0,
		"control: a book the text has not, a verse and a chapter it has not, find none")

	var bracketed := t.lines[0]
	_ok(bracketed.contains("[the brother of]") and not VerseText.plain(bracketed).contains("["), "what is said has no brackets")
	_ok(not VerseText.plain(t.lines[t.find("MAR 11:12").x]).contains("¶")
		and VerseText.plain(t.lines[t.find("MAR 11:12").x]).begins_with("And on the morrow"),
		"...and no paragraph mark")
	_ok(VerseText.printed(bracketed).size() == VerseText.plain(bracketed).split(" ", false).size(),
		"the same words printed as said")
	_ok(t.said(t.find("MAR 11:12").x, t.find("MAR 11:13").x).begins_with("And on the morrow, when they were come from Bethany, he was hungry: And seeing a fig tree"),
		"a run is said a space between its verses")

	var slanted := func(v: String) -> Array:
		var flags := VerseText.italics(v)
		var words := VerseText.plain(v).split(" ", false)
		return [flags.size() == words.size()] + range(flags.size()).filter(func(i: int) -> bool: return flags[i] == 1).map(
			func(i: int) -> String: return words[i])
	_ok(slanted.call(bracketed) == [true, "the", "brother", "of", "was"], "the words in brackets are in italics (%s)"
		% [slanted.call(bracketed)])
	_ok(slanted.call("He said, [is it] so [¶] and heard [it.]") == [true, "is", "it", "it."],
		"...each bracketed run, its stop in it")
	_ok(slanted.call(t.lines[t.find("MAR 11:12").x]) == [true], "control: a verse with none has none")

	var two := VerseText.of_books(FIXTURE, PackedStringArray(["JUD", "MAR", "LUK"]))
	_ok(two.books == PackedStringArray(["JUD", "MAR"]) and two.lines.size() == 12
		and two.lines[two.find("MAR 12:2").x] == t.lines[t.find("MAR 12:2").x] and two.find("JOH 3:16").x < 0,
		"some of its books alone, as the whole has them (%s, %d)" % [two.books, two.lines.size()])

	var sum := 0
	var adds := true
	for i in t.lines.size():
		adds = adds and t.words_before[i] == sum
		sum += VerseText.printed(t.lines[i]).size()
	_ok(adds and sum == t.words_total and t.words_total > 300, "the words before each verse add up to the whole (%d)"
		% t.words_total)
	_ok(t.chapter_span(t.find("MAR 11:13").x) == t.find("Mark 11", NAMES) and t.book_span(t.find("MAR 11:13").x)
		== t.find("Mark", NAMES),
		"a verse's chapter and book")

	print("verse_text_unit: %s" % ("FAILED (%d)" % _fails if _fails > 0 else "ALL OK"))
	quit(1 if _fails > 0 else 0)
