extends FormatPart
class_name BoundBookPart

## BoundBookPart - the book bound: its desk, the book's make, its leaves, the leaf turned as the reading reaches the next spread
## and the cover opened: a part of every book's definition, after its pages ([BookPagesPart], `the_pages`) and before the page
## drawn ([BookPagePart], `the_page`), whose page targets its leaves show.
##
## Real 3D: the stage SubViewport has a world of its own, the definition's [WorldPart] (its root, environment and eye, the lens
## long: a wide one stood close makes every downstroke converge on one vanishing point, so roman type leans like italics toward
## the frame's edges), so the book is geometry in it: a lamp, a desk, the book, and three leaves (the left page, the right page,
## and the one being turned), each leaf a subdivided plane bent by `LEAF_SHADER` into the gutter curve and, while turning, rolled
## over the spine with a curl.
##
## THE BOOK IS A PROP IN A ROLE ([PropMakes], its `role`: `bound_book` a clothbound book, `composition_book` a composition book's
## marbled boards and taped spine; the same make a desk's books lie closed as, [BookMake]), its make chosen on the note's Props
## card ([BookProps], kept in its `makes`; else the set's `makes`, else the role's own) and played where it has the parts and
## faces the role needs; another chosen while the note plays is built on a worker and stood in place of the one before. It is
## built lying open and stood in the book's frame by [method place]: its `back board` a case half wide, its top where the blocks
## stand, its left edge the spine. What lies left of the spine hangs off one pivot there, folded over the right half while the
## book is closed. THE BOARDS ARE ONE CASE, BOUND AT THE SPINE ([method case_spine], [method _place_case]): a spine panel of the
## make's own cloth as wide as the shut book is thick, hinged to both boards - upright across the book's back while it is shut,
## its title along it, flat under the gutter while it lies open, each board that half its width out from the spine. Its `block
## left` and `block right` are the page blocks, each made a block of the book's own size that the surface thickens on the read
## side as the chapter goes by ([method _place_leaves_own]). THE BOOK WEARS ITS MAKE AS WRITTEN, as the Props card pictures it:
## its cloth is the make's, changed by choosing or refining the book there, never by the session. THE COVER'S WORDS ARE ON THE
## MAKE'S FACES: the title on its `title` face and the author on its `author`, each as large as fits its face up to the cover's
## own size. A make with a `label` part has them written in the cover's font (a hand's, where one answers `book_cover_font`) in
## black ink; one without has them in gilt.
##
## A cover painted for the chapter (`<!-- image (cover): -->`, [member BookLayout.cover], or a format's own, [method fit_cover])
## is laid on the front board in place of the gilt on cloth, composed by [method draw_cover] - never painted over: the title and
## subtitle in a band across the top, the author in one across the foot, and the picture whole in the room between them ([method
## cover_plan], the `cover_*` settings). A picture on a plain ground lends the cover its ground and may fill the room; its
## subject, or a picture painted to its edges, is kept to `cover_most` of the room.
##
## A book in another hand (one written in a hand, a pop-up book) answers its `book_*` questions (the world built, the leaves
## placed, the opening, the turn). A book a pen writes in has its leaf turned where the pen's plan turns it (`book_leaf_turn`, a
## pure function of show time), and tells how high a resting leaf lies ([method leaf_height]) for the pen to write on it. How it
## is seen is its framing's ([BookFramingPart]) and its page camera's ([PageCameraPart]).
##
## Test: tests/format/format_parts_check.gd, tests/format/notebook_check.gd, tests/format/popup_check.gd,
## tests/world/bound_book_unit.gd (a make stood in the book's frame); its pixels tests/format/book_look_probe.gd.

## How the book is turned - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"boards": {"label": "Boards", "type": "bool", "default": false,
		"blurb": "Whether its pages are boards, which turn flat: no curl over the spine, no swell off it."},
	"role": {"label": "Its make", "type": "text", "default": "bound_book",
		"blurb": "The role whose make the book is: `bound_book` a clothbound book with a gilt title, `composition_book` a composition book's marbled boards, its spine taped, its name written on its paper label."},
	"makes": {"label": "Played by", "type": "map", "default": {}, "note": true,
		"blurb": "The prop that plays the book's role, `{role: its make}` - chosen on the Props card ([BookProps]); the role left out is played by its own."},
	"opens": {"label": "Opens", "type": "bool", "default": true,
		"blurb": "Whether the book starts closed, its cover seen, and opens to the first spread: off, it lies open from the start."},
	"cover_title": {"label": "Cover title band", "type": "num", "default": 0.22,
		"blurb": "The share of a painted cover's height kept across its top for the title and subtitle: the picture never enters it."},
	"cover_author": {"label": "Cover author band", "type": "num", "default": 0.11,
		"blurb": "The share of a painted cover's height kept across its foot for the author: the picture never enters it."},
	"cover_margin": {"label": "Cover picture margin", "type": "num", "default": 0.06,
		"blurb": "The space kept round a painted cover's picture inside the room between the bands, a share of the cover's width."},
	"cover_most": {"label": "Cover subject most", "type": "num", "default": 0.84,
		"blurb": "The largest share of its room, each way, a cover's subject takes: a picture on a plain ground may fill the room where its subject stays inside this; one painted to its edges is its own subject."},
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
// (the page drawn's _page_pad). 0 in a book, so the leaf is exactly the page.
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

// how far from the spine the paper rolls into the binding (page widths)
const float CURL_INTO = 0.12;
// how many steps the roll's length is measured in
const int ROLL_STEPS = 16;

// The paper rolling into the binding: met upright at the spine, out to flat over CURL_INTO, a quarter of an ellipse as tall as the
// leaf's block stands over the spine - never a sharp V at the seam. Where the paper s from the spine lies across it (0 the spine,
// 1 where it lies flat), BY THE PAPER'S OWN LENGTH: what is printed on a page goes down into the crease with its paper, as a sheet
// printed flat and then bound does, never smeared up the roll's wall.
float roll_at(float s) {
	float want = clamp(s / CURL_INTO, 0.0, 1.0);
	float tall = abs(base_y - spine_y);
	float whole = 0.0;
	for (int i = 0; i < ROLL_STEPS; i++) {
		float u = (float(i) + 0.5) / float(ROLL_STEPS) * 1.5707963;
		whole += length(vec2(CURL_INTO * sin(u), tall * cos(u)));
	}
	float goal = want * whole;
	float run = 0.0;
	for (int i = 0; i < ROLL_STEPS; i++) {
		float u = (float(i) + 0.5) / float(ROLL_STEPS) * 1.5707963;
		float d = length(vec2(CURL_INTO * sin(u), tall * cos(u)));
		if (run + d >= goal) {
			return 1.0 - cos((float(i) + (goal - run) / max(d, 1e-6)) / float(ROLL_STEPS) * 1.5707963);
		}
		run += d;
	}
	return 1.0;
}

// Where the paper s from the spine lies, (across, up): its center line rolled into the binding ([method leaf_rise] is the roll's
// height, line for line). Both leaves reach a hair past the spine, so no crack ever opens between them for the cloth to show
// through. ALONG THE LEAF'S OWN DIRECTION at the spine, not along world x: a turning leaf that has swung over is flipped, and a
// world-x overlap put its landed text 0.012 to the side of the flat page that takes over from it - the text jumped as every turn
// finished.
vec2 leaf_at(float s) {
	float g = s < CURL_INTO ? roll_at(s) : 1.0;
	vec2 p = profile(s < CURL_INTO ? g * CURL_INTO : s);
	float rise = mix(spine_y, base_y, sqrt(1.0 - (1.0 - g) * (1.0 - g)));
	return vec2(p.x - 0.006 * cos(angle), p.y - 0.006 * sin(angle) + rise);
}

