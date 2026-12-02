extends FormatPart
class_name DeskPart

## DeskPart - a desk under a lamp, its page on it ([PagePart], the format's `page`), and the camera on the line the pen writes
## while the voice reads aloud what it writes (next/desk.md): the base a Letter is written at ([LetterPart]). No row of [constant
## Format.REGISTRY] names it.
##
## Draws from the reading's document (`_subs.document`): `source` (the words with the pen's marks, [DeskScript]), `desk`
## (every formula as TeX laid it out, `ink`, and the hand's `seed`), `title` and `byline`, laid out on the page when the page asks
## (`writing_lay_out`; a letter or an episode beside it lays out its own, `desk_ensure_doc`). Opens and closes as the card table
## does ([ShowOpening]): the name over the desk far out of focus while the intro holds, focus pulled at the first word, black a
## beat after the last.
##
## The pen writes what the voice says, as it says it: when each action is done, against the words, is its pen part's plan
## ([PenPart]), and the page shows it - the ink at the plan's moment, the pen picked up and set down, the pages turned. The desk
## frames it: the camera on the line being written, a pure function of the voice's time but for its springs, so a seek lands on
## the page as it was and the camera alone eases. A reading started mid-way begins where its first words are (`start_words`).
##
## The pad: a legal pad page (8.5 x 11 in), ruled, filled top to bottom ([method DeskScript.lay_out]) and turned only when
## the next item would run off the foot ([LegalPad]). Each episode's desk is its own ([DeskLook], from the seed), lit by the
## room and candles ([DeskLight]), its look set from its number and what was chosen for it ([method set_look]). The camera is the
## book's kind ([BookCameraPart]): a long lens from high and a little in front, wide over the intro and a page turn, closer while
## the pen writes (its `wide` and `close` settings), slowly by the follow every flown camera has ([CameraFollow]), with a wander
## over minutes. It answers how long its framing looks ahead (`camera_lead`), which the page picks the pen up after, and where it
## aims (`camera_aim`).

## Its framings: how far the camera stands from the page and how high it looks down (meters away, degrees above the desk) - wide
## over the intro, a turn and the close, close while the pen writes ([method _tick_camera]).
const FIELDS := {
	"wide": {"label": "Wide", "type": "map", "default": {"dist": 1.45, "pitch": 74.0},
		"blurb": "The camera's wide framing, the whole pad with the desk round it: `{dist, pitch}` (meters from the page, degrees above the desk)."},
	"close": {"label": "Close", "type": "map", "default": {"dist": 0.82, "pitch": 79.0},
		"blurb": "The camera's close framing, on the line being written: `{dist, pitch}`."},
}

# What it reads of the format it is a part of ([Format]): asked of it, never held.
var parts: Array[FormatPart]:
	get:
		return format.parts
	set(x):
		format.parts = x


var world_env: Environment:
	get:
		return format.world_env
	set(x):
		format.world_env = x


var world_root: Node3D:
	get:
		return format.world_root
	set(x):
		format.world_root = x


var world_camera: Camera3D:
	get:
		return format.world_camera
	set(x):
		format.world_camera = x


var world_set: Dictionary:
	get:
		return format.world_set
	set(x):
		format.world_set = x


var key:
	get:
		return format.key
	set(x):
		format.key = x


var feed: ShowFeed:
	get:
		return format.feed
	set(x):
		format.feed = x


func part(script: Script) -> FormatPart:
	return format.part(script)


func camera_follow() -> Dictionary:
	return format.camera_follow()


func where(role: String) -> Vector3:
	return format.where(role)


func answerer(what: String) -> Object:
	return format.answerer(what)


func now() -> float:
	return format.now()


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs)


## The page's canvas (an 8.5 x 11 sheet), in its pixels: what the camera frames on it.
const PW := LegalPad.PW
const PH := LegalPad.PH
## The camera: a long lens (a wide one stood close bends the page's lines), wide enough to hold the whole pad with room
## round it, closer while the pen writes ([constant FIELDS] `wide` and `close`); mostly looking down.
const VFOV := 20.0
## The widest any desk is framed (its `wide` by default): what its light is stood for, so a lamp out of that shot is out of
## every shot ([DeskLight]).
const WIDEST := {"dist": 1.45, "pitch": 74.0}
## The room's light where the desk's look writes none ([DeskLight]): a warm gray.
const AMBIENT := Color(0.55, 0.5, 0.45)
const AMBIENT_ENERGY := 0.35
const YAW_SPREAD := 4.0
const YAW_WANDER := 1.5
const ROLL_SPREAD := 1.0
const TILT_SPREAD := 1.5
const ANGLE_SLOW := 3.0
## How long the framing looks ahead of the pen, as the book's does (springs make every move late).
const CAM_LEAD := 2.0
## A page turn is seen whole: the camera stands back this long before it (its springs are slow) and aims this far down the
## page, so the pad's head, where the page goes round, is in the shot.
const TURN_BACK := 3.0
const TURN_AIM := 0.36

