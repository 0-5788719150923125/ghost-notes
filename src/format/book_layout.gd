extends RefCounted
class_name BookLayout

## BookLayout - a chapter typeset into the pages of a printed novel, for [BookPagesPart].
##
## The whole chapter is set once, up front, into pages of a fixed trim; the narration is then
## followed across them by a highlight. A small typesetter that knows nothing of audio, cameras or
## 3D: its output is plain data (word boxes, image rects, labels) that [BookPagePart.PageCanvas]
## draws and the highlight indexes into.
##
## Justified paragraphs with a first-line indent (none after a heading, scene line or picture),
## scene lines centered in italics, the chapter title sunk down the opening page, folios at the
## foot, inline pictures as half-page bands, full-page pictures on a page of their own while the
## text flows past.
##
## A note's citations are printed as [member citations] asks ([method Citations.printed]): as written, taken out, or each a small
## mark raised after the word it followed, its note set small at the foot of that page's text under a short rule ([method
## _set_notes]). The marks are numbered afresh on each page, a source cited twice on one page keeping its first mark; a line whose
## notes would not fit above the page's foot goes to the next page with them. A mark is never a word: the highlight and the
## spoken words never see it.
##
## Page space is pixels on a [constant PAGE]-sized sheet, y down. Page i is the left page of
## spread i/2 when i is even and the right one when odd, so the inner (spine) margin faces the
## other page.

const PAGE := Vector2(1100, 1650)
const MARGIN_TOP := 138.0
const MARGIN_BOTTOM := 176.0
const MARGIN_INNER := 116.0
const MARGIN_OUTER := 128.0
const BODY_FS := 33
## Line pitch as a multiple of the body size.
const LEADING := 1.46
## No first-line indent: a paragraph is marked by the blank line alone (PARA_GAP). Above 0 indents.
const INDENT_EM := 0.0
## A blank line between paragraphs.
const PARA_GAP := 1.0
## How far justification may stretch a space before a line is set ragged instead (avoids two
## words at the margins with a river between them beside a picture).
const MAX_STRETCH := 2.6
## ...and how far a space may tighten to take one more word, as a share of its width.
const SQUEEZE := 0.2
const TITLE_FS := 60
const TITLE_SINK := 300.0
## A footnote's mark and its words, as shares of the body size; its line pitch over its size; the room over the notes, under their
## rule, in note lines; the rule's length as a share of the column; and the most lines one note takes (cut with an ellipsis).
const MARK_SHARE := 0.56
const NOTE_SHARE := 0.54
const NOTE_LEADING := 1.3
const NOTE_GAP := 1.1
const NOTE_RULE := 0.22
const NOTE_LINES := 2
## An image with no picture yet is typeset at this aspect (width / height).
const DEFAULT_ASPECT := 4.0 / 3.0

## The serif families asked for, best first. SystemFont walks the list, so a machine with none of
## them gets DejaVu or FreeSerif rather than the UI sans.
const SERIFS := ["EB Garamond", "Crimson Pro", "Crimson Text", "Libre Baskerville", "Literata",
	"Source Serif 4", "Georgia", "Palatino Linotype", "Noto Serif", "Liberation Serif",
	"DejaVu Serif", "FreeSerif", "serif"]

## `[{side, kind, words: [int], images: [{rect, key, prompt, full}], labels: [{text, pos, fs,
## emph, align_w}], folio}]` - `kind` is "text", "image" or "blank".
var pages: Array = []
## Every word of the chapter in reading order: `{page, rect, base, text, norm, emph, fs}`.
## `base` is the baseline origin draw_string wants; `rect` is the box a highlight covers.
var words: Array = []
## Each word's page and the middle of its box down the page, by its index in [member words]: what a frame asks of a word, set
## once the layout is built.
var word_page := PackedInt32Array()
var word_mid_y := PackedFloat32Array()
var title := ""
## The front cover's picture, `{key, prompt}` (`<!-- image (cover): -->`), or {}: printed on no page.
var cover := {}
## Its key, "" for none: what a frame asks of it.
var cover_key := ""
## The body size. A variable so a layout in another hand ([HandLayout]) can set its own.
var body_fs := BODY_FS
## Whose voice reads the block being set; every word records it (a hand inks by it).
var _speaker := ""
## How the note's citations are printed: `{citations, marks, references}` ([Citations]), set by the part that typesets
## ([BookPagesPart]); empty, as written.
var citations := {}
## Each footnote's words, by the index of the mark its citation left in the text ([method Citations.printed]).
var notes := PackedStringArray()
## Per page, the notes set at its foot: `{page: [{text, lines, label}]}`.
var _foot := {}

