extends RefCounted
class_name Citations

## Citations - a note's sources as a page prints them, found by their shape and never by a list of words: what the words cite,
## what they cite it from, and the text a page sets for both as the note asks ([method printed]).
##
## An in-text citation is a parenthesis of author-and-year sources parted by semicolons ([constant Manuscript.CITATION]): names
## opening on a capital, a year (or `n.d.`), and optionally a page - `(Leavitt et al., 2015)`, `(Horton, 2025; Howe, 2016)`,
## `(Pratt, 1892, p. 46)`. One inside a comment is no citation. The references are the run of paragraphs at the end of the note
## shaped like references ([constant REFERENCE]: authors, a year in parentheses, a title after it); a heading straight over the
## run is theirs, whatever it says. Each source is matched to its reference by its first author's surname and its year: `et al.`
## and `&` part the first author from the rest.
##
## How a page prints them is `{citations, marks, references}` (the rows of a part that typesets words, [BookPagesPart],
## [BrowsingPart]): `citations` `inline` as written, `off` each citation taken out with the space before it (as the voice reads
## it, [method Manuscript.without_citations]), or `footnotes` - a mark for each source of a citation ([constant MARK_BASE] and its
## note's index, never a letter or digit, so a word's spelling is unchanged) hard against the word before it, past the punctuation
## that closed it, its note the matched reference's words, shortened ([method short]). With footnotes the references section is
## `printed` as written or `hidden` (`references`), heading and all. A page numbers its own marks ([method label_of]). Pure:
## worked out once when the document changes.
##
## Test: tests/core/citations_unit.gd.

## The marks a citation leaves in footnoted text: one character each, its note's index past this, in a private range.
const MARK_BASE := 0xE100
const MARK_LAST := 0xE8FF
## A reference, at the start of its paragraph: group 1 its authors (one, many, or a body's name; a role in parentheses after
## them, `(Producer)`, allowed), group 2 its year or `n.d.` (a date after the year allowed), then a title.
const REFERENCE := "^(\\p{Lu}[^()\\d\\n]{0,600}?)(?:\\s*\\([^()\\d\\n]{1,40}\\))?\\.?\\s+\\((\\d{4}[a-z]?|n\\.d\\.)(?:,[^()\\n]{0,40})?\\)\\.\\s+\\S"
## One source inside a citation's parenthesis: group 1 its authors, group 2 its year, group 3 a page.
const SOURCE := "^\\s*(.+?),\\s*(\\d{4}[a-z]?|n\\.d\\.)(?:,\\s*(.+?))?\\s*$"
## Where a first author ends among several: a comma, `&`, or `et al.`.
const AUTHOR_END := ",|\\s&|\\s+et\\s+al\\b"
## A web address or a DOI in a reference: dropped from a footnote.
const ADDRESS := "\\s*(?:https?://|doi:)\\S+"
## What may close a sentence or a quote after a citation: its footnote's mark goes after these.
const CLOSERS := ".,;:!?\"')]*_\u201d\u2019"
## A reference with more authors than this has the first and `et al.` in a footnote.
const AUTHORS_MOST := 2


## [param pattern] compiled once ([method Manuscript._rx], safe from a worker).
static func _rx(pattern: String) -> RegEx:
	return Manuscript._rx(pattern)


