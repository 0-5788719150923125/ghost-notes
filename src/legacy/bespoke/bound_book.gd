extends FormatPart
class_name BoundBookPart

## BoundBookPart - the book bound: its desk, the book's make, its leaves, the leaf turned as the reading reaches the next spread
## and the cover opened: a part of every book's definition, after its pages ([BookPagesPart], `the_pages`) and before the page
## drawn ([BookPagePart], `the_page`), whose page targets its leaves show.
##
## Real 3D: the stage SubViewport has a world of its own, the definition's [WorldPart] (its root, environment and eye, the lens
## long: a wide one stood close makes every downstroke converge on one vanishing point, so roman type leans like italics toward
## the frame's edges), so the book is geometry in it: a lamp, a desk, the book, and three leaves (the left page, the right page,
## and the one being turned), each leaf a subdivided plane bent by `LEAF_SHADER` along its roll into the binding and, while
## turning, swung over the spine with a curl.
##
## THE BOOK IS A PROP IN A ROLE ([PropMakes], its `role`: `bound_book` a clothbound book, `composition_book` a composition book's
## marbled boards and taped spine; the same make a desk's books lie closed as, [BookMake]), its make chosen on the note's Props
## card ([BookProps], kept in its `makes`; else the set's `makes`, else the role's own) and played where it has the parts and
## faces the role needs; another chosen while the note plays is built on a worker and stood in place of the one before. It is
## built lying open and stood in the book's frame by [method place]: its `back board` a case half wide, its top where the blocks
## stand, its left edge the spine. What lies left of the spine hangs off one pivot there, folded over the right half while the
## book is closed. THE BOARDS ARE ONE CASE, BOUND AT THE SPINE ([method case_spine], [method _place_case]): a spine panel of the
## make's own cloth as wide as the shut book is thick, hinged to both boards - upright across the book's back while it is shut,
## its title along it, flat under the gutter while it lies open, each board that half its width out from the spine - as wide as
## the book's blocks are thick together ([method _fit_case]). THE PAGES LIE AS A BOUND BOOK'S DO ([BookSection]): the blocks
## thicken on the read side as the chapter goes by, both open pages come off the spine at one height and roll onto their own block
## by their paper's own length, and each block is built in section under its page ([method fill_blocks]) in the look of the make's
## `block left` and `block right`, its fore-edge the ramp its fanned leaves end on. THE BOOK WEARS ITS MAKE AS WRITTEN, as the
## Props card pictures it: its cloth is the make's, changed by choosing or refining the book there, never by the session. THE
## COVER IS THE MAKE'S: the title is said on its `title` face, the author on its `author` and the subtitle on its `subtitle` where
## it has one ([method _say_cover], [method PropRig.say]), each in that face's own lettering ([FaceWords]: its typeface, size,
## ink, rim or foil) - in a hand's font where a part gives one ([member OpenBook.cover_font]) - and the title along the spine as
## its face letters it.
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
// How the leaf comes off the spine onto its block ([BookSection]: it leaves at roll.x off its flat, turns to roll.y over roll.z
// of its length and back to flat over roll.w), and how high it meets the spine: both pages of a book lying open at ONE height
// however unevenly it is read - see _place_leaves.
uniform vec4 roll = vec4(0.0);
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

