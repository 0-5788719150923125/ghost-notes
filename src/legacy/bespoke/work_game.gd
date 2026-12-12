extends WorkMember
class_name WorkGame

## WorkGame - a game played on a set (next/tabletop.md): the map, the paper figures, the dice and the pictures held up, drawn from
## a session's events; a member of a format's work ([Work], [WorkMember]), made and joined by the member that holds the session
## (the table's), handed it, its folder, its seed and the [Format] it is shown in. A pure function of show time and when each
## event was reached (`game.json`, [method schedule]): a render, a scrub and a live reading all see the same set.
##
## What it reads is the work's own (its root, its things and their meshes, the eye, the seed), what its members answer (which
## event a reading's action names, [method Work.event_of]; the beat it begins, [method Work.beat_of]: the `intro` beat opens the
## show; whether the set is on a stage, [method Work.on_stage]; a breath, [method Work.breathe]) and of the format its feed's
## cameras, the frame it is shown in (the `aspect` question, [constant Format.QUESTIONS]) and how its Environment tunes a flame
## ([method SetFlames.heed]), never a format's part.
##
## A die rises from where its person keeps their dice, is shaken in the hand, then goes where the record has it ([DiceBake]: real
## bodies thrown from where they sit, the same record for live and render); it lies until the next throw or a while passes, and
## goes home. Its printing is turned once so the number rolled is on the face it lands on ([method Dice.turn_for]).
##
## The shot goes to the dice ([method shot_at]): a die is too small to read from across a table, so as they land the camera eases
## in, and eases back after the words go on. Never fast.
##
## A figure is a painted card in a base, leaned back a little so it reads from above; when it falls it lies flat on its back,
## painting up. A move is a hop, by [Hands].
##
## The record is made when the set first stands on the stage: named by everything it depends on and kept, so a note opened again
## costs nothing. A preview draws no dice.
##
## ON A MODEL'S BOARD ([GameDiorama], the episode's `diorama.json`) the board is the map: it stands in the table's middle, a
## figure modeled for the night (`minis.json`) stands on its ground on a base, faces where it goes and WALKS there ([constant
## WALK]), and a figure with no model is its paper card. A page of the night's book (a `picture` event) covers the frame while its
## words go on, until the next page or the table wants the eye back ([method _tick_pages]): a STICKER PAGE drawn by the night's
## [StickerBook] (a set with its cast stuck on it, the camera moving across it from page to page), or a whole painted page
## (`page_K.png`), pushed in slowly, in a session told that way.
##
## THE OPENING FALLS FROM THE TABLE'S HEAD ONTO THE PARTY ([method opening_end]): from high over the whole table it swings round
## and comes down to a low angle on the figures standing on the board, in focus, landing [constant OPENING_SEES] past the show's
## first words, before any page or other camera may take the view; a board with no figures is pushed in on from the head.
##
## THE CAMERA IS A LIST ([Cameras], the feed's `cameras`, every sort of the format's where it names none): each sort wants moments
## of the session - the dice as they land, a march as figures walk, whoever's turn it is from their seat, long narration round the
## model - and the one highest in the list has a moment two want; every change is eased, round the table rather than across it
## ([method _shot]). A pure function of show time, as the rest.
##
## Test: tests/legacy/bespoke/table_game_check.gd, tests/legacy/bespoke/sticker_book_check.gd.

## A roll's moments (seconds): rising from where dice are kept, shaken in the air; how long it lies before going home if nothing
## else is thrown, and how long going home takes.
const RISE := 0.28
const SHAKE := 0.42
const LIES := 9.0
const HOME_TAKES := 0.6
## Their hand, shaking (meters, a second): a small quick round.
const SHAKE_REACH := 0.012
const SHAKE_RATE := 6.5
## How much rattling is heard in a shake.
const RATTLE_RATE := 11.0
const RATTLE_HARD := 0.28
## The shot: the most dice it goes to, how far from them it stands (meters), how long before they stop it begins (from their
## rest), how long it eases in, holds on after, and eases out. How far from the camera's own place it comes is the dice camera's
## own (its `reach`, [constant Cameras.REGISTRY]).
const SHOT_DICE := 4
const SHOT_LEADS := 0.55
const SHOT_IN := 1.5
const SHOT_HOLDS := 1.6
const SHOT_OUT := 3.0
## A dice camera that arrives all the way is there this long before they stop (seconds).
const SHOT_ARRIVES := 0.3
## The farthest the eye goes toward a throw's dice (meters), where its camera arrives only part of the way: from far off it goes
## part of that.
const DICE_TRAVEL := 1.4
## A figure's hop, at least and by how far it goes (seconds), and how high (a share of how far, at least and most in meters). A
## place from above, and a removal: seconds. A fall, then its give.
const HOP_LEAST := 0.42
const HOP_RATE := 0.1
const HOP_HIGH := Vector2(0.018, 0.05)
const PLACE_TAKES := 0.5
const FALL_TAKES := 0.34
## How far back a card leans as it stands, so a viewer above reads it (degrees).
const LEAN_BACK := 24.0
## The picture held up: in front of the lens by this far (meters), this big (meters), how long it takes to come up and how long it
## lasts.
const HOLD_FAR := 0.42
const HOLD_SIZE := Vector2(0.27, 0.18)
## How far ahead of the figures a march looks (meters), in a landscape frame: room for where they are going.
const MARCH_LEAD := 0.08
## The most of the frame's width a picture held up takes: it is held farther off in a frame too narrow for it.
const HOLD_ACROSS := 0.86
const REVEAL_TAKES := 0.8
const REVEAL_LASTS := 9.0
## A map going down, a share of the show's time, and how far off it comes from.
const MAP_TAKES := 1.1
const MAP_FROM := 0.7
## How high what lies on a table lies (meters), a map over it.
const MAP_Y := 0.0012
const BASE_R := 0.46
const BASE_H := 0.0035
## A figure walking on a model's board: how fast (meters a second), the shortest and longest a walk takes (seconds), its step's
## bob (meters) and rate (steps a second). A modeled figure's base: its radius and height (meters).
const WALK := 0.045
const WALK_LEAST := 1.4
const WALK_MOST := 10.0
const BOB := 0.0018
const STEPS := 2.6
const MINI_BASE := Vector2(0.0125, 0.0035)
## A page of the night's book: how far in front of the lens it hangs (meters), how long it takes to come and go, the least it
## stays before the table may take the eye back, and how far in it is pushed (a share).
const PAGE_FAR := 0.25
const PAGE_FADE := 0.9
const PAGE_LEAST := 4.5
## The opening: once the show opens (its `begin`), how long it goes on before a page or any other camera may take the view, the
## least it lasts from the show's start, so the fall is never hurried, and how much of it the camera is settled and still at its
## end (seconds).
const OPENING_SEES := 1.5
const OPENING_LEAST := 5.0
const OPENING_STILL := 0.6
## Where it lands on the party: how high over the board the eye comes to rest and how far back from the figures' middle (meters),
## how far round them it swings as it falls (degrees from the head's bearing), its lens and its miniature there.
const OPENING_LOW := 0.045
const OPENING_BACK := 0.28
const OPENING_SWING := 30.0
const OPENING_LENS := 32.0
const OPENING_MINI := 0.35
## How near figures stand to be the group the opening lands on (meters); the bearings it tries round them (in steps of
## OPENING_SWING from the head's, nearest first), and how much higher it tries each round of them, until one sees them all.
const OPENING_GROUP := 0.12
const OPENING_BEARINGS := [1, -1, 2, -2, 0, 3, -3, 4, -4, 6]
const OPENING_LIFTS := [0.0, 0.03, 0.07, 0.12]
## On a board with no figures, how far in the head's camera is pushed (a share of the way to what it looks at) - at least
## OPENING_PUSH, and in a frame taller than the table is dressed for as far as it takes for the frame's bottom to fall on the
## board, OPENING_MARGIN (meters) of table in front of it, at most OPENING_PUSH_MOST ([method _opening_push]).
const OPENING_PUSH := 0.12
const OPENING_PUSH_MOST := 0.6
const OPENING_MARGIN := 0.08
## The longest a page is pushed in over (seconds): a page whose end is not placed yet is pushed as one held this long.
const PAGE_HOLD := 45.0
const PAGE_PUSH := 0.1
## How much of what a page loses off the frame's height comes off its bottom rather than evenly (0 even, 1 all of it).
const PAGE_TOP := 0.85
## The least a seat's camera looks down past the top of its frame (degrees): no shot round the table shows the room's horizon.
const BELOW_HORIZON := 4.0
## The table seen whole from its head, as a tilt-shift photograph of a model (0 sharp throughout, 1 the most) - the one camera
## that is not on the list ([constant Cameras.REGISTRY] `miniature`).
const HEAD_MINIATURE := 0.55
## A miniature's band in focus across the frame, either side of where the camera looks (a share of the frame's height, at none
## and at the most), and how far in front of the lens its sheet hangs (meters, short of a page).
const MINI_BAND := Vector2(0.24, 0.05)
const MINI_FAR := 0.1
const TILT_SHADER := preload("res://shaders/table_tilt.gdshader")
## A record's name changes when this does.
const BAKE_VERSION := 2
const BAKES_KEPT := 24
const PROBE_BAKES := "res://dist/game_bakes"
## Where records are kept; a test sets it, and a show that plays while its record is made waits for it.
static var bake_root := ""
static var live_in_tests := false
## What each person keeps at their place: one of each, as a set is.
const SET := [4, 6, 8, 10, 12, 20]

## The engine it is a member of (weak: the engine holds this as a member).
var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null
## The format it is shown in: its feed's cameras, and the frame it asks of it ([method _aspect]); null for none.
var format: Format = null
var game := {}
## An episode's folder: its pictures are here, by their steps' names.
var dir := ""
var seed_value := 0

