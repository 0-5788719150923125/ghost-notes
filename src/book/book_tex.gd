extends RefCounted
class_name BookTex

## BookTex - a book's pages ([Book]) written for TeX, which sets them: a title page, the pages before the chapters, a list of the
## chapters, each chapter under its heading on a new page, and the pages after them, in the book's own type on its own size of
## page. [BookBake] runs it (XeLaTeX, of ghost's own TeX), twice where there is a list of chapters to number.
##
## THE TYPE IS THE FONT'S OWN FILE beside the source ([method fonts]): what is printed never depends on what a machine has
## installed, and every font is in the PDF, as a printer asks. A letter the italic has none of is the roman's, slanted.
##
## Pure: a worker's.
##
## Test: tests/book/book_tex_unit.gd.

## The faces a page is set in ([constant Book.FIELDS]' `face`), and the italic of each; one with none is slanted.
const FACES := {
	"book": {"roman": "res://data/fonts/cards/EBGaramond-Variable.ttf",
		"italic": "res://data/fonts/cards/EBGaramond-Italic-Variable.ttf"},
	"fell": {"roman": "res://data/fonts/cards/IMFellEnglish-Regular.ttf",
		"italic": "res://data/fonts/cards/IMFellEnglish-Italic.ttf"},
	"typed_plain": {"roman": "res://data/fonts/cards/CourierPrime-Regular.ttf",
		"bold": "res://data/fonts/cards/CourierPrime-Bold.ttf"},
}
## The page's margins (inches): at the spine, at the outer edge, over and under the words.
const INNER := 0.875
const OUTER := 0.625
const OVER := 0.75
const UNDER := 0.9
## The room at the spine a thicker book needs: from how many pages, and how much (inches).
const THICK := [[0, 0.875], [500, 1.0]]
## What TeX reads as its own, and how it is written as itself.
const SPECIAL := {"\\": "\\textbackslash{}", "{": "\\{", "}": "\\}", "$": "\\$", "&": "\\&", "#": "\\#", "%": "\\%", "_": "\\_",
	"~": "\\textasciitilde{}", "^": "\\textasciicircum{}"}

const HEAD := """\\documentclass[11pt,twoside,openany]{book}
\\usepackage[paperwidth=%sin,paperheight=%sin,inner=%sin,outer=%sin,top=%sin,bottom=%sin,footskip=0.4in]{geometry}
\\usepackage{fontspec}
\\setmainfont{%s}[%s]
\\newfontfamily{\\spare}{roman.ttf}[Path=./,FakeSlant=0.18]
\\frenchspacing\\raggedbottom\\emergencystretch=3em
\\widowpenalty=10000\\clubpenalty=10000
\\setlength{\\parindent}{%s}\\setlength{\\parskip}{%s}
\\makeatletter
\\newcommand{\\opened}[1]{\\clearpage\\thispagestyle{plain}\\vspace*{0.7in}%%
{\\centering\\fontsize{%s}{%s}\\selectfont #1\\par}\\vspace{0.45in}\\@afterindentfalse\\@afterheading}
\\newcommand{\\listed}[1]{\\addcontentsline{toc}{chapter}{#1}}
\\newcommand{\\inside}[1]{\\par\\addvspace{1.2\\baselineskip}{\\centering\\itshape #1\\par}\\nobreak\\addvspace{0.6\\baselineskip}\\@afterindentfalse\\@afterheading}
\\newcommand{\\parted}[1]{\\par\\addvspace{\\baselineskip}{\\centering #1\\par}\\addvspace{\\baselineskip}\\@afterindentfalse\\@afterheading}
\\newenvironment{quoted}{\\par\\addvspace{0.7\\baselineskip}\\begingroup\\leftskip=0.35in\\rightskip=0.35in plus 1fil\\parindent=0pt\\parskip=0.35\\baselineskip\\itshape}{\\par\\endgroup\\addvspace{0.7\\baselineskip}\\@afterindentfalse\\@afterheading}
\\renewcommand*{\\l@chapter}[2]{\\par\\noindent #1\\nobreak\\leaders\\hbox to 0.5em{\\hss.\\hss}\\hfill\\nobreak #2\\par}
\\makeatother
\\pagestyle{plain}
\\begin{document}
\\fontsize{%s}{%s}\\selectfont
"""