var _faces := {}
var _p := -1                 # the page being filled
var _y := 0.0
var _floats: Array = []      # Rect2 on the current page that text must avoid
var _band_end := {}          # page -> where its foot band ends: its notes go under it
var _notes_over := {}        # page -> where its notes end over its foot band
var _pending_full: Array = []
var _pending_float: Array = []
var _images_at := Callable()
var _norm_re: RegEx
var _hes_re: RegEx


## The face for an emphasis level (0 plain, 1 italic, 2 bold, 3 both): real faces where the
## system has them, found by SystemFont's own flags.
func face(level: int) -> Font:
	if _faces.has(level):
		return _faces[level]
	var f := SystemFont.new()
	f.font_names = PackedStringArray(SERIFS)
	f.font_italic = (level & 1) != 0
	f.font_weight = 700 if (level & 2) != 0 else 400
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_LIGHT
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
	_faces[level] = f
	return f


## How wide [param text] is set at emphasis [param level] and size [param fs] (px): its face's own advance. A layout in another
## hand measures by that hand ([HandLayout]).
func measure(text: String, level: int, fs: int) -> float:
	return face(level).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x


## Normalized spelling for matching spoken words to printed ones: lower case, letters and
## digits only, so quotes, dashes and apostrophes never decide a match.
func norm(s: String) -> String:
	if _norm_re == null:
		_norm_re = RegEx.new()
		_norm_re.compile("[^\\p{L}\\p{N}]")
	return _norm_re.sub(s.to_lower(), "", true)


## Typeset [param source] (a chapter's markdown). [param image_size] answers the pixel size
## of a picture key, or Vector2.ZERO when there is none yet.
##
## [param title_override] is the chapter title when [param source] has no frontmatter of its
## own - which is how a document arrives from the Generative panel in sync mode.
func build(source: String, image_size: Callable, title_override := "") -> void:
	source = _cited(source)
	_images_at = image_size
	_hes_re = RegEx.new()
	_hes_re.compile(Manuscript.HESITATION)
	pages = []
	words = []
	_pending_full = []
	_pending_float = []
	title = title_override if not title_override.is_empty() else _title_of(source)
	var blocks: Array = _take_cover(Manuscript.blocks(source))
	# Page 0 is the left of the first spread and a chapter opens on the right: an opening full-page
	# picture takes that page as a frontispiece; otherwise the left page is the blank verso.
	var first := 0
	if not blocks.is_empty() and String(blocks[0]["kind"]) == "image" \
			and String((blocks[0] as Dictionary).get("placement", "")) == "full":
		_image_page(blocks[0])
		first = 1
	else:
		_blank_page()
	_open_page(true)
	var no_indent := true
	if not title.is_empty():
		_title_block()
	for bi in range(first, blocks.size()):
		var b: Dictionary = blocks[bi]
		_speaker = String(b.get("speaker", ""))
		match String(b["kind"]):
			"heading":
				_space(0.6)
				_heading(String(b["text"]), int(b.get("level", 1)))
				no_indent = true
			"rule":
				# A section break: the quiet ornament under the chapter title, one blank line either side
				# (the next paragraph adds its own); never alone at the foot of a page, so it goes to the next.
				_rule()
				no_indent = true
			"image":
				if String(b.get("placement", "")) == "sketch":
					_sketch(b)
				elif String(b.get("placement", "")) == "full":
					_pending_full.append(b)
					# A picture that opens a scene comes first, as a section break does: when little of the page is
					# left, the page ends here and the picture takes the next; otherwise the text runs on and the
					# picture follows at the next page turn.
					if _y > _top() + 1.0 and _floor() - _y < (_floor() - _top()) * 0.45:
						_open_page()
				else:
					_float(b)
				no_indent = true
			"para":
				var text := String(b["text"])
				if Manuscript.is_scene_line(text):
					# Kept with what follows: a scene line alone at the foot of a page would open a scene on the next.
					if _y + _lh(body_fs) * 4.2 > _floor():
						_open_page()
					# One blank line above and below; the next paragraph adds its own PARA_GAP.
					_space(PARA_GAP)
					_paragraph(text, false, true)
					no_indent = true
				else:
					_space(PARA_GAP)
					_paragraph(text, not no_indent, false)
					no_indent = false
	# Pictures still owed at the end get their pages, and a lone last page gets a facing one.
	while not _pending_full.is_empty():
		_image_page(_pending_full.pop_front())
	if pages.size() % 2 == 1:
		_blank_page()
	_set_notes()
	_finish()
	_index_words()