var root: Node3D
var _maps: Array = []         # a map -> {node, rect, event, mat}
var _figures: Array = []      # one life of a figure on the table -> {node, card, spans..}
var _reveals: Array = []      # {node, event}
var _rolls: Array = []        # {event, nodes, ...} in order
var _times := {}              # an event's id -> when it happens, seconds of show time
var _record := {}             # an event's id -> {dur, dice, hits, against}
var _record_path := ""
var _pid := -1
var _baking := false
var _failed := false
var _shots: Array = []        # {t0, t1, at} in order
var _cam: Transform3D
var _fov := 40.0
var _top := "wood"
var _pictures := {}           # a picture's file -> its texture, once loaded
var _homes: Array = []        # each person's own dice, lying at their place: {node, who, shape}
var _diorama: GameDiorama = null
var _models := {}            # each place and figure modeled, by name -> its [PropRig]
var _flames := SetFlames.new()
var _minis := {}              # the night's modeled figures: {figures: name -> thing, materials}
var _pages: Array = []        # {node, mat, event, size}
var _claims: Array = []       # what each camera wants: {sort, rank, t0, t1, ...} ([method _plan_cameras])
var _tilt: MeshInstance3D = null
var _shot_t := NAN
var _shot_cache: Shot = null
var _opened := INF             # when the show opened (its `begin`), seconds of show time
var _push := OPENING_PUSH      # how far in the opening pushes ([method _opening_push]), as the cameras were last planned
var _landing: Shot = null      # where the opening lands ([method _opening_landing]), as the cameras were last planned
var _book: StickerBook = null  # the night's book as a sticker book, where its pages are stuck on sets ([StickerBook])
var _speech := Speech.new()     # who says what when, from the words heard ([method hear]): what the book's pages cover and mouth
var _sheet: MeshInstance3D = null
var _sheet_mat: StandardMaterial3D = null
# what a frame poses, typed, built beside the rows above as they are made: the maps, the figures' lives, the pictures held up, the
# throws, the sets at each place, the pages (their moments worked out again as a schedule comes), the book's pages shown in
# order, and each camera's moments
var _map_views: Array[MapView] = []
var _figure_views: Array[FigureView] = []
var _reveal_views: Array[RevealView] = []
var _roll_views: Array[RollView] = []
var _home_views: Array[HomeView] = []
var _page_views: Array[PageView] = []
var _pages_stale := true
var _book_shown: Array[PageView] = []
var _claim_views: Array[Claim] = []
var _shown_order := func(a: PageView, b: PageView) -> bool: return a.at < b.at


## What it does in the work ([WorkMember]): stood once what is built stands, told the reading's schedule before the acts are
## placed, steps each frame, and is let go with the set.
func work_build_first(_sound: Dictionary) -> void:
	stand()


func work_before_scheduling(sched: Array) -> void:
	schedule(sched)


func work_tick(t: float, solver: bool) -> void:
	if not solver:
		tick(t)


func work_clear() -> void:
	clear()


## A game on work [param w] (not joined: the member that holds the session joins it), its session [param game_data], the folder
## its pictures are in, its seed and the format [param shown_in] it is shown in.
func _init(w: Work, game_data: Dictionary, folder: String, seed_of: int, shown_in: Format) -> void:
	work = w
	format = shown_in
	game = game_data
	dir = folder
	seed_value = seed_of


# --- standing it up -------------------------------------------------------------------------------------------------------------

func stand() -> void:
	root = Node3D.new()
	root.name = "Game"
	work.set_root.add_child(root)
	_cam = work.eye
	_fov = float(work.eye_fov)
	_stand_board()
	_stand_maps()
	_stand_figures()
	_stand_reveals()
	_stand_pages()
	_pages_stale = true
	_stand_rolls()
	_stand_homes()
	_stand_tilt()
	_light_models()
	# ...the cameras planned before any mark is placed: a live reading places a stretch's marks only as its words come, and
	# until the first, the long talk before it is already a camera's
	_plan_cameras()


## The model's board and the night's figures, where the episode has them: built here, on the worker that builds the table.
func _stand_board() -> void:
	if (game.get("board", {}) as Dictionary).is_empty() or dir.is_empty():
		return
	var d: Variant = _read_json("diorama.json")
	if d is Dictionary:
		_diorama = GameDiorama.new(d, seed_value)
		root.add_child(_diorama.build(Callable(work, "breathe")))
	var m: Variant = _read_json("minis.json")
	if m is Dictionary and (m as Dictionary).get("figures") is Dictionary:
		_minis = m


## The flames of the models on the table - the board's places, the night's figures - lit as any set's are ([SetFlames]), beside
## the table's own candles.
func _light_models() -> void:
	if _diorama != null:
		for name: Variant in _diorama.places:
			_models[String(name)] = (_diorama.places[name] as Dictionary)["rig"]
	var burning: Array = []
	for name: String in _models:
		SetFlames.add(burning, name, (_models[name] as PropRig).built)
	_flames.build(burning, root, seed_value, "game", Flame.LAYERS - 1)
	_flames.ease()


func _read_json(file: String) -> Variant:
	var path := dir.path_join(file)
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if FileAccess.file_exists(path) else null


func _stand_maps() -> void:
	var list: Array = game.get("maps", [])
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) != "map":
			continue
		var pic := int(d.get("pic", 0))
		var m: Dictionary = list[pic - 1] if pic >= 1 and pic <= list.size() else {}
		if m.is_empty():
			continue
		var rect := GameBoard.rect_of(m)
		var quad := PlaneMesh.new()
		quad.size = rect.size
		var node := MeshInstance3D.new()
		node.mesh = quad
		node.material_override = _map_material(m, pic)
		node.visible = false
		root.add_child(node)
		_maps.append({"node": node, "rect": rect, "event": int(d["id"])})
		var mv := MapView.new()
		mv.node = node
		mv.rect = rect
		mv.event = int(d["id"])
		_map_views.append(mv)


func _map_material(m: Dictionary, pic: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/game_map.gdshader")
	var tex := _picture("map_%d.png" % pic)
	if tex != null:
		mat.set_shader_parameter("painting", tex)
		mat.set_shader_parameter("painted", true)
	var size: Array = m.get("size", [20, 14])
	mat.set_shader_parameter("squares", Vector2(float(size[0]), float(size[1])))
	mat.set_shader_parameter("grid", bool(m.get("grid", true)))
	return mat


## Every life of a figure: placed on a map, moved, fallen, stood up, taken off, or swept off as its map goes. One node each,
## whatever else happens on the table.
func _stand_figures() -> void:
	var maps: Array = game.get("maps", [])
	var map: Dictionary = game.get("board", {}) if game.get("board") is Dictionary else {}
	var alive := {}
	var map_ids: Array = []
	for d: Dictionary in game.get("events", []):
		var what := String(d.get("kind", ""))
		var name := String(d.get("figure", ""))
		match what:
			"map":
				for k: Variant in alive:
					((alive[k] as Dictionary)["ends"] as Array).append({"id": int(d["id"]), "how": "map"})
				alive.clear()
				var pic := int(d.get("pic", 0))
				map = maps[pic - 1] if pic >= 1 and pic <= maps.size() else {}
				map_ids.append(int(d["id"]))
			"place":
				if map.is_empty():
					continue
				var life := {"name": name, "pic": int(d.get("pic", 0)), "owner": String(d.get("owner", "")), "map": map,
					"from": d["at"], "placed": int(d["id"]), "steps": [], "ends": [], "node": null}
				life["node"] = _figure_node(life)
				_figures.append(life)
				alive[name] = life
			"move":
				if alive.has(name):
					((alive[name] as Dictionary)["steps"] as Array).append({"id": int(d["id"]), "kind": "move",
						"to": d.get("to", [0, 0])})
			"fall", "rise":
				if alive.has(name):
					((alive[name] as Dictionary)["steps"] as Array).append({"id": int(d["id"]), "kind": what})
			"remove":
				if alive.has(name):
					((alive[name] as Dictionary)["ends"] as Array).append({"id": int(d["id"]), "how": "remove"})
					alive.erase(name)
	for life: Variant in _figures:
		_figure_views.append(_figure_view(life))


## A figure's life as a frame poses it ([FigureView]): its nodes, when it is placed and ends, where it stands and each step.
func _figure_view(life: Dictionary) -> FigureView:
	var map: Dictionary = life["map"]
	var fv := FigureView.new()
	fv.node = life["node"]
	fv.pivot = life["pivot"]
	fv.mini = bool(life.get("mini", false))
	fv.name = String(life["name"])
	fv.placed = int(life["placed"])
	for e: Variant in life["ends"]:
		fv.ends.append(int((e as Dictionary)["id"]))
	fv.model = bool(map.get("model", false))
	fv.from2 = GameBoard.at_map(map, life["from"])
	fv.cell = GameBoard.cell_of(map)
	for step: Dictionary in life["steps"]:
		var sv := StepView.new()
		sv.id = int(step["id"])
		match String(step["kind"]):
			"move":
				sv.kind = StepView.MOVE
				sv.to2 = GameBoard.at_map(map, step["to"])
			"fall":
				sv.kind = StepView.FALL
			"rise":
				sv.kind = StepView.RISE
		fv.steps.append(sv)
	return fv


## A figure's nodes: a low base, and the painted card held in it, its pivot where it stands in its base - or, where the night's
## figures were modeled, its model on a round base, painted as a wargamer paints one: black, its rim in its player's color.
func _figure_node(life: Dictionary) -> Node3D:
	var figs: Dictionary = _minis.get("figures", {}) if _minis.get("figures") is Dictionary else {}
	if figs.get(String(life["name"])) is Dictionary:
		var made := _mini_node(life, figs[String(life["name"])])
		if made != null:
			return made
	var w := GameBoard.figure_width(life["map"])
	var tall := w * GameBoard.FIGURE_TALL
	var node := Node3D.new()
	node.visible = false
	root.add_child(node)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = w * BASE_R
	disc.bottom_radius = w * BASE_R * 1.08
	disc.height = BASE_H
	disc.radial_segments = 20
	base.mesh = disc
	base.position = Vector3(0.0, BASE_H * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = _owner_color(String(life["owner"]))
	mat.roughness = 0.5
	base.material_override = mat
	node.add_child(base)
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, BASE_H, 0.0)
	node.add_child(pivot)
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(w, tall)
	card.mesh = quad
	card.position = Vector3(0.0, tall * 0.5, 0.0)
	var face := StandardMaterial3D.new()
	face.cull_mode = BaseMaterial3D.CULL_DISABLED
	face.roughness = 0.8
	var tex := _picture("figure_%d.png" % int(life["pic"]))
	if tex != null:
		face.albedo_texture = tex
	else:
		face.albedo_color = _owner_color(String(life["owner"])).lightened(0.3)
	card.material_override = face
	pivot.add_child(card)
	life["pivot"] = pivot
	return node


func _mini_node(life: Dictionary, raw: Dictionary) -> Node3D:
	var thing := raw.duplicate(true)
	thing["name"] = String(life["name"])
	var safe := Props.sanitize({"things": [thing], "materials": _minis.get("materials", {})}, [])
	if (safe["things"] as Array).is_empty():
		return null
	var built := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed_value, String(life["name"]), "mini"]))
	# (its rig: what brings its own lights on, [PropRig])
	_models[String(life["name"])] = PropRig.new(built)
	var node := Node3D.new()
	node.visible = false
	root.add_child(node)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = MINI_BASE.x * 0.94
	disc.bottom_radius = MINI_BASE.x
	disc.height = MINI_BASE.y
	disc.radial_segments = 24
	base.mesh = disc
	base.position = Vector3(0.0, MINI_BASE.y * 0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.055, 0.05)
	mat.roughness = 0.6
	base.material_override = mat
	node.add_child(base)
	if not String(life["owner"]).is_empty():
		var rim := MeshInstance3D.new()
		var ring := TorusMesh.new()
		ring.inner_radius = MINI_BASE.x * 0.9
		ring.outer_radius = MINI_BASE.x * 1.02
		ring.rings = 24
		rim.mesh = ring
		rim.scale = Vector3(1.0, 0.25, 1.0)
		rim.position = Vector3(0.0, MINI_BASE.y * 0.85, 0.0)
		var rm := StandardMaterial3D.new()
		rm.albedo_color = _owner_color(String(life["owner"]))
		rim.material_override = rm
		node.add_child(rim)
	var pivot := Node3D.new()
	pivot.position = Vector3(0.0, MINI_BASE.y, 0.0)
	node.add_child(pivot)
	pivot.add_child(built["node"])
	life["pivot"] = pivot
	life["mini"] = true
	return node


