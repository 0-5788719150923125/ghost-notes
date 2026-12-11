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
## its cloth is the make's, changed by choosing or refining the book there, never by the session. THE COVER IS THE MAKE'S: the
## title is said on its `title` face, the author on its `author` and the subtitle on its `subtitle` where it has one ([method
## _say_cover], [method PropRig.say]), each in that face's own lettering ([FaceWords]: its typeface, size, ink, rim or foil) -
## in a hand's font where a part gives one ([member OpenBook.cover_font]) - and the title along the spine as its face letters it.
##
## A cover painted for the chapter (`<!-- image (cover): -->`, [member BookLayout.cover], or a format's own, [method fit_cover])
## is a plate on the front board, under the words: on the make's `cover` face where it has one, else on the board between its
## title and its author inside `cover_margin` ([method cover_room]). The picture stands whole on it ([method cover_plan]): one on
## a plain ground lends the plate its ground, its subject kept to `cover_most` of it; one painted to its edges is the plate.
##
## A book in another hand (one written in a hand, a pop-up book, clipped photos) answers in its place on its [OpenBook] (the
## world built, the opening, the fade, whether a leaf may turn) and its `book_*` questions (the leaves placed, the turn's lead,
## the spread wanted). A book a pen writes in has its leaf turned where the pen's plan turns it ([method
## PageState.leaf_turn], a pure function of show time), and tells how high a resting leaf lies ([method leaf_height]) for the pen
## to write on it. How it is seen is its framing's ([BookFramingPart]) and its page camera's ([PageCameraPart]).
##
## Test: tests/format/format_parts_check.gd, tests/format/notebook_check.gd, tests/format/popup_check.gd,
## tests/legacy/bespoke/bound_book_unit.gd (a make stood in the book's frame); its pixels tests/format/book_look_probe.gd.

## How the book is turned - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"boards": {"label": "Boards", "type": "toggle", "default": false,
		"blurb": "Whether its pages are boards, which turn flat: no curl over the spine, no swell off it."},
	"role": {"label": "Its make", "type": "ref", "to": "roles", "default": "bound_book",
		"blurb": "The role whose make the book is: `bound_book` a clothbound book with a gilt title, `composition_book` a composition book's marbled boards, its spine taped, its name written on its paper label."},
	"makes": {"label": "Played by", "type": "map", "of": {"type": "map"}, "default": {}, "note": true,
		"blurb": "The prop that plays the book's role, `{role: its make}` - chosen on the Props card ([BookProps]); the role left out is played by its own."},
	"opens": {"label": "Opens", "type": "toggle", "default": true,
		"blurb": "Whether the book starts closed, its cover seen, and opens to the first spread: off, it lies open from the start."},
	"turn_secs": {"label": "Leaf turn", "type": "seconds", "default": 1.6,
		"blurb": "Seconds a leaf takes to turn."},
	"turns_back": {"label": "Leaf turns back", "type": "toggle", "default": false,
		"blurb": "Whether a step back of one spread turns the leaf back over (off: the book simply lies at it)."},
	"turn_varies": {"label": "Leaf turn varies", "type": "fraction", "default": 0.0,
		"blurb": "How far a turn's length strays from that, a share of it either way: each turn has its own, drawn from the session's seed, so some leaves go over quicker than others."},
	"cover_margin": {"label": "Cover picture margin", "type": "fraction", "default": 0.06,
		"blurb": "The space kept round a painted cover's plate where the book's make has no `cover` face: between it and the board's edges, the title and the author, a share of the cover's width."},
	"cover_most": {"label": "Cover subject most", "type": "fraction", "default": 0.84,
		"blurb": "The largest share of its plate, each way, the subject of a cover's picture on a plain ground takes: the ground fills the plate round it. A picture painted to its edges fills the plate as far as its shape lets it."},
}


