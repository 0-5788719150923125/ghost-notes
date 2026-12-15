extends FormatPart
class_name BoundBookPart

## BoundBookPart - the book bound: its desk, the book's make, its leaves, the leaf turned as the reading reaches the next spread
## and the cover opened: a part of every book's definition, after its pages ([BookPagesPart], `the_pages`) and before the page
## drawn ([BookPagePart], `the_page`), whose page targets its leaves show.
##
## Real 3D: the stage SubViewport has a world of its own, the definition's [WorldPart] (its root, environment and eye, the lens
## long: a wide one stood close makes every downstroke converge on one vanishing point, so roman type leans like italics toward
## the frame's edges), so the book is geometry in it: a lamp, a desk, the book, and three leaves (the left page, the right page,
## and the one being turned), each leaf a [Sheet] bent by `bound_leaf` (data/bends/) along its roll into the binding and, while
## turning, swung over the spine with a curl.
##
## THE BOOK IS A PROP IN A ROLE ([PropMakes], its `role`: `bound_book` a clothbound book, `composition_book` a composition book's
## marbled boards and taped spine; the same make a desk's books lie closed as, [Folded]), its make chosen on the note's Props card
## (kept in its `makes`; else the set's `makes`, else the role's own) and played where it has the parts and faces the role needs;
## another chosen while the note plays is built on a worker and stood in place of the one before. It is built lying open and
## measured to be worked so ([OpenMake]): its staying board a case half wide, its top where the blocks stand, its left edge the
## spine. What lies left of the spine hangs off one pivot there, folded over the right half while the book is closed. THE BOARDS
## ARE ONE CASE, BOUND AT THE SPINE ([HingedCase]), as wide as the book's blocks are thick together ([method _fit_case]), its
## title along its panel. THE PAGES LIE AS A BOUND BOOK'S DO ([BoundSection]): the blocks thicken on the read side as the chapter
## goes by, both open pages come off the spine at one height and roll onto their own block by their paper's own length, and each
## block is built in section under its page ([BoundBlock]) in the look of the make's own. THE BOOK WEARS ITS MAKE AS WRITTEN, as
## the Props card pictures it: its cloth is the make's, changed by choosing or refining the book there, never by the session. THE
## COVER IS THE MAKE'S: the title is said on its `title` face, the author on its `author` and the subtitle on its `subtitle` where
## it has one ([method _say_cover], [method PropRig.say]), each in that face's own lettering ([FaceWords]: its typeface, size,
## ink, rim or foil) - in a hand's font where a part gives one ([member OpenBook.cover_font]) - and the title along the spine as
## its face letters it.
##
## A cover painted for the chapter (`<!-- image (cover): -->`, [member BookLayout.cover], or a format's own, [method fit_cover])
## is a plate on the front board, under the words: on the make's `cover` face where it has one, else on the board between its
## title and its author inside `cover_margin` ([method Mounted.room_on]). The picture stands whole on it ([method Mounted.plan]):
## one on a plain ground lends the plate its ground, its subject kept to `cover_most` of it; one painted to its edges is the
## plate.
##
## A book in another hand (one written in a hand, a pop-up book, clipped photos) answers in its place on its [OpenBook] (the world
## built, the opening, the fade, whether a leaf may turn) and its `book_*` questions (the leaves placed, the turn's lead, the
## spread wanted). How its leaves go over is [LeafTurns]'. A book a pen writes in has its leaf turned where the pen's plan turns
## it ([method PageState.leaf_turn], a pure function of show time), and tells how high a resting leaf lies ([method
## OpenBook.leaf_point]) for the pen to write on it. How it is seen is its framing's ([BookFramingPart]) and its page camera's
## ([FlatCameraPart]).
##
## Test: tests/format/format_parts_check.gd, tests/format/notebook_check.gd, tests/format/popup_check.gd,
## tests/world/bound_book_unit.gd (its own makes stood open); its pixels tests/format/book_look_probe.gd.