## [member word_page] and [member word_mid_y] from the words as laid.
func _index_words() -> void:
	word_page.resize(words.size())
	word_mid_y.resize(words.size())
	for i in words.size():
		var w: Dictionary = words[i]
		word_page[i] = int(w["page"])
		word_mid_y[i] = (w["rect"] as Rect2).get_center().y


func spreads() -> int:
	return pages.size() / 2


## Words heard with no manuscript ([param words], each its `text` and `sentence`) as prose to typeset: a paragraph every four
## sentences.
static func prose_of(words: Array) -> String:
	var out := ""
	var last := -1
	var sentences := 0
	for w: Variant in words:
		var si := int((w as Dictionary).get("sentence", 0))
		if si != last and last >= 0:
			sentences += 1
			if sentences % 4 == 0:
				out += "\n\n"
		last = si
		out += String((w as Dictionary).get("text", "")) + " "
	return out


## [param blocks] without the cover's picture, which becomes [member cover] (the first, if several are pinned so).
func _take_cover(blocks: Array) -> Array:
	cover = {}
	cover_key = ""
	var out: Array = []
	for b: Variant in blocks:
		if String((b as Dictionary).get("placement", "")) == "cover":
			if cover.is_empty():
				cover = {"key": String(b["key"]), "prompt": String(b["prompt"])}
				cover_key = String(b["key"])
			continue
		out.append(b)
	return out


static func _title_of(source: String) -> String:
	return FrontMatter.field_of(source, "title")


# --- pages ------------------------------------------------------------------

func _side(p: int) -> int:
	return p % 2


## The text block's horizontal extent on page [param p]: the inner margin faces the spine.
func column(p: int) -> Vector2:
	if _side(p) == 0:
		return Vector2(MARGIN_OUTER, PAGE.x - MARGIN_INNER)
	return Vector2(MARGIN_INNER, PAGE.x - MARGIN_OUTER)


func _new_page(kind: String) -> Dictionary:
	var pg := {"side": pages.size() % 2, "kind": kind, "words": [], "images": [],
		"labels": [], "folio": pages.size() + 1}
	pages.append(pg)
	return pg


func _blank_page() -> void:
	var pg := _new_page("blank")
	pg["folio"] = 0


## A page given wholly to a picture: a plate inset from the trim, the picture cropped to fill it.
func _image_page(b: Dictionary) -> void:
	var pg := _new_page("image")
	pg["folio"] = 0
	var inset := 74.0
	(pg["images"] as Array).append({"rect": Rect2(Vector2(inset, inset), PAGE - Vector2(inset, inset) * 2.0),
		"key": String(b.get("key", "")), "prompt": String(b.get("prompt", "")), "full": true})


## Open a fresh text page, first paying any full-page pictures owed. A picture waits for a page on
## its preferred side, but never more than one page.
func _open_page(first := false) -> void:
	if not first:
		var waited := 0
		while not _pending_full.is_empty():
			var b: Dictionary = _pending_full[0]
			var want := 0 if String(b.get("side", "right")) == "left" else 1
			if pages.size() % 2 == want or waited >= 1:
				_image_page(_pending_full.pop_front())
				waited = 0
			else:
				break
			waited += 1
	_new_page("text")
	_p = pages.size() - 1
	_y = _top()
	_floats = []
	var owed := _pending_float
	_pending_float = []
	for b: Variant in owed:
		_float(b)


## Where a text page's first line starts.
func _top() -> float:
	return MARGIN_TOP


func _bottom() -> float:
	return PAGE.y - MARGIN_BOTTOM


## The rules the page is drawn with (`rule`, `header`, `last`, `margin`, in page pixels), empty where it writes on none: print.
func ruling() -> Dictionary:
	return {}


func _lh(fs: int) -> float:
	return float(fs) * LEADING


