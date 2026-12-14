extends FormatPart
class_name SpreadLayersPart

## SpreadLayersPart - what stands up off each spread of a bound book: the scene's layers ([LayeredDesign], the row `design`
## names), each a picture on a folded card ([UprightCards], [Creased]), its floor printed across both pages under them
## ([PrintedAcross]), and the cover as the design has it ([method BoundBookPart.fit_cover]).
##
## A scene stands the design's layers where the design makes it, else the script's own marks: its picture (`<!-- image: -->`) as
## the scenery, its cut-outs (`<!-- popup: -->`) each a V. A picture not painted yet is a plain card with a pencil edge, and a
## spread its engineer has not made shows its brief, faint.
##
## The cards fold flat as their spread closes: with the cover as the book opens, and as a leaf turns, the old scene folding onto
## the rising leaf as the new one rises from under it. Their book's leaves are boards (the bound book's `boards`), which turn
## flat.
##
## What a spread stands is worked out once, again as the design, the layout or a picture changes ([method _scene]); a frame only
## stands it on the leaves as they lie ([method _place]).
##
## Beside the pages laid out a scene to a spread ([SpreadLayout]), the bound book and the page drawn, each found by its questions.
## Test: tests/format/popup_check.gd, tests/format/popup_camera_check.gd, tests/world/layered_design_unit.gd.

const FIELDS := {
	"design": {"label": "Design", "type": "ref", "to": "layered", "default": "popup",
		"blurb": "How its scenes are made in layers."},
	"card": {"label": "Card", "type": "color", "default": "#ebe6d9", "blurb": "The blank back of a cut-out."},
	"through": {"label": "Light through", "type": "fraction", "default": 0.0,
		"blurb": "How much of the light on one side of a card comes through to the other. Card is opaque: what passed would lay every shadow on its printed side over its blank back."},
	"floor_fade": {"label": "Floor's fade", "type": "number", "default": 90.0,
		"blurb": "How far up a floor's picture fades into the paper over the words (page pixels)."},
	"desk_edge": {"label": "Desk's edge", "type": "meters", "default": 0.02,
		"blurb": "How much of the desk's back edge is no flat top: its easing, and a hair."},
}
## A picture not painted yet: its card, its pencil edge.
const BLANK := Color(0.95, 0.93, 0.88)
const BLANK_EDGE := Color(0.55, 0.5, 0.45)

var bound: FormatPart:
	get:
		if bound == null and format != null:
			bound = format.answerer("the_bound_book")
		return bound
var drawn: FormatPart:
	get:
		if drawn == null and format != null:
			drawn = format.answerer("the_page")
		return drawn
var pages: TypesetPages
var book: OpenBook
var drawing: PageDrawing
## How a scene is made in layers, and the note's own design as it stands (what a hand set laid over it).
var layers: LayeredDesign
var design: Dictionary = {}

var _fade := 0.0
var _desk_edge := 0.0
var _through := 0.0
var _card := Color.WHITE
var _pool: Array[MeshInstance3D] = []
var _blank: Texture2D
var _scenes := {}                # a spread -> its Scene
var _scenes_layout: Object = null
var _scenes_textures := {}       # the pictures' textures it was worked out with, and how many had landed
var _scenes_landed := -1
var _scenes_rev := -1
var _topped := false             # the top it lies on is dressed, and what stands is told how far it reaches
var _warmed := -1                # the spread whose next one's pictures are being read ahead
var _open := Creased.Leaves.new()
var _next := Creased.Leaves.new()


## A picture standing on a spread: its card as it stands, its picture's key and the part of it shown, and whether it is whole
## (the scenery) or cut out.
class Piece:
	extends RefCounted
	var key := ""
	var tex: Texture2D
	var uv := Rect2(0.0, 0.0, 1.0, 1.0)
	var whole := false
	var card: UprightCards.Stood


## What one spread stands: its pieces, the scenery first, and what its camera keeps clear of ([BookKit.Standing]).
class Scene:
	extends RefCounted
	var pieces: Array[Piece] = []
	var standing := BookKit.Standing.new()
	var waiting := false         # a picture of it is being read


