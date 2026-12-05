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
## packet of the deck is posed from the schedule each frame - the actions are the reading's own marks ([CardReading]), placed in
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
## Test: tests/world/table_staging_check.gd, tests/world/deck_turns_check.gd, tests/world/table_wash_check.gd.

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
const CARD := CardPositions.CARD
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
const DECK_CLEAR := CardPositions.DECK_CLEAR
## Where a shown card and its booklet page float, in the camera's frame (meters right, up, and away). The page sits a
## hair farther back so the card always reads as in front.
const PRESENT_DIST := 0.23
const PAGE := Vector2(0.088, 0.012)
const PAGE_H := 0.126

## The phases of each action, in its own seconds. They sum to [CardReading]'s rests, which is what the voice waits:
## DRAW = 3.4, LAY = 1.7, JUMP = 5.0.
const SQUARE := 0.45          # the deck squares before a card leaves it
const RISE_END := 2.8         # ...and comes up to be shown
const LAY_END := 1.7
## A jumper flies out of a shuffle: its action opens with one more riffle, and the card springs off the top of a half
## while the halves are falling. The riffle, the flight, the card lying there, its rise, its page.
const JUMP_RIFFLE := 2.4
const JUMP_FLY := Vector2(1.15, 2.25)
const JUMP_RISE := 4.3
## A card dealt (CardActions.DEAL): off its source and turned over, then down into its place.
const DEAL_END := 1.9
## A waterfall (CardActions.FAN): each card leaves a beat behind the one before (CardActions.FAN_EACH) and slides out
## to its place, turning face up as it goes.
const FAN_MOVE := 1.45
## A card shown from where it lies (CardActions.SHOW): it lifts and comes up; its page opens.
const SHOW_RISE := 1.1
## A card turned where it lies (CardActions.TURN, FLIP): the turn's own seconds.
const TURN_END := 0.8
const FLIP_END_LAY := 1.1
## How many different cards the unseen cards of one printing are printed as ([method _unseen_fronts], [method
## _blank_backs]) when nobody wrote them, and the most of the deck's own cards they are printed as when the episode
## lists them.
const BLANKS := 3
const WRITTEN := 6
const SEARCH_LOOKS := 3
## A spread card is a real card's thickness: the plan's chains of cards lying on cards run many deep, and every
## millimeter a card stands on tips the card lying across it. The cloth's top, how far over it a spread card lies, a
## spread card's thickness, and the hair between a card and the one under it (so two faces never fight for one depth).
const CLOTH_TOP := Tables.LAYERS_UNDER
## An episode whose first card is a jumper washes the deck into it this often: its wash is held back to begin this long
## before the jumper is reckoned to come (from the script's words at a steady pace) and to run this long past it.
const JUMPER_WASH := 0.5
const JUMPER_WASH_LEAD := 24.0
const JUMPER_WASH_SLACK := 16.0
## The first card's PUSH (CardActions.PUSH): the deck squares, then slides to its side this long.
const PUSH_SLIDE := 0.85
const TURN := Vector2(0.6, 0.95)
const PIROUETTE_HOLD := Vector2(1.6, 4.0)
const TWIRL := Vector2(1.5, 2.1)
## A burst on the pirouette makes one happen: about one card in forty twirls by chance, too rare for a set dresser's
## sparks on it. The card twirled is a held one with at least this long in the hand (seconds), seeded - the
## longest-held when none has.
const SPIN_ROOM := 12.0
## The deck put aside: when a card of the spread would lie within DECK_CROWD of the deck (meters, edge to edge), the
## reader slides the deck further out before drawing it - in an episode that draws DECK_ASIDE or under - over ASIDE_S
## seconds, ending as that card is taken.
const DECK_CROWD := 0.07
const DECK_ASIDE := 0.75
const ASIDE_S := 0.45

const FOIL_SHADER := """
shader_type spatial;
render_mode blend_mix, cull_back, diffuse_burley, specular_schlick_ggx;
uniform sampler2D tex : source_color, filter_linear, repeat_disable;
uniform vec4 window = vec4(0.0, 0.0, 1.0, 1.0);   // the picture's part of the face, in UV
uniform float lo = 0.8;                            // the picture's own foil key (luminance)
uniform float hi = 0.95;
uniform vec3 accent = vec3(0.58, 0.36, 0.02);      // the frame's foil color, linear as tex is sampled
uniform vec3 stock = vec3(-1.0);                   // the card's stock: a shaped window's corners are stock, never foil
uniform float foil = 0.6;                          // how much foil the deck was printed with
uniform float pulse = 0.5;                         // the slow breath, 0..1
uniform float glint = -1.0;                        // the sweep's place along the diagonal
uniform float lift = 0.14;                         // a little self-light, so the art reads
uniform float dim = 1.0;                           // the bookend
// THE LIGHT FROM BEHIND THE LENS on a card held up to it (SetLight.held_fill): soft and diffuse alone, so it lays no glint
// on the gloss or the foil; it stands a little above and behind the camera (its place in the camera's space)
instance uniform float fill = 0.0;
const vec3 FILL_AT = vec3(0.0, 0.12, 0.35);
void fragment() {
	// A face is a viewport's texture and has no mip chain, so a card seen smaller than its 560 x 960
	// (always, and more so at a grazing angle) was sampled with plain bilinear taps that skip texels:
	// a thin line came out as two offset, half-strength copies (feedback 0012, the back's ring and
	// keys). The pixel's footprint is averaged by hand instead: a 4 x 4 box across it.
	vec2 ddx = dFdx(UV);
	vec2 ddy = dFdy(UV);
	vec4 c = vec4(0.0);
	for (int i = 0; i < 4; i++) {
		for (int j = 0; j < 4; j++) {
			vec2 o = vec2(float(i), float(j)) * 0.25 - 0.375;
			c += texture(tex, UV + ddx * o.x + ddy * o.y);
		}
	}
	c *= 0.0625;
	float lum = dot(c.rgb, vec3(0.299, 0.587, 0.114));
	float mx = max(c.r, max(c.g, c.b));
	float mn = min(c.r, min(c.g, c.b));
	float sat = (mx - mn) / max(mx, 0.0001);
	float inside = step(window.x, UV.x) * step(UV.x, window.z) * step(window.y, UV.y) * step(UV.y, window.w);
	float key = inside * smoothstep(lo, hi, lum) * mix(0.45, 1.0, sat) * smoothstep(0.03, 0.09, distance(c.rgb, stock));
	// the frame's own accent prints as foil too - on the FRAME only: inside the painting the same
	// color may be the whole ground of the picture
	key = max(key, (1.0 - inside) * (1.0 - smoothstep(0.06, 0.16, distance(c.rgb, accent))));
	key *= foil;
	float band = 0.0;
	if (glint > -0.5) {
		float d = (UV.x + UV.y) * 0.5 - glint;
		band = exp(-d * d / 0.004);
	}
	ALBEDO = c.rgb * dim;
	ROUGHNESS = mix(0.66, 0.2, key);
	METALLIC = key * 0.6;
	SPECULAR = mix(0.4, 0.8, key);
	float facing = max(dot(NORMAL, normalize(FILL_AT - VERTEX)), 0.0);
	// bright enough to cross the bloom's threshold, breathing between a glow and a blaze; a
	// foil that only ever reached the threshold was measured to change the picture by a level or two
	EMISSION = c.rgb * dim * (lift + fill * facing * (1.0 - key * 0.6) + key * (1.3 + 2.2 * pulse) + key * band * 5.0);
}
"""


