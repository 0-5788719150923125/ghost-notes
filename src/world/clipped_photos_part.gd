extends FormatPart
class_name ClippedPhotosPart

## ClippedPhotosPart - photos paper-clipped to a book's pages, lifted off while the words under them are read: a part any book
## whose layout clips its pictures on (the `hand` layout, [HandLayout]) names beside its pages, bound book and page drawn.
##
## Each print is drawn on its page with its white border and the shadow the lamp throws ([method book_draw_image]), its clip over
## it ([method book_draw_overlay]), and the clips of the sheet's other side behind it. While the words a print hides are read
## it curls back from its free edge over a roller toward its clip and settles again after ([method peel_latch]); the open
## spread's prints come down before its leaf turns ([method book_turn_ready]; where a pen's plan turns it, as its turn is due,
## [method PageState.turn_due]). The clips on pages that are not open are flat
## pieces of the page blocks, at their sheet's height ([method book_place_leaves]), so what stands past the block's edge shows
## as on a real book.
##
## It reaches the book through the format, never by class: its pages typeset (`the_pages`), the book bound (`the_bound_book`)
## and the page drawn (`the_page`), answering on what the page drawn and the book share in their place: the margin round a page
## target, the targets drawn again, the clips laid over a page, whether a leaf may turn.
##
## Test: tests/format/notebook_check.gd; its pixels tests/format/book_look_probe.gd (`--format notebook`).

var pages: TypesetPages
var bound: FormatPart:
	get:
		if _bound == null and format != null:
			_bound = format.answerer("the_bound_book")
		return _bound

var _bound: FormatPart = null
var drawn: FormatPart:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn

var _drawn: FormatPart = null
## ...and what the book and the page drawn share ([OpenBook], [PageDrawing]).
var book: OpenBook
var drawing: PageDrawing
## A page a pen writes in the leaves and the pen's plan ([PageState], [PenState]): when the plan turns the next leaf; null where
## no pen writes the book.
var page_st: PageState
var pen_st: PenState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]); and what it answers in their
## place.
func took_parts() -> void:
	pages = format.asked("the_pages")
	book = format.asked("the_bound_book")
	drawing = format.asked("the_page")
	page_st = PageState.of(format)
	pen_st = PenState.of(format)
	drawing.page_pad = book_page_pad
	drawing.page_pad_top = book_page_pad_top
	drawing.page_pad_bottom = book_page_pad_bottom
	drawing.refresh_pages = book_refresh_pages
	drawing.draw_overlay = book_draw_overlay
	book.turn_ready = book_turn_ready


const PHOTO_PAPER := Color(0.97, 0.965, 0.95)
const STEEL := Color(0.60, 0.62, 0.66)

## The peek: a clipped photo lifts off the page, curling back from its free edge toward the clip, while
## the words it hides are being read, and settles again after. `_peel[stack]` runs 0..1 at a steady rate
## and is drawn through a smoothstep; a stack lifts together.
##
## It lifts well ahead of the voice, as a reader moves a photo aside while still a few lines above what it
## hides: fully up [constant PEEL_EARLY] seconds before the first hidden word is spoken, timed off that
## word's own start where the take has reached it, else [constant PEEL_LEAD] words early (about the same
## at speaking pace).
const PEEL_TIME := 0.9
const PEEL_EARLY := 6.0
const PEEL_LEAD := 20
## Once up, a photo stays up until the reading has passed the last word it hides, and never comes down
## within this many seconds of lifting (the word-count and take-timing tests can disagree for a moment).
const PEEL_HOLD := 4.0
var _raised := {}                # stack -> when it was lifted (subtitle clock)
## How much of a photo the clip pins, from its clipped edge: that part stays flat under the clip and the
## rest folds back over it. About where a clip's inner end reaches.
const PIN := 110.0
## The roller a lifted print is turned over: wide enough to read as a curl, small enough that the loop
## does not lie back over the writing beside the page edge.
const CURL_RADIUS := 50.0
## The lamp, as the page sees it: which way a shadow is thrown (per px of height above the page) and where
## a print lying flat throws it. Above and to the left, near the reader.
const LIGHT_DIR := Vector2(0.32, 0.42)
const SHADOW_BASE := Vector2(5.0, 7.0)
var _peel := {}
var _peel_dt := 0.0
var _prints := {}
var _prints_rev := -1