## How the book is turned - its settings, a definition's to set ([FormatPart]).
const FIELDS := {
	"boards": {"label": "Boards", "type": "toggle", "default": false,
		"blurb": "Whether its pages are boards, which turn flat: no curl over the spine, no swell off it."},
	"role": {"label": "Its make", "type": "ref", "to": "roles", "default": "bound_book",
		"blurb": "The role whose make the book is: `bound_book` a clothbound book with a gilt title, `composition_book` a composition book's marbled boards, its spine taped, its name written on its paper label."},
	"makes": {"label": "Played by", "type": "map", "of": {"type": "map"}, "default": {}, "note": true,
		"blurb": "The prop that plays the book's role, `{role: its make}` - chosen on the Props card; the role left out is played by its own."},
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
	"opening": {"label": "Opening", "type": "map", "default": {"fade": 1.5, "shut": 3.5, "secs": 5.0}, "fields": {
		"fade": {"label": "Fades in", "type": "seconds"}, "shut": {"label": "Lies shut", "type": "seconds"},
		"secs": {"label": "Opens over", "type": "seconds"}},
		"blurb": "How a show begins: the picture fades in, the book lies shut so its cover is seen, then it opens (seconds)."},
	"blocks": {"label": "Page blocks", "type": "map", "default": {"least": 0.012, "grows": 0.035, "air": 0.006}, "fields": {
		"least": {"label": "Thinnest", "type": "number"}, "grows": {"label": "Grow", "type": "number"},
		"air": {"label": "Air", "type": "number"}},
		"blurb": "How thick a page block is at the least, how much the two share between them as the chapter goes by, and how far each leaf lies from where they would meet with the book shut (page widths)."},
	"section": {"label": "Blocks' section", "type": "map", "fields": BoundBlock.SCHEMA["fields"], "default": {},
		"blurb": "How a page block keeps under the leaf on it."},
	"lamp": {"label": "Lamp", "type": "map", "fields": LitRow.SCHEMA["fields"],
		"default": {"color": "#ffdbad", "energy": 5.2, "range": 12.0, "angle": 42.0, "attenuation": 1.6, "shadow_blur": 2.4,
		"at": [-1.4, 3.6, 1.2], "aim": [0.1, 0.0, 0.0]},
		"blurb": "The lamp over the book on its own desk: one warm pool of light, falling off across the desk into dark."},
	"fill": {"label": "Fill", "type": "map", "fields": LitRow.SCHEMA["fields"],
		"default": {"kind": "directional", "color": "#b3bfe6", "energy": 0.18, "rotation": [-55.0, 30.0, 0.0]},
		"blurb": "The soft light over all of it there."},
	"desk": {"label": "Its own desk", "type": "map", "default": {"wide": 24.0, "tone": "#663d26", "rough": 0.62, "seed": 24301,
		"blotch": 0.02, "fine": 5, "strays": 0.16, "repeats": 8.0}, "fields": {
		"wide": {"label": "Wide", "type": "number"}, "tone": {"label": "Tone", "type": "color"},
		"rough": {"label": "Rough", "type": "fraction"}, "seed": {"label": "Seed", "type": "seed"},
		"blotch": {"label": "Blotches", "type": "number"}, "fine": {"label": "Finer mottles", "type": "whole"},
		"strays": {"label": "Strays", "type": "fraction"}, "repeats": {"label": "Repeats", "type": "number"}},
		"blurb": "The plain desk under it where its format sets none: dirt, not wood grain ([method BookKit.grime], around mid-gray, so its tone is twice the brown wanted)."},
}


## What the bound book shares with the parts beside it ([OpenBook]): the spread open, the turn, the opening and the nodes it is
## built of, and its answers - its own until a part beside it answers in its place.
var book := OpenBook.new()
var _env: Environment
var _make: OpenMake              # the book's make, stood in the book's frame; null without one
var _hung: Array[Node3D] = []    # what it hung under the pivot and the stacks: taken down when another make stands
var _stood := ""                 # the role and the choice it stands for
var _role := ""
var _chosen := {}
var _make_task := -1             # another make being built on a worker, -1 for none
var _making: Built = null        # ...what it built
var _case := HingedCase.new()    # the case, its floor, its boards' thickness and how far apart it holds them shut
var _panel: HingedCase.Spine = null   # ...its spine as built
var _case_l: Node3D              # ...its front board and the cover's words under it, out from the spine as the case opens
var _spine: Node3D               # ...and its spine panel's place
var _spine_words: FaceWords      # the title along it, lettered as the make's `title` face is
var _spine_from: PropRig         # ...made for this make
var _bare_leaves := false        # whether the leaves are bare paper (no boards)
var _make_at := Vector3.ZERO     # where the make stands with the book shut: its back board's edge at the spine
var _rig: PropRig                # the make's working parts: its faces say the cover's words
var _cover_plate: Mounted     # a painted cover's plate on the front board, under the pivot (hidden without one)
var _cover_room := Vector2.ZERO  # ...and its size (the book's units)
var _cover_most := 1.0           # ...and the most of it a subject on a plain ground takes (`cover_most`)
var _cover_title := ""
var _cover_by := ""
var _cover_drawn := ""           # what the cover was last drawn from
var _cover_tex: Texture2D