void vertex() {
	float s = (side > 0.0 ? UV.x : 1.0 - UV.x) * (1.0 + ext);
	vec2 p = leaf_at(s);
	// (lit by the way the paper really faces, down the roll too: the light falls off into the crease on the print and the white
	// paper alike)
	vec2 t = normalize(leaf_at(s + 0.004) - p);
	float z = mix(-(page_h * 0.5 + ext_top), page_h * 0.5 + ext_bot, UV.y);
	VERTEX = vec3(p.x * side, p.y, z);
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
var _stack_l: Node3D             # the make's page blocks, each a block of the book's own size (BLOCK) at scale 1
var _stack_r: Node3D
var _make: Node3D                # the book's make, stood in the book's frame ([method place])
var _boards: Array = []          # ...its boards' meshes: their cloth the session's where the make is the role's own
var _own := false                # whether the make is the role's own
var _label_box := AABB()         # where its `label` lies (the book's units), none without one
var _faces := {}                 # its faces in the book's frame ([method place]): name -> `{xf, size, node}`
var _hung: Array = []            # what it hung under the pivot and the stacks: taken down when another make stands
var _stood := ""                 # the role and the choice it stands for
var _make_task := -1             # another make being built on a worker, -1 for none
var _make_box := {}              # ...what it built: `{b, geo}`
var _pivot: Node3D               # hinges the whole left half of the book at the spine
var _case_l: Node3D              # ...its front board and the cover's words under it, out from the spine as the case opens
var _spine: Node3D               # the case's spine panel, hinged to both boards ([method _place_case])
var _spine_label: Label3D        # ...the title along it
var _case := {}                  # the panel as built ([method case_spine]): `{node, xf, long, thick, deep}`
var _case_thick := 0.03          # ...its thickness and half its length, and whether the leaves are bare paper (no boards), as
var _case_half := 0.04           # a frame reads them ([method _place_case], [method _place_leaves_own])
var _bare_leaves := false
var _make_at := Vector3.ZERO     # where the make stands with the book shut: its back board's edge at the spine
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

var _spread := 0                 # the spread lying open
var _turn_t := -1.0              # >= 0 while a leaf is turning
var _turn_to := 0
var _laid: Object = null         # the layout the spread was last kept to


## This bound book, for a part that answers its questions and places things on its pages.
func the_bound_book() -> Object:
	return self


## The pages typeset (the part that answers `the_pages`): what is laid out and where the reading is.
var typeset: Object:
	get:
		if _typeset == null and format != null:
			_typeset = format.answerer("the_pages")
		return _typeset
var _typeset: Object = null

## The page drawn (the part that answers `the_page`): the page targets its leaves show.
var drawn: Object:
	get:
		if _drawn == null and format != null:
			_drawn = format.answerer("the_page")
		return _drawn
var _drawn: Object = null


## The part that answers book question [param q] (a hand's, a pop-up book's: its method of that name), null where none does
## and the bound book's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}


# --- mount -------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	super.mount(st)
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
	_root3 = format.world_root
	_env = format.world_env
	_cam = format.world_camera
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
	desk.position = Vector3(0.0, DESK_Y, 0.0)
	_book.add_child(desk)
	_desk_plane = desk

	# The book in two halves, because it opens: the left half (front cover, left-hand block and left leaf) hangs off one pivot
	# at the spine, folded over the right half at the start of a session and swung open to the first spread (see [method
	# _open_now]).
	_pivot = Node3D.new()
	_book.add_child(_pivot)
	_case_l = Node3D.new()
	_pivot.add_child(_case_l)
	_spine = Node3D.new()
	_book.add_child(_spine)
	_stack_l = Node3D.new()
	_pivot.add_child(_stack_l)
	_stack_r = Node3D.new()
	_book.add_child(_stack_r)
	var front := _stand_make()
	# The cover's words lie on the cover's underside, facing down, reading toward the far edge, so when the pivot folds the
	# half over (a half turn about the spine) they face up and read the right way: the title, and the author much smaller.
	_cover_label = Label3D.new()
	var cf := _cover_font()
	_cover_label.font = cf
	_cover_label.pixel_size = 0.0016
	_cover_label.modulate = Color(0.88, 0.74, 0.44)
	_cover_label.outline_size = 0
	_cover_label.double_sided = false
	_cover_label.shaded = true
	_case_l.add_child(_cover_label)
	_cover_author = Label3D.new()
	_cover_author.font = cf
	_cover_author.pixel_size = 0.0016
	_cover_author.modulate = Color(0.88, 0.74, 0.44, 0.85)
	_cover_author.outline_size = 0
	_cover_author.double_sided = false
	_cover_author.shaded = true
	_case_l.add_child(_cover_author)
	# ...and the title along the spine, read from the head to the foot with the book lying shut
	_spine_label = Label3D.new()
	_spine_label.font = cf
	_spine_label.pixel_size = SPINE_PX
	_spine_label.modulate = Color(0.88, 0.74, 0.44)
	_spine_label.outline_size = 0
	_spine_label.double_sided = false
	_spine_label.shaded = true
	_spine.add_child(_spine_label)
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
	_cover_plate.visible = false
	_case_l.add_child(_cover_plate)
	_place_cover(front)

	_leaf_l = _leaf(-1.0)
	_book.remove_child(_leaf_l)
	_pivot.add_child(_leaf_l)
	_leaf_r = _leaf(1.0)
	_leaf_t = _leaf(1.0)
	_leaf_t.visible = false


## The page blocks as last placed: (left top, left thickness, right top, right thickness), for anything
## that must sit at a sheet's height inside one.
var _stack_depth := Vector4.ZERO
## Where the page blocks stand, and where every leaf meets the spine (the book's units).
const FLOOR_Y := -0.043
## Where the desk of the book's own world lies under it (the book's units).
const DESK_Y := -0.075
const SPINE_Y := FLOOR_Y + 0.012
## A make's back board is made this wide (the book's units: a page is 1 wide), and each of its page blocks this size at scale 1,
## the surface's to thicken ([method _place_leaves_own]).
const CASE_W := 1.06
const BLOCK := Vector3(0.985 - BookKit.STACK_GAP, 0.02, BookKit.PAGE_H - 0.01)


## The role's make ([PropMakes]: [method _choice]) built and stood in the book's frame ([method place]): what lies left of the
## spine hung off the pivot, each page block in its stack, the boards kept to be dressed. Hands back where its front board lies
## (the book's units).
func _stand_make() -> AABB:
	var role := String(setting("role"))
	var choice := _choice(role)
	_stood = "%s|%s" % [role, choice]
	_own = choice.is_empty()
	var got := built(role, choice)
	_stand_case(got["case"])
	return _hang_make(got["b"], got["geo"])


## Role [param role]'s make for [param choice] built and placed ([method place]), touching no tree: `{b, geo}`.
static func built(role: String, choice: Dictionary) -> Dictionary:
	var b := PropMakes.made(role, choice, hash([role, "book"])) if PropMakes.ROLES.has(role) else {}
	var geo := place(b)
	return {"b": b, "geo": geo, "case": case_spine(role, choice, geo)}


## The case's spine for role [param role]'s make [param choice] stood as [param geo] ([method place]): a panel built as any prop
## is ([Props]) in the make's own cloth - its `spine` part's material, else that of what wraps its boards at the spine, else its
## back board's - as long as the boards, as thick as they are and as wide as the shut book is thick ([constant CASE_GAP]) between
## the boards' middles, its long edges round. `{node, xf, long, thick, deep}`: its node, where that stands with the panel lying
## flat round the origin (the book's units), the width between its two hinges, the boards' thickness and its length along the
## spine; {} where there is no make. Touches no tree.
static func case_spine(role: String, choice: Dictionary, geo: Dictionary) -> Dictionary:
	if geo.is_empty():
		return {}
	var sp := PropMakes.spec(role, choice, hash([role, "book"]))
	var back: AABB = geo["back"]
	var k := (geo["frame"] as Transform3D).basis.x.length()
	var thick := back.size.y
	var long := CASE_GAP + thick
	var parts: Array = (sp.get("thing", {}) as Dictionary).get("parts", []) if sp.get("thing") is Dictionary else []
	var like := _spine_like(parts)
	# (written in centimeters at the make's own size)
	var cm := 100.0 / maxf(k, 1e-6)
	var own := float((like.get("size") as Array)[1]) if not like.is_empty() and String(like.get("name", "")) != "back board" \
		and String(like.get("name", "")) != "spine" else thick * cm
	var part := {"shape": "box", "at": [0.0, 0.0, 0.0], "size": [long * cm + own, own, back.size.z * cm],
		"round": own * 0.5 * SPINE_ROUND, "material": like.get("material", "")}
	var safe := Props.sanitize({"things": [{"name": "a spine", "parts": [part]}],
		"materials": sp.get("materials", {})}, ["#888888"])
	if (safe["things"] as Array).is_empty():
		return {}
	var b := Props.build((safe["things"] as Array)[0], safe["materials"], hash([role, "spine"]))
	var node: Node3D = b.get("node")
	if node == null:
		return {}
	var box := _box_of(node, node)
	var fit := back.size.z / maxf(box.size.z, 1e-6)
	return {"node": node, "long": long, "thick": thick, "deep": back.size.z,
		"xf": Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * fit), Vector3(0.0, 0.0, back.get_center().z) - box.get_center()
			* fit)}


