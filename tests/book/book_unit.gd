extends "res://tests/unit_ok_case.gd"

## A note read as a book (src/book/book.gd): a unit of tests/book/book_units_check.gd (`-- --only=book_unit`)
##
## - read: its chapters and pages in the order they are printed, headed by their files' names or a title of their own (control:
##   a brief and notes beside them are not in it).
## - a chapter bound in one binding alone is in that one (control: not in another, and one with no binding is in both).
## - printed: comments, a speaker's cue and a word said a way are taken out as if they were never there.
## - a number the book keeps of itself says how many words are printed, itself counted (control: one it does not know is left).
## - quotes turned, a word's apostrophe and a year's among them; italics and bold as runs; quotes, breaks and headings as pieces.

const ROOT := "user://book_unit"


func _init() -> void:
	Files.remove_tree(ROOT)
	_read()
	_printed()
	_counts()
	_smart()
	_pieces()
	Files.remove_tree(ROOT)
	print("book_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _read() -> void:
	Files.write_text(ROOT.path_join("Tides.md"), "---\ntitle: \"Low Tides\"\nauthor: Ann Other\nghost:\n  book: {}\n"
		+ "  copies: {\"b/02-the-sea-at-night.md\": {read: chapter}, \"b/01-salt.md\": {read: chapter, bound: hardcover}, "
		+ "\"b/01-salt-soft.md\": {read: chapter, bound: paperback, title: Salt}, \"after.md\": {read: page, stands: after}, "
		+ "\"thanks.md\": {read: page}, \"back.md\": {read: blurb}, \"rules.md\": {read: brief}}\n---\nWhat the book is.\n")
	for f: Array in [["b/02-the-sea-at-night.md", "Two."], ["b/01-salt.md", "One, bound."], ["b/01-salt-soft.md", "One."],
			["after.md", "Last."], ["thanks.md", "First."], ["back.md", "Buy it."], ["rules.md", "Never rhyme."],
				["n.md", "Note."]]:
		Files.write_text(ROOT.path_join("Tides").path_join(f[0]), f[1] + "\n")
	var b := Book.read(ROOT.path_join("Tides.md"))
	_ok(b.title == "Low Tides" and b.author == "Ann Other" and b.blurb == "Buy it.", "its title, author and back cover")
	_ok(_heads(b.sections("paperback")) == ["Thanks", "Salt", "The Sea at Night", "After"],
		"its pages and chapters in the order printed, by their names (%s)" % str(_heads(b.sections("paperback"))))
	_ok(b.sections("paperback")[1].words.strip_edges() == "One." and b.sections("hardcover")[1].words.strip_edges()
		== "One, bound.",
		"a chapter bound in one binding is in it, and another is in the other's place")
	_ok(_heads(b.sections("ebook")) == ["Thanks", "The Sea at Night", "After"], "control: neither is in a third (%s)"
		% str(_heads(b.sections("ebook"))))
	var was := b.stamp("ebook")
	Files.write_text(ROOT.path_join("Tides/b/01-salt.md"), "One, bound again.\n")
	var now := Book.read(ROOT.path_join("Tides.md"))
	_ok(now.stamp("ebook") == was and now.stamp("hardcover") != b.stamp("hardcover"),
		"a chapter changed makes the bindings it is in stale (control: not the others)")


func _heads(all: Array[Book.Section]) -> Array:
	return all.map(func(s: Book.Section) -> String: return s.heading)


func _printed() -> void:
	_ok(Book.printed("<!-- speaker: Ann -->\nShe came <!-- hesitation --> home, [held]{drawn} <!-- x -->.\n<!-- note\ntwo -->\nThen.\n")
		== "She came home, held.\nThen.\n", "marks taken out as if never there: %s"
		% JSON.stringify(Book.printed("<!-- speaker: Ann -->\nShe came <!-- hesitation --> home, [held]{drawn} <!-- x -->.\n<!-- note\ntwo -->\nThen.\n")))
	_ok(Book.printed("a < b, *so*") == "a < b, *so*", "control: words with none are as they were")


func _counts() -> void:
	var got := Book.filled(PackedStringArray(["one two ${WORD_COUNT_IN_WORDS} three",
		"four\n\n> [mend this]\n\nfive ${OTHER} ${X:six}"]))
	_ok(got[0] == "one two ten three" and got[1].ends_with("five ${OTHER} six"),
		"how many words are printed, said in words and counted itself (%s)" % str(got))
	got = Book.filled(PackedStringArray(["a b c ${NOTE_POSITION_IN_WORDS}\n\n> [mend this]"]))
	_ok(got[0].begins_with("a b c four"), "how many stand before the note in brackets (%s)" % got[0])
	_ok(Book.number(31990) == "thirty-one thousand nine hundred and ninety" and Book.number(5007) == "five thousand and seven",
		"a number as a book writes it")


func _smart() -> void:
	_ok(Book.smart("\"Don't,\" she said, \"'tis '90s.\"") == "“Don’t,” she said, “’tis ’90s.”", "quotes turned: %s"
		% Book.smart("\"Don't,\" she said, \"'tis '90s.\""))
	_ok(Book.smart("*\"Go,\"* he said - \"*now*.\"") == "*“Go,”* he said - “*now*.”", "...through italics: %s"
		% Book.smart("*\"Go,\"* he said - \"*now*.\""))
	_ok(Book.smart("the Joneses' 'house'") == "the Joneses’ ‘house’", "...and one inside another")


func _pieces() -> void:
	var p := Book.pieces("One\nline.\n\n> a\n> b\n\n---\n\n## Later\nTwo.\n")
	_ok(p.map(func(x: Book.Piece) -> String: return x.what) == ["text", "quote", "break", "heading", "text"]
		and p[0].lines[0] == "One line." and p[1].lines == PackedStringArray(["a", "b"]),
			"paragraphs, a quote's lines, a break, a heading")
	_ok(Book.runs("a *b* **c** 2 * 3 * 4") == [["a ", false, false], ["b", true, false], [" ", false, false], ["c", false, true],
		[" 2 * 3 * 4", false, false]], "italics and bold as runs (control: a sum is no italics) %s"
			% str(Book.runs("a *b* **c** 2 * 3 * 4")))
