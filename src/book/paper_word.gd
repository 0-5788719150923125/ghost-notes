extends RefCounted
class_name PaperWord

## PaperWord - a paper ([Paper]) as a Word document: each kind of paragraph a style of its own, so whoever opens it can restyle it
## whole, its lists real lists, its page's number a field and its title the file's. Written here, with no program asked.
##
## Pure but for [method write].
##
## Test: tests/book/paper_word_unit.gd.

const W := "xmlns:w=\"http://schemas.openxmlformats.org/wordprocessingml/2006/main\" xmlns:r=\"http://schemas.openxmlformats.org/officeDocument/2006/relationships\""
const HEAD := "<?xml version=\"1.0\" encoding=\"UTF-8\" standalone=\"yes\"?>\n"
const TYPES := "application/vnd.openxmlformats-officedocument.wordprocessingml."
const RELS := "http://schemas.openxmlformats.org/officeDocument/2006/relationships/"
## The style a block's words are in, by its section and what it is.
const BLOCKS := {"para": "BodyText", "quote": "Quote", "item": "ListParagraph", "references": "Bibliography",
	"appendix": "Appendix"}
## The style a line of the title block is in; any other is the Author's.
const TITLES := {"title": "Title", "subtitle": "Subtitle", "date": "Date"}


## The document [param paper] is, made at [param when] (UTC, ISO): file name -> text, in the order they are packed.
static func files(paper: Paper, when: String) -> Dictionary:
	var numbers := String(paper.look("numbers"))
	var where := numbers.get_slice("_", 0)                 # header, footer or none
	var lists: Array[Vector3i] = []                        # each list's own numbering: whether it counts, how deep, from what
	var body := _body(paper, lists)
	var size: Vector2 = Paper.PAGES[String(paper.look("page"))]["size"]
	var margin := _twips(float(paper.look("margin")) * 72.0)
	var sect := "<w:sectPr>%s<w:pgSz w:w=\"%d\" w:h=\"%d\"/><w:pgMar w:top=\"%d\" w:right=\"%d\" w:bottom=\"%d\" w:left=\"%d\" w:header=\"720\" w:footer=\"720\" w:gutter=\"0\"/></w:sectPr>" \
		% ["<w:%sReference w:type=\"default\" r:id=\"rId3\"/>" % where if where != "none" else "", _twips(size.x * 72.0),
		_twips(size.y * 72.0), margin, margin, margin, margin]
	var out := {
		"[Content_Types].xml": HEAD
			+ "<Types xmlns=\"http://schemas.openxmlformats.org/package/2006/content-types\"><Default Extension=\"rels\" ContentType=\"application/vnd.openxmlformats-package.relationships+xml\"/><Default Extension=\"xml\" ContentType=\"application/xml\"/>"
			+ _type("word/document.xml", TYPES + "document.main+xml") + _type("word/styles.xml", TYPES + "styles+xml")
			+ _type("word/numbering.xml", TYPES + "numbering+xml") + _type("word/settings.xml", TYPES + "settings+xml")
			+ (_type("word/%s1.xml" % where, TYPES + where + "+xml") if where != "none" else "")
			+ _type("docProps/core.xml", "application/vnd.openxmlformats-package.core-properties+xml") + "</Types>",
		"_rels/.rels": _rels([["rId1", RELS + "officeDocument", "word/document.xml"],
			["rId2", "http://schemas.openxmlformats.org/package/2006/relationships/metadata/core-properties",
				"docProps/core.xml"]]),
		"docProps/core.xml": HEAD
			+ "<cp:coreProperties xmlns:cp=\"http://schemas.openxmlformats.org/package/2006/metadata/core-properties\" xmlns:dc=\"http://purl.org/dc/elements/1.1/\" xmlns:dcterms=\"http://purl.org/dc/terms/\" xmlns:xsi=\"http://www.w3.org/2001/XMLSchema-instance\"><dc:title>%s</dc:title><dc:subject>%s</dc:subject><dc:creator>%s</dc:creator><dcterms:created xsi:type=\"dcterms:W3CDTF\">%s</dcterms:created></cp:coreProperties>"
				% [_x(paper.title), _x(paper.subtitle), _x(paper.author), when],
		"word/document.xml": HEAD + "<w:document %s><w:body>%s%s</w:body></w:document>" % [W, body, sect],
		"word/styles.xml": HEAD + _styles(paper),
		"word/numbering.xml": HEAD + _numbering(lists),
		# (what keeps a newer Word from opening it as an older one's)
		"word/settings.xml": HEAD
			+ "<w:settings %s><w:compat><w:compatSetting w:name=\"compatibilityMode\" w:uri=\"http://schemas.microsoft.com/office/word\" w:val=\"15\"/></w:compat></w:settings>" % W,
	}
	var rels := [["rId1", RELS + "styles", "styles.xml"], ["rId2", RELS + "numbering", "numbering.xml"],
		["rId4", RELS + "settings", "settings.xml"]]
	if where != "none":
		rels.append(["rId3", RELS + where, where + "1.xml"])
		out["word/%s1.xml" % where] = HEAD \
			+ "<w:%s %s><w:p><w:pPr><w:pStyle w:val=\"PageNumber\"/></w:pPr><w:fldSimple w:instr=\" PAGE \"><w:r><w:t>1</w:t></w:r></w:fldSimple></w:p></w:%s>" \
				% ["hdr" if where == "header" else "ftr", W, "hdr" if where == "header" else "ftr"]
	out["word/_rels/document.xml.rels"] = _rels(rels)
	return out