func took_parts() -> void:
	layers = LayeredDesign.of(String(setting("design")))
	_fade = float(setting("floor_fade"))
	_desk_edge = float(setting("desk_edge"))
	_through = float(setting("through"))
	_card = Color.html(String(setting("card")))
	pages = format.asked("the_pages")
	book = format.asked("the_bound_book")
	drawing = format.asked("the_page")
	book.spread_bare = book_spread_bare
	book.standing = book_standing
	drawing.draw_paper = book_draw_paper


func mount(_st: SubViewport) -> void:
	for leaf: MeshInstance3D in [book.leaf_l, book.leaf_r, book.leaf_t]:
		(leaf.material_override as ShaderMaterial).set_shader_parameter("through", _through)
	# (two spreads are in shot as a leaf turns, each its scenery and its cut-outs)
	for i in 2 * (1 + layers.most):
		var m := Creased.made(_card, _through)
		m.custom_aabb = AABB(Vector3(-1.6, -0.5, -1.3), Vector3(3.2, 2.2, 2.6))
		# (drawn once, unseen, as the show is put up - the next placing hides it - so the pipelines a piece is drawn with are made
		# before the first scene stands, never as the cover opens)
		book.node.add_child(m)
		_pool.append(m)
	_blank = _blank_card()


static func _blank_card() -> Texture2D:
	var img := Image.create(240, 300, false, Image.FORMAT_RGBA8)
	img.fill(BLANK)
	for edge: Rect2i in [Rect2i(0, 0, 240, 2), Rect2i(0, 298, 240, 2), Rect2i(0, 0, 2, 300), Rect2i(238, 0, 2, 300)]:
		img.fill_rect(edge, BLANK_EDGE)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# --- what the note shows as pictures ([Format]) -----------------------------------------------------

## The design of format [param key]'s book.
static func _design_of(key: String) -> LayeredDesign:
	return LayeredDesign.of(String(Format.part_settings(key, "spread_layers").get("design", FIELDS["design"]["default"])))


## The note's pictures with what its design makes ([method Format.pictures_of]): the words' own [param pictures], then its cover
## and every layer. A cover of the design's own stands in for the script's, which the book no longer shows.
static func pictures_of_note(key: String, note: String, pictures: Array) -> Array:
	var made := _design_of(key)
	var held := made.held_of(note)
	var own_cover := not LayeredDesign.cover_key(LayeredDesign.cover_of(held)).is_empty()
	var out: Array = pictures.filter(func(im: Dictionary) -> bool:
		return not (own_cover and String(im.get("placement", "")) == Illustrations.COVER))
	return out + made.pictures_of(held)


## How note [param note]'s design fits its cover's picture on the book ([method Format.of_note]): `{scale, shift}`.
static func cover_fit_of_note(key: String, note: String) -> Dictionary:
	var cover := LayeredDesign.cover_of(_design_of(key).held_of(note))
	return {"scale": float(cover.get("scale", 1.0)), "shift": Vector2(float(cover.get("x", 0.0)), float(cover.get("y", 0.0)))}


## The file those pictures are kept in, beside note [param note].
static func pictures_file(key: String, note: String) -> String:
	return _design_of(key).path_of(note)


## Every picture of the read part of [param body]: the scenery as a backdrop ([constant Illustrations.SPREAD]), a floor, the cover
## and a cut-out as themselves. A scene's brief is its engineer's to make, in layers of their own.
static func pictures_in(body: String) -> Array:
	var out: Array = []
	for im: Variant in Manuscript.images(Manuscript.read_part(body)):
		var d: Dictionary = (im as Dictionary).duplicate()
		var placed := String(d.get("placement", ""))
		if placed == "brief" or bool(d.get("brief", false)):
			continue
		if not bool(d.get("popup", false)) and not bool(d.get("sketch", false)) \
				and placed != Illustrations.COVER and placed != Illustrations.FLOOR:
			d["placement"] = Illustrations.SPREAD
		out.append(d)
	return out


