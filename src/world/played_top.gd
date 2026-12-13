extends WorkMember
class_name PlayedTop

## PlayedTop - a session played on a top, as its kind says ([PlayedKind], `data/played/`): the map laid down or the model's board in the
## middle, the pieces moved on it, what each person throws, the pictures held up and the book's pages shown over it, drawn from a
## session's events; a member of a format's work ([Work], [WorkMember]), handed the session ([method PlayedKind.gather]), its folder, its
## seed and the [Format] it is shown in. A pure function of show time and when each event was reached ([method schedule]): a render, a
## scrub and a live reading all see the same top.
##
## It hands each to what does it: [HandThrows], [StoodPieces], [ShownFlat], [LensPages], [CutoutBook], [ModeledLand], [FilmedTop]. What it
## reads is the work's own (its root, its things and their meshes, the eye), what its members answer (which event a reading's action
## names, [method Work.event_of]; the beat it begins, [method Work.beat_of]: the `intro` beat opens the show; whether the set is on a
## stage; a breath), and of the format its feed's cameras, the frame it is shown in (the `aspect` question) and how its Environment
## tunes a flame ([method SetFlames.heed]).
##
## In its folder ([constant FILES]): a picture of each map, figure, picture held up and page that was painted, and the model's board and
## modeled figures where it has them. A figure is its model where there is one, else its painted card.
##
## Test: tests/world/played_top_unit.gd, tests/legacy/bespoke/table_game_check.gd, tests/legacy/bespoke/sticker_book_check.gd.

const FILES := {"map": "map_%d.png", "figure": "figure_%d.png", "reveal": "reveal_%d.png", "page": "page_%d.png",
	"land": "diorama.json", "models": "minis.json"}
const MAP := preload("res://shaders/game_map.gdshader")

var work: Work:
	get:
		return null if _work_ref == null else _work_ref.get_ref() as Work
	set(v):
		_work_ref = null if v == null else weakref(v)
var _work_ref: WeakRef = null
## Null for none: no cameras but its kind's own, a landscape frame.
var format: Format = null
var kind: PlayedKind
var game := {}
var dir := ""
var seed_value := 0

var root: Node3D
var film: FilmedTop
var throws: HandThrows
var pieces: StoodPieces
var shown: ShownFlat
var pages: LensPages
## When each event was reached, by its id (seconds of show time).
var times := {}
var _land: ModeledLand = null
var _mini: MiniatureSheet = null
var _flames := SetFlames.new()
var _models := {}               # each place and figure modeled, by name -> its [PropRig]
var _speech := Speech.new()     # who says what when, from the words heard ([method hear])
var _pictures := {}             # a picture's file -> its texture, once read


## Session [param session] on work [param w] (not joined: the member that holds it joins it).
func _init(w: Work, of_kind: PlayedKind, session: Dictionary, folder: String, seed_of: int, shown_in: Format) -> void:
	work = w
	kind = of_kind
	format = shown_in
	game = session
	dir = folder
	seed_value = seed_of
	film = FilmedTop.of(String(kind.row["film"]), kind.sat)
	film.seats = game.get("seats", {})
	if not _board().is_empty():
		film.board = kind.sat.lies(_board())
	film.ground = _ground
	film.blocked = _blocks
	pieces = StoodPieces.new(kind.row["pieces"])
	pieces.when = _when
	pieces.ground = _ground
	film.standing = pieces.standing
	film.where = pieces.stood_at
	throws = HandThrows.new(kind.row["throws"], kind.sat, seed_value)
	throws.seats = film.seats
	throws.sets = game.get("dice", {})
	throws.when = _when
	throws.solids = _solids
	throws.waits = _waits
	throws.landed.connect(_plan)
	shown = ShownFlat.new(kind.row["shown"])
	shown.when = _when
	pages = LensPages.new(kind.row["pages"])


func _board() -> Dictionary:
	return game.get("board", {}) if game.get("board") is Dictionary else {}


func _events() -> Array:
	return game.get("events", [])


# --- what it does in the work


func work_build_first(_sound: Dictionary) -> void:
	stand()


func work_before_scheduling(sched: Array) -> void:
	schedule(sched)


func work_tick(t: float, solver: bool) -> void:
	if not solver:
		tick(t)