## The part of [param parts] (a make as written) whose cloth the case's spine wears: its `spine`; else the box lying lowest that
## reaches the spine (a tape wrapped round the boards there), the blocks apart; else its `back board`. {} where it has none.
static func _spine_like(parts: Array) -> Dictionary:
	var best := {}
	var low := INF
	var back := {}
	for p in parts:
		if not (p is Dictionary) or String((p as Dictionary).get("shape", "")) != "box":
			continue
		var d: Dictionary = p
		var nm := String(d.get("name", ""))
		if nm == "spine":
			return d
		if nm == "back board":
			back = d
		if nm in ["block left", "block right"] or not (d.get("at") is Array) or not (d.get("size") is Array) \
				or (d["at"] as Array).size() < 3 or (d["size"] as Array).size() < 3:
			continue
		var x := float(d["at"][0])
		var half := float(d["size"][0]) * 0.5
		if absf(x - half) < 0.05 or absf(x + half) < 0.05:
			if float(d["at"][1]) < low - 1e-4:
				low = float(d["at"][1])
				best = d
	return best if not best.is_empty() else back


## Built make [param b] stood as [param geo] places it: hung in the book, its boards, label and faces kept. Where its front board
## lies (the book's units).
func _hang_make(b: Dictionary, geo: Dictionary) -> AABB:
	_faces = {}
	_boards = []
	_label_box = AABB()
	if geo.is_empty():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return AABB(Vector3(-CASE_W, FLOOR_Y - 0.03, -0.8), Vector3(CASE_W, 0.03, 1.6))
	_make = b["node"]
	_make.transform = geo["frame"]
	_make_at = _make.position
	_book.add_child(_make)
	# (the make's own spine strip stands for the case's panel while it lies as a closed prop: here the panel is the spine)
	if geo.get("spine") is Node3D:
		(geo["spine"] as Node3D).visible = false
	for f in geo["fold"]:
		_hang(f[0], _case_l, f[1])
		_hung.append(f[0])
	var stacks := {"block left": _stack_l, "block right": _stack_r}
	for k in geo["blocks"]:
		_hang(geo["blocks"][k][0], stacks[k], geo["blocks"][k][1])
		_hung.append(geo["blocks"][k][0])
	_boards = geo["boards"]
	_label_box = geo["label"]
	_faces = geo["faces"]
	return geo["front"]


## The make chosen for role [param role]: the book's own `makes` (the note's, from the Props card), else its set's; none (the
## role's own) where neither names one.
func _choice(role: String) -> Dictionary:
	var own: Variant = (setting("makes") as Dictionary).get(role, {}) if setting("makes") is Dictionary else {}
	if PropMakes.valid_for(role, own) and not (own as Dictionary).is_empty():
		return own
	var sp = format.part_by("set") if format != null else null
	var makes: Variant = sp.setting("makes") if sp != null else {}
	var c: Variant = (makes as Dictionary).get(role, {}) if makes is Dictionary else {}
	return c if PropMakes.valid_for(role, c) else {}


## The note chose another make: built on a worker (at once while a render waits, or off the tree) and stood in place of the one
## before ([method _land_make]).
func settings_changed() -> void:
	if _book == null:
		return
	var role := String(setting("role"))
	var choice := _choice(role)
	var key := "%s|%s" % [role, choice]
	if key == _stood or _make_task >= 0:
		return
	_stood = key
	_make_box = {}
	var box := _make_box
	var made := func() -> void: box.merge(built(role, choice))
	if ShowFeed.render_waits() or not is_inside_tree():
		made.call()
		_make_task = -2
		_land_make()
		return
	_make_task = WorkerThreadPool.add_task(made, false, "a book's make")


## The make built on the worker stood in place of the one before: the old one taken down, the new one hung and dressed, the
## cover's words placed on its faces and fitted again; then a make chosen meanwhile, if another.
func _land_make() -> void:
	if _make_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_make_task)
	_make_task = -1
	if _make_box.is_empty():
		return
	for n in _hung:
		if is_instance_valid(n):
			(n as Node).queue_free()
	_hung = []
	if _make != null and is_instance_valid(_make):
		_make.queue_free()
	_make = null
	_own = _choice(String(setting("role"))).is_empty()
	_stand_case(_make_box.get("case", {}))
	var front := _hang_make(_make_box["b"], _make_box["geo"])
	_make_box = {}
	_cover_label.modulate = Color(0.88, 0.74, 0.44)
	_cover_author.modulate = Color(0.88, 0.74, 0.44, 0.85)
	_cover_label.font = _cover_font()
	_cover_author.font = _cover_label.font
	if _labeled():
		_dress_label()
	_place_cover(front)
	settings_changed()


func _exit_tree() -> void:
	if _make_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_make_task)
	_make_task = -1


## The cover's words where the make's faces are (`title`, `author`), lifted a hair off them - on [param front] (where its front
## board lies) where it has no such face - and the painted cover's plate on that board.
func _place_cover(front: AABB) -> void:
	var mid := front.get_center()
	var under := front.position.y
	var lift := 0.0007 if _labeled() else 0.0015
	var down := Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0))
	_cover_label.transform = _on_face("title", lift, Transform3D(down, Vector3(mid.x, under - lift, mid.z - 0.22)))
	_cover_author.transform = _on_face("author", lift, Transform3D(down, Vector3(mid.x, under - lift, mid.z + 0.56)))
	_cover_plate.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), PI), Vector3(mid.x, under - 0.0011, mid.z))
	_fit_cover()


## Where words set on the make's face [param name] lie (the book's frame): its middle, square to it, [param lift] out of it;
## [param otherwise] where it has no such face.
func _on_face(name: String, lift: float, otherwise: Transform3D) -> Transform3D:
	if not _faces.has(name):
		return otherwise
	var xf: Transform3D = (_faces[name] as Dictionary)["xf"]
	return Transform3D(xf.basis.orthonormalized(), xf.origin) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, lift))


## The cover's words each as large as fits its face, up to the cover's own sizes: the title 80 (64 on a label), the author 40.
func _fit_cover() -> void:
	if _cover_label == null:
		return
	_cover_label.font_size = _fitted(_cover_label, _cover_title, 64 if _labeled() else 80, "title")
	_cover_author.font_size = _fitted(_cover_author, _cover_by, 40, "author")
	_fit_spine()


## The size [param text] is set at on face [param face] in [param label]'s font: [param most], or less where it would outrun the
## face (24 at least); [param most] where the make has no such face.
func _fitted(label: Label3D, text: String, most: int, face: String) -> int:
	if not _faces.has(face) or label.font == null or text.is_empty():
		return most
	var room: Vector2 = (_faces[face] as Dictionary)["size"]
	var w := label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, most).x * label.pixel_size
	var tall := label.font.get_height(most) * label.pixel_size
	return int(clampf(float(most) * minf(room.x / maxf(w, 0.001), room.y / maxf(tall, 0.001)), 24.0, float(most)))


## [param n] taken from where it hangs and hung under [param parent] at [param xf].
static func _hang(n: Node3D, parent: Node3D, xf: Transform3D) -> void:
	if n.get_parent() != null:
		n.get_parent().remove_child(n)
	n.transform = xf
	parent.add_child(n)


