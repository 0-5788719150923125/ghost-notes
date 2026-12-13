extends FormatPart
class_name BookPagePart

## BookPagePart - a book's page drawn: its paper and its ink, the words set as they were typeset and lit as they are said, its
## pictures and sketches: a part of every book's definition, after its pages ([BookPagesPart], `the_pages`) and the bound book
## ([BoundBookPart], `the_bound_book`), whose leaves show its page targets.
##
## Each visible page is a SubViewport drawn by [BookPagePart.PageCanvas], redrawn only when what is printed or lit on it changes.
## Four page targets cover the worst case, a turn (old left, old right, new left and new right all in shot). The words are lit as
## a trail ([LitWords], of [method TypesetPages.trail]): each letter in its own hue the moment it is said, cooling back to ink.
## THE LIT WORDS ARE SEEN IN ANY LIGHT: beside each page target is one of its lit letters alone ([method draw_glow],
## [BookPagePart.GlowCanvas]), by which a leaf keeps their hue under a colored light ([PaperLight]'s `own_hue`) and lets them
## shine of their own in shadow (`glow`).
##
## Its paper is rolled each session, cream (a novel's), or white (`paper`); its ink a warm near-black rolled with it, or a pen's
## ink by name (`ink`). Pages a pen writes (a writing page on the book's leaves, [PagePart]: its [PageState]'s [method
## PageState.ink_of], [method PageState.written_of] and [method PageState.sketches_of]) show its ink in place of the words, each
## target in layers - its paper, drawn as its page comes; over it the pen's ink, a picture drawn once on a worker and shown as far
## as the pen has got ([InkPicture.PageLayer], the one way ink becomes visible); a sketch laid as the nib sweeps it; and over them
## the pictures and what hangs on them - so a frame draws no ink, and the target is rendered again only when what it shows
## changed. A layout that writes on rules ([method BookLayout.ruling]) has them drawn on its paper, with the red margin line. A
## book in another hand (one written in a hand, a pop-up book, clipped photos) answers how a page is drawn in its place on its
## [PageDrawing] (its paper, a word's ink and place, what is laid over it, the margin round its target), and its `book_*`
## questions of a picture and what else a page's picture depends on.
##
## Test: tests/format/format_parts_check.gd, tests/format/notebook_check.gd, tests/format/popup_check.gd; its pixels
## tests/format/book_look_probe.gd.

## The paper, the ink and how sharp a page is drawn - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"paper": {"label": "Paper", "type": "choice", "options": ["cream", "white"], "default": "cream",
		"blurb": "The paper: `cream` a novel's, `white` with the faintest warmth (a ruled pad's), each rolled per session."},
	"ink": {"label": "Ink", "type": "text", "default": "",
		"blurb": "The ink words are set in where a voice names none: empty for a warm near-black rolled per session, else a pen's ink by name (`black`, `blue`)."},
	"scale": {"label": "Sharpness", "type": "number", "default": 1.0,
		"blurb": "A page target's pixels for each of the page's own: 1 for type seen whole; more where the camera comes close to what is drawn on it (a page of frames)."},
	"glow": {"label": "Lit words' glow", "type": "fraction", "default": 0.2, "note": true, "step": 0.02,
		"blurb": "How much the words shine of their own as they are said, so they are read where shadow lies on the page: 0 colored ink alone, as dark as its page."},
	"lit_ink": {"label": "Lit ink", "type": "fraction", "default": 0.55,
		"blurb": "How dark a lit letter's ink is printed (its color's value): the same hue shines at full value where the page glows."},
	"read_ink": {"label": "Read ink", "type": "fraction", "default": 0.12,
		"blurb": "How far the ink of words already read lifts toward the paper: a voice's color stays its color."},
	"rules": {"label": "Rules", "type": "map", "default": {"line": "#80a8dbc7", "margin": "#db5c66cc"}, "fields": {
		"line": {"label": "Rules", "type": "color"}, "margin": {"label": "Margin", "type": "color"}},
		"blurb": "A ruled page's rules and its margin line."},
	"gutter": {"label": "Gutter", "type": "map", "default": {"shade": "#402e1a", "deep": 0.215, "wide": 90.0}, "fields": {
		"shade": {"label": "Tone", "type": "color"}, "deep": {"label": "Depth", "type": "fraction"},
		"wide": {"label": "Width", "type": "number"}},
		"blurb": "The paper's shade toward the spine: its tone, how deep it lies there and how far out it reaches (page pixels)."},
}
## What the page drawn shares with the parts beside it ([PageDrawing]): the seed, paper and ink, the glow, the page targets, and
## how a page is drawn - its own until a part beside it answers in its place.
var drawing := PageDrawing.new()