func work_behind(_t: float) -> bool:
	return throws.behind()


func work_clear() -> void:
	clear()


func sounds_in(t0: float, t1: float) -> Array:
	return throws.sounds_in(t0, t1)


func clear() -> void:
	throws.clear()
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null


## Whether a show waits whole for the throws: a render, and whatever stands it on no stage.
func _waits() -> bool:
	return work == null or not work.on_stage() or ShowFeed.render_waits()


# --- standing it up


func stand() -> void:
	root = Node3D.new()
	root.name = "Played"
	work.set_root.add_child(root)
	film.head = work.eye
	film.head_lens = float(work.eye_fov)
	_stand_board()
	_stand_events()
	for who: Variant in game.get("people", []):
		throws.keep(String(who), root)
	var band: Array = film.row["band"]
	_mini = MiniatureSheet.new(Vector2(float(band[0]), float(band[1])), float(film.row["sheet"]))
	root.add_child(_mini)
	_light_models()
	# ...planned before any mark is placed: a live reading places a stretch's marks only as its words come, and until the first, the long
	# talk before it is already a camera's
	_reached()


## The model's board, built on the worker that builds the set.
func _stand_board() -> void:
	var d: Variant = _read_json("land") if not _board().is_empty() else null
	if d is Dictionary:
		_land = ModeledLand.new(kind.land, d, seed_value)
		root.add_child(_land.build(Callable(work, "breathe")))


func _read_json(file: String) -> Variant:
	var path := dir.path_join(String(FILES[file]))
	return JSON.parse_string(FileAccess.get_file_as_string(path)) if not dir.is_empty() and FileAccess.file_exists(path) else null


## Everything the session's events bring, each made once and hidden until it is reached.
func _stand_events() -> void:
	var sat := kind.sat
	var maps: Array = game.get("maps", [])
	var map := _board()
	var ways := kind.in_the_way(game)
	var minis := _modeled()
	var alive := {}
	var composed := CutoutBook.composed(game)
	if composed:
		var b := CutoutBook.new(game, dir, PageStaging.of(String(kind.row["staging"]), _aspect()))
		b.seed = seed_value
		b.build()
		b.speech = _speech
		pages.hold(b, root)
	for d: Dictionary in _events():
		var id := int(d["id"])
		var pic := int(d.get("pic", 0))
		var name := String(d.get("figure", ""))
		var life: StoodPieces.Life = alive.get(name)
		match String(d.get("kind", "")):
			"map":
				for k: String in alive:
					(alive[k] as StoodPieces.Life).ends.append(id)
				alive.clear()
				map = maps[pic - 1] if pic >= 1 and pic <= maps.size() else {}
				if not map.is_empty():
					shown.lay(id, sat.lies(map), _map_look(map, pic), root)
			"place":
				if not map.is_empty():
					alive[name] = _place(d, map, minis)
			"move":
				if life != null:
					life.step(id, StoodPieces.MOVE, sat.square(map, d.get("to", [0, 0])))
			"fall":
				if life != null:
					life.step(id, StoodPieces.FALL)
			"rise":
				if life != null:
					life.step(id, StoodPieces.RISE)
			"remove":
				if life != null:
					life.ends.append(id)
					alive.erase(name)
			"reveal":
				if pic >= 1 and pic <= (game.get("reveals", []) as Array).size():
					shown.hold(id, _picture("reveal", pic), root)
			"picture":
				pages.add(id, pic, _picture("page", pic) if not composed else null, root)
			"roll":
				throws.add(id, String(d.get("who", "")), (d.get("thrown", []) as Array).map(_thrown), bool(d.get("hidden", false)),
					ways.get(id, []), root)


## One thrown as its prop is printed: what it is, and which face came up.
static func _thrown(th: Dictionary) -> Dictionary:
	var shape := int(th["shape"])
	return {"kind": shape, "face": int(th["face"]),
		"printed": Array(RollNotation.printed(shape, int(th.get("sides", shape)), th.get("labels", PackedStringArray())))}


func _map_look(map: Dictionary, pic: int) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = MAP
	var tex := _picture("map", pic)
	if tex != null:
		mat.set_shader_parameter("painting", tex)
		mat.set_shader_parameter("painted", true)
	var size: Array = map.get("size", [20, 14])
	mat.set_shader_parameter("squares", Vector2(float(size[0]), float(size[1])))
	mat.set_shader_parameter("grid", bool(map.get("grid", true)))
	return mat