var _backs := {}                      # printing name ("" the deck's own) -> {vp, canvas, mat}: each printing's back
var _unseen_held: Array = []          # what a search turns up ([method _unseen_all]), worked out once the backs are made
var _printed: Array = []              # per drawn card, when its text is on its back: {vp, canvas, mat}
var _deck_gone := 0                   # deck meshes gone from the deck (a jumper thrown out of a wash)
var _deck: Array = []               # a MeshInstance3D per deck card (TablePlan.deck_n), bottom first
var _rummage_card: MeshInstance3D    # a search's card where the box keeps none for it (a tin's flat deck, one pile)
var _cards: Array = []              # one MeshInstance3D per drawn card
var _faces: Array = []              # one SubViewport per drawn card's face
var _face_canvas: Array = []
var _face_mats: Array = []
var _back_vp: SubViewport
var _back_canvas: CardFaces.Face
var _back_mat: ShaderMaterial
var _unseen_mat: StandardMaterial3D   # a deck card's face, never shown
var _page: MeshInstance3D
var _page_vp: SubViewport
var _page_canvas: CardFaces.Page
var _page_mat: StandardMaterial3D
var _page_seen := -1
var _card_mesh: ArrayMesh
var _meshes := {}                   # "radius|thickness" -> a card's slab cut to it ([method _mesh_for])
var _edge_mat: StandardMaterial3D
var _cur_base := Vector3.ZERO       # where the deck is at the moment being posed (see _deck_at)
var _all_events: Array = []         # every card's timeline, as [method _times] last made it ([method _rest_lift])
var _laps: Array = []               # per card: the cards its place overlaps ([method _laps_of]), for [member _laps_for]
var _laps_for: Array = []
var _spin_wanted := false           # a burst marks a pirouette: one card is twirled ([method _spin_card])
var _spin_key := ""                 # ...the schedule it was chosen on
var _spin_k := -1                   # ...and the card
var _tm: Times = null                 # the schedule's times as a frame reads them ([method _times_now])
var _bv: BoxView = null               # the box as a frame reads it ([method _box_now])
var _posed := CardPose.Posed.new()    # a card's pose, filled again for each card a frame


## The shuffle is a part of its own ([DeckShuffle]): every move the deck makes between readings, where each card is
## during one, and the chain of moves and the room it has to make them in. This file asks it by public name
## (`plan_moves`, `fit_room`, `shuffle_xf`, `deck_turns`, `cut_off`, `finish_xf`, `wash`, `wash_jump`, `sweeps`) and
## hands it itself to read from.
var _shuffles := DeckShuffle.new()


## Where each card is at a moment of the show is a part of its own ([CardPose]): no state, read off the plan, the
## schedule and the box; [method _pose] applies what it answers.
var _card_poses := CardPose.new()


## The box the deck is kept in is a part of its own ([DeckBox]): built once per episode, holding the box, its files and
## what a search looks at.
var _box_part := DeckBox.new()


func _init() -> void:
	_box_part.format = self
	_card_poses.format = self
	_shuffles.format = self


## When each card is drawn and laid and the shuffle runs ([method _times]) as a frame reads it: typed, made once a schedule
## ([method _times_now]) - `d` the same as a dictionary, for the parts handed it.
class Times:
	var d: Dictionary = {}
	var sched: Array = []                 # what it was made of: the schedule, the cards and the plan
	var cards: Array = []
	var n := 0
	var plan: TablePlan = null
	var shuffle := INF
	var opening := INF
	var end := INF
	var events: Array = []
	var has_first := false
	var first_t0 := 0.0
	var first_s := 0.0
	var first_kind := ""
	var aside_taken := NAN                # when the card that puts the deck aside is taken ([member TablePlan.aside_card])
	var draw_t0 := PackedFloat64Array()
	var from_top := PackedByteArray()     # each card: whether it comes off the deck's top ([method _from_top])
	var leaves := PackedFloat64Array()    # ...when it leaves the deck ([method _leaves])
	var upside := PackedByteArray()       # ...and whether it waits upside down ([method _upside])
	var rummage_t0 := PackedFloat64Array()
	var rummage_off := PackedFloat64Array()
	var rummage_s := PackedFloat64Array()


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
	_card_mesh = _make_card_mesh(CARD, CARD_T, CARD_R)
	_edge_mat = StandardMaterial3D.new()
	_edge_mat.albedo_color = Color(0.9, 0.88, 0.82)
	_edge_mat.roughness = 0.8
	_back_canvas = CardFaces.Face.new()
	_back_canvas.back = true
	_back_vp = CardFaces.viewport(self, _back_canvas, CardFaces.FACE_PX)
	_back_mat = _foil_material(_back_vp.get_texture())
	_back_mat.set_shader_parameter("lift", 0.06)
	_unseen_mat = StandardMaterial3D.new()
	_unseen_mat.albedo_color = Color(0.92, 0.9, 0.85)
	_rummage_card = MeshInstance3D.new()
	_rummage_card.visible = false
	_root3.add_child(_rummage_card)

	_page = MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(PAGE_H * CardFaces.PAGE_ASPECT, PAGE_H)
	_page.mesh = pq
	_page_canvas = CardFaces.Page.new()
	_page_vp = CardFaces.viewport(self, _page_canvas, CardFaces.PAGE_PX)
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


## A card: a thin slab with rounded corners - surface 0 the face (on -Y), 1 the back (on +Y), 2
## the edge. Width along X, height along Z with the card's TOP at -Z, so a card lying face down
## with its top away from the reader turns face up the right way round when flipped about its
## long side (see [method _face_up]).
static func _make_card_mesh(size: Vector2, t: float, r: float) -> ArrayMesh:
	var outline := PackedVector2Array()
	var seg := 6
	var hw := size.x * 0.5 - r
	var hd := size.y * 0.5 - r
	var centers := [Vector2(hw, hd), Vector2(-hw, hd), Vector2(-hw, -hd), Vector2(hw, -hd)]
	for c in 4:
		for i in seg + 1:
			var a := (float(c) + float(i) / float(seg)) * PI * 0.5
			outline.append(centers[c] + Vector2(cos(a), sin(a)) * r)
	var mesh := ArrayMesh.new()
	var n := outline.size()
	for side: Variant in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var y: float = side * t * 0.5
		for i in n:
			var a := outline[i]
			var b := outline[(i + 1) % n]
			var tri := [Vector2.ZERO, a, b] if side > 0.0 else [Vector2.ZERO, b, a]
			for p: Variant in tri:
				var v := p as Vector2
				st.set_normal(Vector3(0.0, side, 0.0))
				# the face is seen from below until the card is turned: its U runs the other way
				var u := (0.5 + v.x / size.x) if side > 0.0 else (0.5 - v.x / size.x)
				st.set_uv(Vector2(u, 0.5 + v.y / size.y))
				st.add_vertex(Vector3(v.x, y, v.y))
		st.commit(mesh)
	var rim := SurfaceTool.new()
	rim.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var na := Vector3(a.x, 0.0, a.y).normalized()
		var nb := Vector3(b.x, 0.0, b.y).normalized()
		for v: Variant in [[a, t * 0.5, na], [b, -t * 0.5, nb], [b, t * 0.5, nb],
				[a, t * 0.5, na], [a, -t * 0.5, na], [b, -t * 0.5, nb]]:
			rim.set_normal(v[2])
			rim.add_vertex(Vector3((v[0] as Vector2).x, v[1], (v[0] as Vector2).y))
	rim.commit(mesh)
	return mesh