const LEAF_SHADER := """
shader_type spatial;
render_mode cull_disabled, diffuse_burley;
""" + LeafLine.GLSL + """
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
// (the page drawn's page_pad). 0 in a book, so the leaf is exactly the page.
uniform float ext = 0.0;
// ...and past its top (far) and bottom (near) edges, in page widths.
uniform float ext_top = 0.0;
uniform float ext_bot = 0.0;
// how much of the light on one side of a leaf comes through to the other ([constant LEAF_THROUGH], [PaperLight])
uniform float through = 0.45;
const float SHEEN = 0.12;
varying float seen_back;
// The letters lit as they are said, alone (the page's own picture of them: each side's, laid as its page is): they keep their
// hue whatever color the light is ([PaperLight]'s own_hue) and shine of their own by `glow`, read where shadow lies on the page
uniform sampler2D front_glow : hint_default_transparent, filter_linear, repeat_disable;
uniform sampler2D back_glow : hint_default_transparent, filter_linear, repeat_disable;
uniform float glow = 0.2;
varying float own_hue;
// The leaf turning over this one while one turns: which side of it this leaf lies on (-1 behind it, the page it rose from; 1
// before its face, the page it lands on; 0 while none turns, and on the turning leaf itself) and its (angle, curl, lift, base_y).
// Where the two roll into the binding together this leaf is never seen through it ([method _place_leaves_own]).
uniform float turning_side = 0.0;
uniform vec4 turning_leaf = vec4(0.0);
// how far behind the turning leaf this one is cut away already (page widths, [constant LEAF_NEAR]): more than a leaf's sheet
// strays from its curve, so nothing of it is left standing through the other's sheet
const float NEAR = 0.0004;
// where this point of the leaf is in the book, (across, up)
varying vec2 book_at;

// The leaf's center line, arc length s from the spine, as (across, up): it leaves the spine
// at `angle` and bends by `curl` along its width, then the gutter swell is added along its
// own normal so a resting page still rises out of the spine.
vec2 profile(float s) {
	vec2 l = leaf_line(s, curl, lift);
	return vec2(l.x * cos(angle) - l.y * sin(angle), l.x * sin(angle) + l.y * cos(angle));
}

// how many steps the roll's length is measured in
const int ROLL_STEPS = 16;

// The roll's length, a step's share each: a quarter of an ellipse CURL_INTO across and as tall as the leaf's block stands over
// the spine.
float roll_whole() {
	float tall = abs(base_y - spine_y);
	float whole = 0.0;
	for (int i = 0; i < ROLL_STEPS; i++) {
		float u = (float(i) + 0.5) / float(ROLL_STEPS) * 1.5707963;
		whole += length(vec2(CURL_INTO * sin(u), tall * cos(u)));
	}
	return whole;
}

// The paper rolling into the binding: met upright at the spine, out to flat over CURL_INTO, a quarter of an ellipse as tall as the
// leaf's block stands over the spine - never a sharp V at the seam. Where the sheet's point s from the spine lies across it (0
// the spine, 1 where it lies flat), evenly along the roll's length. WHAT IS PRINTED THERE IS ANOTHER MATTER: the roll of a thick
// block is longer than the paper that lies flat over it, so the print is laid by the paper's own length (vertex, `printed`).
float roll_at(float s) {
	float want = clamp(s / CURL_INTO, 0.0, 1.0);
	float tall = abs(base_y - spine_y);
	float whole = roll_whole();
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
	return vec2(p.x - PAST_SPINE * cos(angle), p.y - PAST_SPINE * sin(angle) + rise);
}

void vertex() {
	float s = (side > 0.0 ? UV.x : 1.0 - UV.x) * (1.0 + ext);
	vec2 p = leaf_at(s);
	// (lit by the way the paper really faces, down the roll too: the light falls off into the crease on the print and the white
	// paper alike)
	vec2 t = normalize(leaf_at(s + 0.004) - p);
	float z = mix(-(page_h * 0.5 + ext_top), page_h * 0.5 + ext_bot, UV.y);
	VERTEX = vec3(p.x * side, p.y, z);
	book_at = VERTEX.xy;
	vec3 tan3 = vec3(t.x * side, t.y, 0.0);
	vec3 nrm = normalize(cross(vec3(0.0, 0.0, 1.0), tan3));
	if (side < 0.0) nrm = -nrm;
	NORMAL = nrm;
	// THE PRINT KEEPS ITS SIZE DOWN THE ROLL: paper lies along it by its own length, measured back from where the leaf goes flat,
	// so a letter there is as wide as one on the flat page, and the foot of a tall roll - more paper than the page has - is the
	// page's bare inner edge (the texture's edge, held), bound into the spine.
	if (s < CURL_INTO) {
		float printed = CURL_INTO - (CURL_INTO - s) * roll_whole() * 1.5707963 / float(ROLL_STEPS) / CURL_INTO;
		float u = printed / (1.0 + ext);
		UV.x = side > 0.0 ? u : 1.0 - u;
	}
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
	if (turning_side != 0.0) {
		// both leaves leave the spine upright, and the turning one starts a hair past it along its own way: down in the binding
		// this leaf's paper would stand through it, the page under a rising leaf seen along the gutter. Cut only where the
		// turning leaf has paper to cover the cut (from its start out): short of it a leaf lying level with the spine is as near
		// the turning leaf's plane as the cut is deep, and would be cut wide open with nothing over it
		vec2 way = vec2(cos(turning_leaf.x), sin(turning_leaf.x));
		vec2 at = book_at - vec2(0.0, turning_leaf.w);
		vec2 dip = vec2(0.0, spine_y - turning_leaf.w);
		float along = dot(at, way);
		if (along > dot(dip, way) - PAST_SPINE && along < CURL_INTO && turning_side * off_leaf(at, way,
				vec2(-way.y, way.x), dip, turning_leaf.y, turning_leaf.z) < NEAR) {
			discard;
		}
	}
	bool up = FRONT_FACING;
	if (side < 0.0) up = !up;
	vec4 col;
	vec4 lit;
	if (up || has_back < 0.5) {
		col = tap(front, UV);
		lit = tap(front_glow, UV);
	} else {
		col = tap(back, vec2(1.0 - UV.x, UV.y));
		lit = tap(back_glow, vec2(1.0 - UV.x, UV.y));
	}
	ALBEDO = col.rgb;
	// (the letters' picture holds their color times how lit they are, as the screen keeps it). A letter cooling stops shining
	// before it loses its color: half lit it is colored ink, never a letter as pale as its paper
	own_hue = lit.a;
	EMISSION = pow(lit.rgb / max(lit.a, 1e-4), vec3(2.2)) * lit.a * lit.a * glow;
	// The margin is empty except where something hangs off the page - a clip.
	ALPHA = col.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.92;
	SPECULAR = SHEEN;
	// paper is thin: a leaf's side turned from the lamp takes what falls on its other side, by the angle it falls at
	BACKLIGHT = ALBEDO * through;
	seen_back = 1.0;
}
""" + PaperLight.GLSL

## What the bound book shares with the parts beside it ([OpenBook]): the spread open, the turn, the opening and the nodes it is
## built of, and its answers - its own until a part beside it answers in its place.
var book := OpenBook.new()
var _env: Environment
var _make: Node3D                # the book's make, stood in the book's frame ([method place])
var _boards: Array = []          # ...its boards' meshes: their cloth the session's where the make is the role's own
var _own := false                # whether the make is the role's own
var _label_box := AABB()         # where its `label` lies (the book's units), none without one
var _faces := {}                 # its faces in the book's frame ([method place]): name -> `{xf, size, node}`
var _hung: Array = []            # what it hung under the pivot and the stacks: taken down when another make stands
var _stood := ""                 # the role and the choice it stands for
var _make_task := -1             # another make being built on a worker, -1 for none
var _make_box := {}              # ...what it built: `{b, geo}`
var _case_l: Node3D              # ...its front board and the cover's words under it, out from the spine as the case opens
var _spine: Node3D               # the case's spine panel, hinged to both boards ([method _place_case])
var _spine_words: FaceWords      # ...the title along it, lettered as the make's `title` face is
var _spine_from: PropRig         # ...made for this make
var _case := {}                  # the panel as built ([method case_spine]): `{node, xf, long, thick, deep}`
var _case_thick := 0.03          # ...its thickness and half its length, and whether the leaves are bare paper (no boards), as
var _case_half := 0.04           # a frame reads them ([method _place_case], [method _place_leaves_own])
var _bare_leaves := false
var _make_at := Vector3.ZERO     # where the make stands with the book shut: its back board's edge at the spine
var _rig: PropRig                # the make's working parts: its faces say the cover's words
var _make_k := 1.0               # ...and how many of the book's units one of its meters is
var _cover_plate: CoverPlate     # a painted cover's plate on the front board, under the pivot (hidden without one)
var _cover_room := Vector2.ZERO  # ...and its size (the book's units)
var _cover_most := 1.0           # ...and the most of it a subject on a plain ground takes (`cover_most`)
var _cover_title := ""
var _cover_by := ""
var _cover_drawn := ""           # what the cover was last drawn from
var _cover_tex: Texture2D