## Built make [param b] ([method PropMakes.made]) stood in the book's frame, touching no tree: its `back board` made [constant
## CASE_W] wide, its top at [constant FLOOR_Y], its left edge the spine (x = 0) and its middle at z = 0. Hands back `frame` (the
## make's node's transform in the book's frame), `fold` (each mesh lying left of the spine with where it lies in the book's frame,
## `[mesh, xf]`: the pivot carries it), `blocks` (`block left` and `block right` each `[node, xf]`, xf making it a [constant
## BLOCK] centered on its stack's origin), `boards` (the `front board`'s and `back board`'s meshes), `front` (where the front
## board lies), `back` (where the back board lies), `spine` (its own `spine` part's node, null without one), `label` (where a
## `label` lies, none without one) and `faces` (each face by its name: `{xf, size, node}` - where
## its middle lies and which way it faces in the book's frame, its size there, and its mesh); {} for a make with no back board.
static func place(b: Dictionary) -> Dictionary:
	var root: Node3D = b.get("node")
	if root == null:
		return {}
	var named := {}
	for w in b.get("works", []):
		var nm := String(((w as Dictionary).get("work", {}) as Dictionary).get("name", ""))
		if not nm.is_empty() and not named.has(nm):
			named[nm] = w["node"]
	if not named.has("back board"):
		return {}
	var back := _box_of(named["back board"], root)
	var s := CASE_W / maxf(back.size.x, 1e-5)
	var frame := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * s),
		Vector3(0.0, FLOOR_Y, 0.0) - Vector3(back.position.x, back.end.y, back.get_center().z) * s)
	var blocks := {}
	var skip := {}
	for k in ["block left", "block right"]:
		if named.has(k):
			var n: Node3D = named[k]
			var box := frame * _box_of(n, root)
			blocks[k] = [n, Transform3D(Basis.IDENTITY.scaled(BLOCK / box.size.max(Vector3.ONE * 1e-5)), Vector3.ZERO)
				* Transform3D(Basis.IDENTITY, -box.get_center()) * frame * _chain(n, root)]
			skip[n] = true
	var fold: Array = []
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		if _under(mi, skip, root):
			continue
		var xf := frame * _chain(mi, root)
		if (xf * (mi as MeshInstance3D).get_aabb()).get_center().x < 0.0:
			fold.append([mi, xf])
	var boards: Array = []
	# (and its spine, where it has one: hidden while it lies open, it is the same cloth - [BookMake])
	for k in ["front board", "back board", "spine"]:
		if named.has(k):
			boards.append_array((named[k] as Node).find_children("*", "MeshInstance3D", true, false))
	# (its faces too)
	for f in b.get("faces", []):
		if (f as Dictionary).get("node") is MeshInstance3D:
			boards.append((f as Dictionary)["node"])
	var front := frame * _box_of(named["front board"], root) if named.has("front board") \
		else AABB(Vector3(-CASE_W, FLOOR_Y - 0.03, -0.8), Vector3(CASE_W, 0.03, 1.6))
	var faces := {}
	for f in b.get("faces", []):
		var fd: Dictionary = f
		var nm := String(fd.get("name", ""))
		var mi: Node3D = fd.get("node")
		if nm.is_empty() or mi == null or faces.has(nm):
			continue
		var xf := frame * _chain(mi, root) * (fd.get("xform", Transform3D.IDENTITY) as Transform3D)
		var size: Vector2 = (fd.get("part", {}) as Dictionary).get("size", Vector2.ZERO)
		faces[nm] = {"xf": xf, "size": Vector2(size.x * xf.basis.x.length(), size.y * xf.basis.y.length()) * 0.01, "node": mi}
	return {"frame": frame, "fold": fold, "blocks": blocks, "boards": boards, "front": front, "back": frame * back,
		"spine": named.get("spine"),
		"label": frame * _box_of(named["label"], root) if named.has("label") else AABB(), "faces": faces}