func _owner_color(owner: String) -> Color:
	var set: Dictionary = (game.get("dice", {}) as Dictionary).get(owner, {})
	return Color.from_string(String(set.get("color", "")), Color(0.22, 0.2, 0.2))


func _stand_reveals() -> void:
	var list: Array = game.get("reveals", [])
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) != "reveal":
			continue
		var pic := int(d.get("pic", 0))
		if pic < 1 or pic > list.size():
			continue
		var quad := QuadMesh.new()
		quad.size = HOLD_SIZE
		var node := MeshInstance3D.new()
		node.mesh = quad
		var face := StandardMaterial3D.new()
		face.cull_mode = BaseMaterial3D.CULL_DISABLED
		face.roughness = 0.75
		var tex := _picture("reveal_%d.png" % pic)
		if tex != null:
			face.albedo_texture = tex
			# A picture in the hand stands out of the table's dim light: it faces the lens, lit from over the table
			face.emission_enabled = true
			face.emission_texture = tex
			face.emission_energy_multiplier = 0.55
		else:
			face.albedo_color = Color(0.82, 0.78, 0.66)
		node.material_override = face
		node.visible = false
		root.add_child(node)
		_reveals.append({"node": node, "event": int(d["id"])})
		var rv := RevealView.new()
		rv.node = node
		rv.event = int(d["id"])
		_reveal_views.append(rv)


## Every throw's dice, made once, its nodes hidden until wanted: its printing and its body's own material from whose they are.
func _stand_rolls() -> void:
	var sets: Dictionary = game.get("dice", {})
	var seats: Dictionary = game.get("seats", {})
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) != "roll":
			continue
		var who := String(d.get("who", ""))
		var set: Dictionary = sets.get(who, {})
		var nodes: Array = []
		for th: Dictionary in d.get("thrown", []):
			var shape := int(th["shape"])
			var labels := Dice.labels_of(shape, int(th.get("sides", shape)), th.get("labels", PackedStringArray()))
			var n := MeshInstance3D.new()
			n.mesh = Dice.mesh_of(shape, labels)
			_paint_die(n, set)
			n.scale = Vector3.ONE * float(set.get("size", 1.0))
			n.visible = false
			root.add_child(n)
			nodes.append({"node": n, "shape": shape, "face": int(th["face"])})
		var seat := float(seats.get(who, 0.0))
		var home := GameBoard.at_seat(seat, GameBoard.HOME)
		_rolls.append({"event": d, "id": int(d["id"]), "nodes": nodes, "home": Vector3(home.x, 0.03, home.y),
			"hidden": bool(d.get("hidden", false)), "scale": float(set.get("size", 1.0))})
		var rv := RollView.new()
		rv.id = int(d["id"])
		rv.home = Vector3(home.x, 0.03, home.y)
		rv.scale = float(set.get("size", 1.0))
		for nd: Variant in nodes:
			var dv := DieView.new()
			dv.node = (nd as Dictionary)["node"]
			dv.home_key = "%s %d" % [who, int((nd as Dictionary)["shape"])]
			rv.dice.append(dv)
		_roll_views.append(rv)


## Where each person keeps their dice: a set lying at their place, which is where a throw is seen to begin. A die in the air is
## not lying there too ([method _tick_homes]).
func _stand_homes() -> void:
	var sets: Dictionary = game.get("dice", {})
	var seats: Dictionary = game.get("seats", {})
	for who: Variant in game.get("people", []):
		var set: Dictionary = sets.get(String(who), {})
		var home := GameBoard.at_seat(float(seats.get(String(who), 0.0)), GameBoard.HOME)
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([seed_value, "game-home", String(who)])
		for k in SET.size():
			var shape := int(SET[k])
			var n := MeshInstance3D.new()
			n.mesh = Dice.mesh_of(shape, Dice.labels_of(shape, shape))
			_paint_die(n, set)
			var scale_of := float(set.get("size", 1.0))
			var lying := _lying_on(shape, rng.randi_range(0, shape - 1))
			var at := home + Vector2((float(k) - 2.5) * 0.024 * scale_of, rng.randf_range(-0.012, 0.012))
			var b := Basis(Vector3.UP, rng.randf() * TAU) * lying
			n.transform = Transform3D(b * Basis.from_scale(Vector3.ONE * scale_of),
				Vector3(at.x, _lift_of(shape) * scale_of + MAP_Y, at.y))
			root.add_child(n)
			_homes.append({"node": n, "who": String(who), "shape": shape})
			var hv := HomeView.new()
			hv.node = n
			hv.key = "%s %d" % [String(who), shape]
			_home_views.append(hv)


## A body's turn for lying on its face [param face]: that face down.
static func _lying_on(shape: int, face: int) -> Basis:
	var n: Vector3 = ((Dice.solid(shape)["faces"] as Array)[face] as Dictionary)["normal"]
	return Basis(Quaternion(n, Vector3.DOWN))


## How far a die's middle stands from the table, lying on a face.
static func _lift_of(shape: int) -> float:
	return (((Dice.solid(shape)["faces"] as Array)[0] as Dictionary)["center"] as Vector3).length() * Dice.radius_of(shape)


func _tick_homes(t: float) -> void:
	var out := {}
	for r in _roll_views:
		var at := _when(r.id)
		if at > t or t > r.gone:
			continue
		for nd in r.dice:
			out[nd.home_key] = true
	for h in _home_views:
		h.node.visible = not out.has(h.key)


func _paint_die(n: MeshInstance3D, set: Dictionary) -> void:
	var material: Dictionary = Dice.MATERIALS.get(String(set.get("material", "plastic")), Dice.MATERIALS["plastic"])
	var body := StandardMaterial3D.new()
	var color := Color.from_string(String(set.get("color", "")), Color(0.5, 0.14, 0.14))
	body.albedo_color = color
	body.metallic = float(material["metal"])
	body.roughness = float(material["rough"])
	if String(set.get("material", "")) == "glass":
		body.albedo_color = Color(color, 0.68)
		body.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	n.set_surface_override_material(0, body)
	if n.mesh.get_surface_count() > 1:
		var ink := StandardMaterial3D.new()
		ink.albedo_color = Color.from_string(String(set.get("ink", "")), Color(0.95, 0.92, 0.82))
		ink.roughness = 0.5
		ink.cull_mode = BaseMaterial3D.CULL_DISABLED
		n.set_surface_override_material(1, ink)


## A painted picture, or null where there is none yet: read once ([method Image.load_from_file], as the table's other pictures
## are).
func _picture(file: String) -> ImageTexture:
	var path := dir.path_join(file)
	if _pictures.has(path):
		return _pictures[path]
	var tex: ImageTexture = null
	if not dir.is_empty() and FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			tex = ImageTexture.create_from_image(img)
	_pictures[path] = tex
	return tex


func clear() -> void:
	if _pid > 0 and Subprocess.alive(_pid):
		Subprocess.stop(_pid)
	_pid = -1
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null


# --- when -----------------------------------------------------------------------------------------------------------------------

## When each event was reached: the placed marks of the reading ([method ReadingFollower.place]), each naming an event of the
## session as the work's members say ([method Work.event_of]); the opening, the first that begins the `intro` beat ([method
## Work.beat_of]). Asked again every sentence of a live reading: nothing here is decided by when it asks.
func schedule(sched: Array) -> void:
	var times := {}
	var opened := INF
	var whole := false
	var opens := false
	for e: Variant in sched:
		var a: Dictionary = e["a"]
		var id: Variant = work.event_of(a) if work != null else null
		if id != null:
			times[int(id)] = float(e["t0"])
			continue
		whole = true
		if work != null and work.beat_of(a) == "intro":
			opens = true
			opened = minf(opened, float(e["t0"]))
	# ...a schedule of the session's events alone ([method schedule_again]) keeps the opening it had; one whose opening the voice
	# has not reached yet holds the table until it does; one with no opening at all holds nothing
	if whole:
		_opened = opened if opens else -INF
	_scheduled(times)


## The events reached at [param times] (an event's id -> seconds of show time) taken again, the opening kept as it was.
func schedule_again(times: Dictionary) -> void:
	_scheduled(times)


## When each event was reached, [param times]: the shots at the dice and the cameras planned from it.
func _scheduled(times: Dictionary) -> void:
	_times = times
	_shots = []
	# ...when each page goes is worked out again from the marks placed now: a page cached before the next one was placed never
	# went
	_pages_stale = true
	if _record.is_empty():
		_plan_cameras()
		return
	for r: Variant in _rolls:
		var id := int((r as Dictionary)["id"])
		if bool((r as Dictionary)["hidden"]) or ((r as Dictionary)["nodes"] as Array).size() > SHOT_DICE or not _times.has(id) \
			or not _record.has(id):
			continue
		var rec: Dictionary = _record[id]
		var thrown := float(_times[id]) + RISE + SHAKE
		var at := Vector3.ZERO
		var dice: Array = rec["dice"]
		for d: Variant in dice:
			var k: PackedFloat32Array = (d as Dictionary)["keys"]
			if k.size() >= 8:
				at += Vector3(k[k.size() - 7], k[k.size() - 6], k[k.size() - 5])
		if dice.is_empty():
			continue
		at /= float(dice.size())
		_shots.append({"t0": thrown + float(rec["dur"]) - SHOT_LEADS, "t1": thrown + float(rec["dur"]) + SHOT_HOLDS, "at": at,
			"who": String(((r as Dictionary)["event"] as Dictionary).get("who", "")),
			"thrown": thrown})
	_plan_cameras()


func _when(id: int) -> float:
	return float(_times.get(id, INF))


# --- the record -----------------------------------------------------------------------------------------------------------------

## Whether a show has to wait: the first time a table stands with a session on it the record is made ([DiceBake]); a show waits,
## as for the bricks, only until it lands (seconds).
func behind(_t: float) -> bool:
	if _rolls.is_empty() or not _record.is_empty():
		return false
	_begin_record()
	if _sync():
		wait_whole()
		return false
	_land_record()
	return _record.is_empty() and not _failed


## The show held for the record ([method behind]).
func work_behind(t: float) -> bool:
	return behind(t)


## A render waits whole, and so does whatever stands a table on no stage: as [method WorkAssembly._sync].
func _sync() -> bool:
	if live_in_tests:
		return false
	return work == null or not work.on_stage() or ShowFeed.render_waits()


func ready_to(t: float) -> float:
	return INF if not _record.is_empty() or _rolls.is_empty() else t