// Where the paper s along the leaf from the spine lies, (across, up): its line ([LeafLine]'s roll_line - the paper's own length,
// so what is printed on it is nowhere stretched) swung about the spine by `angle`. Both leaves reach a hair past the spine, so
// no crack ever opens between them for the cloth to show through - ALONG THE LEAF'S OWN FLAT, not along world x: a turning leaf
// that has swung over is flipped, and a world-x overlap puts its landed text to the side of the flat page that takes over from
// it.
vec2 leaf_at(float s) {
	vec2 l = roll_line(s, roll, curl) - vec2(PAST_SPINE, 0.0);
	return vec2(l.x * cos(angle) - l.y * sin(angle), l.x * sin(angle) + l.y * cos(angle) + spine_y);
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
var _case_gap := 0.0             # ...and how far apart it holds the boards shut ([method _fit_case])
var _geo := {}                   # the make as it stands ([method place]), for its spine made again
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
var _heap_under: MeshInstance3D  # a heap of leaves going over ([LeafLeap]): its under face (its upper is the leaf turning)
var _heap_body: MeshInstance3D   # ...and its edges
var _kept: Array[KeptPicture] = []   # ...the pages that lay open as drawn, made as first kept: left, its lit, right, its lit
var _show_at := -1.0             # the show's time a frame ago, and how many frames since it was sought to another moment
var _sought := 0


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
	_heap_under = _leaf(1.0)
	_heap_under.visible = false
	_heap_body = MeshInstance3D.new()
	_heap_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	book.node.add_child(_heap_body)
	_kept.clear()


## Where the page blocks stand: the boards' top (the book's units).
const FLOOR_Y := -0.043
## Where the desk of the book's own world lies under it (the book's units).
const DESK_Y := -0.075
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
	return {"b": b, "geo": geo, "case": case_spine(role, choice, geo, CASE_GAP)}


## The case's spine for role [param role]'s make [param choice] stood as [param geo] ([method place]): a panel built as any prop
## is ([Props]) in the make's own cloth - its `spine` part's material, else that of what wraps its boards at the spine, else its
## back board's - as long as the boards, as thick as they are and as wide as the shut book is thick ([param gap]) between the
## boards' middles, its long edges round. `{node, xf, long, thick, deep}`: its node, where that stands with the panel lying
## flat round the origin (the book's units), the width between its two hinges, the boards' thickness and its length along the
## spine; {} where there is no make. Touches no tree.
static func case_spine(role: String, choice: Dictionary, geo: Dictionary, gap: float) -> Dictionary:
	if geo.is_empty():
		return {}
	var sp := PropMakes.spec(role, choice, hash([role, "book"]))
	var back: AABB = geo["back"]
	var k := (geo["frame"] as Transform3D).basis.x.length()
	var thick := back.size.y
	var long := gap + thick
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
	_geo = geo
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
	# (the make's blocks lend their look to the blocks built for the book as it lies, [method fill_blocks], and are not seen)
	book.stack_l.visible = false
	book.stack_r.visible = false
	_blocks_key = ""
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


## How many strips a leaf's sheet is cut into across what of it may roll into the binding ([constant LEAF_FINE] of it from the
## spine), across the rest of it, and along it.
const LEAF_CUTS := Vector3i(24, 36, 30)
const LEAF_FINE := 0.25
## How much of the light on one side of a leaf comes through to the other ([constant LEAF_SHADER]'s `through`), as a legal pad's
## sheet passes it ([constant Sheet.THROUGH]): a leaf standing mid-turn, its seen side away from the lamp, is dim paper.
const LEAF_THROUGH := 0.45


## A leaf's sheet for [constant LEAF_SHADER] to bend: a grid whose points say only where they are across and along the leaf (UV),
## cut fine on the spine's side - [param side] (1 a right leaf, -1 a left) - where the paper rolls into the binding. [param ext]
## is the page target's margin past the leaf's edge (page widths). Pure.
static func leaf_mesh(side: float, ext: float) -> ArrayMesh:
	var fine := LEAF_FINE / (1.0 + ext)
	var us := PackedFloat32Array()
	for i in LEAF_CUTS.x:
		us.append(fine * float(i) / float(LEAF_CUTS.x))
	for i in LEAF_CUTS.y + 1:
		us.append(lerpf(fine, 1.0, float(i) / float(LEAF_CUTS.y)))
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
	_sought = SOUGHT_FRAMES
	if book.leap != null:
		book.leap.drop()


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
	# (a show sought to another moment lies as it lies there: no leaves go over for it)
	_sought = SOUGHT_FRAMES if _show_at >= 0.0 and absf(t - _show_at - delta) > SOUGHT_SECS else maxi(_sought - 1, 0)
	_show_at = t
	var leap := book.leap
	if lay != _laid:
		# typeset again: the same text keeps its spread, a new one opens at the first, or where the part beside it lays it open
		# - the leaves between going over where the pages that lay open were kept for it ([LeafLeap])
		var was := Vector2(book.stack_depth.y, book.stack_depth.w)
		var leaps := _laid != null and _may_leap() and leap.held
		_laid = lay
		if not pages.reflowed:
			book.spread = 0
			book.spread = _spread_wanted(0)
		book.spread = clampi(book.spread, 0, maxi(0, lay.spreads() - 1))
		if leaps:
			_leap_to(book.spread, was, _stacks().x < was.x)
		elif leap != null:
			leap.drop()
	book.open = book.open_now.call()
	_refresh_cover()
	_tick_turn(delta)
	if leap != null:
		if leap.asked and not leap.held:
			_keep_open()
		elif not leap.asked:
			leap.held = false
		leap.asked = false
	book.turn_k = _turn_k()
	_place_leaves()


# --- the leaf ------------------------------------------------------------------

## Turn when the voice is about to arrive: the spread to show is decided from the next word and its start
## time, so the leaf is over by the time it is spoken. A jump of more than one spread (a restart, a
## reflow) is not a turn and simply lands. Where a pen's plan turns the leaves ([method PageState.leaf_turn]), the leaf is where
## its plan has it.
func _tick_turn(delta: float) -> void:
	var leap := book.leap
	if leap != null and leap.running():
		if _sought == 0:
			leap.on(delta)
			return
		leap.drop()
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
		if leap != null:
			leap.fanning = false
		return
	var by_one := want == book.spread + 1 or (want == book.spread - 1 and bool(setting("turns_back")))
	if _may_leap() and not (by_one and not leap.fanning):
		# Opened further off than a leaf ([LeafLeap]): a few leaves are fanned over one by one, quickly; more go over as a
		# heap first, once the pages lying open are kept as they are drawn (a frame on).
		want = clampi(want, 0, maxi(0, pages.layout.spreads() - 1))
		if not leap.fanning and absi(want - book.spread) > LeafLeap.FAN_MOST + 1:
			if leap.held:
				_leap_to(want, Vector2(book.stack_depth.y, book.stack_depth.w), want < book.spread)
			else:
				leap.asked = true
			return
		if want != book.spread:
			_turn_len = leap.fan()
			if want > book.spread:
				book.turn_to = book.spread + 1
				book.turn_t = 0.0
				book.turning_back = false
			else:
				book.turn_back(book.spread - 1, _turn_len)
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
		if leap != null:
			leap.drop()


## How far a frame's show time may be from the last frame's and its length (seconds) before the show was sought to another
## moment, and for how many frames after one the book lands where it is wanted.
const SOUGHT_SECS := 0.75
const SOUGHT_FRAMES := 3


## Whether leaves may go over to a page far off now ([member OpenBook.leap], where a part beside the book gives it one): the
## book lying open, the show playing on from the frame before.
func _may_leap() -> bool:
	return book.leap != null and _sought == 0 and book.open >= 1.0


## The pages lying open kept as they are drawn now ([KeptPicture]), for a heap of leaves to go over them.
func _keep_open() -> void:
	if _kept.is_empty():
		for i in 4:
			_kept.append(KeptPicture.new())
			book.node.add_child(_kept[i])
	var l := book.spread * 2
	var r := (book.turn_to if book.turn_t >= 0.0 else book.spread) * 2 + 1
	var need := book.needed_pages()
	_kept[0].keep(drawing.picture_of(l, need, pages.layout))
	_kept[1].keep(drawing.lit_of(l))
	_kept[2].keep(drawing.picture_of(r, need, pages.layout))
	_kept[3].keep(drawing.lit_of(r))
	book.leap.held = true


## A leap begun to spread [param target] from blocks [param was] thick, back to an earlier page where [param back]: the book
## lies at the spread its heap lands on, the leaves after it fanned on from there ([method _tick_turn]).
func _leap_to(target: int, was: Vector2, back: bool) -> void:
	book.spread = target
	# (never landing on the last spread, where the pages typeset run out, unless it is the one wanted)
	book.leap.begin(was, _stacks(), target, maxi(target, pages.layout.spreads() - 2), back)
	book.spread = book.leap.at
	book.turn_t = -1.0
	book.turning_back = false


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
	fill_blocks()


## The page blocks: each side's leaves in section under the page open on it ([method BookSection.profile]), from the spine out to
## its fore-edge - its head and tail in the look of the make's own blocks, their top the leaf's own line a hair under it, their
## fore-edge the ramp its fanned leaves end on - so a page lies on its block wherever it lies, and the book's ends show a block
## bound at its spine. Built again only where a block or its leaf's roll changed (a spread's thickness, the cover opening),
## and with it what casts its shadow ([method block_caster]): the block itself casts none.
func fill_blocks() -> void:
	if book.stack_l == null or book.stack_r == null:
		return
	var key := "%s|%s|%.4f|%.4f" % [book.roll_l, book.roll_r, book.stack_depth.y, book.stack_depth.w]
	if key == _blocks_key:
		return
	_blocks_key = key
	if _block_l == null:
		_block_l = _block_under(book.pivot, "Block left")
		_block_r = _block_under(book.node, "Block right")
	var look := _block_look()
	var left := BookSection.profile(book.roll_l, book.stack_depth.y)
	var right := BookSection.profile(book.roll_r, book.stack_depth.w)
	_block_l.mesh = block_mesh(-1.0, left)
	_block_r.mesh = block_mesh(1.0, right)
	(_block_l.get_child(0) as MeshInstance3D).mesh = block_caster(-1.0, left)
	(_block_r.get_child(0) as MeshInstance3D).mesh = block_caster(1.0, right)
	# (its head, tail and fore-edge in the blocks' page edges; its top and its end at the spine keep the gutter's dark)
	for g: MeshInstance3D in [_block_l, _block_r]:
		(g.mesh as ArrayMesh).surface_set_material(0, look)


## A page block under [param parent]: drawn, casting nothing itself, and under it what casts its shadow in its place (as
## [method ShadowCasters.cut_under] leaves a caster: a block's faces are far longer than a candle's shadow draws true).
func _block_under(parent: Node3D, called: String) -> MeshInstance3D:
	var block := MeshInstance3D.new()
	block.name = called
	block.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.set_meta("shadow_twin", true)
	var caster := MeshInstance3D.new()
	caster.name = "ShadowTwin"
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.material_override = _caster_look()
	caster.set_meta("shadow_of", true)
	block.add_child(caster)
	parent.add_child(block)
	return block


## How far past the spine a leaf starts, along its own flat (page widths): [LeafLine]'s `PAST_SPINE`.
const PAST_SPINE := 0.006


var _block_l: MeshInstance3D = null
var _block_r: MeshInstance3D = null
var _blocks_key := ""
## How far under the leaves a block's head and tail stop (the book's units), so the two never fight for one surface.
const GUTTER_UNDER := 0.002
## How much further under the leaves a block's top keeps (the book's units), clear of where they pass over it.
const GUTTER_TOP_UNDER := 0.004
## The gutter's dark: what shows of a block between two leaves, the binding's shadow.
const GUTTER_TONE := Color(0.30, 0.22, 0.15)
## How far inside the leaves' outer edge a block's fore-edge stands (the book's units).
const FORE_IN := 0.003


## The page block on side [param side] (-1 left, 1 right) in section [param prof] ([method BookSection.profile]: across from
## where its leaf meets the spine - [constant PAST_SPINE] short of the spine itself, as the leaf lies - and up over the
## boards), from [constant FLOOR_Y] up: its head and tail at either end of the page's depth, a hair under the leaf; its
## fore-edge; and, in the gutter's dark, its top further under the leaf and its end at the spine, where the other block's
## meets it. Solid from its leaf to the board all the way in to the spine. Pure.
static func block_mesh(side: float, prof: BookSection.Profile) -> ArrayMesh:
	var half_z := BLOCK.z * 0.5
	var n := prof.top.size()
	var tops := PackedVector2Array()
	var lows := PackedVector2Array()
	for i in n:
		var x := side * maxf(prof.top[i].x - PAST_SPINE, 0.0)
		tops.append(Vector2(x, FLOOR_Y + maxf(prof.top[i].y - GUTTER_UNDER, 0.0)))
		lows.append(Vector2(x, FLOOR_Y))
	var fore := PackedVector2Array()
	for p in prof.fore:
		fore.append(Vector2(side * (p.x - PAST_SPINE - FORE_IN), FLOOR_Y + maxf(p.y - GUTTER_UNDER, 0.0)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)       # (each face flat: an end and the fore-edge meet at a corner, never a rounding)
	var foot := Vector2(fore[0].x, FLOOR_Y)
	for z: float in [-half_z, half_z]:
		var out := Vector3(0.0, 0.0, signf(z))
		for i in n - 1:
			_quad(st, Vector3(lows[i].x, lows[i].y, z), Vector3(lows[i + 1].x, lows[i + 1].y, z),
				Vector3(tops[i + 1].x, tops[i + 1].y, z), Vector3(tops[i].x, tops[i].y, z), out)
		# (what lies past the top leaf's edge, out to the ramp)
		for j in fore.size() - 1:
			_quad(st, Vector3(foot.x, foot.y, z), Vector3(fore[j + 1].x, fore[j + 1].y, z), Vector3(fore[j].x, fore[j].y, z),
				Vector3(foot.x, foot.y, z), out)
	for j in fore.size() - 1:
		_quad(st, Vector3(fore[j].x, fore[j].y, -half_z), Vector3(fore[j + 1].x, fore[j + 1].y, -half_z),
			Vector3(fore[j + 1].x, fore[j + 1].y, half_z), Vector3(fore[j].x, fore[j].y, half_z), Vector3(side, 0.5, 0.0))
	st.generate_normals()
	var mesh := st.commit()
	# ...and its top, further under the leaves and in the gutter's own dark: where a crack opens between them at the spine (a leaf
	# lifting to turn) it is the gutter's shadow that shows, never the boards' cloth; and its end at the spine
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	dark.set_smooth_group(-1)
	for i in n - 1:
		var a := tops[i] - Vector2(0.0, GUTTER_TOP_UNDER)
		var b := tops[i + 1] - Vector2(0.0, GUTTER_TOP_UNDER)
		_quad(dark, Vector3(a.x, a.y, -half_z), Vector3(b.x, b.y, -half_z), Vector3(b.x, b.y, half_z), Vector3(a.x, a.y, half_z),
			Vector3.UP)
	_quad(dark, Vector3(tops[0].x, tops[0].y, -half_z), Vector3(lows[0].x, lows[0].y, -half_z),
		Vector3(lows[0].x, lows[0].y, half_z), Vector3(tops[0].x, tops[0].y, half_z), Vector3(-side, -0.2, 0.0))
	dark.generate_normals()
	dark.commit(mesh)
	mesh.surface_set_material(1, _gutter_dark())
	return mesh


## The longest step of what casts a block's shadow (the book's units): as fine as a leaf is cut along its depth, and on a desk
## under [constant ShadowCasters.MOST].
const CAST_STEP := 0.04


## What casts the shadow of the page block on side [param side] in section [param prof] ([method block_mesh]'s own shape): its
## top, its fore-edge and its two ends as a grid no step of which is longer than [constant CAST_STEP], its points alone - a
## candle's shadow is drawn true only of small triangles ([ShadowCasters]). Pure.
static func block_caster(side: float, prof: BookSection.Profile) -> ArrayMesh:
	var half_z := BLOCK.z * 0.5
	# the block's outline in section, from the spine over its top and down its fore-edge
	var line := PackedVector2Array()
	var last := prof.top.size() - 1
	for i in last + 1:
		_cast_to(line, Vector2(side * maxf(prof.top[i].x - PAST_SPINE, 0.0), FLOOR_Y + maxf(prof.top[i].y - GUTTER_UNDER, 0.0)),
			i == last)
	var tall := 0.0
	for p in prof.fore:
		_cast_to(line, Vector2(side * (p.x - PAST_SPINE - FORE_IN), FLOOR_Y + maxf(p.y - GUTTER_UNDER, 0.0)), true)
	for p in line:
		tall = maxf(tall, p.y - FLOOR_Y)
	var pts := PackedVector3Array()
	var idx := PackedInt32Array()
	var n := line.size()
	# its top and fore-edge, row by row along the page's depth
	var rows := ceili(BLOCK.z / CAST_STEP)
	for k in rows + 1:
		var z := lerpf(-half_z, half_z, float(k) / float(rows))
		for p in line:
			pts.append(Vector3(p.x, p.y, z))
	_cast_grid(idx, 0, rows, n)
	# its two ends, each column of the outline cut from the board up
	var ups := maxi(1, ceili(tall / CAST_STEP))
	for z: float in [-half_z, half_z]:
		var base := pts.size()
		for j in ups + 1:
			for p in line:
				pts.append(Vector3(p.x, lerpf(FLOOR_Y, p.y, float(j) / float(ups)), z))
		_cast_grid(idx, base, ups, n)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = pts
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


## [param line] carried on to [param p] in steps no longer than [constant CAST_STEP]; a point nearer the last than half a step
## is left out unless [param always].
static func _cast_to(line: PackedVector2Array, p: Vector2, always: bool) -> void:
	if line.is_empty():
		line.append(p)
		return
	var from := line[line.size() - 1]
	var gap := from.distance_to(p)
	if gap < CAST_STEP * 0.5 and not always:
		return
	var steps := maxi(1, ceili(gap / CAST_STEP))
	for i in range(1, steps + 1):
		line.append(from.lerp(p, float(i) / float(steps)))


## The triangles of a grid of [param rows] rows of [param n] points each, from point [param base], into [param idx].
static func _cast_grid(idx: PackedInt32Array, base: int, rows: int, n: int) -> void:
	for k in rows:
		for i in n - 1:
			var a := base + k * n + i
			idx.append_array(PackedInt32Array([a, a + 1, a + n + 1, a, a + n + 1, a + n]))


static var _caster_mat: StandardMaterial3D = null

## What a block's caster is drawn in: seen from either side, as only a shadow reads it.
static func _caster_look() -> StandardMaterial3D:
	if _caster_mat == null:
		_caster_mat = StandardMaterial3D.new()
		_caster_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_caster_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _caster_mat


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
	# (by its diagonals: two of its corners may be one point, where a block's leaves fan from)
	var ccw := (c - a).cross(d - b).dot(toward) > 0.0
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
## width, of a book whose blocks are the least ([method _fit_case]: a thicker book's is its own).
const CASE_GAP := STACK_LEAST * 2.0 + STACK_GROWS + CLOSED_AIR * 2.0
## How far over the leaves it leaves and lands on a turning leaf is carried (the book's units).
const TURN_OVER := 0.003


## The spine panel [param made] ([method case_spine]) stood in the book in place of the one before.
func _stand_case(made: Dictionary) -> void:
	if _case.get("node") is Node and is_instance_valid(_case["node"]):
		(_case["node"] as Node).queue_free()
	_case = made
	_case_thick = float(made.get("thick", 0.03))
	_case_half = float(made.get("long", CASE_GAP + _case_thick)) * 0.5
	_case_gap = _case_half * 2.0 - _case_thick
	_bare_leaves = not bool(setting("boards"))
	if made.is_empty():
		return
	var n: Node3D = made["node"]
	n.transform = made["xf"]
	_spine.add_child(n)
	# (a panel built again after its desk cut its casters casts as they do)
	ShadowCasters.cut_under(n, CAST_STEP)
	_fit_spine()


## The case's spine made as wide as a book whose blocks are [param total] thick together is shut: its panel built again, and
## its title fitted to it, only where that width changed (a work's whole block, known once its text is here).
func _fit_case(total: float) -> void:
	var gap := maxf(CASE_GAP, total + CLOSED_AIR * 2.0)
	if absf(gap - _case_gap) < 1e-4 or _geo.is_empty():
		return
	if _spine_words != null:
		_spine_words.queue_free()
		_spine_words = null
	var role := String(setting("role"))
	_stand_case(case_spine(role, _choice(role), _geo, gap))
	_case_gap = gap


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
## the book's back, both boards' edges on the spine; open, it lies flat under the gutter, each board half its width out -
## [param aside] of the gutter (toward +x), where the two blocks come down onto their boards unevenly: the gutter of a book
## lying open moves across its spine as its leaves go over.
func _place_case(open: float, aside: float) -> void:
	var turned := PI * (1.0 - open)
	var fold := turned * 0.5
	var thick := _case_thick
	var half := _case_half
	var hinge := FLOOR_Y - thick * 0.5 + half * sin(fold)
	book.pivot.transform = Transform3D(Basis.IDENTITY, Vector3(0.0, hinge, 0.0)) \
		* Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -turned), Vector3.ZERO) \
		* Transform3D(Basis.IDENTITY, Vector3(0.0, -hinge, 0.0))
	var out := half * cos(fold)
	_case_l.position = Vector3(aside - out, 0.0, 0.0)
	if _make != null and is_instance_valid(_make):
		_make.position = _make_at + Vector3(aside + out, 0.0, 0.0)
	_spine.transform = Transform3D(Basis(Vector3(0.0, 0.0, 1.0), -fold), Vector3(aside, hinge, 0.0))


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