func _space(lines: float) -> void:
	if _y > _top() + 1.0:
		_y += _lh(body_fs) * lines


## The free span of the text block for a line whose box is [y0, y1]: the column minus any
## float it runs beside.
func _span_at(y0: float, y1: float) -> Vector2:
	var c := column(_p)
	for rr: Rect2 in _floats:
		if y1 <= rr.position.y or y0 >= rr.end.y:
			continue
		if rr.get_center().x > (c.x + c.y) * 0.5:
			c.y = minf(c.y, rr.position.x)
		else:
			c.x = maxf(c.x, rr.end.x)
	return c


# --- blocks -----------------------------------------------------------------

func _title_block() -> void:
	var pg: Dictionary = pages[_p]
	var c := column(_p)
	var fs := TITLE_FS
	# The title is set in one line if it fits and shrinks to fit if it does not.
	while fs > 30 and measure(title, 0, fs) > c.y - c.x:
		fs -= 2
	var y := MARGIN_TOP + TITLE_SINK
	# Words, not a label: the title is read aloud first, and the highlight follows it.
	_y = y - _lh(fs) * 0.72
	_set_line_words(title, fs, 0, true)
	y = _y - _lh(fs) * 0.28
	(pg["labels"] as Array).append({"text": "~", "pos": Vector2(c.x, y + fs * 1.1), "fs": body_fs, "emph": 0,
		"align_w": c.y - c.x, "tone": 0.55})
	_y = y + fs * 1.1 + _lh(body_fs) * 2.2


## A section break: the ornament under the chapter title with one blank line either side (the
## next paragraph adds its own). Never alone at the foot of a page: it goes to the next one.
func _rule() -> void:
	if _y + _lh(body_fs) * 3.0 > _floor():
		_open_page()
	_space(PARA_GAP)
	_label_centered("~", body_fs, 0.55)


func _heading(text: String, level: int) -> void:
	var fs := int(body_fs * (1.5 if level <= 1 else 1.25))
	_keep_with_next(_lh(fs))
	_set_line_words(text, fs, 0, true, {"heading": true})
	_y += _lh(body_fs) * 0.4


## A heading is kept with what it heads: set only where the gap after it and two lines of its
## text fit below it on the same page, else it opens the next. [param h] is the heading's height.
## "Fit" means room a line can use: a picture band across the lower page leaves the height but
## not the width.
func _keep_with_next(h: float) -> void:
	var lh := _lh(body_fs)
	var y := _y + h + lh * PARA_GAP
	for _k in 2:
		var span := _span_at(y, y + lh)
		if y + lh > _floor() or span.y - span.x < float(body_fs) * 5.0:
			_open_page()
			return
		y += lh


func _label_centered(text: String, fs: int, tone := 0.8) -> void:
	if _y + _lh(fs) > _floor():
		_open_page()
	var c := column(_p)
	_y += _lh(fs)
	(pages[_p]["labels"] as Array).append({"text": text, "pos": Vector2(c.x, _y - _lh(fs) * 0.28),
		"fs": fs, "emph": 0, "align_w": c.y - c.x, "tone": tone})


## An inline picture as a half-page band: the full width of the text block and about half its
## height, at the foot of the page it belongs to if there is room below the text already set,
## else at the head of the next page. One band a page, so a page is never all picture.
const BAND_H := 0.46
const BAND_GAP := 34.0

func _float(b: Dictionary) -> void:
	var c := column(_p)
	var w := c.y - c.x
	var h := (_floor() - _top()) * BAND_H
	if not _floats.is_empty():
		_pending_float.append(b)
		return
	var at_top := _y <= _top() + 1.0
	var top := _top()
	if at_top:
		_y = _top() + h + BAND_GAP
	elif _floor() - h - BAND_GAP - _y >= _lh(body_fs) * 2.0:
		top = _floor() - h
	else:
		_pending_float.append(b)
		return
	var rect := Rect2(c.x, top, w, h)
	if not at_top:
		# notes the page has already go under the band; a page with none sets its notes over it
		if (_foot.get(_p, []) as Array).is_empty():
			_notes_over[_p] = rect.position.y - BAND_GAP * 0.5
		else:
			_band_end[_p] = rect.end.y
	(pages[_p]["images"] as Array).append({"rect": rect, "key": String(b.get("key", "")),
		"prompt": String(b.get("prompt", "")), "full": false, "sketch": bool(b.get("sketch", false))})
	# The band keeps text off itself and its gutter; text above a foot band flows to the next page.
	_floats.append(rect.grow_individual(0.0, 0.0 if at_top else BAND_GAP, 0.0,
		BAND_GAP if at_top else 0.0))