## A render waits whole: it never plays what has not landed.
func wait_whole() -> void:
	_begin_record()
	while _record.is_empty() and not _failed:
		_land_record()
		if not _record.is_empty() or _pid <= 0 or not Subprocess.alive(_pid):
			break
		OS.delay_msec(50)
	_land_record()


func _begin_record() -> void:
	if _baking or _failed or not _record.is_empty():
		return
	_baking = true
	var root_dir := bake_root if not bake_root.is_empty() else ("user://game_bakes" if not AgentJobs.read_only() else PROBE_BAKES)
	root_dir = ProjectSettings.globalize_path(root_dir)
	DirAccess.make_dir_recursive_absolute(root_dir)
	var solids := _solids()
	var req := GameBoard.bake_request(game, solids, seed_value, "")
	var key := hash([BAKE_VERSION, str(req["rolls"]), req["seed"], solids.size(), _faces_key(solids)])
	_record_path = root_dir.path_join("%016x.bin" % key)
	if FileAccess.file_exists(_record_path):
		_read_record()
		return
	req["out"] = _record_path
	var req_path := _record_path.trim_suffix(".bin") + ".request"
	if not Files.write_bytes(req_path, var_to_bytes(req)).is_empty():
		_failed = true
		return
	var args: PackedStringArray = Subprocess.own_log("dice_bake") + WorkAssembly._project_args() \
		+ PackedStringArray(["--headless", "--fixed-fps", str(DiceBake.TICKS), "--script",
			"res://src/legacy/bespoke/dice_bake.gd", "--",
		req_path])
	_pid = Subprocess.start(OS.get_executable_path(), args, "dice")
	if _pid <= 0:
		push_warning("game: the dice could not be thrown")
		_failed = true


static func _faces_key(solids: Array) -> int:
	var n := 0
	for s: Variant in solids:
		n = hash([n, ((s as Dictionary)["faces"] as PackedVector3Array).size(),
			((s as Dictionary)["faces"] as PackedVector3Array)[0]
			if not ((s as Dictionary)["faces"] as PackedVector3Array).is_empty() else Vector3.ZERO])
	return n


## What dice bounce off: everything stood on this table, as the table has it ([method Work._mesh_of]).
func _solids() -> Array:
	var out: Array = [GameDiorama.solid()] if _diorama != null else []
	for ti in work.things.size():
		var tm: TriangleMesh = work._mesh_of(ti)
		if tm != null:
			var faces := tm.get_faces()
			for i in faces.size():
				faces[i] = faces[i] / Work.RAY_SCALE
			out.append({"faces": faces})
	return out


func _land_record() -> void:
	if not _record.is_empty() or _record_path.is_empty():
		return
	if FileAccess.file_exists(_record_path):
		_read_record()
	elif _pid > 0 and not Subprocess.alive(_pid):
		push_warning("game: the dice were thrown and nothing was written")
		_failed = true


func _read_record() -> void:
	var f := FileAccess.open(_record_path, FileAccess.READ)
	if f == null:
		_failed = true
		return
	var got: Variant = bytes_to_var(f.get_buffer(f.get_length()))
	f.close()
	if not (got is Dictionary) or not ((got as Dictionary).get("rolls") is Dictionary):
		_failed = true
		return
	_record = (got as Dictionary)["rolls"]
	# ...each die's printing, turned so the number rolled is on the face it came to rest on
	for i in _rolls.size():
		var rd: Dictionary = _rolls[i]
		var rv: RollView = _roll_views[i]
		var rec: Dictionary = _record.get(int(rd["id"]), {})
		var dice: Array = rec.get("dice", [])
		var nodes: Array = rd["nodes"]
		rv.dur = float(rec.get("dur", 2.0))
		rv.rec_keys = []
		for d: Variant in dice:
			rv.rec_keys.append((d as Dictionary)["keys"])
		for k in mini(dice.size(), nodes.size()):
			var nd: Dictionary = nodes[k]
			nd["turn"] = Dice.turn_for(int(nd["shape"]), int(nd["face"]), int((dice[k] as Dictionary)["face"]))
			nd["keys"] = (dice[k] as Dictionary)["keys"]
			rv.dice[k].turn = nd["turn"]
			rv.dice[k].keys = nd["keys"]
	var times := _times
	schedule_again(times)


# --- posing ---------------------------------------------------------------------------------------------------------------------

## The words heard so far, `[{text, t0, t1, speaker}]`, and their phones, `[{p, t0, t1}]`, on a clock [param offset] behind the
## show's: who says what when, for the book's pages ([StickerBook]). Only what is new is read ([method Speech.take]).
func hear(words: Array, phones: Array, offset := 0.0) -> void:
	_speech.take(words, phones)
	if _book != null:
		_book.heard_offset = offset
		_book.heard(words, phones)


func tick(t: float) -> void:
	if root == null:
		return
	if not _rolls.is_empty() and _record.is_empty():
		_land_record()
	_flames.heed(format)
	_flames.tick(t)
	_tick_maps(t)
	_tick_figures(t)
	_tick_reveals(t)
	_tick_pages(t)
	_tick_tilt(t)
	_tick_rolls(t)
	_tick_homes(t)


## The map down now: each its own span, sliding in over the last, which slides out.
func _tick_maps(t: float) -> void:
	var seen := -1
	for i in _map_views.size():
		if _when(_map_views[i].event) <= t:
			seen = i
	for i in _map_views.size():
		var m := _map_views[i]
		var n := m.node
		var at := _when(m.event)
		var mid := m.rect.get_center()
		var going := 0.0
		if i < _map_views.size() - 1 and i == seen - 1:
			going = clampf((t - _when(_map_views[i + 1].event)) / MAP_TAKES, 0.0, 1.0)
		var coming := clampf((t - at) / MAP_TAKES, 0.0, 1.0)
		n.visible = t >= at and i >= seen - 1 and going < 1.0
		if not n.visible:
			continue
		var off := (1.0 - Hands.smooth(coming)) * MAP_FROM - Hands.smooth(going) * MAP_FROM
		n.position = Vector3(mid.x, MAP_Y, mid.y + off * -1.0)


func _tick_figures(t: float) -> void:
	for life in _figure_views:
		var node := life.node
		var placed := _when(life.placed)
		var ended := _ended(life)
		node.visible = t >= placed and t < ended + PLACE_TAKES
		if not node.visible:
			continue
		var pose := _pose_of(life, t)
		var dropping := clampf((t - placed) / PLACE_TAKES, 0.0, 1.0)
		var up := (1.0 - Hands.smooth(dropping)) * 0.16
		var taken := clampf((t - ended) / PLACE_TAKES, 0.0, 1.0) if ended < INF else 0.0
		up += Hands.smooth(taken) * 0.3
		var fall := pose.fall
		var drop := fall * fall
		if life.mini:
			# ...a model stands up straight, faces where it goes, and a fall tips it onto its side
			node.position = pose.at + Vector3(0.0, up, 0.0)
			node.basis = Basis(Vector3.UP, pose.heading)
			life.pivot.basis = Basis(Vector3.FORWARD, lerpf(0.0, deg_to_rad(84.0), drop))
			continue
		node.position = pose.at + Vector3(0.0, up + MAP_Y * 1.5, 0.0)
		# ...A fall: backward onto its back, painting up, with one small bounce
		var lean := lerpf(deg_to_rad(LEAN_BACK), deg_to_rad(89.0), drop)
		if fall >= 1.0:
			lean = deg_to_rad(89.0)
		life.pivot.basis = Basis(Vector3.RIGHT, -lean)


func _ended(life: FigureView) -> float:
	var ended := INF
	for id in life.ends:
		ended = minf(ended, _when(id))
	return ended


## Where figure [param life] is at [param t] and how it stands - on a model's board its ground under it, walking each move at a
## walker's pace; on a laid map, hopping.
func _pose_of(life: FigureView, t: float) -> FigurePose:
	var model := life.model
	var at := life.from2
	var place := Vector3(at.x, _ground(at), at.y)
	var from := place
	var fall := 0.0
	var heading := 0.0
	var walking := false
	for step in life.steps:
		var when := _when(step.id)
		if when > t:
			continue
		match step.kind:
			StepView.MOVE:
				var to2 := step.to2
				var to := Vector3(to2.x, _ground(to2), to2.y)
				var far := Vector2(place.x, place.z).distance_to(to2)
				if far > 0.001:
					heading = atan2(to.x - place.x, to.z - place.z)
				var done := false
				if model:
					var takes := _walk_takes(far)
					var u := clampf((t - when) / takes, 0.0, 1.0)
					var lin := Hands.smooth(u)
					var p := Vector2(place.x, place.z).lerp(to2, lin)
					from = Vector3(p.x, _ground(p) + absf(sin(u * takes * STEPS * PI)) * BOB, p.y)
					walking = u < 1.0
					done = u >= 1.0
				else:
					var takes := HOP_LEAST + HOP_RATE * sqrt(far / maxf(life.cell, 0.01))
					var hop := clampf((t - when) / takes, 0.0, 1.0)
					var lin := Hands.smooth(hop)
					from = place.lerp(to, lin)
					from.y = 4.0 * lin * (1.0 - lin) * clampf(far * 0.3, HOP_HIGH.x, HOP_HIGH.y)
					done = hop >= 1.0
				if done:
					place = to
					from = to
			StepView.FALL:
				fall = clampf((t - when) / FALL_TAKES, 0.0, 1.0)
			StepView.RISE:
				fall = 1.0 - clampf((t - when) / (FALL_TAKES * 1.6), 0.0, 1.0)
	var out := FigurePose.new()
	out.at = from
	out.heading = heading
	out.fall = fall
	out.walking = walking
	return out


## How long a walk of [param far] meters takes on a model's board.
static func _walk_takes(far: float) -> float:
	return clampf(far / WALK, WALK_LEAST, WALK_MOST)


## The ground's height at [param p] (meters, the table's): the model's where it stands, the table's elsewhere.
func _ground(p: Vector2) -> float:
	return _diorama.height_at(p.x, p.y) if _diorama != null else 0.0


func _tick_reveals(t: float) -> void:
	for d in _reveal_views:
		var node := d.node
		var at := _when(d.event)
		var going := at + REVEAL_LASTS
		# ...the next picture, or a new map, takes it away
		for o in _reveal_views:
			var when := _when(o.event)
			if when > at and when < going:
				going = when
		node.visible = t >= at and t < going + REVEAL_TAKES
		if not node.visible:
			continue
		var up := Hands.smooth(clampf((t - at) / REVEAL_TAKES, 0.0, 1.0))
		var down := Hands.smooth(clampf((t - going) / REVEAL_TAKES, 0.0, 1.0))
		var show := up * (1.0 - down)
		# ...held out at arm's length, or farther where the frame is too narrow for it (a portrait one): never wider than most of
		# it
		var far := maxf(HOLD_FAR, HOLD_SIZE.x / (HOLD_ACROSS * 2.0 * _lens(fov_at(t)).x))
		var held := _eye(t) * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -far))
		var lying := Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.03, -0.42))
		node.transform = lying.interpolate_with(held, show)


