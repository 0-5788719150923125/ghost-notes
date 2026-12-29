extends RefCounted
class_name Paper

## Paper - a note read as one document handed in ([NoteCopies]): an essay, a paper with its references, a report in chapters, a
## story sent somewhere. The note's own words are the paper; a copy beside it read as a chapter follows them under a heading of
## its own, and one read as an appendix is attached at the end. Read here once, as the blocks both of its forms are made from
## ([method blocks]: [PaperWord], [PaperTex]), so a Word file and its PDF say the same.
##
## HOW IT LOOKS IS A STYLE, a row of `data/papers/` ([constant SCHEMA]): what stands in the title block, how headings are set and
## its page ([constant LOOK]), any of which a note sets its own way (the `paper:` block's `style`, `set` by style, and `lines`,
## what its title block says beside the note's own title and author).
##
## A heading that is one of [constant LISTS] begins the references: a page of their own, each entry hanging. One that begins
## "Appendix" begins one.
##
## Pure but for [method read], which reads the disk (a worker's).
##
## Test: tests/book/paper_unit.gd.

const BLOCK := "paper"
const PAGES := {"letter": {"label": "Letter", "size": Vector2(8.5, 11.0)}, "a4": {"label": "A4", "size": Vector2(8.27, 11.69)},
	"6x9": {"label": "6 × 9 in", "size": Vector2(6.0, 9.0)}}