# --- the pieces ------------------------------------------------------------------------

## What spread [param s] stands, worked out once and again as the layout, the note's pictures or what has landed of them changes -
## at each ask while one of its own is being read.
func _scene(s: int) -> Scene:
	var read := pages.pictures.textures
	if pages.layout != _scenes_layout or _scenes_rev != Illustrations.revision or not is_same(read, _scenes_textures) \
			or read.size() != _scenes_landed:
		_scenes.clear()
		_scenes_layout = pages.layout
		_scenes_rev = Illustrations.revision
		_scenes_textures = read
	var held: Scene = _scenes.get(s)
	if held == null or held.waiting:
		held = _made_scene(s)
		_scenes[s] = held
	# (a picture first read for it counts: what it stands by now)
	_scenes_landed = read.size()
	return held


func _made_scene(s: int) -> Scene:
	var out := Scene.new()
	out.standing.desk_reach = _desk_reach()
	var lay := pages.layout as SpreadLayout
	if lay == null or s < 0 or s >= lay.pieces.size():
		return out
	var asked := _entry(lay, s)
	var made := LayeredDesign.layered(asked)
	_stand_scenery(out, asked, made, lay.backs[s])
	_stand_cutouts(out, asked, made, lay.pieces[s])
	for pc in out.pieces:
		var feet := pc.card.feet
		for i in feet.size() - 1:
			out.standing.edges.append(Vector3(feet[i].x, pc.card.height, feet[i].y))
			out.standing.edges.append(Vector3(feet[i + 1].x, pc.card.height, feet[i + 1].y))
		out.standing.tallest = maxf(out.standing.tallest, pc.card.height)
	return out


## The design's entry for the scene on spread [param s], {} for none.
func _entry(lay: SpreadLayout, s: int) -> Dictionary:
	return LayeredDesign.scene_of(design, int(lay.scene_of[s])) if s >= 0 and s < lay.scene_of.size() else {}


## Picture [param key] standing in [param out] as [param card].
func _stand(out: Scene, key: String, card: UprightCards.Stood) -> Piece:
	var pc := Piece.new()
	pc.key = key
	pc.card = card
	pc.tex = pages.pictures.texture_for(key, false)
	if pc.tex == null:
		pc.tex = _blank
		out.waiting = out.waiting or pages.picture_size(key, drawing.ink).x > 0.0
	out.pieces.append(pc)
	return pc


## The scenery: the design's own picture where it makes the scene, else the script's ([param written]).
func _stand_scenery(out: Scene, asked: Dictionary, made: bool, written: Dictionary) -> void:
	var back: Dictionary = asked.get("back") if asked.get("back") is Dictionary else {}
	var words := String(back.get("picture", ""))
	var key := (LayeredDesign.key_of("back", words) if not words.is_empty() else "") if made else String(written.get("key", ""))
	if key.is_empty() or bool(back.get("hidden", false)):
		return
	var card: Dictionary = layers.cards.scenery.merged(back, true)
	var want := maxf(float(card["aspect"]), 0.3)
	var pc := _stand(out, key, layers.cards.stood(card, want))
	pc.whole = true
	var size := pages.picture_size(key, drawing.ink)
	if size.x > 0.0:
		pc.uv = cropped(size.x / maxf(size.y, 1.0), want)


## The part of a backdrop [param shape] wide for each of its tall that fills a card [param want] wide for each of its: its sides
## cut evenly, its sky before its ground.
static func cropped(shape: float, want: float) -> Rect2:
	if shape > want:
		return Rect2((1.0 - want / shape) * 0.5, 0.0, want / shape, 1.0)
	return Rect2(0.0, (1.0 - shape / want) * 0.65, 1.0, shape / want)