## How thick the left and the right page blocks stand with the book open where it is ([method OpenBook.stacks]): thicker on
## the read side as the chapter goes by (a work read by reference: as its part says, `book_block`).
func _stacks() -> Vector2:
	var n := maxi(1, pages.layout.spreads() - 1)
	var prog := clampf(float(book.spread) / float(n), 0.0, 1.0)
	return OpenBook.stacks(STACK_LEAST, STACK_GROWS, prog, _block_by.call() if _block_by.is_valid() else Vector2.ZERO)


## How far aside the case lies under blocks [param thick] thick, lying open: midway under their two fore-edges.
static func _aside_of(thick: Vector2) -> float:
	var crest := BookSection.crest_of(thick.x, thick.y)
	return (BookSection.lean(BookSection.roll_of(thick.y, crest), thick.y)
		- BookSection.lean(BookSection.roll_of(thick.x, crest), thick.x)) * 0.5


func _place_leaves_own() -> void:
	var thick := _stacks()
	_fit_case(thick.x + thick.y)
	# A heap of leaves going over ([LeafLeap]): the blocks lie as it leaves them until it lands.
	var heap: LeafLeap.Lies = null
	var heap_k := 0.0
	if book.leap != null and book.leap.running():
		heap_k = book.leap.over()
		heap = book.leap.lies(heap_k)
		thick = Vector2(heap.left, heap.right)
	# (the make's own blocks, whose look the blocks built wear: [method fill_blocks])
	book.stack_l.scale = Vector3(1.0, thick.x / BLOCK.y, 1.0)
	book.stack_r.scale = Vector3(1.0, thick.y / BLOCK.y, 1.0)
	book.stack_l.position = Vector3(-(BookKit.STACK_GAP + 1.0) * 0.5, FLOOR_Y + thick.x * 0.5, 0.0)
	book.stack_r.position = Vector3((BookKit.STACK_GAP + 1.0) * 0.5, FLOOR_Y + thick.y * 0.5, 0.0)
	var yl := FLOOR_Y + thick.x
	var yr := FLOOR_Y + thick.y
	book.stack_depth = Vector4(yl, thick.x, yr, thick.y)
	book.stack_least = STACK_LEAST
	# The gutter is shared: lying open, both leaves meet the spine at one height and come onto their own blocks from it, as bound
	# pages do ([BookSection]) - flat between the boards while the book is shut, rolled in as it opens.
	var op := book.open
	var lies := smoothstep(0.0, 1.0, op)
	var crest := BookSection.crest_of(thick.x, thick.y)
	book.roll_l = BookSection.opened(BookSection.roll_of(thick.x, heap.crest_l if heap != null else crest), lies)
	book.roll_r = BookSection.opened(BookSection.roll_of(thick.y, heap.crest_r if heap != null else crest), lies)
	book.spine_l = yl - BookSection.rise(book.roll_l)
	book.spine_r = yr - BookSection.rise(book.roll_r)
	var turning := book.turn_t >= 0.0
	var left_page := book.spread * 2
	var right_page := (book.turn_to if turning else book.spread) * 2 + 1
	_bind(book.leaf_l, left_page, -1, book.roll_l, book.spine_l)
	_bind(book.leaf_r, right_page, -1, book.roll_r, book.spine_r)
	book.leaf_t.visible = turning or heap != null
	_heap_under.visible = false
	_heap_body.visible = false
	if heap != null:
		_place_heap(heap)
	elif turning:
		# The leaf turning swings about the spine from the right page's roll to the left's, a hair over both: between them all
		# the way, so the three papers never cross.
		var k := _turn_k()
		var a := PI * k
		book.roll_t = book.roll_r.lerp(BookSection.turned(book.roll_l), k)
		book.spine_t = lerpf(book.spine_r, book.spine_l, k) + TURN_OVER
		var mat := book.leaf_t.material_override as ShaderMaterial
		book.curl_t = _leaf_curl(a)
		mat.set_shader_parameter("angle", a)
		mat.set_shader_parameter("curl", book.curl_t)
		_bind(book.leaf_t, book.spread * 2 + 1, book.turn_to * 2, book.roll_t, book.spine_t)
	# The opening: the left half folded over the right with the case ([method _place_case]), which lies midway under the two
	# blocks' fore-edges, as much of each board showing past its block.
	var aside := (BookSection.lean(book.roll_r, thick.y) - BookSection.lean(book.roll_l, thick.x)) * 0.5
	if heap != null:
		aside = lerpf(_aside_of(book.leap.was), _aside_of(book.leap.to), heap_k)
	_place_case(op, aside)
	_place_over(op, shut_back())