## [param all] ([method files]) packed at [param path]: "" once written, else why not.
static func write(path: String, all: Dictionary) -> String:
	var packed := {}
	for name: String in all:
		packed[name] = String(all[name]).to_utf8_buffer()
	return Files.write_bytes(path, Zipped.of(packed))


static func _body(paper: Paper, lists: Array[Vector3i]) -> String:
	var out := PackedStringArray()
	var titled := paper.title_lines()
	var alone := bool(paper.look("title_page"))
	for i in titled.size():
		var after := i == titled.size() - 1 and not alone      # (what ends the block parts it from the words)
		out.append(_p(String(TITLES.get(titled[i][0], "Author")), "<w:spacing w:after=\"480\"/>" if after else "",
			_runs(String(titled[i][1]))))
	var all := paper.blocks()
	var open := {}                   # how deep -> the list there an item goes on with
	for i in all.size():
		var b := all[i]
		var over := "<w:pageBreakBefore/>" if b.fresh or (i == 0 and alone and not titled.is_empty()) else ""
		match b.what:
			"heading":
				out.append(_p("Heading%d" % clampi(b.rank, 1, 3), over + ("<w:jc w:val=\"center\"/>" if b.center else ""),
					_runs(b.text)))
			"rule":
				out.append(_p("BodyText", over
					+ "<w:pBdr><w:bottom w:val=\"single\" w:sz=\"4\" w:space=\"1\" w:color=\"auto\"/></w:pBdr>", ""))
			"item":
				var ordered := 1 if b.mark.left(1).is_valid_int() else 0
				for deep: int in open.keys():
					if deep > b.rank:
						open.erase(deep)
				# (a list begun anew counts from its own first number)
				if not open.has(b.rank) or lists[int(open[b.rank]) - 1].x != ordered:
					lists.append(Vector3i(ordered, b.rank, b.mark.to_int()))
					open[b.rank] = lists.size()
				out.append(_p("ListParagraph", over + "<w:numPr><w:ilvl w:val=\"%d\"/><w:numId w:val=\"%d\"/></w:numPr>"
					% [b.rank, open[b.rank]], _runs(b.text)))
			_:
				out.append(_p(String(BLOCKS.get(b.section if b.what == "para" else b.what, BLOCKS[b.what])), over, _runs(b.text)))
		if b.what != "item":
			open.clear()
	return "".join(out)


static func _p(style: String, more: String, runs: String) -> String:
	return "<w:p><w:pPr><w:pStyle w:val=\"%s\"/>%s</w:pPr>%s</w:p>" % [style, more, runs]


