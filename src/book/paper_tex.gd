extends RefCounted
class_name PaperTex

## PaperTex - a paper's pages ([Paper]) written for TeX, which [PaperBake] runs: the page its Word file asks for, set in type of
## the same widths beside the source, its lines broken where words end and never inside one, so the two come to about as many
## pages.
##
## Pure: a worker's.
##
## Test: tests/book/paper_tex_unit.gd.

## How far a face hangs under its line, of its size.
const UNDER := 0.22
const HEAD := """\\documentclass{article}
\\usepackage[paperwidth=%sin,paperheight=%sin,margin=%sin,bottom=%sin,headheight=0.2in,headsep=%sin,footskip=%sin]{geometry}
\\usepackage{fontspec}
\\setmainfont{roman.ttf}[%s]
\\newfontfamily{\\spare}{roman.ttf}[Path=./,FakeSlant=0.18]
\\usepackage[hidelinks]{hyperref}
\\hypersetup{pdftitle={%s},pdfauthor={%s}}
\\frenchspacing\\raggedbottom\\widowpenalty=10000\\clubpenalty=10000\\hyphenpenalty=10000\\exhyphenpenalty=0
\\tolerance=9999\\emergencystretch=3em\\parskip=0pt\\parindent=0pt\\lineskiplimit=-\\maxdimen
\\topskip=%spt\\maxdepth=\\maxdimen
\\makeatletter
\\def\\numbered{%s}
\\def\\ps@paper{\\def\\@oddhead{%s}\\def\\@oddfoot{%s}\\let\\@evenhead\\@oddhead\\let\\@evenfoot\\@oddfoot}
\\makeatother
\\pagestyle{paper}
\\begin{document}
"""


## What TeX is given to set [param paper]: file name -> its text, or a font's bytes.
static func files(paper: Paper) -> Dictionary:
	var face: Dictionary = Paper.FACES[String(paper.look("face"))]
	var out := {"pages.tex": source(paper)}
	for name: String in ["roman", "italic", "bold", "both"]:
		var font := Fonts.face(String(face[name])) as FontFile if face.has(name) else null
		if font != null:
			out[name + ".ttf"] = font.data
	return out


