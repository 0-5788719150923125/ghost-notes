extends FormatPart
class_name ClippedPhotosPart

## ClippedPhotosPart - photos paper-clipped to a book's pages, lifted off while the words under them are read: a part any book
## whose layout clips its pictures on (the `hand` layout, [HandLayout]) names beside its pages, bound book and page drawn.
##
## Each print is drawn on its page with its white border and the shadow the lamp throws ([method book_draw_image]), its clip over
## it ([WireClip], [method book_draw_overlay]), and the clips of the sheet's other side behind it. While the words a print hides
## are read ([LiftedAside]) it curls back from its free edge over a roller toward its clip ([RolledPrint]) and settles again
## after; the open spread's prints come down before its leaf turns ([method book_turn_ready]; where a pen's plan turns it, as its
## turn is due, [method PageState.turn_due]). The clips on pages that are not open lie in the page blocks at their sheet's height
## ([BetweenLeaves], [method book_place_leaves]), so what stands past the block's edge shows as on a real book.
##
## It reaches the book through the format, never by class: its pages typeset (`the_pages`), the book bound (`the_bound_book`)
## and the page drawn (`the_page`), answering on what the page drawn and the book share in their place: the margin round a page
## target, the targets drawn again, the clips laid over a page, whether a leaf may turn.
##
## Test: tests/format/notebook_check.gd; its pixels tests/format/book_look_probe.gd (`--format notebook`).

const FIELDS := {
	"lift": {"label": "Lifted", "type": "map", "fields": LiftedAside.SCHEMA["fields"], "default": {},
		"blurb": "When a photo is lifted off the words it hides, and put back."},
	"roll": {"label": "Rolled", "type": "map", "fields": RolledPrint.SCHEMA["fields"], "default": {},
		"blurb": "How a lifted photo curls back, and its paper and shadow."},
	"clip": {"label": "Clip", "type": "map", "fields": WireClip.SCHEMA["fields"], "default": {},
		"blurb": "The clips that hold them."},
	"room": {"label": "Room round a page", "type": "map", "default": {"side": 480.0, "top": 480.0, "foot": 64.0}, "fields": {
		"side": {"label": "Beside", "type": "number"}, "top": {"label": "Over", "type": "number"},
			"foot": {"label": "Under", "type": "number"}},
		"blurb": "Room past the page's edges for what hangs off them: a clip's loop, and a photo folded back over its clip (px)."},
	"breath": {"label": "Breath", "type": "seconds", "default": 0.4,
		"blurb": "The photos are down this long before their leaf turns."},
}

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
	_take_settings()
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


## How the photos are lifted, curl and are held, as the settings have them.
var aside := LiftedAside.new()
var roll := RolledPrint.new()
var gem := WireClip.new()
## A print not taken yet: its blank face. How far in a print with no clip of its own to measure is held (px), and how much past
## its clip's end any is.
const BLANK := Color(0.80, 0.80, 0.79)
const PIN := 110.0
const PIN_PAST := 4.0
var _delta := 0.0
var _breath := 0.0
## Room past a page's edges for what hangs off it (px): beside it, over it and under it.
var _beside := 0.0
var _over := 0.0
var _under := 0.0
var _prints := {}
var _prints_rev := -1


## The settings taken, once the parts are made and as a session begins.
func _take_settings() -> void:
	aside = LiftedAside.new(setting("lift"))
	roll = RolledPrint.new(setting("roll"))
	gem = WireClip.new(setting("clip"))
	_breath = float(setting("breath"))
	var room: Dictionary = setting("room")
	_beside = float(room["side"])
	_over = float(room["top"])
	_under = float(room["foot"])


func book_page_pad() -> float:
	return _beside


func book_page_pad_top() -> float:
	return _over


func book_page_pad_bottom() -> float:
	return _under


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	_delta = delta


func book_refresh_pages() -> void:
	_lift()
	drawn.call(&"_refresh_pages_own")


