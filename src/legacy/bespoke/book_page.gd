extends FormatPart
class_name BookPagePart

## BookPagePart - a book's page drawn: its paper and its ink, the words set as they were typeset and lit as they are said, its
## pictures and sketches: a part of every book's definition, after its pages ([BookPagesPart], `the_pages`) and the bound book
## ([BoundBookPart], `the_bound_book`), whose leaves show its page targets.
##
## Each visible page is a SubViewport drawn by [BookPagePart.PageCanvas], redrawn only when what is printed or lit on it changes.
## Four page targets cover the worst case, a turn (old left, old right, new left and new right all in shot). The words are lit as
## a trail: each letter in its own hue the moment it is said, cooling back to ink by the clock alone ([method BookKit.trail],
## [method TypesetPages.trail]), through a pause and through words no page prints. THE LIT WORDS
## ARE SEEN IN ANY LIGHT: beside each page target is one of its lit letters alone ([method draw_glow], [BookPagePart.GlowCanvas]),
## by which a leaf keeps their hue under a colored light ([PaperLight]'s `own_hue`) and lets them shine of their own in shadow
## (`glow`).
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
}
## A ruled page's rules and its margin line.
const RULE_COL := Color(0.50, 0.66, 0.86, 0.78)
const MARGIN_COL := Color(0.86, 0.36, 0.40, 0.8)

## What the page drawn shares with the parts beside it ([PageDrawing]): the seed, paper and ink, the glow, the page targets, and
## how a page is drawn - its own until a part beside it answers in its place.
var drawing := PageDrawing.new()


func _init() -> void:
	drawing.draw_page = draw_page_own
	drawing.draw_paper = _draw_paper_own
	drawing.underline = _underline_own
	drawing.refresh_pages = _refresh_pages_own
var _seed_hue := 0.0             # where the sentence rainbow starts, per session

var _vps: Array = []             # 4 page SubViewports
var _canvases: Array = []
## Beside each page target, its lit letters alone ([method draw_glow]; none where a pen writes the pages), what each shows, and
## how much they shine (`glow`).
var _glows: Array = []
var _glow_canvases: Array = []
var _slot_glow := ["?", "?", "?", "?"]
var _slot_state := ["", "", "", ""]
var _laid: Object = null         # the layout the page targets were last given pages of
## Each target's paper, ink and sketches where a pen writes the pages ([method _ink_layers]), the page each target's paper was
## drawn for and the sketches it lays.
var _inks: Array = []
var _slot_dry := [-2, -2, -2, -2]
var _slot_wet: Array = [[], [], [], []]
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
	drawing.glow = float(setting("glow"))