## [param book]'s pages in [param binding] as a TeX file, its fonts beside it by the names [method fonts] gives them; [param
## pages] how many it is known to have, for the room at its spine (0: not known).
static func source(book: Book, binding: String, pages := 0) -> String:
	var trim: Vector2 = (Binding.TRIMS.get(String(book.setting("trim")), Binding.TRIMS["6x9"]) as Dictionary)["size"]
	var size := float(book.setting("size"))
	var lead := size * 1.32
	var apart := String(book.setting("paragraphs")) == "parted"
	var inner := INNER
	for step: Array in THICK:
		inner = float(step[1]) if pages >= int(step[0]) else inner
	var face := _face(book)
	var options := PackedStringArray(["Path=./", "ItalicFont=italic.ttf" if face.has("italic") else "AutoFakeSlant=0.18",
		"BoldFont=bold.ttf" if face.has("bold") else "BoldFont=roman.ttf,BoldFeatures={FakeBold=1.6}"])
	var out := HEAD \
		% [String.num(trim.x), String.num(trim.y), String.num(inner), String.num(OUTER), String.num(OVER), String.num(UNDER),
		"roman.ttf", ",".join(options), "0pt" if apart else "1.4em", "%.2fpt plus 1pt" % (lead * 0.8) if apart
			else "0pt plus 0.5pt",
		String.num(size * 1.6, 1), String.num(size * 2.0, 1), String.num(size, 1), String.num(lead, 2)]
	out += "\\thispagestyle{empty}\\vspace*{1.6in}{\\centering{\\fontsize{%s}{%s}\\selectfont %s\\par}" \
		% [String.num(size * 2.6, 1), String.num(size * 3.1, 1), tex(Book.smart(book.title))]
	if not book.subtitle.is_empty():
		out += "\\vspace{0.25in}{\\itshape %s\\par}" % tex(Book.smart(book.subtitle))
	out += "\\vfill %s\\par}\\vspace*{0.4in}\n" % tex(Book.smart(book.author))
	var sections := book.sections(binding)
	var italic := Fonts.face(String(face["italic"])) if face.has("italic") else null
	var begun := false
	for s in sections:
		if s.chapter and not begun:
			begun = true
			if bool(book.setting("contents")):
				out += "\\opened{Contents}\\makeatletter\\parskip=0.3\\baselineskip\\@starttoc{toc}\\makeatother\n" \
					+ "\\setlength{\\parskip}{%s}\n" % ("%.2fpt plus 1pt" % (lead * 0.8) if apart else "0pt plus 0.5pt")
		out += "\\opened{%s}%s\n%s\n" % [tex(s.heading), "\\listed{%s}" % tex(s.heading) if s.chapter else "",
			body(s.words, String(book.setting("breaks")), italic)]
	return out + "\\end{document}\n"


## A section's words [param text] as TeX, a scene break shown as [param breaks] says ([constant Book.FIELDS]), its italics in
## [param italic] (null: not asked what letters it has).
static func body(text: String, breaks: String, italic: Font = null) -> String:
	var out := PackedStringArray()
	for p in Book.pieces(text):
		match p.what:
			"text":
				out.append(line(p.lines[0], italic) + "\n")
			"heading":
				out.append("\\inside{%s}" % line(p.lines[0], italic, true))
			"quote":
				var said := PackedStringArray()
				for l in p.lines:
					said.append(line(l, italic, true) if not l.is_empty() else "\\vspace{0.5\\baselineskip}")
				out.append("\\begin{quoted}\n%s\n\\end{quoted}" % "\n\n".join(said))
			"break":
				if breaks != "none":
					out.append("\\parted{%s}" % ("*\\quad *\\quad *" if breaks == "stars" else "\\strut"))
	return "\n".join(out)


## One line with its italics and bold, set in [param italic] throughout where [param slanted] (its own italics then upright).
static func line(text: String, italic: Font = null, slanted := false) -> String:
	var out := ""
	for r: Array in Book.runs(text):
		var said := tex(String(r[0]), italic if bool(r[1]) != slanted else null)
		if bool(r[1]):
			said = "\\emph{%s}" % said
		out += "\\textbf{%s}" % said if bool(r[2]) else said
	return out


## [param text] as TeX prints it as written, a letter [param face] has none of set in the spare one.
static func tex(text: String, face: Font = null) -> String:
	var out := PackedStringArray()
	for c in text:
		var lacks := face != null and c.unicode_at(0) > 0x7f and not face.has_char(c.unicode_at(0))
		out.append("{\\spare %s}" % c if lacks else String(SPECIAL.get(c, c)))
	return "".join(out)


static func _face(book: Book) -> Dictionary:
	return FACES.get(String(book.setting("face")), FACES["book"])


## The fonts [method source] names, file name -> bytes.
static func fonts(book: Book) -> Dictionary:
	var out := {}
	for name: String in _face(book):
		var font := Fonts.face(String(_face(book)[name])) as FontFile
		if font != null:
			out[name + ".ttf"] = font.data
	return out


## What TeX's log [param log] says of a run: `{pages, error, missing}` - how many pages it set, what stopped it ("" for nothing),
## and the letters its type has none of.
static func told(log: String) -> Dictionary:
	var pages := RegEx.create_from_string("Output written on [\\s\\S]*?\\((\\d+)\\s+pages?").search(log)
	var error := RegEx.create_from_string("(?m)^! (.*(?:\\n(?!l\\.).*)?)").search(log)
	var missing := PackedStringArray()
	for m in RegEx.create_from_string("Missing character: There is no (\\S+)").search_all(log):
		if not missing.has(m.get_string(1)):
			missing.append(m.get_string(1))
	return {"pages": int(pages.get_string(1)) if pages != null else 0,
		"error": error.get_string(1).replace("\n", " ").strip_edges() if error != null else "", "missing": missing}