## Room past the page edge for what hangs off it: a clip's outer loop, and a photo folded back over its
## clip. The widest photo (0.56 of the page) folded at its pin reaches ~430 px past a side edge; a
## landscape photo less past the top. Nothing folds downward, so the bottom needs only the clips' room.
func book_page_pad() -> float:
	return 480.0


func book_page_pad_top() -> float:
	return 480.0


func book_page_pad_bottom() -> float:
	return 64.0


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	_peel_dt = delta


func book_refresh_pages() -> void:
	_tick_peel()
	drawn.call(&"_refresh_pages_own")


func _tick_peel() -> void:
	if pages.layout == null:
		return
	var r := pages.reading()
	var li := r.layout if r != null else -1
	var now := heard_now(pages.subs, 0.0)
	var step := _peel_dt / PEEL_TIME
	# The photos are put back before the leaf turns (a lifted photo on a turning leaf would vanish with
	# it): as the voice nears the next spread every photo on this one is sent down, whatever its hold,
	# and [method book_turn_ready] keeps the leaf still until they are flat.
	# (where a part plans the turns, a pen's, from its plan: down before the leaf lifts)
	var due := page_st.turn_due(pen_st) if page_st != null and pen_st != null else NAN
	var turning_soon: bool = due < PEEL_TIME + 0.4 if not is_nan(due) \
		else (r != null and _next_spread_in(r, now) < SETTLE_BEFORE_TURN)
	_photos()
	for page: Variant in book.needed_pages():
		if page < 0 or page >= _covers.size():
			continue
		var covers := _covers[page]
		for c in range(0, covers.size(), 3):
			var st := covers[c]
			var lo := covers[c + 1]
			var t0 := _spoken_at(lo)
			var early := now >= t0 - PEEL_TIME - PEEL_EARLY if t0 >= 0.0 else li >= lo - PEEL_LEAD
			var at: float = _raised.get(st, NAN)
			at = peel_latch(at, now, li, lo, covers[c + 2], early)
			if turning_soon and page / 2 == book.spread:
				at = NAN
			if is_nan(at):
				_raised.erase(st)
			else:
				_raised[st] = at
			var v := float(_peel.get(st, 0.0))
			_peel[st] = move_toward(v, 0.0 if is_nan(at) else 1.0, step)


## The lift decision for one stack: when it was lifted ([param at], NAN while down) after this frame. It
## lifts when the reading is within its words or [param early] says it is time; it drops only once the
## reading has left its words (past the last, or well back before the first, a restart) and at least
## [constant PEEL_HOLD] seconds after it lifted. Pure, so the test can drive it.
static func peel_latch(at: float, now: float, li: int, lo: int, hi: int, early: bool) -> float:
	if is_nan(at):
		return now if li >= 0 and li <= hi and (li >= lo or early) else NAN
	var gone := li > hi or li < lo - PEEL_LEAD * 3
	return NAN if gone and absf(now - at) >= PEEL_HOLD else at


## How long before a turn the open spread's photos start settling: the turn's lead, the time a photo
## takes to come down, and a breath.
const SETTLE_BEFORE_TURN := BookKit.TURN_LEAD + PEEL_TIME + 0.4

## Seconds until the voice reaches the first word of the next spread, or INF if it is not known.
func _next_spread_in(r: TypesetPages.Reading, now: float) -> float:
	var words := heard_words(pages.subs)
	for i in range(r.sub + 1, mini(pages.map.size(), words.size())):
		var m := pages.map[i]
		if m >= 0 and pages.spread_of(m, book.spread) > book.spread:
			return float((words[i] as Dictionary).get("t0", INF)) - now
	return INF


func book_turn_ready() -> bool:
	if pages.layout == null:
		return true
	_photos()
	for page: int in [book.spread * 2, book.spread * 2 + 1]:
		if page < 0 or page >= _stacks.size():
			continue
		for st: int in _stacks[page]:
			if float(_peel.get(st, 0.0)) > 0.01:
				return false
	return true


## Each page's photos as a frame reads them, read off the layout's pages once ([method _photos]): every photo's stack (-1 for
## none), and for each photo hiding words its stack and the first and last word it hides, three to a photo.
var _pages_seen: Array = []
var _stacks: Array[PackedInt32Array] = []
var _covers: Array[PackedInt32Array] = []