func _tick_rolls(t: float) -> void:
	for i in _roll_views.size():
		var r := _roll_views[i]
		var at := _when(r.id)
		var thrown := at + RISE + SHAKE
		var dur := r.dur
		# ...It goes home as the next throw begins, or once it has lain a while
		var gone := thrown + dur + LIES
		if i + 1 < _roll_views.size():
			gone = minf(gone, _when(_roll_views[i + 1].id))
		var shows := t >= at and t < gone + HOME_TAKES
		r.gone = gone + HOME_TAKES
		for k in r.dice.size():
			var nd := r.dice[k]
			var n := nd.node
			n.visible = shows
			if not shows:
				continue
			var turn := nd.turn
			var scale_of := Vector3.ONE * r.scale
			var xf: Transform3D
			var home := _home_of(r.home, k)
			if t < thrown:
				xf = _in_hand(t, at, home, r.rec_keys, k)
			else:
				var keys := nd.keys
				xf = _keyed(keys, t - thrown)
				if t >= gone:
					var lin := Hands.smooth(clampf((t - gone) / HOME_TAKES, 0.0, 1.0))
					var along := xf.origin.lerp(home.origin, lin)
					along.y += 4.0 * lin * (1.0 - lin) * 0.04
					xf = Transform3D(xf.basis.orthonormalized().slerp(home.basis, lin), along)
			n.transform = Transform3D(xf.basis.orthonormalized() * turn * Basis.from_scale(scale_of), xf.origin)


## Where this die lies when nobody is rolling it: a small row at its person's place.
func _home_of(home: Vector3, k: int) -> Transform3D:
	var along := Vector3(cos(float(k) * 2.4), 0.0, sin(float(k) * 2.4)) * 0.018 * sqrt(float(k))
	return Transform3D(Basis(Vector3(0.3, 1.0, 0.1).normalized(), float(k) * 1.7), home + along)


## Up out of where it lay and shaken: to where the record's first key begins, closed form.
func _in_hand(t: float, at: float, home: Transform3D, rec_keys: Array[PackedFloat32Array], k: int) -> Transform3D:
	var keys: PackedFloat32Array = rec_keys[k] if k < rec_keys.size() else PackedFloat32Array()
	var first := _keyed(keys, 0.0) if keys.size() >= 8 else home
	var rising := Hands.smooth(clampf((t - at) / RISE, 0.0, 1.0))
	var p := home.origin.lerp(first.origin, rising)
	var phase := (t - at) * SHAKE_RATE * TAU + float(k) * 1.3
	var shaking := clampf((t - at - RISE * 0.5) / (RISE * 0.5), 0.0, 1.0)
	p += Vector3(cos(phase), sin(phase * 1.3) * 0.5, sin(phase)) * SHAKE_REACH * shaking
	var b := Basis(Vector3(sin(phase * 0.4 + float(k)), 1.0, cos(phase * 0.3)).normalized(), phase * 0.7)
	return Transform3D(b.slerp(first.basis, Hands.smooth(clampf((t - at - RISE) / SHAKE, 0.0, 1.0))), p)


static func _keyed(keys: PackedFloat32Array, tau: float) -> Transform3D:
	var n := keys.size() / 8
	if n == 0:
		return Transform3D.IDENTITY
	if tau <= keys[0]:
		return _key_at(keys, 0)
	if tau >= keys[(n - 1) * 8]:
		return _key_at(keys, n - 1)
	var lo := 0
	var hi := n - 1
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if keys[mid * 8] <= tau:
			lo = mid
		else:
			hi = mid
	var a := _key_at(keys, lo)
	var b := _key_at(keys, hi)
	var f := (tau - keys[lo * 8]) / maxf(keys[hi * 8] - keys[lo * 8], 0.0001)
	return a.interpolate_with(b, f)


static func _key_at(keys: PackedFloat32Array, i: int) -> Transform3D:
	var j := i * 8
	return Transform3D(Basis(Quaternion(keys[j + 4], keys[j + 5], keys[j + 6], keys[j + 7]).normalized()),
		Vector3(keys[j + 1], keys[j + 2], keys[j + 3]))


# --- the shot -------------------------------------------------------------------------------------------------------------------

## The cameras in force: the feed's list ([member ShowFeed.cameras]), or every sort the format has.
func _camera_list() -> Array:
	var feed: ShowFeed = format.feed if work != null and format != null else null
	return Cameras.sanitize(feed.cameras if feed != null else [], true, format.key if format != null else "")


## What each camera on the list wants of the session, worked out once a schedule is known: the dice as they land, a march as
## figures walk, whoever's turn it is, and long stretches with nothing else wanted, round the model.
func _plan_cameras() -> void:
	_claims = []
	_shot_t = NAN
	var list := _camera_list()
	var e := Cameras.entry_of(list, "dice")
	if not e.is_empty():
		for d: Dictionary in _shots:
			var stop := float(d["t1"]) - SHOT_HOLDS
			var t0 := float(d["t0"]) - SHOT_OUT * 0.6
			var ease := SHOT_OUT
			# ...one that arrives all the way cuts in: under way as the hand throws, there just before the dice stop, so they land
			# in its frame
			if Cameras.value(e, "reach") >= 1.0:
				t0 = minf(t0, float(d.get("thrown", stop)) - SHOT_LEADS)
				ease = maxf(stop - SHOT_ARRIVES - t0, SHOT_IN)
			_claims.append({"sort": "dice", "rank": Cameras.rank(list, "dice"), "t0": t0,
				"t1": stop + Cameras.value(e, "holds"), "stop": stop, "at": d["at"], "who": d["who"], "entry": e,
				"ease": ease, "weight": Cameras.value(e, "reach")})
	e = Cameras.entry_of(list, "seat")
	if not e.is_empty():
		var turns: Array = []
		for d: Dictionary in game.get("events", []):
			if String(d.get("kind", "")) in ["turn", "roll"] and _times.has(int(d["id"])):
				turns.append({"t": float(_times[int(d["id"])]), "who": String(d.get("who", ""))})
		turns.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
		var i := 0
		while i < turns.size():
			var who := String(turns[i]["who"])
			var t0 := float(turns[i]["t"])
			var j := i + 1
			while j < turns.size() and String(turns[j]["who"]) == who:
				j += 1
			var t1 := t0 + Cameras.value(e, "holds")
			if j < turns.size():
				# ...straight on round to the next seat, never back to the table between
				t1 = minf(t1, float(turns[j]["t"]) + Cameras.EASE) if float(turns[j]["t"]) < t1 else t1
			_claims.append({"sort": "seat", "rank": Cameras.rank(list, "seat"), "t0": t0, "t1": t1, "who": who, "entry": e})
			i = j
	e = Cameras.entry_of(list, "march")
	if not e.is_empty() and bool((game.get("board", {}) as Dictionary).get("model", false)):
		var group: Dictionary = {}
		for d: Dictionary in game.get("events", []):
			if String(d.get("kind", "")) != "move" or not _times.has(int(d["id"])):
				continue
			var t := float(_times[int(d["id"])])
			var board: Dictionary = game["board"]
			var from := GameBoard.at_map(board, d.get("from", [0, 0]))
			var to := GameBoard.at_map(board, d.get("to", [0, 0]))
			if group.is_empty() or t - float(group["t0"]) > 1.0:
				group = {"sort": "march", "rank": Cameras.rank(list, "march"), "t0": t, "t1": t, "names": [],
					"from": Vector2.ZERO, "to": Vector2.ZERO, "entry": e}
				_claims.append(group)
			(group["names"] as Array).append(String(d.get("figure", "")))
			var n := float((group["names"] as Array).size())
			group["from"] = (group["from"] as Vector2).lerp(from, 1.0 / n)
			group["to"] = (group["to"] as Vector2).lerp(to, 1.0 / n)
			group["t1"] = maxf(float(group["t1"]), t + _walk_takes(from.distance_to(to)) + Cameras.value(e, "lingers"))
	e = Cameras.entry_of(list, "drift")
	if not e.is_empty():
		var spans: Array = []
		for c: Variant in _claims:
			spans.append(Vector2(float((c as Dictionary)["t0"]), float((c as Dictionary)["t1"])))
		spans.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.x < y.x)
		var last := 0.0
		# ...and the talk after the last mark placed is open: what comes next is not placed yet
		spans.append(Vector2(INF, INF))
		for sp: Variant in spans:
			var gap0 := last + Cameras.value(e, "after") + Cameras.EASE
			if sp.x - gap0 > Cameras.EASE * 2.0:
				_claims.append({"sort": "drift", "rank": Cameras.rank(list, "drift"), "t0": gap0, "t1": sp.x - Cameras.EASE,
					"entry": e})
			last = maxf(last, sp.y)
	# ...a long way to go takes longer: no cut is quicker at its quickest than Cameras.SPEED (a smoothstep's peak is 1.5 of its
	# mean) ...measured from the shot in force before it (a seat's, a march's) or the table's head; and a throw's dice from far
	# off are gone only part of the way to (DICE_TRAVEL), as a head turns to look rather than a body walking over
	var over := _overhead_shot()
	for c: Variant in _claims:
		var d: Dictionary = c
		if not (String(d["sort"]) in ["dice", "seat", "drift"]):
			continue
		var t0 := float(d["t0"])
		var from: Vector3 = over.eye
		for o: Variant in _claims:
			if o != c and String((o as Dictionary)["sort"]) in ["seat", "march"] and float((o as Dictionary)["t0"]) < t0 and t0 \
				< float((o as Dictionary)["t1"]):
				from = _claim_shot_of(_claim_of(o), t0).eye
		var full := from.distance_to(_claim_shot_of(_claim_of(d), t0).eye)
		# ...a dice camera that arrives all the way is a cut in: there in its own time however far, the one move quicker than
		# SPEED
		if String(d["sort"]) == "dice" and float(d.get("weight", 1.0)) >= 1.0:
			continue
		if String(d["sort"]) == "dice" and full > 0.001:
			d["weight"] = minf(float(d.get("weight", 1.0)), DICE_TRAVEL / full)
		d["ease"] = maxf(float(d.get("ease", Cameras.EASE)), full * float(d.get("weight", 1.0)) * 1.5 / Cameras.SPEED)
	# ...the lowest in the list laid first, so the one above it takes what both want
	_claims.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return int(x["rank"]) > int(y["rank"]) or (int(x["rank"]) == int(y["rank"]) and float(x["t0"]) < float(y["t0"])))
	# ...and over them all, the opening: from the table's head down onto the party, until it has landed ([method opening_end]);
	# what any other camera wanted by then it takes from there
	_push = _opening_push()
	_landing = _opening_landing()
	_claims.append({"sort": "opening", "rank": -1, "t0": -INF, "t1": opening_end(), "entry": {}, "ease": Cameras.EASE})
	_claim_views = []
	for c: Variant in _claims:
		_claim_views.append(_claim_of(c))