static func source(paper: Paper) -> String:
	var face: Dictionary = Paper.FACES[String(paper.look("face"))]
	var page: Vector2 = Paper.PAGES[String(paper.look("page"))]["size"]
	var margin := float(paper.look("margin"))
	var bold := "BoldFont=bold.ttf" if face.has("bold") else "BoldFont=roman.ttf,BoldFeatures={FakeBold=1.6}"
	var both := ""
	if face.has("both"):
		both = "BoldItalicFont=both.ttf"
	elif face.has("italic"):
		both = "BoldItalicFont=italic.ttf,BoldItalicFeatures={FakeBold=1.6}"
	else:
		both = "BoldItalicFont=%s,BoldItalicFeatures={FakeSlant=0.18}" % ("bold.ttf" if face.has("bold") else "roman.ttf")
	var numbers := String(paper.look("numbers"))
	var number := "\\hfil\\thepage\\hfil" if numbers.ends_with("center") else "\\hfil\\thepage"
	# (a page is as full as Word fills it: a line's whole height counts, what hangs under its last words too)
	var size := float(paper.look("size"))
	var spacing := float(paper.look("spacing"))
	var tall := float(face["line"])
	var hangs := UNDER * size
	var foot := margin + hangs / 72.0
	var out := HEAD % [_n(page.x), _n(page.y), _n(margin), _n(foot), _n(maxf(margin - 0.72, 0.05)), _n(maxf(foot - 0.55, 0.2)),
		",".join(PackedStringArray(["Path=./", bold, both, "ItalicFont=italic.ttf" if face.has("italic")
			else "ItalicFont=roman.ttf,ItalicFeatures={FakeSlant=0.18}"])),
		BookTex.tex(paper.title), BookTex.tex(paper.author), _n(size * tall * spacing - hangs), number, "\\numbered"
			if numbers.begins_with("header") else "",
		"\\numbered" if numbers.begins_with("footer") else ""]
	var gap := float(paper.look("gap"))
	var indent := float(paper.look("indent")) * 72.0
	var ragged := "" if bool(paper.look("justify")) else "\\rightskip=0pt plus 1fil"
	var italic := Fonts.face(String(face["italic"])) if face.has("italic") else null
	var alone := bool(paper.look("title_page"))
	var titled := paper.title_lines()
	for i in titled.size():
		var name := String(titled[i][0])
		var big := size
		var how := ""
		if alone:
			how = "\\bfseries" if name in ["title", "subtitle"] else ""
			out += "\\vspace*{%spt}" % _n(float(paper.look("drop"))) if i == 0 else ""
		else:
			big = float(paper.look("title_size")) if name == "title" else maxf(float(paper.look("title_size")) - 3.0, size) \
				if name == "subtitle" else size
			how = "\\bfseries" if name == "title" else "\\itshape" if name == "subtitle" else ""
			out += "\\vspace{12pt}" if not name in ["title", "subtitle", "date"] and i > 0 else ""
		out += _par(line(String(titled[i][1]), italic), big, big * tall * (spacing if alone else 1.0), how + "\\centering",
			(4.0 if name == "title" else 0.0) if not alone else 0.0)
	if not titled.is_empty():
		out += "\\clearpage\n" if alone else "\\vspace{24pt}\n"
	var small := float(paper.look("appendix_size"))
	var hang := indent if bool(paper.look("hanging")) else 0.0
	for b in paper.blocks():
		var words := line(b.text, italic)
		var lead := size * tall * spacing
		out += "\\clearpage\n" if b.fresh else ""
		match b.what:
			"heading":
				var head := paper.head(b.rank)
				out += "\\vspace{%spt}" % _n(float(paper.look("head_gap"))) if not b.fresh else ""
				out += _par(words, size, lead, ("\\bfseries" if bool(head[1]) else "") + ("\\itshape" if bool(head[2]) else "")
					+ ("\\centering" if bool(head[0]) or b.center else ragged), 0.0 if spacing > 1.0 else 6.0, "\\nobreak")
			"rule":
				out += "\\par\\noindent\\hrulefill\\par\\vspace{%spt}\n" % _n(gap)
			"quote":
				out += _par(words, size, lead, ragged + "\\leftskip=%spt" % _n(maxf(indent, 18.0)), gap)
			"item":
				out += _par("\\llap{%s\\hskip 0.6em}%s"
					% ["•" if not b.mark.left(1).is_valid_int() else BookTex.tex(b.mark), words],
					size, lead, ragged + "\\leftskip=%spt" % _n(36.0 + 18.0 * b.rank), gap / 2.0)
			_:
				match b.section:
					"references":
						out += _par(words, size, lead, ragged + "\\leftskip=%spt\\parindent=-%spt" % [_n(hang), _n(hang)], gap
							/ 2.0)
					"appendix":
						out += _par(words, small, small * tall * spacing, ragged, gap / 2.0)
					_:
						out += _par(words, size, lead, ragged + "\\parindent=%spt" % _n(indent), gap)
	return out + "\\end{document}\n"


# A paragraph of [param words] at [param size] on lines [param lead] apart, set [param how], [param after] points under it.
static func _par(words: String, size: float, lead: float, how: String, after: float, keep := "") -> String:
	return "{\\fontsize{%s}{%s}\\selectfont%s\\relax\\indent %s\\par}%s\\vspace{%spt}\n" % [_n(size), _n(lead), how, words, keep,
		_n(after)]


## [param text] as TeX sets it: its italics in [param italic]'s letters, its links live, a long address broken where it may be.
static func line(text: String, italic: Font = null) -> String:
	var out := PackedStringArray()
	for s: Array in Paper.spans(text):
		var lines := PackedStringArray()
		for part in String(s[0]).split("\n"):
			lines.append(_addressed(part, italic if bool(s[1]) else null))
		var says := "\\hfil\\break ".join(lines)
		says = "\\emph{%s}" % says if bool(s[1]) else says
		says = "\\textbf{%s}" % says if bool(s[2]) else says
		out.append("\\href{%s}{%s}" % [_address(String(s[3])), says] if not String(s[3]).is_empty() else says)
	return "".join(out)


static func _addressed(text: String, italic: Font) -> String:
	var out := PackedStringArray()
	for word in text.split(" "):
		if not word.contains("://"):
			out.append(BookTex.tex(word, italic))
			continue
		var says := ""
		for c in word:
			says += BookTex.tex(c, italic) + ("\\allowbreak{}" if c in ["/", "-", "_", ".", "?", "=", "&"] else "")
		out.append(says)
	return " ".join(out)


static func _address(to: String) -> String:
	return to.replace("\\", "").replace("%", "\\%").replace("#", "\\#").replace("{", "").replace("}", "")


static func _n(v: float) -> String:
	return String.num(v, 3)