func _init() -> void:
	drawing.draw_page = draw_page_own
	drawing.draw_paper = _draw_paper_own
	drawing.underline = _underline_own
	drawing.refresh_pages = _refresh_pages_own
var _hue0 := 0.0                 # where the sentence rainbow starts, per session
## The settings its drawing reads, as a session or a note sets them ([method _take_settings]).
var _lit_ink := 0.55
var _read_ink := 0.12
var _rule_col := Color.BLACK
var _margin_col := Color.BLACK
var _shade := Color.BLACK
var _shade_wide := 90.0

var _vps: Array = []             # 4 page SubViewports
var _canvases: Array = []
## Beside each page target, its lit letters alone ([method draw_glow]; none where a pen writes the pages), what each shows, and
## how much they shine (`glow`).
var _glows: Array = []
var _glow_canvases: Array = []
## What each target and its glow were last drawn for: the page, its words lit and how far it is read, and what else its picture
## depends on.
var _slots: Array[Slot] = [Slot.new(), Slot.new(), Slot.new(), Slot.new()]
var _laid: Object = null         # the layout the page targets were last given pages of
## Each target's paper, ink and sketches where a pen writes the pages ([method _ink_layers]).
var _inks: Array = []
## A page target's pixels for each of the page's own (`scale`), as the targets were made at mount.
var _scale := 1.0


## What this page shares, for a part that answers its questions and draws with its paper and ink.
func the_page() -> PageDrawing:
	return drawing


## The pages typeset (what the part that answers `the_pages` shares): what each page prints and where the reading is.
var pages: TypesetPages


## A page a pen writes on the book's leaves and the pen's plan ([PageState], [PenState]): its ink, how far it is written and its
## sketches; null where the words are set.
var page_st: PageState
var pen_st: PenState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	pages = format.asked("the_pages")
	page_st = PageState.of(format)
	pen_st = PenState.of(format)


## The part that answers book question [param q] (a hand's, a pop-up book's: its method of that name), null where none does
## and the page's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


## The part answering `book_page_state` ([method _answer]), asked once the page is in a format: null where the page's own stands.
var _state_taken := false
var _state_by: Object = null


func mount(st: SubViewport) -> void:
	super.mount(st)
	_scale = float(setting("scale"))
	var k := _scale
	var pad: float = drawing.page_pad.call()
	var top: float = drawing.page_pad_top.call()
	var bottom: float = drawing.page_pad_bottom.call()
	for i in 4:
		var vp := SubViewport.new()
		vp.size = Vector2i((BookLayout.PAGE + Vector2(pad, top + bottom)) * k)
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		if page_st != null:
			_inks.append(_ink_layers(vp, k))
		var c := PageCanvas.new()
		c.book = self
		c.scale = Vector2(k, k)
		vp.add_child(c)
		_vps.append(vp)
		_canvases.append(c)
		drawing.pictures.append(vp.get_texture())
		if page_st == null:
			var gv := SubViewport.new()
			gv.size = vp.size
			gv.transparent_bg = true
			gv.disable_3d = true
			gv.render_target_update_mode = SubViewport.UPDATE_ONCE
			add_child(gv)
			var gc := GlowCanvas.new()
			gc.book = self
			gc.scale = Vector2(k, k)
			gv.add_child(gc)
			_glows.append(gv)
			_glow_canvases.append(gc)
			drawing.lit.append(gv.get_texture())
	_take_settings()


