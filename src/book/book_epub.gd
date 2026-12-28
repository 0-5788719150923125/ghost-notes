extends RefCounted
class_name BookEpub

## BookEpub - a book ([Book]) as an EPUB 3: a page of text for each chapter and page, a list of them a reader's device shows, and
## the cover. Written whole with nothing but what the engine has, so it is made anywhere the app runs.
##
## Pure but for [method write]: a worker's.
##
## Test: tests/book/book_epub_unit.gd.

const STYLE := """body { margin: 0 5%; line-height: 1.45; }
h1 { font-weight: normal; text-align: center; margin: 3em 0 2em; page-break-before: always; }
h2 { font-weight: normal; text-align: center; margin: 2em 0 1em; }
p { margin: 0; text-align: justify; }
.indented p + p { text-indent: 1.4em; }
.parted p { margin: 0 0 1em; }
blockquote { margin: 1em 2em; font-style: italic; }
blockquote p, .indented blockquote p + p { text-align: left; text-indent: 0; margin: 0 0 0.4em; }
.break { text-align: center; text-indent: 0; margin: 1.4em 0; }
.title { text-align: center; margin-top: 25%; }
.title p { text-align: center; text-indent: 0; margin: 1em 0; }
"""
const CONTAINER := """<?xml version="1.0" encoding="UTF-8"?>
<container version="1.0" xmlns="urn:oasis:names:tc:opendocument:xmlns:container">
<rootfiles><rootfile full-path="OEBPS/book.opf" media-type="application/oebps-package+xml"/></rootfiles>
</container>
"""


## Every file of [param book] in [param binding] by its place in the archive, words but for the cover's picture ([param cover], a
## JPEG's bytes; empty for none), dated [param when] (`2026-01-31T00:00:00Z`).
static func files(book: Book, binding: String, cover: PackedByteArray, when: String) -> Dictionary:
	var out := {"META-INF/container.xml": CONTAINER, "OEBPS/style.css": STYLE}
	var way := String(book.setting("paragraphs"))
	var items := PackedStringArray()
	var spine := PackedStringArray()
	var listed := PackedStringArray()
	if not cover.is_empty():
		out["OEBPS/cover.jpg"] = cover
		out["OEBPS/cover.xhtml"] = _page("Cover", "<div style=\"text-align:center\"><img src=\"cover.jpg\" alt=\"Cover\" style=\"max-width:100%;max-height:100%\"/></div>", way)
		items.append("<item id=\"cover-image\" href=\"cover.jpg\" media-type=\"image/jpeg\" properties=\"cover-image\"/>")
		items.append("<item id=\"cover\" href=\"cover.xhtml\" media-type=\"application/xhtml+xml\"/>")
		spine.append("<itemref idref=\"cover\"/>")
	var front := "<div class=\"title\"><h1>%s</h1>" % _x(Book.smart(book.title))
	for line: String in [book.subtitle, book.author]:
		if not line.is_empty():
			front += "<p>%s</p>" % _x(Book.smart(line))
	out["OEBPS/title.xhtml"] = _page(book.title, front + "</div>", way)
	items.append("<item id=\"title\" href=\"title.xhtml\" media-type=\"application/xhtml+xml\"/>")
	spine.append("<itemref idref=\"title\"/>")
	var n := 0
	for s in book.sections(binding):
		n += 1
		var name := "part%03d" % n
		out["OEBPS/%s.xhtml" % name] = _page(s.heading, "<h1>%s</h1>\n%s"
			% [_x(s.heading), body(s.words, String(book.setting("breaks")))],
			way)
		items.append("<item id=\"%s\" href=\"%s.xhtml\" media-type=\"application/xhtml+xml\"/>" % [name, name])
		spine.append("<itemref idref=\"%s\"/>" % name)
		listed.append("<li><a href=\"%s.xhtml\">%s</a></li>" % [name, _x(s.heading)])
	out["OEBPS/nav.xhtml"] = _page("Contents", "<nav epub:type=\"toc\" id=\"toc\"><h1>Contents</h1><ol>%s</ol></nav>"
		% "\n".join(listed), way)
	# (a book is told from another by what it is called, by whom and in which binding: made again it is the same book)
	var id := (book.title + "\n" + book.author + "\n" + binding).md5_text()
	var uuid := "urn:uuid:%s-%s-%s-%s-%s" % [id.substr(0, 8), id.substr(8, 4), id.substr(12, 4), id.substr(16, 4), id.substr(20)]
	out["OEBPS/book.opf"] = """<?xml version="1.0" encoding="UTF-8"?>
<package xmlns="http://www.idpf.org/2007/opf" version="3.0" unique-identifier="id">
<metadata xmlns:dc="http://purl.org/dc/elements/1.1/">
<dc:identifier id="id">%s</dc:identifier>
<dc:title>%s</dc:title>
<dc:language>en</dc:language>
<dc:creator>%s</dc:creator>
<meta property="dcterms:modified">%s</meta>
</metadata>
<manifest>
<item id="nav" href="nav.xhtml" media-type="application/xhtml+xml" properties="nav"/>
<item id="style" href="style.css" media-type="text/css"/>
%s
</manifest>
<spine>
%s
</spine>
</package>
""" % [uuid, _x(Book.smart(book.title)), _x(Book.smart(book.author) if not book.author.is_empty() else "Unknown"), when,
		"\n".join(items), "\n".join(spine)]
	return out


## A section's words [param text] as paragraphs, a scene break shown as [param breaks] says ([constant Book.FIELDS]).
static func body(text: String, breaks: String) -> String:
	var out := PackedStringArray()
	for p in Book.pieces(text):
		match p.what:
			"text":
				out.append("<p>%s</p>" % line(p.lines[0]))
			"heading":
				out.append("<h2>%s</h2>" % line(p.lines[0]))
			"quote":
				var said := PackedStringArray()
				for l in p.lines:
					said.append("<p>%s</p>" % (line(l) if not l.is_empty() else "&#160;"))
				out.append("<blockquote>%s</blockquote>" % "".join(said))
			"break":
				if breaks != "none":
					out.append("<p class=\"break\">%s</p>" % ("* * *" if breaks == "stars" else "&#160;"))
	return "\n".join(out)


## One line with its italics and bold.
static func line(text: String) -> String:
	var out := ""
	for r: Array in Book.runs(text):
		var said := _x(String(r[0]))
		if bool(r[1]):
			said = "<em>%s</em>" % said
		out += "<strong>%s</strong>" % said if bool(r[2]) else said
	return out


static func _page(title: String, inside: String, way: String) -> String:
	return """<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE html>
<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops" xml:lang="en" lang="en">
<head><title>%s</title><link rel="stylesheet" type="text/css" href="style.css"/></head>
<body class="%s">
%s
</body>
</html>
""" % [_x(title), way, inside]


static func _x(text: String) -> String:
	return text.xml_escape(true)


## [param all] ([method files]) packed at [param path]: "" once written, else why not.
static func write(path: String, all: Dictionary) -> String:
	# (a reader looks for what the file is at its very beginning, not packed)
	var files_in := {"mimetype": "application/epub+zip".to_ascii_buffer()}
	for name: String in all:
		files_in[name] = all[name] if all[name] is PackedByteArray else String(all[name]).to_utf8_buffer()
	return Files.write_bytes(path, Zipped.of(files_in, PackedStringArray(["mimetype"])))