## The photos of every page read off the layout, where its pages are others than they were read off last.
func _photos() -> void:
	if not is_same(_pages_seen, pages.layout.pages):
		_pages_seen = pages.layout.pages
		_stacks = []
		_covers = []
		for pg: Variant in pages.layout.pages:
			var stacks := PackedInt32Array()
			var covers := PackedInt32Array()
			for im: Variant in (pg as Dictionary)["images"]:
				stacks.append(int((im as Dictionary).get("stack", -1)))
				var cover: Array = (im as Dictionary).get("cover", [-1, -1])
				if int(cover[0]) >= 0:
					covers.append_array([int(im["stack"]), int(cover[0]), int(cover[1])])
			_stacks.append(stacks)
			_covers.append(covers)


## When layout word [param li] starts being spoken, from the take's own timings, or -1 while
## the voice has not reached it in what has arrived so far.
func _spoken_at(li: int) -> float:
	if pages.layout == null:
		return -1.0
	if float(pages.lay_t0.get(li, -1.0)) >= 0.0:
		return float(pages.lay_t0[li])
	return -1.0


func begin_session() -> void:
	_reset_peel()


func release() -> void:
	_reset_peel()


func bind_captions(_subs: Variant) -> bool:
	_reset_peel()
	return false


func _reset_peel() -> void:
	_raised = {}
	_peel = {}


func book_page_state(page: int) -> String:
	if pages.layout == null or page < 0 or page >= pages.layout.pages.size():
		return ""
	_photos()
	var out := ""
	for st: int in _stacks[page]:
		if st >= 0:
			out += "%d:%.2f," % [st, snappedf(float(_peel.get(st, 0.0)), 0.02)]
	return out


func book_draw_image(ci: CanvasItem, im: Dictionary) -> void:
	if not bool(im.get("photo", false)):
		drawn.call(&"_draw_image_own", ci, im)
		return
	var peel := smoothstep(0.0, 1.0, float(_peel.get(int(im.get("stack", -1)), 0.0)))
	if peel > 0.01:
		_draw_curled(ci, im, peel)
		return
	var rect: Rect2 = im["rect"]
	var c := rect.get_center()
	var hs := rect.size * 0.5
	var ang := float(im.get("angle", 0.0))
	# A soft shadow down and to the right of the lamp: the print is on the page, not in it.
	for k in 4:
		ci.draw_set_transform(c + Vector2(6.0, 9.0), ang, Vector2.ONE)
		var g := float(k) * 3.0
		ci.draw_rect(Rect2(-hs - Vector2(g, g), rect.size + Vector2(g, g) * 2.0), Color(0, 0, 0, 0.06))
	ci.draw_set_transform(c, ang, Vector2.ONE)
	ci.draw_rect(Rect2(-hs, rect.size), PHOTO_PAPER)
	var b := BookKit.PHOTO_BORDER
	var inner := Rect2(-hs + Vector2(b, b), rect.size - Vector2(b, b) * 2.0)
	var tex := pages.pictures.texture_for(String(im["key"]))
	if tex == null:
		# Not yet taken: a blank print with what it will be written on it.
		ci.draw_rect(inner, Color(0.80, 0.80, 0.79))
		ci.draw_multiline_string(pages.layout.face(0), inner.position + Vector2(18.0, 40.0),
			String(im["prompt"]), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 36.0, 24,
			maxi(1, int((inner.size.y - 40.0) / 30.0)), Color(drawing.ink, 0.6))
	else:
		var ts := Vector2(tex.get_size())
		var want := inner.size.x / inner.size.y
		var src := Rect2(Vector2.ZERO, ts)
		if ts.x / ts.y > want:
			src = Rect2((ts.x - ts.y * want) * 0.5, 0.0, ts.y * want, ts.y)
		else:
			src = Rect2(0.0, (ts.y - ts.x / want) * 0.5, ts.x, ts.x / want)
		ci.draw_texture_rect_region(tex, inner, src)
	ci.draw_rect(Rect2(-hs, rect.size), Color(0, 0, 0, 0.18), false, 1.2)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## The curl's shadow outline, in the print's frame, grown by [param grow] px. Every point of the print