var _subs = null
var _doc_key := ""
## The page the desk's camera frames ([PagePart], the format's `page`): what it has laid out, and the moment it is at.
var pg: Object:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg
var _pg: Object = null
## The hand's seed and the desk's look ([method DeskLook.of]: its colors and what is on it, from the episode's seed): the page's,
## which it is drawn in.
var _seed: int:
	get:
		return pg._seed
	set(x):
		pg._seed = x
var look: Dictionary:
	get:
		return pg.look
	set(x):
		pg.look = x
## The moment the reading is at, as the page has it.
var _now: float:
	get:
		return pg._now
var _cam_last := -1.0               # the moment the camera last framed: a jump past a second snaps it
var _snap := true

var _root3: Node3D
var _cam: Camera3D
var _attrs: CameraAttributesPractical
var _env: Environment

## The desk's top and the things on it: its set as its [SetPart] last stood it ([method set_stood]), null before.
var _desk: Node3D:
	get: return world_set["root"] if is_instance_valid(world_set.get("root")) else null
## The desk's light beyond its lamp: the room's and the candles' ([DeskLight]).
var _light := DeskLight.new()
## What is round the desk, as the document's Environment chooses it ([Surroundings], made safe; [method set_environment]): how
## bright, how strongly its lamp and each kind of candle shine, shafts of light through the haze, what drifts in the air. Its
## light preset is the desk's mood ([method DeskLook.picks_of]).
var environment := Surroundings.sanitize({})
## What the Environment dresses round the desk is its definition's [EnvironmentPart] (its exposure, the lamp's and candles'
## shares, shafts of light, fog and what drifts in the air): its shafts and air as a test reads them.
var _rays: Node3D:
	get: return _env_rig().rays.root if _env_rig() != null and _env_rig().rays != null else null
var _air: Effects.Air:
	get: return _env_rig().air if _env_rig() != null else null
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _dressed := -1                 # the seed the desk was last dressed for
## What was chosen for the desk as it was last dressed ([method set_look]).
var picks := {}
# the camera: where each channel is, as its follow has it ([CameraFollow]: aim, distance, pitch; yaw and roll slower)
var _follow := CameraFollow.new([1.0, 1.0, 1.0, ANGLE_SLOW, ANGLE_SLOW])
var _c_aim := Vector3.ZERO
var _c_dist := 1.45
var _c_pitch := 74.0
var _c_yaw := 0.0
var _c_roll := 0.0


# --- mount -------------------------------------------------------------------------------

func mount(st: SubViewport) -> void:
	_light.format = self
	_light.widest = WIDEST
	_light.vfov = VFOV
	_build_world()
	# the name in the pad's own ink: the card table's light name is cream on cream over the paper; dark, its shade turns light
	# round it
	_tint_title()
	_dress()


# --- what is round the desk ---------------------------------------------------------------------------------------------

## Where a desk with no window's light takes its shafts from is its EnvironmentPart's `rays_from` (data/formats/): high on the
## writer's left, as its lamp is.

## The rig its EnvironmentPart dresses with (null before the desk's world stands, or for a desk built with no definition).
func _env_rig() -> EnvironmentRig:
	var p = format.part_by("environment")
	return p.rig() if p != null else null


## What the desk's look hands its EnvironmentPart ([method EnvironmentPart._inputs]): the desk's top the air and the shafts are
## over, its mood's light, the way through its window to the light, the wide framing its air is laid out for and its lens - none
## of the look's before it has one.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var out := {"offset": Vector3(0.0, LegalPad.DESK_Y, 0.0), "ready": not look.is_empty(), "fov": VFOV}
	if not look.is_empty():
		out["own_preset"] = String(look.get("mood", "lamplight"))
		out["sun"] = (look.get("light", {}) as Dictionary).get("sun")
		out["camera"] = _wide_camera()
	return out


## The desk's own lights as the environment tunes them ([member EnvironmentRig.tune_own]): the lamp and each kind of candle.
func environment_tune() -> void:
	_shine_lamp()