func _foil_material(tex: Texture2D) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = FOIL_SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("tex", tex)
	return m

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
	_cur_base = _plan.mid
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
		var canvas := CardFaces.Face.new()
		# Each card in its own printing: a box may mix sets, each with its own front and back
		canvas.look = TableLook.look_of(_plan.look, cards[i])
		canvas.card = cards[i]
		canvas.details = String(_plan.staging["text"]) == "front"
		canvas.seed = _plan.seed_value
		var vp := CardFaces.viewport(self, canvas, CardFaces.face_px(canvas.look))
		var mat := _foil_material(vp.get_texture())
		mat.set_shader_parameter("window", _face_window(canvas))
		_foil_stock(mat, canvas.look)
		var m := MeshInstance3D.new()
		m.mesh = _mesh_for(canvas.look)
		m.set_surface_override_material(0, mat)
		m.set_surface_override_material(1, _back_of(i, cards[i]))
		m.set_surface_override_material(2, _edge_mat)
		m.visible = false
		_root3.add_child(m)
		_cards.append(m)
		_faces.append(vp)
		_face_canvas.append(canvas)
		_face_mats.append(mat)
	_back_canvas.look = _plan.look
	_back_vp.size = CardFaces.face_px(_plan.look)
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
	_back_mat.set_shader_parameter("window", Vector4(0.0, 0.0, 1.0, 1.0))
	_edge_mat.albedo_color = Colors.color(String((_plan.look.get("frame", {}) as Dictionary).get("stock",
		"#efe6d2"))).darkened(0.08)
	_page_canvas.look = _plan.look
	_page_canvas.seed = _plan.seed_value
	_page_seen = -1
	for vp: Variant in _faces:
		CardFaces.redraw(vp)
	CardFaces.redraw(_back_vp)
	for pb: Variant in _printed:
		CardFaces.redraw((pb as Dictionary)["vp"])
	for key: Variant in _backs:
		for side: Variant in ["blank", "fronts"]:
			for unseen: Variant in (_backs[key] as Dictionary).get(side, []) as Array:
				CardFaces.redraw((unseen as Dictionary)["vp"])


## The box the cards are kept in, stood first among the table's things ([DeckBox], [method TablePart._stand_deck]), on the
## table's worker: what stood, for the things to stand round (`{}` where the cards come from no box).
func stand_box(things: Array, built: Array) -> Dictionary:
	_box_part.build(things, built)
	return _box_part.stood


## The table stood again ([method TablePart._stand_table]): the shuffle's chain made again round what stands ([method
## _plan_moves]).
func table_stood() -> void:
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
## ([method _spin_card]).
func took_effects(fx: Array) -> void:
	_spin_wanted = fx.any(func(e: Variant) -> bool:
		return e is Dictionary and String((e as Dictionary).get("kind", "")) == "burst" \
			and String((e as Dictionary).get("on", "")) == "pirouette")
	_spin_key = ""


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
		var canvas := CardFaces.Face.new()
		canvas.back = true
		canvas.look = TableLook.look_of(_plan.look, {"series": name})
		canvas.seed = _plan.seed_value
		var vp := CardFaces.viewport(self, canvas, CardFaces.face_px(canvas.look))
		var mat := _foil_material(vp.get_texture())
		mat.set_shader_parameter("lift", 0.06)
		mat.set_shader_parameter("window", Vector4(0.0, 0.0, 1.0, 1.0))
		_foil_stock(mat, canvas.look)
		_backs[name] = {"vp": vp, "canvas": canvas, "mat": mat, "blank": _blank_backs(String(name)),
			"fronts": _unseen_fronts(String(name), cards)}
	_unseen_held = []


## The backs of the cards nobody drew, for printing [param name], when the cards come from a box and their text is
## printed on their backs: printed as a drawn card's own back is ([method _back_of]). They are the deck's own cards
## where the plan lists them - the ones the draw left in the box, their name, group and meaning set as a drawn card's
## are ([method _left_in]; up to [constant WRITTEN] of them) - and otherwise [constant BLANKS] backs of type nobody
## wrote ([member CardFaces.Face.anonymous]), so one box never holds two kinds of card. None otherwise: the shared back
## is the right one.
func _blank_backs(name: String) -> Array:
	var out: Array = []
	if _plan.cards_from != "box" or String(_plan.staging["text"]) != "back":
		return out
	var left := _left_in(name)
	for v in left.size() if not left.is_empty() else BLANKS:
		var canvas := CardFaces.Face.new()
		canvas.back = true
		canvas.printed = true
		canvas.anonymous = left.is_empty()
		canvas.look = TableLook.look_of(_plan.look, {"series": name}) if not name.is_empty() else _plan.look
		canvas.card = left[v] if not left.is_empty() else {"key": "unseen %d" % v}
		canvas.seed = _plan.seed_value
		var vp := CardFaces.viewport(self, canvas, CardFaces.face_px(canvas.look))
		var mat := _foil_material(vp.get_texture())
		mat.set_shader_parameter("lift", 0.5)
		mat.set_shader_parameter("window", Vector4(0.0, 0.0, 1.0, 1.0))
		out.append({"vp": vp, "canvas": canvas, "mat": mat})
	return out


## The fronts of the cards nobody drew, for printing [param name], when the cards come from a box - what a card looked
## at in a search shows, and every card standing in the file. Each is one of the deck's own cards the draw left in
## ([method _left_in]; up to [constant WRITTEN]), printed as a drawn card's front is - its frame, its ornament, its
## name, its details under the picture when the text is on the front - with a stand-in painting in its window: a part of
## a drawn card's ([method CardFaces.stand_in]; `from`, one of this printing's among [param cards] when it has any), put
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
		var canvas := CardFaces.Face.new()
		canvas.look = TableLook.look_of(_plan.look, {"series": name}) if not name.is_empty() else _plan.look
		canvas.anonymous = left.is_empty()
		canvas.card = left[v] if not left.is_empty() else {"key": "unseen %d" % v}
		canvas.details = String(_plan.staging["text"]) == "front"
		canvas.seed = _plan.seed_value
		var pick := hash([_plan.seed_value, name, String(canvas.card.get("key", "")), "stand-in"])
		canvas.part = CardFaces.stand_in(canvas.look.get("palette", []) if canvas.look.get("palette") is Array else [], pick)
		var vp := CardFaces.viewport(self, canvas, CardFaces.face_px(canvas.look))
		var mat := _foil_material(vp.get_texture())
		mat.set_shader_parameter("window", _face_window(canvas))
		_foil_stock(mat, canvas.look)
		out.append({"vp": vp, "canvas": canvas, "mat": mat, "from": int(own[absi(pick) % own.size()]) if not own.is_empty()
			else -1})
	return out


## The deck's cards of printing [param name] that the draw left in the box, as a card's faces set one ([class
## CardFaces.Face]: its name and numeral, its group as its one fact, its meaning as its text) - at most [constant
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
	var canvas := CardFaces.Face.new()
	canvas.back = true
	canvas.printed = true
	canvas.look = TableLook.look_of(_plan.look, card)
	canvas.card = card
	canvas.seed = _plan.seed_value
	var vp := CardFaces.viewport(self, canvas, CardFaces.face_px(canvas.look))
	var mat := _foil_material(vp.get_texture())
	# Printed details must read even when the box shades a card held over it.
	mat.set_shader_parameter("lift", 0.5)
	mat.set_shader_parameter("window", Vector4(0.0, 0.0, 1.0, 1.0))
	while _printed.size() <= i:
		_printed.append({})
	_printed[i] = {"vp": vp, "canvas": canvas, "mat": mat, "series": name}
	return mat


## The part of a face that is the painting with no type over it, in UV - foil is keyed inside it (the
## frame's foil is keyed by its color instead; [method CardFaces.Face.bare]).
func _face_window(face: CardFaces.Face) -> Vector4:
	var sz := Vector2(CardFaces.face_px(face.look))
	var w := face.bare()
	return Vector4(w.position.x / sz.x, w.position.y / sz.y, w.end.x / sz.x, w.end.y / sz.y)


## The card's stock, for the foil to leave alone where a shaped window's corners show it. Linear, as the face's texture
## is sampled: in sRGB a pale stock is missed and an oval's corners blaze white as foil.
static func _foil_stock(mat: ShaderMaterial, look: Dictionary) -> void:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	var c := Colors.color(String(f.get("stock", "#efe6d2"))).srgb_to_linear()
	mat.set_shader_parameter("stock", Vector3(c.r, c.g, c.b))