## that faces the page throws its shadow along the lamp's direction, further the higher it is, and the
## shadow is the outline of all of them: one shape, from the clipped edge up the rising curl to where the
## print turns upright.
##
## Always a polygon the engine can fill: when the lamp shines back along the curl (a print clipped on
## the side the light comes from) the rising edge folds back over itself and `draw_colored_polygon`
## refuses the self-crossing outline, so it is replaced by its convex hull, which that shadow covers anyway.
static func curl_shadow(o: Vector2, fold: Vector2, side: Vector2, a: Vector2, us: PackedFloat32Array,
		zs: PackedFloat32Array, ph: PackedFloat32Array, ang: float, grow: float) -> PackedVector2Array:
	var light := LIGHT_DIR.rotated(-ang)              # page direction, in the print's frame
	var base_off := SHADOW_BASE.rotated(-ang)
	var upper := PackedVector2Array([o + side + base_off, fold + side + base_off])
	var lower := PackedVector2Array([o - side + base_off, fold - side + base_off])
	for i in range(1, us.size()):
		if ph[i] > PI * 0.5 + 0.01:
			break
		var off := base_off + light * zs[i]
		upper.append(fold + a * us[i] + side + off)
		lower.append(fold + a * us[i] - side + off)
	lower.reverse()
	var outline := _fillable(upper + lower)
	if grow <= 0.0:
		return outline
	var cen := Vector2.ZERO
	for q in outline:
		cen += q
	cen /= float(outline.size())
	var grown := PackedVector2Array()
	for q in outline:
		grown.append(q + (q - cen).normalized() * grow)
	return _fillable(grown)


## [param poly] if the engine can triangulate it, else its convex hull (open, as a fill wants).
static func _fillable(poly: PackedVector2Array) -> PackedVector2Array:
	if not Geometry2D.triangulate_polygon(poly).is_empty():
		return poly
	var hull := Geometry2D.convex_hull(poly)
	if hull.size() > 1 and hull[0] == hull[hull.size() - 1]:
		hull.remove_at(hull.size() - 1)
	return hull