## The faces a paper is set in: what Word is asked for, the files its PDF is set from, and a line's height of its size.
const FACES := {
	"times": {"label": "Times", "word": "Times New Roman", "line": 1.15,
		"roman": "res://data/fonts/cards/LiberationSerif-Regular.ttf",
		"italic": "res://data/fonts/cards/LiberationSerif-Italic.ttf", "bold": "res://data/fonts/cards/LiberationSerif-Bold.ttf",
		"both": "res://data/fonts/cards/LiberationSerif-BoldItalic.ttf"},
	"arial": {"label": "Arial", "word": "Arial", "line": 1.15, "roman": "res://data/fonts/cards/LiberationSans-Regular.ttf",
		"bold": "res://data/fonts/cards/LiberationSans-Bold.ttf"},
	"garamond": {"label": "Garamond", "word": "Garamond", "line": 1.2, "roman": "res://data/fonts/cards/EBGaramond-Variable.ttf",
		"italic": "res://data/fonts/cards/EBGaramond-Italic-Variable.ttf"},
	"typed": {"label": "Typewriter", "word": "Courier New", "line": 1.13,
		"roman": "res://data/fonts/cards/CourierPrime-Regular.ttf",
		"bold": "res://data/fonts/cards/CourierPrime-Bold.ttf"},
}
## How a page is set: a style says what is not this, and a note what is not its style.
const LOOK := {
	"page": {"label": "Page", "type": "choice", "default": "letter", "options": ["letter", "a4", "6x9"],
		"labels": {"letter": "Letter", "a4": "A4", "6x9": "6 × 9 in"}, "blurb": "The size of a page."},
	"face": {"label": "Type", "type": "choice", "default": "times", "options": ["times", "arial", "garamond", "typed"],
		"labels": {"times": "Times", "arial": "Arial", "garamond": "Garamond", "typed": "Typewriter"},
			"blurb": "What it is set in."},
	"size": {"label": "Size", "type": "number", "min": 8.0, "max": 16.0, "step": 0.5, "default": 12.0, "suffix": " pt",
		"blurb": "How large its words are."},
	"margin": {"label": "Margins", "type": "number", "min": 0.5, "max": 2.0, "step": 0.05, "default": 1.0, "suffix": " in",
		"blurb": "The room round the words, on all four sides."},
	"spacing": {"label": "Line spacing", "type": "number", "min": 1.0, "max": 3.0, "step": 0.05, "default": 1.0, "suffix": "×",
		"blurb": "How far apart its lines are: 1 single, 2 double."},
	"gap": {"label": "Paragraph gap", "type": "number", "min": 0.0, "max": 36.0, "step": 1.0, "default": 12.0, "suffix": " pt",
		"blurb": "The room after a paragraph; the references and an appendix have half."},
	"indent": {"label": "First line in", "type": "number", "min": 0.0, "max": 1.0, "step": 0.05, "default": 0.5, "suffix": " in",
		"blurb": "How far in a paragraph's first line begins, and a reference's others."},
	"hanging": {"label": "Hanging refs", "type": "toggle", "default": true,
		"blurb": "Each reference's first line at the margin and its others in from it."},
	"justify": {"label": "Justified", "type": "toggle", "default": false, "blurb": "Its lines all as wide as the page's words."},
	"numbers": {"label": "Page numbers", "type": "choice", "default": "footer_center",
		"options": ["footer_center", "footer_right", "header_right", "none"],
		"labels": {"footer_center": "Foot, middle", "footer_right": "Foot, right", "header_right": "Head, right", "none": "None"},
		"blurb": "Where a page's number stands."},
	"title_page": {"label": "Title page", "type": "toggle", "default": false,
		"blurb": "The title and what stands under it on a page of their own, else over the first words."},
	"title_size": {"label": "Title's size", "type": "number", "min": 8.0, "max": 40.0, "step": 0.5, "default": 16.0,
		"suffix": " pt",
		"blurb": "How large the title is over the first words; on a page of its own it is the words' size."},
	"drop": {"label": "Over the title", "type": "number", "min": 0.0, "max": 360.0, "step": 6.0, "default": 0.0, "suffix": " pt",
		"blurb": "The room over the title on a page of its own."},
	"head_gap": {"label": "Over a heading", "type": "number", "min": 0.0, "max": 36.0, "step": 1.0, "default": 12.0,
		"suffix": " pt",
		"blurb": "The room over a heading."},
	"appendix_size": {"label": "Appendix's size", "type": "number", "min": 8.0, "max": 16.0, "step": 0.5, "default": 11.0,
		"suffix": " pt", "blurb": "How large an appendix's words are."},
}
## What a title block may say: the note's own, and what is typed on the Paper card ([constant LINES]).
const OWN_LINES := ["title", "subtitle", "author"]
const LINES := {
	"date": {"label": "Date",
		"tip": "When it is handed in, printed as it is typed here: a class and a day may stand on it together."},
	"course": {"label": "Course", "tip": "The course it is for, its number and its name."},
	"instructor": {"label": "Instructor", "tip": "Who it is handed in to."},
	"affiliation": {"label": "Affiliation", "tip": "The school or the department it is written at."},
}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What the style is called."},
	"blurb": {"type": "text", "required": true, "blurb": "What it is for and how it looks."},
	"lines": {"type": "list", "of": {"type": "choice",
		"options": ["title", "subtitle", "author", "date", "course", "instructor", "affiliation"]},
		"default": ["title", "subtitle", "author", "date"],
			"blurb": "What stands in the title block, in order; one the note has nothing for is left out."},
	"heads": {"type": "list", "of": {"type": "text"}, "default": ["left bold", "left bold", "left bold"],
		"blurb": "How a heading of each rank is set: `left` or `center`, `bold`, `italic`."},
	"headed": {"type": "list", "of": {"type": "text"}, "default": [],
		"blurb": "Paragraphs that are a heading where they say only this."},
	"labeled": {"type": "text", "default": "", "blurb": "A pattern: what of a paragraph's beginning is in bold."},
	"look": {"type": "record", "blurb": "Its page.", "fields": LOOK}}}
## A heading that begins the list of what the paper cites.
const LISTS := ["references", "works cited", "bibliography"]

var title := ""
var subtitle := ""
var author := ""
## The note's `paper:` block.
var block := {}
## The note's own words, and the copies printed after them, in order.
var words := ""
var chapters: Array[Part] = []
var appendices: Array[Part] = []


## A copy printed with the paper: its heading and its words.
class Part:
	extends RefCounted
	var heading := ""
	var words := ""

	func _init(is_headed: String, says: String) -> void:
		heading = is_headed
		words = says