## Inline markdown -> `[{text, emph}]`. Asterisks and edge underscores toggle emphasis and are
## never printed; hesitation marks are dropped (heard, not read); a macro prints its default,
## as it is spoken.
func tokens(text: String) -> Array:
	text = _hes_re.sub(text, " ", true)
	text = TextNorm._expand_macros(text)
	var out: Array = []
	var state := 0
	for raw in text.split(" ", false):
		var tok := String(raw)
		var cites := PackedInt32Array()
		if not notes.is_empty():
			cites = Citations.marks_in(tok)
			if not cites.is_empty():
				tok = Citations.unmarked(tok)
		var clean := ""
		var em := -1
		var n := tok.length()
		var i := 0
		while i < n:
			var ch := tok[i]
			if ch == "*":
				var r := 1
				while i + r < n and tok[i + r] == "*":
					r += 1
				state ^= (1 if r == 1 else (2 if r == 2 else 3))
				i += r
				continue
			if ch == "_" and (clean.is_empty() or i == n - 1 or not _is_wordy(tok, i)):
				state ^= 1
				i += 1
				continue
			if em < 0:
				em = state
			clean += ch
			i += 1
		if clean.is_empty():
			# a mark standing alone rides on the word before it
			if not cites.is_empty() and not out.is_empty():
				var was: PackedInt32Array = (out.back() as Dictionary).get("cites", PackedInt32Array())
				was.append_array(cites)
				(out.back() as Dictionary)["cites"] = was
			continue
		var t := {"text": clean, "emph": maxi(em, 0)}
		if not cites.is_empty():
			t["cites"] = cites
		out.append(t)
	return out


## True when the underscore at [param i] sits between two word characters (snake_case),
## which is text rather than markup.
func _is_wordy(tok: String, i: int) -> bool:
	if i <= 0 or i >= tok.length() - 1:
		return false
	return tok[i - 1].is_valid_identifier() and tok[i + 1].is_valid_identifier()


## Set one paragraph. Its lines broken by [LineBreak] against the free span at each line, justified except
## the last line; a scene line is centered and italic.
func _paragraph(text: String, indent: bool, scene: bool) -> void:
	var toks := tokens(text)
	if toks.is_empty():
		return
	var fs := body_fs
	var lh := _lh(fs)
	var sp := measure(" ", 0, fs)
	var widths := PackedFloat64Array()
	var gaps := PackedFloat64Array()
	var marked := PackedFloat64Array()       # the room each word's footnote mark takes after it
	for t: Variant in toks:
		var mw := _mark_room((t["cites"] as PackedInt32Array).size()) if (t as Dictionary).has("cites") else 0.0
		widths.append(measure(String(t["text"]), int(t["emph"]), fs) + mw)
		marked.append(mw)
		gaps.append(sp)
	var i := 0
	var first := true
	# A lead-IN set in the margin beside the first line (a hand's timestamp), read first.
	var lead := _margin_lead(toks)
	while i < toks.size():
		if _y + lh > _floor():
			_open_page()
		var span := _span_at(_y, _y + lh)
		if lead > 0:
			_set_margin(toks, Array(widths), lead, _baseline(_y, lh), fs, lh)
			i = lead
			lead = 0
		var x0 := span.x + (float(fs) * INDENT_EM if (first and indent) else 0.0)
		var avail := span.y - x0
		# Too narrow to set a line beside a float: drop below it.
		if avail < float(fs) * 5.0:
			_y += lh * 0.5
			continue
		# A word that fits once the line's spaces tighten a little goes on this line.
		var j := LineBreak.fit(widths, gaps, i, toks.size(), avail, SQUEEZE)
		# a line whose notes would not fit above the foot goes to the next page with them
		var adds := _notes_new(toks, i, j)
		if not adds.is_empty() and _y > _top() + 1.0 and _y + lh > _floor(adds):
			_open_page()
			continue
		var used := LineBreak.span(widths, gaps, i, j)
		var last := j >= toks.size()
		var gap := sp
		if used > avail and j - i > 1:
			gap = sp - (used - avail) / float(j - i - 1)
			used = avail
		elif not last and not scene and j - i > 1 and _justify():
			var stretch := (avail - used) / float(j - i - 1)
			if stretch + sp <= sp * MAX_STRETCH:
				gap = sp + stretch
		var x := x0
		if scene:
			x = span.x + (span.y - span.x - used) * 0.5
		var base_y := _baseline(_y, lh)
		for k in range(i, j):
			var t: Dictionary = toks[k]
			var w := widths[k]
			var em := int(t["emph"]) | (1 if scene else 0)
			if scene and em != int(t["emph"]):
				w = measure(String(t["text"]), em, fs) + marked[k]
			var off := _ink_offset(words.size(), _y, x - x0)
			words.append({"page": _p, "text": String(t["text"]), "norm": norm(String(t["text"])),
				"emph": em, "fs": fs, "base": Vector2(x, base_y) + off, "speaker": _speaker,
				"rect": Rect2(x + off.x, _y + lh * 0.08 + off.y, w - marked[k], lh * 0.86)})
			(pages[_p]["words"] as Array).append(words.size() - 1)
			if t.has("cites"):
				_mark(t["cites"], Vector2(x + w - marked[k], base_y) + off, fs)
			x += w + gap
		_y += lh
		i = j
		first = false