## The cut-outs, farthest back first, each as tall as what it shows at its depth, the spread made smaller together where one would
## not stand ([method UprightCards.together]).
func _stand_cutouts(out: Scene, asked: Dictionary, made: bool, written: Array) -> void:
	var designed: Array = asked.get("pieces", []) if asked.get("pieces") is Array else []
	var keys := PackedStringArray()
	var told: Array[Dictionary] = []
	if made:
		for p: Variant in designed.slice(0, layers.most):
			if p is Dictionary and not String((p as Dictionary).get("picture", "")).is_empty():
				keys.append(LayeredDesign.key_of("piece", String(p["picture"])))
				told.append(p)
	else:
		for i in written.size():
			keys.append(String((written[i] as Dictionary)["key"]))
			told.append(designed[i] if i < designed.size() and designed[i] is Dictionary else {})
	var stand: Array = []
	var of := PackedInt32Array()
	var asks := PackedFloat32Array()
	var aspects := PackedFloat32Array()
	for i in told.size():
		var card := told[i]
		if bool(card.get("hidden", false)):
			continue
		var size := pages.picture_size(keys[i], drawing.ink)
		var aspect := size.x / maxf(size.y, 1.0) if size.x > 0.0 else layers.shape
		var ask := layers.asked_height(design, asked, card) if made and card.has("z") else -1.0
		if ask > 0.0:
			card = layers.cards.one.merged(card, true).merged({"height": ask}, true)
		elif not card.has("z") or not card.has("height"):
			card = layers.cards.one.merged(layers.cards.place(i, told.size(), aspect)).merged(card, true)
		stand.append(card)
		of.append(i)
		asks.append(UprightCards.shared_ask(card, ask))
		aspects.append(aspect)
	var heights := layers.cards.together(stand, asks, aspects)
	for i in stand.size():
		var card: Dictionary = stand[i]
		if heights[i] > 0.0:
			card["height"] = heights[i]
		_stand(out, keys[of[i]], layers.cards.stood(card, aspects[i]))


func book_place_leaves() -> void:
	bound.call(&"_place_leaves_own")
	_place()


## Stand every piece of the spreads in shot on its pages as they lie this frame: the open spread (its right page the turning leaf
## while one turns), and the spread a turn is going to (its left page the leaf's back). Each page's paper comes off the spine
## where its leaf does and rolls onto its flat as its leaf does ([OpenBook]).
func _place() -> void:
	var used := 0
	if pages.layout != null:
		var turning := book.turn_t >= 0.0
		var a := PI * book.turn_k
		var piv := book.pivot.transform
		_open.left = piv.basis * Vector3(-1.0, 0.0, 0.0)
		_open.left_at = piv * Vector3(0.0, book.stack_depth.x, 0.0)
		_open.left_from = piv * Vector3(0.0, book.spine_l, 0.0)
		_open.left_roll = book.roll_l
		var flat_at := Vector3(0.0, book.stack_depth.z, 0.0)
		var flat_from := Vector3(0.0, book.spine_r, 0.0)
		var leaf := Vector3(cos(a), sin(a), 0.0)
		var leaf_from := Vector3(0.0, book.spine_t, 0.0)
		# (the turning leaf's flat lies off its start by its roll's rise, and its back is the next spread's left page)
		var leaf_at := leaf_from + Vector3(-sin(a), cos(a), 0.0) * BookSection.rise(book.roll_t)
		_open.right = leaf if turning else Vector3.RIGHT
		_open.right_at = leaf_at if turning else flat_at
		_open.right_from = leaf_from if turning else flat_from
		_open.right_roll = book.roll_t if turning else book.roll_r
		used = _place_on(book.spread, _open, 0)
		if turning:
			_next.left = leaf
			_next.left_at = leaf_at
			_next.left_from = leaf_from
			_next.left_roll = BookSection.turned(book.roll_t)
			_next.right = Vector3.RIGHT
			_next.right_at = flat_at
			_next.right_from = flat_from
			_next.right_roll = book.roll_r
			used = _place_on(book.turn_to, _next, used)
		if book.spread != _warmed:
			# the next scene's pictures read ahead, so it stands painted as the leaf opens it
			_warmed = book.spread
			_scene(book.spread + 1)
	for i in range(used, _pool.size()):
		_pool[i].visible = false


