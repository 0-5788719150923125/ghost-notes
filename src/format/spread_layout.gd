extends BookLayout
class_name SpreadLayout

## SpreadLayout - a chapter set a scene to a spread, its picture over its words: what each scene shows over the top of both its
## pages and its words below, split over the two. Where the words begin, how big they are and how much stands over them are a row
## ([constant SCHEMA], `data/spreads/`).
##
## A scene opens at a picture mark that follows words (the chapter's first marks open the first): its cut-outs (`<!-- popup: -->`)
## stand on that spread ([member pieces], farthest back first, at most the row's `most`), its picture (`<!-- image: -->`) stands
## behind them as the scenery ([member backs]), a floor (`<!-- image (floor): -->`, seen from above) is printed across the top of
## both pages under them ([method band]), and its words are set below, split at the line nearest half their height (a few lines,
## only between their paragraphs) - set smaller, down to the row's `least`, where at its `size` they would outrun their two pages;
## only words that outrun even that go on to a spread with nothing standing. The title is the cover's alone: no spread prints it.
## What follows the unread line ([method Manuscript.unread_part]) is set smaller on spreads of its own at the back ([member
## back_from]): never read, so never followed. A citation footnoted ([member BookLayout.citations]) has its note at the foot of
## the page its mark is on, under the words.
##
## Page space is the book's ([constant BookLayout.PAGE]); a spread is pages 2s and 2s + 1.
##
## Test: tests/format/spread_layout_unit.gd, tests/format/popup_check.gd, tests/format/citations_layout_unit.gd.

const SIZE := {"type": "whole", "min": 8, "max": 200, "required": true}
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is set, in a sentence."},
	"text_top": {"type": "number", "min": 0.05, "max": 0.95, "required": true,
		"blurb": "Where a scene's words start, as a share of the page's height: what is shown is above."},
	"size": SIZE,
	"least": SIZE,
	"step": {"type": "whole", "min": 1, "max": 20, "default": 2,
		"blurb": "How much smaller a scene's words are set at a time, from `size` down to `least`, to keep them on its spread."},
	"back_size": SIZE,
	"gap": {"type": "number", "min": 0.0, "max": 400.0, "default": 46.0,
		"blurb": "A printed picture ends this far above the words (px)."},
	"most": {"type": "whole", "min": 0, "max": 12, "default": 3, "blurb": "Cut-outs one spread stands; more are left lying."},
	"few": {"type": "whole", "min": 0, "max": 40, "default": 5,
		"blurb": "A scene of at most this many lines is split only between its paragraphs: one paragraph stays whole on its left page."},
	"head_taller": {"type": "number", "min": 1.0, "max": 4.0, "default": 1.15,
		"blurb": "A line this much taller than the scene's last is a heading: a short scene is never split under one."}}}

## Per spread, what stands on it: `[{key, prompt}]`, farthest back first; [] for a spread with none.
var pieces: Array = []
## Per spread, the scenery standing behind its pieces: `{key, prompt}`, or {} for none.
var backs: Array = []
## Per spread, the scene it shows (its index among the scenes), or -1 (words run on, or the back).
var scene_of: Array = []
## Per spread, the script's brief for it (`<!-- spread: -->`, what its paper engineer makes in layers), "" for none.
var briefs: Array = []
## The first spread of back matter (what follows the unread line), or -1 for none.
var back_from := -1

var _limit := 0.0            # where the line being set must end: the split, or the page's foot
var _back := false

var _text_top := 0.5
var _size := 38
var _least := 28
var _step := 2
var _back_size := 23
var _gap := 0.0
var _most := 3
var _few := 5
var _head_taller := 1.15


## Set as row [param row] has it.
func _init(row: Dictionary) -> void:
	var r: Dictionary = Schema.filled(row, SCHEMA)
	_text_top = float(r["text_top"])
	_size = int(r["size"])
	_least = mini(int(r["least"]), _size)
	_step = int(r["step"])
	_back_size = int(r["back_size"])
	_gap = float(r["gap"])
	_most = int(r["most"])
	_few = int(r["few"])
	_head_taller = float(r["head_taller"])


## The part of a page over a scene's words, what it shows printed there (px).
func band() -> Rect2:
	return Rect2(0.0, 0.0, PAGE.x, PAGE.y * _text_top - _gap)