## The document's environment ([param env], made safe): the desk lit and dressed again as it says where it changed. Its light
## preset reaches the desk as its mood, through the picks ([method DeskLook.picks_of]).
func set_environment(env: Dictionary) -> void:
	if env == environment:
		return
	environment = env
	_dress_environment()


## The lamp at its share of the desk's mood and of the environment's tuning of it (`lamp`), and each kind of candle at its share.
func _shine_lamp() -> void:
	DeskKit.shine_lamp(_lamp, _light, look, environment)


## What is round the desk as [member environment] says ([EnvironmentRig]): its motes spread over the desk as the wide framing sees
## it, never over wherever the camera happens to be (on first dressing it is placed nowhere yet, and every mote would be put in
## the middle of its region).
func _dress_environment() -> void:
	var p = format.part_by("environment")
	if p != null:
		p.dress(environment)


## The desk's world is its definition's [WorldPart] (data/formats/): the root, the environment and the eye; its lamp and fill

## The desk's world is its definition's [WorldPart] (data/formats/): the root, the environment and the eye; its lamp and fill
## stand in it here, beside the page's pad and pen ([PagePart]).
func _build_world() -> void:
	_root3 = world_root
	_env = world_env
	_cam = world_camera
	_attrs = _cam.attributes as CameraAttributesPractical
	# the lamp, up and to the left of the pad, so the pen's shadow falls across the page to the right; where exactly, how
	# warm and how bright are the desk's look's
	_lamp = SpotLight3D.new()
	_lamp.spot_range = 4.0
	_lamp.spot_angle = 42.0
	_lamp.spot_angle_attenuation = 1.4
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.005
	_lamp.shadow_normal_bias = 0.15
	_lamp.shadow_blur = ShadowFilter.blur(2.8)
	_root3.add_child(_lamp)
	_fill = DirectionalLight3D.new()
	_fill.light_energy = 0.18
	_root3.add_child(_fill)
	_fill.rotation_degrees = Vector3(-60.0, 35.0, 0.0)


## The desk dressed in [member look]: the page and its pen ([method PagePart.take_look]), its top, the pad and the things on it,
## the lamp and the title's ink - once for each seed, as a lesson is loaded.
func _dress() -> void:
	if _root3 == null or _dressed == _seed:
		return
	_dressed = _seed
	pg.take_look()
	var lamp: Dictionary = look["lamp"]
	_lamp.light_color = lamp["color"]
	_shine_lamp()
	_lamp.position = lamp["at"]
	_lamp.look_at_from_position(_lamp.position, Vector3(0.02, 0.0, 0.02), Vector3.UP)
	_fill.light_color = look["fill"]
	_env.ambient_light_color = AMBIENT
	_env.ambient_light_energy = AMBIENT_ENERGY
	_dress_environment()
	# the top, the pad the page is written on and the things round it: the desk's set ([SetPart], its generator [DeskLook]),
	# stood off the app's thread; lit as it lands
	var sp = format.part_by("set")
	if sp != null:
		sp.generate({"look": look, "seed": _seed, "face": LegalPad.DESK_Y, "pad": pg.pad()})
	_tint_title()


## The desk's look from its number [param desk] and what was chosen for it ([param picks]: [method DeskLook.picks_of]), with
## [param pens] lying by the pad where it names more than none ([method DeskLook.pen_rest]), dressed again where they changed. A
## letter and an episode each set their desk here.
func set_look(chosen: Dictionary, desk: int, pens := 0) -> void:
	if chosen != picks or (pens > 0 and pens != int(look.get("pens", 1))):
		_dressed = -1
	picks = chosen
	_seed = desk
	look = DeskLook.of(_seed, chosen, DeskLook.told_by(format))
	if pens > 0:
		look["pens"] = pens
	_dress()


## The desk's set has stood ([SetPart]): the room's light and the candles that burn on it ([DeskLight]), the old flat fill only
## where the look writes no room, each candle at its share, and what casts a candle's shadow cut fine enough for its paraboloids
## ([ShadowCasters], [method Flame.shadow]).
func set_stood(stood: Dictionary) -> void:
	_light.build(look, (stood.get("generated", {}) as Dictionary).get("lit", []), _seed)
	_fill.visible = not _light.lights_room()
	_shine_lamp()
	ShadowCasters.cut_under(_root3)



## A session begins: the camera snaps to its first framing (the page takes the session's seed).
func begin_session() -> void:
	_snap = true