## Set [param text] as words on lines of its own, centered or from the column's left edge. A
## heading is spoken, so it has to be words the reading highlight can follow, not a label.
## [param extra] is merged into every word (a hand marks its headings underlined).
func _set_line_words(text: String, fs: int, emph: int, center: bool, extra := {}) -> void:
	var toks := tokens(text)
	if toks.is_empty():
		return
	var lh := _lh(fs)
	var sp := measure(" ", emph, fs)
	var widths := PackedFloat64Array()
	var gaps := PackedFloat64Array()
	for t: Variant in toks:
		widths.append(measure(String(t["text"]), emph | int(t["emph"]), fs)
			+ (_mark_room((t["cites"] as PackedInt32Array).size()) if (t as Dictionary).has("cites") else 0.0))
		gaps.append(sp)
	var i := 0
	while i < toks.size():
		if _y + lh > _floor():
			_open_page()
		var c := column(_p)
		var j := LineBreak.fit(widths, gaps, i, toks.size(), c.y - c.x)
		var used := LineBreak.span(widths, gaps, i, j)
		var x0 := c.x + ((c.y - c.x - used) * 0.5 if center else 0.0)
		var x := x0
		var base_y := _baseline(_y, lh)
		for k in range(i, j):
			var t: Dictionary = toks[k]
			var w := widths[k]
			var off := _ink_offset(words.size(), _y, x - x0)
			var wd := {"page": _p, "text": String(t["text"]), "norm": norm(String(t["text"])),
				"emph": emph | int(t["emph"]), "fs": fs, "base": Vector2(x, base_y) + off,
				"speaker": _speaker,
				"rect": Rect2(x + off.x, _y + lh * 0.08 + off.y, w, lh * 0.86)}
			wd.merge(extra)
			words.append(wd)
			(pages[_p]["words"] as Array).append(words.size() - 1)
			if t.has("cites"):
				var mw := _mark_room((t["cites"] as PackedInt32Array).size())
				wd["rect"] = Rect2((wd["rect"] as Rect2).position, (wd["rect"] as Rect2).size - Vector2(mw, 0.0))
				_mark(t["cites"], Vector2(x + w - mw, base_y) + off, fs)
			x += w + sp
		_y += lh
		i = j


# --- citations ------------------------------------------------------------------

## How this layout prints the note's citations: [member citations] (a layout that cannot set a footnote answers otherwise).
func citations_how() -> Dictionary:
	return citations


## [param source] with its citations as this layout prints them ([method Citations.printed]), its footnotes' words kept in
## [member notes].
func _cited(source: String) -> String:
	_foot = {}
	_band_end = {}
	_notes_over = {}
	var got := Citations.printed(source, citations_how())
	notes = got["notes"]
	return String(got["text"])