## Every in-text citation in [param body] outside its comments, in order: `{lead, open, to, words, sources}` - `lead` where the
## space before it starts, `open` its parenthesis, `to` past its close, `words` what it says inside, each source `{author,
## first, year, page, words}` ([constant SOURCE]).
static func cited(body: String) -> Array:
	var out: Array = []
	if not body.contains("("):
		return out
	var notes: Array = []
	for c in _rx(Manuscript.COMMENT).search_all(body):
		notes.append(Vector2i(c.get_start(), c.get_end()))
	for m in _rx(Manuscript.CITATION).search_all(body):
		var open := body.find("(", m.get_start())
		var inside := false
		for n: Vector2i in notes:
			inside = inside or ((n as Vector2i).x <= open and open < (n as Vector2i).y)
		if inside:
			continue
		var words := body.substr(open + 1, m.get_end() - open - 2)
		var sources: Array = []
		for piece in words.split(";", false):
			var s := _rx(SOURCE).search(String(piece))
			if s == null:
				continue
			sources.append({"author": s.get_string(1).strip_edges(), "first": first_author(s.get_string(1)),
				"year": s.get_string(2), "page": s.get_string(3).strip_edges(), "words": String(piece).strip_edges()})
		out.append({"lead": m.get_start(), "open": open, "to": m.get_end(), "words": words, "sources": sources})
	return out


## The references at the end of [param body]: `{from, to, cut, entries}` - `from` where the first starts, `to` past the last,
## `cut` where hiding them starts (a heading straight over them, else `from`), each entry `{from, to, text, first, year}`; `{}`
## where the note ends on no reference. A blank paragraph or one of nothing but comments between them is passed over.
static func references(body: String) -> Dictionary:
	var paras := _paragraphs(body)
	var entries: Array = []
	var i := paras.size() - 1
	while i >= 0:
		var p: Dictionary = paras[i]
		var text := String(p["text"])
		if _rx(Manuscript.COMMENT).sub(text, "", true).strip_edges().is_empty():
			i -= 1
			continue
		var m := _rx(REFERENCE).search(text)
		if m == null or text.begins_with("#"):
			break
		entries.push_front({"from": int(p["from"]), "to": int(p["to"]), "text": text,
			"first": first_author(m.get_string(1)), "year": m.get_string(2)})
		i -= 1
	if entries.is_empty():
		return {}
	var from := int((entries[0] as Dictionary)["from"])
	var cut := from
	# the heading over them, past the comments and blank paragraphs between
	var k := i
	while k >= 0 and _rx(Manuscript.COMMENT).sub(String((paras[k] as Dictionary)["text"]), "", true).strip_edges().is_empty():
		k -= 1
	if k >= 0 and String((paras[k] as Dictionary)["text"]).begins_with("#"):
		cut = int((paras[k] as Dictionary)["from"])
	return {"from": from, "to": int((entries.back() as Dictionary)["to"]), "cut": cut, "entries": entries}


## [param body]'s paragraphs, `{from, to, text}`: lines run on until a blank one; a heading is a paragraph of its own line.
static func _paragraphs(body: String) -> Array:
	var out: Array = []
	var at := 0
	var cur := {}
	for line in body.split("\n"):
		var s := String(line)
		var end := at + s.length()
		var t := s.strip_edges()
		if t.is_empty() or t.begins_with("#"):
			if not cur.is_empty():
				out.append(cur)
				cur = {}
			if not t.is_empty():
				out.append({"from": at, "to": end, "text": t})
		elif cur.is_empty():
			cur = {"from": at, "to": end, "text": t}
		else:
			cur["to"] = end
			cur["text"] = String(cur["text"]) + " " + t
		at = end + 1
	if not cur.is_empty():
		out.append(cur)
	return out


## The surname a list of authors [param authors] opens on, as matching reads it: up to its first comma, `&` or `et al.`, in
## lower case and letters alone (`Leavitt et al.` and `Leavitt, P. A., Covarrubias, R.` are both `leavitt`).
static func first_author(authors: String) -> String:
	var a := authors.strip_edges()
	var m := _rx(AUTHOR_END).search(a)
	if m != null:
		a = a.substr(0, m.get_start())
	return _rx("[^\\p{L}]").sub(a.to_lower(), "", true)


## The entry of [param entries] ([method references]) source [param source] ([method cited]) is cited from: the first with its
## first author and year; -1 for none.
static func matched(source: Dictionary, entries: Array) -> int:
	for i in entries.size():
		var e: Dictionary = entries[i]
		if String(e["first"]) == String(source["first"]) and String(e["year"]) == String(source["year"]):
			return i
	return -1