static func _runs(text: String) -> String:
	var out := PackedStringArray()
	for s: Array in Paper.spans(text):
		var set_as := ("<w:b/>" if bool(s[2]) else "") + ("<w:i/>" if bool(s[1]) else "")
		var says := PackedStringArray()
		for line in String(s[0]).split("\n"):
			says.append("<w:t xml:space=\"preserve\">%s</w:t>" % _x(line))
		var run := "<w:r>%s%s</w:r>" % ["<w:rPr>%s</w:rPr>" % set_as if not set_as.is_empty() else "", "<w:br/>".join(says)]
		out.append("<w:fldSimple w:instr=\" HYPERLINK &quot;%s&quot; \">%s</w:fldSimple>" % [_x(String(s[3])), run]
			if not String(s[3]).is_empty() else run)
	return "".join(out)


# --- its styles ----------------------------------------------------------------------------------------

static func _styles(paper: Paper) -> String:
	var size := float(paper.look("size"))
	var gap := float(paper.look("gap"))
	var line := roundi(240.0 * float(paper.look("spacing")))
	var indent := _twips(float(paper.look("indent")) * 72.0)
	var hang := indent if bool(paper.look("hanging")) else 0
	var alone := bool(paper.look("title_page"))
	var just := "<w:jc w:val=\"both\"/>" if bool(paper.look("justify")) else ""
	var face := _x(String((Paper.FACES[String(paper.look("face"))] as Dictionary)["word"]))
	var small := float(paper.look("appendix_size"))
	var centered := "<w:jc w:val=\"center\"/>"
	var out := PackedStringArray(["<w:styles %s><w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii=\"%s\" w:hAnsi=\"%s\" w:eastAsia=\"%s\" w:cs=\"%s\"/><w:sz w:val=\"%d\"/><w:szCs w:val=\"%d\"/><w:lang w:val=\"en-US\"/></w:rPr></w:rPrDefault><w:pPrDefault><w:pPr><w:widowControl/></w:pPr></w:pPrDefault></w:docDefaults>"
		% [W, face, face, face, face, roundi(size * 2.0), roundi(size * 2.0)],
		"<w:style w:type=\"paragraph\" w:default=\"1\" w:styleId=\"Normal\"><w:name w:val=\"Normal\"/><w:pPr>%s</w:pPr></w:style>"
			% _gaps(0.0, gap / 2.0, line)])
	out.append(_style("BodyText", "Body Text", _gaps(0.0, gap, line) + "<w:ind w:firstLine=\"%d\"/>" % indent + just))
	out.append(_style("Bibliography", "Bibliography", _gaps(0.0, gap / 2.0, line)
		+ "<w:ind w:left=\"%d\" w:hanging=\"%d\"/>" % [hang, hang]))
	out.append(_style("Appendix", "Appendix", _gaps(0.0, gap / 2.0, line), "", small))
	out.append(_style("Quote", "Quote", _gaps(0.0, gap, line) + "<w:ind w:left=\"%d\"/>" % maxi(indent, 360)))
	out.append(_style("ListParagraph", "List Paragraph", _gaps(0.0, gap / 2.0, line)))
	for rank: int in [1, 2, 3]:
		var head := paper.head(rank)
		out.append(_style("Heading%d" % rank, "heading %d" % rank, "<w:keepNext/>"
			+ _gaps(float(paper.look("head_gap")), 0.0 if line > 240 else 6.0, line)
			+ (centered if bool(head[0]) else "") + "<w:outlineLvl w:val=\"%d\"/>" % (rank - 1),
			("<w:b/>" if bool(head[1]) else "") + ("<w:i/>" if bool(head[2]) else "")))
	# over the first words the title is display type; on a page of its own, the words' size, one line after another
	if alone:
		out.append(_style("Title", "Title", _gaps(float(paper.look("drop")), 0.0, line) + centered, "<w:b/>"))
		out.append(_style("Subtitle", "Subtitle", _gaps(0.0, 0.0, line) + centered, "<w:b/>"))
		out.append(_style("Author", "Author", _gaps(0.0, 0.0, line) + centered))
		out.append(_style("Date", "Date", _gaps(0.0, 0.0, line) + centered))
	else:
		var big := float(paper.look("title_size"))
		out.append(_style("Title", "Title", _gaps(0.0, 4.0, 240) + centered, "<w:b/>", big))
		out.append(_style("Subtitle", "Subtitle", _gaps(0.0, 0.0, 240) + centered, "<w:i/>", maxf(big - 3.0, size)))
		out.append(_style("Author", "Author", _gaps(12.0, 0.0, 240) + centered))
		out.append(_style("Date", "Date", _gaps(0.0, 0.0, 240) + centered))
	out.append(_style("PageNumber", "Page Number Line", _gaps(0.0, 0.0, 240)
		+ "<w:jc w:val=\"%s\"/>" % ("center" if String(paper.look("numbers")).ends_with("center") else "right")))
	return "".join(out) + "</w:styles>"