## Where a line on the page being set must end: [method _bottom], above the notes the page has so far and [param adds] ([method
## _notes_new]); the top where they would not fit under the page's foot band.
func _floor(adds: Array = []) -> float:
	var b := _bottom()
	if is_inf(b) or (adds.is_empty() and not _foot.has(_p)):
		return b
	var all: Array = (_foot.get(_p, []) as Array) + adds
	var top := _notes_end(_p) - _notes_h(all)
	if _band_end.has(_p) and top < float(_band_end[_p]):
		return _top()
	return minf(b, top)


## The notes words [param from] to [param to] of [param toks] bring to the page being set: `[{text, lines}]`, each once.
func _notes_new(toks: Array, from: int, to: int) -> Array:
	var out: Array = []
	if notes.is_empty():
		return out
	var have: Array = _foot.get(_p, [])
	for k in range(from, to):
		for c in ((toks[k] as Dictionary).get("cites", PackedInt32Array()) as PackedInt32Array):
			if c < 0 or c >= notes.size() or _has_note(have, notes[c]) or _has_note(out, notes[c]):
				continue
			out.append({"text": notes[c], "lines": _note_lines(notes[c]), "body": body_fs})
	return out


static func _has_note(list: Array, text: String) -> bool:
	for e: Variant in list:
		if String((e as Dictionary)["text"]) == text:
			return true
	return false


## The marks of [param cites] set raised after a word whose end is at [param at] (on its baseline): a note the page has not set
## yet takes the page's next mark ([method Citations.label_of]), one it has keeps its own.
func _mark(cites: PackedInt32Array, at: Vector2, _fs: int) -> void:
	var list: Array = _foot.get(_p, [])
	var said := PackedStringArray()
	for c in cites:
		if c < 0 or c >= notes.size():
			continue
		var label := ""
		for e: Variant in list:
			if String((e as Dictionary)["text"]) == notes[c]:
				label = String(e["label"])
		if label.is_empty():
			label = Citations.label_of(list.size() + 1, String(citations.get("marks", "numbers")))
			list.append({"text": notes[c], "lines": _note_lines(notes[c]), "label": label, "body": body_fs})
		if not said.has(label):
			said.append(label)
	_foot[_p] = list
	if said.is_empty():
		return
	(pages[_p]["labels"] as Array).append({"text": ",".join(said), "pos": at + Vector2(float(body_fs) * 0.03,
		-float(body_fs) * 0.36), "fs": _mark_fs(), "emph": 0, "align_w": -1.0, "halign": HORIZONTAL_ALIGNMENT_LEFT,
		"tone": 0.9, "cite": true})


## Each page's notes at the foot of its text under a short rule, a line a label: its mark raised, its words hung after it - in
## sizes of the body they were set beside.
func _set_notes() -> void:
	for p: Variant in _foot:
		var list: Array = _foot[p]
		if list.is_empty():
			continue
		var body := int((list[0] as Dictionary).get("body", body_fs))
		var nfs := _note_fs(body)
		var lh := _note_lh(body)
		var hang := _note_hang(body)
		var c := column(int(p))
		var y := _notes_end(int(p)) - _notes_h(list)
		var labels: Array = pages[int(p)]["labels"]
		labels.append({"text": "", "rule": (c.y - c.x) * NOTE_RULE, "pos": Vector2(c.x, y + lh * NOTE_GAP * 0.4), "fs": nfs,
			"emph": 0, "align_w": -1.0, "halign": HORIZONTAL_ALIGNMENT_LEFT, "tone": 0.45, "cite": true, "foot": true})
		y += lh * NOTE_GAP
		for e: Variant in list:
			var first := true
			for line in ((e as Dictionary)["lines"] as PackedStringArray):
				var base := y + lh * 0.76
				if first:
					labels.append({"text": String(e["label"]), "pos": Vector2(c.x, base - float(nfs) * 0.3), "fs": _mark_fs(body),
						"emph": 0, "align_w": -1.0, "halign": HORIZONTAL_ALIGNMENT_LEFT, "tone": 0.82, "cite": true, "foot": true,
						"mark": true})
					first = false
				labels.append({"text": line, "pos": Vector2(c.x + hang, base), "fs": nfs, "emph": 0, "align_w": -1.0,
					"halign": HORIZONTAL_ALIGNMENT_LEFT, "tone": 0.82, "cite": true, "foot": true})
				y += lh