## The photos on the pages in view lifted or put back, a frame on. They are put back before the leaf turns (a lifted photo on a
## turning leaf would vanish with it): as the voice nears the next spread every photo on this one is sent down, however lately it
## went up, and [method book_turn_ready] keeps the leaf still until they are flat - where a pen's plan turns it, down before its
## turn is due.
func _lift() -> void:
	if pages.layout == null:
		return
	var r := pages.reading()
	var now := heard_now(pages.subs, 0.0)
	var settles := aside.secs + _breath
	var due := page_st.turn_due(pen_st) if page_st != null and pen_st != null else NAN
	var turning := due < settles if not is_nan(due) else (r != null and _next_spread_in(r, now) < BookKit.TURN_LEAD + settles)
	_photos()
	aside.begin(now, _delta, r.word if r != null else -1)
	for page: int in book.needed_pages():
		if page < 0 or page >= _covers.size():
			continue
		var covers := _covers[page]
		for c in range(0, covers.size(), 3):
			aside.see(covers[c], covers[c + 1], covers[c + 2], float(pages.lay_t0.get(covers[c + 1], -1.0)),
				turning and page / 2 == book.spread)


## Seconds until the voice reaches the first word of the next spread, or INF if it is not known.
func _next_spread_in(r: WordsRead.Place, now: float) -> float:
	var t0 := pages.heard().t0
	for i in range(r.heard + 1, mini(pages.map.size(), t0.size())):
		var m := pages.map[i]
		if m >= 0 and pages.spread_of(m, book.spread) > book.spread:
			return t0[i] - now
	return INF


func book_turn_ready() -> bool:
	if pages.layout == null:
		return true
	_photos()
	for page: int in [book.spread * 2, book.spread * 2 + 1]:
		if page < 0 or page >= _stacks.size():
			continue
		for st: int in _stacks[page]:
			if aside.up(st) > 0.01:
				return false
	return true


## Each page's photos as a frame reads them, read off the layout's pages once ([method _photos]): every photo's stack (-1 for
## none), and for each photo hiding words its stack and the first and last word it hides, three to a photo; and each stack's clip.
var _pages_seen: Array = []
var _stacks: Array[PackedInt32Array] = []
var _covers: Array[PackedInt32Array] = []
var _clips := {}


## The photos of every page read off the layout, where its pages are others than they were read off last.
func _photos() -> void:
	if not is_same(_pages_seen, pages.layout.pages):
		_pages_seen = pages.layout.pages
		_stacks = []
		_covers = []
		_clips = {}
		for pg: Variant in pages.layout.pages:
			var stacks := PackedInt32Array()
			var covers := PackedInt32Array()
			for im: Dictionary in (pg as Dictionary)["images"]:
				var stack := int(im.get("stack", -1))
				stacks.append(stack)
				if not (im.get("clip", {}) as Dictionary).is_empty():
					_clips[stack] = im["clip"]
				var cover: Array = im.get("cover", [-1, -1])
				if int(cover[0]) >= 0:
					covers.append_array([stack, int(cover[0]), int(cover[1])])
			_stacks.append(stacks)
			_covers.append(covers)


func begin_session() -> void:
	_take_settings()
	aside.forget()


func release() -> void:
	aside.forget()


func bind_captions(_subs: Variant) -> bool:
	aside.forget()
	return false


func book_page_state(page: int) -> String:
	if pages.layout == null or page < 0 or page >= pages.layout.pages.size():
		return ""
	_photos()
	var out := ""
	for st: int in _stacks[page]:
		if st >= 0:
			out += "%d:%.2f," % [st, snappedf(aside.up(st), 0.02)]
	return out


func book_draw_image(ci: CanvasItem, im: Dictionary) -> void:
	if not bool(im.get("photo", false)):
		drawn.call(&"_draw_image_own", ci, im)
		return
	var up := smoothstep(0.0, 1.0, aside.up(int(im.get("stack", -1))))
	if up > 0.01:
		_draw_curled(ci, im, up)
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
	ci.draw_rect(Rect2(-hs, rect.size), roll.paper)
	var b := BookKit.PHOTO_BORDER
	var inner := Rect2(-hs + Vector2(b, b), rect.size - Vector2(b, b) * 2.0)
	var tex := pages.pictures.texture_for(String(im["key"]))
	if tex == null:
		# Not yet taken: a blank print with what it will be written on it.
		ci.draw_rect(inner, BLANK)
		ci.draw_multiline_string(pages.layout.face(0), inner.position + Vector2(18.0, 40.0),
			String(im["prompt"]), HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 36.0, 24,
			maxi(1, int((inner.size.y - 40.0) / 30.0)), Color(drawing.ink, 0.6))
	else:
		ci.draw_texture_rect_region(tex, inner, PictureFit.cover(tex.get_size(), inner.size))
	ci.draw_rect(Rect2(-hs, rect.size), Color(0, 0, 0, 0.18), false, 1.2)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A photo lifted by [param up] (0 to 1), rolled back toward its clip. Past upright the clip is under the print, so it is drawn