## A heap of leaves going over, lying as [param lie] ([LeafLeap]): its upper face the leaf turning, its under face and its
## edges beside it. The pages that lay open show as they were kept ([method _keep_open]) - the one the heap lands on until it
## is covered, the other on the face the heap lifts - and the pages it opens at are on its other face and the block it leaves.
## A heap too thin to show edges is the one leaf, a page on each face.
func _place_heap(lie: LeafLeap.Lies) -> void:
	var back := book.leap.back
	var thin := lie.thick < LeafLeap.EDGE_LEAST
	var page := book.spread * 2
	_show_kept(book.leaf_r if back else book.leaf_l, 2 if back else 0, false)
	book.roll_t = lie.roll_up
	book.spine_t = FLOOR_Y + lie.spine_up
	_bind(book.leaf_t, page + 1, page if thin else -1, book.roll_t, book.spine_t)
	_bind(_heap_under, page, page, lie.roll_under, FLOOR_Y + lie.spine_under)
	if not back:
		_show_kept(book.leaf_t, 2, false)
	else:
		_show_kept(book.leaf_t if thin else _heap_under, 0, true)
	for leaf: MeshInstance3D in [book.leaf_t, _heap_under]:
		var mat := leaf.material_override as ShaderMaterial
		mat.set_shader_parameter("angle", lie.angle)
		mat.set_shader_parameter("curl", lie.bow)
	_heap_under.visible = not thin
	var body := LeafLeap.body(lie, BLOCK.z * 0.5, FLOOR_Y)
	_heap_body.mesh = body
	_heap_body.visible = body != null
	if body != null:
		body.surface_set_material(0, _block_look())


