extends FormatPart
class_name PopupPart


## PopupPart - the reading as a pop-up book open on the Letter's desk, one scene a spread ([PopupLayout], the pages' row `popup`).
##
## Everything that makes the book work is the book's (the 3D spread, the turn, the voice followed word by word, the
## camera); here is what a pop-up book does differently.
##
## THE DESK IS THE LETTER'S ([DeskLook], [DeskLight]): its top, the things lying on it (none under the open book), its lamp,
## its candles and the room's light as its mood says, chosen on the Format card's desk rows ([PopupRows], the document's
## `format`) and lit as the Environment card says (`environment`). The book is set on it at its real size ([constant
## BOOK_M] a page's width), the camera worked out in the book's own units.
##
## Its pages are boards, so a leaf turns flat (the bound book's `boards`). What stands on a spread is pieces of card, each a
## picture creased into panels ([method footprint]): its creases at fractions across the picture (`folds`), each panel
## turned from facing the reader (`turns`, degrees, + its right end back), one crease on the spine (`at`) at a depth (`z`).
## A cut-out (`<!-- popup: -->`, painted on magenta and cut out, [Illustrations]) is one; the scene's picture
## (`<!-- image: -->`) stands behind them whole as its scenery. How each stands is the design the note keeps
## ([PopupDesign], the document's `popup`), else a V for each cut-out, its ridge toward the reader.
##
## A piece folds flat as its spread closes - with the cover as the book opens, and as a leaf turns, the old scene folding
## onto the rising leaf as the new one rises from under it: every crease leans as a V-fold's does ([method crease]: square
## to both feet, each at [constant FOLD] to the spine), while each foot of the piece rides its own page. Exact for a V;
## for any other shape nothing ever passes through a page, and every crease of a spread leans together, so the pieces
## fold as a stack.
##
## THE VOICE WAITS FOR THE BOOK ([method voiced] rests it): after the title, while the cover opens and the first scene stands up,
## and at each scene, while the camera pulls out to the spread, the leaf turns ([method book_turn_lead]) and the next scene
## stands. The camera is the book's reading camera ([BookFramingPart], `close_on: page`): close on the page read, fitted to the
## frame (portrait as well as landscape) with all that stands on it ([method book_standing]), wide on the spread about each turn.
## It opens on the closed book, its painted cover (`<!-- image (cover): -->`, or the design's own, a plate on the book's cover:
## [CoverPlate]) held through the intro hold while the camera sweeps in ([method book_opens_at]); after the last words (and the
## sources, where there is time) the cover shuts again, held shut through the outro hold, the camera rising back over it, and only
## then does the picture fade.

## The book it stands in, found by its questions, never its classes: its pages typeset (`the_pages`), the book bound
## (`the_bound_book`) and the page drawn (`the_page`).
var typeset: FormatPart:
	get:
		if _typeset == null and format != null:
			_typeset = format.answerer("the_pages")
		return _typeset

var _typeset: FormatPart = null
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
## ...and what each shares: the pages typeset ([TypesetPages]), the book as it lies ([OpenBook]) and how its pages are drawn
## ([PageDrawing]).
var pages: TypesetPages
var book: OpenBook
var drawing: PageDrawing


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]); and what it answers in their
## place: the book's world, its opening and close, what stands on a spread and whether one is bare, the paper under a scene.
func took_parts() -> void:
	pages = format.asked("the_pages")
	book = format.asked("the_bound_book")
	drawing = format.asked("the_page")
	book.build_world = book_build_world
	book.open_now = book_open_now
	book.opens_at = book_opens_at
	book.fade_out = book_fade_out
	book.spread_bare = book_spread_bare
	book.standing = book_standing
	drawing.draw_paper = book_draw_paper


## A page's width on the desk, in meters: the open book is about as wide as the Letter's legal pad is tall.
const BOOK_M := 0.19
## The angle each crease's feet make with the spine, degrees ([method crease]).
const FOLD := 72.0
## The most panels one piece may have, and the most pieces two spreads in shot stand (each spread its scenery and as many
## cut-outs as a design stands, [constant PopupDesign.MOST]): a leaf turning shows the spread it leaves and the one it opens.
const MOST_PANELS := 11
const POOL := 2 * (1 + PopupDesign.MOST)
## Where a spread's cut-outs stand when the note's design says nothing, by how many it has: `[z of the ridge, most
## height, most width of a panel]` each, farthest back first, each a V with its ridge toward the reader ([constant V]).
const SLOTS := {
	1: [[0.08, 0.55, 0.60]],
	2: [[-0.10, 0.48, 0.60], [0.12, 0.36, 0.45]],
	3: [[-0.16, 0.42, 0.62], [0.0, 0.34, 0.50], [0.14, 0.26, 0.38]],
}
## A V, its ridge toward the reader: one crease down the middle, on the spine, each half turned back.
const V := {"folds": [0.5], "turns": [-18.0, 18.0], "at": 1}
## The scenery when the design says nothing: a shallow V at the back, its picture cropped to this shape (width / height).
const SCENERY := {"z": -0.4, "height": 0.5, "folds": [0.5], "turns": [-6.0, 6.0], "at": 1, "aspect": 2.4}
## Where a piece may stand, page units from the spine: its feet within [constant REACH_X] across and between
## [constant BACK_Z] and the words' top; folded, inside the page ([constant SHUT_X], [constant SHUT_Z]).
const REACH_X := 0.94
const BACK_Z := -0.72
const SHUT_X := 0.98
const SHUT_Z := 0.74
## The back of a cut-out: plain card.
const CARD := Color(0.92, 0.9, 0.85)
## How long after the last word the leaf turns to the sources, seconds.
const BACK_AFTER := 1.4
## The closed cover is held through the intro hold ([method ShowFeed.lead]); then it opens over [constant OPENING], done
## [constant OPEN_DONE] before the story's first word ([method voiced] rests the voice for both after the intro).
const OPENING := 4.2
## How far up a floor printed across a spread fades into the paper above the words (page pixels), and in how many strips its one
## gradient is drawn.
const FLOOR_FADE := 90.0
const FLOOR_FADE_STRIPS := 12
## How far before a part-way reading's first frame its book counts as opened (seconds): every opening and entrance long done.
const OPENED_LONG_AGO := 1000.0
const OPEN_DONE := 0.8
## The leaf starts to turn this long before the next scene's first word, [constant TURN_OUT] into the voice's rest for it
## ([constant TURN_REST]) - the camera pulling out to the spread meanwhile - and its longest turn has landed, the scene
## stood, [constant TURN_SETTLED] before that word; a quicker leaf leaves its scene standing longer before it.
const TURN_EARLY := 4.2
const TURN_OUT := 1.6
const TURN_SETTLED := 1.2
## The book is closed in the outro hold ([method ShowFeed.tail]), over its back ([method book_shut_back]): from the hold's start,
## never before the last word has been said, over as long as this where the hold has room and never less than [constant
## CLOSING_LEAST]; shut a moment ([constant SHUT_HOLD]) before the last [constant END_FADE] of the show, which fades out.
const CLOSING := 4.5
const CLOSING_LEAST := 1.5
const SHUT_HOLD := 0.3
const END_FADE := ShowFeed.END_FADE
## A turn to the sources is not begun with less than this long left to see them before the cover closes.
const SOURCES_LEAST := 2.5