func build(source: String, image_size: Callable, title_override := "") -> void:
	source = _cited(source)
	_images_at = image_size
	_hes_re = RegEx.new()
	_hes_re.compile(Manuscript.HESITATION)
	pages = []
	words = []
	pieces = []
	backs = []
	scene_of = []
	briefs = []
	back_from = -1
	_back = false
	body_fs = _size
	title = title_override if not title_override.is_empty() else _title_of(source)
	var scenes := scenes_of(_take_cover(Manuscript.blocks(Manuscript.read_part(source))))
	if scenes.is_empty():
		scenes = [{"art": [], "pops": [], "brief": [], "text": []}]
	for i in scenes.size():
		_scene(scenes[i], i == 0, i)
	var back := Manuscript.blocks(Manuscript.unread_part(source))
	if not back.is_empty():
		_back_matter(back)
	_set_notes()
	_finish()


## [param blocks] ([method Manuscript.blocks]) as scenes: `[{art, pops, brief, text}]`. A picture mark after words opens the
## next scene; a cut-out is one of its `pops`, a spread's brief its `brief`, any other picture its `art`.
static func scenes_of(blocks: Array) -> Array:
	var out: Array = []
	var cur := {}
	for b: Dictionary in blocks:
		var kind := String((b as Dictionary)["kind"])
		if kind == "image":
			if cur.is_empty() or not (cur["text"] as Array).is_empty():
				cur = {"art": [], "pops": [], "brief": [], "text": []}
				out.append(cur)
			(cur["pops" if bool(b.get("popup", false))
				else ("brief" if bool(b.get("brief", false)) else "art")] as Array).append(b)
			continue
		if cur.is_empty():
			cur = {"art": [], "pops": [], "brief": [], "text": []}
			out.append(cur)
		(cur["text"] as Array).append(b)
	return out


func spreads() -> int:
	return pages.size() / 2


# --- a scene's spread ------------------------------------------------------------

func _scene(sc: Dictionary, first: bool, index: int) -> void:
	var s := _spread_open()
	scene_of[s] = index
	var brief: Array = sc.get("brief", [])
	briefs[s] = String((brief[0] as Dictionary)["prompt"]) if not brief.is_empty() else ""
	var pops: Array = sc["pops"]
	if pops.size() > _most:
		push_warning("ghost: a spread stands %d cut-outs at most; %d are left lying" % [_most,
			pops.size() - _most])
	var stand: Array = []
	for b: Variant in pops.slice(0, _most):
		stand.append({"key": String(b["key"]), "prompt": String(b["prompt"])})
	pieces[s] = stand
	var art: Array = sc["art"]
	var floor: Array = art.filter(func(b: Dictionary) -> bool: return String(b.get("placement", "")) == "floor")
	var scenery: Array = art.filter(func(b: Dictionary) -> bool: return String(b.get("placement", "")) != "floor")
	if not scenery.is_empty():
		backs[s] = {"key": String(scenery[0]["key"]), "prompt": String(scenery[0]["prompt"])}
	if not floor.is_empty():
		var b: Dictionary = floor[0]
		for side in 2:
			(pages[s * 2 + side]["images"] as Array).append({"rect": band(),
				"key": String(b.get("key", "")), "prompt": String(b.get("prompt", "")), "full": false, "span": side,
				"sketch": bool(b.get("sketch", false))})
	# Measured on one endless column, then set again split at the line nearest half its height - smaller, a step at a time to
	# the row's `least`, where its words would outrun its two pages: a scene's words stay on its own spread
	var lines := _measure(sc, first)
	while not _fits_spread(lines) and body_fs > _least:
		body_fs = maxi(body_fs - _step, _least)
		lines = _measure(sc, first)
	# ...and set for real: where it spills all the same (its footnotes take their room at the pages' foot, which one endless
	# column never shows), set again a step smaller, from what stood before it
	var before := _held(s)
	while true:
		_limit = _split_at(lines)
		_set_text(sc, first)
		if pages.size() == int(before["pages"]) or body_fs <= _least:
			break
		_back_to(before, s)
		body_fs = maxi(body_fs - _step, _least)
		lines = _measure(sc, first)
	body_fs = _size


## What a scene's setting changes, held before it is set on spread [param s]: so a scene that spills can be set again.
func _held(s: int) -> Dictionary:
	return {"pages": pages.size(), "words": words.size(), "spreads": pieces.size(), "p": _p, "y": _y,
		"floats": _floats.duplicate(), "foot": _foot.duplicate(true), "band_end": _band_end.duplicate(),
		"notes_over": _notes_over.duplicate(),
		"page_words": [(pages[s * 2]["words"] as Array).size(), (pages[s * 2 + 1]["words"] as Array).size()],
		"page_labels": [(pages[s * 2]["labels"] as Array).size(), (pages[s * 2 + 1]["labels"] as Array).size()]}