## Where the camera is at [param t]: [param base] - the table from its head - with each camera's moments laid over it.
func shot_at(t: float, base: Transform3D) -> Transform3D:
	_cam = base
	var s := _shot_of(t)
	return Cameras.transform_at(s.eye, s.at)


## The lens at [param t] (degrees, up the frame).
func fov_at(t: float) -> float:
	return _shot_of(t).fov


func _eye(t: float) -> Transform3D:
	var s := _shot_of(t)
	return Cameras.transform_at(s.eye, s.at)


## The shot at [param t] as `{eye, at, fov, mini}` ([method _shot_of]).
func _shot(t: float) -> Dictionary:
	return _shot_of(t).dict()


## The shot at [param t]: the table from its head with each camera's moments laid over it, held for that moment.
func _shot_of(t: float) -> Shot:
	if t == _shot_t:
		return _shot_cache
	var mid := Vector3(GameBoard.MIDDLE.x, 0.0, GameBoard.MIDDLE.y)
	var out := _overhead_shot()
	for c in _claim_views:
		var w := Hands.smooth(clampf((t - c.t0) / c.ease, 0.0, 1.0)) \
			* (1.0 - Hands.smooth(clampf((t - c.t1) / c.ease, 0.0, 1.0))) * c.weight
		if w <= 0.0:
			continue
		out = Shot.blend(out, _claim_shot_of(c, t), w, mid)
	out = _kept_top_of(out)
	_shot_t = t
	_shot_cache = out
	return out


## [param s] as a frame taller than the dressed one sees it (a portrait one): turned down until its top
## edge is where a landscape frame's is, so what it gains in height is the board and the table in front - never more of the dark
## room past the model, which is built to be seen from the table's head alone. What the shot looks at sits higher in it, a third
## of the way down.
func _kept_top_of(s: Shot) -> Shot:
	var fov := s.fov
	var drop := atan(_lens(fov).y) - atan(Cameras.lens(fov).y)
	var eye := s.eye
	var ahead := s.at - eye
	var right := ahead.cross(Vector3.UP)
	if drop < 1e-4 or right.length() < 1e-4 * ahead.length():
		return s
	var out := s.copy()
	out.at = eye + ahead.rotated(right.normalized(), -drop)
	return out


## The table from its head, as the format stands it.
func _overhead_shot() -> Shot:
	var fwd := -_cam.basis.z
	var reach := -_cam.origin.y / fwd.y if fwd.y < -0.01 else 1.0
	return Shot.of(_cam.origin, _cam.origin + fwd * reach, _fov, HEAD_MINIATURE)


func _claim_shot_of(c: Claim, t: float) -> Shot:
	if c.sort == Claim.OPENING:
		return _opening_shot_of(t)
	var out := _claim_frame_of(c, t)
	out.mini = c.mini
	return out


## When the opening is over: [constant OPENING_SEES] after the show opens and at least [constant OPENING_LEAST] into the show, INF
## until its opening is placed (-INF for a show with none). No page shows before it.
func opening_end() -> float:
	return maxf(_opened + OPENING_SEES, OPENING_LEAST) if is_finite(_opened) else _opened


## The opening at [param t] as `{eye, at, fov, mini}` ([method _opening_shot_of]).
func _opening_shot(t: float) -> Dictionary:
	return _opening_shot_of(t).dict()


## The opening at [param t]: from the table's head down onto the party ([method _opening_landing]) from the show's start until
## [constant OPENING_STILL] before the opening ends, and still from there. The eye swings round the figures as it closes in, and
## falls later than it closes, so it comes down onto them rather than sliding along the table; it is looking at them before it
## arrives, so they are in the miniature's focus as it falls. A board with no figures is pushed in on from the head.
func _opening_shot_of(t: float) -> Shot:
	var from := _overhead_shot()
	var end := opening_end() - OPENING_STILL
	if not is_finite(end) or end <= 0.0:
		return from
	var u := clampf(t / end, 0.0, 1.0)
	var to := _landing
	if to == null:
		from.eye = from.eye.lerp(from.at, _push * Hands.smooth(u))
		return from
	var mid := to.at
	var a := Vector2(from.eye.x - mid.x, from.eye.z - mid.z)
	var b := Vector2(to.eye.x - mid.x, to.eye.z - mid.z)
	var s := Hands.smooth(u)
	var bearing := lerp_angle(a.angle(), b.angle(), s)
	var reach := lerpf(a.length(), b.length(), s)
	var y := lerpf(from.eye.y, to.eye.y, Hands.smooth(pow(u, 1.5)))
	var eye := Vector3(mid.x + cos(bearing) * reach, y, mid.z + sin(bearing) * reach)
	var at := from.at.lerp(to.at, Hands.smooth(minf(u * 1.6, 1.0)))
	return Shot.of(eye, at, lerpf(from.fov, to.fov, s), lerpf(from.mini, to.mini, s))


## Where the opening lands: low beside the figures standing together on the board as it ends (the most of them within
## [constant OPENING_GROUP] of one another), [constant OPENING_BACK] back from their middle, looking at them from the lowest eye
## nearest the head's bearing that sees every one of them past what is built on the board ([method GameDiorama.blocks]) and over
## its ground; null where none stands.
func _opening_landing() -> Shot:
	var t := opening_end()
	var at: Array[Vector3] = []
	for life in _figure_views:
		if _when(life.placed) <= t and t < _ended(life):
			at.append(_pose_of(life, t).at)
	if at.is_empty():
		return null
	var group: Array[Vector3] = []
	for a in at:
		var near: Array[Vector3] = []
		for b in at:
			if Vector2(a.x - b.x, a.z - b.z).length() <= OPENING_GROUP:
				near.append(b)
		if near.size() > group.size():
			group = near
	var mid := Vector3.ZERO
	for g in group:
		mid += g
	mid /= float(group.size())
	var head := _overhead_shot().eye
	var back := Vector2(head.x - mid.x, head.z - mid.z)
	back = back.normalized() if back.length() > 0.001 else Vector2(0.0, 1.0)
	var look := mid + Vector3.UP * 0.015
	# ...the lowest eye that sees every one of them, round from the head's bearing either way, before any higher one
	var first: Shot = null
	for lift: float in OPENING_LIFTS:
		for k: int in OPENING_BEARINGS:
			var p := Vector2(mid.x, mid.z) + back.rotated(deg_to_rad(OPENING_SWING * float(k))) * OPENING_BACK
			var eye := _opening_eye(p, group, float(lift))
			if first == null:
				first = Shot.of(eye, look, OPENING_LENS, OPENING_MINI)
			if _diorama == null or group.all(func(g: Vector3) -> bool: return not _diorama.blocks(eye, g + Vector3.UP * 0.02)):
				return Shot.of(eye, look, OPENING_LENS, OPENING_MINI)
	return first


## An eye over [param p], [constant OPENING_LOW] and [param lift] over the ground (meters), lifted until the ground between it and
## each of [param group] is under its line of sight.
func _opening_eye(p: Vector2, group: Array[Vector3], lift: float) -> Vector3:
	var eye := Vector3(p.x, maxf(_ground(p), group[0].y) + OPENING_LOW + lift, p.y)
	for g in group:
		for i in range(1, 12):
			var u := float(i) / 12.0
			var q := Vector2(lerpf(p.x, g.x, u), lerpf(p.y, g.z, u))
			var clear := _ground(q) + 0.004
			var sight := lerpf(eye.y, g.y + 0.015, u)
			if sight < clear:
				eye.y += (clear - sight) / maxf(1.0 - u, 0.05)
	return eye


## How far in the opening pushes: [constant OPENING_PUSH], or as far as it takes (at most [constant OPENING_PUSH_MOST]) for the
## bottom of the frame, as it is shown ([method _kept_top_of]), to fall on the board's near edge with [constant OPENING_MARGIN] of
## table before it.
func _opening_push() -> float:
	if work == null or format == null:
		return OPENING_PUSH
	var map: Dictionary = game.get("board", {}) if game.get("board") is Dictionary else {}
	var board := GameBoard.rect_of(map) if not map.is_empty() \
		else Rect2(GameBoard.MIDDLE - GameBoard.MAP_MOST * 0.5, GameBoard.MAP_MOST)
	var near := board.end.y + OPENING_MARGIN
	var lo := OPENING_PUSH
	var hi := OPENING_PUSH_MOST
	if _bottom_z(lo) <= near:
		return lo
	if _bottom_z(hi) > near:
		return hi
	for i in 18:
		var mid := (lo + hi) * 0.5
		if _bottom_z(mid) <= near:
			hi = mid
		else:
			lo = mid
	return hi


## Where on the table the bottom of the frame falls (its distance toward the head, meters) with the head's camera pushed [param u]
## of the way in: INF where it never reaches the table.
func _bottom_z(u: float) -> float:
	var s := _overhead_shot()
	s.eye = s.eye.lerp(s.at, u)
	s = _kept_top_of(s)
	var xf := Cameras.transform_at(s.eye, s.at)
	var lens := _lens(s.fov)
	var d := xf.basis * Vector3(0.0, -lens.y, -1.0)
	if d.y >= -1e-4:
		return INF
	return (xf.origin + d * (-xf.origin.y / d.y)).z


## A camera's moment [param d] (a row of [member _claims]) as its frame reads it ([Claim]): its sort's fields, and what of its
## shot stands still worked out once.
func _claim_of(d: Dictionary) -> Claim:
	var c := Claim.new()
	var e: Dictionary = d["entry"]
	c.t0 = float(d["t0"])
	c.t1 = float(d["t1"])
	c.ease = float(d.get("ease", Cameras.EASE))
	c.weight = float(d.get("weight", 1.0))
	var seats: Dictionary = game.get("seats", {})
	match String(d["sort"]):
		"opening":
			c.sort = Claim.OPENING
			return c
		"dice":
			c.sort = Claim.DICE
			c.at = d["at"]
			c.seat = GameBoard.at_seat(float(seats.get(String(d["who"]), 180.0)), GameBoard.HAND)
			c.far = Cameras.value(e, "far") * 0.01
			c.stop = float(d.get("stop", 0.0))
			c.held = maxf(float(d.get("t1", 0.0)) - float(d.get("stop", 0.0)), 0.1)
			c.rise = Cameras.value(e, "rise")
			c.top = Cameras.value(e, "top")
			c.lens = Cameras.value(e, "lens")
		"seat":
			c.sort = Claim.SEAT
			var a := float(seats.get(String(d["who"]), 0.0))
			var reach := Vector2.ONE * (0.1 + Cameras.value(e, "back") * 0.01)
			var p := GameBoard.at_seat(a + 7.0, GameBoard.MAP_MOST * 0.5 + reach)
			var look := GameBoard.at_seat(a, GameBoard.MAP_MOST * 0.12)
			c.still = _below_horizon_of(Shot.of(Vector3(p.x, Cameras.value(e, "height") * 0.01, p.y),
				Vector3(look.x, 0.04, look.y), Cameras.value(e, "lens"), 0.0))
		"march":
			c.sort = Claim.MARCH
			c.names = PackedStringArray(d["names"])
			c.from = d["from"]
			c.to = d["to"]
			c.side = Cameras.value(e, "side")
			c.back = Cameras.value(e, "back")
			c.low = Cameras.value(e, "low")
			c.lens = Cameras.value(e, "lens")
		"drift":
			c.sort = Claim.DRIFT
			c.speed = Cameras.value(e, "speed")
			c.reach = Cameras.value(e, "reach")
			c.height = Cameras.value(e, "height")
			c.lens = Cameras.value(e, "lens")
	c.mini = Cameras.value(e, "miniature")
	return c