var turns: LeafTurns             # how its leaves go over
var _section: BoundBlock          # its page blocks, in section
var _least := 0.012              # ...the thinnest one, what the two share, and the air between the leaves shut
var _grows := 0.035
var _air := 0.006
var _fade := 1.5                 # the opening, as `opening` says
var _shut := 3.5
var _opening := 5.0
var _laid: Object = null         # the layout the spread was last kept to
var _heap_under: MeshInstance3D  # a heap of leaves going over ([LeafLeap]): its under face (its upper is the leaf turning)
var _heap_body: MeshInstance3D   # ...and its edges
var _kept: Array[KeptPicture] = []   # ...the pages that lay open as drawn, made as first kept: left, its lit, right, its lit
var _show_at := -1.0             # the show's time a frame ago, and how many frames since it was sought to another moment
var _sought := 0


func _init() -> void:
	book.build_world = _build_world_own
	book.open_now = _open_now_own
	book.opened_by = opened_by
	book.desk_y = DESK_Y
	turns = LeafTurns.new(book, _stacks)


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


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]), and the questions a frame asks
## of another part, each its method, invalid where the book's own stands.
func took_parts() -> void:
	pages = format.asked("the_pages")
	drawing = format.asked("the_page")
	page_st = PageState.of(format)
	pen_st = PenState.of(format)
	var held := func(q: String) -> Callable:
		var by := format.answerer(q)
		return Callable(by, StringName(q)) if by != null else Callable()
	_leaves_by = held.call("book_place_leaves")
	_turn_lead_by = held.call("book_turn_lead")
	_spread_by = held.call("book_spread_wanted")
	_block_by = held.call("book_block")
	_back_by = held.call("book_shut_back")


var _leaves_by := Callable()
var _turn_lead_by := Callable()
var _spread_by := Callable()
var _block_by := Callable()
var _back_by := Callable()


## The settings a frame reads, read once into typed fields (again as a note sets one).
func _take_settings() -> void:
	_bare_leaves = not bool(setting("boards"))
	_opens = bool(setting("opens"))
	turns.secs = float(setting("turn_secs"))
	turns.varies = float(setting("turn_varies"))
	turns.goes_back = bool(setting("turns_back"))
	var o: Dictionary = setting("opening")
	_fade = float(o["fade"])
	_shut = float(o["shut"])
	_opening = float(o["secs"])
	var b: Dictionary = setting("blocks")
	_least = float(b["least"])
	_grows = float(b["grows"])
	_air = float(b["air"])


var _opens := true


# --- mount -------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	super.mount(st)
	_take_settings()
	book.build_world.call()


## The book's world is its definition's [WorldPart]: the root, the environment and the eye; the book, its lamp and fill stand in
## it here.
func _build_world_own() -> void:
	book.root3 = format.world_root
	_env = format.world_env
	book.cam = format.world_camera
	book.node = Node3D.new()
	book.root3.add_child(book.node)
	book.lamp = LitRow.stand(book.root3, setting("lamp")) as SpotLight3D
	book.fill = LitRow.stand(book.root3, setting("fill")) as DirectionalLight3D
	book.desk_plane = _plain_desk(setting("desk")) if not book.laid else MeshInstance3D.new()
	book.desk_plane.position = Vector3(0.0, DESK_Y, 0.0)
	book.node.add_child(book.desk_plane)
	_case = HingedCase.new(FLOOR_Y, 0.03, _case_gap_least())
	_section = BoundBlock.new(setting("section"), BLOCK.z, FLOOR_Y, LeafLeap.PAST_SPINE)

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
	_role = String(setting("role"))
	_chosen = _choice(_role)
	_stood = "%s|%s" % [_role, _chosen]
	_stand(built(_role, _chosen, _case.gap))
	# A painted cover: a plate on the board's underside, where the make shows its picture ([method _place_cover]).
	_cover_plate = Mounted.new(Data.read("mounts", "painted_cover"))
	_cover_plate.visible = false
	_case_l.add_child(_cover_plate)
	_place_cover()

	book.leaf_l = _leaf(true)
	book.node.remove_child(book.leaf_l)
	book.pivot.add_child(book.leaf_l)
	book.leaf_r = _leaf(false)
	book.leaf_t = _leaf(false)
	book.leaf_t.visible = false
	_heap_under = _leaf(false)
	_heap_under.visible = false
	_heap_body = MeshInstance3D.new()
	_heap_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	book.node.add_child(_heap_body)
	_kept.clear()