## Where [param n] stands in [param top]'s own space: through every node between, its own place with them.
static func _chain(n: Node, top: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != null and at != top and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf


## Where [param n]'s meshes lie in [param top]'s own space.
static func _box_of(n: Node, top: Node3D) -> AABB:
	var box := AABB()
	var first := true
	var list: Array = [n] if n is MeshInstance3D else []
	list.append_array(n.find_children("*", "MeshInstance3D", true, false))
	for mi in list:
		if (mi as MeshInstance3D).mesh == null:
			continue
		var b := _chain(mi, top) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## Whether [param n] is one of [param nodes] or hangs under one, below [param top].
static func _under(n: Node, nodes: Dictionary, top: Node) -> bool:
	var at := n
	while at != null and at != top:
		if nodes.has(at):
			return true
		at = at.get_parent()
	return false


## How many strips a leaf's sheet is cut into across its roll into the binding, across the rest of it, and along it.
const LEAF_CUTS := Vector3i(18, 40, 30)


## A leaf's sheet for [constant LEAF_SHADER] to bend: a grid whose points say only where they are across and along the leaf (UV),
## cut fine across the roll into the binding - on the spine's side, [param side] (1 a right leaf, -1 a left) - where the paper
## turns most. [param ext] is the page target's margin past the leaf's edge (page widths). Pure.
static func leaf_mesh(side: float, ext: float) -> ArrayMesh:
	var roll := CURL_INTO / (1.0 + ext)
	var us := PackedFloat32Array()
	for i in LEAF_CUTS.x:
		us.append(roll * float(i) / float(LEAF_CUTS.x))
	for i in LEAF_CUTS.y + 1:
		us.append(lerpf(roll, 1.0, float(i) / float(LEAF_CUTS.y)))
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	var across := us.size()
	for r in LEAF_CUTS.z + 1:
		var along := float(r) / float(LEAF_CUTS.z)
		for u in us:
			var x := u if side > 0.0 else 1.0 - u
			v.append(Vector3(x - 0.5, 0.0, (along - 0.5) * BookKit.PAGE_H))
			uv.append(Vector2(x, along))
	for r in LEAF_CUTS.z:
		for c in across - 1:
			var a := r * across + c
			var b := a + across
			idx.append_array([a, a + 1, b, a + 1, b + 1, b] if side > 0.0 else [a, b, a + 1, a + 1, b, b + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _leaf(side: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = leaf_mesh(side, drawn._page_pad() / BookLayout.PAGE.x)
	var sh := Shader.new()
	sh.code = LEAF_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("side", side)
	mat.set_shader_parameter("page_h", BookKit.PAGE_H)
	# the page target's margin, in page widths: what hangs off a page shows past the leaf's edge
	mat.set_shader_parameter("ext", drawn._page_pad() / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_top", drawn._page_pad_top() / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_bot", drawn._page_pad_bottom() / BookLayout.PAGE.x)
	m.material_override = mat
	# The shader moves every vertex; without a generous AABB the leaf is culled mid-turn.
	m.custom_aabb = AABB(Vector3(-1.2, -0.2, -BookKit.PAGE_H), Vector3(2.4, 1.5, BookKit.PAGE_H * 2.0))
	_book.add_child(m)
	return m


func begin_session() -> void:
	super.begin_session()
	# the gilt title in a color that belongs to the cloth: lighter, warmer, never white
	_cover_label.modulate = Color(0.88, 0.74, 0.44)
	if _labeled():
		_dress_label()
	_reset_turn()


func release() -> void:
	super.release()
	_reset_turn()


func bind_captions(subs) -> bool:
	super.bind_captions(subs)
	_reset_turn()
	return false


func _reset_turn() -> void:
	_spread = 0
	_turn_t = -1.0


func owns_bookend() -> bool:
	return true


func advance(_features, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if _make_task >= 0 and WorkerThreadPool.is_task_completed(_make_task):
		_land_make()
	# The book fades in on its own, quickly: the Director's fade-in lasts the whole intro hold. The
	# Director's value still brings the ending down.
	var t := maxf(format.feed.show_time(), 0.0)
	var slen := format.feed.show_length()
	var b := _fade_out(bookend)
	if slen <= 0.0 or t < slen * 0.5:
		b = clampf(t / FADE_IN, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	_env.adjustment_brightness = clampf(b * format.feed.live_fade, 0.0, 1.0)
	var lay: BookLayout = typeset._layout
	if lay == null:
		return
	if lay != _laid:
		# typeset again: the same text keeps its spread, a new one opens at the first
		_laid = lay
		_spread = clampi(_spread if typeset._reflowed else 0, 0, maxi(0, lay.spreads() - 1))
	_refresh_cover()
	_tick_turn(delta)
	_place_leaves()


# --- the leaf ------------------------------------------------------------------

func _spread_of_word(li: int) -> int:
	var lay: BookLayout = typeset._layout
	if li < 0 or li >= lay.words.size():
		return _spread
	return int((lay.words[li] as Dictionary)["page"]) / 2


## Turn when the voice is about to arrive: the spread to show is decided from the next word and its start
## time, so the leaf is over by the time it is spoken. A jump of more than one spread (a restart, a
## reflow) is not a turn and simply lands. Where a part plans the turns (`book_leaf_turn`: a pen's), the leaf is where its
## plan has it.
func _tick_turn(delta: float) -> void:
	var planned: BookKit.LeafTurn = format.asked("book_leaf_turn", [], null) if format != null else null
	if planned != null:
		var last := maxi(0, (typeset._layout as BookLayout).spreads() - 1)
		_spread = clampi(planned.spread, 0, last)
		var k := planned.k
		_turn_t = k * BookKit.TURN_TIME if k >= 0.0 and planned.to == _spread + 1 and _spread < last else -1.0
		_turn_to = _spread + 1
		return
	if _turn_t >= 0.0:
		_turn_t += delta
		if _turn_t >= BookKit.TURN_TIME:
			_turn_t = -1.0
			_spread = _turn_to
		return
	var want := _spread
	var r: Dictionary = typeset._reading()
	if not r.is_empty():
		want = _spread_of_word(int(r["layout"]))
		var ni := int(r["sub"]) + 1
		var map: Array = typeset._map
		if ni < map.size() and int(map[ni]) >= 0:
			var ns := _spread_of_word(int(map[ni]))
			var t0 := float((typeset._subs.words[ni] as Dictionary).get("t0", 0.0))
			if ns > want and typeset._subs.now() >= t0 - _turn_lead():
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
		_spread = clampi(want, 0, maxi(0, (typeset._layout as BookLayout).spreads() - 1))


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


## When the book lies open, its cover seen first: at once where it does not open.
func opened_by() -> float:
	return OPEN_DELAY + OPEN_TIME if bool(setting("opens")) else 0.0


func _open_now_own() -> float:
	if not bool(setting("opens")):
		return 1.0
	var t := maxf(format.feed.show_time(), 0.0)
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
	_fit_cover()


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
	fill_gutter()


## The page block closed at the spine on each side: from the spine to where that side's block begins (held back from it, where the
## leaves dip into the gutter), its head and tail page edges in the blocks' own look, each its profile from the leaves' curve a
## hair under them down to the boards - so the book's ends show a block bound at its spine, never a hollow under the paper. Built
## again only where a block or its leaf moved (a spread's thickness).
func fill_gutter() -> void:
	if _stack_l == null or _stack_r == null:
		return
	var inner_l := absf(_stack_l.position.x) - absf(_stack_l.scale.x) * BLOCK.x * 0.5
	var inner_r := absf(_stack_r.position.x) - absf(_stack_r.scale.x) * BLOCK.x * 0.5
	var key := "%.4f|%.4f|%.4f|%.4f" % [inner_l, inner_r, _stack_depth.x, _stack_depth.z]
	if key == _gutter_key:
		return
	_gutter_key = key
	if _gutter_l == null:
		_gutter_l = MeshInstance3D.new()
		_gutter_l.name = "Gutter left"
		_gutter_l.set_meta("shadow_own", true)       # (built again as the spreads go by: it casts itself)
		_pivot.add_child(_gutter_l)
		_gutter_r = MeshInstance3D.new()
		_gutter_r.name = "Gutter right"
		_gutter_r.set_meta("shadow_own", true)
		_book.add_child(_gutter_r)
	var look := _block_look()
	_gutter_l.mesh = gutter_mesh(-1.0, inner_l, _stack_depth.x)
	_gutter_r.mesh = gutter_mesh(1.0, inner_r, _stack_depth.z)
	# (its head and tail in the blocks' page edges; its top keeps the gutter's dark)
	for g in [_gutter_l, _gutter_r]:
		if (g as MeshInstance3D).mesh != null:
			((g as MeshInstance3D).mesh as ArrayMesh).surface_set_material(0, look)


## How high a leaf resting at [param base] stands [param s] (page widths) from the spine: rolled into the binding from the spine's
## height as a quarter circle over [constant CURL_INTO], flat past it - [constant LEAF_SHADER]'s rise, line for line.
static func leaf_rise(s: float, base: float) -> float:
	var g := clampf(s / CURL_INTO, 0.0, 1.0)
	return lerpf(SPINE_Y, base, sqrt(1.0 - (1.0 - g) * (1.0 - g)))


## How far from the spine a leaf rolls into the binding (page widths): [constant LEAF_SHADER]'s `CURL_INTO`.
const CURL_INTO := 0.12


var _gutter_l: MeshInstance3D = null
var _gutter_r: MeshInstance3D = null
var _gutter_key := ""
## How far under the leaves the gutter's block stops (the book's units), so the two never fight for one surface.
const GUTTER_UNDER := 0.002
## How much further under the leaves the gutter block's top keeps (the book's units), clear of where they pass over it.
const GUTTER_TOP_UNDER := 0.004
## The gutter's dark: what shows of its block between two leaves, the binding's shadow.
const GUTTER_TONE := Color(0.30, 0.22, 0.15)
## How many steps the gutter's block takes across, following the leaves' curve.
const GUTTER_STEPS := 10


## The gutter's block on side [param side] (-1 left, 1 right) from the spine out to [param reach] across, under a leaf resting
## at [param base]: its head and tail, each the profile from the leaves' curve ([constant LEAF_SHADER]'s rise) a hair under them
## down to [constant FLOOR_Y], at either end of the page's depth. Null where there is no gap to fill. Pure.
static func gutter_mesh(side: float, reach: float, base: float) -> ArrayMesh:
	if reach <= 1e-4:
		return null
	var half_z := BLOCK.z * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := PackedVector2Array()
	for i in GUTTER_STEPS + 1:
		var sx := reach * float(i) / float(GUTTER_STEPS)
		var y := leaf_rise(sx, base) - GUTTER_UNDER
		tops.append(Vector2(side * sx, maxf(y, FLOOR_Y + 0.0005)))
	# its head and tail: the profile down to the boards
	for z in [-half_z, half_z]:
		for i in GUTTER_STEPS:
			var a := tops[i]
			var b := tops[i + 1]
			_quad(st, Vector3(a.x, FLOOR_Y, z), Vector3(b.x, FLOOR_Y, z), Vector3(b.x, b.y, z), Vector3(a.x, a.y, z),
				Vector3(0.0, 0.0, signf(z)))
	st.generate_normals()
	var mesh := st.commit()
	# ...and its top, further under the leaves and in the gutter's own dark: where a crack opens between them at the spine (a leaf
	# lifting to turn) it is the gutter's shadow that shows, never the boards' cloth
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in GUTTER_STEPS:
		var a := tops[i] - Vector2(0.0, GUTTER_TOP_UNDER)
		var b := tops[i + 1] - Vector2(0.0, GUTTER_TOP_UNDER)
		_quad(top, Vector3(a.x, a.y, -half_z), Vector3(b.x, b.y, -half_z), Vector3(b.x, b.y, half_z), Vector3(a.x, a.y, half_z),
			Vector3.UP)
	top.generate_normals()
	top.commit(mesh)
	mesh.surface_set_material(1, _gutter_dark())
	return mesh


static var _gutter_dark_mat: StandardMaterial3D = null

## The gutter's own dark ([constant GUTTER_TONE]), made once.
static func _gutter_dark() -> StandardMaterial3D:
	if _gutter_dark_mat == null:
		_gutter_dark_mat = StandardMaterial3D.new()
		_gutter_dark_mat.albedo_color = GUTTER_TONE
		_gutter_dark_mat.roughness = 1.0
	return _gutter_dark_mat


## A quad [param a] [param b] [param c] [param d] into [param st], wound to face [param toward] (Godot's front faces wind
## clockwise as seen).
static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, toward: Vector3) -> void:
	var ccw := (b - a).cross(c - a).dot(toward) > 0.0
	var pts := [a, c, b, a, d, c] if ccw else [a, b, c, a, c, d]
	for p in pts:
		st.set_uv(Vector2((p as Vector3).x, (p as Vector3).z))
		st.add_vertex(p)


## How round the spine panel's long edges are (a share of half its thickness): the cloth rounding each joint as the case bends.
const SPINE_ROUND := 0.96
## A world unit for each pixel of the spine's title, the largest it is set and the share of the spine's width and length it takes.
const SPINE_PX := 0.0004
const SPINE_TYPE := 110
const SPINE_ROOM := Vector2(0.72, 0.8)
## How far apart the two leaves lie with the book shut, each from where they would meet (the book's units).
const CLOSED_AIR := 0.006
## How thick a page block is at the least, and how much the two share between them as the chapter goes by.
const STACK_LEAST := 0.012
const STACK_GROWS := 0.035
## How far apart the boards lie with the book shut: the two page blocks and the air between their leaves - the spine panel's
## width.
const CASE_GAP := STACK_LEAST * 2.0 + STACK_GROWS + CLOSED_AIR * 2.0
## How far a paper leaf swells off its block lying open (the book's units): it lies flatter as the book shuts on it.
const SWELL := 0.05


## The spine panel [param made] ([method case_spine]) stood in the book in place of the one before.
func _stand_case(made: Dictionary) -> void:
	if _case.get("node") is Node and is_instance_valid(_case["node"]):
		(_case["node"] as Node).queue_free()
	_case = made
	_case_thick = float(made.get("thick", 0.03))
	_case_half = float(made.get("long", CASE_GAP + _case_thick)) * 0.5
	_bare_leaves = not bool(setting("boards"))
	if made.is_empty():
		return
	var n: Node3D = made["node"]
	n.transform = made["xf"]
	_spine.add_child(n)
	_fit_spine()


## The title along the spine, on its outside, as large as fits its width and its length; none on a make whose name is written on
## a label.
func _fit_spine() -> void:
	if _spine_label == null:
		return
	_spine_label.visible = not _case.is_empty() and not _labeled() and not _cover_title.is_empty()
	if not _spine_label.visible:
		return
	_spine_label.font = _cover_label.font
	_spine_label.text = _cover_title
	var thick := float(_case["thick"])
	var room := Vector2(float(_case["deep"]) * SPINE_ROOM.x, (float(_case["long"]) - thick) * SPINE_ROOM.y)
	var w := _spine_label.font.get_string_size(_cover_title, HORIZONTAL_ALIGNMENT_LEFT, -1, SPINE_TYPE).x * SPINE_PX
	var tall := _spine_label.font.get_height(SPINE_TYPE) * SPINE_PX
	_spine_label.font_size = int(clampf(float(SPINE_TYPE) * minf(room.x / maxf(w, 0.001), room.y / maxf(tall, 0.001)), 8.0,
		float(SPINE_TYPE)))
	# (the panel lying flat: its outside down, its words running from the head to the foot)
	_spine_label.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0)),
		Vector3(0.0, -thick * 0.5 - 0.0012, float((_case["xf"] as Transform3D).origin.z)))


## The case as the book is [param open] (0 shut, 1 lying open), a chain of three stiff pieces hinged along the middle of their
## thickness: the back board, the spine panel and the front board. The front board is turned from lying open by twice what the
## panel is, so the panel's middle stays over the spine and the left half turns about it: shut, the panel stands upright across
## the book's back, both boards' edges on the spine; open, it lies flat under the gutter, each board half its width out.
func _place_case(open: float) -> void:
	var turned := PI * (1.0 - open)
	var fold := turned * 0.5
	var thick := _case_thick
	var half := _case_half
	var hinge := FLOOR_Y - thick * 0.5 + half * sin(fold)
	_pivot.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, hinge, 0.0)) \
		* Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -turned), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, -hinge, 0.0))
	var out := half * cos(fold)
	_case_l.position = Vector3(-out, 0.0, 0.0)
	if _make != null and is_instance_valid(_make):
		_make.position = _make_at + Vector3(out, 0.0, 0.0)
	_spine.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -fold), Vector3(0.0, hinge, 0.0))