func _claim_frame_of(c: Claim, t: float) -> Shot:
	match c.sort:
		Claim.DICE:
			var at := c.at
			var seat := c.seat
			var toward := Vector3(seat.x - at.x, 0.0, seat.y - at.y).normalized()
			var far := c.far
			# ...from its angle as they land, rising to its other while it holds on them, so what landed reads
			var up := deg_to_rad(lerpf(c.rise, c.top, Hands.smooth(clampf((t - c.stop) / c.held, 0.0, 1.0))))
			var lens := c.lens
			return Shot.of(at + (toward * cos(up) + Vector3.UP * sin(up)) * far, at, lens if lens > 0.0 else _fov, 0.0)
		Claim.SEAT:
			return c.still.copy()
		Claim.MARCH:
			var sum := Vector3.ZERO
			var n := 0
			for nm in c.names:
				var life := _life_view_at(nm, t)
				if life != null:
					sum += _pose_of(life, t).at
					n += 1
			var from := c.from
			var to := c.to
			var here := sum / float(n) if n > 0 else Vector3(from.x, _ground(from), from.y)
			var dir := Vector3(to.x - from.x, 0.0, to.y - from.y)
			dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
			var right := dir.cross(Vector3.UP)
			var side := c.side
			# ...round from behind them to square beside (as it always stood), and past it toward ahead of them, looking back as
			# they come
			var round := atan2(absf(side), 1.0 - absf(side)) if absf(side) <= 1.0 else PI * 0.5 * absf(side)
			var off := (-dir * cos(round) + right * signf(side) * sin(round)) * c.back * 0.01
			var eye2 := Vector2(here.x + off.x, here.z + off.z)
			var eye := Vector3(eye2.x, maxf(_ground(eye2), here.y) + c.low * 0.01, eye2.y)
			# ...looking a little ahead of them, as far as the frame is wide: a portrait one keeps them where a landscape one has
			# them
			var lead := MARCH_LEAD * _lens(1.0).x / Cameras.lens(1.0).x
			return Shot.of(eye, here + dir * lead + Vector3.UP * 0.015, c.lens, 0.0)
		Claim.DRIFT:
			var ang := deg_to_rad(180.0 + (t - c.t0) * c.speed)
			var mid := Vector3(GameBoard.MIDDLE.x, 0.0, GameBoard.MIDDLE.y)
			var r := c.reach * 0.01
			return _below_horizon_of(Shot.of(mid + Vector3(sin(ang) * r, c.height * 0.01, cos(ang) * r * 0.75),
				mid + Vector3(0.0, 0.03, 0.0), c.lens, 0.0))
	return _overhead_shot()


## [param shot] looking down far enough that the top of its frame is under the horizon: no shot round the table shows the room
## past its far edge, which is only ever built to be seen from the table's head. The top of a landscape frame's: a taller one
## keeps it there ([method _kept_top_of]).
static func _below_horizon_of(shot: Shot) -> Shot:
	var eye := shot.eye
	var at := shot.at
	var need := deg_to_rad(shot.fov * 0.5 + BELOW_HORIZON)
	var flat := Vector2(at.x - eye.x, at.z - eye.z)
	var drop := eye.y - at.y
	if drop <= 0.0 or flat.length() < 0.001:
		return shot
	if atan2(drop, flat.length()) >= need:
		return shot
	var near := drop / tan(need)
	var p := Vector2(eye.x, eye.z) + flat.normalized() * near
	return Shot.of(eye, Vector3(p.x, at.y, p.y), shot.fov, shot.mini)


## The life of figure [param name] on the table at [param t], or null.
func _life_view_at(name: String, t: float) -> FigureView:
	for life in _figure_views:
		if life.name == name and _when(life.placed) <= t and t < _ended(life):
			return life
	return null


# --- the miniature --------------------------------------------------------------------------------------------------------------

## The sheet that makes the table a tilt-shift photograph ([constant TILT_SHADER]): in front of the lens, under the pages.
func _stand_tilt() -> void:
	var quad := QuadMesh.new()
	_tilt = MeshInstance3D.new()
	_tilt.mesh = quad
	var mat := ShaderMaterial.new()
	mat.shader = TILT_SHADER
	mat.render_priority = 50
	_tilt.material_override = mat
	_tilt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tilt.visible = false
	root.add_child(_tilt)


## The band in focus where the camera looks at [param t], as narrow as its `miniature` says; none at 0.
func _tick_tilt(t: float) -> void:
	if _tilt == null:
		return
	var s := _shot_of(t)
	var m := clampf(s.mini, 0.0, 1.0)
	_tilt.visible = m > 0.02
	if not _tilt.visible:
		return
	var eye := Cameras.transform_at(s.eye, s.at)
	var lens := _lens(s.fov)
	var frame := lens * 2.0 * MINI_FAR * 1.05
	(_tilt.mesh as QuadMesh).size = Vector2(frame.x * 1.3, frame.y)
	_tilt.transform = eye * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -MINI_FAR))
	# ...where it looks, up the frame: the band's middle
	var v := eye.affine_inverse() * s.at
	var up := 0.5 + 0.5 * (v.y / maxf(-v.z, 0.001)) / lens.y
	var mat := _tilt.material_override as ShaderMaterial
	mat.set_shader_parameter("focus", clampf(up, 0.1, 0.9))
	mat.set_shader_parameter("band", lerpf(MINI_BAND.x, MINI_BAND.y, m))
	mat.set_shader_parameter("strength", m)


# --- the night's book -----------------------------------------------------------------------------------------------------------

## Every page of the night's book that is painted: a sheet in front of the lens, filling the frame, its picture lit as it is. A
## unit square, stretched as it plays to cover the frame the show is in ([method _page_size]).
func _stand_pages() -> void:
	var list: Array = game.get("pages", [])
	if StickerBook.composed(game):
		_stand_book()
		return
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) != "picture":
			continue
		var pic := int(d.get("pic", 0))
		var tex := _picture("page_%d.png" % pic) if pic >= 1 and pic <= list.size() else null
		if tex == null:
			continue
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var node := MeshInstance3D.new()
		node.mesh = quad
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_texture = tex
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.no_depth_test = true
		mat.render_priority = 100
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# ...a later page always over an earlier one as it fades in: pages hang at one depth, and the sort would flip between them
		node.sorting_offset = float(pic) * 0.01
		node.visible = false
		root.add_child(node)
		_pages.append({"node": node, "mat": mat, "event": int(d["id"]), "pic": pic, "aspect": float(tex.get_width())
			/ maxf(float(tex.get_height()), 1.0)})
		var pv := PageView.new()
		pv.node = node
		pv.mat = mat
		pv.event = int(d["id"])
		pv.pic = pic
		pv.aspect = float(tex.get_width()) / maxf(float(tex.get_height()), 1.0)
		_page_views.append(pv)


## The night's book as a sticker book ([StickerBook]): built here on the worker, its picture one sheet in front of the lens, as a
## page is; each page an entry by its event, drawn by the book.
func _stand_book() -> void:
	_book = StickerBook.new(game, dir, _aspect() if work != null else 16.0 / 9.0)
	_book.seed = seed_value
	_book.build()
	_book.speech = _speech
	root.add_child(_book.viewport)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_sheet = MeshInstance3D.new()
	_sheet.mesh = quad
	_sheet_mat = StandardMaterial3D.new()
	_sheet_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sheet_mat.albedo_texture = _book.viewport.get_texture()
	_sheet_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sheet_mat.no_depth_test = true
	_sheet_mat.render_priority = 100
	_sheet_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sheet.material_override = _sheet_mat
	_sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sheet.visible = false
	root.add_child(_sheet)
	for d: Dictionary in game.get("events", []):
		if String(d.get("kind", "")) == "picture" and int(d.get("pic", 0)) >= 1:
			_pages.append({"event": int(d["id"]), "pic": int(d["pic"]), "composed": true})
			var pv := PageView.new()
			pv.event = int(d["id"])
			pv.pic = int(d["pic"])
			_page_views.append(pv)


## When page [param p] comes up: its event's moment, held until the opening is over ([method opening_end]); INF until placed.
func _page_at(p: Dictionary) -> float:
	return _page_at_event(int(p["event"]))


## When the page of event [param id] comes up ([method _page_at]).
func _page_at_event(id: int) -> float:
	var at := _when(id)
	return at if at == INF else maxf(at, opening_end() if is_finite(opening_end()) else at)


## Each page's moments worked out again from the marks placed now: when it comes up and when it goes ([method _page_end]), and the
## book's pages that show, in the order they come up.
func _time_pages() -> void:
	_pages_stale = false
	_book_shown = []
	for p in _page_views:
		p.at = _page_at_event(p.event)
		p.going = _page_end(p.at, p.event) if p.at != INF else NAN
		if p.at != INF and p.going > p.at:
			_book_shown.append(p)
	_book_shown.sort_custom(_shown_order)


## How big a page whose picture is [param aspect] wide for its height stands, [constant PAGE_FAR] out, to cover the frame at the
## table's own lens, whatever the frame's shape - a landscape page in a portrait frame shows its middle; a wider lens is laid over
## it as it plays.
func _page_size(aspect: float) -> Vector2:
	var frame := _lens(_fov) * 2.0 * PAGE_FAR
	return Vector2(maxf(frame.x, frame.y * aspect), maxf(frame.y, frame.x / maxf(aspect, 0.01)))


## What the camera sees at a distance of one with [param fov], in the frame the show is in.
func _lens(fov: float) -> Vector2:
	return Cameras.lens(fov, _aspect())


## The frame the show is in, width over height, as the format answers it (`aspect`); 16:9 for none.
func _aspect() -> float:
	return float(format.asked("aspect", [], 16.0 / 9.0)) if format != null else 16.0 / 9.0


## When a page goes: at the next page, or once it has had its least, where the view goes back to the table - a `board`, a throw
## (every one unless told not to be) or a walk watched (`watch`). Otherwise it stays: the story is told over its pages.
func _page_end(at: float, id := -1) -> float:
	var going := INF
	var held := opening_end()
	for d: Dictionary in game.get("events", []):
		var k := String(d.get("kind", ""))
		if not _times.has(int(d["id"])):
			continue
		var when := float(_times[int(d["id"])])
		# ...a page placed before the opening is over comes up as it ends, and the latest of those is the one that does
		if k == "picture" and is_finite(held):
			when = maxf(when, held)
		if k == "picture" and when == at and int(d["id"]) > id and id >= 0:
			going = minf(going, when)
			continue
		if when <= at:
			continue
		if k == "picture":
			going = minf(going, when)
		elif k == "board" or (k in ["roll", "move"] and _watched(d)):
			going = minf(going, maxf(when, at + PAGE_LEAST))
	return going


