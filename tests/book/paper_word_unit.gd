extends "res://tests/unit_ok_case.gd"

## A paper as a Word document (src/book/paper_word.gd): a unit of tests/book/book_units_check.gd (`-- --only=paper_word_unit`)
##
## - every part of it is XML, every part named is there, and every style a paragraph asks for is one it has.
## - italics, bold, a break and a link are Word's own, and what XML reads as its own is written as itself.
## - each numbered list counts from its own first number, bullets do not count, and one inside another is a list of its own.
## - the page's number stands where the style says (control: with none, there is no such part), the title page is parted from the
##   words by a page (control: over the words, it is not).


func _init() -> void:
	var p := Paper.new()
	p.title = "Salt & <Sea>"
	p.author = "Ann Other"
	p.words = "A *b* **c** & d.  \nOn [e](https://f.g/?h&i).\n\n1. one\n   - in\n2. two\n\nBetween.\n\n4. four\n\n> said\n\n## References\n\nReed.\n"
	var f := PaperWord.files(p, "2026-01-01T00:00:00Z")
	var whole := true
	for name: String in f:
		var x := XMLParser.new()
		x.open_buffer(String(f[name]).to_utf8_buffer())
		var deep := 0
		while x.read() == OK:
			deep += 1 if x.get_node_type() == XMLParser.NODE_ELEMENT and not x.is_empty() else 0
			deep -= 1 if x.get_node_type() == XMLParser.NODE_ELEMENT_END else 0
		whole = whole and deep == 0
	_ok(whole, "every part is XML that closes")
	for m in RegEx.create_from_string("PartName=\"/([^\"]+)\"").search_all(String(f["[Content_Types].xml"])):
		_ok(f.has(m.get_string(1)), "%s is there" % m.get_string(1))
	var doc := String(f["word/document.xml"])
	for m in RegEx.create_from_string("w:pStyle w:val=\"([^\"]+)\"").search_all(doc + String(f["word/footer1.xml"])):
		if not String(f["word/styles.xml"]).contains("w:styleId=\"%s\"" % m.get_string(1)):
			_ok(false, "the style %s is one it has" % m.get_string(1))
	_ok(doc.contains("<w:rPr><w:i/></w:rPr><w:t xml:space=\"preserve\">b<") and doc.contains("<w:rPr><w:b/></w:rPr>")
		and doc.contains("<w:br/>") and doc.contains("HYPERLINK &quot;https://f.g/?h&amp;i&quot;"),
			"italics, bold, a break and a link")
	_ok(doc.contains("Salt &amp; &lt;Sea&gt;"), "XML's own marks as themselves")
	var ids := PackedStringArray()
	for m in RegEx.create_from_string("w:ilvl w:val=\"(\\d)\"/><w:numId w:val=\"(\\d)\"").search_all(doc):
		ids.append(m.get_string(1) + ":" + m.get_string(2))
	_ok(ids == PackedStringArray(["0:1", "1:2", "0:1", "0:3"]),
		"a list goes on round the one inside it, and one begun anew is another %s"
		% str(ids))
	var kinds := String(f["word/numbering.xml"])
	_ok(kinds.contains("<w:startOverride w:val=\"4\"/>")
		and kinds.contains("w:numId=\"2\"><w:abstractNumId w:val=\"0\"/></w:num>"),
		"it counts from its own first number, and bullets do not")
	_ok(doc.contains("w:footerReference") and not doc.contains("<w:pStyle w:val=\"BodyText\"/><w:pageBreakBefore/>"),
		"its number at the foot (control: the words follow their title)")
	p.block = {"style": "apa7"}
	f = PaperWord.files(p, "2026-01-01T00:00:00Z")
	_ok(f.has("word/header1.xml") and not f.has("word/footer1.xml")
		and String(f["word/document.xml"]).contains("<w:pStyle w:val=\"BodyText\"/><w:pageBreakBefore/>"),
		"APA's number at the head, and its title on a page of its own")
	p.block = {"style": "story"}
	f = PaperWord.files(p, "2026-01-01T00:00:00Z")
	_ok(not f.has("word/header1.xml") and not f.has("word/footer1.xml"), "control: with no numbers there is no such part")
	print("paper_word_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)