static func _style(id: String, named: String, how: String, face := "", size := 0.0) -> String:
	var run := face \
		+ ("<w:sz w:val=\"%d\"/><w:szCs w:val=\"%d\"/>" % [roundi(size * 2.0), roundi(size * 2.0)] if size > 0.0 else "")
	return "<w:style w:type=\"paragraph\"%s w:styleId=\"%s\"><w:name w:val=\"%s\"/><w:basedOn w:val=\"Normal\"/><w:qFormat/><w:pPr>%s</w:pPr>%s</w:style>" \
		% [" w:customStyle=\"1\"" if id in ["Appendix", "Author", "PageNumber"] else "", id, named, how,
			"<w:rPr>%s</w:rPr>" % run if not run.is_empty() else ""]


static func _gaps(over: float, under: float, line: int) -> String:
	return "<w:spacing w:before=\"%d\" w:after=\"%d\" w:line=\"%d\" w:lineRule=\"auto\"/>" % [_twips(over), _twips(under), line]


# Every list's numbering: bullets and numbers are two kinds, and each list is one of them counted from its own first number.
static func _numbering(lists: Array[Vector3i]) -> String:
	var out := PackedStringArray(["<w:numbering %s>" % W])
	for kind in 2:
		var levels := PackedStringArray()
		for i in 4:
			levels.append("<w:lvl w:ilvl=\"%d\"><w:start w:val=\"1\"/><w:numFmt w:val=\"%s\"/><w:lvlText w:val=\"%s\"/><w:lvlJc w:val=\"left\"/><w:pPr><w:ind w:left=\"%d\" w:hanging=\"360\"/></w:pPr></w:lvl>"
				% [i, "decimal" if kind == 1 else "bullet", "%%%d." % (i + 1) if kind == 1 else "•", 720 + 360 * i])
		out.append("<w:abstractNum w:abstractNumId=\"%d\"><w:multiLevelType w:val=\"hybridMultilevel\"/>%s</w:abstractNum>"
			% [kind, "".join(levels)])
	for i in lists.size():
		out.append("<w:num w:numId=\"%d\"><w:abstractNumId w:val=\"%d\"/>%s</w:num>" % [i + 1, lists[i].x,
			"<w:lvlOverride w:ilvl=\"%d\"><w:startOverride w:val=\"%d\"/></w:lvlOverride>" % [lists[i].y, lists[i].z]
				if lists[i].x == 1 else ""])
	return "".join(out) + "</w:numbering>"


static func _type(part: String, is_a: String) -> String:
	return "<Override PartName=\"/%s\" ContentType=\"%s\"/>" % [part, is_a]


static func _rels(rows: Array) -> String:
	var out := HEAD + "<Relationships xmlns=\"http://schemas.openxmlformats.org/package/2006/relationships\">"
	for r: Array in rows:
		out += "<Relationship Id=\"%s\" Type=\"%s\" Target=\"%s\"/>" % r
	return out + "</Relationships>"


static func _twips(points: float) -> int:
	return roundi(points * 20.0)


static func _x(text: String) -> String:
	return text.xml_escape(true)