## Whether the book, where it is not lying open, is shut over its back: asked of the part that answers `book_shut_back`, else
## over its front.
func shut_back() -> bool:
	if not _back_asked:
		_back_asked = true
		_back_by = format.answerer("book_shut_back") if format != null else null
	return _back_by != null and bool(_back_by.book_shut_back())


var _back_asked := false
var _back_by: Object = null


## The book [param open] (0 shut, 1 lying open) shut over its [param back]: the whole of it turned back about the spine's hinge
## by as much as its front half is folded over ([method _place_case]), so the front half lies where it lay open and the back
## half comes over it - a book read through, closed with its back board up. Over its front, nothing is turned. The desk the
## book's own world lays under it stays where it lies.
func _place_over(open: float, back: bool) -> void:
	var now := Transform3D()
	if back and open < 1.0:
		var turned := PI * (1.0 - open)
		var hinge := FLOOR_Y - _case_thick * 0.5 + _case_half * sin(turned * 0.5)
		now = Transform3D(Basis.IDENTITY, Vector3(0.0, hinge, 0.0)) \
			* Transform3D(Basis(Vector3(0.0, 0.0, 1.0), turned), Vector3.ZERO) \
			* Transform3D(Basis.IDENTITY, Vector3(0.0, -hinge, 0.0))
	if now == _over:
		return
	_book.transform = _book.transform * _over.affine_inverse() * now
	_over = now
	if _desk_plane != null and is_instance_valid(_desk_plane):
		_desk_plane.transform = now.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.0, DESK_Y, 0.0))


var _over := Transform3D()       # what the book is turned by, shut over its back ([method _place_over])


## The look of the make's page blocks (their page edges), for the gutter's block to wear the same.
func _block_look() -> Material:
	for n in _stack_l.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override != null:
			return mi.material_override
		if mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) != null:
			return mi.mesh.surface_get_material(0)
	return null


func _place_leaves_own() -> void:
	var n := maxi(1, (typeset._layout as BookLayout).spreads() - 1)
	var prog := clampf(float(_spread) / float(n), 0.0, 1.0)
	# The stacks thicken on the read side as the chapter goes by.
	var tl := STACK_LEAST + STACK_GROWS * prog
	var tr := STACK_LEAST + STACK_GROWS * (1.0 - prog)
	_stack_l.scale = Vector3(1.0, tl / BLOCK.y, 1.0)
	_stack_r.scale = Vector3(1.0, tr / BLOCK.y, 1.0)
	var floor_y := FLOOR_Y
	# held back from the spine, where the leaves dip below the stacks' tops into the gutter (the block
	# spans x = STACK_GAP + 0.0075 .. 0.9925 from the spine)
	_stack_l.position = Vector3(-(BookKit.STACK_GAP + 1.0) * 0.5, floor_y + tl * 0.5, 0.0)
	_stack_r.position = Vector3((BookKit.STACK_GAP + 1.0) * 0.5, floor_y + tr * 0.5, 0.0)
	var yl := floor_y + tl
	var yr := floor_y + tr
	_stack_depth = Vector4(yl, tl, yr, tr)
	# The gutter is shared: both leaves meet at the thin-stack height and rise to their own across the
	# gutter, as bound pages do (else the ruled lines step across the binding).
	var spine := SPINE_Y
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
	# The opening: the left half folded over the right with the case ([method _place_case]), paper leaves lying flat between the
	# boards while it is shut and swelling off their blocks as it opens.
	var op := _open_now()
	var swell := SWELL * smoothstep(0.0, 1.0, op) if _bare_leaves else 0.0
	for leaf in [_leaf_l, _leaf_r]:
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lift", swell)
	_place_case(op)
	_place_over(op, shut_back())