## Everything a scene's setting changed put back as [param held] (from [method _held] on spread [param s]).
func _back_to(held: Dictionary, s: int) -> void:
	pages.resize(int(held["pages"]))
	words.resize(int(held["words"]))
	for i in 2:
		var pg: Dictionary = pages[s * 2 + i]
		pg["words"] = (pg["words"] as Array).slice(0, int(held["page_words"][i]))
		pg["labels"] = (pg["labels"] as Array).slice(0, int(held["page_labels"][i]))
	var n := int(held["spreads"])
	pieces.resize(n)
	backs.resize(n)
	scene_of.resize(n)
	briefs.resize(n)
	_p = int(held["p"])
	_y = float(held["y"])
	_floats = (held["floats"] as Array).duplicate()
	_foot = (held["foot"] as Dictionary).duplicate(true)
	_band_end = (held["band_end"] as Dictionary).duplicate()
	_notes_over = (held["notes_over"] as Dictionary).duplicate()


## Whether a scene's [param lines] (as [method _measure] gives them, `[top, foot]` each) fit the two pages of its spread: their
## height within twice the room from where they start to the page's foot, a line's worth spared for where the split falls.
func _fits_spread(lines: Array) -> bool:
	if lines.is_empty():
		return true
	var top := float((lines[0] as Array)[0])
	var tall := float((lines[lines.size() - 1] as Array)[1]) - top
	var line := float((lines[0] as Array)[1]) - top
	return tall + line <= 2.0 * (_page_foot() - top)


## Open the next spread at its left page, its right page made beside it; the words start at the top of the text.
func _spread_open() -> int:
	if pages.size() % 2 == 1:
		_new_page("blank")
	_new_page("text")
	_new_page("text")
	pieces.append([])
	backs.append({})
	scene_of.append(-1)
	briefs.append("")
	_p = pages.size() - 2
	_y = _top()
	_limit = _page_foot()
	_floats = []
	return pages.size() / 2 - 1


## The scene's words as set from where the column stands.
func _set_text(sc: Dictionary, first: bool) -> void:
	var no_indent := true
	for b: Dictionary in sc["text"]:
		_speaker = String(b.get("speaker", ""))
		match String(b["kind"]):
			"heading":
				_space(0.4)
				_heading(String(b["text"]), int(b.get("level", 1)))
				no_indent = true
			"rule":
				_rule()
				no_indent = true
			"para":
				_space(PARA_GAP * 0.6)
				_paragraph(String(b["text"]), not no_indent, Manuscript.is_scene_line(String(b["text"])))
				no_indent = false


## Every line of the scene as set on one endless column from the top of the text: `[[top, bottom], ...]`, nothing kept.
func _measure(sc: Dictionary, first: bool) -> Array:
	var w0 := words.size()
	var pg: Dictionary = pages[_p]
	var pw0 := (pg["words"] as Array).size()
	var pl0 := (pg["labels"] as Array).size()
	var y0 := _y
	var foot0 := _foot.duplicate(true)
	_limit = INF
	_set_text(sc, first)
	var lines: Array = []
	for i in range(w0, words.size()):
		var w: Dictionary = words[i]
		var lh := _lh(int(w["fs"]))
		var top := (w["rect"] as Rect2).position.y - lh * 0.08
		if lines.is_empty() or absf(float((lines[lines.size() - 1] as Array)[0]) - top) > 1.0:
			lines.append([top, top + lh])
	words.resize(w0)
	pg["words"] = (pg["words"] as Array).slice(0, pw0)
	pg["labels"] = (pg["labels"] as Array).slice(0, pl0)
	_foot = foot0
	_y = y0
	_p = pages.size() - 2
	return lines