func settings_changed() -> void:
	drawing.glow = float(setting("glow"))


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
	_seed_hue = float(hash([seed, "hue"]) & 0xFFFF) / 65535.0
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
	for i in 4:
		_slot_state[i] = ""
		_slot_glow[i] = "?"
		_slot_dry[i] = -2
		_slot_wet[i] = []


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
	var trail := pages.trail(r.sub, now) if r != null else null
	var pad: float = drawing.page_pad.call()
	var top: float = drawing.page_pad_top.call()
	for i in 4:
		var page := int(drawing.page_of[i])
		var c: PageCanvas = _canvases[i]
		var hl := _highlight_for(page, r, trail, now)
		# the page sits inside the margin: past its outer edge (left, on a left-hand page) and
		# its top
		var at := Vector2(pad if page % 2 == 0 else 0.0, top) * _scale
		var shown := str(hl)
		# (a word lit: more than how far the page is read)
		var lit := "%d|%s" % [page, shown] if hl.size() > 1 else ""
		if lit != _slot_glow[i]:
			_slot_glow[i] = lit
			var g: GlowCanvas = _glow_canvases[i]
			g.page = page
			g.position = at
			g.hl = hl
			g.queue_redraw()
			(_glows[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE
		var state := "%d|%s|%s" % [page, shown, _page_state(page)]
		if state == _slot_state[i]:
			continue
		_slot_state[i] = state
		c.page = page
		c.position = at
		c.hl = hl
		c.queue_redraw()
		(_vps[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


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
		if page != int(_slot_dry[i]):
			_slot_dry[i] = page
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
		if sketches != _slot_wet[i]:
			_slot_wet[i] = sketches
			(layers[2] as SketchCanvas).shown = sketches
			(layers[2] as SketchCanvas).queue_redraw()
			changed = true
		var state := "%d|%s" % [page, _page_state(page)]
		if state != _slot_state[i]:
			_slot_state[i] = state
			var c: PageCanvas = _canvases[i]
			c.page = page
			c.position = at
			c.hl = {}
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
	ci.draw_set_transform(Vector2.ZERO)


## A drawing as far as the nib has swept it ([param d]: its `sketch` key, its `rect` in the spread's pixels, the `nib` and
## the `rows` it sweeps): the rows above the nib's whole, its own row to where the nib is - all of it once `done`.
func _draw_sketched(ci: CanvasItem, d: Dictionary, dx: float) -> void:
	var tex := pages.pictures.sketch_of(String(d["sketch"]), drawing.ink)
	if tex == null:
		return
	ci.draw_set_transform(Vector2.ZERO)
	var rect: Rect2 = d["rect"]
	rect.position.x += dx
	var ts := Vector2(tex.get_size())
	var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	var box := Rect2(rect.get_center() - ts * k * 0.5, ts * k)
	if bool(d.get("done", false)):
		ci.draw_texture_rect(tex, box, false)
		ci.draw_set_transform(Vector2(dx, 0.0))
		return
	var rows := maxi(int(d.get("rows", 1)), 1)
	var row_h := rect.size.y / float(rows)
	var nib: Vector2 = (d["nib"] as Vector2) + Vector2(dx, 0.0)
	var row := clampi(int(floor((nib.y - rect.position.y) / row_h)), 0, rows - 1)
	var cut_y := rect.position.y + row_h * float(row)
	# the rows swept, then the nib's own: left to right on an even row, back on an odd one
	_sketch_part(ci, tex, box, Rect2(box.position.x, box.position.y, box.size.x, cut_y - box.position.y))
	var at_x := clampf(nib.x, box.position.x, box.end.x)
	var x0 := box.position.x if row % 2 == 0 else at_x
	var x1 := at_x if row % 2 == 0 else box.end.x
	_sketch_part(ci, tex, box, Rect2(x0, cut_y, x1 - x0, row_h))
	ci.draw_set_transform(Vector2(dx, 0.0))


## The part [param part] of a drawing laid at [param box] (both in the page's pixels): what of it lies in the box.
static func _sketch_part(ci: CanvasItem, tex: Texture2D, box: Rect2, part: Rect2) -> void:
	var r := part.intersection(box)
	if r.size.x <= 0.0 or r.size.y <= 0.0:
		return
	var ts := Vector2(tex.get_size())
	var src := Rect2((r.position - box.position) / box.size * ts, r.size / box.size * ts)
	ci.draw_texture_rect_region(tex, r, src)


## What lies lit on page [param page]: how far the pages are `read`, and - only while a word of this one is lit - the words of
## it `said` and still cooling, the `word` being said over its `span` as far as `frac`, and the clock (`now`). A page with
## nothing lit is settled and never redraws.
func _highlight_for(page: int, r: TypesetPages.Reading, trail: TypesetPages.Trail, now: float) -> Dictionary:
	if r == null:
		return {}
	var span := pages.page_span(page)
	if span.x < 0:
		return {}
	var lo := span.x
	var hi := span.y
	var li := r.layout
	var said := {}
	for i: int in trail.said:
		if i >= lo and i <= hi:
			said[i] = trail.said[i]
	var front := trail.front if trail.front >= lo and trail.front <= hi else -1
	var out := {"read": li} if li >= lo else {}
	if said.is_empty() and (front < 0 or now - trail.front_span.y > BookKit.TRAIL_OVER):
		return out
	# Quantized, so a page redraws some twenty times a second while its trail cools.
	out["said"] = said
	out["word"] = front
	out["span"] = trail.front_span if front >= 0 else Vector2.ZERO
	out["frac"] = snappedf(r.frac, 0.02) if front >= 0 else 0.0
	out["now"] = snappedf(now, 0.05)
	return out


## How dark a lit letter's ink is printed (its color's value): a colored ink on the paper, and the same hue at full value where it
## is drawn alone ([method draw_glow]).
const LIT_INK := 0.55


## Whether any letter of word [param i] may be lit under [param hl] ([method _highlight_for]).
static func _word_lit(hl: Dictionary, i: int) -> bool:
	return hl.has("said") and (i == int(hl["word"]) or (hl["said"] as Dictionary).has(i))


## How lit letter [param k] of the [param n] of word [param i] is under [param hl], 0 to 1, for a word that is ([method
## _word_lit]): cooling since the voice passed it ([method BookKit.trail]); in the word being said, only as far as the eased
## cursor has come - past it, what an earlier reading of the word left.
static func _letter_lit(hl: Dictionary, i: int, k: int, n: int) -> float:
	var at := (float(k) + 0.5) / float(maxi(n, 1))
	var now := float(hl["now"])
	var said: Dictionary = hl["said"]
	var g := BookKit.trail(at, said[i], now) if said.has(i) else 0.0
	if i == int(hl["word"]) and at <= float(hl["frac"]):
		g = maxf(g, BookKit.trail(at, hl["span"], now))
	return g


## The color letter [param k] of word [param i] is lit in at [param now], at [param value]: its voice's hue stepping along the
## text, its saturation the subtitles' wave (two slow incommensurate ripples).
func _lit_color(i: int, k: int, now: float, value: float) -> Color:
	var char0 := pages.char0
	var voice_of := pages.voice_of
	var at := char0[i] + k if i < char0.size() else k
	var hue := Scheme.voice_hue(_seed_hue + float(at) * BookKit.HUE_STEP, voice_of[i] if i < voice_of.size() else 0)
	var wave := 0.5 + 0.35 * sin(float(at) * 0.21 - now * 0.9) + 0.15 * sin(float(at) * 0.36 + now * 0.45)
	return Color.from_hsv(hue, lerpf(0.45, 0.9, clampf(wave, 0.0, 1.0)), value)


## Glyph [param gl] of word [param i] (set at [param base], size [param fs], on [param page]) drawn in [param col]. Every word is
## drawn this one way, lit or not: its own shaped glyphs, each at its own shaped position - two drawing paths would snap glyphs
## to the pixel grid differently and move letters by a pixel as the highlight arrived.
func _draw_glyph(ci: CanvasItem, gl: Dictionary, fs: int, i: int, base: Vector2, page: int, col: Color) -> void:
	var gp := base + (gl["pos"] as Vector2)
	var xf: Transform2D = drawing.glyph_xform.call(i, int(gl["start"]), gp, page)
	if xf == Transform2D.IDENTITY:
		_ts.font_draw_glyph(gl["rid"], ci.get_canvas_item(), fs, gp, int(gl["index"]), col)
	else:
		ci.draw_set_transform_matrix(xf)
		_ts.font_draw_glyph(gl["rid"], ci.get_canvas_item(), fs, Vector2.ZERO, int(gl["index"]), col)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## The letters lit on page [param page] under [param hl], alone on nothing: each where the page prints it, in its hue at full
## value, as opaque as it is lit - what a leaf keeps the hue of and lets shine ([constant BoundBookPart.LEAF_SHADER]).
func draw_glow(ci: CanvasItem, page: int, hl: Dictionary) -> void:
	var lay := pages.layout
	if lay == null or page < 0 or page >= lay.pages.size():
		return
	var now := float(hl.get("now", 0.0))
	for wi: Variant in lay.pages[page]["words"]:
		var i := int(wi)
		if not _word_lit(hl, i):
			continue
		var w: Dictionary = lay.words[i]
		var text := String(w["text"])
		var fs := int(w["fs"])
		for gl: Variant in _glyphs(lay.face(int(w["emph"])), text, fs):
			var g := _letter_lit(hl, i, int(gl["start"]), text.length())
			if g > 0.01:
				_draw_glyph(ci, gl, fs, i, w["base"], int(w["page"]), Color(_lit_color(i, int(gl["start"]), now, 1.0), g))


## Draw page [param page] of the layout onto [param ci].
func draw_page_own(ci: CanvasItem, page: int, hl: Dictionary) -> void:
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
	var read := int(hl.get("read", -1))
	var now := float(hl.get("now", 0.0))
	for wi: Variant in pg["words"]:
		var w: Dictionary = lay.words[int(wi)]
		var ink: Color = drawing.ink_for.call(w)
		var i := int(wi)
		if read >= 0 and i < read:
			ink = ink.lerp(drawing.paper, 0.12)          # read: the faintest lift of ITS ink - a voice's color stays its color
		var font := lay.face(int(w["emph"]))
		var text := String(w["text"])
		var fs := int(w["fs"])
		var lit := _word_lit(hl, i)
		# Every word is drawn the same way, lit or not: its own shaped glyphs, each at its own shaped
		# position, each given a color. Two drawing paths snap glyphs to the pixel grid differently, so
		# switching when the highlight arrived would move letters by a pixel; with one path the highlight
		# only changes a color.
		var n := text.length()
		var base: Vector2 = w["base"]
		for gl: Variant in _glyphs(font, text, fs):
			var k := int(gl["start"])
			var col := ink
			if lit:
				var g := _letter_lit(hl, i, k, n)
				if g > 0.01:
					col = ink.lerp(_lit_color(i, k, now, LIT_INK), g)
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


## A word's shaped glyphs: `[{index, rid, pos, start}]`, positions relative to the baseline origin,
## kerning and fallback faces included - what a whole-word draw would place. Cached per (font, size, text).
var _glyph_cache := {}
var _ts: TextServer = TextServerManager.get_primary_interface()

func _glyphs(font: Font, text: String, fs: int) -> Array:
	var key := "%d|%d|%s" % [font.get_instance_id(), fs, text]
	if _glyph_cache.has(key):
		return _glyph_cache[key]
	var line := TextLine.new()
	line.add_string(text, font, fs)
	var out: Array = []
	var x := 0.0
	for g in _ts.shaped_text_get_glyphs(line.get_rid()):
		var d: Dictionary = g
		var rep := maxi(1, int(d.get("repeat", 1)))
		for _r in rep:
			var off: Vector2 = d.get("offset", Vector2.ZERO)
			if int(d.get("index", 0)) != 0 or not d.has("font_rid"):
				out.append({"index": int(d.get("index", 0)), "rid": d.get("font_rid", RID()),
					"pos": Vector2(x, 0.0) + off, "start": int(d.get("start", 0))})
			x += float(d.get("advance", 0.0))
	_glyph_cache[key] = out
	return out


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
	var ts := Vector2(tex.get_size())
	var want := rect.size.x / rect.size.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > want:
		var w := ts.y * want
		src = Rect2((ts.x - w) * 0.5, 0.0, w, ts.y)
	else:
		var h := ts.x / want
		src = Rect2(0.0, (ts.y - h) * 0.5, ts.x, h)
	ci.draw_texture_rect_region(tex, rect, src)
	ci.draw_rect(rect, Color(drawing.ink, 0.25), false, 1.0)


## A sketch: the drawing's ink laid on the page, contained in its rect (never cropped) and nothing at all
## until it exists.
func _draw_sketch(ci: CanvasItem, im: Dictionary) -> void:
	var tex := pages.pictures.sketch_of(String(im["key"]), drawing.ink)
	if tex == null:
		return
	var rect: Rect2 = im["rect"]
	var ts := Vector2(tex.get_size())
	var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	var sz := ts * k
	ci.draw_texture_rect(tex, Rect2(rect.get_center() - sz * 0.5, sz), false)


# --- the page's own, where no part beside it answers ----------------------------------------------

## The page under the words: its rules where its layout writes on them, the heavier top one and the red margin line, and a
## breath of shading toward the spine (the paper turns away from the light into the gutter).
func _draw_paper_own(ci: CanvasItem, pg: Dictionary) -> void:
	var size := BookLayout.PAGE
	var ruled: Dictionary = pages.layout.ruling() if pages != null and pages.layout != null else {}
	if not ruled.is_empty():
		var y := float(ruled["header"])
		var first := true
		while y <= float(ruled["last"]) + 0.5:
			ci.draw_line(Vector2(0.0, y), Vector2(size.x, y), RULE_COL, 2.6 if first else 1.8, true)
			first = false
			y += float(ruled["rule"])
		ci.draw_line(Vector2(float(ruled["margin"]), 0.0), Vector2(float(ruled["margin"]), size.y), MARGIN_COL, 2.2, true)
	# (one gradient from the spine out, so no step of it shows)
	var spine_x := size.x if int(pg["side"]) == 0 else 0.0
	var out_x := spine_x - GUTTER_SHADE_WIDE if spine_x > 0.0 else GUTTER_SHADE_WIDE
	var deep := Color(GUTTER_SHADE, GUTTER_SHADE_DEEP)
	var none := Color(GUTTER_SHADE, 0.0)
	ci.draw_polygon(PackedVector2Array([Vector2(spine_x, 0.0), Vector2(out_x, 0.0), Vector2(out_x, size.y),
		Vector2(spine_x, size.y)]), PackedColorArray([deep, none, none, deep]))


## The paper's shade toward the spine: its tone, how deep it lies at the spine and how far out it reaches (page pixels).
const GUTTER_SHADE := Color(0.25, 0.18, 0.1)
const GUTTER_SHADE_DEEP := 0.215
const GUTTER_SHADE_WIDE := 90.0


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


## One page target's drawing surface. It holds no state of its own beyond which page and
## which highlight it shows; the page part does the drawing.
class PageCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1
	var hl := {}

	func _draw() -> void:
		if book != null:
			book.drawing.draw_page.call(self, page, hl)


## A page's lit letters alone ([method BookPagePart.draw_glow]).
class GlowCanvas:
	extends Node2D
	var book: BookPagePart = null
	var page := -1
	var hl := {}

	func _draw() -> void:
		if book != null:
			book.draw_glow(self, page, hl)
