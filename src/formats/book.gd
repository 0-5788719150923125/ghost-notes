extends FormatPart
class_name BookPart

## BookPart - the reading as a printed novel, open on a desk, with the words lit as they are spoken: a part of its format's
## definition (data/formats/book.json), the notebook's and the pop-up book's beside it.
##
## Where the comic draws scenes onto pages, this draws the text: the chapter is typeset once into real
## pages ([BookLayout]) and the narration is followed across them by a soft swash under the word being
## said. It replaces the karaoke line ([method bind_captions] answers true and main hides the overlay).
##
## No scenes: the Director still keeps its schedule, but a cut hands over to the hidden placeholder its world part
## stands ([WorldPart]), so nothing is built and nothing draws.
##
## Real 3D: the stage SubViewport has a world of its own, the definition's [WorldPart] (its root, environment and eye, the lens
## long: a wide one stood close makes every downstroke converge on one vanishing point, so roman type leans like italics toward
## the frame's edges), so the book is geometry in it: a lamp, a desk, a cloth cover, two page stacks and three leaves (the left
## page, the right page, and the one being turned), each leaf a subdivided plane bent by `LEAF_SHADER` into the gutter curve and,
## while turning, rolled over the spine with a curl. Each visible page is a SubViewport drawn by [BookPart.PageCanvas], redrawn
## only when what is printed or lit on it changes. Four page targets cover the worst case, a turn (old left, old right, new left
## and new right all in shot).
##
## A cover painted for the chapter (`<!-- image (cover): -->`, [member BookLayout.cover]) is laid on the front board, its
## title, subtitle and author set over it by [method draw_cover] - never painted - in place of the gilt on cloth.
##
## How it is seen is its camera's, the part beside it ([BookCameraPart]).

# What it reads of the format it is a part of ([Format]): the show it is handed, the world it stands in, the reading's clock and
# where things are - asked of the format, never held.
var feed: ShowFeed:
	get:
		return format.feed if format != null else _own_feed
	set(v):
		if format != null:
			format.feed = v
		else:
			_own_feed = v
var _own_feed: ShowFeed = ShowFeed.playing()
var world_env: Environment:
	get:
		return format.world_env if format != null else null
var world_root: Node3D:
	get:
		return format.world_root if format != null else null
var world_camera: Camera3D:
	get:
		return format.world_camera if format != null else null


## The part that answers book question [param q] (a notebook's, a pop-up book's: its method of that name), null where none does
## and the book's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


## This book, for a part that answers its questions ([method _answer]) and reads what it has laid out.
func the_book() -> Object:
	return self


func now() -> float:
	return format.now() if format != null else 0.0


func where(role: String) -> Vector3:
	return format.where(role) if format != null else Vector3.ZERO


func asked(what: String, args: Array = [], fallback: Variant = null) -> Variant:
	return format.asked(what, args, fallback) if format != null else fallback


func camera_follow() -> Dictionary:
	return format.camera_follow() if format != null else {}


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs) if format != null else true


func doc_forget() -> void:
	if format != null:
		format.doc_forget()


## How the book is turned - its settings, a definition's to set ([FormatPart]; how it is seen is [BookCameraPart]'s).
const FIELDS := {
	"boards": {"label": "Boards", "type": "bool", "default": false,
		"blurb": "Whether its pages are boards, which turn flat: no curl over the spine, no swell off it."},
}


const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D front : source_color, filter_linear, repeat_disable;
uniform sampler2D back : source_color, filter_linear, repeat_disable;
uniform float side = 1.0;
uniform float angle = 0.0;
uniform float curl = 0.0;
uniform float lift = 0.05;
uniform float base_y = 0.0;
// Where every leaf meets the spine. A leaf rises from here to its own stack (base_y) across the
// gutter, so both pages dip into ONE gutter however unevenly the book is read - see _place_leaves.
uniform float spine_y = 0.0;
uniform float page_h = 1.5;
uniform float has_back = 0.0;
// The texture's transparent margin past the page's outer and top/bottom edges, in page widths
// (see BookPart._page_pad). 0 in a book, so the leaf is exactly the page.
uniform float ext = 0.0;
// ...and past its top (far) and bottom (near) edges, in page widths.
uniform float ext_top = 0.0;
uniform float ext_bot = 0.0;

// The leaf's center line, arc length s from the spine, as (across, up): it leaves the spine
// at `angle` and bends by `curl` along its width, then the gutter swell is added along its
// own normal so a resting page still rises out of the spine.
vec2 profile(float s) {
	float th0 = angle;
	vec2 p;
	if (abs(curl) < 1e-4) {
		p = vec2(s * cos(th0), s * sin(th0));
	} else {
		float th = th0 - curl * s;
		p = vec2((sin(th0) - sin(th)) / curl, (cos(th) - cos(th0)) / curl);
	}
	float th_s = th0 - curl * s;
	vec2 n = vec2(-sin(th_s), cos(th_s));
	float h = lift * (1.0 - exp(-s * 7.0)) - lift * 0.3 * s;
	return p + n * h;
}

void vertex() {
	float s = (side > 0.0 ? UV.x : 1.0 - UV.x) * (1.0 + ext);
	vec2 p = profile(s);
	vec2 q = profile(s + 0.01);
	vec2 t = normalize(q - p);
	float z = mix(-(page_h * 0.5 + ext_top), page_h * 0.5 + ext_bot, UV.y);
	// Both leaves reach a hair past the spine, so no crack ever opens between them for the
	// cloth to show through. ALONG THE LEAF'S OWN DIRECTION at the spine, not along world x:
	// a turning leaf that has swung over is flipped, and a world-x overlap put its landed
	// text 0.012 to the side of the flat page that takes over from it - the text jumped as
	// every turn finished.
	float rise = mix(spine_y, base_y, 1.0 - exp(-s * 9.0));
	VERTEX = vec3((p.x - 0.006 * cos(angle)) * side, p.y - 0.006 * sin(angle) + rise, z);
	vec3 tan3 = vec3(t.x * side, t.y, 0.0);
	vec3 nrm = normalize(cross(vec3(0.0, 0.0, 1.0), tan3));
	if (side < 0.0) nrm = -nrm;
	NORMAL = nrm;
}

// A small box filter over the pixel's footprint. Page targets have no mipmaps, and printed
// text minified without them shimmers as the camera drifts; five taps spread over the
// footprint are what a mip level would have averaged.
vec4 tap(sampler2D tex, vec2 uv) {
	vec2 dx = dFdx(uv) * 0.38;
	vec2 dy = dFdy(uv) * 0.38;
	vec4 c = texture(tex, uv) * 2.0;
	c += texture(tex, uv + dx + dy);
	c += texture(tex, uv + dx - dy);
	c += texture(tex, uv - dx + dy);
	c += texture(tex, uv - dx - dy);
	return c / 6.0;
}