## How high a resting leaf lies [param s] page widths out from the spine (the book's units; the right leaf's where [param right],
## else the left's): as [constant LEAF_SHADER] bends it, out of the gutter to its page block; past its edge, as high as its edge.
func leaf_height(s: float, right: bool) -> float:
	var base := _stack_depth.z if right else _stack_depth.x
	var at := minf(s, 1.0)
	# (the shader's own `lift`, a resting leaf's; the spine where both leaves meet, [method _place_leaves_own])
	var lift := SWELL
	return lift * (1.0 - exp(-at * 7.0)) - lift * 0.3 * at \
		+ lerpf(SPINE_Y, base, sqrt(1.0 - (1.0 - minf(at / CURL_INTO, 1.0)) ** 2))


## Where the desk's face is under the book (the book's units).
func desk_height() -> float:
	return DESK_Y


## The pages each leaf shows this frame: the open spread's, and while a leaf turns the spread it turns to.
func _needed_pages() -> Array:
	var out := [_spread * 2, _spread * 2 + 1]
	if _turn_t >= 0.0:
		out.append_array([_turn_to * 2, _turn_to * 2 + 1])
	return out


func _bind(leaf: MeshInstance3D, page: int, back_page: int, y: float) -> void:
	var mat := leaf.material_override as ShaderMaterial
	mat.set_shader_parameter("base_y", y)
	mat.set_shader_parameter("front", drawn._page_tex(page))
	mat.set_shader_parameter("has_back", 1.0 if back_page >= 0 else 0.0)
	if back_page >= 0:
		mat.set_shader_parameter("back", drawn._page_tex(back_page))


# --- the painted cover ------------------------------------------------------------------

## The painted cover's size on the board (world, a hair inside the board so its cloth edge shows) and in pixels.
const COVER_SIZE := Vector2(1.03, BookKit.PAGE_H + 0.07)
const COVER_PX := Vector2(1100, 1100.0 * (BookKit.PAGE_H + 0.07) / 1.03)
## The set type over a dark ground: cream, outlined and shadowed in a dark brown so it reads; over a light ground, that brown.
const COVER_TYPE := Color(0.99, 0.95, 0.85)
const COVER_EDGE := Color(0.14, 0.09, 0.05, 0.92)
## The board round a picture painted to its edges.
const COVER_BOARD := Color(0.2, 0.12, 0.08)
## The rule inset from the cover's edge, and the type kept this far inside the cover's top and foot (pixels).
const COVER_RULE := 36.0
const COVER_PAD := 52.0
## The least a format may shrink the cover's picture to, a share of the largest it may stand.
const COVER_LEAST := 0.3

## The cover's picture as a format sets it in its room ([method fit_cover]): its size, a share of the largest it may stand, and
## where it sits in what the room leaves round it, -1 to 1 each way (0 centered).
var cover_scale := 1.0
var cover_shift := Vector2.ZERO
## A picture a format asks for in place of the script's cover ("" the script's, [member BookLayout.cover]).
var cover_key := ""
var _cover_seen: CoverPicture = null


## The cover's picture set in its room: at [param scale] of the largest it may stand, moved by [param shift] (-1 to 1 each way)
## across what the room leaves round it; [param key] a picture of the format's in place of the script's ("" the script's).
func fit_cover(scale: float, shift: Vector2, key: String) -> void:
	cover_scale = clampf(scale, COVER_LEAST, 1.0)
	cover_shift = shift.clamp(-Vector2.ONE, Vector2.ONE)
	cover_key = key
	_cover_drawn = ""


## Draw the cover again when its painting, title, subtitle, author or fit changed; show it in place of the gilt while there
## is a painting, and the gilt on cloth while there is none. A new painting is read once for its ground ([CoverPicture]).
func _refresh_cover() -> void:
	var key := cover_key if not cover_key.is_empty() else String((typeset._layout as BookLayout).cover.get("key", ""))
	var tex: Texture2D = typeset._texture_for(key) if not key.is_empty() else null
	var state := "%s|%s|%s|%s|%d" % [key, _cover_title, _cover_sub, _cover_by, tex.get_instance_id() if tex != null else 0]
	if state == _cover_drawn:
		return
	_cover_drawn = state
	if tex != _cover_tex or _cover_seen == null:
		_cover_seen = CoverPicture.of(tex.get_image() if tex != null else null)
	_cover_tex = tex
	_cover_plate.visible = tex != null
	_cover_label.visible = tex == null
	_cover_author.visible = tex == null
	if tex != null:
		(_cover_vp.get_child(0) as CanvasItem).queue_redraw()
		_cover_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


## The cover composed ([method cover_plan]): its ground the picture's where that is plain, else the board; the picture whole in
## its room (a thin frame round one painted to its edges); a thin rule inset from the edge; the title large in its band across
## the top with the subtitle under it, and the author in the band at the foot, each as large as fits its band.
func draw_cover(ci: CanvasItem) -> void:
	var size := COVER_PX
	var seen := _cover_seen if _cover_seen != null else CoverPicture.new()
	var ground := seen.ground if seen.plain else COVER_BOARD
	ci.draw_rect(Rect2(Vector2.ZERO, size), ground)
	if _cover_tex == null:
		return
	var plan := cover_plan(size, Vector2(_cover_tex.get_size()), seen, float(setting("cover_title")),
		float(setting("cover_author")), float(setting("cover_margin")), float(setting("cover_most")), cover_scale, cover_shift)
	ci.draw_texture_rect(_cover_tex, plan.picture, false)
	var light := ground.get_luminance() > 0.5
	var ink := Color(COVER_EDGE, 1.0) if light else COVER_TYPE
	if not seen.plain:
		ci.draw_rect(plan.picture.grow(3.0), Color(ink, 0.6), false, 2.0)
	ci.draw_rect(Rect2(Vector2(COVER_RULE, COVER_RULE), size - Vector2(COVER_RULE, COVER_RULE) * 2.0), Color(ink, 0.75), false,
		3.0)
	if _cover_face == null:
		var f := SystemFont.new()
		f.font_names = PackedStringArray(BookLayout.SERIFS)
		f.font_weight = 700
		_cover_face = f
	cover_type(_cover_face, _cover_title, _cover_sub, _cover_by, plan)
	if not _cover_title.is_empty():
		_set_type(ci, _cover_title, plan.title_y, plan.title_fs, _cover_face, light)
	if not _cover_sub.is_empty():
		_set_type(ci, _cover_sub, plan.sub_y, plan.sub_fs, _cover_face, light)
	if not _cover_by.is_empty():
		_set_type(ci, _cover_by, plan.author_y, plan.author_fs, _cover_face, light)


## Where a painted cover [param size] (its pixels) lays its parts: the title's band across its top ([param title] of its
## height), the author's across its foot ([param author]), the room between them inside [param margin] (a share of its width)
## and the picture [param shape] (its pixels) in that room whole - as large as fits, its subject ([param seen]) taking at most
## [param most] of the room each way, at [param scale] of that, moved by [param shift] across what the room leaves round it.
## Pure, for a test.
static func cover_plan(size: Vector2, shape: Vector2, seen: CoverPicture, title: float, author: float, margin: float,
		most: float, scale: float, shift: Vector2) -> CoverPlan:
	var p := CoverPlan.new()
	p.title = Rect2(0.0, 0.0, size.x, size.y * title)
	p.author = Rect2(0.0, size.y * (1.0 - author), size.x, size.y * author)
	var m := size.x * margin
	p.room = Rect2(m, p.title.end.y + m, size.x - 2.0 * m, p.author.position.y - p.title.end.y - 2.0 * m)
	if shape.x <= 0.0 or shape.y <= 0.0 or p.room.size.x <= 0.0 or p.room.size.y <= 0.0:
		p.picture = Rect2(p.room.get_center(), Vector2.ZERO)
		return p
	var sub := seen.subject.size if seen != null else Vector2.ONE
	var k := minf(p.room.size.x / shape.x, p.room.size.y / shape.y)
	k = minf(k, minf(most * p.room.size.x / maxf(sub.x * shape.x, 1.0), most * p.room.size.y / maxf(sub.y * shape.y, 1.0)))
	k *= clampf(scale, COVER_LEAST, 1.0)
	var drawn := shape * k
	var free := p.room.size - drawn
	p.picture = Rect2(p.room.position + free * 0.5 * (Vector2.ONE + shift.clamp(-Vector2.ONE, Vector2.ONE)), drawn)
	return p