## first.
func _draw_curled(ci: CanvasItem, im: Dictionary, up: float) -> void:
	var rect: Rect2 = im["rect"]
	var angle := float(im.get("angle", 0.0))
	var edge := String(im.get("hinge", "top"))
	var clip: Dictionary = im.get("clip", {})
	if up > 0.5 and not clip.is_empty():
		_draw_clip(ci, clip)
	roll.draw(ci, _print_for(im), rect.get_center(), rect.size, angle, edge, _pin_of(im, edge), up)


## Where the curl starts, from the print's clipped edge: just past where its stack's clip reaches, measured on this print (one
## fanned under another's clip or turned at an angle has a different pin); [constant PIN] where there is no clip to measure.
func _pin_of(im: Dictionary, edge: String) -> float:
	_photos()
	var clip: Dictionary = _clips.get(int(im.get("stack", -1)), {})
	if clip.is_empty():
		return PIN
	var rect: Rect2 = im["rect"]
	var held := RolledPrint.Held.new(rect.size, edge)
	var end := (gem.reaches(clip["pos"], float(clip["angle"])) - rect.get_center()).rotated(-float(im.get("angle", 0.0)))
	return clampf((end - held.from).dot(held.along) + PIN_PAST, 0.0, held.long * 0.5)


## The whole print as one texture, so a curled strip can be cut from it: composed once per picture and size ([method
## RolledPrint.print_of]).
func _print_for(im: Dictionary) -> Texture2D:
	var size := Vector2i((im["rect"] as Rect2).size)
	var picture := pages.pictures.texture_for(String(im["key"]))
	var key := "%s|%d|%d|%s" % [im["key"], size.x, size.y, picture != null]
	if _prints_rev != Illustrations.revision:
		_prints = {}                 # a reroll is a new picture under the same key
		_prints_rev = Illustrations.revision
	if not _prints.has(key):
		var border := int(BookKit.PHOTO_BORDER)
		var part := PictureFit.cover(picture.get_size(), RolledPrint.inside(size, border)) if picture != null else Rect2()
		_prints[key] = ImageTexture.create_from_image(roll.print_of(picture, part, size, border, BLANK))
	return _prints[key]


## The clips go on after every photo on the page, so a fanned stack sits under its clip. Then the clips
## on the other side of this sheet: a clip grips the sheet's edge, so the page behind a clipped photo
## shows it too, mirrored and only what shows from behind ([method WireClip.path]); that is how a
## right-hand page shows the clips of the pages still to come.
func book_draw_overlay(ci: CanvasItem, pg: Dictionary) -> void:
	for im: Variant in pg["images"]:
		var clip: Dictionary = (im as Dictionary).get("clip", {})
		# past upright the photo lies over its clip, which _draw_curled has already put under it
		var up := smoothstep(0.0, 1.0, aside.up(int((im as Dictionary).get("stack", -1))))
		if not clip.is_empty() and up <= 0.5:
			_draw_clip(ci, clip)
	var other := BetweenLeaves.other_side(pages.layout.pages.find(pg))
	if other < 0 or other >= pages.layout.pages.size():
		return
	for im: Variant in (pages.layout.pages[other] as Dictionary)["images"]:
		var clip: Dictionary = (im as Dictionary).get("clip", {})
		if not clip.is_empty():
			_draw_clip(ci, clip, true)