const PIECE_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
""" + LeafLine.GLSL + """
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
// each crease's foot: (its distance from the spine along its page, its depth z, which page: -1 left, 1 right)
uniform vec3 foot[12];
uniform vec3 page_l;
uniform vec3 page_r;
uniform vec3 org_l;
uniform vec3 org_r;
// how far each page's paper comes down at the spine, rolling into the binding, from where its flat would meet it
uniform vec3 dip_l;
uniform vec3 dip_r;
uniform vec3 crease;
// how far behind a page a piece may stand before it is cut away (the book's units): its foot sits on the page, a hair either
// side - seen from the page's own side, where the paper hides the rest. Seen from the page's other side (through the turning
// leaf) it is cut a hair short of the paper, or what lies folded along the leaf shows on its far face.
const float BEHIND = 0.004;
const float SHORT = 0.0005;
uniform float height = 0.4;
uniform float whole = 0.0;
uniform vec3 card : source_color = vec3(0.92, 0.9, 0.85);
// how much of the light on one side of the card comes through to the other ([constant THROUGH], [PaperLight])
uniform float through = 0.0;
const float SHEEN = 0.1;
varying float seen_back;
// (nothing printed here keeps its hue from the light, [PaperLight])
varying float own_hue;
// where this vertex is in the book's own space, for the fragment to keep to the pages' side, and where the eye is in it
varying vec3 book_pos;
varying vec3 book_eye;

vec3 base_of(int i) {
	vec3 f = foot[i];
	return f.z < 0.0 ? org_l + page_l * f.x + vec3(0.0, 0.0, f.y) : org_r + page_r * f.x + vec3(0.0, 0.0, f.y);
}