## A piece of the paper as it is printed: `what` one of `para`, `heading` (of [member rank], 1 the highest), `item` (its [member
## mark] before it, [member rank] how deep), `quote` and `rule`; in the `body`, the `references` or an `appendix`; begun on a page
## of its own where `fresh`. Its text keeps its italics, bold and links ([method Paper.spans]) and its line breaks.
class Block:
	extends RefCounted
	var what := "para"
	var text := ""
	var rank := 0
	var mark := ""
	var section := "body"
	var fresh := false
	var center := false

	func _init(is_a: String, says := "", ranked := 0) -> void:
		what = is_a
		text = says
		rank = ranked


## The paper the note at [param note] is, off the disk, with the blocks [param over] in place of its file's where a card holds
## them.
static func read(note: String, over := {}) -> Paper:
	var out := Paper.new()
	var raw := FileAccess.get_file_as_string(note)
	var blocks := NoteStore.blocks_of(note).duplicate()
	blocks.merge(over, true)
	out.block = blocks[BLOCK] if blocks.get(BLOCK) is Dictionary else {}
	var named := Book.named(note, raw)
	out.title = named["title"]
	out.subtitle = named["subtitle"]
	out.author = named["author"]
	out.words = FrontMatter.lf(NoteCopies.words_of(raw))
	var copies: Variant = blocks.get(NoteCopies.BLOCK, {})
	for c in NoteCopies.read(note, copies if copies is Dictionary else {}):
		if c.read in ["chapter", "appendix"]:
			(out.chapters if c.read == "chapter" else out.appendices).append(Part.new(c.heading(),
				FrontMatter.lf(NoteCopies.words_of(FileAccess.get_file_as_string(c.path)))))
	return out


# --- how it looks ----------------------------------------------------------------------------------

## The styles there are, by key.
static func styles() -> Dictionary:
	var out := {}
	for k in Data.keys("papers"):
		out[k] = Data.read("papers", k, SCHEMA)
	return out


## The key of the style the note is set in.
func style_key() -> String:
	var key := String(block.get("style", ""))
	return key if Data.has("papers", key) else "essay"


func style() -> Dictionary:
	return Data.read("papers", style_key(), SCHEMA)


## What [param style] (a row of `data/papers/`) says of [param field] of [constant LOOK].
static func look_of(style: Dictionary, field: String) -> Variant:
	var own: Variant = style.get("look", {})
	return (own as Dictionary).get(field, (LOOK[field] as Dictionary)["default"]) if own is Dictionary \
		else (LOOK[field] as Dictionary)["default"]


## [param field] of [constant LOOK] as the note has it: its own, else its style's.
func look(field: String) -> Variant:
	var all: Variant = block.get("set", {})
	var own: Variant = (all as Dictionary).get(style_key(), {}) if all is Dictionary else {}
	return own[field] if own is Dictionary and (own as Dictionary).has(field) else look_of(style(), field)


## The title block's lines: `[name, words]` each, in the style's order, those with nothing to say left out.
func title_lines() -> Array:
	var typed: Dictionary = block["lines"] if block.get("lines") is Dictionary else {}
	var own := {"title": title, "subtitle": subtitle, "author": author}
	var out: Array = []
	for name: String in style()["lines"]:
		var says := String(own.get(name, typed.get(name, ""))).strip_edges()
		if not says.is_empty():
			out.append([name, Book.smart(says)])
	return out


## How a heading of [param rank] is set: `[centered, bold, italic]`.
func head(rank: int) -> Array:
	var heads: Array = style()["heads"]
	var says := String(heads[clampi(rank - 1, 0, heads.size() - 1)]).split(" ") if not heads.is_empty() \
		else PackedStringArray(["bold"])
	return [says.has("center"), says.has("bold"), says.has("italic")]


# --- what it says ------------------------------------------------------------------------------------