## The plain desk [param row] says, under the book.
static func _plain_desk(row: Dictionary) -> MeshInstance3D:
	var desk := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * float(row["wide"])
	desk.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_color = FormatPart.as_color(row["tone"])
	mat.albedo_texture = BookKit.grime(int(row["seed"]), float(row["blotch"]), int(row["fine"]), float(row["strays"]))
	mat.uv1_scale = Vector3(float(row["repeats"]), float(row["repeats"]), 1.0)
	# the desk is seen at a slant: filtered across it (Graphics' Texture filtering)
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = float(row["rough"])
	mat.roughness_texture = mat.albedo_texture
	desk.material_override = mat
	return desk


## Where the page blocks stand: the boards' top (the book's units).
const FLOOR_Y := -0.043
## Where the desk of the book's own world lies under it (the book's units).
const DESK_Y := -0.075
## A make's back board is made this wide (the book's units: a page is 1 wide), and each of its page blocks this size at scale 1,
## the surface's to thicken ([method _place_leaves_own]).
const CASE_W := 1.06
const BLOCK := Vector3(0.985 - BookKit.STACK_GAP, 0.02, BookKit.PAGE_H - 0.01)


## A role's make as built for the book: lying open in its frame, its working parts, and the case's spine.
class Built extends RefCounted:
	var lying: OpenMake = null
	var rig: PropRig = null
	var panel: HingedCase.Spine = null


## Role [param role]'s make for [param choice] built lying open in the book's frame, its case [param apart] wide; touching no
## tree.
static func built(role: String, choice: Dictionary, apart: float) -> Built:
	var out := Built.new()
	if not PropMakes.ROLES.has(role):
		return out
	var b := PropMakes.made(role, choice, hash([role, "book"]))
	out.lying = placed(b)
	if out.lying == null:
		if b.get("node") is Node:
			(b["node"] as Node).free()
		return out
	out.rig = PropRig.new(b)
	out.panel = _panel_of(role, choice, out.lying, apart)
	return out


## A book's built make [param b] lying open in the book's frame: null for one with no board that stays.
static func placed(b: Dictionary) -> OpenMake:
	return OpenMake.of(b, PropMakes.BOOK_FOLDS, CASE_W, FLOOR_Y, BLOCK)


static func _panel_of(role: String, choice: Dictionary, make: OpenMake, apart: float) -> HingedCase.Spine:
	return HingedCase.panel(PropMakes.spec(role, choice, hash([role, "book"])), PropMakes.BOOK_FOLDS, make.back, make.unit, apart,
		hash([role, "spine"]))


## [param made] stood in the book: what lies left of the spine hung off the pivot, each page block in its stack, the case's spine
## in place of the one before.
func _stand(made: Built) -> void:
	_make = made.lying
	_rig = made.rig
	_blocks_key = ""
	if _make == null:
		return
	_make.node.transform = _make.frame
	_make_at = _make.node.position
	book.node.add_child(_make.node)
	# (the make's own spine strip stands for the case's panel while it lies as a closed prop: here the panel is the spine)
	if _make.spine != null:
		_make.spine.visible = false
	for piece in _make.turns:
		OpenMake.hang(piece, _case_l)
		_hung.append(piece.node)
	for i in _make.fills.size():
		OpenMake.hang(_make.fills[i], [book.stack_l, book.stack_r][i])
		_hung.append(_make.fills[i].node)
	# (the make's blocks lend their look to the blocks built for the book as it lies, [method fill_blocks], and are not seen)
	book.stack_l.visible = false
	book.stack_r.visible = false
	_stand_panel(made.panel)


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
	_take_settings()
	if book.node == null:
		return
	var role := String(setting("role"))
	var choice := _choice(role)
	var key := "%s|%s" % [role, choice]
	if key == _stood or _make_task >= 0:
		return
	_stood = key
	_role = role
	_chosen = choice
	_making = Built.new()
	var into := _making
	var apart := _case.gap
	var made := func() -> void:
		var b := built(role, choice, apart)
		into.lying = b.lying
		into.rig = b.rig
		into.panel = b.panel
	if ShowFeed.render_waits() or not is_inside_tree():
		made.call()
		_land_make()
		return
	_make_task = WorkerThreadPool.add_task(made, false, "a book's make")