// UV across the whole picture; UV2 = (this vertex's crease, the other crease of its panel), so a panel is lit by its own
// normal and the creases stay sharp.
void vertex() {
	int i = int(UV2.x + 0.5);
	int j = int(UV2.y + 0.5);
	VERTEX = base_of(i) + (1.0 - UV.y) * height * crease;
	NORMAL = normalize(cross(base_of(max(i, j)) - base_of(min(i, j)), crease));
	book_pos = VERTEX;
	book_eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

void fragment() {
	// a piece stands in the wedge between the two pages it stands on - both lying flat, or one the leaf turning: what of it falls
	// behind either page (into the book under the paper, through the turning leaf) is never seen. Each page is its paper as it
	// lies, rolled into the binding at the spine (a board: nothing bent, so the side asked of it may be its back).
	vec3 up_l = normalize(cross(page_l, vec3(0.0, 0.0, 1.0)));
	vec3 up_r = normalize(cross(vec3(0.0, 0.0, 1.0), page_r));
	float least_l = dot(book_eye - org_l, up_l) > 0.0 ? -BEHIND : SHORT;
	float least_r = dot(book_eye - org_r, up_r) > 0.0 ? -BEHIND : SHORT;
	if (off_leaf((book_pos - org_l).xy, page_l.xy, up_l.xy, dip_l.xy, 0.0, 0.0) < least_l
			|| off_leaf((book_pos - org_r).xy, page_r.xy, up_r.xy, dip_r.xy, 0.0, 0.0) < least_r) {
		discard;
	}
	vec4 c = texture(tex, mix(uv_rect.xy, uv_rect.zw, UV));
	bool front = dot(NORMAL, VIEW) > 0.0;
	if (!front) {
		NORMAL = -NORMAL;
	}
	ALBEDO = front ? c.rgb : card;
	ALPHA = whole > 0.5 ? 1.0 : c.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.88;
	SPECULAR = SHEEN;
	// what comes through the card from its other side ([constant THROUGH]: none), by the angle it falls at
	BACKLIGHT = ALBEDO * through;
	seen_back = 1.0;
	own_hue = 0.0;
}
""" + PaperLight.GLSL

## How much of the light on one side of a piece's card comes through to the other ([constant PIECE_SHADER]'s `through`): none.
## CARD IS OPAQUE: what passes carries every shadow that falls on the printed side, sharp, onto the blank back - a picture of
## the scene on a face turned from it. A side turned from every lamp is lit by the room alone (the Environment's fill).
const THROUGH := 0.0

## The desk the book lies on, dressed from the note's rows ([DeskDress]): its look, the Environment it is lit by, its light.
var _desk := DeskDress.new()
## The note's design ([PopupDesign]): `{spreads: [{back, pieces}]}`, by scene.
var _design: Dictionary = {}

var _pool: Array = []            # MeshInstance3D
var _meshes := {}                # panel u's -> ArrayMesh
var _shader: Shader
var _blank: Texture2D            # a piece not yet painted: a plain card
var _shown := ""
## What stands on each spread lying open ([method book_standing]), by spread, as the layout and the pictures were when made.
var _standing := {}
var _standing_layout: Object = null
var _standing_pics := -1
var _warmed := -1                # the spread whose next one's pictures are being read ahead


# --- mount ---------------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	# Boards, not paper: a page lies flat to the spine, and passes no more light than its pieces' card does.
	for leaf: Variant in [book.leaf_l, book.leaf_r, book.leaf_t]:
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lift", 0.0)
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("through", THROUGH)
	_shader = Shader.new()
	_shader.code = PIECE_SHADER
	var warm := _panel_mesh(PackedFloat32Array([0.0, 0.5, 1.0]))
	for i in POOL:
		var m := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("card", CARD)
		mat.set_shader_parameter("through", THROUGH)
		m.material_override = mat
		m.custom_aabb = AABB(Vector3(-1.6, -0.5, -1.3), Vector3(3.2, 2.2, 2.6))
		# drawn once, unseen, as the show is put up (the next placing hides it), so the pipelines a piece is drawn with are made
		# before the first scene stands, never as the cover opens
		m.mesh = warm
		# (given a new shape as each spread stands: it casts its own shadow, never a twin cut once from a shape it no longer has)
		m.set_meta("shadow_own", true)
		book.node.add_child(m)
		_pool.append(m)
	_blank = _blank_card()
	_desk.light.format = bound
	_desk.light.root = book.root3


func book_build_world() -> void:
	bound.call(&"_build_world_own")
	# the book at its real size on the desk, its floor on the desk's top
	book.node.scale = Vector3.ONE * BOOK_M
	book.node.position = Vector3(0.0, LegalPad.DESK_Y + 0.075 * BOOK_M, 0.0)
	book.desk_plane.visible = false
	DeskDress.shape_lamp(book.lamp)


## A pop-up not yet painted stands as a plain card with a pencil edge, so the spread shows where it goes.
static func _blank_card() -> Texture2D:
	var img := Image.create(240, 300, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.95, 0.93, 0.88))
	for edge: Rect2i in [Rect2i(0, 0, 240, 2), Rect2i(0, 298, 240, 2), Rect2i(0, 0, 2, 300), Rect2i(238, 0, 2, 300)]:
		img.fill_rect(edge, Color(0.55, 0.5, 0.45))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## The note's pictures with what its paper engineer made, for the Pictures card ([method Format.pictures_of]): the words' own
## [param pictures], then its cover and every spread's layers ([method PopupDesign.pictures_of]) from the design kept beside the
## note [param note]. A cover of the design's own stands in for the script's, which the book no longer shows.
static func pictures_of_note(note: String, pictures: Array) -> Array:
	var design := PopupDesign.held_of(note)
	var own_cover := not PopupDesign.cover_key(PopupDesign.cover_of(design)).is_empty()
	var out: Array = pictures.filter(func(im: Dictionary) -> bool:
		return not (own_cover and String(im.get("placement", "")) == Illustrations.COVER))
	return out + PopupDesign.pictures_of(design)


## How note [param note]'s design fits its cover's picture on the book ([method Format.of_note]): `{scale, shift}`, as the
## playing book is told ([method BoundBookPart.fit_cover]).
static func cover_fit_of_note(note: String) -> Dictionary:
	var cover := PopupDesign.cover_of(PopupDesign.held_of(note))
	return {"scale": float(cover.get("scale", 1.0)), "shift": Vector2(float(cover.get("x", 0.0)), float(cover.get("y", 0.0)))}


## Where those pictures are kept: the design file beside note [param note] ([method PopupDesign.path_of]).
static func pictures_file(note: String) -> String:
	return PopupDesign.path_of(note)


## What this format shows as pictures, for the Pictures card ([method Format.pictures_of]): every picture of the read
## part - the scenery asked for as a backdrop ([constant Illustrations.SPREAD]), a floor and the cover as themselves, a
## pop-up as a pop-up.
static func pictures_in(body: String) -> Array:
	var out: Array = []
	for im: Variant in Manuscript.images(Manuscript.read_part(body)):
		var d: Dictionary = (im as Dictionary).duplicate()
		var placed := String(d.get("placement", ""))
		if placed == "brief" or bool(d.get("brief", false)):
			continue                 # a spread's brief is its engineer's to make, in layers painted of their own
		if not bool(d.get("popup", false)) and not bool(d.get("sketch", false)) \
				and placed != Illustrations.COVER and placed != Illustrations.FLOOR:
			d["placement"] = Illustrations.SPREAD
		out.append(d)
	return out


# --- the pieces ------------------------------------------------------------------------

## The crease every piece of a spread leans along, its pages lying [param left] and [param right] (directions from the
## spine across each, perpendicular to it): a V-fold's, whose feet run back from the spine at [param fold_deg] to it -
## square to both feet, on the side the pages face. ZERO where the spread is closed and everything lies flat in it.
static func crease(left: Vector3, right: Vector3, fold_deg := FOLD) -> Vector3:
	var l := left.normalized()
	var r := right.normalized()
	if l.dot(r) > 0.995:
		return Vector3.ZERO
	var s := sin(deg_to_rad(fold_deg))
	var k := cos(deg_to_rad(fold_deg))
	var c := (l * s - Vector3(0.0, 0.0, k)).cross(r * s - Vector3(0.0, 0.0, k))
	if c.length() < 1e-4:
		return Vector3.ZERO
	var up := l.cross(Vector3(0.0, 0.0, 1.0)) + Vector3(0.0, 0.0, 1.0).cross(r)
	return (c if c.dot(up) >= 0.0 else -c).normalized()


## A piece standing on an open spread, as [param piece] says (`z`, `x`, `height`, `folds`, `turns`, `turn`, `at`) for a picture
## [param aspect] wide for each of its tall: `{feet, u, height}` - each crease's foot (x across, z toward the reader; page
## units), each crease's place across the picture, and the height it stands at: the one asked, or less where it would
## not otherwise stand inside the page, off the words below [param words_z], and fold flat inside the page - but for one a hand
## sized ([method sized_by_hand]), held only to where its feet stand: on the page, off the words.
static func footprint(piece: Dictionary, aspect: float, words_z: float) -> Dictionary:
	var folds: Array = (piece.get("folds", []) as Array).slice(0, MOST_PANELS - 1)
	var u := PackedFloat32Array([0.0])
	for f: Variant in folds:
		u.append(clampf(float(f), u[u.size() - 1], 1.0))
	u.append(1.0)
	var n := u.size() - 1
	var turns: Array = piece.get("turns", [])
	var at := clampi(int(piece.get("at", n / 2)), 0, n)
	# its shape at a height of 1, from the crease on the spine
	var shape := PackedVector2Array()
	shape.resize(n + 1)
	shape[at] = Vector2.ZERO
	# (its folds turned as one where a hand set it so: [constant PopupDesign.HAND] `turn`)
	var turned := float(piece.get("turn", 0.0))
	for i in range(at, n):
		var th := deg_to_rad((float(turns[i]) if i < turns.size() else 0.0) + turned)
		shape[i + 1] = shape[i] + Vector2(cos(th), -sin(th)) * (u[i + 1] - u[i]) * aspect
	for i in range(at - 1, -1, -1):
		var th := deg_to_rad((float(turns[i]) if i < turns.size() else 0.0) + turned)
		shape[i] = shape[i + 1] - Vector2(cos(th), -sin(th)) * (u[i + 1] - u[i]) * aspect
	var origin := Vector2(float(piece.get("x", 0.0)), float(piece.get("z", 0.0)))
	var h := maxf(float(piece.get("height", 0.4)), 0.02)
	var s := sin(deg_to_rad(FOLD))
	var k := cos(deg_to_rad(FOLD))
	# (sized by a hand, it stands as tall as its feet have page for: how it folds away is the hand's to judge)
	var folds_in := not sized_by_hand(piece)
	for p in shape:
		# standing: within reach, back of the words; folded (the crease lies in the page, falling forward and out): inside
		if absf(p.x) > 1e-5:
			h = minf(h, (REACH_X - absf(origin.x)) / absf(p.x)) if absf(origin.x) < REACH_X else h
		if p.y < -1e-5:
			h = minf(h, (origin.y - BACK_Z) / -p.y)
		elif p.y > 1e-5:
			h = minf(h, (words_z - origin.y) / p.y)
		if folds_in:
			h = minf(h, (SHUT_X - absf(origin.x)) / (absf(p.x) + k))
			h = minf(h, (SHUT_Z - origin.y) / (p.y + s) if p.y + s > 1e-5 else h)
	h = maxf(h, 0.02)
	var feet := PackedVector2Array()
	for p in shape:
		feet.append(origin + p * h)
	return {"feet": feet, "u": u, "height": h}


## The pieces of the scene on spread [param s] as they stand, before any page moves: `[{key, tex, feet, u, height, uv,
## whole}]`, the scenery first. The design's layers where it makes the scene ([method PopupDesign.layered]: each a picture of
## its own words), else the script's own marks (its scenery and its pop-ups, each a V where the design says nothing).
func _pieces_of(s: int) -> Array:
	var lay := pages.layout as PopupLayout
	var out: Array = []
	if lay == null or s < 0 or s >= lay.pieces.size():
		return out
	var scene: int = int(lay.scene_of[s]) if s < lay.scene_of.size() else -1
	var asked := PopupDesign.scene_of(_design, scene)
	var words_z: Variant = (PopupLayout.TEXT_TOP - 0.5) * BookKit.PAGE_H - 0.02
	var layered := PopupDesign.layered(asked)
	# the scenery: the design's own picture, else the script's
	var back_piece: Dictionary = asked.get("back") if asked.get("back") is Dictionary else {}
	var back_key := ""
	if layered:
		if not String(back_piece.get("picture", "")).is_empty():
			back_key = PopupDesign.key_of("back", String(back_piece["picture"]))
	elif not (lay.backs[s] as Dictionary).is_empty():
		back_key = String((lay.backs[s] as Dictionary)["key"])
	if not back_key.is_empty() and not bool(back_piece.get("hidden", false)):
		var piece: Dictionary = SCENERY.merged(back_piece, true)
		var tex := pages.pictures.texture_for(back_key, false)
		var want := maxf(float(piece.get("aspect", SCENERY["aspect"])), 0.3)
		var uv := Rect2(0.0, 0.0, 1.0, 1.0)
		var tsz := pages.pictures.size_of(back_key, drawing.ink)
		if tsz.x > 0.0:
			var ta := tsz.x / maxf(tsz.y, 1.0)
			if ta > want:
				uv = Rect2((1.0 - want / ta) * 0.5, 0.0, want / ta, 1.0)
			else:
				var f := ta / want
				uv = Rect2(0.0, (1.0 - f) * 0.65, 1.0, f)
		out.append(footprint(piece, want, words_z).merged({"key": back_key, "tex": tex if tex != null else _blank, "uv": uv,
			"whole": true}))
	# the cut-outs, farthest back first
	var designed: Array = asked.get("pieces", []) if asked.get("pieces") is Array else []
	var list: Array = []
	if layered:
		for p: Variant in designed.slice(0, PopupDesign.MOST):
			if p is Dictionary and not String((p as Dictionary).get("picture", "")).is_empty():
				list.append({"key": PopupDesign.key_of("piece", String(p["picture"])), "piece": p})
	else:
		for i in (lay.pieces[s] as Array).size():
			list.append({"key": String(((lay.pieces[s] as Array)[i] as Dictionary)["key"]),
				"piece": designed[i] if i < designed.size() and designed[i] is Dictionary else {}})
	# each cut-out as tall as what it shows at its depth, the spread shrunk together where one would not stand in the page
	var keys := PackedStringArray()
	var stand: Array = []
	var asks := PackedFloat32Array()
	var aspects := PackedFloat32Array()
	for i in list.size():
		var key := String((list[i] as Dictionary)["key"])
		var isz := pages.pictures.size_of(key, drawing.ink)
		var aspect := isz.x / maxf(isz.y, 1.0) if isz.x > 0.0 else PopupDesign.SHAPE
		var piece: Dictionary = (list[i] as Dictionary)["piece"]
		if bool(piece.get("hidden", false)):
			continue
		var ask := PopupDesign.asked_height(_design, asked, piece) if layered and piece.has("z") else -1.0
		if ask > 0.0:
			piece = V.merged(piece, true).merged({"height": ask}, true)
		elif not piece.has("z") or not piece.has("height"):
			piece = V.merged(slot(i, list.size(), aspect)).merged(piece, true)
		keys.append(key)
		stand.append(piece)
		asks.append(shared_ask(piece, ask))
		aspects.append(aspect)
	var heights := stood_heights(stand, asks, aspects, words_z)
	for i in stand.size():
		var piece: Dictionary = stand[i]
		if heights[i] > 0.0:
			piece["height"] = heights[i]
		var tex := pages.pictures.texture_for(keys[i], false)
		out.append(footprint(piece, aspects[i], words_z).merged({"key": keys[i], "tex": tex if tex != null else _blank,
			"uv": Rect2(0.0, 0.0, 1.0, 1.0), "whole": false}))
	return out


## Whether a person set how large [param piece] is (its `hand`'s `size`, a scenery's `height`: [constant PopupDesign.HAND]).
static func sized_by_hand(piece: Dictionary) -> bool:
	var hand: Variant = piece.get("hand")
	return hand is Dictionary and ((hand as Dictionary).has("size") or (hand as Dictionary).has("height"))


## What cut-out [param piece], asking to stand [param ask] tall, asks of the spread's shared fit ([method stood_heights]): its
## ask, or -1 where a person placed or sized it by hand ([constant PopupDesign.HAND]) - it then stands by itself, held to its
## own place ([method footprint]), and never shrinks the rest. Pure.
static func shared_ask(piece: Dictionary, ask: float) -> float:
	return -1.0 if piece.get("hand") is Dictionary else ask


## How tall each of a spread's cut-outs [param pieces] stands where it asks a height of its own size ([param asks], -1 for none;
## [param aspects] their pictures' shapes): all of them as asked, shrunk together - by the most any one must shrink to stand
## inside the page, off the words below [param words_z] and fold flat ([method footprint]) - so their sizes keep to each other.
## -1 where one asks none. Pure.
static func stood_heights(pieces: Array, asks: PackedFloat32Array, aspects: PackedFloat32Array, words_z: float) \
		-> PackedFloat32Array:
	var fit := 1.0
	for i in pieces.size():
		if asks[i] > 0.0:
			var asked: Dictionary = (pieces[i] as Dictionary).merged({"height": asks[i]}, true)
			fit = minf(fit, float(footprint(asked, aspects[i], words_z)["height"]) / asks[i])
	var out := PackedFloat32Array()
	for a in asks:
		out.append(a * fit if a > 0.0 else -1.0)
	return out


## Where cut-out [param i] of [param n] stands when nothing says: `{z, height}`, the farthest back tallest and the nearest
## smallest, spread evenly between the scenery and the words, a V's halves narrower toward the front, for a picture
## [param aspect] wide for each of its tall.
static func slot(i: int, n: int, aspect: float) -> Dictionary:
	if SLOTS.has(n):
		var sl: Array = SLOTS[n][i]
		return {"z": sl[0], "height": minf(float(sl[1]), 2.0 * float(sl[2]) / maxf(aspect, 0.1))}
	var k := float(i) / float(maxi(n - 1, 1))
	var w := lerpf(0.62, 0.34, k)
	return {"z": lerpf(-0.24, 0.15, k), "height": minf(lerpf(0.44, 0.24, k), 2.0 * w / maxf(aspect, 0.1))}


## A designed floor under the scene on page [param pg]'s spread, printed across its band before its words, and the book's paper
## over it: the paper's shade toward the spine lies on the floor as on the white page beside it, so the floor's foot fades into
## the same paper all the way into the gutter.
func book_draw_paper(ci: CanvasItem, pg: Dictionary) -> void:
	var page := _page_of(pg)
	var band := Rect2(0.0, 0.0, PopupLayout.PAGE.x, PopupLayout.PAGE.y * PopupLayout.TEXT_TOP - PopupLayout.ART_GAP)
	var key := _floor_key(page)
	if not key.is_empty():
		drawn.call(&"_draw_image", ci, {"rect": band, "key": key, "prompt": "", "span": int(pg["side"]),
			"place": _floor_place(page)})
	drawn.call(&"_draw_paper_own", ci, pg)
	if not key.is_empty():
		return
	# a spread its engineer has not made yet: its brief, faint, across the band of its left page
	var brief := _unmade_brief(page)
	if not brief.is_empty() and int(pg["side"]) == 0:
		ci.draw_multiline_string(pages.layout.face(1), band.position + Vector2(140.0, band.size.y * 0.38), brief,
			HORIZONTAL_ALIGNMENT_CENTER, band.size.x - 180.0, 26, 7, Color(drawing.ink, 0.32))


## The page [param pg] is, by its place in the layout.
func _page_of(pg: Dictionary) -> int:
	return pages.layout.pages.find(pg) if pages.layout != null else -1


## The designed floor's picture under page [param page]'s spread, "" for none.
func _floor_key(page: int) -> String:
	var lay := pages.layout as PopupLayout
	if lay == null or page < 0:
		return ""
	var s := page / 2
	var scene: int = int(lay.scene_of[s]) if s < lay.scene_of.size() else -1
	var floor: Variant = PopupDesign.scene_of(_design, scene).get("floor")
	if not (floor is Dictionary) or String((floor as Dictionary).get("picture", "")).is_empty():
		return ""
	return PopupDesign.key_of("floor", String(floor["picture"]))


## Which part of the designed floor's picture page [param page]'s spread shows: how far across and down what its size leaves
## over (-1 to 1 each), and how large it is printed (1 covers the pages) - [constant PopupDesign.HAND] `floor`.
func _floor_place(page: int) -> Vector3:
	var lay := pages.layout as PopupLayout
	if lay == null or page < 0:
		return Vector3(0.0, 0.0, 1.0)
	var s := page / 2
	var floor: Variant = PopupDesign.scene_of(_design, int(lay.scene_of[s]) if s < lay.scene_of.size() else -1).get("floor")
	if not (floor is Dictionary):
		return Vector3(0.0, 0.0, 1.0)
	var f := floor as Dictionary
	return Vector3(clampf(float(f.get("x", 0.0)), -1.0, 1.0), clampf(float(f.get("z", 0.0)), -1.0, 1.0),
		clampf(float(f.get("size", 1.0)), 1.0, 3.0))


## The script's brief for page [param page]'s spread while the design makes nothing of it, "" otherwise.
func _unmade_brief(page: int) -> String:
	var lay := pages.layout as PopupLayout
	if lay == null or page < 0 or page / 2 >= lay.briefs.size():
		return ""
	var s := page / 2
	var scene: int = int(lay.scene_of[s]) if s < lay.scene_of.size() else -1
	return "" if PopupDesign.layered(PopupDesign.scene_of(_design, scene)) else String(lay.briefs[s])


## A page redraws when its designed floor's picture changes, lands or is placed anew, or its spread is made.
func book_page_state(page: int) -> String:
	var key := _floor_key(page)
	return "%s|%d|%s|%s" % [key, 0 if key.is_empty() or pages.pictures.texture_for(key, false) == null else 1,
		_unmade_brief(page).left(12), "" if key.is_empty() else str(_floor_place(page))]


func book_place_leaves() -> void:
	bound.call(&"_place_leaves_own")
	_sink_blocks()
	_place_pieces()


## Where a board starts to lie flat past the gutter's dip, and how far under it the page blocks sit: a flat board
## lies exactly on its block's top (the book's swell keeps its pages off it), so the block stops short of the dip and
## sits a hair lower, or the two fight for the same surface.
const BLOCK_FROM := 0.32
const BLOCK_SINK := 0.004

func _sink_blocks() -> void:
	var inner := BLOCK_FROM
	var outer := 0.9925
	var full: Variant = 0.985 - BookKit.STACK_GAP
	for st: Variant in [[book.stack_l, -1.0], [book.stack_r, 1.0]]:
		var m: Node3D = st[0]
		m.scale.x = (outer - inner) / full
		m.position.x = float(st[1]) * (inner + outer) * 0.5
		m.position.y -= BLOCK_SINK


## Stand every piece of the spreads in shot on its pages as they lie this frame: the open spread (its right page the
## turning leaf while one turns), and the spread a turn is going to (its left page the leaf's back).
func _place_pieces() -> void:
	for m: Variant in _pool:
		(m as MeshInstance3D).visible = false
	if pages.layout == null:
		return
	var turning := book.turn_t >= 0.0
	var k := book.turn_k
	var a: Variant = PI * k
	var yl := book.stack_depth.x
	var yr := book.stack_depth.z
	var piv := book.pivot.transform
	var left: Variant = piv.basis * Vector3(-1.0, 0.0, 0.0)
	var left_at: Variant = piv * Vector3(0.0, yl, 0.0)
	var leaf := Vector3(cos(a), sin(a), 0.0)
	var leaf_at := Vector3(0.0, lerpf(yr, yl, k) + 0.003, 0.0)
	var flat := Vector3(1.0, 0.0, 0.0)
	var flat_at := Vector3(0.0, yr, 0.0)
	# (each page's paper comes down to the spine's height there, as the book's leaves roll into the binding: the left with its
	# half)
	var spine: float = bound.call(&"spine_height")
	var left_dip: Variant = piv.basis * Vector3(0.0, spine - yl, 0.0)
	var leaf_dip := Vector3(0.0, spine - leaf_at.y, 0.0)
	var flat_dip := Vector3(0.0, spine - yr, 0.0)
	var views := [[book.spread, left, left_at, leaf if turning else flat, leaf_at if turning else flat_at,
		left_dip, leaf_dip if turning else flat_dip]]
	if turning:
		views.append([book.turn_to, leaf, leaf_at, flat, flat_at, leaf_dip, flat_dip])
	if book.spread != _warmed:
		# the next scene's pictures read ahead, so it stands painted as the leaf opens it
		_warmed = book.spread
		_pieces_of(book.spread + 1)
	var shown: Array = []
	var used := 0
	for view: Variant in views:
		var c := crease(view[1], view[3])
		if c == Vector3.ZERO:
			continue
		for pc: Variant in _pieces_of(int(view[0])):
			if used >= _pool.size():
				break
			var m: MeshInstance3D = _pool[used]
			used += 1
			_stand(m, pc, c, view)
			shown.append("%d:%s" % [int(view[0]), String(pc["key"]).substr(0, 6)])
	_shown = ",".join(shown)


## Piece [param pc] stood by mesh [param m] along crease [param c], on the pages of [param view].
func _stand(m: MeshInstance3D, pc: Dictionary, c: Vector3, view: Array) -> void:
	var u: PackedFloat32Array = pc["u"]
	var key := str(u)
	if not _meshes.has(key):
		_meshes[key] = _panel_mesh(u)
	m.mesh = _meshes[key]
	var feet := PackedVector3Array()
	for p in (pc["feet"] as PackedVector2Array):
		feet.append(Vector3(absf(p.x), p.y, -1.0 if p.x < -1e-5 else 1.0))
	while feet.size() < 12:
		feet.append(Vector3.ZERO)
	var mat := m.material_override as ShaderMaterial
	var uv: Rect2 = pc["uv"]
	mat.set_shader_parameter("tex", pc["tex"])
	mat.set_shader_parameter("uv_rect", Vector4(uv.position.x, uv.position.y, uv.end.x, uv.end.y))
	mat.set_shader_parameter("foot", feet)
	mat.set_shader_parameter("page_l", (view[1] as Vector3).normalized())
	mat.set_shader_parameter("org_l", view[2])
	mat.set_shader_parameter("page_r", (view[3] as Vector3).normalized())
	mat.set_shader_parameter("org_r", view[4])
	mat.set_shader_parameter("dip_l", view[5])
	mat.set_shader_parameter("dip_r", view[6])
	mat.set_shader_parameter("crease", c)
	mat.set_shader_parameter("height", pc["height"])
	mat.set_shader_parameter("whole", 1.0 if bool(pc["whole"]) else 0.0)
	m.visible = true


## A piece of [param u]'s creases as quads, one a panel, each vertex told its crease and its panel's other (UV2).
static func _panel_mesh(u: PackedFloat32Array) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in u.size() - 1:
		var b := v.size()
		for c: Variant in [[i, i + 1, 0.0], [i + 1, i, 0.0], [i, i + 1, 1.0], [i + 1, i, 1.0]]:
			var at := int(c[0])
			v.append(Vector3(u[at], 1.0 - float(c[2]), 0.0))
			uv.append(Vector2(u[at], float(c[2])))
			uv2.append(Vector2(float(c[0]), float(c[1])))
		idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	arrays[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return am


## What stands on spread [param s] lying open, for its reading camera ([BookKit.Standing]): the top edge of each panel of every
## piece of its scene, the scenery's included, at the height it stands, and how far its desk reaches. Made again only as the
## design, the layout, the desk or a picture changes (a picture's shape sets its piece's width and height), never a frame.
func book_standing(s: int) -> BookKit.Standing:
	var lay := pages.layout
	if lay != _standing_layout or pages.pictures.textures.size() != _standing_pics:
		_standing.clear()
		_standing_layout = lay
	var held: Variant = _standing.get(s)
	if held is BookKit.Standing:
		return held
	var st := BookKit.Standing.new()
	for pc: Variant in _pieces_of(s):
		var h := float(pc["height"])
		var feet: PackedVector2Array = pc["feet"]
		for i in feet.size() - 1:
			st.edges.append(Vector3(feet[i].x, h, feet[i].y))
			st.edges.append(Vector3(feet[i + 1].x, h, feet[i + 1].y))
		st.tallest = maxf(st.tallest, h)
	st.desk_reach = _desk_reach()
	_standing[s] = st
	# (a picture first loaded for it counts: what it stands by now)
	_standing_pics = pages.pictures.textures.size()
	return st


## How far behind the spine the desk's top reaches (the book's units), less its eased edge: INF until the desk is dressed.
func _desk_reach() -> float:
	if _desk.look.is_empty():
		return INF
	var top: Dictionary = _desk.look["top"] if _desk.look.get("top") is Dictionary else Tables.DEFAULT_TOP
	var size: Array = top.get("size", Tables.DEFAULT_TOP["size"])
	return (float(size[1]) * 0.005 + Tables.ORIGIN.y - DESK_EDGE) / BOOK_M


## How much of the desk's back edge is not flat top (meters): its easing, and a hair.
const DESK_EDGE := 0.02


# --- the desk ---------------------------------------------------------------------------

func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if _desk.look.is_empty():
		# (a desk of its own until a document says otherwise)
		_dress_desk({}, Surroundings.sanitize({}), "")
		if not _desk.look.is_empty():
			_standing.clear()        # what stands is told how far its desk reaches
	_desk.light.tick(maxf(format.feed.show_time(), 0.0))


## What the document says of the book and its desk, taken as it changes ([method FormatPart.took_document]): the note's design
## (its cover's picture set in the book's, [method BoundBookPart.fit_cover]), the Format card's desk rows, the Environment card's
## block and the title the desk's number falls back on.
func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not _desk.look.is_empty() and not (changed.has("popup") or changed.has("format") or changed.has("environment")
			or changed.has("title") or changed.has("parts")):
		return
	# (a design written before sizes is read as one of them, [method PopupDesign.migrated]; what a person set of a layer by hand
	# laid over it, [method PopupDesign.by_hand])
	_design = PopupDesign.by_hand(PopupDesign.migrated(doc["popup"])) if doc.get("popup") is Dictionary else {}
	# every layer the design stands read on a worker now, before its spread is shown
	pages.pictures.warm(PopupDesign.pictures_of(_design).map(func(im: Dictionary) -> String: return String(im["key"])))
	_standing.clear()
	var cover := PopupDesign.cover_of(_design)
	bound.call(&"fit_cover", float(cover.get("scale", 1.0)), Vector2(float(cover.get("x", 0.0)), float(cover.get("y", 0.0))),
		PopupDesign.cover_key(cover))
	var rows: Dictionary = doc.get("format", {}) if doc.get("format") is Dictionary else {}
	# (the desk's own rows over it, [DeskLookPart])
	var lk := format.part_by("desk_look")
	if lk != null:
		rows = lk.call(&"rows_over", rows)
	_dress_desk(rows, Surroundings.sanitize(Format.environment_of(format, doc)), String(doc.get("title", "")))


## The desk's number: the rows' (`seed`), else the note's own, from its title ([method DeskDress.number]).
static func desk_seed(rows: Dictionary, title: String) -> int:
	return DeskDress.number(rows, title, "popup desk")


## The desk dressed as [param rows] (the Format card's desk rows) and [param env] (the Environment card) say ([DeskDress]): its
## top and what lies on it - nothing under the open book, its set's `clear` - its lamp, candles and room light.
func _dress_desk(rows: Dictionary, env: Dictionary, title: String) -> void:
	if book.root3 == null:
		return
	_desk.lit_by(book.lamp, book.fill)
	_desk.dress(format, rows, env, desk_seed(rows, title))


## The desk's set has stood ([SetPart]): its room light and candles lit ([DeskDress]).
func set_stood(stood: Dictionary) -> void:
	_desk.stood(stood, book.root3)


## What the book's desk hands its EnvironmentPart ([DeskDress]): the wide view and its lens as they are now.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	return _desk.environment_inputs(_wide_camera() if not _desk.look.is_empty() else Transform3D(), book.cam.fov)


## The desk's own lights as the environment tunes them: the lamp and each kind of candle.
func environment_tune() -> void:
	_desk.shine()


## Where the wide view's camera stands, in the world.
func _wide_camera() -> Transform3D:
	var w: Dictionary = format.asked("framing_wide", [], {})
	var p := deg_to_rad(float(w["pitch"]))
	var aim := book.node.position + (w["aim"] as Vector3) * BOOK_M
	var at := aim + Vector3(0.0, sin(p), cos(p)) * float(w["dist"]) * BOOK_M
	return Transform3D(Basis.IDENTITY, at).looking_at(aim, Vector3.UP)


## The desk's candles burn as long as the book is in the world: a show stopped and played again keeps the same desk, and nothing
## dresses it again while nothing about it changed.
func _exit_tree() -> void:
	_desk.light.release()


# --- the opening and the close ---------------------------------------------------------------

## Open (1) or shut (0): the cover held, then opening while the voice rests before its first word, and shutting again at
## the end.
func book_open_now() -> float:
	return _opening() * (1.0 - _closing())


## How far the cover has opened: over [constant OPENING] from [method book_opens_at]; the title is never read.
func _opening() -> float:
	return opened_at(format.feed.show_time(), book_opens_at(), OPENING)


## When the closed cover starts to open (show time): [constant OPEN_DONE] and [constant OPENING] before the story's first word as
## the take times it, which the walk rests until the intro hold is over; before the words are known, as the intro hold ends. What
## the camera's entrance sweeps across. A reading begun part way (a scrub) finds the book open where the story is: long before
## its first frame, the cover and the entrance both behind it.
func book_opens_at() -> float:
	if pages.started_part_way():
		return -OPENED_LONG_AGO
	if pages.subs != null and is_instance_valid(pages.subs) and pages.lay_t0.has(0):
		return float(pages.lay_t0[0]) + _sub_offset() - OPEN_DONE - OPENING
	return format.feed.lead()


## How far the book has closed again (0 until the end): over [method close_time] from [method _close_start].
func _closing() -> float:
	var length := format.feed.show_length()
	if length <= 0.0:
		return 0.0
	var start := _close_start()
	return opened_at(format.feed.show_time(), start, close_time(length, start))


## Read through, the book is closed over its back: the back board brought over, the cover it opened by face down.
func book_shut_back() -> bool:
	return format.feed.show_length() > 0.0 and format.feed.show_time() >= _close_start()


## When the book starts to close: in the outro hold, never before the last word has been said. Show time.
func _close_start() -> float:
	var done := -INF
	var t1 := pages.heard().t1
	if not t1.is_empty():
		done = t1[t1.size() - 1] + _sub_offset()
	return close_start(format.feed.show_length(), done, format.feed.tail())


## The words' clock against the show's: what to add to a word's time to have it in show time.
func _sub_offset() -> float:
	return format.feed.show_time() - heard_now(pages.subs, 0.0)


## Smoothly from 0 to 1 over [param over] seconds from [param start], at [param t]. Pure, for a test.
static func opened_at(t: float, start: float, over: float) -> float:
	return smoothstep(0.0, 1.0, clampf((t - start) / maxf(over, 0.01), 0.0, 1.0))


## When the book of a show [param length] long starts to close, the last word ending at [param done]: as its last [param outro]
## seconds begin - sooner where they are too few for the whole close before the show fades out - and never before the last
## word. Pure.
static func close_start(length: float, done: float, outro: float) -> float:
	return maxf(minf(length - outro, length - END_FADE - SHUT_HOLD - CLOSING), done + CLOSE_AFTER)


## How long the book of a show [param length] long takes to close from [param start]: [constant CLOSING], less where the show
## would fade out before it is shut, never less than [constant CLOSING_LEAST]. Pure.
static func close_time(length: float, start: float) -> float:
	return clampf(length - END_FADE - SHUT_HOLD - start, CLOSING_LEAST, CLOSING)


## How long after the last word the cover may start to close (s).
const CLOSE_AFTER := 0.6


## Lit until the book is shut, then out over the last [constant END_FADE] seconds (the Director's fade would dim the whole
## outro, the close with it).
func book_fade_out(bookend: float) -> float:
	var slen: Variant = format.feed.show_length()
	if slen <= 0.0:
		return bookend
	return clampf((slen - format.feed.show_time()) / END_FADE, 0.0, 1.0)


## The leaf turns early in the voice's rest for it, so the next scene has stood up before its first word.
func book_turn_lead() -> float:
	return TURN_EARLY


# --- the book's hooks ------------------------------------------------------------------

## Whether the open spread has nothing standing on it (the sources at the back): its camera then looks from above, as the
## novel sees its pages (data/formats/popup.json's `bare_view`); else from low in front, into the pop-up (its `wide_*`).
func book_spread_bare() -> bool:
	var lay := pages.layout as PopupLayout
	var s := book.spread
	return lay != null and s < lay.pieces.size() and (lay.pieces[s] as Array).is_empty() \
		and (lay.backs[s] as Dictionary).is_empty() and book.turn_t < 0.0


## Once the last word read has been said, the leaf turns to the sources at the back, and stays there - unless the
## cover would close before they could be seen.
func book_spread_wanted(want: int) -> int:
	var lay := pages.layout as PopupLayout
	if lay == null or lay.back_from < 0:
		return want
	if book.spread >= lay.back_from:
		return book.spread
	if want < lay.back_from - 1 or pages.subs == null or not is_instance_valid(pages.subs):
		return want
	var left := _close_start() - format.feed.show_time()
	if format.feed.show_length() > 0.0 and left < float(bound.call(&"turn_secs", book.spread)) + SOURCES_LEAST:
		return want
	var last := -1
	for li: Variant in pages.lay_t:
		last = maxi(last, int(li))
	var first_back := lay.words.size()
	var bp: Array = (lay.pages[lay.back_from * 2] as Dictionary)["words"]
	if not bp.is_empty():
		first_back = int(bp[0])
	if last < 0 or last < first_back - 4 or heard_now(pages.subs, 0.0) < float(pages.lay_t[last]) + BACK_AFTER:
		return want
	return lay.back_from


## A floor printed across the spread under its pieces: the picture covers both pages' band, cropped evenly - or to the part
## its `place` says ([method _floor_place]), never short of the band - each page drawing its half; it fades into the paper
## above the words. Any other picture is the book's.
func book_draw_image(ci: CanvasItem, im: Dictionary) -> void:
	if not im.has("span"):
		drawn.call(&"_draw_image_own", ci, im)
		return
	var rect: Rect2 = im["rect"]
	var span := int(im["span"])
	var tex := pages.pictures.texture_for(String(im["key"]), false)
	if tex == null:
		ci.draw_rect(rect, Color(drawing.ink, 0.03))
		return
	var ts := Vector2(tex.get_size())
	var want := rect.size.x * 2.0 / rect.size.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > want:
		var w := ts.y * want
		src = Rect2((ts.x - w) * 0.5, 0.0, w, ts.y)
	else:
		var h := ts.x / want
		src = Rect2(0.0, (ts.y - h) * 0.5, ts.x, h)
	var place: Vector3 = im.get("place", Vector3(0.0, 0.0, 1.0))
	var part := src.size / maxf(place.z, 1.0)
	src = Rect2((ts - part) * 0.5 + (ts - part) * 0.5 * Vector2(place.x, place.y), part)
	var half := Rect2(src.position.x + src.size.x * 0.5 * float(span), src.position.y, src.size.x * 0.5, src.size.y)
	ci.draw_texture_rect_region(tex, rect, half)
	# its foot fading into the paper above the words: one gradient, each strip's corners colored where the eased fade is there, so
	# the paper comes up smoothly with no bands to show
	for i in FLOOR_FADE_STRIPS:
		var a := float(i) / float(FLOOR_FADE_STRIPS)
		var b := float(i + 1) / float(FLOOR_FADE_STRIPS)
		var ya := rect.end.y - FLOOR_FADE + FLOOR_FADE * a
		var yb := rect.end.y - FLOOR_FADE + FLOOR_FADE * b
		var ca := Color(drawing.paper, smoothstep(0.0, 1.0, a))
		var cb := Color(drawing.paper, smoothstep(0.0, 1.0, b))
		ci.draw_polygon(PackedVector2Array([Vector2(rect.position.x, ya), Vector2(rect.end.x, ya), Vector2(rect.end.x, yb),
			Vector2(rect.position.x, yb)]), PackedColorArray([ca, ca, cb, cb]))


func book_debug_more() -> String:
	return " pieces [%s]" % _shown


# --- the voice's rests --------------------------------------------------------------------------------

## Seconds the voice rests before its first word, past the intro hold the closed cover is held through (the cover opened and
## settled: [constant PopupPart.OPENING], [constant PopupPart.OPEN_DONE]), and at each later scene.
const OPEN_REST := OPENING + OPEN_DONE
const TURN_REST := 5.8



## [param text] with a rest before the first word of each scene: [constant OPEN_REST] at the first, [constant TURN_REST] at
## every later one. A rest sits on the word it comes before (a passage of nothing but a rest is no rest: [method
## ReadingPlan.passages]). A cover's mark opens nothing.
static func rested(text: String) -> String:
	var body := Manuscript.strip_frontmatter(text)
	var head := text.substr(0, text.length() - body.length())
	var cuts: Array = []
	var last := -1
	for m in Manuscript._rx(Manuscript.IMAGE).search_all(body):
		if m.get_string(2) == "cover":
			continue
		var at := m.get_start()
		if last >= 0 and Manuscript._rx(Manuscript.COMMENT).sub(body.substr(last, at - last), "", true).strip_edges().is_empty():
			continue                 # another picture of the same scene
		cuts.append([_first_word(body, at), OPEN_REST if last < 0 else TURN_REST])
		last = at
	if cuts.is_empty():
		cuts.append([_first_word(body, 0), OPEN_REST])
	for i in range(cuts.size() - 1, -1, -1):
		var at := int(cuts[i][0])
		if at < 0:
			continue
		body = body.substr(0, at) + "<!-- hesitation: %s --> " % str(cuts[i][1]) + body.substr(at)
	return head + body


## Where the first word at or after [param from] in [param body] begins, past blank space, every mark and a heading's
## hashes; -1 for none.
static func _first_word(body: String, from: int) -> int:
	var i := from
	var comment := Manuscript._rx(Manuscript.COMMENT)
	while i < body.length():
		var ch := body[i]
		if ch == " " or ch == "\t" or ch == "\n" or ch == "\r":
			i += 1
			continue
		if body.substr(i, 4) == "<!--":
			var m := comment.search(body, i)
			if m == null or m.get_start() != i:
				return i
			i = m.get_end()
			continue
		if ch == "#":
			while i < body.length() and (body[i] == "#" or body[i] == " "):
				i += 1
			return i
		return i
	return -1

## What the voice reads of a pop-up book ([FormatWalk] asks): the note's words with the book's rests in them ([method rested]) -
## one before the first word while the cover opens and the first scene stands up, one at each later scene while the camera pulls
## out to the spread, the leaf turns and the next scene stands.
static func voiced(_key: String, body: String, _doc: Dictionary = {}) -> String:
	return rested(body)


## Whether the voice reads the note's title: never, it is the cover's.
static func reads_title(_key: String) -> bool:
	return false