var _turn_len := BookKit.TURN_TIME   # how long the turn under way takes
var _turn_secs := BookKit.TURN_TIME  # the book's `turn_secs` and `turn_varies`, and the seed each turn's own length is drawn from
var _turn_varies := 0.0
var _turn_seed := 0
var _turn_of := [-1, 0.0]        # the spread a turn's length was last worked out for, and that length
var _laid: Object = null         # the layout the spread was last kept to


func _init() -> void:
	book.build_world = _build_world_own
	book.open_now = _open_now_own


## What this bound book shares, for a part that answers its questions and places things on its pages.
func the_bound_book() -> OpenBook:
	return book


## The pages typeset (what the part that answers `the_pages` shares): what is laid out and where the reading is.
var pages: TypesetPages

## How the page drawn draws its pages (what the part that answers `the_page` shares, [PageDrawing]): the page targets its leaves
## show and the margin round them.
var drawing: PageDrawing
## A page a pen writes in its leaves and the pen's plan ([PageState], [PenState]): where the plan turns the leaf; null where no
## pen writes the book.
var page_st: PageState
var pen_st: PenState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	pages = format.asked("the_pages")
	drawing = format.asked("the_page")
	page_st = PageState.of(format)
	pen_st = PenState.of(format)


## The part that answers book question [param q] (a hand's, a pop-up book's: its method of that name), null where none does
## and the bound book's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = format.answerer(q) if format != null else null
	return _answers[q]


var _answers := {}
## The questions a frame asks of another part, held as the book is mounted: its method, invalid where the book's own stands.
var _leaves_by := Callable()
var _turn_lead_by := Callable()
var _spread_by := Callable()
var _block_by := Callable()


## [member _leaves_by], [member _turn_lead_by] and [member _spread_by] from the format's parts.
func _hold_answers() -> void:
	var held := func(q: String) -> Callable:
		var by := _answer(q)
		return Callable(by, StringName(q)) if by != null else Callable()
	_leaves_by = held.call("book_place_leaves")
	_turn_lead_by = held.call("book_turn_lead")
	_spread_by = held.call("book_spread_wanted")
	_block_by = held.call("book_block")


# --- mount -------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	super.mount(st)
	_hold_answers()
	_bare_leaves = not bool(setting("boards"))
	book.build_world.call()


## The book's world is its definition's [WorldPart]: the root, the environment and the eye; the book, its lamp and fill stand in
## it here.
func _build_world_own() -> void:
	book.root3 = format.world_root
	_env = format.world_env
	book.cam = format.world_camera
	book.node = Node3D.new()
	book.root3.add_child(book.node)
	# The lamp: one warm pool of light on the book, falling off across the desk into dark.
	book.lamp = SpotLight3D.new()
	book.lamp.light_color = Color(1.0, 0.86, 0.68)
	book.lamp.light_energy = 5.2
	book.lamp.spot_range = 12.0
	book.lamp.spot_angle = 42.0
	book.lamp.spot_angle_attenuation = 1.6
	book.lamp.shadow_enabled = true
	book.lamp.shadow_blur = ShadowFilter.blur(2.4)
	book.root3.add_child(book.lamp)
	book.lamp.position = Vector3(-1.4, 3.6, 1.2)
	book.lamp.look_at_from_position(book.lamp.position, Vector3(0.1, 0.0, 0.0), Vector3.UP)
	book.fill = DirectionalLight3D.new()
	book.fill.light_color = Color(0.7, 0.75, 0.9)
	book.fill.light_energy = 0.18
	book.root3.add_child(book.fill)
	book.fill.rotation_degrees = Vector3(-55.0, 30.0, 0.0)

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
	book.node.add_child(desk)
	book.desk_plane = desk

	# The book in two halves, because it opens: the left half (front cover, left-hand block and left leaf) hangs off one pivot
	# at the spine, folded over the right half at the start of a session and swung open to the first spread (see [member
	# OpenBook.open_now]).
	book.pivot = Node3D.new()
	book.node.add_child(book.pivot)
	_case_l = Node3D.new()
	book.pivot.add_child(_case_l)
	_spine = Node3D.new()
	book.node.add_child(_spine)
	book.stack_l = Node3D.new()
	book.pivot.add_child(book.stack_l)
	book.stack_r = Node3D.new()
	book.node.add_child(book.stack_r)
	var front := _stand_make()
	# A painted cover: a plate on the board's underside, where the make shows its picture ([method _place_cover]).
	_cover_plate = CoverPlate.new()
	_cover_plate.visible = false
	_case_l.add_child(_cover_plate)
	_place_cover(front)

	book.leaf_l = _leaf(-1.0)
	book.node.remove_child(book.leaf_l)
	book.pivot.add_child(book.leaf_l)
	book.leaf_r = _leaf(1.0)
	book.leaf_t = _leaf(1.0)
	book.leaf_t.visible = false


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
	for p: Variant in parts:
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
	_rig = null
	if geo.is_empty():
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return AABB(Vector3(-CASE_W, FLOOR_Y - 0.03, -0.8), Vector3(CASE_W, 0.03, 1.6))
	_make = b["node"]
	_rig = PropRig.new(b)
	_make_k = (geo["frame"] as Transform3D).basis.x.length()
	_make.transform = geo["frame"]
	_make_at = _make.position
	book.node.add_child(_make)
	# (the make's own spine strip stands for the case's panel while it lies as a closed prop: here the panel is the spine)
	if geo.get("spine") is Node3D:
		(geo["spine"] as Node3D).visible = false
	for f: Variant in geo["fold"]:
		_hang(f[0], _case_l, f[1])
		_hung.append(f[0])
	var stacks := {"block left": book.stack_l, "block right": book.stack_r}
	for k: Variant in geo["blocks"]:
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
	var sp := format.part_by("set") if format != null else null
	var makes: Variant = sp.setting("makes") if sp != null else {}
	var c: Variant = (makes as Dictionary).get(role, {}) if makes is Dictionary else {}
	return c if PropMakes.valid_for(role, c) else {}


## The note chose another make: built on a worker (at once while a render waits, or off the tree) and stood in place of the one
## before ([method _land_make]).
func settings_changed() -> void:
	_opens_taken = false
	_bare_leaves = not bool(setting("boards"))
	if book.node == null:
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
	for n: Variant in _hung:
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
	_place_cover(front)
	settings_changed()


func _exit_tree() -> void:
	if _make_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_make_task)
	_make_task = -1