## The make built on the worker stood in place of the one before: the old one taken down, the new one hung, the cover's words
## placed on its faces and fitted again; then a make chosen meanwhile, if another.
func _land_make() -> void:
	if _make_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_make_task)
	_make_task = -1
	if _making == null:
		return
	for n in _hung:
		if is_instance_valid(n):
			n.queue_free()
	_hung.clear()
	if _make != null and is_instance_valid(_make.node):
		_make.node.queue_free()
	var made := _making
	_making = null
	_stand(made)
	_place_cover()
	settings_changed()


func _exit_tree() -> void:
	if _make_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_make_task)
	_make_task = -1


## The faces a cover's words are said on, and the one its picture is shown on.
const WORDS: PackedStringArray = ["title", "subtitle", "author"]
const PICTURE := "cover"


## Where a painted cover's plate lies on a book's make [param make], [param margin] kept round it: on its `cover` face, else clear
## of its words ([method Mounted.room_on]).
static func cover_room(make: OpenMake, margin: float) -> Mounted.Room:
	return Mounted.room_on(make.outside(), Vector2(make.front.size.x, make.front.size.z), make.faces, PICTURE, WORDS, margin)


## The painted cover's plate ([Mounted]) laid where the make shows its picture, and the cover's words said.
func _place_cover() -> void:
	if _make == null:
		return
	var room := cover_room(_make, float(setting("cover_margin")))
	_cover_room = room.size
	_cover_most = float(setting("cover_most"))
	_cover_plate.transform = room.xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, PLATE_LIFT))
	_cover_drawn = ""
	_say_cover()


## The words on the cover of the book that document [param doc] is read from: `{title, subtitle, author}` - its `book`, its
## `subtitle` and its `author`, each from the source's frontmatter where the document carries none beside its text. What the
## playing book says and what shows the book elsewhere.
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
				w.stand_off(words_off(_make.unit))
	_fit_spine()


## How many strips a leaf's sheet is cut into across what of it may roll into the binding ([constant LEAF_FINE] of a page from the
## spine), across the rest of it, and along it.
const LEAF_CUTS := Vector3i(24, 36, 30)
const LEAF_FINE := 0.25


## Where a leaf [param wide] page widths across is cut ([method Sheet.cut]): fine on the spine's side, where the paper rolls into
## the binding. Pure.
static func leaf_cuts(wide: float) -> PackedFloat32Array:
	var fine := LEAF_FINE / wide
	var out := PackedFloat32Array()
	for i in LEAF_CUTS.x:
		out.append(fine * float(i) / float(LEAF_CUTS.x))
	for i in LEAF_CUTS.y + 1:
		out.append(lerpf(fine, 1.0, float(i) / float(LEAF_CUTS.y)))
	return out


## A leaf of the book, a page bent by `bound_leaf` ([Sheet], in page widths), its line from its left edge, or from its right where
## [param left]. It is as much larger than the page as the page's picture is (what hangs off a page shows past the leaf's edge).
func _leaf(left: bool) -> MeshInstance3D:
	var page := BookLayout.PAGE.x
	var above: float = drawing.page_pad_top.call() / page
	var below: float = drawing.page_pad_bottom.call() / page
	var wide: float = 1.0 + drawing.page_pad.call() / page
	var m := Sheet.made(Vector2(wide, BookKit.PAGE_H + above + below), Data.read("bends", "bound_leaf"), null, null, Color.WHITE,
		Sheet.THROUGH, 0.0, true)
	if left:
		Sheet.mirrored(m)
	Sheet.cut(m, leaf_cuts(wide), LEAF_CUTS.z)
	Sheet.state(m, "past", LeafLeap.PAST_SPINE)
	m.position.z = (below - above) * 0.5
	book.node.add_child(m)
	return m


func begin_session() -> void:
	super.begin_session()
	_take_settings()
	turns.seed = format.feed.session_seed() if format != null and format.feed != null else 0
	_reset_turn()


func release() -> void:
	super.release()
	_reset_turn()


func bind_captions(subs: Variant) -> bool:
	super.bind_captions(subs)
	_reset_turn()
	return false