void fragment() {
	bool up = FRONT_FACING;
	if (side < 0.0) up = !up;
	vec4 col;
	if (up || has_back < 0.5) {
		col = tap(front, UV);
	} else {
		col = tap(back, vec2(1.0 - UV.x, UV.y));
	}
	ALBEDO = col.rgb;
	// The margin is empty except where something hangs off the page - a clip.
	ALPHA = col.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
"""

var _subs = null                 # the Subtitles node: words, clock and the eased cursor
var _layout: BookLayout = null
var _source := ""                # what the layout was built from
var _title := ""                 # ...and the chapter title it was built with
var _rev := -1                   # Illustrations.revision it was built against
var _fallback_n := -1            # word count a caption-only layout was built from
var _textures := {}              # path -> Texture2D

var _vps: Array = []             # 4 page SubViewports
var _canvases: Array = []
var _slot_page := [-1, -1, -1, -1]
var _slot_state := ["", "", "", ""]

var _spread := 0                 # the spread lying open
var _turn_t := -1.0              # >= 0 while a leaf is turning
var _turn_to := 0

var _map: Array = []             # subtitle word index -> layout word index (or -1)
var _match := WordMatch.new()         # where the voice's words are matched to on the page (its cursor, a split word's rest)
var _norms := PackedStringArray()     # every printed word, normalized, for the layout [member _norms_of]
var _norms_of: Object = null
var _map_src_n := 0
var _lay_t := {}                 # layout word -> when it finished being spoken (show time)
var _lay_t0 := {}                # ...and when it began
var _char0 := PackedInt32Array() # layout word -> its first character's index in the text
var _voice_of := PackedInt32Array() # layout word -> its voice's place among the chapter's (Scheme.voice_hue)
var _sent_lo := {}               # subtitle sentence id -> first layout word
var _sent_hi := {}

var _root3: Node3D
var _book: Node3D                # the book itself (desk, case, pages): a format that sets it on another desk scales it
var _desk_plane: MeshInstance3D  # the plain desk under it
var _cam: Camera3D
var _env: Environment
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _leaf_l: MeshInstance3D
var _leaf_r: MeshInstance3D
var _leaf_t: MeshInstance3D
var _stack_l: MeshInstance3D
var _stack_r: MeshInstance3D
var _cover: MeshInstance3D       # the right half of the case, under the right-hand pages
var _cover_l: MeshInstance3D     # the left half - the FRONT cover, carried by _pivot
var _pivot: Node3D               # hinges the whole left half of the book at the spine
var _cover_label: Label3D        # the book's name, on the outside of the front cover
var _cover_author: Label3D       # ...and its author, smaller, at the foot of the cover
var _cover_plate: MeshInstance3D # a painted cover on the front board, under the pivot (hidden without one)
var _cover_vp: SubViewport       # ...drawn here, once a painting, title or author changes
var _cover_title := ""
var _cover_by := ""
var _cover_sub := ""             # the note's `subtitle`, set small under the title
var _cover_drawn := ""           # what the cover was last drawn from
var _cover_tex: Texture2D
var _cover_face: Font

var _paper := Color(0.95, 0.925, 0.87)
var _ink := Color(0.11, 0.095, 0.085)
var _seed := 0
var _seed_hue := 0.0             # where the sentence rainbow starts, per session



# --- mount -------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	super.mount(st)
	for i in 4:
		var vp := SubViewport.new()
		vp.size = Vector2i(BookLayout.PAGE + Vector2(_page_pad(), _page_pad_top() + _page_pad_bottom()))
		vp.transparent_bg = true
		vp.disable_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		add_child(vp)
		var c := PageCanvas.new()
		c.book = self
		vp.add_child(c)
		_vps.append(vp)
		_canvases.append(c)
	_build_world()
	_cover_vp = SubViewport.new()
	_cover_vp.size = Vector2i(COVER_PX)
	_cover_vp.transparent_bg = false
	_cover_vp.disable_3d = true
	_cover_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_cover_vp)
	var cc := CoverCanvas.new()
	cc.book = self
	_cover_vp.add_child(cc)
	(_cover_plate.material_override as StandardMaterial3D).albedo_texture = _cover_vp.get_texture()


## (asked of the part that answers `book_build_world`, else the book's own, [method _build_world_own])
func _build_world() -> void:
	var by := _answer("book_build_world")
	if by != null:
		by.call("book_build_world")
	else:
		_build_world_own()


## The book's world is its definition's [WorldPart]: the root, the environment and the eye; the book, its lamp and fill stand in
## it here.
func _build_world_own() -> void:
	_root3 = world_root
	_env = world_env
	_cam = world_camera
	_book = Node3D.new()
	_root3.add_child(_book)
	# The lamp: one warm pool of light on the book, falling off across the desk into dark.
	_lamp = SpotLight3D.new()
	_lamp.light_color = Color(1.0, 0.86, 0.68)
	_lamp.light_energy = 5.2
	_lamp.spot_range = 12.0
	_lamp.spot_angle = 42.0
	_lamp.spot_angle_attenuation = 1.6
	_lamp.shadow_enabled = true
	_lamp.shadow_blur = ShadowFilter.blur(2.4)
	_root3.add_child(_lamp)
	_lamp.position = Vector3(-1.4, 3.6, 1.2)
	_lamp.look_at_from_position(_lamp.position, Vector3(0.1, 0.0, 0.0), Vector3.UP)
	_fill = DirectionalLight3D.new()
	_fill.light_color = Color(0.7, 0.75, 0.9)
	_fill.light_energy = 0.18
	_root3.add_child(_fill)
	_fill.rotation_degrees = Vector3(-55.0, 30.0, 0.0)

	var desk := MeshInstance3D.new()
	var dm := PlaneMesh.new()
	dm.size = Vector2(24.0, 24.0)
	desk.mesh = dm
	var dmat := StandardMaterial3D.new()
	# Dirt, not wood grain: soft gaussian blotches over a finer mottle, low contrast. The texture sits
	# around mid-gray, so the albedo is set at twice the wanted brown.
	dmat.albedo_color = Color(0.40, 0.24, 0.15)
	dmat.albedo_texture = BookKit.grime(0x5EED, 0.02, 5, 0.16)
	dmat.uv1_scale = Vector3(8.0, 8.0, 1.0)
	# the desk is seen at a slant: filtered across it (Graphics' Texture filtering)
	dmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	dmat.roughness = 0.62
	dmat.roughness_texture = dmat.albedo_texture
	desk.material_override = dmat
	desk.position = Vector3(0.0, -0.075, 0.0)
	_book.add_child(desk)
	_desk_plane = desk

	# The case in two halves, because the book opens: the left half (front cover, left-hand stack and left
	# leaf) hangs off one pivot at the spine, folded over the right half at the start of a session and
	# swung open to the first spread (see [method _open_now]).
	var cm := BoxMesh.new()
	cm.size = Vector3(1.06, 0.03, BookKit.PAGE_H + 0.1)
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color(0.32, 0.07, 0.06)
	# Book cloth: a fine, very faint mottle. Mid-gray convention as the desk, so begin_session doubles the
	# cloth color.
	cmat.albedo_texture = BookKit.grime(0xC10F, 0.09, 3, 0.06)
	cmat.uv1_scale = Vector3(2.0, 2.0, 1.0)
	cmat.roughness = 0.85
	_cover = MeshInstance3D.new()
	_cover.mesh = cm
	_cover.material_override = cmat
	_cover.position = Vector3(0.53, -0.058, 0.0)
	_book.add_child(_cover)
	_pivot = Node3D.new()
	_book.add_child(_pivot)
	_cover_l = MeshInstance3D.new()
	_cover_l.mesh = cm
	_cover_l.material_override = cmat          # one material: begin_session colors both
	_cover_l.position = Vector3(-0.53, -0.058, 0.0)
	_pivot.add_child(_cover_l)
	# The name on the cover lies on the cover's underside, facing down, reading toward the far edge, so
	# when the pivot folds the half over (a half turn about the spine) it faces up and reads the right way.
	_cover_label = Label3D.new()
	var cf := _cover_font()
	_cover_label.font = cf
	_cover_label.font_size = 80
	_cover_label.pixel_size = 0.0016
	_cover_label.modulate = Color(0.88, 0.74, 0.44)
	_cover_label.outline_size = 0
	_cover_label.double_sided = false
	_cover_label.shaded = true
	_cover_label.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1),
		Vector3(0, -1, 0)), Vector3(-0.53, -0.0745, -0.22))
	_pivot.add_child(_cover_label)
	# The author, set as a cover sets a byline: centered near the foot, much smaller than the title, in
	# the same gilt. Same orientation trick as the title.
	_cover_author = Label3D.new()
	_cover_author.font = cf
	_cover_author.font_size = 40
	_cover_author.pixel_size = 0.0016
	_cover_author.modulate = Color(0.88, 0.74, 0.44, 0.85)
	_cover_author.outline_size = 0
	_cover_author.double_sided = false
	_cover_author.shaded = true
	_cover_author.transform = Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1),
		Vector3(0, -1, 0)), Vector3(-0.53, -0.0745, 0.56))
	_pivot.add_child(_cover_author)
	# A painted cover: a plate on the board's underside, turned over with it (a half turn about z, so it reads the
	# right way round once the pivot folds the half over).
	_cover_plate = MeshInstance3D.new()
	var plm := PlaneMesh.new()
	plm.size = COVER_SIZE
	_cover_plate.mesh = plm
	var plmat := StandardMaterial3D.new()
	plmat.roughness = 0.62
	plmat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_cover_plate.material_override = plmat
	_cover_plate.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI), Vector3(-0.53, -0.0741, 0.0))
	_cover_plate.visible = false
	_pivot.add_child(_cover_plate)

	_stack_l = _stack()
	_stack_r = _stack()
	_leaf_l = _leaf(-1.0)
	for m in [_stack_l, _leaf_l]:
		_book.remove_child(m)
		_pivot.add_child(m)
	_leaf_r = _leaf(1.0)
	_leaf_t = _leaf(1.0)
	_leaf_t.visible = false


## The page blocks as last placed: (left top, left thickness, right top, right thickness), for anything
## that must sit at a sheet's height inside one.
var _stack_depth := Vector4.ZERO


func _stack() -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.985 - BookKit.STACK_GAP, 0.02, BookKit.PAGE_H - 0.01)
	m.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.83, 0.76)
	mat.roughness = 0.95
	m.material_override = mat
	_book.add_child(m)
	return m


func _leaf(side: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1.0, BookKit.PAGE_H)
	pm.subdivide_width = 48
	pm.subdivide_depth = 30
	m.mesh = pm
	var sh := Shader.new()
	sh.code = LEAF_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("side", side)
	mat.set_shader_parameter("page_h", BookKit.PAGE_H)
	mat.set_shader_parameter("ext", _page_pad() / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_top", _page_pad_top() / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_bot", _page_pad_bottom() / BookLayout.PAGE.x)
	m.material_override = mat
	# The shader moves every vertex; without a generous AABB the leaf is culled mid-turn.
	m.custom_aabb = AABB(Vector3(-1.2, -0.2, -BookKit.PAGE_H), Vector3(2.4, 1.5, BookKit.PAGE_H * 2.0))
	_book.add_child(m)
	return m


func begin_session() -> void:
	super.begin_session()
	_seed = feed.session_seed()
	_seed_hue = float(hash([_seed, "hue"]) & 0xFFFF) / 65535.0
	var r := RandomNumberGenerator.new()
	r.seed = _seed ^ 0xB00C
	# Paper is cream, never white; ink a warm near-black; the cloth one of the dark colors books are bound in.
	_paper = Color.from_hsv(r.randf_range(0.09, 0.13), r.randf_range(0.07, 0.14),
		r.randf_range(0.93, 0.97))
	_ink = Color.from_hsv(r.randf_range(0.04, 0.10), r.randf_range(0.15, 0.35),
		r.randf_range(0.08, 0.13))
	var cloth := [Color(0.34, 0.07, 0.06), Color(0.07, 0.19, 0.14), Color(0.08, 0.11, 0.24),
		Color(0.25, 0.15, 0.07), Color(0.16, 0.16, 0.17)]
	var cl: Color = cloth[r.randi() % cloth.size()]
	# x2: the cloth texture sits around mid-gray (see _build_world)
	(_cover.material_override as StandardMaterial3D).albedo_color = Color(
		minf(cl.r * 2.0, 1.0), minf(cl.g * 2.0, 1.0), minf(cl.b * 2.0, 1.0))
	# the gilt title in a color that belongs to the cloth: lighter, warmer, never white
	_cover_label.modulate = Color(0.88, 0.74, 0.44)
	_reset_reading()


func release() -> void:
	super.release()
	_subs = null
	_reset_reading()


## (asked of the part that answers `book_reset_reading`, else the book's own, [method _reset_reading_own])
func _reset_reading() -> void:
	var by := _answer("book_reset_reading")
	if by != null:
		by.call("book_reset_reading")
	else:
		_reset_reading_own()


func _reset_reading_own() -> void:
	_spread = 0
	_turn_t = -1.0
	_map = []
	_match.reset(0)
	_sent_lo = {}
	_sent_hi = {}
	_lay_t = {}
	_lay_t0 = {}
	for i in 4:
		_slot_state[i] = ""


# --- the Format contract ----------------------------------------------------

func owns_bookend() -> bool:
	return true


## The page prints the words, so the karaoke overlay must not print them again.
func bind_captions(subs) -> bool:
	super.bind_captions(subs)
	_subs = subs
	_source = ""
	_fallback_n = -1
	doc_forget()
	_reset_reading()
	return true


func advance(_features, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	# The book fades in on its own, quickly: the Director's fade-in lasts the whole intro hold. The
	# Director's value still brings the ending down.
	var t := maxf(feed.show_time(), 0.0)
	var slen := feed.show_length()
	var b := _fade_out(bookend)
	if slen <= 0.0 or t < slen * 0.5:
		b = clampf(t / FADE_IN, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	_env.adjustment_brightness = clampf(b * feed.live_fade, 0.0, 1.0)
	_ensure_layout()
	if _layout == null:
		return
	_refresh_cover()
	_extend_map()
	_tick_turn(delta)
	_place_leaves()
	_refresh_pages()


# --- the text ------------------------------------------------------------------

## (Re)typeset when the document, the pictures or (with no document) the words change.
func _ensure_layout() -> void:
	if _layout != null and _fallback_n < 0 and _rev == Illustrations.revision and _subs != null and is_instance_valid(_subs) \
			and not doc_changed(_subs):
		return
	var src := ""
	var title := ""
	var words: Array = _subs.words if _subs != null and is_instance_valid(_subs) else []
	if _subs != null and is_instance_valid(_subs):
		var doc: Dictionary = _subs.document
		src = String(doc.get("source", ""))
		# The title and the book's name travel beside the text: in sync mode the text arrives without its
		# frontmatter.
		title = String(doc.get("title", ""))
		if title.is_empty():
			title = FrontMatter.field_of(src, "title")
		var bk := String(doc.get("book", ""))
		var au := String(doc.get("author", ""))
		_cover_sub = String(doc.get("subtitle", ""))
		if _cover_sub.is_empty():
			_cover_sub = FrontMatter.field_of(src, "subtitle")
		_set_cover(bk if not bk.is_empty() else FrontMatter.field_of(src, "book"),
			au if not au.is_empty() else FrontMatter.field_of(src, "author"))
	if src.is_empty() and not words.is_empty():
		# No manuscript, only words: a take without a book block (an older sidecar, the fishing voice).
		# Print what is spoken, a paragraph every few sentences, and reset as it grows (a live take only
		# appends).
		if words.size() == _fallback_n and _layout != null:
			src = _source
		elif _layout == null or words.size() - _fallback_n >= 40 or _layout.words.size() < 40:
			src = _words_to_source(words)
			_fallback_n = words.size()
		else:
			src = _source
	if _layout != null and src == _source and title == _title and _rev == Illustrations.revision:
		return
	var reflow := _layout != null and src == _source
	if _rev != Illustrations.revision:
		_textures = {}              # a reroll is a new file; let the old pictures go
		_sketches = {}
	_source = src
	_rev = Illustrations.revision
	var lay := _make_layout()
	_title = title
	lay.build(src, _image_size, title)
	_layout = lay
	# Every word's first character as an index into the running text, so each letter has a hue of its own
	# that never depends on where a line or sentence breaks.
	_char0 = PackedInt32Array()
	_voice_of = PackedInt32Array()
	var c := 0
	var voices := {}
	for w in lay.words:
		_char0.append(c)
		c += String((w as Dictionary)["text"]).length() + 1
		var who := String((w as Dictionary).get("speaker", ""))
		if not voices.has(who):
			voices[who] = voices.size()
		_voice_of.append(int(voices[who]))
	_map = []
	_match.reset(0)
	_sent_lo = {}
	_sent_hi = {}
	_lay_t = {}
	_lay_t0 = {}
	for i in 4:
		_slot_page[i] = -1
		_slot_state[i] = ""
	_spread = clampi(_spread if reflow else 0, 0, maxi(0, lay.spreads() - 1))
	print("ghost: book typeset - %d pages, %d words" % [lay.pages.size(), lay.words.size()])


static func _words_to_source(words: Array) -> String:
	var out := ""
	var last := -1
	var sentences := 0
	for w in words:
		var si := int((w as Dictionary).get("sentence", 0))
		if si != last and last >= 0:
			sentences += 1
			if sentences % 4 == 0:
				out += "\n\n"
		last = si
		out += String((w as Dictionary).get("text", "")) + " "
	return out


func _image_size(key: String) -> Vector2:
	# a sketch is laid out at the size of its ink, which is what is drawn
	var t := _sketch_texture_for(key) if String(Illustrations.entry(key).get("placement", "")) == "sketch" \
		else _texture_for(key)
	return Vector2(t.get_size()) if t != null else Vector2.ZERO


func _texture_for(key: String) -> Texture2D:
	if key.is_empty():
		return null
	var path := Illustrations.path_for(key)
	if path.is_empty():
		return null
	if _textures.has(path):
		return _textures[path]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_textures[path] = null
		return null
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_textures[path] = tex
	return tex


## [param key]'s picture as ink: white taken out, what is left drawn in [member _ink]. A sketch is
## generated black on white (an image model draws that reliably, not transparency), so the page needs only
## the lines. Darkness becomes coverage, so a hatched gray is a lighter stroke. Cached per file and ink;
## shrunk first (a GDScript pass over every pixel; the page never shows it larger than half its width).
var _sketches := {}

func _sketch_texture_for(key: String) -> Texture2D:
	var path := Illustrations.path_for(key) if not key.is_empty() else ""
	if path.is_empty():
		return null
	var ck := "%s|%s" % [path, _ink.to_html()]
	if _sketches.has(ck):
		return _sketches[ck]
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		_sketches[ck] = null
		return null
	_sketches[ck] = ink_texture(img, _ink)
	return _sketches[ck]


## [param img] as ink of color [param ink] on transparency: white (>= 235) is paper, black
## (<= 60) is full ink, between is a lighter stroke. Static, so a test can hold it to that.
static func ink_texture(img: Image, ink: Color) -> ImageTexture:
	img = img.duplicate()
	var s := minf(1.0, 900.0 / float(maxi(img.get_width(), img.get_height())))
	if s < 1.0:
		img.resize(int(img.get_width() * s), int(img.get_height() * s), Image.INTERPOLATE_LANCZOS)
	img.convert(Image.FORMAT_L8)
	var lum := img.get_data()
	var out := PackedByteArray()
	out.resize(lum.size() * 4)
	var r := ink.r8
	var g := ink.g8
	var b := ink.b8
	for i in lum.size():
		out[i * 4] = r
		out[i * 4 + 1] = g
		out[i * 4 + 2] = b
		out[i * 4 + 3] = clampi((235 - int(lum[i])) * 255 / 175, 0, 255)
	var ink_img := Image.create_from_data(img.get_width(), img.get_height(), false,
		Image.FORMAT_RGBA8, out)
	# Cropped to the ink, with a hair of margin: the white border the model draws would otherwise make
	# every sketch look small in its space.
	var used := ink_img.get_used_rect()
	if used.size.x > 8 and used.size.y > 8:
		ink_img = ink_img.get_region(used.grow(6).intersection(Rect2i(Vector2i.ZERO, ink_img.get_size())))
	ink_img.generate_mipmaps()
	return ImageTexture.create_from_image(ink_img)


## Map the spoken words onto the printed ones, as far as they have arrived. Sequential with resync: both
## lists are the same text in the same order, so a match is normally the next printed word, and the
## window absorbs what voice and page spell differently (a numeral read as three words shows one display
## word, a dash-joined word may arrive in pieces). A spoken word matching nothing nearby is left unmapped.
func _extend_map() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	var words: Array = _subs.words
	if words.size() < _map.size():
		_map = []                    # the take restarted in place
		_match.reset(0)
		_sent_lo = {}
		_sent_hi = {}
		_lay_t = {}
		_lay_t0 = {}
	if _norms_of != _layout:
		_norms_of = _layout
		_norms = PackedStringArray()
		for w in _layout.words:
			_norms.append(String((w as Dictionary)["norm"]))
	# A reading started mid-way (a scrub): match from where it starts, so the book opens at that spread.
	if _map.is_empty() and _match.j == 0:
		var sw: Variant = (_subs.document as Dictionary).get("start_words", PackedStringArray())
		if sw is PackedStringArray and not (sw as PackedStringArray).is_empty():
			_match.reset(TabletScript.find_run(_norms, sw))
	for i in range(_map.size(), words.size()):
		var got := _match.step(_layout.norm(String((words[i] as Dictionary).get("text", ""))), _norms)
		_map.append(got)
		if got >= 0:
			_lay_t[got] = float((words[i] as Dictionary).get("t1", 0.0))
			if not _lay_t0.has(got):
				_lay_t0[got] = float((words[i] as Dictionary).get("t0", 0.0))
			var si := int((words[i] as Dictionary).get("sentence", 0))
			_sent_lo[si] = mini(int(_sent_lo.get(si, got)), got)
			_sent_hi[si] = maxi(int(_sent_hi.get(si, got)), got)


## Where the reading is: `{sub, layout, frac, next, sentence, alpha}`, or empty before any.
func _reading() -> Dictionary:
	if _subs == null or not is_instance_valid(_subs) or _map.is_empty():
		return {}
	var c: float = _subs.cursor()
	var i := clampi(int(floor(c)), 0, _map.size() - 1)
	var li := int(_map[i])
	var k := i
	while li < 0 and k > 0:
		k -= 1
		li = int(_map[k])
	if li < 0:
		return {}
	var nxt := int(_map[i + 1]) if i + 1 < _map.size() else -1
	# A spoken word with no printed one leaves the last printed word fully lit (handing its progress on
	# would re-light that word from its first letter).
	var frac := clampf(c - float(i), 0.0, 1.0) if k == i else 1.0
	return {"sub": i, "layout": li, "frac": frac, "next": nxt,
		"sentence": int((_subs.words[i] as Dictionary).get("sentence", 0)),
		"alpha": clampf(float(_subs.presence), 0.0, 1.0)}


# --- the leaf ------------------------------------------------------------------

func _spread_of_word(li: int) -> int:
	if li < 0 or li >= _layout.words.size():
		return _spread
	return int((_layout.words[li] as Dictionary)["page"]) / 2


## Turn when the voice is about to arrive: the spread to show is decided from the next word and its start
## time, so the leaf is over by the time it is spoken. A jump of more than one spread (a restart, a
## reflow) is not a turn and simply lands.
func _tick_turn(delta: float) -> void:
	if _turn_t >= 0.0:
		_turn_t += delta
		if _turn_t >= BookKit.TURN_TIME:
			_turn_t = -1.0
			_spread = _turn_to
		return
	var want := _spread
	var r := _reading()
	if not r.is_empty():
		want = _spread_of_word(int(r["layout"]))
		var ni := int(r["sub"]) + 1
		if ni < _map.size() and int(_map[ni]) >= 0:
			var ns := _spread_of_word(int(_map[ni]))
			var t0 := float((_subs.words[ni] as Dictionary).get("t0", 0.0))
			if ns > want and _subs.now() >= t0 - _turn_lead():
				want = ns
	want = _spread_wanted(want)
	if want == _spread:
		return
	if want == _spread + 1:
		if not _turn_ready():
			return                   # something on the open spread must settle first
		_turn_to = want
		_turn_t = 0.0
	else:
		_spread = clampi(want, 0, maxi(0, _layout.spreads() - 1))


## The book starts closed and opens to the first spread: 0 closed, 1 open. A pure function of show time, so a render opens as the
## live session did. A format that closes the book again at the end, or times the opening by the words, overrides it; the leaves,
## the cover and the camera all follow it. It fades in over [constant FADE_IN], sits closed until [constant OPEN_DELAY] so the
## cover is seen, then opens over [constant OPEN_TIME].
const FADE_IN := 1.5
const OPEN_DELAY := 3.5
const OPEN_TIME := 5.0

## (asked of the part that answers `book_open_now`, else the book's own, [method _open_now_own])
func _open_now() -> float:
	var by := _answer("book_open_now")
	return by.call("book_open_now") if by != null else _open_now_own()


func _open_now_own() -> float:
	var t := maxf(feed.show_time(), 0.0)
	return smoothstep(0.0, 1.0, clampf((t - OPEN_DELAY) / OPEN_TIME, 0.0, 1.0))


## (asked of the part that answers `book_set_cover`, else the book's own, [method _set_cover_own])
func _set_cover(title: String, author: String) -> void:
	var by := _answer("book_set_cover")
	if by != null:
		by.call("book_set_cover", title, author)
	else:
		_set_cover_own(title, author)


func _set_cover_own(title: String, author: String) -> void:
	_cover_title = title
	_cover_by = author
	if _cover_label != null and _cover_label.text != title:
		_cover_label.text = title
	if _cover_author != null and _cover_author.text != author:
		_cover_author.text = author


func _turn_k() -> float:
	if _turn_t < 0.0:
		return 0.0
	return smoothstep(0.0, 1.0, _turn_t / BookKit.TURN_TIME)


## (asked of the part that answers `book_place_leaves`, else the book's own, [method _place_leaves_own])
func _place_leaves() -> void:
	var by := _answer("book_place_leaves")
	if by != null:
		by.call("book_place_leaves")
	else:
		_place_leaves_own()


func _place_leaves_own() -> void:
	var n := maxi(1, _layout.spreads() - 1)
	var prog := clampf(float(_spread) / float(n), 0.0, 1.0)
	# The stacks thicken on the read side as the chapter goes by.
	var tl := 0.012 + 0.035 * prog
	var tr := 0.012 + 0.035 * (1.0 - prog)
	_stack_l.scale = Vector3(1.0, tl / 0.02, 1.0)
	_stack_r.scale = Vector3(1.0, tr / 0.02, 1.0)
	var floor_y := -0.043
	# held back from the spine, where the leaves dip below the stacks' tops into the gutter (the block
	# spans x = STACK_GAP + 0.0075 .. 0.9925 from the spine)
	_stack_l.position = Vector3(-(BookKit.STACK_GAP + 1.0) * 0.5, floor_y + tl * 0.5, 0.0)
	_stack_r.position = Vector3((BookKit.STACK_GAP + 1.0) * 0.5, floor_y + tr * 0.5, 0.0)
	var yl := floor_y + tl
	var yr := floor_y + tr
	_stack_depth = Vector4(yl, tl, yr, tr)
	# The gutter is shared: both leaves meet at the thin-stack height and rise to their own across the
	# gutter, as bound pages do (else the ruled lines step across the binding).
	var spine := floor_y + 0.012
	for leaf in [_leaf_l, _leaf_r, _leaf_t]:
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("spine_y", spine)
	var turning := _turn_t >= 0.0
	var left_page := _spread * 2
	var right_page := (_turn_to if turning else _spread) * 2 + 1
	_bind(_leaf_l, left_page, -1, yl)
	_bind(_leaf_r, right_page, -1, yr)
	_leaf_t.visible = turning
	if turning:
		var k := _turn_k()
		var a := PI * k
		var mat := _leaf_t.material_override as ShaderMaterial
		mat.set_shader_parameter("angle", a)
		var bend := _leaf_bend(a)
		mat.set_shader_parameter("curl", bend.x)
		mat.set_shader_parameter("lift", bend.y)
		_bind(_leaf_t, _spread * 2 + 1, _turn_to * 2, lerpf(yr, yl, k) + 0.003)
	# The opening: fold the left half over the right about a hinge just above both blocks, so closed it
	# rests on top of the right-hand pages, cover up; open it lies flat on the left. A leaf turning about
	# a point above its spine edge swings that edge away from the spine, so the hinge slides down to the
	# left leaf's own surface by halfway: from there the page turns about its spine edge.
	var op := _open_now()
	var hinge := lerpf((yl + yr) * 0.5 + 0.06, yl, smoothstep(0.0, 0.5, op))
	var th := -PI * (1.0 - op)
	_pivot.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, hinge, 0.0)) \
		* Transform3D(Basis(Vector3(0.0, 0.0, 1.0), th), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, -hinge, 0.0))


func _bind(leaf: MeshInstance3D, page: int, back_page: int, y: float) -> void:
	var mat := leaf.material_override as ShaderMaterial
	mat.set_shader_parameter("base_y", y)
	mat.set_shader_parameter("front", _page_tex(page))
	mat.set_shader_parameter("has_back", 1.0 if back_page >= 0 else 0.0)
	if back_page >= 0:
		mat.set_shader_parameter("back", _page_tex(back_page))


## The texture showing [param page], giving it a page target if it has none. The four slots are enough by
## construction (see the class note); a slot is reused from a page no longer asked for, oldest first.
func _page_tex(page: int) -> Texture2D:
	var s := _slot_page.find(page)
	if s < 0:
		var need := _needed_pages()
		for i in 4:
			if not need.has(int(_slot_page[i])):
				s = i
				break
		if s < 0:
			s = 0
		_slot_page[s] = page
		_slot_state[s] = ""
	return (_vps[s] as SubViewport).get_texture()


func _needed_pages() -> Array:
	var out := [_spread * 2, _spread * 2 + 1]
	if _turn_t >= 0.0:
		out.append_array([_turn_to * 2, _turn_to * 2 + 1])
	return out


## (asked of the part that answers `book_refresh_pages`, else the book's own, [method _refresh_pages_own])
func _refresh_pages() -> void:
	var by := _answer("book_refresh_pages")
	if by != null:
		by.call("book_refresh_pages")
	else:
		_refresh_pages_own()


## Redraw a page target only when what it shows has changed: its page, or the highlight
## lying on it. Every other page keeps the picture it already has.
func _refresh_pages_own() -> void:
	var r := _reading()
	for i in 4:
		var page := int(_slot_page[i])
		var c: PageCanvas = _canvases[i]
		var hl := _highlight_for(page, r)
		var state := "%d|%s|%s" % [page, str(hl), _page_state(page)]
		if state == _slot_state[i]:
			continue
		_slot_state[i] = state
		c.page = page
		# the page sits inside the margin: past its outer edge (left, on a left-hand page) and
		# its top
		c.position = Vector2(_page_pad() if page % 2 == 0 else 0.0, _page_pad_top())
		c.hl = hl
		c.queue_redraw()
		(_vps[i] as SubViewport).render_target_update_mode = SubViewport.UPDATE_ONCE


func _highlight_for(page: int, r: Dictionary) -> Dictionary:
	if r.is_empty() or page < 0 or page >= _layout.pages.size():
		return {}
	var pg: Dictionary = _layout.pages[page]
	var ws: Array = pg["words"]
	if ws.is_empty():
		return {}
	var lo := int(ws[0])
	var hi := int(ws[ws.size() - 1])
	var li := int(r["layout"])
	var now: float = _subs.now() if _subs != null and is_instance_valid(_subs) else 0.0
	# Glowing here if the voice is on this page, or has just left it and the trail is still cooling;
	# otherwise the page is settled and never redraws.
	var cooling := li > hi and now - float(_lay_t.get(hi, -1e9)) < BookKit.TRAIL_TAU * 4.0
	if li < lo or (li > hi and not cooling):
		return {"read": li} if li > hi else {}
	# Quantized, so a page redraws some twenty times a second while its trail cools.
	return {"word": li, "now": snappedf(now, 0.05), "read": li,
		"frac": snappedf(float(r["frac"]), 0.02), "alpha": snappedf(float(r["alpha"]), 0.02)}


## (asked of the part that answers `book_draw_page`, else the book's own, [method draw_page_own])
func draw_page(ci: CanvasItem, page: int, hl: Dictionary) -> void:
	var by := _answer("book_draw_page")
	if by != null:
		by.call("book_draw_page", ci, page, hl)
	else:
		draw_page_own(ci, page, hl)


## Draw page [param page] of the layout onto [param ci].
func draw_page_own(ci: CanvasItem, page: int, hl: Dictionary) -> void:
	var size := BookLayout.PAGE
	ci.draw_rect(Rect2(Vector2.ZERO, size), _paper)
	if _layout == null or page < 0 or page >= _layout.pages.size():
		return
	var pg: Dictionary = _layout.pages[page]
	_draw_paper(ci, pg)
	var alpha := float(hl.get("alpha", 0.0))
	var li := int(hl.get("word", -1))
	var read := int(hl.get("read", -1))
	var now := float(hl.get("now", 0.0))
	var frac := float(hl.get("frac", 0.0))
	for wi in pg["words"]:
		var w: Dictionary = _layout.words[int(wi)]
		var ink := _ink_for(w)
		var i := int(wi)
		if read >= 0 and i < read:
			ink = ink.lerp(_paper, 0.12)          # read: the faintest lift of ITS ink - a voice's color stays its color
		var font := _layout.face(int(w["emph"]))
		var text := String(w["text"])
		var fs := int(w["fs"])
		var lit := li >= 0 and alpha > 0.0 and i <= li
		if lit and i < li and now - float(_lay_t.get(i, -1e9)) > BookKit.TRAIL_TAU * 4.0:
			lit = false                            # long cooled: all ink
		# Every word is drawn the same way, lit or not: its own shaped glyphs, each at its own shaped
		# position, each given a color. Two drawing paths snap glyphs to the pixel grid differently, so
		# switching when the highlight arrived would move letters by a pixel; with one path the highlight
		# only changes a color.
		var t0 := float(_lay_t0.get(i, now))
		var t1 := float(_lay_t.get(i, now))
		var n := text.length()
		var base: Vector2 = w["base"]
		for gl in _glyphs(font, text, fs):
			var k := int(gl["start"])
			var col := ink
			if lit:
				var at := (float(k) + 0.5) / float(maxi(n, 1))
				var g := 0.0
				if i < li:
					g = exp(-maxf(now - lerpf(t0, t1, at), 0.0) / BookKit.TRAIL_TAU)
				elif at <= frac:
					# the word being said: lit up to the eased cursor, freshest at the front
					g = exp(-maxf((frac - at) * maxf(t1 - t0, 0.05), 0.0) / BookKit.TRAIL_TAU)
				if g > 0.01:
					var ci_i := _char0[i] + k if i < _char0.size() else k
					var hue := Scheme.voice_hue(_seed_hue + float(ci_i) * BookKit.HUE_STEP, _voice_of[i] if i < _voice_of.size()
						else 0)
					# the subtitles' saturation wave: two slow incommensurate ripples along the text
					var sw := 0.5 + 0.35 * sin(float(ci_i) * 0.21 - now * 0.9) \
						+ 0.15 * sin(float(ci_i) * 0.36 + now * 0.45)
					var sat := lerpf(0.45, 0.9, clampf(sw, 0.0, 1.0))
					col = ink.lerp(Color.from_hsv(hue, sat, 0.55), g * alpha)
			var gp := base + (gl["pos"] as Vector2)
			var xf := _glyph_xform(i, k, gp, int(w["page"]))
			if xf == Transform2D.IDENTITY:
				_ts.font_draw_glyph(gl["rid"], ci.get_canvas_item(), fs, gp, int(gl["index"]), col)
			else:
				ci.draw_set_transform_matrix(xf)
				_ts.font_draw_glyph(gl["rid"], ci.get_canvas_item(), fs, Vector2.ZERO, int(gl["index"]), col)
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		_decorate_word(ci, i, w, ink)
	for lb in pg["labels"]:
		var l: Dictionary = lb
		var lf := _layout.face(int(l["emph"]))
		var ha := int(l.get("halign", HORIZONTAL_ALIGNMENT_CENTER))
		var lcol := Color(_ink, float(l.get("tone", 1.0)))
		ci.draw_string(lf, l["pos"], String(l["text"]), ha, float(l["align_w"]), int(l["fs"]), lcol)
		if bool(l.get("underline", false)):
			var tw := lf.get_string_size(String(l["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(l["fs"])).x
			var lx: float = (l["pos"] as Vector2).x
			if ha == HORIZONTAL_ALIGNMENT_CENTER:
				lx += (float(l["align_w"]) - tw) * 0.5
			_underline(ci, Vector2(lx, (l["pos"] as Vector2).y + float(l["fs"]) * 0.2), tw, lcol,
				hash(l["text"]))
	for im in pg["images"]:
		_draw_image(ci, im)
	_draw_overlay(ci, pg)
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


var _boxes := {}


func _box(col: Color, radius: float) -> StyleBoxFlat:
	var key := "%s|%s" % [col.to_html(), radius]
	if _boxes.has(key):
		return _boxes[key]
	var b := StyleBoxFlat.new()
	b.bg_color = col
	b.set_corner_radius_all(int(radius))
	b.anti_aliasing = true
	_boxes[key] = b
	return b


## One rectangle per line covering layout words [lo, hi] that sit on [param page].
func _line_runs(lo: int, hi: int, page: int) -> Array:
	var out: Array = []
	var cur := Rect2()
	var have := false
	for i in range(maxi(lo, 0), mini(hi, _layout.words.size() - 1) + 1):
		var w: Dictionary = _layout.words[i]
		if int(w["page"]) != page:
			continue
		var r: Rect2 = w["rect"]
		if have and absf(r.position.y - cur.position.y) < 1.0:
			cur = cur.merge(r)
		else:
			if have:
				out.append(cur)
			cur = r
			have = true
	if have:
		out.append(cur)
	return out


## (asked of the part that answers `book_draw_image`, else the book's own, [method _draw_image_own])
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
	var tex := _texture_for(String(im["key"]))
	if tex == null:
		# Not yet painted: a quiet frame holding the description, so the page shows where the picture goes.
		ci.draw_rect(rect, Color(_ink, 0.035))
		ci.draw_rect(rect.grow(-10.0), Color(_ink, 0.22), false, 1.5)
		var f := _layout.face(1)
		var pad := 34.0
		var lines := maxi(1, int((rect.size.y - pad * 2.0 - 26.0) / 28.0))
		var est := mini(lines, int(ceil(f.get_string_size(String(im["prompt"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x / maxf(1.0, rect.size.x - pad * 2.0))) + 1)
		ci.draw_multiline_string(f, rect.position + Vector2(pad,
			maxf(pad + 26.0, rect.size.y * 0.5 - float(est) * 14.0 + 20.0)),
			String(im["prompt"]), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x - pad * 2.0, 22,
			lines, Color(_ink, 0.45))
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
	ci.draw_rect(rect, Color(_ink, 0.25), false, 1.0)


## A sketch: the drawing's ink laid on the page, contained in its rect (never cropped) and nothing at all
## until it exists.
func _draw_sketch(ci: CanvasItem, im: Dictionary) -> void:
	var tex := _sketch_texture_for(String(im["key"]))
	if tex == null:
		return
	var rect: Rect2 = im["rect"]
	var ts := Vector2(tex.get_size())
	var k := minf(rect.size.x / ts.x, rect.size.y / ts.y)
	var sz := ts * k
	ci.draw_texture_rect(tex, Rect2(rect.get_center() - sz * 0.5, sz), false)


# --- the painted cover ------------------------------------------------------------------

## The painted cover's size on the board (world, a hair inside the board so its cloth edge shows) and in pixels.
const COVER_SIZE := Vector2(1.03, BookKit.PAGE_H + 0.07)
const COVER_PX := Vector2(1100, 1100.0 * (BookKit.PAGE_H + 0.07) / 1.03)
## The set type: cream, outlined and shadowed in a dark brown so it reads over any painting.
const COVER_TYPE := Color(0.99, 0.95, 0.85)
const COVER_EDGE := Color(0.14, 0.09, 0.05, 0.92)

## Draw the cover again when its painting, title, subtitle or author changed; show it in place of the gilt while there
## is a painting, and the gilt on cloth while there is none.
func _refresh_cover() -> void:
	var key := String(_layout.cover.get("key", ""))
	var tex := _texture_for(key) if not key.is_empty() else null
	var state := "%s|%s|%s|%s|%d" % [key, _cover_title, _cover_sub, _cover_by, tex.get_instance_id() if tex != null else 0]
	if state == _cover_drawn:
		return
	_cover_drawn = state
	_cover_tex = tex
	_cover_plate.visible = tex != null
	_cover_label.visible = tex == null
	_cover_author.visible = tex == null
	if tex != null:
		(_cover_vp.get_child(0) as CanvasItem).queue_redraw()
		_cover_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The cover: the painting edge to edge (cropped evenly to the board), a breath of shade behind the type, a thin rule
## inset from the edge, the title large across the top (shrunk to fit), the subtitle under it and the author at the foot.
func draw_cover(ci: CanvasItem) -> void:
	var size := COVER_PX
	ci.draw_rect(Rect2(Vector2.ZERO, size), Color(0.2, 0.12, 0.08))
	if _cover_tex == null:
		return
	var ts := Vector2(_cover_tex.get_size())
	var want := size.x / size.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > want:
		src = Rect2((ts.x - ts.y * want) * 0.5, 0.0, ts.y * want, ts.y)
	else:
		src = Rect2(0.0, (ts.y - ts.x / want) * 0.5, ts.x, ts.x / want)
	ci.draw_texture_rect_region(_cover_tex, Rect2(Vector2.ZERO, size), src)
	_shade(ci, 0.0, size.y * 0.32, 0.34)
	_shade(ci, size.y, size.y - size.y * 0.16, 0.3)
	ci.draw_rect(Rect2(Vector2(36.0, 36.0), size - Vector2(72.0, 72.0)), Color(COVER_TYPE, 0.75), false, 3.0)
	if _cover_face == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(BookLayout.SERIFS)
		f.font_weight = 700
		_cover_face = f
	var room := size.x * 0.84
	var fs := 190
	while fs > 60 and _cover_face.get_string_size(_cover_title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > room:
		fs -= 4
	var y := size.y * 0.06 + float(fs) * 0.95
	_set_type(ci, _cover_title, y, fs, _cover_face)
	if not _cover_sub.is_empty():
		var sfs := 50
		while sfs > 26 and _cover_face.get_string_size(_cover_sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x > room:
			sfs -= 2
		_set_type(ci, _cover_sub, y + float(fs) * 0.42 + float(sfs), sfs, _cover_face)
	if not _cover_by.is_empty():
		_set_type(ci, _cover_by, size.y * 0.93, 60, _cover_face)


## A shade over the cover's whole width from [param from] (darkest, [param most]) to [param to] (clear), eased: a few
## stacked gradients, so it falls off softly and never bands.
func _shade(ci: CanvasItem, from: float, to: float, most: float) -> void:
	var w := COVER_PX.x
	for i in 6:
		var a := float(i) / 6.0
		var b := float(i + 1) / 6.0
		var ya := lerpf(from, to, a)
		var yb := lerpf(from, to, b)
		var ca := Color(0.0, 0.0, 0.0, most * (1.0 - a) * (1.0 - a))
		var cb := Color(0.0, 0.0, 0.0, most * (1.0 - b) * (1.0 - b))
		ci.draw_polygon(PackedVector2Array([Vector2(0.0, ya), Vector2(w, ya), Vector2(w, yb), Vector2(0.0, yb)]),
			PackedColorArray([ca, ca, cb, cb]))


## One line of the cover's type centered at baseline [param y]: a soft shadow, a dark outline, the cream face.
func _set_type(ci: CanvasItem, text: String, y: float, fs: int, f: Font) -> void:
	var w := COVER_PX.x
	var o := maxi(4, fs / 11)
	ci.draw_string(f, Vector2(0.0, y) + Vector2(o, o) * 0.8, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_string_outline(f, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, o, COVER_EDGE)
	ci.draw_string(f, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, COVER_TYPE)


# --- hooks for a format in another hand ----------------------------------------------

## (asked of the part that answers `book_page_pad`, else the book's own, [method _page_pad_own])
func _page_pad() -> float:
	var by := _answer("book_page_pad")
	return by.call("book_page_pad") if by != null else _page_pad_own()


## Pixels of transparent margin around a page texture, past its outer and top/bottom edges: room for
## something to hang off the page (a notebook's clips). A book needs none.
func _page_pad_own() -> float:
	return 0.0


## (asked of the part that answers `book_page_pad_top`, else the book's own, [method _page_pad_top_own])
func _page_pad_top() -> float:
	var by := _answer("book_page_pad_top")
	return by.call("book_page_pad_top") if by != null else _page_pad_top_own()


## ...past its top edge, and its bottom one. Separate because what hangs off a page need not hang off
## every edge.
func _page_pad_top_own() -> float:
	return _page_pad()


## (asked of the part that answers `book_page_pad_bottom`, else the book's own, [method _page_pad_bottom_own])
func _page_pad_bottom() -> float:
	var by := _answer("book_page_pad_bottom")
	return by.call("book_page_pad_bottom") if by != null else _page_pad_bottom_own()


func _page_pad_bottom_own() -> float:
	return _page_pad()


## (asked of the part that answers `book_make_layout`, else the book's own, [method _make_layout_own])
func _make_layout() -> BookLayout:
	var by := _answer("book_make_layout")
	return by.call("book_make_layout") if by != null else _make_layout_own()


## The layout this format typesets with.
func _make_layout_own() -> BookLayout:
	return BookLayout.new()


## (asked of the part that answers `book_cover_font`, else the book's own, [method _cover_font_own])
func _cover_font() -> Font:
	var by := _answer("book_cover_font")
	return by.call("book_cover_font") if by != null else _cover_font_own()


## The face on the cover.
func _cover_font_own() -> Font:
	var cf := SystemFont.new()
	cf.font_names = PackedStringArray(BookLayout.SERIFS)
	return cf


## (asked of the part that answers `book_draw_paper`, else the book's own, [method _draw_paper_own])
func _draw_paper(ci: CanvasItem, pg: Dictionary) -> void:
	var by := _answer("book_draw_paper")
	if by != null:
		by.call("book_draw_paper", ci, pg)
	else:
		_draw_paper_own(ci, pg)


## The page under the words: here, a breath of shading toward the spine (the paper turns away from the
## light into the gutter).
func _draw_paper_own(ci: CanvasItem, pg: Dictionary) -> void:
	var size := BookLayout.PAGE
	var spine_x := size.x if int(pg["side"]) == 0 else 0.0
	for k in 12:
		var w := 90.0 * (1.0 - float(k) / 12.0)
		var x := spine_x - w if spine_x > 0.0 else 0.0
		ci.draw_rect(Rect2(x, 0.0, w, size.y), Color(0.25, 0.18, 0.1, 0.02))


## (asked of the part that answers `book_page_state`, else the book's own, [method _page_state_own])
func _page_state(_page: int) -> String:
	var by := _answer("book_page_state")
	return by.call("book_page_state", _page) if by != null else _page_state_own(_page)


## Anything else a page's picture depends on, so the page redraws when it changes. Nothing, in print.
func _page_state_own(_page: int) -> String:
	return ""


## (asked of the part that answers `book_ink_for`, else the book's own, [method _ink_for_own])
func _ink_for(_w: Dictionary) -> Color:
	var by := _answer("book_ink_for")
	return by.call("book_ink_for", _w) if by != null else _ink_for_own(_w)


## The color word [param _w] is set in. One ink, in print.
func _ink_for_own(_w: Dictionary) -> Color:
	return _ink


## (asked of the part that answers `book_leaf_bend`, else the book's own, [method _leaf_bend_own])
func _leaf_bend(a: float) -> Vector2:
	var by := _answer("book_leaf_bend")
	return by.call("book_leaf_bend", a) if by != null else _leaf_bend_own(a)


## How a turning leaf bends at angle [param a] (0 lying right, PI lying left): `(curl, lift)` - paper curls over the
## spine and swells off it. The swell is along the leaf's own normal, which points down once the leaf is past
## vertical, so the lift is signed by side (0 at vertical, so continuous); unsigned it sank the landing leaf under
## the page it covers.
func _leaf_bend_own(a: float) -> Vector2:
	if bool(setting("boards")):
		return Vector2.ZERO
	return Vector2(1.1 * sin(a), 0.05 * (1.0 - sin(a)) * (1.0 if a < PI * 0.5 else -1.0))


## (asked of the part that answers `book_turn_lead`, else the book's own, [method _turn_lead_own])
func _turn_lead() -> float:
	var by := _answer("book_turn_lead")
	return by.call("book_turn_lead") if by != null else _turn_lead_own()


## How long before the next spread's first word the leaf starts to turn: [constant TURN_LEAD], so it lands as the word
## is said. A format that rests the voice for its turn starts it earlier, as the rest begins.
func _turn_lead_own() -> float:
	return BookKit.TURN_LEAD


## (asked of the part that answers `book_spread_wanted`, else the book's own, [method _spread_wanted_own])
func _spread_wanted(want: int) -> int:
	var by := _answer("book_spread_wanted")
	return by.call("book_spread_wanted", want) if by != null else _spread_wanted_own(want)


## The spread to show, given [param want], the one the reading is on. That one, in print; a format with pages the
## voice never reads (a pop-up book's sources) turns to them once the reading is done.
func _spread_wanted_own(want: int) -> int:
	return want


## (asked of the part that answers `book_fade_out`, else the book's own, [method _fade_out_own])
func _fade_out(bookend: float) -> float:
	var by := _answer("book_fade_out")
	return by.call("book_fade_out", bookend) if by != null else _fade_out_own(bookend)


## The picture's brightness through the second half of the show, given the Director's [param bookend] (its fade over
## the whole outro hold). That, in print; a format with something to show at the end keeps it lit until then.
func _fade_out_own(bookend: float) -> float:
	return bookend


## (asked of the part that answers `book_turn_ready`, else the book's own, [method _turn_ready_own])
func _turn_ready() -> bool:
	var by := _answer("book_turn_ready")
	return by.call("book_turn_ready") if by != null else _turn_ready_own()


## May the leaf turn now? Always, in print. A format with something lifted off the page (a notebook's
## photo) holds the turn until it has settled back.
func _turn_ready_own() -> bool:
	return true


## (asked of the part that answers `book_glyph_xform`, else the book's own, [method _glyph_xform_own])
func _glyph_xform(_i: int, _k: int, _at: Vector2, _page: int) -> Transform2D:
	var by := _answer("book_glyph_xform")
	return by.call("book_glyph_xform", _i, _k, _at, _page) if by != null else _glyph_xform_own(_i, _k, _at, _page)


## Where glyph [param _k] of word [param _i] is drawn, given its typeset origin [param _at]:
## Identity to set it exactly there, which is what type does.
func _glyph_xform_own(_i: int, _k: int, _at: Vector2, _page: int) -> Transform2D:
	return Transform2D.IDENTITY


## (asked of the part that answers `book_draw_overlay`, else the book's own, [method _draw_overlay_own])
func _draw_overlay(_ci: CanvasItem, _pg: Dictionary) -> void:
	var by := _answer("book_draw_overlay")
	if by != null:
		by.call("book_draw_overlay", _ci, _pg)
	else:
		_draw_overlay_own(_ci, _pg)


## Anything laid on the page after its pictures. Nothing, in print.
func _draw_overlay_own(_ci: CanvasItem, _pg: Dictionary) -> void:
	pass


## (asked of the part that answers `book_decorate_word`, else the book's own, [method _decorate_word_own])
func _decorate_word(_ci: CanvasItem, _i: int, _w: Dictionary, _ink_col: Color) -> void:
	var by := _answer("book_decorate_word")
	if by != null:
		by.call("book_decorate_word", _ci, _i, _w, _ink_col)
	else:
		_decorate_word_own(_ci, _i, _w, _ink_col)


## Anything drawn with a word beyond its letters. Print draws nothing.
func _decorate_word_own(_ci: CanvasItem, _i: int, _w: Dictionary, _ink_col: Color) -> void:
	pass


## (asked of the part that answers `book_underline`, else the book's own, [method _underline_own])
func _underline(ci: CanvasItem, at: Vector2, width: float, col: Color, _salt: int) -> void:
	var by := _answer("book_underline")
	if by != null:
		by.call("book_underline", ci, at, width, col, _salt)
	else:
		_underline_own(ci, at, width, col, _salt)


## A line under [param width] of text from [param at]: a plain rule, in print.
func _underline_own(ci: CanvasItem, at: Vector2, width: float, col: Color, _salt: int) -> void:
	ci.draw_line(at, at + Vector2(width, 0.0), col, 1.6, true)


## Debug line for probes.
func debug_line() -> String:
	return debug_line_own() + String(asked("book_debug_more", [], ""))


func debug_line_own() -> String:
	if _layout == null:
		return "no layout"
	var r := _reading()
	return "spread %d/%d turn %.2f arc %.2f reading %s" % [_spread, _layout.spreads(),
		_turn_k(), float(asked("book_arc", [], 0.0)), str(r)]


## The painted cover's drawing surface: the format draws it.
class CoverCanvas:
	extends Node2D
	var book = null

	func _draw() -> void:
		if book != null:
			book.draw_cover(self)


## One page target's drawing surface. It holds no state of its own beyond which page and
## which highlight it shows; the format does the drawing.
class PageCanvas:
	extends Node2D
	var book = null
	var page := -1
	var hl := {}

	func _draw() -> void:
		if book != null:
			book.draw_page(self, page, hl)