## Clip [param clip] (`pos`, `angle`) drawn on its page - or from the [param back] of its sheet, mirrored across the page.
func _draw_clip(ci: CanvasItem, clip: Dictionary, back := false) -> void:
	var xf := Transform2D(float(clip["angle"]), clip["pos"])
	gem.draw(ci, Transform2D(Vector2.LEFT, Vector2.DOWN, Vector2(BookLayout.PAGE.x, 0.0)) * xf if back else xf, back)


# --- clips in the stacks ------------------------------------------------------------

## One clip in a block of shut leaves: its piece, its page and where it is on it.
class Shut extends RefCounted:
	var node: MeshInstance3D
	var page := 0
	var clip := {}
	var behind := 0            # which side of it the piece shows: 1 its back, -1 its front, 0 neither yet

## The clips on pages that are not open, each a flat piece in the block its sheet is in. The open leaves draw their own.
var _shut: Array[Shut] = []
var _shut_of: BookLayout = null
var _clip_tex := {}               # back (bool) -> ViewportTexture
## The target a shut clip's picture is drawn in, room round it and pixels to one of the page's.
const CLIP_ROOM := Vector2(4.0, 4.0)
const CLIP_FINE := 2.0


func book_place_leaves() -> void:
	bound.call(&"_place_leaves_own")
	if pages.layout != _shut_of:
		_stand_shut()
	_place_shut()


## How big a shut clip's picture is (the page's pixels).
func _clip_size() -> Vector2:
	return Vector2(gem.half * 2.0, gem.long) + CLIP_ROOM * 2.0


## One drawing of the clip, front or back, for the stack pieces to show. Drawn once.
func _clip_texture(back: bool) -> Texture2D:
	if _clip_tex.has(back):
		return _clip_tex[back]
	var vp := SubViewport.new()
	vp.size = Vector2i((_clip_size() * CLIP_FINE).ceil())
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cv := ClipCanvas.new()
	cv.back = back
	cv.gem = gem
	vp.add_child(cv)
	add_child(vp)
	_clip_tex[back] = vp.get_texture()
	return _clip_tex[back]


func _stand_shut() -> void:
	for c in _shut:
		c.node.queue_free()
	_shut = []
	_shut_of = pages.layout
	for p: int in range(1, pages.layout.pages.size()):
		for im: Dictionary in (pages.layout.pages[p] as Dictionary)["images"]:
			if (im.get("clip", {}) as Dictionary).is_empty():
				continue
			var c := Shut.new()
			c.page = p
			c.clip = im["clip"]
			c.node = MeshInstance3D.new()
			var quad := QuadMesh.new()
			quad.size = Vector2.ONE
			c.node.mesh = quad
			c.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			book.root3.add_child(c.node)
			_shut.append(c)


func _place_shut() -> void:
	for c in _shut:
		c.node.visible = BetweenLeaves.shut_in(book, BetweenLeaves.sheet_of(c.page))
		if not c.node.visible:
			continue
		var angle := float(c.clip["angle"])
		var middle: Vector2 = (c.clip["pos"] as Vector2) + Vector2.DOWN.rotated(angle) * gem.long * 0.5
		var lie := BetweenLeaves.lies(book, c.page, middle, angle, _clip_size(), BookLayout.PAGE, BookKit.PAGE_H,
			pages.layout.spreads())
		c.node.transform = lie.xf
		var behind := 1 if lie.behind else -1
		if c.behind != behind:
			c.behind = behind
			var mat := StandardMaterial3D.new()
			mat.albedo_texture = _clip_texture(lie.behind)
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			mat.alpha_scissor_threshold = 0.5
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
			mat.metallic = 0.6
			mat.roughness = 0.35
			c.node.material_override = mat
		# a read sheet lies in the left half, which folds with the front cover
		var parent: Node = book.pivot if lie.left else book.root3
		if c.node.get_parent() != parent:
			c.node.reparent(parent, false)


## Draws one clip, front or back, into its picture.
class ClipCanvas extends Node2D:
	var gem: WireClip
	var back := false

	func _draw() -> void:
		gem.draw(self, Transform2D(0.0, Vector2.ONE * CLIP_FINE, 0.0, (Vector2(gem.half, 0.0) + CLIP_ROOM) * CLIP_FINE), back,
			false)