func _reset_turn() -> void:
	turns.reset()
	_sought = SOUGHT_FRAMES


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
		b = clampf(t / maxf(_fade, 1e-3), 0.0, 1.0)
	# a live reading's outro mark fades the picture with the voice
	light_world(_env, b * format.feed.live_fade)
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
		book.spread = clampi(book.spread, 0, _last())
		if leaps:
			turns.leap_to(book.spread, was, _stacks().x < was.x, _last())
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
	book.turn_k = turns.over()
	_place_leaves()


# --- the leaf ------------------------------------------------------------------

## The last spread of the pages typeset.
func _last() -> int:
	return maxi(0, pages.layout.spreads() - 1)


## Turn when the voice is about to arrive: the spread to show is decided from the next word and its start
## time, so the leaf is over by the time it is spoken. A jump of more than one spread (a restart, a
## reflow) is not a turn and simply lands. Where a pen's plan turns the leaves ([method PageState.leaf_turn]), the leaf is where
## its plan has it.
func _tick_turn(delta: float) -> void:
	if turns.leaping(delta, _sought == 0):
		return
	var planned: BookKit.LeafTurn = page_st.leaf_turn(pen_st) if page_st != null and pen_st != null else null
	if planned != null:
		turns.planned(planned, BookKit.TURN_TIME, _last())
		return
	if turns.turning(delta):
		return
	var want := book.spread
	var r := pages.reading()
	if r != null:
		want = pages.spread_of(r.word, book.spread)
		var ni := r.heard + 1
		var map := pages.map
		if ni < map.size() and map[ni] >= 0:
			var ns := pages.spread_of(map[ni], book.spread)
			if ns > want and heard_now(pages.subs, 0.0) >= pages.heard().t0[ni] - _turn_lead():
				want = ns
	turns.go(_spread_wanted(want), _last(), _may_leap())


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


## The book starts closed and opens to the first spread: 0 closed, 1 open. A pure function of show time, so a render opens as the
## live session did. A format that closes the book again at the end, or times the opening by the words, overrides it; the leaves,
## the cover and the camera all follow it. It fades in, as `opening` says, sits closed so the
## cover is seen, then opens.

## When the book lies open, its cover seen first: at once where it does not open.
func opened_by() -> float:
	return _shut + _opening if _opens else 0.0


func _open_now_own() -> float:
	if not _opens:
		return 1.0
	var t := maxf(format.feed.show_time(), 0.0)
	return smoothstep(0.0, 1.0, clampf((t - _shut) / maxf(_opening, 1e-3), 0.0, 1.0))


func _set_cover(title: String, author: String) -> void:
	_cover_title = title
	_cover_by = author
	_say_cover()


## (asked of the part that answers `book_place_leaves`, else the book's own, [method _place_leaves_own])
func _place_leaves() -> void:
	if _leaves_by.is_valid():
		_leaves_by.call()
	else:
		_place_leaves_own()
	fill_blocks()


## The page blocks: each side's leaves in section under the page open on it ([BoundBlock]), in the look of the make's own, so a
## page lies on its block wherever it lies. Built again only where a block or its leaf's roll changed (a spread's thickness, the
## cover opening), and with it what casts its shadow.
func fill_blocks() -> void:
	if book.stack_l == null or book.stack_r == null:
		return
	var key := "%s|%s|%.4f|%.4f" % [book.roll_l, book.roll_r, book.stack_depth.y, book.stack_depth.w]
	if key == _blocks_key:
		return
	_blocks_key = key
	if _block_l == null:
		_block_l = BoundBlock.stood(book.pivot, "Block left")
		_block_r = BoundBlock.stood(book.node, "Block right")
	var look := _block_look()
	_section.fill(_block_l, -1.0, BoundSection.profile(book.roll_l, book.stack_depth.y), look)
	_section.fill(_block_r, 1.0, BoundSection.profile(book.roll_r, book.stack_depth.w), look)


var _block_l: MeshInstance3D = null
var _block_r: MeshInstance3D = null
var _blocks_key := ""


## The share of the spine's length and of its width its title takes.
const SPINE_ROOM := Vector2(0.72, 0.8)
## How far over the leaves it leaves and lands on a turning leaf is carried (the book's units).
const TURN_OVER := 0.003


## How far apart the boards lie with the book shut: the two page blocks and the air between their leaves - the spine panel's
## width, of a book whose blocks are the least ([method _fit_case]: a thicker book's is its own).
func _case_gap_least() -> float:
	return _least * 2.0 + _grows + _air * 2.0