## A photo lifted by [param peel] (0..1), rolled back over a wide curve the way a person turns a print
## they do not want to crease. The part the clip pins ([constant PIN]) stays flat; past it the print wraps
## round a roller of radius [constant CURL_RADIUS] through an angle that grows to a half turn, and runs on
## straight from where it leaves the roller, so its length is kept and at full peel it lies back past the
## edge with a rounded loop over the clip. Drawn as strips, each lit by how far it faces from the page and
## showing the back once past upright. Past upright the clip is under the print, so it is drawn first.
func _draw_curled(ci: CanvasItem, im: Dictionary, peel: float) -> void:
	var rect: Rect2 = im["rect"]
	var sz := rect.size
	var c := rect.get_center()
	var ang := float(im.get("angle", 0.0))
	var a := Vector2(0, 1)          # clipped edge -> free edge, in the photo's own frame
	var o := Vector2(0, -sz.y * 0.5)
	var length := sz.y
	var width := sz.x
	match String(im.get("hinge", "top")):
		"right":
			a = Vector2(-1, 0)
			o = Vector2(sz.x * 0.5, 0)
			length = sz.x
			width = sz.y
		"left":
			a = Vector2(1, 0)
			o = Vector2(-sz.x * 0.5, 0)
			length = sz.x
			width = sz.y
	var side := Vector2(-a.y, a.x) * width * 0.5
	var t0 := clampf(_pin_of(im, c, ang, a, o, length) / length, 0.0, 0.5)
	var theta := peel * PI
	var rem := (1.0 - t0) * length
	var r := minf(CURL_RADIUS, rem / PI)
	var fold := o + a * t0 * length
	var tex := _print_for(im)
	var clip: Dictionary = im.get("clip", {})
	if theta > PI * 0.5 and not clip.is_empty():
		_draw_clip(ci, clip["pos"], float(clip["angle"]))
	# along the print from the fold: projected distance u, height z and the facing angle phi
	const N := 40
	var us := PackedFloat32Array()
	var zs := PackedFloat32Array()
	var ph := PackedFloat32Array()
	for i in N + 1:
		var sv := rem * float(i) / float(N)
		var bent := minf(sv / r, theta) if theta > 0.0 else 0.0
		var u := r * sin(bent)
		var z := r * (1.0 - cos(bent))
		var rest := sv - bent * r
		if rest > 0.0:
			u += rest * cos(theta)
			z += rest * sin(theta)
		us.append(u)
		zs.append(z)
		ph.append(bent)
	ci.draw_set_transform(c, ang, Vector2.ONE)
	# The shadow is cast - see [method curl_shadow]
	var fade := 1.0 - 0.45 * sin(theta * 0.5)
	for g: Variant in [4.0, 0.0]:
		ci.draw_colored_polygon(curl_shadow(o, fold, side, a, us, zs, ph, ang, g),
			Color(0, 0, 0, 0.07 * fade))
	# the pinned part, flat
	_print_quad(ci, tex, o, fold, side, a, 0.0, t0, length, sz, 1.0)
	# the rolled part, strip by strip in order along the print: what comes later lies over what came before
	for i in N:
		var p0 := fold + a * us[i]
		var p1 := fold + a * us[i + 1]
		if p0.distance_to(p1) < 0.4:
			continue                 # edge-on at the top of the roll
		var q := PackedVector2Array([p0 + side, p0 - side, p1 - side, p1 + side])
		var fa := 0.5 * (ph[i] + ph[i + 1])
		var cf := cos(fa)
		if cf >= 0.0 and tex != null:
			var ta := t0 + (1.0 - t0) * float(i) / float(N)
			var tb := t0 + (1.0 - t0) * float(i + 1) / float(N)
			var uv := PackedVector2Array()
			for pt: Variant in [o + a * ta * length + side, o + a * ta * length - side,
					o + a * tb * length - side, o + a * tb * length + side]:
				uv.append(((pt as Vector2) + sz * 0.5) / sz)
			var sh := 0.62 + 0.38 * cf
			ci.draw_polygon(q, PackedColorArray([Color(sh, sh, sh), Color(sh, sh, sh),
				Color(sh, sh, sh), Color(sh, sh, sh)]), uv, tex)
		else:
			# the back of the print: plain paper, lit less the more it faces away from the lamp
			ci.draw_colored_polygon(q, PHOTO_PAPER.darkened(0.03 + 0.16 * (1.0 + cf) * 0.5 + 0.1 * sin(fa)))
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Where the curl starts, from the print's clipped edge: just past where its stack's clip reaches,
## measured on this print in its own frame (a print fanned under another's clip or turned at an angle
## has a different pin). [constant PIN] where there is no clip to measure.
func _pin_of(im: Dictionary, c: Vector2, ang: float, a: Vector2, o: Vector2, length: float) -> float:
	var clip: Dictionary = im.get("clip", {})
	if clip.is_empty() and pages.layout != null:
		# a stack is the chapter's own number, on one page: the print under the clip holds it
		for pg: Variant in pages.layout.pages:
			for other: Variant in (pg as Dictionary)["images"]:
				if int((other as Dictionary).get("stack", -2)) == int(im.get("stack", -1)) \
						and not ((other as Dictionary).get("clip", {}) as Dictionary).is_empty():
					clip = other["clip"]
	if clip.is_empty():
		return PIN
	var reach_pt: Vector2 = (clip["pos"] as Vector2) \
		+ Vector2(0, 1).rotated(float(clip["angle"])) * BookKit.CLIP_LEN
	var local := (reach_pt - c).rotated(-ang)
	return clampf((local - o).dot(a) + 4.0, 0.0, length * 0.5)


## One quad of the print, from [param p0] to [param p1] across [param side], showing the print
## between [param t0] and [param t1] along its clipped-to-free axis, lit by [param shade].
func _print_quad(ci: CanvasItem, tex: Texture2D, p0: Vector2, p1: Vector2, side: Vector2, a: Vector2,
		t0: float, t1: float, length: float, sz: Vector2, shade: float) -> void:
	var q := PackedVector2Array([p0 + side, p0 - side, p1 - side, p1 + side])
	if tex == null:
		ci.draw_colored_polygon(q, PHOTO_PAPER.darkened(1.0 - shade))
		return
	var o := p0 - a * t0 * length
	var uv := PackedVector2Array()
	for pt: Variant in [o + a * t0 * length + side, o + a * t0 * length - side,
			o + a * t1 * length - side, o + a * t1 * length + side]:
		uv.append(((pt as Vector2) + sz * 0.5) / sz)
	var col := Color(shade, shade, shade)
	ci.draw_polygon(q, PackedColorArray([col, col, col, col]), uv, tex)