## The session's modeled figures, by name, and what they are made of.
func _modeled() -> Dictionary:
	var m: Variant = _read_json("models") if not _board().is_empty() else null
	return m if m is Dictionary and (m as Dictionary).get("figures") is Dictionary else {"figures": {}}


func _place(d: Dictionary, map: Dictionary, minis: Dictionary) -> StoodPieces.Life:
	var life := StoodPieces.Life.new()
	life.name = String(d.get("figure", ""))
	life.placed = int(d["id"])
	life.walks = bool(map.get("model", false))
	life.from = kind.sat.square(map, d["at"])
	life.cell = kind.sat.cell(map)
	var owner := String(d.get("owner", ""))
	var color := Color.from_string(String(((game.get("dice", {}) as Dictionary).get(owner, {}) as Dictionary).get("color", "")),
		Color(0.22, 0.2, 0.2))
	var raw: Variant = (minis["figures"] as Dictionary).get(life.name)
	var built := _model(life.name, raw, minis.get("materials", {})) if raw is Dictionary else {}
	if built.is_empty():
		var w := kind.sat.figure_wide(map)
		pieces.card(life, Vector2(w, w * kind.sat.figure_tall), _picture("figure", int(d.get("pic", 0))), color)
	else:
		pieces.model(life, built["node"], color if not owner.is_empty() else null)
	root.add_child(life.node)
	pieces.lives.append(life)
	return life


func _model(name: String, raw: Dictionary, materials: Dictionary) -> Dictionary:
	var thing := raw.duplicate(true)
	thing["name"] = name
	var safe := Props.sanitize({"things": [thing], "materials": materials}, [])
	if (safe["things"] as Array).is_empty():
		return {}
	var built := Props.build((safe["things"] as Array)[0], safe["materials"], hash([seed_value, name, "mini"]))
	_models[name] = PropRig.new(built)
	return built


## The flames of the models - the board's places, the modeled figures - lit as any set's are, beside the set's own.
func _light_models() -> void:
	if _land != null:
		for name: Variant in _land.places:
			_models[String(name)] = (_land.places[name] as Dictionary)["rig"]
	var burning: Array = []
	for name: String in _models:
		SetFlames.add(burning, name, (_models[name] as PropRig).built)
	_flames.build(burning, root, seed_value, "game", Flame.LAYERS - 1)
	_flames.ease()


## Picture [param pic] of its [constant FILES] sort, or null where there is none yet.
func _picture(sort: String, pic: int) -> ImageTexture:
	var path := dir.path_join(String(FILES[sort]) % pic)
	if not _pictures.has(path):
		var img := Image.load_from_file(path) if not dir.is_empty() and FileAccess.file_exists(path) else null
		if img != null and not img.is_empty():
			img.generate_mipmaps()
			_pictures[path] = ImageTexture.create_from_image(img)
		else:
			_pictures[path] = null
	return _pictures[path]


## What a throw bounces off: everything stood on this top, as the work has it.
func _solids() -> Array:
	var out: Array = [kind.land.solid()] if _land != null else []
	for ti in work.things.size():
		var tm: TriangleMesh = work._mesh_of(ti)
		if tm != null:
			var faces := tm.get_faces()
			for i in faces.size():
				faces[i] = faces[i] / Work.RAY_SCALE
			out.append({"faces": faces})
	return out


func _ground(p: Vector2) -> float:
	return _land.height_at(p.x, p.y) if _land != null else 0.0


func _blocks(eye: Vector3, at: Vector3) -> bool:
	return _land != null and _land.blocks(eye, at)


# --- when


## When each event was reached: the placed marks of the reading ([method ReadingFollower.place]), each naming an event as the work's
## members say; the opening is the first that begins the `intro` beat. One whose opening the voice has not reached yet holds the top
## until it does; one with no opening at all holds nothing; marks that are the session's events alone keep the opening there was. Asked
## again every sentence of a live reading.
func schedule(sched: Array) -> void:
	times = {}
	var opened := INF
	var opens := false
	var whole := false
	for e: Dictionary in sched:
		var a: Dictionary = e["a"]
		var id: Variant = work.event_of(a)
		if id != null:
			times[int(id)] = float(e["t0"])
			continue
		whole = true
		if work.beat_of(a) == "intro":
			opens = true
			opened = minf(opened, float(e["t0"]))
	if whole:
		film.opened = opened if opens else -INF
	_reached()


