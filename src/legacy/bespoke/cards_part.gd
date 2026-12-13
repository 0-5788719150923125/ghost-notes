extends FormatPart
class_name CardsPart

## CardsPart - the cards a table show deals, beside the table (its `table`, reached by key): the deck, the cards drawn from it,
## shown and laid, their faces and foil, the box they are kept in and the booklet's page. An episode that draws no cards deals
## none: no deck, no box, nothing posed. The reader is a voice, never a pair of hands: the cards move on their own.
##
##   the intro      the deck shuffles in the middle of the table under the voice, in runs (riffles, overhand
##                  passes, strings of cuts, now and then a wash across the cloth) with long stretches of nothing
##                  between them ([DeckShuffle])
##   the push       before the first card, the deck is squared and pushed to its side
##   a draw         the deck squares, the top card slides off, turns over, and comes up to the camera on the left;
##                  its booklet page opens on the right - shown, never read
##   the reading    the card and the page float there while the voice talks about it, turning a little on their
##                  axes; now and then the card is turned to look at its back
##   the lay        the page closes and the card goes down into its place in the spread
##   a jumper       the first card flies out of the shuffle on its own, lands face up, and is picked up and shown
##                  like a drawn one
##   the close      the whole spread lies on the table
##
## What it reads of the table is its state ([TableState], taken once the parts are made): the plan, where the acts fell, the
## episode's clock, what stands and the pictures as they land. The table tells it the rest at its moments: the cards made for a
## new plan ([method make_cards]), the box stood first among the things ([method stand_box]), the shuffle planned round what
## stands ([method table_stood]), the pictures as they land ([method poll_pictures]), the set dresser's bursts ([method
## took_effects]) and each frame, before the eye, the ride, the work, the light and the air ([method pose_cards]); the air asks
## it what lies on the cloth ([method cover_at]) and the moments it can burst on ([method air_moments]). Every card, page and
## packet of the deck is posed from the schedule each frame - the actions are the reading's own marks ([MarkedScript]), placed in
## the rests the voice left for them - so a render draws exactly what the live reading drew, and a scrub lands the cards where
## the reading is.
##
## The look is the episode's: the card back and every face are its pictures; the frame and the type come from its look through
## [TableLook]'s registries, and the rest (where the deck sits, how the spread is laid, which shuffles) is sampled from the
## episode's seed.
##
## Foil: the brightest, most colorful parts of each painting - found per picture from its own luminance, never a fixed threshold -
## are printed as foil: they catch the light as a card tilts, breathe slowly, and now and then a glint sweeps across them, and the
## scene's bloom lets them bleed. The deck's look says how much foil it has.
##
## Test: tests/legacy/bespoke/table_staging_check.gd, tests/legacy/bespoke/deck_turns_check.gd,
## tests/legacy/bespoke/table_wash_check.gd.

## A card table as its definition makes it, for a test or a tool that drives one by hand: the format it stands in is its `format`
## (mount, advance and release that), the table beside it its `format.part_by("table")`.
static func made() -> CardsPart:
	return Format.make("table").part_by("cards") as CardsPart


# What it reads of the table it is dealt on ([TableState]): taken once the parts are made ([method took_parts]), and read by the
# names the deck's own scripts and its tests read.
var _table: TableState = null
var _plan: TablePlan:
	get:
		return _table.plan
var _sched: Array:
	get:
		return _table.sched
var _now: float:
	get:
		return _table.now
var _top_o: Dictionary:
	get:
		return _table.top_o
## What stands on the table ([TableThings]), the table's: a wash goes round it.
var _things_part: TableThings = null
## The words as the spine follows them ([SpineState]): how many the plan was last made with, for the card twirled.
var spine_st: SpineState = null


# What it reads of the parts beside it, reached by key and never by class: the world's root and eye ([member Format.world_root])
# and the light's rig ([LightPart]).
var _root3: Node3D:
	get:
		return format.world_root
var _cam: Camera3D:
	get:
		return format.world_camera
var _light_part: SetLight:
	get:
		return (_beside("light")).get(&"rig")


## The part beside it keyed [param k] in its definition.
func _beside(k: String) -> FormatPart:
	return format.part_by(k)


## A card is 70 x 120 mm. World units are meters: the table is a table.
const CARD := Vector2(0.07, 0.12)
const CARD_R := 0.0045
const CARD_T := 0.0007
## The deck: a mesh for each of its cards, this thick - as many as the episode's deck holds ([method
## TablePlan.deck_count]: the agents decide it; 78 stand about 3 cm). A wash spreads every one of them, so the pile it
## gathers builds to the deck's height card by card. A deck card is a spread card and the gap above it ([constant
## DeckShuffle.WASH_LAYER]).
const DECK_T := 0.0004
## The deck of an episode that says nothing of its size (one made up, as a test's is): a tarot's.
const DECK_FALLBACK := 78
## How much table a laid card leaves between itself and the deck.
const DECK_CLEAR := 0.012
## How tall the booklet's page beside a shown card is (meters).
const PAGE_H := 0.126

## How many different cards the unseen cards of one printing are printed as ([method _unseen_fronts], [method
## _blank_backs]) when nobody wrote them, and the most of the deck's own cards they are printed as when the episode
## lists them.
const BLANKS := 3
const WRITTEN := 6
## A spread card is a real card's thickness: the plan's chains of cards lying on cards run many deep, and every
## millimeter a card stands on tips the card lying across it. The cloth's top, how far over it a spread card lies, a
## spread card's thickness, and the hair between a card and the one under it (so two faces never fight for one depth).
const CLOTH_TOP := Tables.LAYERS_UNDER
## An episode whose first card is a jumper washes the deck into it this often: its wash is held back to begin this long
## before the jumper is reckoned to come (from the script's words at a steady pace) and to run this long past it.
const JUMPER_WASH := 0.5
const JUMPER_WASH_LEAD := 24.0
const JUMPER_WASH_SLACK := 16.0
## The deck put aside: when a card of the spread would lie within DECK_CROWD of the deck (meters, edge to edge), the
## reader slides the deck further out before drawing it ([DealtPile]) - in an episode that draws DECK_ASIDE or under.
const DECK_CROWD := 0.07
const DECK_ASIDE := 0.75


var _moves := Moves.of("table")        # what a script's marks have done with the cards, and how long each takes
var _backs := {}                      # printing name ("" the deck's own) -> {vp, canvas, mat}: each printing's back
var _unseen_held: Array = []          # what a search turns up ([method _unseen_all]), worked out once the backs are made
var _printed: Array = []              # per drawn card, when its text is on its back: {vp, canvas, mat}
var _deck: Array = []               # a MeshInstance3D per deck card (TablePlan.deck_n), bottom first
var _rummage_card: MeshInstance3D    # a search's card where the box keeps none for it (a tin's flat deck, one pile)
var _cards: Array = []              # one MeshInstance3D per drawn card
var _faces: Array = []              # one SubViewport per drawn card's face
var _face_canvas: Array = []
var _face_mats: Array = []
var _back_vp: SubViewport
var _back_canvas: PrintedCard.Face
var _back_mat: ShaderMaterial
var _unseen_mat: StandardMaterial3D   # a deck card's face, never shown
var _page: MeshInstance3D
var _page_vp: SubViewport
var _page_canvas: PrintedCard.Page
var _page_mat: StandardMaterial3D
var _page_seen := -1
var _card_mesh: ArrayMesh
var _meshes := {}                   # "radius|thickness" -> a card's slab cut to it ([method _mesh_for])
var _edge_mat: StandardMaterial3D
var _bv: BoxView = null               # the box as a frame reads it ([method _box_now])
var _posed := Dealt.Posed.new()       # a card's pose, filled again for each card a frame