## The spine panel [param made] stood in the book in place of the one before.
func _stand_panel(made: HingedCase.Spine) -> void:
	if _panel != null and is_instance_valid(_panel.node):
		_panel.node.queue_free()
	_panel = made
	if made == null:
		return
	_case.thick = made.thick
	_case.gap = made.long - made.thick
	made.node.transform = made.xf
	_spine.add_child(made.node)
	# (a panel built again after its desk cut its casters casts as they do)
	ShadowCasters.cut_under(made.node, _section.step)
	_fit_spine()


## The case's spine made as wide as a book whose blocks are [param total] thick together is shut: its panel built again, and
## its title fitted to it, only where that width changed (a work's whole block, known once its text is here).
func _fit_case(total: float) -> void:
	var gap := maxf(_case_gap_least(), total + _air * 2.0)
	if absf(gap - _case.gap) < 1e-4 or _make == null:
		return
	if _spine_words != null:
		_spine_words.queue_free()
		_spine_words = null
	_stand_panel(_panel_of(_role, _chosen, _make, gap))
	_case.gap = gap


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
	if _panel == null or _make == null or _make.box_of("label").has_volume() or _cover_title.is_empty() or title == null:
		if _spine_words != null:
			_spine_words.visible = false
		return
	if _spine_words == null:
		var part := title.part.duplicate()
		# (a part's size is centimeters of its thing; the panel is in the book's own units)
		part["size"] = Vector2(_panel.deep * SPINE_ROOM.x, (_panel.long - _panel.thick) * SPINE_ROOM.y) * 100.0
		part["fill"] = 1.0
		part["lines"] = 1
		# (the panel lying flat: its outside down, its words running from the head to the foot)
		_spine_words = FaceWords.of(part, Transform3D(Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0),
			Vector3(0.0, -1.0, 0.0)), Vector3(0.0, -_panel.thick * 0.5 - 0.0009, _panel.xf.origin.z)),
				title.foil)
		_spine.add_child(_spine_words)
	_spine_words.visible = true
	_spine_words.hand_font(title.handed)
	_spine_words.say(_cover_title)


## The case as the book is [param open] (0 shut, 1 lying open, [method HingedCase.lies]), [param aside] of the gutter: the gutter
## of a book lying open moves across its spine as its leaves go over.
func _place_case(open: float, aside: float) -> void:
	var lie := _case.lies(open, aside)
	book.pivot.transform = lie.turns
	_case_l.position = lie.front
	if _make != null and is_instance_valid(_make.node):
		_make.node.position = _make_at + lie.back
	_spine.transform = lie.panel


## Whether the book, where it is not lying open, is shut over its back: asked of the part that answers `book_shut_back`, else
## over its front.
func shut_back() -> bool:
	return _back_by.is_valid() and bool(_back_by.call())


## The book [param open] (0 shut, 1 lying open) shut over its [param back]: the whole of it turned back about the spine's hinge
## ([method HingedCase.over]) - a book read through, closed with its back board up. Over its front, nothing is turned. The desk
## the book's own world lays under it stays where it lies.
func _place_over(open: float, back: bool) -> void:
	var now := _case.over(open) if back and open < 1.0 else Transform3D.IDENTITY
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
	return OpenBook.stacks(_least, _grows, prog, _block_by.call() if _block_by.is_valid() else Vector2.ZERO)


## How far aside the case lies under blocks [param thick] thick, lying open: midway under their two fore-edges.
static func _aside_of(thick: Vector2) -> float:
	var crest := BoundSection.crest_of(thick.x, thick.y)
	return (BoundSection.lean(BoundSection.roll_of(thick.y, crest), thick.y)
		- BoundSection.lean(BoundSection.roll_of(thick.x, crest), thick.x)) * 0.5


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
	book.stack_least = _least
	# The gutter is shared: lying open, both leaves meet the spine at one height and come onto their own blocks from it, as bound
	# pages do ([BoundSection]) - flat between the boards while the book is shut, rolled in as it opens.
	var op := book.open
	var lies := smoothstep(0.0, 1.0, op)
	var crest := BoundSection.crest_of(thick.x, thick.y)
	book.roll_l = BoundSection.opened(BoundSection.roll_of(thick.x, heap.crest_l if heap != null else crest), lies)
	book.roll_r = BoundSection.opened(BoundSection.roll_of(thick.y, heap.crest_r if heap != null else crest), lies)
	book.spine_l = yl - BoundSection.rise(book.roll_l)
	book.spine_r = yr - BoundSection.rise(book.roll_r)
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
		var k := turns.over()
		var a := PI * k
		book.roll_t = book.roll_r.lerp(BoundSection.turned(book.roll_l), k)
		book.spine_t = lerpf(book.spine_r, book.spine_l, k) + TURN_OVER
		book.curl_t = _leaf_curl(a)
		Sheet.turned(book.leaf_t, k)
		Sheet.state(book.leaf_t, "bow", book.curl_t)
		_bind(book.leaf_t, book.spread * 2 + 1, book.turn_to * 2, book.roll_t, book.spine_t)
	# The opening: the left half folded over the right with the case ([method _place_case]), which lies midway under the two
	# blocks' fore-edges, as much of each board showing past its block.
	var aside := (BoundSection.lean(book.roll_r, thick.y) - BoundSection.lean(book.roll_l, thick.x)) * 0.5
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
		Sheet.turned(leaf, lie.angle / PI)
		Sheet.state(leaf, "bow", lie.bow)
	_heap_under.visible = not thin
	var body := LeafLeap.body(lie, BLOCK.z * 0.5, FLOOR_Y)
	_heap_body.mesh = body
	_heap_body.visible = body != null
	if body != null:
		body.surface_set_material(0, _block_look())