## The whole print - white border and picture - as one texture, so a curled strip can be cut
## from it. Composed once per picture and size.
func _print_for(im: Dictionary) -> Texture2D:
	var rect: Rect2 = im["rect"]
	var key := String(im["key"])
	var src_tex := pages.pictures.texture_for(key)
	var ck := "%s|%d|%d|%s" % [key, int(rect.size.x), int(rect.size.y), src_tex != null]
	if _prints_rev == Illustrations.revision and _prints.has(ck):
		return _prints[ck]
	var w := maxi(8, int(rect.size.x))
	var h := maxi(8, int(rect.size.y))
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(PHOTO_PAPER)
	var b := int(BookKit.PHOTO_BORDER)
	var iw := maxi(1, w - b * 2)
	var ih := maxi(1, h - b * 2)
	if src_tex == null:
		img.fill_rect(Rect2i(b, b, iw, ih), Color(0.80, 0.80, 0.79))
	else:
		var pic := src_tex.get_image().duplicate() as Image
		pic.clear_mipmaps()
		pic.convert(Image.FORMAT_RGBA8)
		var ts := Vector2(pic.get_size())
		var want := float(iw) / float(ih)
		var cut := Rect2i(0, 0, int(ts.x), int(ts.y))
		if ts.x / ts.y > want:
			cut = Rect2i(int((ts.x - ts.y * want) * 0.5), 0, int(ts.y * want), int(ts.y))
		else:
			cut = Rect2i(0, int((ts.y - ts.x / want) * 0.5), int(ts.x), int(ts.x / want))
		pic = pic.get_region(cut)
		pic.resize(iw, ih, Image.INTERPOLATE_BILINEAR)
		img.blit_rect(pic, Rect2i(0, 0, iw, ih), Vector2i(b, b))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	if _prints_rev != Illustrations.revision:
		_prints = {}                 # a reroll is a new picture under the same key
		_prints_rev = Illustrations.revision
	_prints[ck] = tex
	return tex


## The clips go on after every photo on the page, so a fanned stack sits under its clip. Then the clips
## on the other side of this sheet: a clip grips the sheet's edge, so the page behind a clipped photo
## shows it too, mirrored and only what shows from behind (see [method _clip_path]); that is how a
## right-hand page shows the clips of the pages still to come.
func book_draw_overlay(ci: CanvasItem, pg: Dictionary) -> void:
	for im: Variant in pg["images"]:
		var clip: Dictionary = (im as Dictionary).get("clip", {})
		# past upright the photo lies over its clip, which _draw_curled has already put under it
		var peel := smoothstep(0.0, 1.0, float(_peel.get(int((im as Dictionary).get("stack", -1)), 0.0)))
		if not clip.is_empty() and peel <= 0.5:
			_draw_clip(ci, clip["pos"], float(clip["angle"]))
	var p: Variant = pages.layout.pages.find(pg)
	var other := _sheet_partner(p)
	if other < 0 or other >= pages.layout.pages.size():
		return
	for im: Variant in (pages.layout.pages[other] as Dictionary)["images"]:
		var clip: Dictionary = (im as Dictionary).get("clip", {})
		if not clip.is_empty():
			_draw_clip(ci, clip["pos"], float(clip["angle"]), true, true)


## The page on the other side of page [param p]'s sheet: a right-hand page (odd) is backed by
## the next left-hand one. Page 0 is the inside of the cover and has no sheet. -1 for none.
static func _sheet_partner(p: int) -> int:
	if p < 1:
		return -1
	return p + 1 if p % 2 == 1 else p - 1


## A Gem clip, as its wire's path in its own frame: its length along +y from the origin, which is the
## page edge. The bend at the edge joins the clip's two layers (the paper is slid in between them), so
## that bend is all that stands past the edge, a few px. One loop a side: the front (the side the photo
## is on) shows the small inner loop (the tongue) and the bend; the back shows the big outer loop and the
## bend.
static func _clip_path(back: bool) -> Array:
	var out: Array = []
	var l := BookKit.CLIP_LEN
	for path: Variant in _clip_path_raw(back):
		var flipped := PackedVector2Array()
		for pt: Variant in path:
			flipped.append(Vector2(pt.x, l - pt.y))
		out.append(_behind_the_edge(flipped, back))
	return out