func release() -> void:
	_subs = null
	_doc_key = ""


# --- the Format contract --------------------------------------------------------------------

## The words stay the overlay's to show: the document is read for the page ([method writing_lay_out]).
func bind_captions(subs) -> bool:
	_subs = subs
	_doc_key = ""
	return false


## Its frame before its parts' (the page's is before it: the document laid out, the moment taken): a jump of more than a second
## snaps the camera.
func before_advance(_features, _delta: float, _bookend: float) -> void:
	if absf(_now - _cam_last) > 1.0:
		_snap = true
	_cam_last = _now


## ...and after them (the page's before it: the words taken, the pages shown, the pen placed): the camera and the light.
func after_advance(delta: float) -> void:
	_tick_camera(delta)
	_light.tick(_now)


func _exit_tree() -> void:
	_light.release()


## (asked of the part that answers `desk_end_fade`, else the desk's own, [method _end_fade_own])
func _end_fade() -> float:
	var by := _answer("desk_end_fade")
	return by.call("desk_end_fade") if by != null else _end_fade_own()


## The close: 1 until the lesson is over, then down to black over the outro ([method ShowOpening.end_fade]).
func _end_fade_own() -> float:
	return ShowOpening.end_fade(_now, spine().follower, spine().spoken_n, feed.tail())


## The lesson opens a settle before its first word, which the pen's first dictation is ([method Openings.settle]: the
## desk seen sharp, the name gone, before the teacher speaks): INF until it is heard.
## The opening part's answers ([OpeningPart]): where the settle before the lesson begins, and the words as the desk follows them.
func opening_held_at() -> float:
	return _opening()


## The name in the pad's own ink ([member look], [OpeningPart]).
func _tint_title() -> void:
	var op = format.part_by("opening")
	if op != null and op.title() != null and look.has("ink"):
		op.title().ink = look["ink"]


## The spine that follows the words ([SpinePart]): its definition's, or, for a desk made bare (a test's), one stood up as its
## [method definition] has it.
func spine():
	if _spine == null or not is_instance_valid(_spine):
		_spine = format.part_by("spine")
	return _spine


## The part that answers desk question [param q] (a letter's, an episode's: its method of that name), null where none does and
## the desk's own stands - asked of the format once and kept.
func _answer(q: String) -> Object:
	if not _answers.has(q):
		_answers[q] = answerer(q)
	return _answers[q]


var _answers := {}


## This desk, for a part that answers its questions ([method _answer]) and reads what it has laid out.
func the_desk() -> Object:
	return self


## The pen part ([PenPart]): when the pen does each thing, against the words - the plan this desk shows.
func pen():
	if _pen_part == null or not is_instance_valid(_pen_part):
		_pen_part = format.part_by("pen")
	return _pen_part


var _spine: FormatPart = null
var _pen_part: FormatPart = null


## (asked of the part that answers `desk_opening`, else the desk's own, [method _opening_own])
func _opening() -> float:
	var by := _answer("desk_opening")
	return by.call("desk_opening") if by != null else _opening_own()


func _opening_own() -> float:
	var t: float = pen()._word_t0(0)
	return t - Openings.settle(t) if t < INF else INF


## How long the framing looks ahead of what it frames ([constant CAM_LEAD]): the page's pen is picked up once it has had it.
func camera_lead() -> float:
	return CAM_LEAD


## Where the camera aims now, in the world: what its follow has it look at.
func camera_aim() -> Vector3:
	return _c_aim


# --- the document ------------------------------------------------------------------------------

## The page laid out again where the document changed (the page asks it each frame): asked of the part that answers
## `desk_ensure_doc`, else the desk's own lesson ([method _take_doc_own]).
func writing_lay_out() -> void:
	var by := _answer("desk_ensure_doc")
	if by != null:
		by.call("desk_ensure_doc")
	else:
		_take_doc_own()


func _take_doc_own() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	if not _doc_key.is_empty() and not doc_changed(_subs):
		return
	var d: Dictionary = _subs.document
	var src := String(d.get("source", ""))
	var desk: Dictionary = d.get("desk", {}) if d.get("desk") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var key := "%d|%s|%d|%s" % [src.hash(), String(desk.get("dir", "")), int(desk.get("seed", 0)),
		" ".join(start)]
	if key == _doc_key:
		return
	_doc_key = key
	load_lesson(src, desk, start, int(d.get("start_index", -1)))


