extends "res://tests/unit_ok_case.gd"

## A book as an EPUB (src/book/book_epub.gd): a unit of tests/book/book_units_check.gd (`-- --only=book_epub_unit`)
##
## - what it is stands first in the archive, not packed; every file its manifest names is in it, and every page is sound XML.
## - words that are markup are written as words (control: italics are the book's own).
## - the cover is in it where there is one (control: with none, nothing names it).

const ROOT := "user://book_epub_unit"


func _init() -> void:
	Files.remove_tree(ROOT)
	var b := Book.new()
	b.title = "Salt & \"Sand\""
	b.author = "Ann Other"
	for i in 2:
		var s := Book.Section.new()
		s.heading = "Part %d" % (i + 1)
		s.words = "Fish < fowl & *both*.\n\n> one\n> two\n\n---\n\nEnd."
		b.all.append(s)
	var path := ROOT.path_join("b.epub")
	var cover := PackedByteArray([1, 2, 3])
	_ok(BookEpub.write(path, BookEpub.files(b, "ebook", cover, "2026-01-01T00:00:00Z")).is_empty(), "it is written")
	var raw := FileAccess.get_file_as_bytes(path)
	_ok(raw.slice(30, 38).get_string_from_ascii() == "mimetype"
		and raw.slice(38, 58).get_string_from_ascii() == "application/epub+zip", "what it is stands first, not packed")
	var zip := ZIPReader.new()
	_ok(zip.open(path) == OK, "it opens")
	var names := zip.get_files()
	var opf := zip.read_file("OEBPS/book.opf").get_string_from_utf8()
	var there := true
	for m in RegEx.create_from_string("href=\"([^\"]+)\"").search_all(opf):
		there = there and names.has("OEBPS/" + m.get_string(1))
	_ok(there and names.has("OEBPS/cover.jpg"), "every file its manifest names is in it")
	var sound := true
	for n in names:
		if n.ends_with("html") or n.ends_with(".opf"):
			sound = sound and _sound(zip.read_file(n))
	_ok(sound, "every page is sound XML")
	_ok(not _sound("<a><b></a>".to_utf8_buffer()), "control: a page that is not is seen")
	_ok(zip.read_file("OEBPS/part001.xhtml").get_string_from_utf8().contains("Fish &lt; fowl &amp; <em>both</em>."),
		"words that are markup are words, italics are italics")
	zip.close()
	_ok(not String(BookEpub.files(b, "ebook", PackedByteArray(), "")["OEBPS/book.opf"]).contains("cover"),
		"control: with no cover nothing names one")
	Files.remove_tree(ROOT)
	print("book_epub_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# Every element of the page closed by its own name.
static func _sound(bytes: PackedByteArray) -> bool:
	var x := XMLParser.new()
	if x.open_buffer(bytes) != OK:
		return false
	var open := PackedStringArray()
	while x.read() == OK:
		if x.get_node_type() == XMLParser.NODE_ELEMENT and not x.is_empty():
			open.append(x.get_node_name())
		elif x.get_node_type() == XMLParser.NODE_ELEMENT_END:
			if open.is_empty() or open[-1] != x.get_node_name():
				return false
			open.remove_at(open.size() - 1)
	return open.is_empty()