func settings_changed() -> void:
	_take_settings()


func _take_settings() -> void:
	drawing.glow = float(setting("glow"))
	_lit_ink = float(setting("lit_ink"))
	_read_ink = float(setting("read_ink"))
	var rules: Dictionary = setting("rules")
	_rule_col = Color.html(String(rules["line"]))
	_margin_col = Color.html(String(rules["margin"]))
	var gutter: Dictionary = setting("gutter")
	_shade = Color(Color.html(String(gutter["shade"])), float(gutter["deep"]))
	_shade_wide = float(gutter["wide"])


## A page target's writing, under its pictures: its paper ([PaperCanvas]), the pen's ink over it ([InkPicture.PageLayer]) and the
## sketches laid as the nib sweeps them ([SketchCanvas]) - `[paper, ink, sketches]`.
func _ink_layers(vp: SubViewport, k: float) -> Array:
	var paper := PaperCanvas.new()
	paper.book = self
	paper.scale = Vector2(k, k)
	vp.add_child(paper)
	var ink := InkPicture.PageLayer.new()
	vp.add_child(ink)
	var sketches := SketchCanvas.new()
	sketches.book = self
	sketches.scale = Vector2(k, k)
	vp.add_child(sketches)
	return [paper, ink, sketches]


func begin_session() -> void:
	super.begin_session()
	var seed := format.feed.session_seed()
	drawing.seed = seed
	_hue0 = LitWords.hue_of(seed)
	var roll := BookKit.roll(seed)
	drawing.paper = BookKit.white_paper(seed) if String(setting("paper")) == "white" else roll["paper"]
	var ink := String(setting("ink"))
	drawing.ink = roll["ink"] if ink.is_empty() else HandLayout.ink_color(ink)
	_redraw_all()


func release() -> void:
	super.release()
	_redraw_all()


func bind_captions(subs: Variant) -> bool:
	super.bind_captions(subs)
	_redraw_all()
	return false