## The whole of it in order, the references and every appendix on pages of their own.
func blocks() -> Array[Block]:
	var out := _dressed(parsed(Book.printed(words)))
	# (a first heading that is the title again is the title's)
	if not out.is_empty() and out[0].what == "heading" and out[0].text.to_lower() == Book.smart(title).to_lower():
		out.remove_at(0)
	for c in chapters:
		var named := Block.new("heading", Book.smart(c.heading), 1)
		named.fresh = not out.is_empty()
		out.append(named)
		out.append_array(_dressed(parsed(Book.printed(c.words))))
	_sectioned(out)
	var top := 2 if chapters.is_empty() else 1
	for a in appendices:
		var named := Block.new("heading", Book.smart(a.heading), top)
		named.fresh = true
		named.center = true
		named.section = "appendix"
		out.append(named)
		for b in parsed(Book.printed(a.words)):
			# (its own title is the heading over it, its rules part nothing, and what is under it stays under it)
			if b.what == "rule" or (b.what == "heading" and b.rank == 1):
				continue
			b.section = "appendix"
			b.rank += top - 1 if b.what == "heading" else 0
			out.append(b)
	return out


func _dressed(all: Array[Block]) -> Array[Block]:
	var headed: Array = style()["headed"]
	var labeled := String(style()["labeled"])
	for b in all:
		if b.what != "para":
			continue
		if headed.has(b.text):
			b.what = "heading"
			b.rank = 1
		elif not labeled.is_empty():
			var m := RegEx.create_from_string(labeled).search(b.text)
			if m != null and m.get_end() > 0:
				b.text = "**%s**%s" % [m.get_string(), b.text.substr(m.get_end())]
	return all


static func _sectioned(all: Array[Block]) -> void:
	var now := "body"
	var rank := 0
	for b in all:
		if b.what == "heading" and (now == "body" or b.rank <= rank):
			var says := plain(b.text).strip_edges().to_lower()
			now = "references" if says in LISTS else "appendix" if says.begins_with("appendix") else "body"
			rank = b.rank
			if now != "body":
				b.fresh = true
				b.center = true
		b.section = now


## [param text] as blocks, in order, quotes turned: paragraphs, headings, list items, quotations and rules. A line that ends in
## two spaces or a backslash keeps its break.
static func parsed(text: String) -> Array[Block]:
	var out: Array[Block] = []
	var open: Block = null           # what the next line goes on with
	var breaks := false              # the line before kept its break
	var rule := RegEx.create_from_string("^([-*_])(\\s*\\1){2,}$")
	var heading := RegEx.create_from_string("^(#{1,6})\\s+(.*?)\\s*#*$")
	var item := RegEx.create_from_string("^(\\s*)([-*+]|\\d{1,3}[.)])\\s+(.*)$")
	for line in text.split("\n"):
		var bare := line.strip_edges()
		var quoted := bare.begins_with(">")
		if quoted:
			bare = bare.substr(1).strip_edges()
		if bare.is_empty():
			open = null
			continue
		var kept := line.ends_with("  ") or bare.ends_with("\\")
		if bare.ends_with("\\"):
			bare = bare.left(-1).strip_edges(false)
		var head := heading.search(bare)
		var listed := item.search(line)
		if quoted:
			if open == null or open.what != "quote":
				open = Block.new("quote")
				out.append(open)
		elif rule.search(bare) != null:
			out.append(Block.new("rule"))
			open = null
			continue
		elif head != null:
			out.append(Block.new("heading", head.get_string(2), head.get_string(1).length()))
			open = null
			continue
		elif listed != null and (open == null or open.what == "item"):
			open = Block.new("item", "", mini(listed.get_string(1).replace("\t", "    ").length() / 2, 3))
			open.mark = listed.get_string(2)
			bare = listed.get_string(3).strip_edges()
			out.append(open)
		elif open == null or open.what == "quote":
			open = Block.new("para")
			out.append(open)
		open.text += ("" if open.text.is_empty() else "\n" if breaks else " ") + bare
		breaks = kept
	for b in out:
		b.text = Book.smart(b.text)
	return out