## The shuffle is a part of its own ([DeckShuffle]): every move the deck makes between readings, where each card is
## during one, and the chain of moves and the room it has to make them in. This file asks it by public name
## (`plan_moves`, `fit_room`, `shuffle_xf`, `deck_turns`, `cut_off`, `finish_xf`, `wash`, `wash_jump`, `sweeps`) and
## hands it itself to read from.
var _shuffles := DeckShuffle.new()


## Where each card is at a moment of the show, and the deck they are drawn off ([Dealt], `data/dealt/cards.json`), dealt again when
## the plan, the spread, the cards or their box is another ([method deal]) and its acts read again when the schedule is; [method _pose]
## applies what it answers.
var dealt := Dealt.of("cards")
var _dealt_of: Array = []             # what it was dealt of ([method deal])
var _sched_of: Array = []             # ...and the schedule its acts were read off


## The box the deck is kept in is a part of its own ([DeckBox]): built once per episode, holding the box, its files and
## what a search looks at.
var _box_part := DeckBox.new()


func _init() -> void:
	_box_part.format = self
	_shuffles.format = self


## The deck's box as it stood ([member DeckBox.stood]) as a frame reads it: typed, made again when the box stands anew.
class BoxView:
	var stood: Dictionary = {}
	var empty := true
	var has_lid := false
	var node: Node3D = null
	var rest := Transform3D.IDENTITY
	var lid: Node3D = null
	var lid_rest := Vector3.ZERO
	var world := AABB()
	var local_bounds := AABB()
	var objects_rest: Array = []
	var shadow: Decal = null
	var lid_shadow: Decal = null
	var has_inner := false
	var inner := AABB()
	var search: Array = []
	var flat := false

	static func of(st: Dictionary) -> BoxView:
		var out := BoxView.new()
		out.stood = st
		out.empty = st.is_empty()
		out.has_lid = st.has("lid")
		out.node = st.get("node")
		out.rest = st.get("rest", Transform3D.IDENTITY)
		if out.has_lid:
			out.lid = st["lid"]
			out.lid_rest = st["lid_rest"]
			out.world = st["world"]
			out.local_bounds = st["local_bounds"]
			out.objects_rest = st.get("objects_rest", [])
			out.shadow = st["shadow"]
			out.lid_shadow = st["lid_shadow"]
		out.has_inner = st.has("inner")
		out.inner = st.get("inner", AABB())
		out.search = st.get("search", [])
		out.flat = bool(st.get("flat", false))
		return out

# --- mount -----------------------------------------------------------------------------------

func mount(_st: SubViewport) -> void:
	_build_world()


## What the cards stand in the world (its root is the `world` part's, the table's things the `table`'s): the card's slab, the
## deck's back, a search's card and the booklet's page.
func _build_world() -> void:
	_card_mesh = RoundedSlab.mesh(CARD, CARD_T, CARD_R)
	_edge_mat = StandardMaterial3D.new()
	_edge_mat.albedo_color = Color(0.9, 0.88, 0.82)
	_edge_mat.roughness = 0.8
	_back_canvas = PrintedCard.Face.new()
	_back_canvas.back = true
	_back_canvas.printing = TableLook.printing({})
	_back_vp = PrintedCard.viewport(self, _back_canvas, _back_canvas.printing.px)
	_back_mat = FoilPrint.material(_back_vp.get_texture())
	_back_mat.set_shader_parameter("lift", 0.06)
	_unseen_mat = StandardMaterial3D.new()
	_unseen_mat.albedo_color = Color(0.92, 0.9, 0.85)
	_rummage_card = MeshInstance3D.new()
	_rummage_card.visible = false
	_root3.add_child(_rummage_card)

	_page = MeshInstance3D.new()
	var page_px := _back_canvas.printing.page_px()
	var pq := QuadMesh.new()
	pq.size = Vector2(PAGE_H * page_px.x / page_px.y, PAGE_H)
	_page.mesh = pq
	_page_canvas = PrintedCard.Page.new()
	_page_canvas.printing = _back_canvas.printing
	_page_vp = PrintedCard.viewport(self, _page_canvas, Vector2i(page_px))
	_page_mat = StandardMaterial3D.new()
	_page_mat.albedo_texture = _page_vp.get_texture()
	_page_mat.emission_enabled = true
	_page_mat.emission_texture = _page_vp.get_texture()
	_page_mat.emission_energy_multiplier = 0.32
	_page_mat.roughness = 0.85
	_page_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	_page.material_override = _page_mat
	_page.visible = false
	_root3.add_child(_page)


# --- what the table tells it ------------------------------------------------------------------

## What it reads of the parts beside it, taken once they are all made ([method FormatPart.took_parts]): the table's state, what
## stands on it, and the words as the spine follows them.
func took_parts() -> void:
	_table = TableState.of(format)
	_things_part = _table.things if _table != null else null
	spine_st = SpineState.of(format)


## The episode's cards made for the table's new plan ([method TablePart._build_episode]): the last episode's let go, each drawn
## card with its face and its back, every printing's back, the deck as many as it holds, a search's card and the booklet's page -
## each face drawn once.
func make_cards() -> void:
	# The cards
	for c: Variant in _cards:
		(c as Node).queue_free()
	for v: Variant in _faces:
		(v as Node).queue_free()
	for pb: Variant in _printed:
		((pb as Dictionary)["vp"] as Node).queue_free()
	_printed = []
	_cards = []
	_faces = []
	_face_canvas = []
	_face_mats = []
	var cards: Array = _plan.pay.get("cards", [])
	_build_backs(cards)
	for i in cards.size():
		var canvas := PrintedCard.Face.new()
		# Each card in its own printing: a box may mix sets, each with its own front and back
		canvas.printing = TableLook.printing(TableLook.look_of(_plan.look, cards[i]))
		canvas.card = cards[i]
		canvas.details = String(_plan.staging["text"]) == "front"
		canvas.seed = _plan.seed_value
		var vp := PrintedCard.viewport(self, canvas, canvas.printing.px)
		var mat := FoilPrint.material(vp.get_texture())
		FoilPrint.windowed(mat, canvas.clear_window(), canvas.printing.px)
		_foil_stock(mat, canvas.printing.look)
		var m := MeshInstance3D.new()
		m.mesh = _mesh_for(canvas.printing.look)
		m.set_surface_override_material(0, mat)
		m.set_surface_override_material(1, _back_of(i, cards[i]))
		m.set_surface_override_material(2, _edge_mat)
		m.visible = false
		_root3.add_child(m)
		_cards.append(m)
		_faces.append(vp)
		_face_canvas.append(canvas)
		_face_mats.append(mat)
	_back_canvas.printing = TableLook.printing(_plan.look)
	_back_vp.size = _back_canvas.printing.px
	_back_canvas.seed = _plan.seed_value
	_foil_stock(_back_mat, _plan.look)
	# The deck's cards, as many as it holds
	var deck_mesh := _mesh_for(_plan.look, DECK_T)
	while _deck.size() > _plan.deck_n:
		(_deck.pop_back() as Node).queue_free()
	while _deck.size() < _plan.deck_n:
		var dm := MeshInstance3D.new()
		dm.mesh = deck_mesh
		dm.set_surface_override_material(0, _unseen_mat)
		dm.set_surface_override_material(1, _back_mat)
		dm.set_surface_override_material(2, _edge_mat)
		_root3.add_child(dm)
		_deck.append(dm)
	for d: Variant in _deck:
		(d as MeshInstance3D).mesh = deck_mesh
	_rummage_card.mesh = _mesh_for(_plan.look)
	_show_searched(0)
	_rummage_card.set_surface_override_material(2, _edge_mat)
	_edge_mat.albedo_color = Colors.color(String((_plan.look.get("frame", {}) as Dictionary).get("stock",
		"#efe6d2"))).darkened(0.08)
	_page_canvas.printing = TableLook.printing(_plan.look)
	_page_canvas.seed = _plan.seed_value
	_page_seen = -1
	for vp: Variant in _faces:
		PrintedCard.redraw(vp)
	PrintedCard.redraw(_back_vp)
	for pb: Variant in _printed:
		PrintedCard.redraw((pb as Dictionary)["vp"])
	for key: Variant in _backs:
		for side: Variant in ["blank", "fronts"]:
			for unseen: Variant in (_backs[key] as Dictionary).get(side, []) as Array:
				PrintedCard.redraw((unseen as Dictionary)["vp"])