## The bend wraps the edge: past its apex (the point furthest off the page) the wire turns round the
## edge and under the sheet, so on the page's face it must stop at the edge rather than come back across
## it. The front runs up to the apex and on only while still off the page; the back is the same wire seen
## from the other side, so it starts where the wire comes back round.
static func _behind_the_edge(path: PackedVector2Array, back: bool) -> PackedVector2Array:
	var edge := BookKit.CLIP_OVERHANG
	var apex := 0
	for i in path.size():
		if path[i].y < path[apex].y:
			apex = i
	var out := PackedVector2Array()
	if not back:
		for i in range(0, apex + 1):
			out.append(path[i])
		for i in range(apex + 1, path.size()):
			if path[i].y > edge:
				out.append(path[i - 1].lerp(path[i], (edge - path[i - 1].y) / maxf(path[i].y - path[i - 1].y, 0.001)))
				break
			out.append(path[i])
	else:
		var start := 0
		for i in range(apex, -1, -1):
			if path[i].y > edge:
				start = i + 1
				out.append(path[i + 1].lerp(path[i], (edge - path[i + 1].y) / maxf(path[i].y - path[i + 1].y, 0.001)))
				break
		for i in range(start, path.size()):
			out.append(path[i])
	return out


## The same wire drawn with its far outer loop at y = 0 and the joining bend at y = CLIP_LEN.
static func _clip_path_raw(back: bool) -> Array:
	var l := BookKit.CLIP_LEN
	var a := 14.0
	var g := 5.0
	var xl_i := -a + g
	var xr_i := a - g
	var ri := (xr_i - xl_i) * 0.5
	var y_ti := l * 0.22
	var rb := (xr_i + a) * 0.5
	if not back:
		# the tongue, down into the bend that joins it to the outer layer at the edge
		var tongue := PackedVector2Array([Vector2(xl_i, l * 0.62)])
		_clip_arc(tongue, Vector2(0.0, y_ti + ri), ri, PI, TAU)
		_clip_arc(tongue, Vector2((xr_i - a) * 0.5, l - rb), rb, 0.0, PI)
		return [tongue]
	# the bend, then the big outer loop behind the paper
	var outer := PackedVector2Array()
	_clip_arc(outer, Vector2((xr_i - a) * 0.5, l - rb), rb, 0.0, PI)
	_clip_arc(outer, Vector2(0.0, a), a, PI, TAU)
	outer.append(Vector2(a, l * 0.78))
	return [outer]