## The frame's accent, for the foil to find on the frame's lines. Linear too: in sRGB a line's own color misses it and
## the half-blended texels of its edge hit it, leaving a bright, stair-stepped foil fringe (tests/world/card_foil_check.gd).
static func _foil_accent(mat: ShaderMaterial, look: Dictionary) -> void:
	var f: Dictionary = look.get("frame", {}) if look.get("frame") is Dictionary else {}
	var c := Colors.color(String(f.get("accent", "#c9a227"))).srgb_to_linear()
	mat.set_shader_parameter("accent", Vector3(c.r, c.g, c.b))


## The card's slab for [param look], cut to its corners ([method TableLook.corner_radius]) - one mesh per
## radius and thickness, shared.
func _mesh_for(look: Dictionary, t := CARD_T) -> ArrayMesh:
	var size := TableLook.card_size(look)
	var r := minf(TableLook.corner_radius(look), size.x * 0.12)
	var key := "%.5f|%.5f|%.5f|%.5f" % [size.x, size.y, r, t]
	if not _meshes.has(key):
		_meshes[key] = _make_card_mesh(size, t, r)
	return _meshes[key]

## The cards' pictures that have landed since last looked, in the episode's folder [param dir] ([method TablePart._poll_pictures])
## - live, a reading can start while the deck is still being painted: each card's face, each printing's back and every back
## printed with a card's text, the fronts of the cards nobody drew (a part of a drawn card's painting, once that one has landed),
## and their foil.
func poll_pictures(dir: String, force := false) -> void:
	for i in _cards.size():
		var tex := _picture(dir.path_join("card_%d.png" % (i + 1)), force)
		if tex != null and (_face_canvas[i] as CardFaces.Face).art != tex:
			(_face_canvas[i] as CardFaces.Face).art = tex
			var key: Vector2 = _key_of(dir.path_join("card_%d.png" % (i + 1)))
			var mat: ShaderMaterial = _face_mats[i]
			mat.set_shader_parameter("lo", key.x)
			mat.set_shader_parameter("hi", key.y)
			CardFaces.redraw(_faces[i])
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
		if back != null and (bk["canvas"] as CardFaces.Face).art != back:
			(bk["canvas"] as CardFaces.Face).art = back
			(bk["mat"] as ShaderMaterial).set_shader_parameter("lo", pkey.x)
			(bk["mat"] as ShaderMaterial).set_shader_parameter("hi", pkey.y)
			CardFaces.redraw(bk["vp"])
		_foil_accent(bk["mat"], _plan.look)
		(bk["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.8)
		for blank: Variant in bk.get("blank", []) as Array:
			if back != null and ((blank as Dictionary)["canvas"] as CardFaces.Face).art != back:
				((blank as Dictionary)["canvas"] as CardFaces.Face).art = back
				CardFaces.redraw((blank as Dictionary)["vp"])
			((blank as Dictionary)["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.25)
		# The fronts of the cards nobody drew: a part of a drawn card's painting, once that one has landed
		for front: Variant in bk.get("fronts", []) as Array:
			var from := int((front as Dictionary).get("from", -1))
			var fc: CardFaces.Face = (front as Dictionary)["canvas"]
			var fmat: ShaderMaterial = (front as Dictionary)["mat"]
			var art: Texture2D = (_face_canvas[from] as CardFaces.Face).art if from >= 0 and from < _face_canvas.size() else null
			if art != null and fc.art != art:
				fc.art = art
				var fkey: Vector2 = _key_of(dir.path_join("card_%d.png" % (from + 1)))
				fmat.set_shader_parameter("lo", fkey.x)
				fmat.set_shader_parameter("hi", fkey.y)
				CardFaces.redraw((front as Dictionary)["vp"])
			_foil_accent(fmat, fc.look)
			fmat.set_shader_parameter("foil", _plan.foil)
		for pb: Variant in _printed:
			if String((pb as Dictionary).get("series", "")) != String(name):
				continue
			if back != null and ((pb as Dictionary)["canvas"] as CardFaces.Face).art != back:
				((pb as Dictionary)["canvas"] as CardFaces.Face).art = back
				CardFaces.redraw((pb as Dictionary)["vp"])
			# a printed back is read, not shone: its foil kept low
			((pb as Dictionary)["mat"] as ShaderMaterial).set_shader_parameter("foil", _plan.foil * 0.25)


# --- the spread ------------------------------------------------------------------------------------

## Where each card goes down is data ([CardPositions]): a position given by the plan or a dealer, or the seeded preset
## - a row, an arc, two rows, a pyramid - laid within reach of the camera, in its frame and clear of the deck.


## Card [param i]'s pose lying in the spread, the way it came out of the deck - face up, unless the
## position it was given lies it face down - turned [param quarter] quarter turns sideways since (tapped,
## [constant CardPositions.SIDEWAYS] each) and turned over when [param over].
func _slot_xf(i: int, quarter := 0, over := false) -> Transform3D:
	var cards: Array = _plan.pay.get("cards", [])
	if _box_part.filed_on_edge() and i < cards.size() and cards[i] is Dictionary:
		var p: Dictionary = (cards[i] as Dictionary).get("position", {}) \
			if (cards[i] as Dictionary).get("position") is Dictionary else {}
		if String(p.get("destination", "")) == "box" and i < (_box_part.stood["at_k"] as Array).size():
			var placed: Transform3D = (_box_part.stood["at_k"] as Array)[i]
			if _box_part.stood.has("return_at"):
				# on the pile the returns go to, each on the last, set down a little off true
				var before := 0
				for j in i:
					if cards[j] is Dictionary and (cards[j] as Dictionary).get("position") is Dictionary \
							and String(((cards[j] as Dictionary)["position"] as Dictionary).get("destination", "")) == "box":
						before += 1
				placed.origin = (_box_part.stood["return_at"] as Vector3) + Vector3(0.0, float(before) * CARD_T * 1.1, 0.0)
				placed.basis = Basis(Vector3.UP, float(_box_part.stood.get("return_turn", 0.0))
					+ (float(hash([_plan.seed_value, i, "put back"]) % 1000) / 1000.0 - 0.5) * 0.14)
			elif _box_part.contents() != "file":
				var inner: AABB = _box_part.stood["inner"]
				placed.origin.y = minf(inner.end.y - CARD_T, placed.origin.y + CARD_T * 2.0)
			if _righted(i) and not _box_part.stood.has("return_at"):
				# it waited there upside down (DeckBox._waits) and goes back the way the hand turned it
				placed.basis = placed.basis * Basis(Vector3.UP, PI)
			return placed
	var s: Dictionary = _plan.slots[i] if i < _plan.slots.size() else {"pos": Vector3.ZERO, "yaw": 0.0}
	var hand: Vector3 = _plan.lay_jit[i] if i < _plan.lay_jit.size() else Vector3.ZERO
	var yaw := float(s["yaw"]) + hand.z + (PI if _reversed(i) else 0.0) + CardPositions.SIDEWAYS * float(quarter)
	var down := String(s.get("face", "up")) == "down"
	var face := _face_up() if down == over else Basis.IDENTITY
	return Transform3D(Basis(Vector3.UP, yaw) * face,
		s["pos"] as Vector3 + Vector3(hand.x, CARD_T * 0.5, hand.y))


func _reversed(i: int) -> bool:
	var cards: Array = _plan.pay.get("cards", [])
	return i < cards.size() and bool((cards[i] as Dictionary).get("reversed", false))


## Whether card [param i] came out upside down and is turned the right way up once it is pulled
## ([constant TableLook.REVERSALS] "righted", [method CardPose.righting]): it lies and is read the
## right way up.
func _righted(i: int) -> bool:
	var cards: Array = _plan.pay.get("cards", [])
	return i < cards.size() and bool((cards[i] as Dictionary).get("righted", false))


## Whether card [param i] waits in its source upside down - on the deck, in the box, riding a riffle:
## read reversed, or righted once it is pulled.
func _upside(i: int) -> bool:
	return _reversed(i) or _righted(i)


## A card turned face up about its long side.
static func _face_up() -> Basis:
	return Basis(Vector3(0, 0, 1), PI)

# --- the air ---------------------------------------------------------------------------------------------

## What lies on the cloth at [param p] (xz, [param r] round it) at show time [param t], as the air asks ([method
## TablePart._air_stage]): the top of the deck or of a card lying there, or -INF - where what drifts may not come down, skid or
## lie uncovered. A card held up, or still in the
## deck, covers nothing; a deck being shuffled or washed spreads wider than it lies.
func cover_at(p: Vector2, t: float, r: float) -> float:
	var tm := _times()
	var wj := _shuffles.wash_jump(maxf(float(tm["shuffle"]), minf(0.0, _now)))
	var keep := _cur_base
	var keep_gone := _deck_gone
	_cur_base = _deck_at(t, tm, wj)
	_deck_gone = 1 if not wj.is_empty() and t >= float(wj["end"]) else 0
	var top := -INF
	if _plan.cards_from == "deck":
		var loose := 0.0
		if t >= float(tm["shuffle"]) and t < float(tm["end"]) + SQUARE:
			loose = 0.1
		if not wj.is_empty() and t >= float(wj["base"]) and t < float(wj["end"]):
			loose = 0.12
		if _under_card(_rest_xf(_plan.deck_n - 1), p, r + loose):
			top = _cur_base.y + float(_plan.deck_n - _deck_gone - _taken_by(t)) * DECK_T
	var events: Array = tm["events"]
	for k in _cards.size():
		var pose := _card_poses.card_pose(k, t, events[k], wj)
		var xf: Transform3D = pose["xf"]
		if bool(pose["visible"]) and not bool(pose["up"]) and xf.origin.y < _cur_base.y + DECK_UP_AIR and _under_card(xf, p, r):
			top = maxf(top, xf.origin.y + CARD_T)
	_cur_base = keep
	_deck_gone = keep_gone
	return top


## How high over the deck's place a card can be and still lie on the cloth, to the air (meters).
const DECK_UP_AIR := 0.05


## Whether [param p] (xz) is within [param r] of a card posed [param xf].
static func _under_card(xf: Transform3D, p: Vector2, r: float) -> bool:
	var l := xf.affine_inverse() * Vector3(p.x, xf.origin.y, p.y)
	return absf(l.x) <= CARD.x * 0.5 + r and absf(l.z) <= CARD.y * 0.5 + r


## The moments the air can mark, from the schedule ([method TablePart._tick_air]): `{name: [{t, dur, path, from, card}]}` (see
## [constant TableLook.MOMENTS]) - each with the time it starts, how long it lasts, the card it is on (-1 for none), and where its
## emitter is through it (`path`, `[[t, Transform3D], ...]`). A card's moment is timed by when the card really gets there - faces
## the viewer, lands, is down for the close - and its path is the card as the table draws it over the whole window its particles
## are born in ([method _card_path]), never a pose it has yet to reach. A moment the voice has not reached yet is not here.
func air_moments() -> Dictionary:
	var out := {}
	for m: Variant in TableLook.MOMENTS:
		out[m] = []
	var tm := _times()
	if float(tm["shuffle"]) < INF:
		var ts := float(tm["shuffle"])
		(out["shuffle"] as Array).append({"t": ts, "dur": 0.5, "from": "point", "card": -1,
			"path": [[ts, Transform3D(Basis.IDENTITY, _plan.mid + Vector3(0.0, DECK_T * _plan.deck_n, 0.0))]]})
	var all_events: Array = tm["events"]
	var wj0 := _shuffles.wash_jump(maxf(float(tm["shuffle"]), minf(0.0, _now)))
	# The close waits for the last card down: the spread's mark lays a card still held up, and a turn under way finishes
	var tc := float(tm["spread"])
	var down := tc
	for k in _cards.size():
		var ev: Array = all_events[k]
		for i in ev.size():
			var e: Dictionary = ev[i]
			var td := float(e["t0"])
			if td == INF:
				continue
			var s := maxf(float(e["s"]), 0.05)
			var off := float(e["off"])
			var kind := String(e["k"])
			var how := String(e.get("how", ""))
			var tl := float((ev[i + 1] as Dictionary)["t0"]) if i + 1 < ev.size() and String((ev[i + 1] as Dictionary)["k"]) \
				== "lay" else INF
			var up_at := INF
			if kind == "arrive" and how in ["draw", "jumper"]:
				up_at = td + (off + (JUMP_RISE if how == "jumper" else RISE_END)) * s
			elif kind == "show":
				up_at = td + (off + SHOW_RISE) * s
			if how == "jumper":
				# Along its flight, from springing off the riffle - or being thrown out of the wash - to landing
				var t0 := td + (off + JUMP_FLY.x) * s
				var t1 := td + (off + JUMP_FLY.y) * s
				if k == 0 and not wj0.is_empty():
					t0 = float(wj0["eject"])
					t1 = float(wj0["land"])
				(out["jumper"] as Array).append({"t": t0, "dur": t1 - t0, "from": "card", "card": k,
					"path": _card_path(k, t0, t1 - t0, tm, wj0)})
			if up_at < INF:
				(out["reveal"] as Array).append({"t": up_at, "dur": 0.3, "from": "card", "card": k,
					"path": _card_path(k, up_at, 0.3, tm, wj0)})
				for l: Variant in _card_poses.looks(k, up_at, tl):
					var look: Dictionary = (l as Dictionary)["look"]
					if float(look["twirl"]) <= 0.0:
						continue
					# Through the twirl, the card's edges spinning with it
					var a0 := float((l as Dictionary)["at"]) + float(look["turn"]) + float(look["hold"])
					var dur := float(look["twirl"])
					(out["pirouette"] as Array).append({"t": a0, "dur": dur, "from": "card", "card": k,
						"path": _card_path(k, a0, dur, tm, wj0)})
			# Where it lands: laid from the hand, dealt, or swept out
			var land := INF
			match kind:
				"lay":
					land = td + LAY_END * s
				"arrive":
					if how == "deal":
						land = td + (off + DEAL_END) * s
					elif how == "fan":
						land = td + (off + CardActions.FAN_EACH * float(e.get("i", 0)) + FAN_MOVE) * s
			if land < INF:
				(out["lay"] as Array).append({"t": land, "dur": 0.2, "from": "card", "card": k,
					"path": _card_path(k, land, 0.2, tm, wj0)})
			var still := land
			if kind == "turn":
				still = td + (off + (FLIP_END_LAY if how == "flip" else TURN_END)) * s
			if td <= tc and still < INF:
				down = maxf(down, still)
	if tc < INF:
		for k in _cards.size():
			(out["close"] as Array).append({"t": down, "dur": 0.8, "from": "card", "card": k,
				"path": _card_path(k, down, 0.8, tm, wj0)})
	# The wash's cards on the cloth, for what lies there to be shoved by ([method Drifts.laid]); not a moment a burst
	# can be on, so not one of [constant TableLook.MOMENTS]
	var ts_wash := maxf(float(tm["shuffle"]), minf(0.0, _now))
	out["sweep"] = _shuffles.sweeps(ts_wash, float(tm["end"]), func(t: float) -> Vector3: return _deck_at(t, tm, wj0),
		str(tm["first"]))
	return out


## How often a burst's emitter is sampled along its card's path (seconds): a frame's time at 30 - a twirl turns well
## under half a turn between two, so a card's edges eased between them are where they are drawn.
const AIR_STEP := 1.0 / 30.0

## Card [param k] as the table draws it from [param t0] through [param dur] seconds - or through the window a moment's
## particles are born in ([constant Effects.BIRTH]) when that is longer: its pose ([method CardPose.card_pose])
## with the deck where [method _pose] has it, every [constant AIR_STEP]. What a burst on it rides: `[[t, Transform3D],
## ...]`.
func _card_path(k: int, t0: float, dur: float, tm: Dictionary, wj: Dictionary) -> Array:
	var keep := _cur_base
	var keep_gone := _deck_gone
	var span := maxf(dur, Effects.BIRTH)
	var n := maxi(ceili(span / AIR_STEP), 1)
	var ev: Array = (tm["events"] as Array)[k]
	var path: Array = []
	for j in n + 1:
		var t := t0 + span * float(j) / float(n)
		_cur_base = _deck_at(t, tm, wj)
		_deck_gone = 1 if not wj.is_empty() and t >= float(wj["end"]) else 0
		path.append([t, _card_poses.card_pose(k, t, ev, wj)["xf"]])
	_cur_base = keep
	_deck_gone = keep_gone
	return path
# --- the schedule ----------------------------------------------------------------------------------------

## The shuffle's chain, made now rather than a frame at a time while it plays - and after the things on the table
## stand, so a wash's cards go round them, never through them. Again whenever the table changes. A wash's plan is made
## when it is first asked for ([method DeckShuffle._whole]): the first frame of a reading that shuffles, and never for
## a table only looked at.
func _plan_moves() -> void:
	_shuffles.plan_moves(_plan.seed_value)


## [method _times] as a frame reads it ([Times]), made again when the schedule, the cards or the plan is another.
func _times_now() -> Times:
	if _tm == null or not is_same(_tm.sched, _sched) or not is_same(_tm.cards, _cards) or _tm.n != _cards.size() \
			or not is_same(_tm.plan, _plan):
		_tm = _times_of(_times())
		_tm.sched = _sched
		_tm.cards = _cards
		_tm.n = _cards.size()
		_tm.plan = _plan
	return _tm


## The times [param tm] ([method _times]) typed ([Times]), for the cards and the plan there are now.
func _times_of(tm: Dictionary) -> Times:
	var out := Times.new()
	out.d = tm
	out.shuffle = float(tm["shuffle"])
	out.opening = float(tm["opening"])
	out.end = float(tm["end"])
	out.events = tm["events"]
	var first: Array = tm["first"]
	out.has_first = not first.is_empty()
	if out.has_first:
		out.first_t0 = float(first[0])
		out.first_s = float(first[1])
		out.first_kind = String(first[2])
	var draws: Array = tm["draw"]
	for k in draws.size():
		out.draw_t0.append(float((draws[k] as Array)[0]))
	if _plan.aside_card >= 0 and _plan.aside_card < draws.size():
		var d: Array = draws[_plan.aside_card]
		out.aside_taken = float(d[0]) + float(d[3]) * float(d[1])
	for ev: Variant in out.events:
		out.from_top.append(1 if _from_top_of(ev) else 0)
		out.leaves.append(_leaves_of(ev))
	for k in _cards.size():
		out.upside.append(1 if _upside(k) else 0)
	for r: Variant in tm["rummages"]:
		var e: Dictionary = r
		out.rummage_t0.append(float(e["t0"]))
		out.rummage_off.append(float(e["off"]))
		out.rummage_s.append(float(e["s"]))
	return out


## The times [param tm] typed: the frame's own when they are those ([method _times_now]), else made.
func _times_for(tm: Dictionary) -> Times:
	return _tm if _tm != null and is_same(_tm.d, tm) else _times_of(tm)


## The deck's box as a frame reads it ([BoxView]), made again when it stands anew.
func _box_now() -> BoxView:
	if _bv == null or not is_same(_bv.stood, _box_part.stood):
		_bv = BoxView.of(_box_part.stood)
	return _bv


## When each card is drawn and laid, and when the shuffle starts and stops, from the placed schedule: `{shuffle,
## opening, end, draw: [t0, s, kind, lead], lay: [t0, s], spread, first, events}` - a time of INF is one the voice has
## not reached yet. `opening` is when the reading opens, whatever its source - the deck's shuffle or the box's opening:
## the intro's end, where the name goes and the focus pulls. `events` is each card's timeline, in order: `{k: arrive
## (how: draw, jumper, deal, fan - `i` its place in the waterfall), show, lay, turn (how: tap, untap, flip), t0, s,
## off}` - `off` the seconds (at speed 1) its own phases wait for what goes first: the card up before it laid, or the
## deck pushed aside.
func _times() -> Dictionary:
	var n := _cards.size()
	var draw: Array = []
	var lay: Array = []
	var events: Array = []
	var rummages: Array = []
	for i in n:
		draw.append([INF, 1.0, "draw", 0.0])
		lay.append([INF, 1.0])
		events.append([])
	var shuffle := INF
	var opening := INF
	var first := INF
	var spread := INF
	var up := -1
	var moved := false
	var pushes := bool((CardActions.SOURCES.get(_plan.cards_from, CardActions.SOURCES["deck"]) as Dictionary)["pushes"])
	var first_act: Array = []
	for e: Variant in _sched:
		var a: Dictionary = e["a"]
		var t0 := float(e["t0"])
		var s := float(e["s"])
		var kind := String(a["kind"])
		if not CardActions.source_of(kind).is_empty():
			opening = minf(opening, t0)
			if kind == "shuffle":
				shuffle = t0
			continue
		var showing := up >= 0
		if showing and bool((CardActions.REGISTRY.get(kind, {}) as Dictionary).get("lays", false)):
			lay[up] = [t0, s]
			(events[up] as Array).append({"k": "lay", "t0": t0, "s": s, "off": 0.0})
			up = -1
		var takes := CardActions.takes_from_source(kind)
		var off := CardActions.lead_of(kind, takes and not moved, showing, pushes)
		if takes and first_act.is_empty():
			first_act = [t0, s, kind]
			first = t0
		var k := int(a.get("card", 0)) - 1
		var last := maxi(int(a.get("last", k + 1)) - 1, k)
		match kind:
			"rummage":
				rummages.append({"t0": t0, "s": s, "off": off})
			"draw", "jumper", "deal":
				if k >= 0 and k < n:
					draw[k] = [t0, s, kind, off]
					(events[k] as Array).append({"k": "arrive", "how": kind, "t0": t0, "s": s, "off": off})
					if CardActions.shows(kind):
						up = k
			"fan":
				for j in range(maxi(k, 0), mini(last + 1, n)):
					draw[j] = [t0, s, kind, off]
					(events[j] as Array).append({"k": "arrive", "how": "fan", "i": j - k, "t0": t0, "s": s, "off": off})
			"show":
				if k >= 0 and k < n:
					(events[k] as Array).append({"k": "show", "t0": t0, "s": s, "off": off})
					up = k
			"tap", "untap", "flip":
				if k >= 0 and k < n:
					(events[k] as Array).append({"k": "turn", "how": kind, "t0": t0, "s": s, "off": off})
			_:
				if CardActions.ends(kind):
					spread = t0
		moved = moved or takes
	_all_events = events
	return {"shuffle": shuffle, "opening": opening, "end": first, "draw": draw, "lay": lay, "spread": spread,
		"first": first_act, "events": events, "rummages": rummages}


## Where the deck is at [param t]: in the middle while it is shuffled, then pushed to its side as the first card comes -
## squared first (SQUARE), then slid (PUSH_SLIDE), a hair off the cloth. A jumper flies out of a riffle in the middle,
## and the deck goes once that riffle is done - or, out of a wash ([param wj], [method DeckShuffle.wash_jump]), once
## the wash is gathered.
func _deck_at(t: float, tm: Dictionary, wj := {}) -> Vector3:
	return _deck_at_in(t, _times_for(tm), float(wj["end"]) if not wj.is_empty() else NAN, _box_now())


## [method _deck_at] of the times [param tm], [param wj_end] when the wash the jumper comes out of ends (NAN for none) and the box
## [param bv].
func _deck_at_in(t: float, tm: Times, wj_end: float, bv: BoxView) -> Vector3:
	if _plan.cards_from == "box":
		# In the box: a tin's deck lies flat on its floor (a box's cards are filed, the deck unseen)
		var inner: AABB = bv.inner if bv.has_inner else AABB(_plan.deck_base, Vector3.ZERO)
		return Vector3(inner.get_center().x, inner.position.y, inner.get_center().z) if not bv.empty else _plan.deck_base
	if not tm.has_first:
		return _plan.mid
	var s := maxf(tm.first_s, 0.05)
	var go := SQUARE if tm.first_kind != "jumper" else JUMP_RIFFLE
	if not is_nan(wj_end):
		go = (wj_end - tm.first_t0) / s
	var u := clampf(((t - tm.first_t0) / s - go) / PUSH_SLIDE, 0.0, 1.0)
	if u >= 1.0 and _plan.aside_card >= 0:
		# Put aside before the card that would crowd it is taken ([method TablePlan.put_aside])
		var taken := tm.aside_taken
		var v := clampf((t - (taken - ASIDE_S)) / ASIDE_S, 0.0, 1.0)
		return _plan.deck_base.lerp(_plan.deck_far, smoothstep(0.0, 1.0, v)) + Vector3(0.0, sin(PI * v) * 0.003, 0.0)
	return _plan.mid.lerp(_plan.deck_base, smoothstep(0.0, 1.0, u)) + Vector3(0.0, sin(PI * u) * 0.004, 0.0)


# --- posing everything --------------------------------------------------------------------------------------

## A lidded shoebox arrives from the side and settles at the center, broad side across the table. It stays there while
## the lid is lifted and set beside it. The contents are built at that settled position and travel with it. Scrubbing
## uses the same poses.
func _pose_box(t: float, tm: Times, bv: BoxView) -> void:
	if not bv.has_lid:
		return
	var open_at := tm.opening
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


## A search looks at a few of the box's own cards, one after another, each in its place (`_box["search"]`, [method
## _build_file] and [method _pile_places]), and at their fronts: a card on edge, standing face to the reader, is drawn up
## out of the file along its own plane, [constant SEARCH_RISE] of its height, its face leaned back to the eye about the
## file's top, and let back down ([constant SEARCH_LOOKS] of them); a card lying face down on a pile is lifted clear of
## the rim, turned over to be seen, turned back and laid down ([constant SEARCH_LOOKS_LYING], a turn over taking the
## longer). The card is the box's own, kept in that place ([method _keep_searched]), so nothing appears or changes as a
## look begins; only a box with no place to spare (a tin's flat deck, one pile) is given a card for the length of the
## look ([method _show_searched]). None becomes an episode draw, and none shows a painting of its own ([method
## _unseen_fronts]).
func _pose_rummage(t: float, tm: Times, bv: BoxView) -> void:
	_rummage_card.visible = false
	_box_part.looking = null
	if _plan.cards_from != "box" or bv.empty:
		return
	# the box's own cards rest in their places, where the box is
	var move := _box_part.move
	var seats := bv.search
	for i in _box_part.searched.size():
		(_box_part.searched[i] as MeshInstance3D).transform = move * (seats[i] as Transform3D)
	for n in tm.rummage_t0.size():
		var start := tm.rummage_t0[n] + tm.rummage_off[n] * tm.rummage_s[n]
		var span := CardActions.RUMMAGE * tm.rummage_s[n]
		if t < start or t >= start + span:
			continue
		var looks := _card_poses.search_looks()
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
			_box_part.looking.transform = move * _card_poses.searched_xf(which, beat)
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
	var tm := _times_now()
	var bv := _box_now()
	_pose_box(t, tm, bv)
	_pose_rummage(t, tm, bv)
	# a shuffle that began in the replayed past of a mid-way start is under way now, not a hundred thousand seconds in
	# (the chain of moves is only made so far)
	var ts := maxf(tm.shuffle, minf(0.0, _now))
	var te := tm.end
	# a jumper's own riffle, on the jumper's clock (its action's scale) - or the wash it comes out of
	var jump_s := maxf(tm.first_s, 0.05) if tm.has_first and tm.first_kind == "jumper" else 0.0
	_shuffles.fit_room(ts, te, jump_s)
	var wj := _shuffles.wash_jump_of(ts)
	var wjd: Dictionary = wj.d if wj != null else {}
	_cur_base = _deck_at_in(t, tm, wj.end if wj != null else NAN, bv)
	# The jumper's card is not in the deck once a wash throws it: its mesh is hidden while the wash runs on, and the
	# deck is one mesh short after (identical meshes: the top one goes)
	var gone := -1
	if wj != null and t >= wj.eject:
		gone = wj.card if t < wj.end else _plan.deck_n - 1
	_deck_gone = 1 if wj != null and t >= wj.end else 0
	# The deck: shuffling from the shuffle mark until the first card leaves it, squared after - or, when the first card
	# is a jumper, riffled once more first: the card flies out of that riffle; or the wash under way runs on and throws
	# it. The deck's cards lie the way they lie ([method DeckShuffle.deck_turns]): each carries its own way through the
	# shuffle, and the one that ends on top is the way the next card drawn comes up
	var chained := _plan.cards_from == "deck" and ts < INF
	var turns := _shuffles.deck_turns(t, ts, te, tm.d, wjd, jump_s) if chained else PackedFloat32Array()
	var settled := wj.end if wj != null else te
	# a move the first card cuts off is finished, not undone ([method DeckShuffle.finish_xf])
	var cut := _shuffles.cut_off(ts, te) if chained and wj == null and jump_s == 0.0 else {}
	if not cut.is_empty():
		settled += SQUARE
	var top_slot := _plan.deck_n - 1 - _deck_gone - _taken_by_in(tm, t)
	for i in _plan.deck_n:
		var xf := _rest_xf(i)
		if t >= ts:
			if t < te:
				xf = _shuffles.shuffle_xf(i, t - ts)
			elif wj != null and t < wj.end:
				xf = _shuffles.wash(i, t - wj.base, wj.m)
			elif jump_s > 0.0 and wj == null and te < INF and t < te + JUMP_RIFFLE * jump_s:
				xf = _card_poses.jump_riffle(i, (t - te) / jump_s, _shuffles.shuffle_xf(i, te - ts))
			elif t < te + SQUARE and te < INF and jump_s == 0.0:
				xf = _shuffles.finish_xf(i, t, ts, te, cut) if not cut.is_empty() \
					else _shuffles.shuffle_xf(i, te - ts).interpolate_with(_rest_xf(i), smoothstep(0.0, 1.0, (t - te) / SQUARE))
		# The top of the stack is the next card the viewer will see. Once the shuffle is over, give its
		# back that card's orientation before it is uncovered; the draw mesh takes its place at t0.
		var spin := turns[i] if chained else 0.0
		if _plan.cards_from == "deck" and i == top_slot and (not chained or t >= settled):
			spin = PI if _top_deck_reversed_in(t, tm) else 0.0
		if spin != 0.0:
			xf.basis = xf.basis * Basis(Vector3.UP, spin)
		var dm: MeshInstance3D = _deck[i]
		dm.transform = xf
		# a box's cards are filed in it: the deck is seen only lying flat in a tin
		dm.visible = i != gone and i <= top_slot and (_plan.cards_from != "box" or bv.flat)
	# The cards, each from its own timeline
	var showing := -1
	var page_in := 0.0
	var all_events := tm.events
	var glint_t := t
	var pose := _posed
	for k in _cards.size():
		var m: MeshInstance3D = _cards[k]
		_card_poses.card_pose_in(pose, k, t, all_events[k], wjd)
		m.visible = pose.visible
		if not m.visible:
			continue
		m.transform = pose.xf
		if bv.has_lid and tm.opening < INF and t < tm.opening + 2.7:
			m.transform = bv.node.transform * bv.rest.affine_inverse() * m.transform
		# near the lens, its face is given what it lacks of the table's light, from behind the camera
		var fill := snappedf(_light_part.held_fill(m.transform), 0.001)
		if not is_equal_approx(fill, float(m.get_meta("fill", 0.0))):
			m.set_meta("fill", fill)
			m.set_instance_shader_parameter("fill", fill)
		if pose.page > 0.0:
			showing = k
			page_in = pose.page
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


## The card waiting on top of the deck: the next to be taken off it ([method _leaves]) - a jumper until its action
## begins - so the deck's top card is turned the way the card it is comes up ([method _upside]), and the back exposed
## when it is taken already lies the way of the card after it.
func _top_deck_reversed(t: float, tm: Dictionary) -> bool:
	return _top_deck_reversed_in(t, _times_for(tm))


## [method _top_deck_reversed] of the times [param tm].
func _top_deck_reversed_in(t: float, tm: Times) -> bool:
	for k in mini(tm.draw_t0.size(), _cards.size()):
		if t < (tm.leaves[k] if tm.from_top[k] == 1 else tm.draw_t0[k]):
			return tm.upside[k] == 1
	return not _cards.is_empty() and tm.upside[_cards.size() - 1] == 1


## The cards whose places on the cloth card [param k]'s overlaps ([method CardPositions.overlaps]) -
## none in a spread laid side by side, and nothing more is asked of it then. Made once per spread.
func _laps_of(k: int) -> Array:
	if not is_same(_laps_for, _plan.slots) or _laps.size() != _plan.slots.size():
		_laps_for = _plan.slots
		_laps = []
		var cards: Array = _plan.pay.get("cards", [])
		var lies: Array = []
		for i in _plan.slots.size():
			var p: Dictionary = (cards[i] as Dictionary).get("position", {}) \
				if i < cards.size() and cards[i] is Dictionary and (cards[i] as Dictionary).get("position") is Dictionary else {}
			# a card put back in its box is not on the cloth
			var boxed := _box_part.filed_on_edge() and String(p.get("destination", "")) == "box"
			var hand: Vector3 = _plan.lay_jit[i] if i < _plan.lay_jit.size() else Vector3.ZERO
			lies.append({} if boxed else {"pos": (_plan.slots[i]["pos"] as Vector3) + Vector3(hand.x, 0.0, hand.y),
				"yaw": float(_plan.slots[i]["yaw"]) + hand.z})
			_laps.append([])
		for i in lies.size():
			for j in range(i + 1, lies.size()):
				if not (lies[i] as Dictionary).is_empty() and not (lies[j] as Dictionary).is_empty() \
						and CardPositions.overlaps(lies[i], lies[j]):
					(_laps[i] as Array).append(j)
					(_laps[j] as Array).append(i)
	return _laps[k] if k < _laps.size() else []


## Deck slot [param i] at rest - the squared deck, a hair off true per slot.
func _rest_xf(i: int) -> Transform3D:
	var j: Vector3 = _plan.slot_jit[i] if i < _plan.slot_jit.size() else Vector3.ZERO
	return Transform3D(Basis(Vector3.UP, j.z), _cur_base + Vector3(j.x, (float(i) + 0.5) * DECK_T, j.y))


## Drawn card [param k] lying on top of the deck, face down (the way it will come up): the deck's own top
## card as the hand takes it ([method _taken_by]) - in its slot, turned as it lies, a card's thickness
## from the slot under it. A jumper, which flies out of the deck rather than off its top, rides on it.
func _deck_top_xf(k: int) -> Transform3D:
	var slot := _plan.deck_n - 1 - _deck_gone - _taken_before(k) + (0 if _from_top(k) else 1)
	var j: Vector3 = _plan.slot_jit[slot] if slot >= 0 and slot < _plan.slot_jit.size() else Vector3.ZERO
	return Transform3D(Basis(Vector3.UP, j.z + (PI if _upside(k) else 0.0)),
		_cur_base + Vector3(j.x, float(slot) * DECK_T + CARD_T * 0.5, j.y))


## Whether card [param k] comes off the deck's top (a jumper flies out of it). A drawn, dealt or swept card is the
## deck's own top card until the hand takes it, and the deck is a card shorter from then, so none appears on the top
## while the last packet of a shuffle is still coming down through where it lies.
func _from_top(k: int) -> bool:
	return k < _all_events.size() and _from_top_of(_all_events[k])


## [method _from_top] of a card whose timeline is [param ev].
static func _from_top_of(ev: Array) -> bool:
	for e: Variant in ev:
		if String((e as Dictionary)["k"]) == "arrive":
			return String((e as Dictionary)["how"]) in ["draw", "deal", "fan"]
	return false


## When card [param k] leaves the deck: the start of its draw or deal, or its turn in a waterfall - the
## moment it first moves ([method CardPose.card_pose]) - or INF before it is scheduled.
func _leaves(k: int) -> float:
	return _leaves_of(_all_events[k]) if k < _all_events.size() else INF


## [method _leaves] of a card whose timeline is [param ev].
static func _leaves_of(ev: Array) -> float:
	for e: Variant in ev:
		var d: Dictionary = e
		if String(d["k"]) == "arrive":
			var each := CardActions.FAN_EACH * float(d.get("i", 0)) if String(d["how"]) == "fan" else 0.0
			return float(d["t0"]) + (float(d["off"]) + each) * maxf(float(d["s"]), 0.05)
	return INF


## How many cards have been taken off the deck's top by [param t].
func _taken_by(t: float) -> int:
	var n := 0
	for k in mini(_cards.size(), _all_events.size()):
		if _from_top(k) and _leaves(k) <= t:
			n += 1
	return n


## [method _taken_by] of the times [param tm].
func _taken_by_in(tm: Times, t: float) -> int:
	var n := 0
	for k in mini(_cards.size(), tm.events.size()):
		if tm.from_top[k] == 1 and tm.leaves[k] <= t:
			n += 1
	return n


## How many cards are taken off the deck's top before card [param k].
func _taken_before(k: int) -> int:
	var n := 0
	for j in mini(k, _all_events.size()):
		if _from_top(j) and _leaves(j) < INF:
			n += 1
	return n


## The card twirled for a burst on the pirouette ([constant SPIN_ROOM]), or -1 when no burst marks one - chosen again whenever the
## schedule moves.
func _spin_card() -> int:
	if not _spin_wanted:
		return -1
	var key := "%d|%d" % [spine_st.built_n, _sched.size()]
	if key == _spin_key:
		return _spin_k
	_spin_key = key
	_spin_k = -1
	var tm := _times()
	var order: Array = range(_cards.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([_plan.seed_value, "spin"])
	for i in range(order.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = order[i]
		order[i] = order[j]
		order[j] = tmp
	var longest := 0.0
	for k: Variant in order:
		var span := _card_poses.held_span(int(k), tm)
		var room := span.y - span.x
		if room >= SPIN_ROOM:
			_spin_k = int(k)
			return _spin_k
		if room > longest and room > 1.0 + PIROUETTE_HOLD.x + TURN.x + TWIRL.y + 2.5:
			longest = room
			_spin_k = int(k)
	return _spin_k


func _pose_page(k: int, amount: float, t: float) -> void:
	_page.visible = k >= 0 and amount > 0.001
	if not _page.visible:
		return
	if k != _page_seen:
		_page_seen = k
		var cards: Array = _plan.pay.get("cards", [])
		_page_canvas.card = cards[k] if k < cards.size() else {}
		CardFaces.redraw(_page_vp)
	var c := _plan.cam_base.basis
	var yaw := -deg_to_rad(6.0) + sin(t * 0.45 + 2.0) * deg_to_rad(2.8) + sin(t * 0.19 + 0.7) * deg_to_rad(1.4)
	var tilt := sin(t * 0.33 + 1.1) * deg_to_rad(2.0)
	var b := Basis(c.y, yaw) * Basis(c.x, tilt) * Basis(c.z, sin(t * 0.27) * deg_to_rad(0.8)) * c
	var off := Vector3(PAGE.x + (1.0 - amount) * 0.22, PAGE.y + sin(t * 0.8 + 0.4) * 0.0012,
		-PRESENT_DIST - 0.004)
	_page.transform = Transform3D(b, _plan.cam_base * off)
