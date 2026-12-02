extends FormatPart
class_name BookHandPart

## BookHandPart - a book written in a hand: a part any book whose pages are typeset by the `hand` layout ([HandLayout]) names
## beside its pages and page drawn. It draws the session's hand from [constant HandLayout.HANDS] (or takes the one the author
## chose, [member ShowFeed.hand], typesetting the open chapter again when it changes), writes each voice in its own ink,
## underlines emphasis (a hand has no italic), and lets the writing drift off its rules letter by letter, a smooth field over the
## page from the session seed, so a render writes what the live reading wrote. The book's cover is lettered in the same hand.
##
## It reaches the book through the format, never by class: its pages typeset (`the_pages`) and the page drawn (`the_page`).
##
## Test: tests/format/notebook_check.gd; its pixels tests/format/book_look_probe.gd (`--format notebook`).

var typeset: Object:
	get:
		if _typeset == null and format != null:
			_typeset = format.answerer("the_pages")
		return _typeset
var _typeset: Object = null
var drawn: Object:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn
var _drawn: Object = null

var _hand := "kalam"
var _drawn_hand := ""       # this session's draw, used when the setting is "random"


## The pages are typeset in this session's hand.
func book_typeset_in(lay: BookLayout) -> void:
	var l := lay as HandLayout
	if l == null:
		return
	l.hand = _hand
	l.hand_seed = drawn._seed
	l.body_fs = int(HandLayout.HANDS[_hand]["size"])


func book_cover_font() -> Font:
	return HandLayout.hand_face(_hand, 0)


func advance(_features, _delta: float, _bookend: float) -> void:
	_follow_hand()


## The hand the author chose, or this session's draw on "random". Checked every frame so a change in the panel typesets the
## open chapter again at once.
func _follow_hand() -> void:
	var want = format.feed.hand if HandLayout.HANDS.has(format.feed.hand) else _drawn_hand
	if want.is_empty() or want == _hand:
		return
	_hand = want
	typeset._source = ""             # typeset again, in this hand


## This session's hand, drawn before the book is dressed (the cover is lettered in it).
func begin_session() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = format.feed.session_seed() ^ 0x40E7
	var keys := HandLayout.HANDS.keys()
	keys.sort()
	_drawn_hand = String(keys[r.randi() % keys.size()])
	_follow_hand()


## Each voice writes in its own ink, from `ink:` on the voice in the frontmatter, carried beside the text
## as the document's `inks` ({speaker: ink}); a voice naming none writes in the page's ink.
func book_ink_for(w: Dictionary) -> Color:
	var who := String(w.get("speaker", ""))
	if typeset._subs == null or not is_instance_valid(typeset._subs) or who.is_empty():
		return drawn._ink
	var inks: Variant = (typeset._subs.document as Dictionary).get("inks", {})
	if not (inks is Dictionary) or not (inks as Dictionary).has(who):
		return drawn._ink
	var v := String((inks as Dictionary)[who])
	return drawn._ink if v.strip_edges().is_empty() else HandLayout.ink_color(v)


## A hand has no italic: an emphasized word is underlined, and the line runs on under the next
## word when that one is emphasized too, so a phrase gets one stroke rather than a dashed one.
func book_decorate_word(ci: CanvasItem, i: int, w: Dictionary, ink_col: Color) -> void:
	if not _underlined(w):
		return
	var rect: Rect2 = w["rect"]
	var base: Vector2 = w["base"]
	var width := rect.size.x
	if i + 1 < typeset._layout.words.size():
		var nx: Dictionary = typeset._layout.words[i + 1]
		if _underlined(nx) and int(nx["page"]) == int(w["page"]) \
				and absf((nx["base"] as Vector2).y - base.y) < 6.0:
			width = (nx["base"] as Vector2).x - base.x
	drawn._underline(ci, Vector2(base.x, base.y + 6.0), width, ink_col, i)


## Emphasis, or a heading marked for it.
static func _underlined(w: Dictionary) -> bool:
	return (int(w["emph"]) & 1) != 0 or bool(w.get("underline", false))