func advance(_features: Variant, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if pages.layout != null:
		_refresh_pages()


func _redraw_all() -> void:
	for i in _slots.size():
		_slots[i] = Slot.new()


## Every page target drawn again once the pages are typeset again (the leaves give the targets out afresh, [method
## PageDrawing.picture_of]; what each shows names its page, so a target given another is drawn again too).
func _take_layout() -> void:
	if pages.layout == _laid:
		return
	_laid = pages.layout
	_redraw_all()


## The targets drawn again where what they show changed ([member PageDrawing.refresh_pages]).
func _refresh_pages() -> void:
	_take_layout()
	drawing.refresh_pages.call()


## Redraw a page target only when what it shows has changed: its page, or the highlight
## lying on it. Every other page keeps the picture it already has.
func _refresh_pages_own() -> void:
	if page_st != null:
		_refresh_written()
		return
	var r := pages.reading()
	var now := heard_now(pages.subs, 0.0)
	var trail := pages.trail(r.heard, now) if r != null else null
	var pad: float = drawing.page_pad.call()
	var top: float = drawing.page_pad_top.call()
	for i in 4:
		var page := int(drawing.page_of[i])
		var slot := _slots[i]
		var read := _read_to(page, r)
		var lit := _lit_on(page, r, trail, now)
		# the page sits inside the margin: past its outer edge (left, on a left-hand page) and
		# its top
		var at := Vector2(pad if page % 2 == 0 else 0.0, top) * _scale
		var relit := not _as_lit(slot.lit, lit)
		if not slot.glown or relit or (lit != null and page != slot.page):
			slot.glown = true
			var g: GlowCanvas = _glow_canvases[i]
			g.page = page
			g.position = at
			g.lit = lit
			g.queue_redraw()
			(_glows[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		var state := _page_state(page)
		if slot.drawn and not relit and page == slot.page and read == slot.read and state == slot.state:
			continue
		slot.drawn = true
		slot.page = page
		slot.read = read
		slot.lit = lit
		slot.state = state
		var c: PageCanvas = _canvases[i]
		c.page = page
		c.position = at
		c.read = read
		c.lit = lit
		c.queue_redraw()
		(_vps[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


static func _as_lit(a: LitWords, b: LitWords) -> bool:
	return b == null if a == null else a.same(b)


## What a page target was last drawn for; where a pen writes the pages, the page its paper was drawn for (-2 none yet) and the
## sketches it lays.
class Slot extends RefCounted:
	var glown := false
	var drawn := false
	var page := -1
	var read := -1
	var lit: LitWords = null
	var state := ""
	var dry := -2
	var sketches: Array = []


## A written page target rendered again only where what it shows changed ([method _ink_layers]): its paper as its page comes,
## its ink as the pen moves (a uniform of its picture), a sketch as the nib sweeps it, its pictures as they lift ([method
## _page_state]).
func _refresh_written() -> void:
	var k := _scale
	var pad: float = drawing.page_pad.call()
	var top: float = drawing.page_pad_top.call()
	for i in 4:
		var page := int(drawing.page_of[i])
		var layers: Array = _inks[i]
		var at := Vector2(pad if page % 2 == 0 else 0.0, top) * k
		var changed := false
		var slot := _slots[i]
		if page != slot.dry:
			slot.dry = page
			(layers[0] as PaperCanvas).position = at
			(layers[1] as InkPicture.PageLayer).position = at
			(layers[2] as SketchCanvas).position = at
			(layers[0] as PaperCanvas).page = page
			(layers[0] as PaperCanvas).queue_redraw()
			(layers[2] as SketchCanvas).page = page
			changed = true
		var laid: InkPicture.Laid = page_st.ink_of(page, k) if page >= 0 else null
		var written := page_st.written_of(page, pen_st) if page >= 0 else 0.0
		changed = (layers[1] as InkPicture.PageLayer).show_ink(laid, written, drawing.ink) or changed
		var sketches: Array = page_st.sketches_of(page, pen_st) if page >= 0 else []
		if sketches != slot.sketches:
			slot.sketches = sketches
			(layers[2] as SketchCanvas).shown = sketches
			(layers[2] as SketchCanvas).queue_redraw()
			changed = true
		var state := _page_state(page)
		if not slot.drawn or page != slot.page or state != slot.state:
			slot.drawn = true
			slot.page = page
			slot.state = state
			var c: PageCanvas = _canvases[i]
			c.page = page
			c.position = at
			c.queue_redraw()
			changed = true
		if changed:
			(_vps[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


## Page [param page]'s paper under a pen's ink: the paper, its rules and margin.
func draw_paper_under(ci: CanvasItem, page: int) -> void:
	var lay: BookLayout = pages.layout if pages != null else null
	ci.draw_rect(Rect2(Vector2.ZERO, BookLayout.PAGE), drawing.paper)
	if lay != null and page >= 0 and page < lay.pages.size():
		drawing.draw_paper.call(ci, lay.pages[page])


## The sketches [param sketches] laid on page [param page] ([method PageState.sketches_of]), each as far down it as the nib has
## swept.
func draw_sketches(ci: CanvasItem, page: int, sketches: Array) -> void:
	# (the spread's pixels: a right-hand leaf's lies past a page's width)
	var dx := -BookLayout.PAGE.x if page % 2 == 1 else 0.0
	for d: Variant in sketches:
		_draw_sketched(ci, d as Dictionary, dx)


## A drawing as far as the nib has swept it ([param d]: its `sketch` key, its `rect` in the spread's pixels, the `nib` and
## the `rows` it sweeps, [method PictureFit.swept]), all of it once `done`.
func _draw_sketched(ci: CanvasItem, d: Dictionary, dx: float) -> void:
	var tex := pages.pictures.inked(String(d["sketch"]), drawing.ink)
	if tex == null:
		return
	var rect: Rect2 = d["rect"]
	rect.position.x += dx
	var box := PictureFit.contain(tex.get_size(), rect)
	if bool(d.get("done", false)):
		ci.draw_texture_rect(tex, box, false)
		return
	for part in PictureFit.swept(box, rect, (d["nib"] as Vector2) + Vector2(dx, 0.0), int(d.get("rows", 1))):
		ci.draw_texture_rect_region(tex, part, PictureFit.part_of(tex.get_size(), box, part))


## How far page [param page] is read: the word the reading is at, -1 for a page it has not come to.
func _read_to(page: int, r: WordsRead.Place) -> int:
	var lo := pages.page_span(page).x if r != null else -1
	return r.word if lo >= 0 and r.word >= lo else -1


## What lies lit on page [param page], of the trail [param trail] of a reading at [param r]: null for nothing - a page with
## nothing lit is settled and never drawn again.
func _lit_on(page: int, r: WordsRead.Place, trail: WordsRead.Trail, now: float) -> LitWords:
	var on := pages.page_span(page) if r != null else Vector2i(-1, -1)
	if on.x < 0:
		return null
	var out := LitWords.new()
	for i: int in trail.said:
		if i >= on.x and i <= on.y:
			out.said[i] = trail.said[i]
	if trail.front >= on.x and trail.front <= on.y:
		out.front = trail.front
	if out.said.is_empty() and (out.front < 0 or now - trail.front_span.y > BookKit.TRAIL_OVER):
		return null
	# Quantized, so a page redraws some twenty times a second while its trail cools.
	if out.front >= 0:
		out.span = trail.front_span
		out.frac = snappedf(r.frac, 0.02)
	out.now = snappedf(now, 0.05)
	out.char0 = pages.char0
	out.voice_of = pages.voice_of
	out.hue0 = _hue0
	return out


## Glyph [param gl] of word [param i] (set at [param base], size [param fs], on [param page]) drawn in [param col]: where it was
## typeset, or where a part beside the page has it ([member PageDrawing.glyph_xform]).
func _draw_glyph(ci: CanvasItem, gl: GlyphRun.Glyph, fs: int, i: int, base: Vector2, page: int, col: Color) -> void:
	gl.draw(ci, fs, base, col, drawing.glyph_xform.call(i, gl.start, base + gl.pos, page))


## The letters of page [param page] lit by [param lit], alone on nothing: each where the page prints it, in its hue at full
## value, as opaque as it is lit - what a leaf keeps the hue of and lets shine ([method Sheet.side]).
func draw_glow(ci: CanvasItem, page: int, lit: LitWords) -> void:
	var lay := pages.layout
	if lit == null or lay == null or page < 0 or page >= lay.pages.size():
		return
	for wi: Variant in lay.pages[page]["words"]:
		var i := int(wi)
		if not lit.lights(i):
			continue
		var w: Dictionary = lay.words[i]
		var text := String(w["text"])
		var fs := int(w["fs"])
		for gl in GlyphRun.of(lay.face(int(w["emph"])), text, fs):
			var g := lit.letter(i, gl.start, text.length())
			if g > 0.01:
				_draw_glyph(ci, gl, fs, i, w["base"], int(w["page"]), Color(lit.color(i, gl.start, 1.0), g))


## Draw page [param page] of the layout onto [param ci], read as far as word [param read] (-1 not yet), its words lit by [param
## lit].
func draw_page_own(ci: CanvasItem, page: int, read: int, lit: LitWords) -> void:
	var lay := pages.layout
	if page_st != null:
		# written: the paper and the ink are the layers under ([method _ink_layers]); here, what lies on them
		if lay != null and page >= 0 and page < lay.pages.size():
			for im: Variant in lay.pages[page]["images"]:
				if not bool((im as Dictionary).get("sketch", false)):
					_draw_image(ci, im)
			drawing.draw_overlay.call(ci, lay.pages[page])
		return
	var size := BookLayout.PAGE
	ci.draw_rect(Rect2(Vector2.ZERO, size), drawing.paper)
	if lay == null or page < 0 or page >= lay.pages.size():
		return
	var pg: Dictionary = lay.pages[page]
	drawing.draw_paper.call(ci, pg)
	for wi: Variant in pg["words"]:
		var w: Dictionary = lay.words[int(wi)]
		var ink: Color = drawing.ink_for.call(w)
		var i := int(wi)
		if read >= 0 and i < read:
			ink = ink.lerp(drawing.paper, _read_ink)
		var font := lay.face(int(w["emph"]))
		var text := String(w["text"])
		var fs := int(w["fs"])
		var lights := lit != null and lit.lights(i)
		var base: Vector2 = w["base"]
		for gl in GlyphRun.of(font, text, fs):
			var col := ink
			if lights:
				var g := lit.letter(i, gl.start, text.length())
				if g > 0.01:
					col = ink.lerp(lit.color(i, gl.start, _lit_ink), g)
			_draw_glyph(ci, gl, fs, i, base, int(w["page"]), col)
		drawing.decorate_word.call(ci, i, w, ink)
	for l: Dictionary in pg["labels"]:
		var lf := lay.face(int(l["emph"]))
		var ha := int(l.get("halign", HORIZONTAL_ALIGNMENT_CENTER))
		var lcol := Color(drawing.ink, float(l.get("tone", 1.0)))
		if l.has("rule"):
			# a short rule, over a page's footnotes
			ci.draw_line(l["pos"], (l["pos"] as Vector2) + Vector2(float(l["rule"]), 0.0), lcol, 1.6, true)
			continue
		ci.draw_string(lf, l["pos"], String(l["text"]), ha, float(l["align_w"]), int(l["fs"]), lcol)
		if bool(l.get("underline", false)):
			var tw := lf.get_string_size(String(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l["fs"])).x
			var lx: float = (l["pos"] as Vector2).x
			if ha == HORIZONTAL_ALIGNMENT_CENTER:
				lx += (float(l["align_w"]) - tw) * 0.5
			drawing.underline.call(ci, Vector2(lx, (l["pos"] as Vector2).y + float(l["fs"]) * 0.2), tw, lcol,
				hash(l["text"]))
	for im: Variant in pg["images"]:
		_draw_image(ci, im)
	drawing.draw_overlay.call(ci, pg)
	# No page numbers: this chapter does not start on page 2 of the real book, and a wrong folio is worse
	# than none.


## (asked of the part that answers `book_draw_image`, else the page's own, [method _draw_image_own])
func _draw_image(ci: CanvasItem, im: Dictionary) -> void:
	var by := _answer("book_draw_image")
	if by != null:
		by.call("book_draw_image", ci, im)
	else:
		_draw_image_own(ci, im)


func _draw_image_own(ci: CanvasItem, im: Dictionary) -> void:
	var rect: Rect2 = im["rect"]
	if bool(im.get("sketch", false)):
		_draw_sketch(ci, im)
		return
	var tex := pages.pictures.texture_for(String(im["key"]))
	if tex == null:
		# Not yet painted: a quiet frame holding the description, so the page shows where the picture goes.
		ci.draw_rect(rect, Color(drawing.ink, 0.035))
		ci.draw_rect(rect.grow(-10.0), Color(drawing.ink, 0.22), false, 1.5)
		var f: Font = pages.layout.face(1)
		var pad := 34.0
		var lines := maxi(1, int((rect.size.y - pad * 2.0 - 26.0) / 28.0))
		var est := mini(lines, int(ceil(f.get_string_size(String(im["prompt"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / maxf(1.0, rect.size.x - pad * 2.0))) + 1)
		ci.draw_multiline_string(f, rect.position + Vector2(pad,
			maxf(pad + 26.0, rect.size.y * 0.5 - float(est) * 14.0 + 20.0)),
			String(im["prompt"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - pad * 2.0, 22,
			lines, Color(drawing.ink, 0.45))
		return
	# Cover, not contain: the picture fills its plate and the spare axis is cropped evenly.
	ci.draw_texture_rect_region(tex, rect, PictureFit.cover(tex.get_size(), rect.size))
	ci.draw_rect(rect, Color(drawing.ink, 0.25), false, 1.0)


## A sketch: the drawing's ink laid on the page, contained in its rect (never cropped) and nothing at all
## until it exists.
func _draw_sketch(ci: CanvasItem, im: Dictionary) -> void:
	var tex := pages.pictures.inked(String(im["key"]), drawing.ink)
	if tex == null:
		return
	ci.draw_texture_rect(tex, PictureFit.contain(tex.get_size(), im["rect"]), false)


# --- the page's own, where no part beside it answers ----------------------------------------------

## The page under the words: its rules where its layout writes on them, the heavier top one and the red margin line, and a
## breath of shading toward the spine (the paper turns away from the light into the gutter).
func _draw_paper_own(ci: CanvasItem, pg: Dictionary) -> void:
	var size := BookLayout.PAGE
	var ruled: Dictionary = pages.layout.ruling() if pages != null and pages.layout != null else {}
	if not ruled.is_empty():
		RuledPaper.draw(ci, size, ruled, _rule_col, _margin_col)
	# (one gradient from the spine out, so no step of it shows)
	var spine_x := size.x if int(pg["side"]) == 0 else 0.0
	var out_x := spine_x - _shade_wide if spine_x > 0.0 else _shade_wide
	var deep := _shade
	var none := Color(_shade, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(spine_x, 0.0), Vector2(out_x, 0.0), Vector2(out_x, size.y),
		Vector2(spine_x, size.y)]), PackedColorArray([deep, none, none, deep]))


## (asked of the part that answers `book_page_state`, else the page's own, [method _page_state_own])
func _page_state(_page: int) -> String:
	if not _state_taken:
		_state_taken = format != null
		_state_by = _answer("book_page_state")
	return _state_by.call(&"book_page_state", _page) if _state_by != null else _page_state_own(_page)


## Anything else a page's picture depends on, so the page redraws when it changes. Nothing, in print.
func _page_state_own(_page: int) -> String:
	return ""


## A line under [param width] of text from [param at]: a plain rule, in print.
func _underline_own(ci: CanvasItem, at: Vector2, width: float, col: Color, _salt: int) -> void:
	ci.draw_line(at, at + Vector2(width, 0.0), col, 1.6, true)


## A written page target's paper, under the pen's ink ([method draw_paper_under]).
class PaperCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1

	func _draw() -> void:
		if book != null:
			book.draw_paper_under(self, page)


## A written page target's sketches, over the pen's ink ([method draw_sketches]).
class SketchCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1
	var shown: Array = []

	func _draw() -> void:
		if book != null and page >= 0:
			book.draw_sketches(self, page, shown)


## One page target's drawing surface: which page it shows, how far read and lit how; the page part does the drawing.
class PageCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1
	var read := -1
	var lit: LitWords = null

	func _draw() -> void:
		if book != null:
			book.drawing.draw_page.call(self, page, read, lit)


## A page's lit letters alone ([method BookPagePart.draw_glow]).
class GlowCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1
	var lit: LitWords = null

	func _draw() -> void:
		if book != null:
			book.draw_glow(self, page, lit)