## Spread [param s]'s pieces stood on [param leaves] with the meshes from [param used] on: how many are used then.
func _place_on(s: int, leaves: Creased.Leaves, used: int) -> int:
	var c := Creased.crease(leaves.left, leaves.right, layers.cards.fold)
	if c == Vector3.ZERO:
		return used
	for pc in _scene(s).pieces:
		if used >= _pool.size():
			break
		Creased.stood(_pool[used], pc.tex, pc.uv, pc.whole, pc.card.u, pc.card.feet, pc.card.height, c, leaves)
		_pool[used].visible = true
		used += 1
	return used


## What stands on spread [param s] lying open, for its reading camera: the top edge of each panel of every piece, and how far its
## desk reaches.
func book_standing(s: int) -> BookKit.Standing:
	return _scene(s).standing


## Whether the open spread has nothing standing on it (the sources at the back): its camera then looks from above.
func book_spread_bare() -> bool:
	var lay := pages.layout as SpreadLayout
	var s := book.spread
	return lay != null and s < lay.pieces.size() and (lay.pieces[s] as Array).is_empty() \
		and (lay.backs[s] as Dictionary).is_empty() and book.turn_t < 0.0


func book_debug_more() -> String:
	var shown := PackedStringArray()
	for s: int in ([book.spread, book.turn_to] if book.turn_t >= 0.0 else [book.spread]):
		for pc in _scene(s).pieces:
			shown.append("%d:%s" % [s, pc.key.left(6)])
	return " pieces [%s]" % ",".join(shown)


# --- what is printed ---------------------------------------------------------------------------

## The scene's floor across page [param pg]'s band before its words, and the book's paper over it: the paper's shade toward the
## spine lies on the floor as on the white page beside it.
func book_draw_paper(ci: CanvasItem, pg: Dictionary) -> void:
	var page := pages.layout.pages.find(pg) if pages.layout != null else -1
	var band := (pages.layout as SpreadLayout).band()
	var floor := _floor(page)
	var key := _floor_key(floor)
	if not key.is_empty():
		var tex := pages.pictures.texture_for(key, false)
		if tex == null:
			ci.draw_rect(band, Color(drawing.ink, 0.03))
		else:
			PrintedAcross.draw(ci, tex, band, int(pg["side"]), _floor_place(floor), _fade, drawing.paper)
	drawn.call(&"_draw_paper_own", ci, pg)
	var brief := _unmade_brief(page) if key.is_empty() else ""
	if not brief.is_empty() and int(pg["side"]) == 0:
		ci.draw_multiline_string(pages.layout.face(1), band.position + Vector2(140.0, band.size.y * 0.38), brief,
			HORIZONTAL_ALIGNMENT_CENTER, band.size.x - 180.0, 26, 7, Color(drawing.ink, 0.32))


## The designed floor under page [param page]'s spread, {} for none.
func _floor(page: int) -> Dictionary:
	var lay := pages.layout as SpreadLayout
	var floor: Variant = _entry(lay, page / 2).get("floor") if lay != null and page >= 0 else null
	return floor if floor is Dictionary else {}


static func _floor_key(floor: Dictionary) -> String:
	var words := String(floor.get("picture", ""))
	return LayeredDesign.key_of("floor", words) if not words.is_empty() else ""


## Which part of its picture floor [param floor] shows, and how large it is printed ([method PrintedAcross.half]).
static func _floor_place(floor: Dictionary) -> Vector3:
	return Vector3(clampf(float(floor.get("x", 0.0)), -1.0, 1.0), clampf(float(floor.get("z", 0.0)), -1.0, 1.0),
		clampf(float(floor.get("size", 1.0)), 1.0, 3.0))


## The script's brief for page [param page]'s spread while the design makes nothing of it, "" otherwise.
func _unmade_brief(page: int) -> String:
	var lay := pages.layout as SpreadLayout
	if lay == null or page < 0 or page / 2 >= lay.briefs.size():
		return ""
	return "" if LayeredDesign.layered(_entry(lay, page / 2)) else String(lay.briefs[page / 2])