func _when(id: int) -> float:
	return float(times.get(id, INF))


## The cameras and the pages worked out from when each event was reached.
func _reached() -> void:
	_plan()
	pages.calls.clear()
	for d: Dictionary in _events():
		if String(d.get("kind", "")) == "board" or (String(d.get("kind", "")) in ["roll", "move"] and watched(d)):
			if times.has(int(d["id"])):
				pages.calls.append(_when(int(d["id"])))
	for p in pages.pages:
		p.reached = _when(p.event)
	pages.time(film.opening_end())


## Whether the view comes back from the pages for event [param e]: as the one running it said, or - unsaid - every throw but one behind
## the screen.
static func watched(e: Dictionary) -> bool:
	if e.has("watch"):
		return bool(e["watch"])
	return String(e.get("kind", "")) == "roll" and not bool(e.get("hidden", false))


func _plan() -> void:
	var turns: Array[FilmedTop.Turn] = []
	var walks: Array[FilmedTop.Walk] = []
	for d: Dictionary in _events():
		var what := String(d.get("kind", ""))
		if not times.has(int(d["id"])):
			continue
		if what in ["turn", "roll"]:
			turns.append(FilmedTop.Turn.of(_when(int(d["id"])), String(d.get("who", ""))))
		elif what == "move" and bool(_board().get("model", false)):
			var w := FilmedTop.Walk.new()
			w.t = _when(int(d["id"]))
			w.name = String(d.get("figure", ""))
			w.from = kind.sat.square(_board(), d.get("from", [0, 0]))
			w.to = kind.sat.square(_board(), d.get("to", [0, 0]))
			w.takes = pieces.walk_takes(w.from.distance_to(w.to))
			walks.append(w)
	film.aspect = _aspect()
	var feed: ShowFeed = format.feed if format != null else null
	film.plan(film.listed(Cameras.sanitize(feed.cameras if feed != null else [], true, format.key if format != null else "")),
		throws.rested(int(film.row["rests"]["most"])), turns, walks)


# --- at a moment


## The words heard so far, `[{text, t0, t1, speaker}]`, and their phones, `[{p, t0, t1}]`, on a clock [param offset] behind the show's:
## who says what when, for the book's pages. Only what is new is read ([method Speech.take]).
func hear(words: Array, phones: Array, offset := 0.0) -> void:
	_speech.take(words, phones)
	if pages.book != null:
		pages.book.heard_offset = offset
		pages.book.heard(words, phones)


func tick(t: float) -> void:
	if root == null:
		return
	throws.tick(t)
	var s := shot(t)
	_flames.heed(format)
	_flames.tick(t)
	pieces.tick(t)
	shown.tick(t, s, film.aspect)
	pages.tick(t, s, film.head_lens, film.aspect)
	if _mini != null:
		_mini.before(s, film.aspect)


func shot(t: float) -> EyeShot:
	film.aspect = _aspect()
	return film.shot(t)


## Where the camera is at [param t]: [param base], the view from the head, with each camera's moments laid over it.
func shot_at(t: float, base: Transform3D) -> Transform3D:
	film.head = base
	return shot(t).transform()


## The lens at [param t] (degrees).
func fov_at(t: float) -> float:
	return shot(t).fov


## The frame it is shown in, width over height, as the format answers it; 16:9 for none.
func _aspect() -> float:
	return float(format.asked("aspect", [], 16.0 / 9.0)) if format != null else 16.0 / 9.0


func report() -> String:
	return "played: %d maps, %d figures, %d pictures, %d %spages, %d throws, %d camera moments%s; record %s" \
		% [shown.laid.size(), pieces.lives.size(), shown.held.size(), pages.pages.size(), "cut-out " if pages.book != null else "",
		throws.throws.size(), film.wants.size(), ", a model's board" if _land != null else "",
		"ready" if throws.ready() else ("failed" if throws.failed else "not yet")]