## Whether the view comes back to the table for [param e]: as the game master said, or - unsaid - every throw but one behind the
## screen: the dice landing are the game, and the show cuts to them.
static func _watched(e: Dictionary) -> bool:
	if e.has("watch"):
		return bool(e["watch"])
	return String(e.get("kind", "")) == "roll" and not bool(e.get("hidden", false))


func _tick_pages(t: float) -> void:
	if _pages_stale:
		_time_pages()
	if _book != null:
		_tick_book(t)
		return
	for d in _page_views:
		var node := d.node
		var at := d.at
		if t < at or at == INF:
			node.visible = false
			continue
		var going := d.going
		# ...a page whose next comes up the moment it does never shows (several placed before the opening was over)
		if t >= going + PAGE_FADE or going <= at:
			node.visible = false
			continue
		node.visible = true
		var show := Hands.smooth(clampf((t - at) / PAGE_FADE, 0.0, 1.0)) \
			* (1.0 - Hands.smooth(clampf((t - going) / PAGE_FADE, 0.0, 1.0)))
		d.mat.albedo_color = Color(1, 1, 1, show)
		# ...pushed in slowly as it is looked at, toward a point of its own
		# ...over its own time where its end is placed already, else over a long hold's
		var u := clampf((t - at) / maxf(minf(going, at + PAGE_HOLD) + PAGE_FADE - at, 0.1), 0.0, 1.0)
		var push := 1.0 + PAGE_PUSH * u
		# ...drifting sideways only, and what is cut off the frame's height (a picture wider than tall, pushed in) cut from its
		# bottom, nearly all of it: heads and faces are in a picture's upper part
		var drift := sin(float(d.pic) * 2.3) * 0.012 * u
		var lens := fov_at(t)
		var k := tan(deg_to_rad(lens * 0.5)) / tan(deg_to_rad(_fov * 0.5))
		var size := _page_size(d.aspect)
		var frame_h := _lens(_fov).y * 2.0 * PAGE_FAR
		var over := maxf((size.y * push - frame_h) * 0.5, 0.0)
		node.transform = _eye(t) \
			* Transform3D(Basis.from_scale(Vector3(size.x, size.y, 1.0) * push * k),
			Vector3(drift * PAGE_FAR, -over * PAGE_TOP * k, -PAGE_FAR))


## The sticker book at [param t]: the page up now (or the last, fading as the view goes back to the table), drawn by the book from
## the page before it where they come back to back, and its sheet faded in from the table and out again as a page is.
func _tick_book(t: float) -> void:
	var shown := _book_shown
	var cur := -1
	for j in shown.size():
		var d := shown[j]
		if d.at <= t and t < d.going + PAGE_FADE:
			cur = j
	if cur < 0:
		_sheet.visible = false
		_book.show(false)
		return
	var now := shown[cur]
	var before: PageView = shown[cur - 1] if cur > 0 else null
	var back_to_back := before != null and absf(before.going - now.at) < 0.05
	var show := 1.0 if back_to_back else Hands.smooth(clampf((t - now.at) / PAGE_FADE, 0.0, 1.0))
	show *= 1.0 - Hands.smooth(clampf((t - now.going) / PAGE_FADE, 0.0, 1.0))
	_book.show(true)
	_book.pose_at(t, now.pic - 1, now.at, before.pic - 1 if back_to_back else -1, before.at if before != null else 0.0,
		now.going if is_finite(now.going) else INF)
	_sheet.visible = true
	_sheet_mat.albedo_color = Color(1, 1, 1, show)
	var k := tan(deg_to_rad(fov_at(t) * 0.5)) / tan(deg_to_rad(_fov * 0.5))
	var frame := _lens(_fov) * 2.0 * PAGE_FAR
	_sheet.transform = _eye(t) * Transform3D(Basis.from_scale(Vector3(frame.x, frame.y, 1.0) * k), Vector3(0.0, 0.0, -PAGE_FAR))


# --- heard ----------------------------------------------------------------------------------------------------------------------

## Every hit between two moments of the show, as the work's sounds ring them ([method WorkMember.work_heard]): real ones where the
## record has them, and a few quick soft knocks of dice shaken in a hand.
func sounds_in(t0: float, t1: float) -> Array:
	var out: Array = []
	for rd: Dictionary in _rolls:
		var at := _when(int(rd["id"]))
		if at >= t1 or at == INF:
			continue
		var thrown := at + RISE + SHAKE
		var set: Dictionary = (game.get("dice", {}) as Dictionary).get(String((rd["event"] as Dictionary).get("who", "")), {})
		var material: Dictionary = Dice.MATERIALS.get(String(set.get("material", "plastic")), Dice.MATERIALS["plastic"])
		var rings := String(material["sound"])
		var weight := float(material["mass"])
		var rec: Dictionary = _record.get(int(rd["id"]), {})
		# ...The shake, while it is in hand
		if at + RISE < t1 and thrown > t0 and (rd["nodes"] as Array).size() > 0:
			var k0 := ceili(maxf(t0 - at - RISE, 0.0) * RATTLE_RATE)
			var k1 := floori(minf(t1 - at - RISE, SHAKE) * RATTLE_RATE)
			var home: Vector3 = rd["home"]
			for k in range(k0, k1 + 1):
				var when := at + RISE + float(k) / RATTLE_RATE
				if when >= t0 and when < t1:
					out.append({"t": when, "kind": "hit", "against": rings, "at": home, "strength": RATTLE_HARD
						* (0.7 + 0.3 * sin(float(k) * 1.9)), "size": 0.018, "weight": weight * 0.4})
		if rec.is_empty():
			continue
		var hits: PackedFloat32Array = rec["hits"]
		var against: PackedStringArray = rec["against"]
		for k in against.size():
			var j := k * 6
			var when := thrown + hits[j]
			if when < t0 or when >= t1:
				continue
			var what := against[k]
			out.append({"t": when, "kind": "hit", "against": rings if what == "die" else _top,
				"at": Vector3(hits[j + 1], hits[j + 2], hits[j + 3]), "strength": hits[j + 4], "size": hits[j + 5],
				"weight": weight})
	return out


## What a report says of it: for the probes.
func report() -> String:
	return "game: %d maps, %d figures, %d pictures, %d %spages, %d throws, %d camera moments%s; record %s" \
		% [_maps.size(), _figures.size(), _reveals.size(), _pages.size(),
		"sticker " if _book != null else "", _rolls.size(),
		_claims.size(), ", a model's board" if _diorama != null else "", "ready" if not _record.is_empty()
			else ("failed" if _failed else "not yet")]


# --- what a frame reads, typed --------------------------------------------------------------------------------------------------

## A map laid on the table: its node, where it lies and the event that lays it.
class MapView:
	var node: MeshInstance3D
	var rect := Rect2()
	var event := 0


## A step of a figure's life: a move (where to, on its map, meters) or a fall or a rise, and its event.
class StepView:
	const MOVE := 0
	const FALL := 1
	const RISE := 2
	var id := 0
	var kind := MOVE
	var to2 := Vector2.ZERO


## A life of a figure on the table: its nodes, the events that place and end it, where it is placed and each step.
class FigureView:
	var node: Node3D
	var pivot: Node3D
	var mini := false
	var name := ""
	var placed := 0
	var ends := PackedInt32Array()
	var model := false
	var from2 := Vector2.ZERO
	var cell := 0.0
	var steps: Array[StepView] = []


## Where a figure is at a moment and how it stands.
class FigurePose:
	var at := Vector3.ZERO
	var heading := 0.0
	var fall := 0.0
	var walking := false


## A picture held up: its node and its event.
class RevealView:
	var node: MeshInstance3D
	var event := 0


## A die of a throw: its node, its printing's turn and its keys ([DiceBake]) once the record has them, and which of its person's
## set lying at their place it is.
class DieView:
	var node: MeshInstance3D
	var turn := Basis.IDENTITY
	var keys := PackedFloat32Array()
	var home_key := ""


## A throw: its event, its dice, where they lie at home and how big; how long the record has it and each die's keys there; and
## until when its dice are off their place, as its frame last worked it out.
class RollView:
	var id := 0
	var dice: Array[DieView] = []
	var home := Vector3.ZERO
	var scale := 1.0
	var dur := 2.0
	var rec_keys: Array[PackedFloat32Array] = []
	var gone := INF


## A die lying at its person's place, and which it is.
class HomeView:
	var node: MeshInstance3D
	var key := ""


## A page of the night's book: its sheet (a painted page's) or none (a sticker page's), its event and picture, how wide it is for
## its height, and when it comes up and goes as the marks placed now have it.
class PageView:
	var node: MeshInstance3D
	var mat: StandardMaterial3D
	var event := 0
	var pic := 0
	var aspect := 1.0
	var at := INF
	var going := NAN


## A shot: where the eye is, what it looks at, its lens (degrees) and how much of a miniature it is.
class Shot:
	var eye := Vector3.ZERO
	var at := Vector3.ZERO
	var fov := 0.0
	var mini := 0.0

	static func of(e: Vector3, a: Vector3, f: float, m: float) -> Shot:
		var s := Shot.new()
		s.eye = e
		s.at = a
		s.fov = f
		s.mini = m
		return s

	func copy() -> Shot:
		return Shot.of(eye, at, fov, mini)

	func dict() -> Dictionary:
		return {"eye": eye, "at": at, "fov": fov, "mini": mini}

	## [param a] toward [param b] by [param w], round [param center] ([method Cameras.blend]).
	static func blend(a: Shot, b: Shot, w: float, center: Vector3) -> Shot:
		if w <= 0.0:
			return a
		if w >= 1.0:
			return b
		return Shot.of(Cameras.blend_eye(a.eye, b.eye, w, center), a.at.lerp(b.at, w), lerpf(a.fov, b.fov, w),
			lerpf(a.mini, b.mini, w))


## A camera's moment ([method _plan_cameras]): its sort, when it is wanted and how it eases, and its sort's fields - the dice's
## rest, seat and angles; a seat's shot, which stands still; a march's figures and way; a drift's round.
class Claim:
	const OPENING := 0
	const DICE := 1
	const SEAT := 2
	const MARCH := 3
	const DRIFT := 4
	var sort := -1
	var t0 := 0.0
	var t1 := 0.0
	var ease := 0.0
	var weight := 1.0
	var mini := 0.0
	var at := Vector3.ZERO
	var seat := Vector2.ZERO
	var far := 0.0
	var stop := 0.0
	var held := 0.0
	var rise := 0.0
	var top := 0.0
	var lens := 0.0
	var still: Shot = null
	var names := PackedStringArray()
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var side := 0.0
	var back := 0.0
	var low := 0.0
	var speed := 0.0
	var reach := 0.0
	var height := 0.0