## A reference [param text] as a footnote says it: its addresses dropped, its emphasis marks taken out, and a list of more than
## [constant AUTHORS_MOST] authors its first and `et al.`
static func short(text: String) -> String:
	var t := _rx(ADDRESS).sub(text, "", true)
	t = t.replace("*", "")
	var m := _rx(REFERENCE).search(t)
	if m != null:
		var authors := m.get_string(1)
		if _surnames(authors) > AUTHORS_MOST:
			var first := _rx("^[^,]+,(?:\\s*\\p{Lu}\\.)+").search(authors)
			if first != null:
				t = first.get_string() + ", et al" + t.substr(m.get_end(1))
	return _rx("\\s+").sub(t, " ", true).strip_edges()


## How many authors a reference's list [param authors] names: each `Surname, I.` once.
static func _surnames(authors: String) -> int:
	return _rx("[^,&]+,(?:\\s*\\p{Lu}\\.(?:-\\p{Lu}\\.)?)+").search_all(authors).size()


## The note source [param source] ([method cited]) gets: its matched reference ([method short], its page after it), or its own
## words where none matches.
static func note_of(source: Dictionary, entries: Array) -> String:
	var i := matched(source, entries)
	if i < 0:
		return String(source["words"])
	var t := short(String((entries[i] as Dictionary)["text"]))
	if not String(source["page"]).is_empty():
		t = t.trim_suffix(".") + ", " + String(source["page"]) + "."
	return t


## [param text] (a note, frontmatter and all) as a page prints it by [param how] (`{citations, marks, references}`, the class
## note): `{text, notes}` - `notes` each footnote's words by its mark's index (empty unless footnoted).
static func printed(text: String, how: Dictionary) -> Dictionary:
	var mode := String(how.get("citations", "inline"))
	if mode != "footnotes" and mode != "off":
		return {"text": text, "notes": []}
	var body := Manuscript.strip_frontmatter(text)
	var head := text.substr(0, text.length() - body.length())
	var refs := references(body)
	var entries: Array = refs.get("entries", [])
	var end := int(refs.get("from", body.length()))
	var hide := mode == "footnotes" and String(how.get("references", "hidden")) == "hidden" and not refs.is_empty()
	var out := ""
	var notes := PackedStringArray()
	var at := 0
	for c: Dictionary in cited(body):
		if int(c["open"]) >= end or notes.size() > MARK_LAST - MARK_BASE:
			break
		out += body.substr(at, int(c["lead"]) - at)
		at = int(c["to"])
		if mode == "off":
			continue
		var j := at
		while j < end and CLOSERS.contains(body[j]):
			j += 1
		out += body.substr(at, j - at)
		at = j
		for src: Variant in c["sources"]:
			out += String.chr(MARK_BASE + notes.size())
			notes.append(note_of(src, entries))
	if hide:
		out += body.substr(at, int(refs["cut"]) - at) + body.substr(int(refs["to"]))
	else:
		out += body.substr(at)
	return {"text": head + out, "notes": notes}


## The marks [param token] carries ([method printed]), each its note's index, in order.
static func marks_in(token: String) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in token.length():
		var u := token.unicode_at(i)
		if u >= MARK_BASE and u <= MARK_LAST:
			out.append(u - MARK_BASE)
	return out


## [param text] without the marks [method printed] left in it.
static func unmarked(text: String) -> String:
	return _rx("[\\x{E100}-\\x{E8FF}]").sub(text, "", true)


## What a page marks its note [param n] (from 1) with by [param marks]: `numbers` 1, 2, 3; `letters` a, b,
## ... z, aa, ab.
static func label_of(n: int, marks: String) -> String:
	if marks != "letters":
		return str(n)
	var out := ""
	var k := maxi(n, 1)
	while k > 0:
		k -= 1
		out = String.chr(97 + k % 26) + out
		k /= 26
	return out