## A page redraws when its floor's picture changes, lands or is placed anew, or its spread is made.
func book_page_state(page: int) -> String:
	var floor := _floor(page)
	var key := _floor_key(floor)
	return "%s|%d|%s|%s" % [key, int(not key.is_empty() and pages.pictures.texture_for(key, false) != null),
		_unmade_brief(page).left(12), "" if key.is_empty() else str(_floor_place(floor))]


# --- the desk and the document -------------------------------------------------------------------

## How wide a page of format [param key]'s book is on its desk (meters): its definition's (`laid_book`).
static func page_m(key: String) -> float:
	return float(Format.part_settings(key, "laid_book")["page_m"])


## How far behind the spine the desk's top reaches (the book's units), less its eased edge: INF until the desk is dressed, or with
## none.
func _desk_reach() -> float:
	var look: Dictionary = format.asked("top_look", [], {})
	if look.is_empty():
		return INF
	var top: Dictionary = look["top"] if look.get("top") is Dictionary else Tables.DEFAULT_TOP
	var size: Array = top.get("size", Tables.DEFAULT_TOP["size"])
	return (float(size[1]) * 0.005 + Tables.ORIGIN.y - _desk_edge) / page_m(format.key)


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if not _topped and not (format.asked("top_look", [], {}) as Dictionary).is_empty():
		_topped = true
		_scenes.clear()


## The note's design taken from the document as it changes, with its cover set on the book.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if _topped and not (changed.has(layers.block) or changed.has("format") or changed.has("environment")
			or changed.has("title") or changed.has("parts")):
		return
	var told: Variant = doc.get(layers.block)
	design = LayeredDesign.by_hand(layers.migrated(told)) if told is Dictionary else {}
	# every layer the design stands read on a worker now, before its spread is shown
	pages.pictures.warm(layers.pictures_of(design).map(func(im: Dictionary) -> String: return String(im["key"])))
	_scenes.clear()
	var cover := LayeredDesign.cover_of(design)
	bound.call(&"fit_cover", float(cover.get("scale", 1.0)), Vector2(float(cover.get("x", 0.0)), float(cover.get("y", 0.0))),
		LayeredDesign.cover_key(cover))


# --- looked at aside --------------------------------------------------------------------------------------

## The views a spread is seen from, the first the show's own.
const VIEWS := ["front", "above", "side"]


# Begun, and come to rest where [param set] leaves it.
func _rested(set: Callable) -> void:
	format.begin_session()
	format.advance(null, 0.1, 1.0)
	set.call()
	format.parts_do(&"snap")
	for i in 4:
		format.advance(null, 0.1, 1.0)


## The spread of scene `scene` from each of `views` ([constant VIEWS]): `{images}`.
func seen_spread(aside: StoodAside, args: Dictionary) -> Dictionary:
	_rested(func() -> void:
		var lay := pages.layout as SpreadLayout
		if lay != null:
			book.spread = maxi(lay.scene_of.find(int(args["scene"])), 0))
	var w := page_m(format.key)
	var mid := book.node.position + Vector3(0.0, 0.05, -0.1) * w
	var images: Array = []
	for view: String in args["views"]:
		# (from the right and a little in front, above what lies beside the book)
		var from: Vector3 = {"above": Vector3(0.0, 5.6 * w, 0.001), "side": Vector3(5.2, 1.9, 1.6) * w}.get(view, Vector3.ZERO)
		var to := mid + (Vector3(0.0, 0.14, -0.05) * w if view == "side" else Vector3.ZERO)
		var img := await aside.shot() if from == Vector3.ZERO \
			else await aside.shot_from(Transform3D(Basis.looking_at(to - mid - from, Vector3.FORWARD if view == "above"
				else Vector3.UP), mid + from))
		if img != null:
			images.append(img)
	return {"images": images}


## The book shut on its cover, as the show opens on it.
func seen_cover(aside: StoodAside, _args: Dictionary) -> Dictionary:
	_rested(func() -> void: pass)
	return StoodAside.shown(await aside.shot())