## The box the cards are kept in, stood first among the table's things ([DeckBox], [method TablePart._stand_deck]), on the
## table's worker: what stood, for the things to stand round (`{}` where the cards come from no box).
func stand_box(things: Array, built: Array) -> Dictionary:
	_box_part.build(things, built)
	return _box_part.stood


## The table stood again ([method TablePart._stand_table]): the shuffle's chain made again round what stands ([method
## _plan_moves]).
func table_stood() -> void:
	deal()
	_plan_moves()


## The files of the episode's folder it reads ([method poll_pictures]): the deck's back, each card's picture and each other
## printing's back.
func files() -> PackedStringArray:
	var paths := PackedStringArray(["back.png"])
	for i in _cards.size():
		paths.append("card_%d.png" % (i + 1))
	for name: Variant in _backs:
		if not String(name).is_empty():
			paths.append("back_%s.png" % TableLook.series_key(String(name)))
	return paths


## The set dresser's bursts and what the wind carries ([method TablePart._build_air]): a burst on the pirouette has a card twirled
## ([method Dealt.twirled]).
func took_effects(fx: Array) -> void:
	dealt.twirls = fx.any(func(e: Variant) -> bool:
		return e is Dictionary and String((e as Dictionary).get("kind", "")) == "burst" \
			and String((e as Dictionary).get("on", "")) == "pirouette")
	_sched_of = []


## What of the cards' the air goes round ([method TablePart._air_stage]): their box, where it stood.
func occluders() -> Array:
	return [] if _box_part.stood.is_empty() else [_box_part.stood["world"]]


## Each card, page and packet of the deck at show time [param t]: the table's frame, before the eye, the ride, the work, the light
## and the air ([method TablePart.advance]).
func pose_cards(t: float) -> void:
	_pose(t)


## The episode's picture at [param path] ([member TableState.picture]), and the foil key measured from it.
func _picture(path: String, force := false) -> Texture2D:
	return _table.picture.call(path, force)


func _key_of(path: String) -> Vector2:
	return _table.picture_key.call(path)


## A breath for the app, in a table built aside ([method TableState.breathe]).
func _breathe() -> void:
	_table.breathe()


# --- the cards ---------------------------------------------------------------------------------

## The backs: the deck's own ([member _back_vp]), and one more per printing the drawn cards (and the box, when the producer chose
## it) are printed in ([method TableLook.look_of]) - and with each, what the cards nobody drew are printed as: their fronts
## (`fronts`, [method _unseen_fronts]) and, when the text is on the back, their backs (`blank`, [method _blank_backs]).
func _build_backs(cards: Array) -> void:
	for key: Variant in _backs:
		for side: Variant in ["blank", "fronts"]:
			for unseen: Variant in (_backs[key] as Dictionary).get(side, []) as Array:
				((unseen as Dictionary)["vp"] as Node).queue_free()
		if String(key) != "":
			((_backs[key] as Dictionary)["vp"] as Node).queue_free()
	_backs = {"": {"vp": _back_vp, "canvas": _back_canvas, "mat": _back_mat, "blank": _blank_backs(""),
		"fronts": _unseen_fronts("", cards)}}
	for name: Variant in _printings(cards):
		if String(name).is_empty() or _backs.has(name):
			continue
		var canvas := PrintedCard.Face.new()
		canvas.back = true
		canvas.printing = TableLook.printing(TableLook.look_of(_plan.look, {"series": name}))
		canvas.seed = _plan.seed_value
		var vp := PrintedCard.viewport(self, canvas, canvas.printing.px)
		var mat := FoilPrint.material(vp.get_texture())
		mat.set_shader_parameter("lift", 0.06)
		_foil_stock(mat, canvas.printing.look)
		_backs[name] = {"vp": vp, "canvas": canvas, "mat": mat, "blank": _blank_backs(String(name)),
			"fronts": _unseen_fronts(String(name), cards)}
	_unseen_held = []


## The backs of the cards nobody drew, for printing [param name], when the cards come from a box and their text is
## printed on their backs: printed as a drawn card's own back is ([method _back_of]). They are the deck's own cards
## where the plan lists them - the ones the draw left in the box, their name, group and meaning set as a drawn card's
## are ([method _left_in]; up to [constant WRITTEN] of them) - and otherwise [constant BLANKS] backs of type nobody
## wrote ([member PrintedCard.Face.anonymous]), so one box never holds two kinds of card. None otherwise: the shared back
## is the right one.
func _blank_backs(name: String) -> Array:
	var out: Array = []
	if _plan.cards_from != "box" or String(_plan.staging["text"]) != "back":
		return out
	var left := _left_in(name)
	for v in left.size() if not left.is_empty() else BLANKS:
		var canvas := PrintedCard.Face.new()
		canvas.back = true
		canvas.printed = true
		canvas.anonymous = left.is_empty()
		canvas.printing = TableLook.printing(TableLook.look_of(_plan.look, {"series": name}) if not name.is_empty() else _plan.look)
		canvas.card = left[v] if not left.is_empty() else {"key": "unseen %d" % v}
		canvas.seed = _plan.seed_value
		var vp := PrintedCard.viewport(self, canvas, canvas.printing.px)
		var mat := FoilPrint.material(vp.get_texture())
		mat.set_shader_parameter("lift", 0.5)
		out.append({"vp": vp, "canvas": canvas, "mat": mat})
	return out