## Draw a clip at [param at] along [param ang] (0 = straight down the page) - its [param back]
## view, and [param mirror]ed across the page when it belongs to the sheet's other side.
func _draw_clip(ci: CanvasItem, at: Vector2, ang: float, back := false, mirror := false) -> void:
	var xf := Transform2D(ang, at)
	if mirror:
		xf = Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(BookLayout.PAGE.x, 0)) * xf
	for path: Variant in _clip_path(back):
		ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(3.0, 4.0)) * xf)
		ci.draw_polyline(path, Color(0, 0, 0, 0.22), 4.2, true)
		ci.draw_set_transform_matrix(xf)
		ci.draw_polyline(path, STEEL, 3.4, true)
		ci.draw_set_transform_matrix(Transform2D(0.0, Vector2(-0.7, -0.7)) * xf)
		ci.draw_polyline(path, Color(0.93, 0.94, 0.96), 1.1, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- clips in the stacks ------------------------------------------------------------

## The clips on pages that are not open: every clip in the chapter is a flat piece of the stack it is in,
## at its own sheet's height, under the stack's top, so the block hides all of it but what stands past the
## edge (as on a real notebook). Read sheets are in the left stack and show the face that is up there (the
## back of an odd page's clip); unread ones in the right. The open leaves draw their own.
var _stack_clips: Array = []      # [{node, page, clip}]
var _stack_layout: BookLayout = null
var _clip_tex := {}               # back (bool) -> ViewportTexture


func book_place_leaves() -> void:
	bound.call(&"_place_leaves_own")
	if pages.layout != _stack_layout:
		_build_stack_clips()
	_place_stack_clips()


## One drawing of the clip, front or back, for the stack pieces to show. Drawn once.
func _clip_texture(back: bool) -> Texture2D:
	if _clip_tex.has(back):
		return _clip_tex[back]
	var vp := SubViewport.new()
	vp.size = Vector2i(72, 320)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cv := ClipCanvas.new()
	cv.back = back
	vp.add_child(cv)
	add_child(vp)
	_clip_tex[back] = vp.get_texture()
	return _clip_tex[back]


func _build_stack_clips() -> void:
	for c: Variant in _stack_clips:
		(c["node"] as Node).queue_free()
	_stack_clips = []
	_stack_layout = pages.layout
	for p: int in pages.layout.pages.size():
		for im: Variant in (pages.layout.pages[p] as Dictionary)["images"]:
			var clip: Dictionary = (im as Dictionary).get("clip", {})
			if clip.is_empty() or p < 1:
				continue
			var m := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2.ONE
			m.mesh = q
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			book.root3.add_child(m)
			_stack_clips.append({"node": m, "page": p, "clip": clip})


func _place_stack_clips() -> void:
	var d := book.stack_depth
	var turning := book.turn_t >= 0.0
	for c: Variant in _stack_clips:
		var m: MeshInstance3D = c["node"]
		var p := int(c["page"])
		var sheet := (p - 1) / 2            # pages 2k+1 and 2k+2 are sheet k
		# the sheets in view are drawn by their leaves: the left's (spread-1), the right's (spread),
		# and while a leaf turns, the one it uncovers
		var shown := [book.spread - 1, book.spread]
		if turning:
			shown.append(book.turn_to)
		m.visible = not shown.has(sheet)
		if not m.visible:
			continue
		var left := sheet < book.spread
		var up_page := sheet * 2 + 2 if left else sheet * 2 + 1   # the face that is up
		var back := up_page != p
		var clip: Dictionary = c["clip"]
		var ang := float(clip["angle"])
		var pos: Vector2 = clip["pos"]
		var ax := Vector2(cos(ang), sin(ang))            # the clip's x in page space
		var ay := Vector2(-sin(ang), cos(ang))           # ...and its length
		var center := pos + ay * BookKit.CLIP_LEN * 0.5
		if back:
			center.x = BookLayout.PAGE.x - center.x
			ax.x = -ax.x
			ay.x = -ay.x
		# page px -> world: one page width is 1 world unit, x from the spine outward
		var k := 1.0 / BookLayout.PAGE.x
		var wx := -(1.0 - center.x * k) if left else center.x * k
		var wz := (center.y / BookLayout.PAGE.y - 0.5) * BookKit.PAGE_H
		var n := maxi(1, book.spread - 1) if left else maxi(1, pages.layout.spreads() - book.spread - 1)
		var depth := (float(book.spread - 1 - sheet) if left else float(sheet - book.spread)) / float(n)
		var top := d.x if left else d.z
		var thick := d.y if left else d.w
		var wy := top - clampf(depth, 0.0, 1.0) * (thick - 0.002) - 0.001
		var w := 72.0 / 2.0 * k
		var h := 320.0 / 2.0 * k
		# the quad faces +Z; lay it face up, its x along the clip's x and its v down its length
		var bx := Vector3(ax.x, 0.0, ax.y) * w
		var by := -Vector3(ay.x, 0.0, ay.y) * h
		var bz := Vector3(0.0, 1.0, 0.0) * 0.001
		m.transform = Transform3D(Basis(bx, by, bz), Vector3(wx, wy, wz))
		if m.material_override == null or bool(m.get_meta("back", not back)) != back:
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = _clip_texture(back)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.5
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic = 0.6
			mat.roughness = 0.35
			m.material_override = mat
			m.set_meta("back", back)
		# a read sheet lies in the left half, which folds with the front cover
		var parent: Node = book.pivot if left else book.root3
		if m.get_parent() != parent:
			m.reparent(parent, false)


## Draws one clip, front or back, into its texture: the clip's frame fitted to the target.
class ClipCanvas:
	extends Node2D
	var back := false

	func _draw() -> void:
		var xf := Transform2D(0.0, Vector2(2, 2), 0.0, Vector2(36, 8))
		for path: Variant in ClippedPhotosPart._clip_path(back):
			draw_set_transform_matrix(xf)
			draw_polyline(path, ClippedPhotosPart.STEEL, 3.4, true)
			draw_set_transform_matrix(Transform2D(0.0, Vector2(-0.7, -0.7)) * xf)
			draw_polyline(path, Color(0.93, 0.94, 0.96), 1.1, true)


static func _clip_arc(pts: PackedVector2Array, c: Vector2, r: float, from: float, to: float) -> void:
	for k in 13:
		var t := lerpf(from, to, float(k) / 12.0)
		pts.append(c + Vector2(cos(t), sin(t)) * r)


func book_debug_more() -> String:
	return " peel %s" % [_peel]