## Load a lesson: [param source] (the lesson's text, the pen's marks in it) and [param desk] (`{ink, seed}` - the typeset
## items and the hand's seed); for a reading started mid-way, its first words [param start] (normalized), [param near] the
## index they are about. Public for a test, which hands it one by hand.
func load_lesson(source: String, desk: Dictionary, start := PackedStringArray(), near := -1) -> void:
	_seed = int(desk.get("seed", _seed))
	look = DeskLook.of(_seed, DeskLook.picks_of({}, environment), DeskLook.told_by(format))
	_dress()
	var typeset: Dictionary = desk.get("ink", {}) if desk.get("ink") is Dictionary else {}
	var records := {}
	for r in typeset.get("items", []):
		if r is Dictionary and bool((r as Dictionary).get("ok", false)):
			records[String((r as Dictionary)["id"])] = r
	var outlines: Dictionary = typeset.get("fonts", {}) if typeset.get("fonts") is Dictionary else {}
	pg._strokes = {}
	var lengths := {}
	for id in records:
		var got := Ink.strokes_of(records[id], _seed, outlines)
		var sched := Ink.schedule(got["strokes"], _seed)
		pg._strokes[id] = sched
		lengths[id] = float(sched["length"])
	pg._records = records
	var parsed: Dictionary = DeskScript.parse(source, lengths, records)
	pg._actions = parsed["actions"]
	_begin(parsed["spoken"], start, near, func() -> PackedFloat32Array: return DeskScript.word_starts(parsed))


## The desk begun again on the page's actions, read as [param spoken] (every spoken word, normalized): the voice followed on
## those words - from [param start]'s run, near word [param near], for a reading started mid-way, each word's time from the
## top then [param est_of] (`() -> PackedFloat32Array`, asked only then) - and the plan, the pages and the camera from
## nothing. A lesson, a letter and an episode each lay out their actions and begin here.
func _begin(spoken: PackedStringArray, start: PackedStringArray, near: int, est_of: Callable) -> void:
	var from := WordMatch.find_run(spoken, start, near) if not start.is_empty() else -1
	spine().follow_words(spoken, PackedByteArray(), from, est_of.call() if from > 0 else PackedFloat32Array(), 0.0, false,
		not start.is_empty())
	pg.begin()
	_snap = true


# --- the camera -------------------------------------------------------------------------------

## (asked of the part that answers `desk_framing`, else the desk's own, [method _framing_own])
func _framing() -> Dictionary:
	var by := _answer("desk_framing")
	return by.call("desk_framing") if by != null else _framing_own()


## The framing's target at [member _now]: how close (0 wide, 1 local) and where on the page. Wide until
## the lesson opens, as a page turns and once the last word is said; local on the line being written -
## looked for [constant CAM_LEAD] ahead, the springs being late.
func _framing_own() -> Dictionary:
	var k := 0.0
	var turn := false
	var line := Vector2(PW * 0.5, PH * 0.5)
	var opening := _opening()
	# close once the lesson has opened and the pen is picked up for its first stroke (the springs given their lead); wide
	# through talk before it
	if opening < INF and _now > opening - 1.0 and _now > pg._pick_up().x - CAM_LEAD:
		k = 1.0
	var ahead := _now + CAM_LEAD
	var page: int = pg._pages().x
	# the page's actions and the next's - an earlier page's frame nothing and turned long ago
	for i in pg._page_actions(page) + pg._page_actions(page + 1):
		var a: Dictionary = pg._actions[i]
		var start := float(pen()._plan[i]["start"])
		var ta := float(pen()._plan[i]["turn_at"])
		if ta < INF and _now > ta - TURN_BACK and _now < ta + PenPlan.TURN + 0.3:
			k = 0.0         # a turn, though what it turns for begins further ahead
			turn = true
		if start == INF or start > ahead:
			break
		if String(a["kind"]) == "point":
			# a point is framed on what it points at
			var b: Rect2 = pg.target_box(a)
			if b.size.x >= 0.0 and int(a["page"]) == page:
				line = b.get_center()
			continue
		if int(a["page"]) == page and a.has("at"):
			# a drawing is framed on its middle; a line of writing, on its baseline
			var up := float(a.get("h", 0.0)) * 0.5 if String(a["kind"]) == "draw" else 0.0
			line = Vector2((a["at"] as Vector2).x + float(a["w"]) * 0.5, (a["at"] as Vector2).y - up)
	if _ended():
		k = 0.0
	return {"k": k, "line": line, "turn": turn}