## The painted cover's plate ([CoverPlate]) laid where the make shows its picture ([method cover_room]) on [param front] (where
## its front board lies), and the cover's words said.
func _place_cover(front: AABB) -> void:
	var room := cover_room(board_of(front), Vector2(front.size.x, front.size.z), _faces, float(setting("cover_margin")))
	_cover_room = room["size"]
	_cover_most = float(setting("cover_most"))
	_cover_plate.transform = (room["xf"] as Transform3D) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, PLATE_LIFT))
	_cover_drawn = ""
	_say_cover()


## The outside of a front board lying open at [param front], as its reader sees it shut: x across it (toward -x), y up it
## (toward its far edge) and z out of it (downward), from its middle.
static func board_of(front: AABB) -> Transform3D:
	var mid := front.get_center()
	return Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 0, -1), Vector3(0, -1, 0)), Vector3(mid.x, front.position.y, mid.z))


## The words on the cover of the book that document [param doc] is read from: `{title, subtitle, author}` - its `book`, its
## `subtitle` and its `author`, each from the source's frontmatter where the document carries none beside its text. What the
## playing book says ([BookPagesPart]) and what shows the book elsewhere ([BookProps]).
static func cover_words(doc: Dictionary) -> Dictionary:
	var src := String(doc.get("source", ""))
	var out := {}
	for pair: Variant in [["title", "book"], ["subtitle", "subtitle"], ["author", "author"]]:
		var v := String(doc.get(pair[1], ""))
		out[pair[0]] = v if not v.is_empty() else FrontMatter.field_of(src, pair[1])
	return out


## How far off its face a cover's word stands on a make [param k] of the book's units to its meter: clear of a plate.
static func words_off(k: float) -> float:
	return maxf(FaceWords.LIFT, (PLATE_LIFT + PLATE_GAP * 2.0) / maxf(k, 1e-4))


## Where a painted cover's plate lies on a front board [param size] (across, tall) whose outside stands at [param board] (x across
## it as it is read, y up it, z out of it): on the make's `cover` face where [param faces] ([method place]) has one; else the
## board inside [param margin] (a share of its width), kept below what is lettered on its upper half and above what is lettered
## on its lower (`title`, `subtitle`, `author`) - the whole board inside the margin where they leave it less than [constant
## ROOM_LEAST] of its height - and never wider than it is tall: a square between a title and an author, any other shape the
## make's own `cover` face. `{xf, size}`: the plate's middle, square to the board, and its size. Pure, for a test.
static func cover_room(board: Transform3D, size: Vector2, faces: Dictionary, margin: float) -> Dictionary:
	if faces.has("cover"):
		var cf: Dictionary = faces["cover"]
		var cx: Transform3D = cf["xf"]
		return {"xf": Transform3D(cx.basis.orthonormalized(), cx.origin), "size": cf["size"]}
	var m := size.x * margin
	var top := size.y * 0.5
	var foot := -size.y * 0.5
	var inv := board.affine_inverse()
	for k: Variant in ["title", "subtitle", "author"]:
		if not faces.has(k):
			continue
		var at := (inv * ((faces[k] as Dictionary)["xf"] as Transform3D).origin).y
		var half := ((faces[k] as Dictionary)["size"] as Vector2).y * 0.5
		if at > 0.0:
			top = minf(top, at - half)
		else:
			foot = maxf(foot, at + half)
	if top - foot - 2.0 * m < size.y * ROOM_LEAST:
		top = size.y * 0.5
		foot = -size.y * 0.5
	var tall := top - foot - 2.0 * m
	return {"xf": board * Transform3D(Basis.IDENTITY, Vector3(0.0, (top + foot) * 0.5, 0.0)),
		"size": Vector2(minf(size.x - 2.0 * m, tall), tall)}


## The cover's words said on the make's faces - the title on `title`, the subtitle on `subtitle`, the author on `author` - each
## in its face's own lettering ([FaceWords]), in the hand a part gives ([member OpenBook.cover_font]) where one does, standing
## clear of a painted plate; and the title along the spine.
func _say_cover() -> void:
	if _rig != null:
		var hand: Font = book.cover_font.call()
		for said: Variant in [["title", _cover_title], ["subtitle", book.cover_sub], ["author", _cover_by]]:
			var w := _rig.say(String(said[0]), String(said[1]))
			if w != null:
				w.hand_font(hand)
				w.stand_off(words_off(_make_k))
	_fit_spine()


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
	for w: Variant in b.get("works", []):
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
	for k: Variant in ["block left", "block right"]:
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
	for k: Variant in ["front board", "back board", "spine"]:
		if named.has(k):
			boards.append_array((named[k] as Node).find_children("*", "MeshInstance3D", true, false))
	# (its faces too)
	for f: Variant in b.get("faces", []):
		if (f as Dictionary).get("node") is MeshInstance3D:
			boards.append((f as Dictionary)["node"])
	var front := frame * _box_of(named["front board"], root) if named.has("front board") \
		else AABB(Vector3(-CASE_W, FLOOR_Y - 0.03, -0.8), Vector3(CASE_W, 0.03, 1.6))
	var faces := {}
	for fd: Dictionary in b.get("faces", []):
		var nm := String(fd.get("name", ""))
		var mi: Node3D = fd.get("node")
		if nm.is_empty() or mi == null or faces.has(nm):
			continue
		var xf := frame * _chain(mi, root) * (fd.get("xform", Transform3D.IDENTITY) as Transform3D)
		var part: PropPart = fd.get("part")
		var size: Vector2 = part.size if part != null and part.size is Vector2 else Vector2.ZERO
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
	for mi: Variant in list:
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
## How far behind the leaf turning over it a resting leaf is cut away already (page widths): [constant LEAF_SHADER]'s `NEAR`. A
## leaf's sheet strays from its roll by less ([method leaf_mesh]).
const LEAF_NEAR := 0.0004
## How much of the light on one side of a leaf comes through to the other ([constant LEAF_SHADER]'s `through`), as a legal pad's
## sheet passes it ([constant LegalPad.THROUGH]): a leaf standing mid-turn, its seen side away from the lamp, is dim paper.
const LEAF_THROUGH := 0.45