## The cover's type fitted into [param plan]'s bands in face [param f]: the title as large as fits its band's width and, with
## the subtitle under it, its height, the pair centered in it; the author likewise in its band. Pure, for a test.
static func cover_type(f: Font, title: String, sub: String, by: String, plan: CoverPlan) -> void:
	var wide := plan.title.size.x * 0.84
	var top := Rect2(plan.title.position + Vector2(0.0, COVER_PAD), plan.title.size - Vector2(0.0, COVER_PAD))
	var foot := Rect2(plan.author.position, plan.author.size - Vector2(0.0, COVER_PAD))
	var fs := 190
	var sfs := 0
	while fs > 40:
		sfs = clampi(fs / 3, 22, 50) if not sub.is_empty() else 0
		var tall := f.get_height(fs) + (f.get_height(sfs) * 1.1 if sfs > 0 else 0.0)
		if f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= wide and tall <= top.size.y \
				and (sfs == 0 or f.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sfs).x <= wide):
			break
		fs -= 4
	var stack := f.get_height(fs) + (f.get_height(sfs) * 1.1 if sfs > 0 else 0.0)
	plan.title_fs = fs
	plan.title_y = top.position.y + (top.size.y - stack) * 0.5 + f.get_ascent(fs)
	plan.sub_fs = sfs
	plan.sub_y = plan.title_y + f.get_descent(fs) + f.get_height(sfs) * 0.1 + f.get_ascent(sfs) if sfs > 0 else plan.title_y
	var afs := 60
	while afs > 20 and (f.get_string_size(by, HORIZONTAL_ALIGNMENT_LEFT, -1, afs).x > wide or f.get_height(afs) > foot.size.y):
		afs -= 2
	plan.author_fs = afs
	plan.author_y = foot.position.y + (foot.size.y - f.get_height(afs)) * 0.5 + f.get_ascent(afs)


## One line of the cover's type centered at baseline [param y]: over a dark ground a soft shadow, a dark outline and the cream
## face; over a [param light] one, the dark face alone.
func _set_type(ci: CanvasItem, text: String, y: float, fs: int, f: Font, light: bool) -> void:
	var w := COVER_PX.x
	if light:
		ci.draw_string(f, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(COVER_EDGE, 1.0))
		return
	var o := maxi(4, fs / 11)
	ci.draw_string(f, Vector2(0.0, y) + Vector2(o, o) * 0.8, text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color(0.0, 0.0, 0.0, 0.45))
	ci.draw_string_outline(f, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, o, COVER_EDGE)
	ci.draw_string(f, Vector2(0.0, y), text, HORIZONTAL_ALIGNMENT_CENTER, w, fs, COVER_TYPE)


## Where a painted cover's parts lie, in its pixels ([method cover_plan]), and its type ([method cover_type]).
class CoverPlan:
	extends RefCounted
	var title := Rect2()             # the title's band, across the top
	var author := Rect2()            # the author's band, across the foot
	var room := Rect2()              # between them, inside the margin: the picture's
	var picture := Rect2()           # the picture drawn, whole
	var title_fs := 0                # each line's size and baseline
	var title_y := 0.0
	var sub_fs := 0
	var sub_y := 0.0
	var author_fs := 0
	var author_y := 0.0


## What a cover's picture is, read once from its pixels shrunk: whether it is painted on a plain ground (its edge nearly one
## color), that ground, and where its subject lies (a share of the picture each way; the whole of it where the ground is not
## plain).
class CoverPicture:
	extends RefCounted
	## The picture is read this many pixels across; a pixel this near the ground (its largest channel's difference) is ground,
	## and the ground is plain where this share of the edge is.
	const SIDE := 48
	const NEAR := 0.1
	const EVEN := 0.8
	var plain := false
	var ground := Color(0.0, 0.0, 0.0, 0.0)
	var subject := Rect2(0.0, 0.0, 1.0, 1.0)

	static func of(img: Image) -> CoverPicture:
		var got := CoverPicture.new()
		if img == null or img.is_empty() or img.get_width() < 2 or img.get_height() < 2:
			return got
		var small := img.duplicate() as Image
		if small.is_compressed():
			small.decompress()
		small.clear_mipmaps()
		small.convert(Image.FORMAT_RGB8)
		var w := SIDE
		var h := maxi(2, roundi(float(SIDE) * float(img.get_height()) / float(img.get_width())))
		small.resize(w, h, Image.INTERPOLATE_BILINEAR)
		var edge: Array[Color] = []
		for x in w:
			edge.append(small.get_pixel(x, 0))
			edge.append(small.get_pixel(x, h - 1))
		for y in range(1, h - 1):
			edge.append(small.get_pixel(0, y))
			edge.append(small.get_pixel(w - 1, y))
		var rs := PackedFloat32Array()
		var gs := PackedFloat32Array()
		var bs := PackedFloat32Array()
		for c in edge:
			rs.append(c.r)
			gs.append(c.g)
			bs.append(c.b)
		rs.sort()
		gs.sort()
		bs.sort()
		var mid := edge.size() / 2
		var g := Color(rs[mid], gs[mid], bs[mid])
		var near := 0
		for c in edge:
			if _apart(c, g) <= NEAR:
				near += 1
		if float(near) < EVEN * float(edge.size()):
			return got
		got.plain = true
		got.ground = g
		var lo := Vector2i(w, h)
		var hi := Vector2i(-1, -1)
		for y in h:
			for x in w:
				if _apart(small.get_pixel(x, y), g) > NEAR:
					lo = Vector2i(mini(lo.x, x), mini(lo.y, y))
					hi = Vector2i(maxi(hi.x, x), maxi(hi.y, y))
		if hi.x >= lo.x:
			got.subject = Rect2(float(lo.x) / w, float(lo.y) / h, float(hi.x - lo.x + 1) / w, float(hi.y - lo.y + 1) / h)
		return got

	static func _apart(a: Color, b: Color) -> float:
		return maxf(absf(a.r - b.r), maxf(absf(a.g - b.g), absf(a.b - b.b)))


# --- the label ------------------------------------------------------------

## Whether the make has a `label` the name is written on.
func _labeled() -> bool:
	return _label_box.has_volume()


## The label's words in the cover's font, in black ink.
func _dress_label() -> void:
	var hf := _cover_font()
	_cover_label.font = hf
	_cover_author.font = hf
	var ink: Color = HandLayout.INKS["black"]
	_cover_label.modulate = ink
	_cover_author.modulate = Color(ink, 0.9)
	_fit_cover()


# --- hooks for a book in another hand ----------------------------------------------

## (asked of the part that answers `book_cover_font`, else the book's own, [method _cover_font_own])
func _cover_font() -> Font:
	var by := _answer("book_cover_font")
	return by.call("book_cover_font") if by != null else _cover_font_own()


## The face on the cover.
func _cover_font_own() -> Font:
	var cf := SystemFont.new()
	cf.font_names = PackedStringArray(BookLayout.SERIFS)
	return cf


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


## How long before the next spread's first word the leaf starts to turn: [constant BookKit.TURN_LEAD], so it lands as the
## word is said. A format that rests the voice for its turn starts it earlier, as the rest begins.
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


## May the leaf turn now? Always, in print. A format with something lifted off the page (a clipped photo's
## photo) holds the turn until it has settled back.
func _turn_ready_own() -> bool:
	return true


## Debug line for probes.
func debug_line() -> String:
	return debug_line_own() + String(format.asked("book_debug_more", [], ""))


func debug_line_own() -> String:
	var lay: BookLayout = typeset._layout
	if lay == null:
		return "no layout"
	var r: Dictionary = typeset._reading()
	return "spread %d/%d turn %.2f arc %.2f reading %s" % [_spread, lay.spreads(),
		_turn_k(), float(format.asked("book_arc", [], 0.0)), str(r)]


## The painted cover's drawing surface: the bound book draws it.
class CoverCanvas:
	extends Node2D
	var book = null

	func _draw() -> void:
		if book != null:
			book.draw_cover(self)