## How tall the notes [param list] stand at a page's foot: their lines and the room over them.
func _notes_h(list: Array) -> float:
	if list.is_empty():
		return 0.0
	var n := 0
	for e: Variant in list:
		n += ((e as Dictionary)["lines"] as PackedStringArray).size()
	return _note_lh(int((list[0] as Dictionary).get("body", body_fs))) * (NOTE_GAP + float(n))


## Where a page's notes end: the foot of its text.
func _notes_foot() -> float:
	return PAGE.y - MARGIN_BOTTOM


## Where page [param p]'s notes end: over its foot band where it had none when the band was set, else [method _notes_foot].
func _notes_end(p: int) -> float:
	return float(_notes_over[p]) if _notes_over.has(p) else _notes_foot()


## A footnote's mark, its words and their line pitch beside a body of size [param body] (0: the body being set).
func _mark_fs(body := 0) -> int:
	return maxi(10, int(round(float(body if body > 0 else body_fs) * MARK_SHARE)))


func _note_fs(body := 0) -> int:
	return maxi(10, int(round(float(body if body > 0 else body_fs) * NOTE_SHARE)))


func _note_lh(body := 0) -> float:
	return float(_note_fs(body)) * NOTE_LEADING


## The room [param n] footnote marks take after their word, parted by commas.
func _mark_room(n := 1) -> float:
	return measure("8,".repeat(maxi(n, 1) - 1) + "8", 0, _mark_fs()) + float(body_fs) * 0.05


## How far a note's words hang in from its mark.
func _note_hang(body := 0) -> float:
	return measure("00", 0, _mark_fs(body)) + float(_note_fs(body)) * 0.35


## Note [param text] in lines the column's width less the hang, at most [constant NOTE_LINES].
func _note_lines(text: String) -> PackedStringArray:
	var c := column(maxi(_p, 0))
	var fs := _note_fs()
	return wrapped(text, func(s: String) -> float: return measure(s, 0, fs), c.y - c.x - _note_hang(), NOTE_LINES)


## [param text] broken into lines at most [param width] wide by [param measure_by] (`(text) -> px`), at most [param most] of
## them, the last cut short with an ellipsis where the words run on ([LineBreak]: a word wider than a line stands alone).
static func wrapped(text: String, measure_by: Callable, width: float, most: int) -> PackedStringArray:
	var ws := text.split(" ", false)
	var widths := PackedFloat64Array()
	var gaps := PackedFloat64Array()
	var sp := float(measure_by.call(" "))
	for w in ws:
		widths.append(float(measure_by.call(w)))
		gaps.append(sp)
	var out := PackedStringArray()
	var i := 0
	for j in LineBreak.ends(widths, gaps, 0, ws.size(), width):
		out.append(" ".join(ws.slice(i, j)))
		i = j
	if out.size() > most:
		var last := out[most - 1]
		while not last.is_empty() and float(measure_by.call(last + "…")) > width:
			var cut := last.rfind(" ")
			last = last.substr(0, cut) if cut > 0 else ""
		out.resize(most)
		out[most - 1] = last.rstrip(" ,;:.") + "…"
	return out


# --- hooks a layout in another hand overrides ------------------------------------------

## Everything is set. A layout with something to work out from the finished pages does it here.
func _finish() -> void:
	pass


## A drawing made on the page. A printed book has no hand to make one, so it is set like any
## inline picture; [HandLayout] draws it into the writing.
func _sketch(b: Dictionary) -> void:
	_float(b)


## Justify every line but a paragraph's last. Print does; handwriting does not.
func _justify() -> bool:
	return true


## The baseline of a line whose box starts at [param y] and is [param lh] tall.
func _baseline(y: float, lh: float) -> float:
	return y + lh * 0.72


## How far word [param _i] strays from where the typesetter put it, [param _dx] along its
## line. Type does not stray.
func _ink_offset(_i: int, _line_y: float, _dx: float) -> Vector2:
	return Vector2.ZERO


## How many of a paragraph's opening tokens are set in the margin rather than the column. None,
## in a book.
func _margin_lead(_toks: Array) -> int:
	return 0


## Set tokens [0, n) of a paragraph in the margin beside its first line, appending them to
## [member words]. Only reached when [method _margin_lead] answers more than 0.
func _set_margin(_toks: Array, _widths: Array, _n: int, _base_y: float, _fs: int, _lh: float) -> void:
	pass