## A leaf's sheet for [constant LEAF_SHADER] to bend: a grid whose points say only where they are across and along the leaf (UV),
## cut fine across the roll into the binding - on the spine's side, [param side] (1 a right leaf, -1 a left) - and finest at the
## spine itself, where the paper turns in a bend a few thousandths of a page across: cut evenly there, the sheets of two leaves
## leaving the spine together stray from their curves by more than lies between them. [param ext] is the page target's margin
## past the leaf's edge (page widths). Pure.
static func leaf_mesh(side: float, ext: float) -> ArrayMesh:
	var roll := CURL_INTO / (1.0 + ext)
	var us := PackedFloat32Array()
	for i in LEAF_CUTS.x:
		us.append(roll * pow(float(i) / float(LEAF_CUTS.x), 2.0))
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
	var pad: float = drawing.page_pad.call()
	var top: float = drawing.page_pad_top.call()
	var bottom: float = drawing.page_pad_bottom.call()
	m.mesh = leaf_mesh(side, pad / BookLayout.PAGE.x)
	var sh := Shader.new()
	sh.code = LEAF_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("side", side)
	mat.set_shader_parameter("through", LEAF_THROUGH)
	mat.set_shader_parameter("page_h", BookKit.PAGE_H)
	# the page target's margin, in page widths: what hangs off a page shows past the leaf's edge
	mat.set_shader_parameter("ext", pad / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_top", top / BookLayout.PAGE.x)
	mat.set_shader_parameter("ext_bot", bottom / BookLayout.PAGE.x)
	m.material_override = mat
	# The shader moves every vertex; without a generous AABB the leaf is culled mid-turn.
	m.custom_aabb = AABB(Vector3(-1.2, -0.2, -BookKit.PAGE_H), Vector3(2.4, 1.5, BookKit.PAGE_H * 2.0))
	book.node.add_child(m)
	return m


func begin_session() -> void:
	super.begin_session()
	_turn_secs = float(setting("turn_secs"))
	_turn_varies = float(setting("turn_varies"))
	_turn_seed = format.feed.session_seed() if format != null and format.feed != null else 0
	_turn_of = [-1, 0.0]
	_reset_turn()


func release() -> void:
	super.release()
	_reset_turn()


func bind_captions(subs: Variant) -> bool:
	super.bind_captions(subs)
	_reset_turn()
	return false


func _reset_turn() -> void:
	book.spread = 0
	book.turn_t = -1.0


## How long the leaf leaving [param spread] takes to turn (seconds): the book's own, where a part plans no turns.
func turn_secs(spread: int) -> float:
	if int(_turn_of[0]) != spread:
		_turn_of = [spread, turn_secs_of(_turn_secs, _turn_varies, _turn_seed, spread)]
	return float(_turn_of[1])


## A turn of [param secs] that strays [param varies] of it either way, as the leaf leaving [param spread] takes it in session
## [param seed]: a pure function, so a render turns each leaf as the live show did, and a scrub finds it turning the same.
static func turn_secs_of(secs: float, varies: float, seed: int, spread: int) -> float:
	if varies <= 0.0:
		return secs
	var u := float(hash([seed, "leaf turn", spread]) & 0xFFFF) / 65535.0
	return secs * (1.0 + clampf(varies, 0.0, 0.9) * (2.0 * u - 1.0))


func owns_bookend() -> bool:
	return true


func advance(_features: Variant, delta: float, bookend: float) -> void:
	super.advance(_features, delta, bookend)
	if _make_task >= 0 and WorkerThreadPool.is_task_completed(_make_task):
		_land_make()
	# The book fades in on its own, quickly: the Director's fade-in lasts the whole intro hold. The
	# Director's value still brings the ending down.
	var t := maxf(format.feed.show_time(), 0.0)
	var slen := format.feed.show_length()
	var b: float = book.fade_out.call(bookend)
	if slen <= 0.0 or t < slen * 0.5:
		b = clampf(t / FADE_IN, 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	_env.adjustment_brightness = clampf(b * format.feed.live_fade, 0.0, 1.0)
	var lay := pages.layout
	if lay == null:
		return
	if lay != _laid:
		# typeset again: the same text keeps its spread, a new one opens at the first
		_laid = lay
		book.spread = clampi(book.spread if pages.reflowed else 0, 0, maxi(0, lay.spreads() - 1))
	book.open = book.open_now.call()
	_refresh_cover()
	_tick_turn(delta)
	book.turn_k = _turn_k()
	_place_leaves()


# --- the leaf ------------------------------------------------------------------

## Turn when the voice is about to arrive: the spread to show is decided from the next word and its start
## time, so the leaf is over by the time it is spoken. A jump of more than one spread (a restart, a
## reflow) is not a turn and simply lands. Where a pen's plan turns the leaves ([method PageState.leaf_turn]), the leaf is where
## its plan has it.
func _tick_turn(delta: float) -> void:
	var planned: BookKit.LeafTurn = page_st.leaf_turn(pen_st) if page_st != null and pen_st != null else null
	if planned != null:
		var last := maxi(0, pages.layout.spreads() - 1)
		book.spread = clampi(planned.spread, 0, last)
		var k := planned.k
		_turn_len = BookKit.TURN_TIME
		book.turn_t = k * _turn_len if k >= 0.0 and planned.to == book.spread + 1 and book.spread < last else -1.0
		book.turn_to = book.spread + 1
		return
	if book.turn_t >= 0.0:
		book.turn_on(delta, _turn_len)
		return
	var want := book.spread
	var r := pages.reading()
	if r != null:
		want = pages.spread_of(r.layout, book.spread)
		var ni := r.sub + 1
		var map := pages.map
		if ni < map.size() and map[ni] >= 0:
			var ns := pages.spread_of(map[ni], book.spread)
			if ns > want and heard_now(pages.subs, 0.0) >= pages.heard().t0[ni] - _turn_lead():
				want = ns
	want = _spread_wanted(want)
	if want == book.spread:
		return
	if want == book.spread + 1:
		if not book.turn_ready.call():
			return                   # something on the open spread must settle first
		book.turn_to = want
		_turn_len = turn_secs(book.spread)
		book.turn_t = 0.0
		book.turning_back = false
	elif want == book.spread - 1 and bool(setting("turns_back")) and book.turn_ready.call():
		_turn_len = turn_secs(want)
		book.turn_back(want, _turn_len)
	else:
		book.spread = clampi(want, 0, maxi(0, pages.layout.spreads() - 1))


## The book starts closed and opens to the first spread: 0 closed, 1 open. A pure function of show time, so a render opens as the
## live session did. A format that closes the book again at the end, or times the opening by the words, overrides it; the leaves,
## the cover and the camera all follow it. It fades in over [constant FADE_IN], sits closed until [constant OPEN_DELAY] so the
## cover is seen, then opens over [constant OPEN_TIME].
const FADE_IN := 1.5
const OPEN_DELAY := 3.5
const OPEN_TIME := 5.0

## When the book lies open, its cover seen first: at once where it does not open.
func opened_by() -> float:
	return OPEN_DELAY + OPEN_TIME if _opens() else 0.0


func _open_now_own() -> float:
	if not _opens():
		return 1.0
	var t := maxf(format.feed.show_time(), 0.0)
	return smoothstep(0.0, 1.0, clampf((t - OPEN_DELAY) / OPEN_TIME, 0.0, 1.0))


## Whether the book opens (`opens`): read once into a typed field, again as a note sets it ([method settings_changed]).
func _opens() -> bool:
	if not _opens_taken:
		_opens_taken = true
		_opens_set = bool(setting("opens"))
	return _opens_set


var _opens_taken := false
var _opens_set := true


func _set_cover(title: String, author: String) -> void:
	_cover_title = title
	_cover_by = author
	_say_cover()


func _turn_k() -> float:
	if book.turn_t < 0.0:
		return 0.0
	return smoothstep(0.0, 1.0, book.turn_t / _turn_len)


## (asked of the part that answers `book_place_leaves`, else the book's own, [method _place_leaves_own])
func _place_leaves() -> void:
	if _leaves_by.is_valid():
		_leaves_by.call()
	else:
		_place_leaves_own()
	fill_gutter()


## The page block closed at the spine on each side: from the spine to where that side's block begins (held back from it, where the
## leaves dip into the gutter), its head and tail page edges in the blocks' own look, each its profile from the leaves' curve a
## hair under them down to the boards - so the book's ends show a block bound at its spine, never a hollow under the paper. Built
## again only where a block or its leaf moved (a spread's thickness).
func fill_gutter() -> void:
	if book.stack_l == null or book.stack_r == null:
		return
	var inner_l := absf(book.stack_l.position.x) - absf(book.stack_l.scale.x) * BLOCK.x * 0.5
	var inner_r := absf(book.stack_r.position.x) - absf(book.stack_r.scale.x) * BLOCK.x * 0.5
	var key := "%.4f|%.4f|%.4f|%.4f" % [inner_l, inner_r, book.stack_depth.x, book.stack_depth.z]
	if key == _gutter_key:
		return
	_gutter_key = key
	if _gutter_l == null:
		_gutter_l = MeshInstance3D.new()
		_gutter_l.name = "Gutter left"
		_gutter_l.set_meta("shadow_own", true)       # (built again as the spreads go by: it casts itself)
		book.pivot.add_child(_gutter_l)
		_gutter_r = MeshInstance3D.new()
		_gutter_r.name = "Gutter right"
		_gutter_r.set_meta("shadow_own", true)
		book.node.add_child(_gutter_r)
	var look := _block_look()
	_gutter_l.mesh = gutter_mesh(-1.0, inner_l, book.stack_depth.x)
	_gutter_r.mesh = gutter_mesh(1.0, inner_r, book.stack_depth.z)
	# (its head and tail in the blocks' page edges; its top keeps the gutter's dark)
	for g: Variant in [_gutter_l, _gutter_r]:
		if (g as MeshInstance3D).mesh != null:
			((g as MeshInstance3D).mesh as ArrayMesh).surface_set_material(0, look)


## How high a leaf resting at [param base] stands [param s] (page widths) from the spine: rolled into the binding from the spine's
## height as a quarter circle over [constant CURL_INTO], flat past it - [constant LEAF_SHADER]'s rise, line for line.
static func leaf_rise(s: float, base: float) -> float:
	var g := clampf(s / CURL_INTO, 0.0, 1.0)
	return lerpf(SPINE_Y, base, sqrt(1.0 - (1.0 - g) * (1.0 - g)))


## How far from the spine a leaf rolls into the binding (page widths): [constant LEAF_SHADER]'s `CURL_INTO`.
const CURL_INTO := 0.12
## How far past the spine a leaf starts, along its own way (page widths): [LeafLine]'s `PAST_SPINE`.
const PAST_SPINE := 0.006


var _gutter_l: MeshInstance3D = null
var _gutter_r: MeshInstance3D = null
var _gutter_key := ""
## How far under the leaves the gutter's block stops (the book's units), so the two never fight for one surface.
const GUTTER_UNDER := 0.002
## How much further under the leaves the gutter block's top keeps (the book's units), clear of where they pass over it.
const GUTTER_TOP_UNDER := 0.004
## The gutter's dark: what shows of its block between two leaves, the binding's shadow.
const GUTTER_TONE := Color(0.30, 0.22, 0.15)
## How many steps the gutter's block takes across, following the leaves' curve; how far it runs on over the page block's end (the
## book's units: past the round of a make's block's edges, which would show between the two as a groove), and how far its head
## and tail stand out from the block's, so the two never fight for one surface where they lap.
const GUTTER_STEPS := 28
const GUTTER_LAP := 0.014
const GUTTER_OUT := 0.00015


## The gutter's block on side [param side] (-1 left, 1 right) from the spine out to [param reach] across and a lap over the page
## block's end there, under a leaf resting at [param base]: its head and tail, each the profile from the leaves' curve ([constant
## LEAF_SHADER]'s rise, where the leaf lies: [constant PAST_SPINE] toward the spine) a hair under them down to [constant FLOOR_Y],
## at either end of the page's depth. Null where there is no gap to fill. Pure.
static func gutter_mesh(side: float, reach: float, base: float) -> ArrayMesh:
	if reach <= 1e-4:
		return null
	var half_z := BLOCK.z * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# (cut by the roll's own turn, finest where it stands upright at the spine: cut evenly across, its chords there leave the
	# leaf's curve by more than lies between the two, and the gutter's dark shows along it)
	var tops := PackedVector2Array()
	for i in GUTTER_STEPS + 1:
		var sx := minf(CURL_INTO * (1.0 - cos(float(i) / float(GUTTER_STEPS) * PI * 0.5)), reach)
		# (where the leaf itself lies: a hair past the spine, [constant PAST_SPINE])
		tops.append(Vector2(side * (sx - PAST_SPINE), maxf(leaf_rise(sx, base) - GUTTER_UNDER, FLOOR_Y + 0.0005)))
		if sx >= reach:
			break
	# ...and on over the page block's end, so no groove shows where the two meet
	tops.append(Vector2(side * (reach + GUTTER_LAP), maxf(leaf_rise(reach + GUTTER_LAP, base) - GUTTER_UNDER, FLOOR_Y + 0.0005)))
	half_z += GUTTER_OUT
	# its head and tail: the profile down to the boards
	for z: Variant in [-half_z, half_z]:
		for i in tops.size() - 1:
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
	for i in tops.size() - 1:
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
	for p: Variant in pts:
		st.set_uv(Vector2((p as Vector3).x, (p as Vector3).z))
		st.add_vertex(p)


## How round the spine panel's long edges are (a share of half its thickness): the cloth rounding each joint as the case bends.
const SPINE_ROUND := 0.96
## The share of the spine's length and of its width its title takes.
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


## The title along the spine, on its outside, read from the head to the foot with the book lying shut: lettered as the make's
## `title` face is ([FaceWords]), as large as fits the panel's width and its length; none on a make whose name is written on a
## label.
func _fit_spine() -> void:
	if _spine == null:
		return
	if _spine_from != _rig and _spine_words != null:
		_spine_words.queue_free()
		_spine_words = null
	_spine_from = _rig
	var title: FaceWords = _rig.say("title", _cover_title) if _rig != null else null
	if _case.is_empty() or _labeled() or _cover_title.is_empty() or title == null:
		if _spine_words != null:
			_spine_words.visible = false
		return
	if _spine_words == null:
		var thick := float(_case["thick"])
		var part := title.part.duplicate()
		# (a part's size is centimeters of its thing; the panel is in the book's own units)
		part["size"] = Vector2(float(_case["deep"]) * SPINE_ROOM.x, (float(_case["long"]) - thick) * SPINE_ROOM.y) * 100.0
		part["fill"] = 1.0
		part["lines"] = 1
		# (the panel lying flat: its outside down, its words running from the head to the foot)
		_spine_words = FaceWords.of(part, Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0),
			Vector3(0.0, -1.0, 0.0)), Vector3(0.0, -thick * 0.5 - 0.0009, float((_case["xf"] as Transform3D).origin.z))),
				title.foil)
		_spine.add_child(_spine_words)
	_spine_words.visible = true
	_spine_words.hand_font(title.handed)
	_spine_words.say(_cover_title)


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
	book.pivot.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, hinge, 0.0)) \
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
	return _back_by != null and bool(_back_by.call(&"book_shut_back"))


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
	book.node.transform = book.node.transform * _over.affine_inverse() * now
	_over = now
	if book.desk_plane != null and is_instance_valid(book.desk_plane):
		book.desk_plane.transform = now.affine_inverse() * Transform3D(Basis.IDENTITY, Vector3(0.0, DESK_Y, 0.0))