## Where the left page's words end so the two pages hold about as much: just past a line near half the scene's
## height - the end of a paragraph where one leaves the pages within two lines of each other, else the line whose foot is
## nearest - and only where what is left fits on the right page (a paragraph's end that would push a line onto a spread of its
## own is passed over). A scene of a few lines (the row's `few`) is split only between paragraphs, at the end nearest
## half, so each page holds whole ones (a line or two cut from a paragraph reads as a mistake); of one paragraph, its words
## stay on the left page.
func _split_at(lines: Array) -> float:
	if lines.size() < 2:
		return _page_foot()
	var few := lines.size() <= _few
	var top := float((lines[0] as Array)[0])
	var last: Array = lines[lines.size() - 1]
	var bottom := float(last[1])
	var height := bottom - top
	var room := _page_foot() - top
	var half := height * 0.5
	# (a paragraph's end is taken over the nearest line only within a line's height of half: two lines between the pages)
	var line_h := height / float(lines.size())
	var best := -1
	var best_para := -1
	for i in lines.size() - 1:
		var foot := float((lines[i] as Array)[1])
		if foot - top > room or bottom - foot > room:
			continue                 # the left page would overflow, or the right one
		var off := absf(foot - top - half)
		if best < 0 or off < absf(float((lines[best] as Array)[1]) - top - half):
			best = i
		# a paragraph ends where the next line starts after a gap
		var ends := float((lines[i + 1] as Array)[0]) > foot + 1.0
		var near := off <= line_h
		if few:
			near = foot - float((lines[i] as Array)[0]) <= (float(last[1]) - float(last[0])) * _head_taller
		if ends and near and (best_para < 0 or off < absf(float((lines[best_para] as Array)[1]) - top - half)):
			best_para = i
	var at := best_para if best_para >= 0 or few else best
	if at < 0:
		return _page_foot()
	return minf(float((lines[at] as Array)[1]) + 0.5, _page_foot())


## Words past the left page's split go to the right page; past the right page's foot, to a spread with nothing standing.
func _open_page(_first := false) -> void:
	if _p % 2 == 0 and _p + 1 < pages.size():
		_p += 1
	else:
		_spread_open()
	_y = _top()
	_limit = _page_foot()


# --- the back --------------------------------------------------------------------

## What follows the unread line, on spreads of its own, smaller and set ragged from the top margin.
func _back_matter(blocks: Array) -> void:
	_back = true
	body_fs = _back_size
	back_from = _spread_open()
	for b: Dictionary in blocks:
		_speaker = String(b.get("speaker", ""))
		match String(b["kind"]):
			"heading":
				_space(0.6)
				_heading(String(b["text"]), int(b.get("level", 1)))
			"rule":
				_rule()
			"para":
				_space(PARA_GAP * 0.7)
				_paragraph(String(b["text"]), false, false)
			"image":
				pass


## A word too wide for the column (a source's address) broken so it wraps: its [method breaks] set hard against each other on as
## few lines as hold them ([LineBreak]).
func tokens(text: String) -> Array:
	var out := super.tokens(text)
	if not _back:
		return out
	var c := column(maxi(_p, 0))
	var room := (c.y - c.x) * 0.96
	var split: Array = []
	for t: Dictionary in out:
		var em := int(t["emph"])
		var wide := func(s: String) -> float: return face(em).get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, body_fs).x
		var parts := breaks(String(t["text"]), wide, room)
		var widths := PackedFloat64Array()
		for q in parts:
			widths.append(float(wide.call(q)))
		var gaps := PackedFloat64Array()
		gaps.resize(parts.size())
		var i := 0
		for e in LineBreak.ends(widths, gaps, 0, parts.size(), room):
			split.append({"text": "".join(parts.slice(i, e)), "emph": em})
			i = e
	return split


## Where [param word] may break, as [param wide] (`(text) -> width`) measures it in a column [param room] wide: after each
## slash, dot, dash, underscore, question mark or ampersand, and inside a run of none where it outgrows the column. Pure.
static func breaks(word: String, wide: Callable, room: float) -> PackedStringArray:
	var out := PackedStringArray()
	var piece := ""
	for ch in word:
		if not piece.is_empty() and float(wide.call(piece + ch)) > room:
			out.append(piece)
			piece = ""
		piece += ch
		if ch in ["/", ".", "-", "_", "?", "&"]:
			out.append(piece)
			piece = ""
	if not piece.is_empty():
		out.append(piece)
	return out


# --- hooks -----------------------------------------------------------------------

func _top() -> float:
	return MARGIN_TOP if _back else PAGE.y * _text_top


func _bottom() -> float:
	return _limit


func _page_foot() -> float:
	return PAGE.y - MARGIN_BOTTOM * 0.7


func _notes_foot() -> float:
	return _page_foot()


## Sources are set ragged: an address justified opens rivers.
func _justify() -> bool:
	return not _back


func _finish() -> void:
	if pages.size() % 2 == 1:
		_new_page("blank")
	while pieces.size() < spreads():
		pieces.append([])
	while backs.size() < spreads():
		backs.append({})
	while scene_of.size() < spreads():
		scene_of.append(-1)
	while briefs.size() < spreads():
		briefs.append("")
	for pg: Variant in pages:
		(pg as Dictionary)["folio"] = 0