## Kept page [param i] ([member _kept]: 0 the left, 2 the right) and its lit letters on [param leaf]'s front, or its back where
## [param behind].
func _show_kept(leaf: MeshInstance3D, i: int, behind: bool) -> void:
	var mat := leaf.material_override as ShaderMaterial
	mat.set_shader_parameter("back" if behind else "front", _kept[i].picture())
	mat.set_shader_parameter("back_glow" if behind else "front_glow", _kept[i + 1].picture())


## Where a resting leaf's paper lies [param s] page widths along it from the spine (the right leaf's where [param right], else
## the left's): how far across from the spine and how high (the book's units), as [constant LEAF_SHADER] lays it - out of the
## gutter onto its page block; past the leaf's edge, as its edge lies on.
func leaf_point(s: float, right: bool) -> Vector2:
	var p := BookSection.line(s, book.roll_r if right else book.roll_l)
	return Vector2(p.x - PAST_SPINE, (book.spine_r if right else book.spine_l) + p.y)


## How high a resting leaf lies [param s] page widths along it from the spine ([method leaf_point]).
func leaf_height(s: float, right: bool) -> float:
	return leaf_point(s, right).y


## Where the desk's face is under the book (the book's units).
func desk_height() -> float:
	return DESK_Y


## How high the spine lies with the book open, where both leaves' paper comes down to meet it (the book's units).
func spine_height() -> float:
	return book.spine_r


func _bind(leaf: MeshInstance3D, page: int, back_page: int, roll: Vector4, spine: float) -> void:
	var mat := leaf.material_override as ShaderMaterial
	mat.set_shader_parameter("roll", roll)
	mat.set_shader_parameter("spine_y", spine)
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

## How far a turning leaf curls over the spine at angle [param a] (0 lying right, PI lying left), bent away from the face it
## shows: paper's; a board turns flat.
func _leaf_curl(a: float) -> float:
	return 1.1 * sin(a) if _bare_leaves else 0.0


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