## The fronts of the cards nobody drew, for printing [param name], when the cards come from a box - what a card looked
## at in a search shows, and every card standing in the file. Each is one of the deck's own cards the draw left in
## ([method _left_in]; up to [constant WRITTEN]), printed as a drawn card's front is - its frame, its ornament, its
## name, its details under the picture when the text is on the front - with a stand-in painting in its window: a part of
## a drawn card's ([method PrintedCard.stand_in]; `from`, one of this printing's among [param cards] when it has any), put
## in as that painting lands ([method _poll_pictures]). No card is painted to be glanced at in its box. Where the
## episode lists no card left in, [constant BLANKS] fronts with no name. A search shows fronts: nobody looks for a card
## by its back.
func _unseen_fronts(name: String, cards: Array) -> Array:
	var out: Array = []
	if _plan.cards_from != "box":
		return out
	var left := _left_in(name)
	var own: Array = []
	for i in cards.size():
		if cards[i] is Dictionary and TableLook.series_of(_plan.look, cards[i] as Dictionary) == name:
			own.append(i)
	if own.is_empty():
		own = range(cards.size())
	for v in left.size() if not left.is_empty() else BLANKS:
		var canvas := PrintedCard.Face.new()
		canvas.printing = TableLook.printing(TableLook.look_of(_plan.look, {"series": name}) if not name.is_empty() else _plan.look)
		canvas.anonymous = left.is_empty()
		canvas.card = left[v] if not left.is_empty() else {"key": "unseen %d" % v}
		canvas.details = String(_plan.staging["text"]) == "front"
		canvas.seed = _plan.seed_value
		var pick := hash([_plan.seed_value, name, String(canvas.card.get("key", "")), "stand-in"])
		canvas.part = canvas.printing.stand_in(pick)
		var vp := PrintedCard.viewport(self, canvas, canvas.printing.px)
		var mat := FoilPrint.material(vp.get_texture())
		FoilPrint.windowed(mat, canvas.clear_window(), canvas.printing.px)
		_foil_stock(mat, canvas.printing.look)
		out.append({"vp": vp, "canvas": canvas, "mat": mat, "from": int(own[absi(pick) % own.size()]) if not own.is_empty()
			else -1})
	return out