## Kept page [param i] ([member _kept]: 0 the left, 2 the right) and its lit letters on [param leaf]'s front, or its back where
## [param behind].
func _show_kept(leaf: MeshInstance3D, i: int, behind: bool) -> void:
	Sheet.side(leaf, behind, _kept[i].picture(), _kept[i + 1].picture(), drawing.glow)


func _bind(leaf: MeshInstance3D, page: int, back_page: int, roll: Vector4, spine: float) -> void:
	Sheet.states(leaf, {"leaves": roll.x, "rolls": roll.y, "near": roll.z, "rest": roll.w, "spine": spine})
	var need := book.needed_pages()
	Sheet.side(leaf, false, drawing.picture_of(page, need, pages.layout), drawing.lit_of(page), drawing.glow)
	if back_page >= 0:
		Sheet.side(leaf, true, drawing.picture_of(back_page, need, pages.layout), drawing.lit_of(back_page), drawing.glow)
	else:
		Sheet.side(leaf, true, null, null, drawing.glow)


# --- the painted cover ------------------------------------------------------------------

## How far off the board a painted cover's plate lies and its picture off its ground (the book's units).
const PLATE_LIFT := 0.0011
const PLATE_GAP := 0.0003
## The least a format may shrink the cover's picture to, a share of the largest it may stand.
const COVER_LEAST := 0.3

## The cover's picture as a format sets it in its room ([method fit_cover]): its size, a share of the largest it may stand, and
## where it sits in what the room leaves round it, -1 to 1 each way (0 centered).
var cover_scale := 1.0
var cover_shift := Vector2.ZERO
## A picture a format asks for in place of the script's cover ("" the script's, [member BookLayout.cover]).
var cover_key := ""
var _cover_seen: Mounted.Seen = null


## The cover's picture set in its room: at [param scale] of the largest it may stand, moved by [param shift] (-1 to 1 each way)
## across what the room leaves round it; [param key] a picture of the format's in place of the script's ("" the script's).
func fit_cover(scale: float, shift: Vector2, key: String) -> void:
	cover_scale = clampf(scale, COVER_LEAST, 1.0)
	cover_shift = shift.clamp(-Vector2.ONE, Vector2.ONE)
	cover_key = key
	_cover_drawn = ""


## The plate laid again when its painting, its shape or its fit changed, shown while there is a painting ([method
## Mounted.lay]). A new painting is read once for its ground ([Mounted.Seen]).
func _refresh_cover() -> void:
	var key := cover_key if not cover_key.is_empty() else pages.layout.cover_key
	var tex: Texture2D = pages.pictures.texture_for(key) if not key.is_empty() else null
	var state := "%s|%s|%d" % [key, _cover_room, tex.get_instance_id() if tex != null else 0]
	if state == _cover_drawn:
		return
	_cover_drawn = state
	if tex != _cover_tex or _cover_seen == null:
		_cover_seen = Mounted.Seen.of(tex.get_image() if tex != null else null)
	_cover_tex = tex
	_cover_plate.lay(_cover_room, tex, _cover_seen, _cover_most, cover_scale, cover_shift, PLATE_GAP)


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
		turns.over(), float(format.asked("book_arc", [], 0.0)), "word %d (%d heard) %.2f" % [r.word, r.heard, r.frac] if r != null
		else "none"]