var _over := Transform3D()       # what the book is turned by, shut over its back ([method _place_over])


## The look of the make's page blocks (their page edges), for the gutter's block to wear the same.
func _block_look() -> Material:
	for n in book.stack_l.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override != null:
			return mi.material_override
		if mi.mesh != null and mi.mesh.get_surface_count() > 0 and mi.mesh.surface_get_material(0) != null:
			return mi.mesh.surface_get_material(0)
	return null


func _place_leaves_own() -> void:
	var n := maxi(1, pages.layout.spreads() - 1)
	var prog := clampf(float(book.spread) / float(n), 0.0, 1.0)
	# The stacks thicken on the read side as the chapter goes by (a work read by reference: as its part says, `book_block`).
	var thick := OpenBook.stacks(STACK_LEAST, STACK_GROWS, prog, _block_by.call() if _block_by.is_valid() else Vector2.ZERO)
	book.stack_l.scale = Vector3(1.0, thick.x / BLOCK.y, 1.0)
	book.stack_r.scale = Vector3(1.0, thick.y / BLOCK.y, 1.0)
	var floor_y := FLOOR_Y
	# held back from the spine, where the leaves dip below the stacks' tops into the gutter (the block
	# spans x = STACK_GAP + 0.0075 .. 0.9925 from the spine)
	book.stack_l.position = Vector3(-(BookKit.STACK_GAP + 1.0) * 0.5, floor_y + thick.x * 0.5, 0.0)
	book.stack_r.position = Vector3((BookKit.STACK_GAP + 1.0) * 0.5, floor_y + thick.y * 0.5, 0.0)
	var yl := floor_y + thick.x
	var yr := floor_y + thick.y
	book.stack_depth = Vector4(yl, thick.x, yr, thick.y)
	# The gutter is shared: both leaves meet at the thin-stack height and rise to their own across the
	# gutter, as bound pages do (else the ruled lines step across the binding).
	var spine := SPINE_Y
	for leaf: Variant in [book.leaf_l, book.leaf_r, book.leaf_t]:
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("spine_y", spine)
	var turning := book.turn_t >= 0.0
	var left_page := book.spread * 2
	var right_page := (book.turn_to if turning else book.spread) * 2 + 1
	_bind(book.leaf_l, left_page, -1, yl)
	_bind(book.leaf_r, right_page, -1, yr)
	book.leaf_t.visible = turning
	var over := Vector4.ZERO
	if turning:
		var k := _turn_k()
		var a := PI * k
		var mat := book.leaf_t.material_override as ShaderMaterial
		mat.set_shader_parameter("angle", a)
		var bend := _leaf_bend(a)
		mat.set_shader_parameter("curl", bend.x)
		mat.set_shader_parameter("lift", bend.y)
		var base := lerpf(yr, yl, k) + 0.003
		_bind(book.leaf_t, book.spread * 2 + 1, book.turn_to * 2, base)
		over = Vector4(a, bend.x, bend.y, base)
	# A resting leaf keeps to its own side of the one turning over it, down in the binding where their papers would cross: the
	# page it rose from behind it, the page it lands on before its face (the left one while the book lies open, its half
	# unturned).
	for side: Variant in [[book.leaf_l, 1.0], [book.leaf_r, -1.0]]:
		var mat := (side[0] as MeshInstance3D).material_override as ShaderMaterial
		var lies: bool = turning and (side[0] != book.leaf_l or book.pivot.transform.is_equal_approx(Transform3D.IDENTITY))
		mat.set_shader_parameter("turning_side", float(side[1]) if lies else 0.0)
		mat.set_shader_parameter("turning_leaf", over)
	# The opening: the left half folded over the right with the case ([method _place_case]), paper leaves lying flat between the
	# boards while it is shut and swelling off their blocks as it opens.
	var op := book.open
	var swell := SWELL * smoothstep(0.0, 1.0, op) if _bare_leaves else 0.0
	for leaf: Variant in [book.leaf_l, book.leaf_r]:
		((leaf as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("lift", swell)
	_place_case(op)
	_place_over(op, shut_back())


## How high a resting leaf lies [param s] page widths out from the spine (the book's units; the right leaf's where [param right],
## else the left's): as [constant LEAF_SHADER] bends it, out of the gutter to its page block; past its edge, as high as its edge.
func leaf_height(s: float, right: bool) -> float:
	var base := book.stack_depth.z if right else book.stack_depth.x
	var at := minf(s, 1.0)
	# (the shader's own `lift`, a resting leaf's; the spine where both leaves meet, [method _place_leaves_own])
	var lift := SWELL
	return lift * (1.0 - exp(-at * 7.0)) - lift * 0.3 * at \
		+ lerpf(SPINE_Y, base, sqrt(1.0 - (1.0 - minf(at / CURL_INTO, 1.0)) ** 2))


## Where the desk's face is under the book (the book's units).
func desk_height() -> float:
	return DESK_Y


## How high the spine lies, where every leaf's paper comes down to meet it (the book's units).
func spine_height() -> float:
	return SPINE_Y


func _bind(leaf: MeshInstance3D, page: int, back_page: int, y: float) -> void:
	var mat := leaf.material_override as ShaderMaterial
	mat.set_shader_parameter("base_y", y)
	var need := book.needed_pages()
	mat.set_shader_parameter("front", drawing.picture_of(page, need, pages.layout))
	mat.set_shader_parameter("front_glow", drawing.lit_of(page))
	mat.set_shader_parameter("glow", drawing.glow)
	mat.set_shader_parameter("has_back", 1.0 if back_page >= 0 else 0.0)
	if back_page >= 0:
		mat.set_shader_parameter("back", drawing.picture_of(back_page, need, pages.layout))
		mat.set_shader_parameter("back_glow", drawing.lit_of(back_page))


# --- the painted cover ------------------------------------------------------------------

## How far off the board a painted cover's plate lies and its picture off its ground (the book's units), and the least of the
## board's height a plate between the cover's words may be.
const PLATE_LIFT := 0.0011
const PLATE_GAP := 0.0003
const ROOM_LEAST := 0.2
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


## The plate laid again when its painting, its shape or its fit changed, shown while there is a painting ([method
## CoverPlate.lay]). A new painting is read once for its ground ([CoverPicture]).
func _refresh_cover() -> void:
	var key := cover_key if not cover_key.is_empty() else pages.layout.cover_key
	var tex: Texture2D = pages.pictures.texture_for(key) if not key.is_empty() else null
	var state := "%s|%s|%d" % [key, _cover_room, tex.get_instance_id() if tex != null else 0]
	if state == _cover_drawn:
		return
	_cover_drawn = state
	if tex != _cover_tex or _cover_seen == null:
		_cover_seen = CoverPicture.of(tex.get_image() if tex != null else null)
	_cover_tex = tex
	_cover_plate.lay(_cover_room, tex, _cover_seen, _cover_most, cover_scale, cover_shift, PLATE_GAP)


## Where a painted cover's picture [param shape] (its pixels) stands on its plate [param size] (pixels): whole, as large as fits
## - the subject of one on a plain ground ([param seen]) taking at most [param most] of the plate each way - at [param scale] of
## that, moved by [param shift] across what the plate leaves round it. Pure, for a test.
static func cover_plan(size: Vector2, shape: Vector2, seen: CoverPicture, most: float, scale: float,
		shift: Vector2) -> CoverPlan:
	var p := CoverPlan.new()
	p.room = Rect2(Vector2.ZERO, size)
	if shape.x <= 0.0 or shape.y <= 0.0 or size.x <= 0.0 or size.y <= 0.0:
		p.picture = Rect2(p.room.get_center(), Vector2.ZERO)
		return p
	var k := minf(size.x / shape.x, size.y / shape.y)
	if seen != null and seen.plain:
		var sub := seen.subject.size
		k = minf(k, minf(most * size.x / maxf(sub.x * shape.x, 1.0), most * size.y / maxf(sub.y * shape.y, 1.0)))
	k *= clampf(scale, COVER_LEAST, 1.0)
	var drawn := shape * k
	var free := size - drawn
	p.picture = Rect2(free * 0.5 * (Vector2.ONE + shift.clamp(-Vector2.ONE, Vector2.ONE)), drawn)
	return p


## Where a painted cover's picture lies on its plate, in the plate's pixels ([method cover_plan]).
class CoverPlan:
	extends RefCounted
	var room := Rect2()              # the plate
	var picture := Rect2()           # the picture drawn, whole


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


# --- hooks for a book in another hand ----------------------------------------------

## How a turning leaf bends at angle [param a] (0 lying right, PI lying left): `(curl, lift)` - paper curls over the
## spine and swells off it. The swell is along the leaf's own normal, which points down once the leaf is past
## vertical, so the lift is signed by side (0 at vertical, so continuous); unsigned it sank the landing leaf under
## the page it covers.
func _leaf_bend(a: float) -> Vector2:
	if not _bare_leaves:
		return Vector2.ZERO
	return Vector2(1.1 * sin(a), 0.05 * (1.0 - sin(a)) * (1.0 if a < PI * 0.5 else -1.0))


## (asked of the part that answers `book_turn_lead`, else the book's own, [method _turn_lead_own])
func _turn_lead() -> float:
	return _turn_lead_by.call() if _turn_lead_by.is_valid() else _turn_lead_own()


## How long before the next spread's first word the leaf starts to turn: [constant BookKit.TURN_LEAD], so it lands as the
## word is said. A format that rests the voice for its turn starts it earlier, as the rest begins.
func _turn_lead_own() -> float:
	return BookKit.TURN_LEAD


## (asked of the part that answers `book_spread_wanted`, else the book's own, [method _spread_wanted_own])
func _spread_wanted(want: int) -> int:
	return _spread_by.call(want) if _spread_by.is_valid() else _spread_wanted_own(want)


## The spread to show, given [param want], the one the reading is on. That one, in print; a format with pages the
## voice never reads (a pop-up book's sources) turns to them once the reading is done.
func _spread_wanted_own(want: int) -> int:
	return want


## Debug line for probes.
func debug_line() -> String:
	return debug_line_own() + String(format.asked("book_debug_more", [], ""))


func debug_line_own() -> String:
	var lay := pages.layout
	if lay == null:
		return "no layout"
	var r := pages.reading()
	return "spread %d/%d turn %.2f arc %.2f reading %s" % [book.spread, lay.spreads(),
		_turn_k(), float(format.asked("book_arc", [], 0.0)), "word %d (%d heard) %.2f" % [r.layout, r.sub, r.frac] if r != null
		else "none"]