## A pen line: not quite straight, and riding the same drift as the writing above it.
func book_underline(ci: CanvasItem, at: Vector2, width: float, col: Color, salt: int) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var f := float(k) / 6.0
		var x := at.x + width * f
		var jy := (float(hash([drawn._seed, salt, k]) & 0xFF) / 255.0 - 0.5) * 1.2
		pts.append(Vector2(x, at.y + _drift(_draw_page, x, at.y) + jy + f * 0.8))
	ci.draw_polyline(pts, col, 2.0, true)



# --- the hand ---------------------------------------------------------------------

## How the writing wanders off the line, as a smooth field over the page rather than a jitter per word:
## letters rise gradually toward the end of a line (a hand drifts up going right) by a slope that changes
## slowly from line to line; a very slow wave rides along each line; the slant wanders down the page; and
## each letter differs by a hair in size and slant and sits a fraction off (the pen's tremor). Every term
## is a function of place and the session seed, so a render writes what the live reading wrote.
const DRIFT_SLOPE := -0.005        # mean rise per px along a line (negative is up)
const DRIFT_SLOPE_VARY := 0.0045   # ...and how far a cluster of lines strays from it
const DRIFT_CLUSTER := 5.0         # lines over which the slope changes
const DRIFT_WAVE := 1.1            # px of the slow wave along a line
## The slant, as skew in radians: positive leans the letters right, as most hands lean. Wanders from
## nearly upright to a clear right lean.
const SLANT := 0.08
const SLANT_VARY := 0.06
const LETTER_SCALE := 0.035        # a letter's size varies by this much either way
const LETTER_SLANT := 0.03
const TREMOR := 0.45               # px
var _draw_page := -1


func book_draw_page(ci: CanvasItem, page: int, hl: Dictionary) -> void:
	_draw_page = page
	drawn.draw_page_own(ci, page, hl)


## Smooth 1D value noise in 0..1 at [param t], lattice seeded by [param salt].
func _vnoise(t: float, salt: int) -> float:
	var i := floori(t)
	var f := t - float(i)
	var a := float(hash([drawn._seed, salt, i]) & 0xFFFF) / 65535.0
	var b := float(hash([drawn._seed, salt, i + 1]) & 0xFFFF) / 65535.0
	return lerpf(a, b, f * f * (3.0 - 2.0 * f))


## How far the writing sits off the line at page point ([param x], [param y]), in px.
func _drift(page: int, x: float, y: float) -> float:
	var line := y / HandLayout.RULE
	var slope := DRIFT_SLOPE + DRIFT_SLOPE_VARY * (_vnoise(line / DRIFT_CLUSTER, page * 17 + 1) - 0.5) * 2.0
	var dx := maxf(0.0, x - (HandLayout.MARGIN_X + 16.0))
	var phase := TAU * _vnoise(line / 3.0, page * 17 + 2)
	return slope * dx + DRIFT_WAVE * sin(x / 170.0 + phase)


## Cached per letter: a letter's place is a function of the layout and the seed, and a page is redrawn
## every frame its highlight moves.
var _xf_cache := {}
var _xf_key := ""

func book_glyph_xform(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var ck := "%d|%d" % [typeset._layout.get_instance_id(), drawn._seed]
	if ck != _xf_key:
		_xf_cache = {}
		_xf_key = ck
	var gk := Vector2i(i, k)
	if _xf_cache.has(gk):
		return _xf_cache[gk]
	var xf := _glyph_xform_uncached(i, k, at, page)
	_xf_cache[gk] = xf
	return xf


func _glyph_xform_uncached(i: int, k: int, at: Vector2, page: int) -> Transform2D:
	var h := hash([drawn._seed, i, k])
	var u1 := float(h & 0xFF) / 255.0 - 0.5
	var u2 := float((h >> 8) & 0xFF) / 255.0 - 0.5
	var u3 := float((h >> 16) & 0xFF) / 255.0 - 0.5
	var slant := SLANT + SLANT_VARY * (_vnoise(at.y / HandLayout.RULE / 7.0, page * 17 + 3) - 0.5) * 2.0
	var s := 1.0 + LETTER_SCALE * u1 * 2.0
	return Transform2D(0.0, Vector2(s, s), slant + LETTER_SLANT * u2 * 2.0,
		at + Vector2(0.0, _drift(page, at.x, at.y) + TREMOR * u3 * 2.0))