## (asked of the part that answers `desk_ended`, else the desk's own, [method _ended_own])
func _ended() -> bool:
	var by := _answer("desk_ended")
	return by.call("desk_ended") if by != null else _ended_own()


## Is the lesson over at [member _now] - its last word said?
func _ended_own() -> bool:
	var known = spine().follower.known_last()
	return spine().spoken_n > 0 and known >= spine().spoken_n - 1 and _now > spine().follower.st1[known]


func _tick_camera(delta: float) -> void:
	var f := _framing()
	var k := float(f["k"])
	var line: Vector2 = f["line"]
	# the whole pad, its binding too, with the desk round it - and as a page turns, its head, where
	# the page goes over and round
	var wide_aim: Vector3 = pg._world(Vector2(PW * 0.5, PH * (TURN_AIM if bool(f["turn"]) else 0.45)), 0.0)
	# local: the line being written, held a little below the frame's middle, never off the pad (as high as the framing's
	# `top` of it allows, 0.3 for none)
	var local_aim: Vector3 = pg._world(Vector2(clampf(line.x, PW * 0.35, PW * 0.65),
		clampf(line.y + 60.0, PH * float(f.get("top", 0.3)),
		PH * 0.72)), 0.0)
	var aim := wide_aim.lerp(local_aim, k)
	var page: int = pg._pages().x
	var wide: Dictionary = _wide_frame()
	var close: Dictionary = _local_frame()
	var w := _wander_time()
	var yaw := (_hash01(page, 41) - 0.5) * 2.0 * YAW_SPREAD + sin(w * 0.021 + float(_seed % 97)) * YAW_WANDER
	var pitch := lerpf(float(wide["pitch"]), float(close["pitch"]), k) \
		+ (_hash01(page, 67) - 0.5) * 2.0 * TILT_SPREAD + sin(w * 0.029 + 1.3) * 0.8
	var dist := lerpf(float(wide["dist"]), float(close["dist"]), k) * (1.0 + 0.012 * sin(w * 0.033 + 2.1))
	var roll := (_hash01(page, 53) - 0.5) * 2.0 * ROLL_SPREAD + sin(w * 0.047 + 0.7) * 0.5
	_follow.configure(camera_follow())
	var to := [aim, dist, pitch, yaw, roll]
	if _snap:
		_snap = false
		_follow.snap(to)
	var c := _follow.step(to, delta, _cam.position, _camera_pace())
	_c_aim = c[0]
	_c_dist = c[1]
	_c_pitch = c[2]
	_c_yaw = c[3]
	_c_roll = c[4]
	var p := deg_to_rad(_c_pitch)
	var y := deg_to_rad(_c_yaw)
	var dir := Vector3(sin(y) * cos(p), sin(p), cos(y) * cos(p))
	_cam.position = _c_aim + dir * _c_dist
	_cam.look_at(_c_aim, Vector3.UP)
	_cam.rotate_object_local(Vector3.FORWARD, deg_to_rad(_c_roll))


## The camera's wide framing ([constant FIELDS] `wide`).
func _wide_frame() -> Dictionary:
	return setting("wide")


## Where the camera stands in its wide framing, unturned: over the whole pad, as [method _tick_camera] frames it.
func _wide_camera() -> Transform3D:
	var aim: Vector3 = pg._world(Vector2(PW * 0.5, PH * 0.45), 0.0)
	var wide := _wide_frame()
	var p := deg_to_rad(float(wide["pitch"]))
	var eye := aim + Vector3(0.0, sin(p), cos(p)) * float(wide["dist"])
	return Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)


## ...and its close one (`close`).
func _local_frame() -> Dictionary:
	return setting("close")


## (asked of the part that answers `desk_wander_time`, else the desk's own, [method _wander_time_own])
func _wander_time() -> float:
	var by := _answer("desk_wander_time")
	return by.call("desk_wander_time") if by != null else _wander_time_own()


## The time the camera's slow wander is read at: now.
func _wander_time_own() -> float:
	return _now


## (asked of the part that answers `desk_camera_pace`, else the desk's own, [method _camera_pace_own])
func _camera_pace() -> float:
	var by := _answer("desk_camera_pace")
	return by.call("desk_camera_pace") if by != null else _camera_pace_own()


## What the camera's follow makes of this moment ([method CameraFollow.step]: under 1 quicker): the desk's is its own pace.
func _camera_pace_own() -> float:
	return 1.0


static func _hash01(page: int, salt: int) -> float:
	return float(absi(hash(["desk-cam", page, salt])) % 10007) / 10006.0