## The deck's cards of printing [param name] that the draw left in the box, as a card's faces set one ([class
## PrintedCard.Face]: its name and numeral, its group as its one fact, its meaning as its text) - at most [constant
## WRITTEN], picked on the seed. They are the plan's deck less the drawn cards when the producer chose it, and
## otherwise what the draw says it left of the show's own (`left`, [method TableProducer._make_draw]). Empty when the
## episode lists neither.
func _left_in(name: String) -> Array:
	var plan: Dictionary = _plan.pay.get("plan", {}) if _plan.pay.get("plan") is Dictionary else {}
	var drawn := {}
	for c: Variant in _plan.pay.get("cards", []) if _plan.pay.get("cards") is Array else []:
		if c is Dictionary:
			drawn[String((c as Dictionary).get("key", ""))] = true
	var listed: Array = plan.get("deck", []) if plan.get("deck") is Array else []
	if listed.is_empty():
		listed = _plan.pay.get("left", []) if _plan.pay.get("left") is Array else []
	var out: Array = []
	for c: Variant in listed:
		if not (c is Dictionary) or drawn.has(String((c as Dictionary).get("key", ""))):
			continue
		var card: Dictionary = c
		if TableLook.series_of(_plan.look, card) != name or String(card.get("name", "")).strip_edges().is_empty():
			continue
		var group := String(card.get("group", "")).strip_edges()
		out.append({"key": String(card.get("key", "")), "name": String(card.get("name", "")),
			"numeral": String(card.get("numeral", "")),
			"booklet": {"keywords": [group] if not group.is_empty() else [], "upright": String(card.get("meaning", ""))}})
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_plan.seed_value, name, "left in the box"])
	for i in range(out.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap: Dictionary = out[i]
		out[i] = out[j]
		out[j] = swap
	return out.slice(0, WRITTEN)


## What a card nobody drew shows on its back, in printing [param name]: its shared back, or one of its
## printed backs ([method _blank_backs]).
func _unseen_mats(name: String) -> Array:
	var bk: Dictionary = _backs.get(name, _backs[""])
	var blank: Array = bk.get("blank", [])
	if blank.is_empty():
		return [bk["mat"]]
	return blank.map(func(b: Dictionary) -> Material: return b["mat"])


## The cards nobody drew, in printing [param name], as `[front, back]` materials: each its own front ([method
## _unseen_fronts]) and, where the backs are printed, that same card's back ([method _blank_backs] sets the same cards
## in the same order) - the shared back otherwise, on both sides where there is no front to show (a show whose cards do
## not come from a box).
func _unseen_kinds(name: String) -> Array:
	var backs := _unseen_mats(name)
	var fronts: Array = (_backs.get(name, _backs[""]) as Dictionary).get("fronts", [])
	var out: Array = []
	for v in maxi(fronts.size(), backs.size()):
		var back: Material = backs[v % backs.size()]
		out.append([(fronts[v % fronts.size()] as Dictionary)["mat"] if not fronts.is_empty() else back, back])
	return out


## Every printing's cards nobody drew, one after another ([method _unseen_kinds]): what a search turns up. Worked out once the
## backs are made ([method _build_backs]).
func _unseen_all() -> Array:
	if _unseen_held.is_empty():
		for name: Variant in _backs:
			_unseen_held.append_array(_unseen_kinds(String(name)))
	return _unseen_held


## Every printing the episode's cards are in, the deck's own ("") among them when any card is in it: the
## drawn cards', and the whole box's when the producer chose one.
func _printings(cards: Array) -> Array:
	var out: Array = []
	var plan: Dictionary = _plan.pay.get("plan", {}) if _plan.pay.get("plan") is Dictionary else {}
	var all: Array = cards.duplicate()
	all.append_array(plan.get("deck", []) if plan.get("deck") is Array else [])
	for c: Variant in all:
		var name := TableLook.series_of(_plan.look, c as Dictionary) if c is Dictionary else ""
		if not out.has(name):
			out.append(name)
	var inventory: Dictionary = plan.get("inventory", {}) if plan.get("inventory") is Dictionary else {}
	var counts: Dictionary = inventory.get("printings", {}) if inventory.get("printings") is Dictionary else {}
	for name: Variant in counts:
		if int(counts[name]) > 0 and not out.has(String(name)):
			out.append(String(name))
	if out.is_empty():
		out.append("")
	return out


## Card [param i]'s back: its printing's - or, when its text is printed on its back, its very own.
func _back_of(i: int, card: Dictionary) -> Material:
	var name := TableLook.series_of(_plan.look, card)
	if String(_plan.staging["text"]) != "back":
		return (_backs.get(name, _backs[""]) as Dictionary)["mat"]
	var canvas := PrintedCard.Face.new()
	canvas.back = true
	canvas.printed = true
	canvas.printing = TableLook.printing(TableLook.look_of(_plan.look, card))
	canvas.card = card
	canvas.seed = _plan.seed_value
	var vp := PrintedCard.viewport(self, canvas, canvas.printing.px)
	var mat := FoilPrint.material(vp.get_texture())
	# Printed details must read even when the box shades a card held over it.
	mat.set_shader_parameter("lift", 0.5)
	while _printed.size() <= i:
		_printed.append({})
	_printed[i] = {"vp": vp, "canvas": canvas, "mat": mat, "series": name}
	return mat


## The foil of a card printed in [param look]: its stock left alone where a shaped window's corners show it.
static func _foil_stock(mat: ShaderMaterial, look: Dictionary) -> void:
	FoilPrint.stocked(mat, Colors.color(String(_frame(look).get("stock", "#efe6d2"))))


## ...and its frame's lines printed in it.
static func _foil_accent(mat: ShaderMaterial, look: Dictionary) -> void:
	FoilPrint.accented(mat, Colors.color(String(_frame(look).get("accent", "#c9a227"))))


static func _frame(look: Dictionary) -> Dictionary:
	return look.get("frame", {}) if look.get("frame") is Dictionary else {}


## The card's slab for [param look], cut to its corners ([method TableLook.corner_radius]) - one mesh per
## radius and thickness, shared.
func _mesh_for(look: Dictionary, t := CARD_T) -> ArrayMesh:
	var size := TableLook.card_size(look)
	var r := minf(TableLook.corner_radius(look), size.x * 0.12)
	var key := "%.5f|%.5f|%.5f|%.5f" % [size.x, size.y, r, t]
	if not _meshes.has(key):
		_meshes[key] = RoundedSlab.mesh(size, t, r)
	return _meshes[key]

## The cards' pictures that have landed since last looked, in the episode's folder [param dir] ([method TablePart._poll_pictures])
## - live, a reading can start while the deck is still being painted: each card's face, each printing's back and every back
## printed with a card's text, the fronts of the cards nobody drew (a part of a drawn card's painting, once that one has landed),
## and their foil.
func poll_pictures(dir: String, force := false) -> void:
	for i in _cards.size():
		var tex := _picture(dir.path_join("card_%d.png" % (i + 1)), force)
		if tex != null and (_face_canvas[i] as PrintedCard.Face).art != tex:
			(_face_canvas[i] as PrintedCard.Face).art = tex
			var key: Vector2 = _key_of(dir.path_join("card_%d.png" % (i + 1)))
			var mat: ShaderMaterial = _face_mats[i]
			FoilPrint.keyed(mat, key)
			PrintedCard.redraw(_faces[i])
		_foil_accent(_face_mats[i], _plan.look)
		(_face_mats[i] as ShaderMaterial).set_shader_parameter("foil", _plan.foil)
	# Each printing's back (`back.png` the deck's own, `back_<printing>.png` the others'), and every back printed with a
	# card's text over its printing's
	for name: Variant in _backs:
		var file := "back.png" if String(name).is_empty() else "back_%s.png" % TableLook.series_key(String(name))
		var back := _picture(dir.path_join(file), force)
		if back == null and not String(name).is_empty():
			back = _picture(dir.path_join("back.png"), force)
		var bk: Dictionary = _backs[name]
		var pkey: Vector2 = _key_of(dir.path_join(file))
		if back != null and (bk["canvas"] as PrintedCard.Face).art != back:
			(bk["canvas"] as PrintedCard.Face).art = back
			FoilPrint.keyed(bk["mat"], pkey)
			PrintedCard.redraw(bk["vp"])
		_foil_accent(bk["mat"], _plan.look)
		(bk["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.8)
		for blank: Variant in bk.get("blank", []) as Array:
			if back != null and ((blank as Dictionary)["canvas"] as PrintedCard.Face).art != back:
				((blank as Dictionary)["canvas"] as PrintedCard.Face).art = back
				PrintedCard.redraw((blank as Dictionary)["vp"])
			((blank as Dictionary)["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.25)
		# The fronts of the cards nobody drew: a part of a drawn card's painting, once that one has landed
		for front: Variant in bk.get("fronts", []) as Array:
			var from := int((front as Dictionary).get("from", -1))
			var fc: PrintedCard.Face = (front as Dictionary)["canvas"]
			var fmat: ShaderMaterial = (front as Dictionary)["mat"]
			var art: Texture2D = (_face_canvas[from] as PrintedCard.Face).art if from >= 0 and from < _face_canvas.size() else null
			if art != null and fc.art != art:
				fc.art = art
				var fkey: Vector2 = _key_of(dir.path_join("card_%d.png" % (from + 1)))
				FoilPrint.keyed(fmat, fkey)
				PrintedCard.redraw((front as Dictionary)["vp"])
			_foil_accent(fmat, fc.printing.look)
			fmat.set_shader_parameter("foil", _plan.foil)
		for pb: Variant in _printed:
			if String((pb as Dictionary).get("series", "")) != String(name):
				continue
			if back != null and ((pb as Dictionary)["canvas"] as PrintedCard.Face).art != back:
				((pb as Dictionary)["canvas"] as PrintedCard.Face).art = back
				PrintedCard.redraw((pb as Dictionary)["vp"])
			# a printed back is read, not shone: its foil kept low
			((pb as Dictionary)["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.25)


# --- where they are dealt ------------------------------------------------------------------------------

## [member dealt] as a frame reads it: dealt again where what it is dealt of is another, its acts read again where the schedule is.
func dealing() -> Dealt:
	if _dealt_of.size() != 5 or not is_same(_dealt_of[0], _plan) or not is_same(_dealt_of[1], _plan.slots) or not is_same(_dealt_of[2], _cards) \
			or _dealt_of[3] != _cards.size() or not is_same(_dealt_of[4], _box_part.stood):
		deal()
	if not is_same(_sched_of, _sched):
		dealt.read(_sched, _plan.cards_from)
		_sched_of = _sched
	return dealt


## The cards dealt into their places, as the plan has them: each where it lies in the spread, the way it came out of the deck - or where it
## waits in its box and goes back - and the deck they come off.
func deal() -> void:
	_dealt_of = [_plan, _plan.slots, _cards, _cards.size(), _box_part.stood]
	_sched_of = []
	dealt.eye = _plan.cam_base
	dealt.seed = _plan.seed_value
	dealt.alone = _plan.alone
	dealt.reads = String(_plan.staging["text"]) == "back"
	dealt.thick = CARD_T
	dealt.size = TableLook.card_size(_plan.look)
	dealt.keep = _plan.kept()
	var lays := LaidFlat.of("table")
	dealt.within = lays.top.grow(-lays.hem)
	dealt.out = _box_part.out
	dealt.rides = _riffled
	dealt.lands = _plan.jump_land
	var pile := dealt.pile
	pile.count = _plan.deck_n
	pile.thick = DECK_T
	pile.off_true = _plan.slot_jit
	pile.middle = _plan.mid
	pile.side = _plan.deck_base
	pile.far = _plan.deck_far
	pile.aside_for = _plan.aside_card
	pile.base = _plan.mid
	var cards: Array = _plan.pay.get("cards", [])
	var things: Array[Dealt.Thing] = []
	for i in _cards.size():
		var card: Dictionary = cards[i]
		var th := Dealt.Thing.new()
		if i < _plan.slots.size():
			var slot: Dictionary = _plan.slots[i]
			th.pos = slot["pos"]
			th.yaw = float(slot["yaw"])
			th.down = String(slot.get("face", "up")) == "down"
		th.hand = _plan.lay_jit[i] if i < _plan.lay_jit.size() else Vector3.ZERO
		th.sideways = LaidFlat.lies_sideways(TableLook.place_of(card))
		th.reversed = bool(card.get("reversed", false))
		th.righted = bool(card.get("righted", false))
		th.kept = _box_part.filed_on_edge() and i < (_box_part.stood["at_k"] as Array).size()
		if th.kept:
			th.kept_at = (_box_part.stood["at_k"] as Array)[i]
			th.back = _box_part.put_back(i)
			th.back_at = _box_part.back_at(i) if th.back else th.kept_at
		things.append(th)
	dealt.things = things
	dealt.placed(CARD)


## The slot a jumper rides ([member Dealt.rides]) [param v] seconds into the riffle it springs out of: the top of the half that lets go
## last ([method DeckShuffle.riffle_top]), so it moves with the half and is never fallen on.
func _riffled(v: float) -> Transform3D:
	var seed := _jumper_riffle()
	var secs := mixed_secs()
	return _shuffles.riffle(_shuffles.riffle_top(seed, secs), v, secs, seed)


func _jumper_riffle() -> int:
	return hash([_plan.seed_value, "jumper-riffle"])


## How long the riffle a jumper springs out of is (its action's own seconds).
func mixed_secs() -> float:
	return float(dealt.row["flown"]["mixed"])


## Deck slot [param i] in a jumper's riffle at [param v] (its action's seconds) - eased in over the first moments from [param was],
## wherever the shuffle left that slot.
func _jump_riffle(i: int, v: float, was: Transform3D) -> Transform3D:
	var eased := float(dealt.row["flown"]["eased"])
	var xf := _shuffles.riffle(i, v, mixed_secs(), _jumper_riffle())
	return was.interpolate_with(xf, smoothstep(0.0, 1.0, v / eased)) if v < eased else xf


## The shuffle's start, for what reads the wash a jumper comes out of: one that began in the replayed past of a mid-way start is under way
## now, not a hundred thousand seconds in (the chain of moves is only made so far).
func _shuffled_from(d: Dealt) -> float:
	return maxf(d.mixes, minf(0.0, _now))


## The deck as it is at [param t]: where it stands, and one short once a wash has thrown a jumper out of it ([param wj]).
func _deck_stands(t: float, d: Dealt, wj: DeckShuffle.WashJump) -> void:
	d.pile.base = _deck_at(t, d)
	d.pile.gone = 1 if wj != null and t >= wj.end else 0


func _deck_at(t: float, d: Dealt) -> Vector3:
	if _plan.cards_from != "box":
		return d.pile_at(t)
	# In the box: a tin's deck lies flat on its floor (a box's cards are filed, the deck unseen)
	var bv := _box_now()
	if bv.empty:
		return _plan.deck_base
	var inner := bv.inner if bv.has_inner else AABB(_plan.deck_base, Vector3.ZERO)
	return Vector3(inner.get_center().x, inner.position.y, inner.get_center().z)


## The wash the first card is thrown out of, told to the cards ([member Dealt.thrown]), or null.
func _thrown_from(d: Dealt) -> DeckShuffle.WashJump:
	var wj := _shuffles.wash_jump_of(_shuffled_from(d))
	if wj == null:
		d.thrown = null
		return null
	if d.thrown == null or not is_equal_approx(d.thrown.leaves, wj.eject) or d.thrown.slot != wj.card:
		d.thrown = Dealt.Thrown.new()
	d.thrown.slot = wj.card
	d.thrown.leaves = wj.eject
	d.thrown.lands = wj.land
	d.thrown.gathered = wj.end
	d.thrown.pose = _washed.bind(wj)
	return wj


func _washed(t: float, wj: DeckShuffle.WashJump) -> Transform3D:
	return _shuffles.wash(wj.card, t - wj.base, wj.m)

# --- the air ---------------------------------------------------------------------------------------------

## What lies on the cloth at [param p] (xz, [param r] round it) at show time [param t], as the air asks ([method
## TablePart._air_stage]): the top of the deck or of a card lying there, or -INF - where what drifts may not come down, skid or
## lie uncovered. A card held up, or still in the
## deck, covers nothing; a deck being shuffled or washed spreads wider than it lies.
func cover_at(p: Vector2, t: float, r: float) -> float:
	var d := dealing()
	var wj := _thrown_from(d)
	var keep := d.pile.base
	var keep_gone := d.pile.gone
	_deck_stands(t, d, wj)
	var top := -INF
	if _plan.cards_from == "deck":
		var loose := 0.0
		if t >= d.mixes and t < _first_at(d) + finds():
			loose = 0.1
		if wj != null and t >= wj.base and t < wj.end:
			loose = 0.12
		if _under_card(d.pile.rest(_plan.deck_n - 1), p, r + loose):
			top = d.pile.base.y + float(d.pile.slot_after(d.taken_by(t)) + 1) * DECK_T
	var at := Dealt.Posed.new()
	for k in _cards.size():
		d.pose(at, k, t)
		if at.visible and not at.up and at.xf.origin.y < d.pile.base.y + DECK_UP_AIR and _under_card(at.xf, p, r):
			top = maxf(top, at.xf.origin.y + CARD_T)
	d.pile.base = keep
	d.pile.gone = keep_gone
	return top


## How high over the deck's place a card can be and still lie on the cloth, to the air (meters).
const DECK_UP_AIR := 0.05


## Whether [param p] (xz) is within [param r] of a card posed [param xf].
static func _under_card(xf: Transform3D, p: Vector2, r: float) -> bool:
	var l := xf.affine_inverse() * Vector3(p.x, xf.origin.y, p.y)
	return absf(l.x) <= CARD.x * 0.5 + r and absf(l.z) <= CARD.y * 0.5 + r


## The moments the air can mark, from the schedule ([method TablePart._tick_air]): `{name: [{t, dur, path, from, card}]}` (see
## [member NamedPlaces.moments]) - each with the time it starts, how long it lasts, the card it is on (-1 for none), and where its
## emitter is through it (`path`, `[[t, Transform3D], ...]`). A card's moment is timed by when the card really gets there - faces
## the viewer, lands, is down for the close - and its path is the card as the table draws it over the whole window its particles
## are born in ([method _card_path]), never a pose it has yet to reach. A moment the voice has not reached yet is not here.
func air_moments() -> Dictionary:
	var out := {}
	for m: Variant in TableLook.places().moments:
		out[m] = []
	var d := dealing()
	var wj := _thrown_from(d)
	if d.mixes < INF:
		(out["shuffle"] as Array).append({"t": d.mixes, "dur": 0.5, "from": "point", "card": -1,
			"path": [[d.mixes, Transform3D(Basis.IDENTITY, _plan.mid + Vector3(0.0, DECK_T * _plan.deck_n, 0.0))]]})
	# The close waits for the last card down: the spread's mark lays a card still held up, and a turn under way finishes
	var down := d.ends
	for k in _cards.size():
		var ev := d.things[k].events
		for i in ev.size():
			var e := ev[i]
			if e.t0 == INF:
				continue
			if e.way == "flown":
				# Along its flight, from springing off the riffle - or being thrown out of the wash - to landing
				var fly: Array = d.row["flown"]["fly"]
				var t0 := e.at(float(fly[0]))
				var t1 := e.at(float(fly[1]))
				if k == 0 and wj != null:
					t0 = wj.eject
					t1 = wj.land
				_moment(out, "jumper", k, t0, t1 - t0, d, wj)
			var up := d.up_at(e)
			if up < INF:
				_moment(out, "reveal", k, up, 0.3, d, wj)
				for look in d.looks(k, up, d.until(k, i)):
					if look.twirl > 0.0:
						# Through the twirl, the card's edges spinning with it
						_moment(out, "pirouette", k, look.at + look.turn + look.hold, look.twirl, d, wj)
			# Where it lands: laid from the hand, dealt, or swept out
			var still := d.down_at(e)
			if still < INF:
				_moment(out, "lay", k, still, 0.2, d, wj)
			elif e.turns():
				still = d.turned_at(e)
			if e.t0 <= d.ends and still < INF:
				down = maxf(down, still)
	if d.ends < INF:
		for k in _cards.size():
			_moment(out, "close", k, down, 0.8, d, wj)
	# The wash's cards on the cloth, for what lies there to be shoved by ([method Drifts.laid]); not a moment a burst
	# can be on, so not one of [member NamedPlaces.moments]
	out["sweep"] = _shuffles.sweeps(_shuffled_from(d), _first_at(d), _deck_at.bind(d),
		"%s|%s|%s" % [_first_at(d), d.flown_pace(), wj.end if wj != null else 0.0])
	return out


## When the first card is taken: INF where none is yet.
static func _first_at(d: Dealt) -> float:
	return d.first.t0 if d.first != null else INF


## How long the deck squares before a card leaves it (seconds).
func finds() -> float:
	return float(dealt.row["drawn"]["finds"])


## Moment [param of] on card [param k], from [param t0] through [param dur] seconds, its path the card as it is drawn ([method _card_path]).
func _moment(out: Dictionary, of: String, k: int, t0: float, dur: float, d: Dealt, wj: DeckShuffle.WashJump) -> void:
	(out[of] as Array).append({"t": t0, "dur": dur, "from": "card", "card": k, "path": _card_path(k, t0, dur, d, wj)})


## How often a burst's emitter is sampled along its card's path (seconds): a frame's time at 30 - a twirl turns well
## under half a turn between two, so a card's edges eased between them are where they are drawn.
const AIR_STEP := 1.0 / 30.0

## Card [param k] as the table draws it from [param t0] through [param dur] seconds - or through the window a moment's
## particles are born in ([constant Effects.BIRTH]) when that is longer ([method Dealt.pose], with the deck where [method _pose] has it),
## every [constant AIR_STEP]. What a burst on it rides: `[[t, Transform3D], ...]`.
func _card_path(k: int, t0: float, dur: float, d: Dealt, wj: DeckShuffle.WashJump) -> Array:
	var keep := d.pile.base
	var keep_gone := d.pile.gone
	var span := maxf(dur, Effects.BIRTH)
	var n := maxi(ceili(span / AIR_STEP), 1)
	var at := Dealt.Posed.new()
	var path: Array = []
	for j in n + 1:
		var t := t0 + span * float(j) / float(n)
		_deck_stands(t, d, wj)
		d.pose(at, k, t)
		path.append([t, at.xf])
	d.pile.base = keep
	d.pile.gone = keep_gone
	return path


# --- the schedule ----------------------------------------------------------------------------------------

## The shuffle's chain, made now rather than a frame at a time while it plays - and after the things on the table
## stand, so a wash's cards go round them, never through them. Again whenever the table changes. A wash's plan is made
## when it is first asked for ([method DeckShuffle._whole]): the first frame of a reading that shuffles, and never for
## a table only looked at.
func _plan_moves() -> void:
	_shuffles.plan_moves(_plan.seed_value)


## The deck's box as a frame reads it ([BoxView]), made again when it stands anew.
func _box_now() -> BoxView:
	if _bv == null or not is_same(_bv.stood, _box_part.stood):
		_bv = BoxView.of(_box_part.stood)
	return _bv


# --- posing everything --------------------------------------------------------------------------------------

## A lidded shoebox arrives from the side and settles at the center, broad side across the table. It stays there while
## the lid is lifted and set beside it. The contents are built at that settled position and travel with it. Scrubbing
## uses the same poses.
func _pose_box(t: float, open_at: float, bv: BoxView) -> void:
	if not bv.has_lid:
		return
	var u := maxf(t - open_at, 0.0) if open_at < INF else 0.0
	var rest := bv.rest
	var side := signf(_plan.deck_base.x)
	var arrival := smoothstep(0.0, 1.0, clampf(u / 2.7, 0.0, 1.0))
	var turn := smoothstep(0.0, 1.0, clampf((u - 0.7) / 2.0, 0.0, 1.0))
	var node := bv.node
	node.transform = Transform3D(rest.basis * Basis(Vector3.UP, -side * (1.0 - turn) * PI * 0.5),
		rest.origin + Vector3(side * 0.30 * (1.0 - arrival), 0.0, 0.015 * (1.0 - arrival)))
	var lift := smoothstep(0.0, 1.0, clampf((u - 3.0) / 0.8, 0.0, 1.0))
	var away := smoothstep(0.0, 1.0, clampf((u - 3.8) / 1.2, 0.0, 1.0))
	var lid := bv.lid
	var lid_rest := bv.lid_rest
	var box_bounds := bv.world
	var lower := smoothstep(0.0, 1.0, clampf((u - 5.0) / 0.9, 0.0, 1.0))
	lid.position = Vector3(lid_rest.x, lerpf(lid_rest.y + 0.065 * lift, 0.003, lower), lid_rest.z) \
		+ rest.basis.inverse() * Vector3(side * (box_bounds.size.x + 0.025) * away, 0.0, 0.08 * away)
	lid.rotation.x = PI * smoothstep(0.0, 1.0, clampf((u - 4.4) / 1.4, 0.0, 1.0))
	var contents_move := node.transform * rest.affine_inverse()
	for f: Variant in _box_part.files:
		(f as Node3D).transform = contents_move
	_box_part.move = contents_move
	for i in _box_part.objects.size():
		(_box_part.objects[i] as Node3D).transform = contents_move * (bv.objects_rest[i] as Transform3D)
	var shade := bv.shadow
	var moved: AABB = node.transform * bv.local_bounds
	shade.position = Vector3(moved.get_center().x, 0.0, moved.get_center().z)
	shade.size = Vector3(moved.size.x * 1.7, 0.03, moved.size.z * 1.7)
	var lid_shade := bv.lid_shadow
	var lid_at: Vector3 = node.transform * lid.position
	lid_shade.position = Vector3(lid_at.x, 0.0, lid_at.z)
	lid_shade.size = Vector3(box_bounds.size.x * 1.7, 0.03, box_bounds.size.z * 1.7)
	lid_shade.modulate.a = 0.6 * away


## A search looks at a few of the box's own cards, one after another, each in its place and at its front ([method
## DrawnOut.looked_at]). The card is the box's own, kept in that place ([method DeckBox._keep_searched]), so nothing appears or
## changes as a look begins; only a box with no place to spare (a tin's flat deck, one pile) is given a card for the length of the
## look ([method _show_searched]). None becomes an episode draw, and none shows a painting of its own ([method
## _unseen_fronts]).
func _pose_rummage(t: float, d: Dealt, bv: BoxView) -> void:
	_rummage_card.visible = false
	_box_part.looking = null
	if _plan.cards_from != "box" or bv.empty:
		return
	# the box's own cards rest in their places, where the box is
	var move := _box_part.move
	var seats := bv.search
	for i in _box_part.searched.size():
		(_box_part.searched[i] as MeshInstance3D).transform = move * (seats[i] as Transform3D)
	for n in d.searches.size():
		var start := d.searches[n].at(0.0)
		var span := d.search_secs() * d.searches[n].s
		if t < start or t >= start + span:
			continue
		var looks := _box_part.out.looks()
		var beat := fmod((t - start) / span * float(looks), 1.0)
		var which := n * looks + int(floor((t - start) / span * float(looks)))
		if not _box_part.searched.is_empty():
			_box_part.looking = _box_part.searched[which % _box_part.searched.size()]
		elif beat >= 0.05 and beat <= 0.95:
			# no card of its own to look at: one for the length of the look
			_box_part.looking = _rummage_card
			_show_searched(which)
			_rummage_card.visible = true
		if _box_part.looking != null:
			_box_part.looking.transform = move * _box_part.out.looked_at(which, beat, _plan.cam_base, _cam.fov)
		return


## The searched card is the [param which]-th card nobody drew, front and back ([method _unseen_all],
## through every printing in turn): a different card at every look.
func _show_searched(which: int) -> void:
	var kinds := _unseen_all()
	var kind: Array = kinds[which % kinds.size()]
	if _rummage_card.get_surface_override_material(0) != kind[0]:
		_rummage_card.set_surface_override_material(0, kind[0])
		_rummage_card.set_surface_override_material(1, kind[1])


func _pose(t: float) -> void:
	var d := dealing()
	var bv := _box_now()
	_pose_box(t, d.opening, bv)
	_pose_rummage(t, d, bv)
	var ts := _shuffled_from(d)
	var te := _first_at(d)
	# a jumper's own riffle, on the jumper's clock (its action's scale) - or the wash it comes out of
	var jump_s := d.flown_pace()
	_shuffles.fit_room(ts, te, jump_s)
	var wj := _thrown_from(d)
	var wjd: Dictionary = wj.d if wj != null else {}
	_deck_stands(t, d, wj)
	var pile := d.pile
	var squares := finds()
	# The jumper's card is not in the deck once a wash throws it: its mesh is hidden while the wash runs on, and the
	# deck is one mesh short after (identical meshes: the top one goes)
	var gone := -1
	if wj != null and t >= wj.eject:
		gone = wj.card if t < wj.end else _plan.deck_n - 1
	# The deck: shuffling from the shuffle mark until the first card leaves it, squared after - or, when the first card
	# is a jumper, riffled once more first: the card flies out of that riffle; or the wash under way runs on and throws
	# it. The deck's cards lie the way they lie ([method DeckShuffle.deck_turns]): each carries its own way through the
	# shuffle, and the one that ends on top is the way the next card drawn comes up
	var chained := _plan.cards_from == "deck" and ts < INF
	var turns := _shuffles.deck_turns(t, ts, te, wjd, jump_s) if chained else PackedFloat32Array()
	var settled := wj.end if wj != null else te
	# a move the first card cuts off is finished, not undone ([method DeckShuffle.finish_xf])
	var cut := _shuffles.cut_off(ts, te) if chained and wj == null and jump_s == 0.0 else {}
	if not cut.is_empty():
		settled += squares
	var top_slot := pile.slot_after(d.taken_by(t))
	for i in _plan.deck_n:
		var xf := pile.rest(i)
		if t >= ts:
			if t < te:
				xf = _shuffles.shuffle_xf(i, t - ts)
			elif wj != null and t < wj.end:
				xf = _shuffles.wash(i, t - wj.base, wj.m)
			elif jump_s > 0.0 and wj == null and te < INF and t < te + mixed_secs() * jump_s:
				xf = _jump_riffle(i, (t - te) / jump_s, _shuffles.shuffle_xf(i, te - ts))
			elif t < te + squares and te < INF and jump_s == 0.0:
				xf = _shuffles.finish_xf(i, t, ts, te, cut) if not cut.is_empty() \
					else _shuffles.shuffle_xf(i, te - ts).interpolate_with(pile.rest(i), smoothstep(0.0, 1.0, (t - te) / squares))
		# The top of the stack is the next card the viewer will see. Once the shuffle is over, give its
		# back that card's orientation before it is uncovered; the draw mesh takes its place at t0.
		var spin := turns[i] if chained else 0.0
		if _plan.cards_from == "deck" and i == top_slot and (not chained or t >= settled):
			spin = PI if d.next_upside(t) else 0.0
		if spin != 0.0:
			xf.basis = xf.basis * Basis(Vector3.UP, spin)
		var dm: MeshInstance3D = _deck[i]
		dm.transform = xf
		# a box's cards are filed in it: the deck is seen only lying flat in a tin
		dm.visible = i != gone and i <= top_slot and (_plan.cards_from != "box" or bv.flat)
	# The cards, each from its own timeline
	var showing := -1
	var page_in := 0.0
	var glint_t := t
	var pose := _posed
	for k in _cards.size():
		var m: MeshInstance3D = _cards[k]
		d.pose(pose, k, t)
		m.visible = pose.visible
		if not m.visible:
			continue
		m.transform = pose.xf
		if bv.has_lid and d.opening < INF and t < d.opening + 2.7:
			m.transform = bv.node.transform * bv.rest.affine_inverse() * m.transform
		# near the lens, its face is given what it lacks of the table's light, from behind the camera
		var fill := snappedf(_light_part.held_fill(m.transform), 0.001)
		if not is_equal_approx(fill, float(m.get_meta("fill", 0.0))):
			m.set_meta("fill", fill)
			m.set_instance_shader_parameter("fill", fill)
		if pose.beside > 0.0:
			showing = k
			page_in = pose.beside
		if not pose.up:
			continue
		# The foil breathes while a card is held up, and now and then a glint crosses it
		var mat: ShaderMaterial = _face_mats[k]
		mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(glint_t * TAU / 5.5 + float(k)))
		var cyc := fmod(maxf(glint_t - pose.since, 0.0), 7.0)
		mat.set_shader_parameter("glint", -1.0 if cyc > 1.4 else lerpf(-0.25, 1.25, cyc / 1.4))
	# a card held alone shows its text on its back: no page beside it
	if _plan.alone:
		showing = -1
	_pose_page(showing, page_in, t)
	# the laid cards keep a slow breath of foil; the back's own glint rides the shuffle
	_back_mat.set_shader_parameter("pulse", 0.5 + 0.5 * sin(t * TAU / 7.0))


func _pose_page(k: int, amount: float, t: float) -> void:
	_page.visible = k >= 0 and amount > 0.001
	if not _page.visible:
		return
	if k != _page_seen:
		_page_seen = k
		var cards: Array = _plan.pay.get("cards", [])
		_page_canvas.card = cards[k] if k < cards.size() else {}
		PrintedCard.redraw(_page_vp)
	# its mesh stands facing the camera, where a held thing lies face up
	var at := HeldUp.of("page").held(_plan.cam_base, _plan.seed_value, k, t)
	at.basis = at.basis * Basis(Vector3.LEFT, Vector3.FORWARD, Vector3.DOWN)
	at.origin += _plan.cam_base.basis.x * (1.0 - amount) * 0.22
	_page.transform = at