## [param text] cut where its italics, its bold and its links begin and end: `[words, italic, bold, address]` each ("" no link),
## what a backslash kept from being a mark written as itself.
static func spans(text: String) -> Array:
	# (kept out of the way while the marks are read, and put back)
	var safe := ""
	var at := 0
	for m in RegEx.create_from_string("\\\\([!-/:-@\\[-`{-~])").search_all(text):
		safe += text.substr(at, m.get_start() - at) + String.chr(0xE000 + m.get_string(1).unicode_at(0))
		at = m.get_end()
	safe += text.substr(at)
	safe = RegEx.create_from_string("(?<![\\w/_])_(?![\\s_])([^_\\n]+?)(?<!\\s)_(?![\\w/_])").sub(safe, "*$1*", true)
	var out: Array = []
	at = 0
	for m in RegEx.create_from_string("\\[([^\\]\\n]+)\\]\\(<?([a-z]+:[^\\s)>]+)>?\\)|<(https?://[^\\s>]+)>").search_all(safe):
		_spanned(safe.substr(at, m.get_start() - at), "", out)
		at = m.get_end()
		var to := m.get_string(2) + m.get_string(3)
		_spanned(m.get_string(1) if not m.get_string(1).is_empty() else to, _back(to), out)
	_spanned(safe.substr(at), "", out)
	return out


static func _spanned(text: String, to: String, out: Array) -> void:
	for r: Array in Book.runs(text):
		out.append([_back(String(r[0])), r[1], r[2], to])


static func _back(text: String) -> String:
	var out := ""
	for c in text:
		var n := c.unicode_at(0)
		out += String.chr(n - 0xE000) if n > 0xE000 and n < 0xE080 else c
	return out


## [param text] with its marks taken out.
static func plain(text: String) -> String:
	var out := ""
	for s: Array in spans(text):
		out += String(s[0])
	return out


# --- how long it is -----------------------------------------------------------------------------------

## How many words it has: `words` in the text, `bare` of them without its citations, `citations` how many it makes, `references`
## in their list, and `appendices` in what is attached.
func counts() -> Dictionary:
	var said := {"body": "", "references": "", "appendix": ""}
	for b in blocks():
		said[b.section] = String(said[b.section]) + plain(b.text) + "\n"
	var text := String(said["body"])
	var bare := ""
	var at := 0
	var cites := citations(text)
	for m: RegExMatch in cites:
		# (the space before one goes with it, so the full stop after it is no word of its own)
		bare += text.substr(at, m.get_start() - at).strip_edges(false)
		at = m.get_end()
	return {"words": Book.count(text), "bare": Book.count(bare + text.substr(at)), "citations": cites.size(),
		"references": Book.count(String(said["references"])), "appendices": Book.count(String(said["appendix"]))}


## The citations in [param text], in order: what stands in parentheses and ends in a year, a page or a section, in `n.d.` or `in
## press` - but no number alone, a list's or a span of years, unless it is one year.
static func citations(text: String) -> Array[RegExMatch]:
	var out: Array[RegExMatch] = []
	var tail := RegEx.create_from_string("(?:\\s*\\([^()]*\\))+$")
	var ends := RegEx.create_from_string("(?:\\d[a-z]?|n\\.d\\.|in press)$")
	var letters := RegEx.create_from_string("[A-Za-z]")
	var year := RegEx.create_from_string("^\\d{4}$")
	for m in RegEx.create_from_string("\\((?:[^()]|\\([^()]*\\))*\\)").search_all(text):
		var says := tail.sub(m.get_string().substr(1, m.get_string().length() - 2).strip_edges(), "").strip_edges()
		if ends.search(says) != null and (letters.search(says) != null or year.search(says) != null):
			out.append(m)
	return out


## What it is made from, for telling what was made from something else.
func stamp() -> String:
	var parts := PackedStringArray([style_key(), JSON.stringify(style()), JSON.stringify(title_lines()), title, author, subtitle,
		words])
	for f: String in LOOK:
		parts.append(str(look(f)))
	for p in chapters:
		parts.append("chapter\n%s\n%s" % [p.heading, p.words])
	for p in appendices:
		parts.append("appendix\n%s\n%s" % [p.heading, p.words])
	return "\u001f".join(parts).sha256_text()
