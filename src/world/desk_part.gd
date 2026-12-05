extends FormatPart
class_name DeskPart

## DeskPart - a desk under a lamp, its page on it ([PagePart], the format's `page`), and the camera on the line the pen writes
## while the voice reads aloud what it writes (next/desk.md): the base a Letter is written at ([LetterPart]). No row of [constant
## Format.REGISTRY] names it.
##
## Draws from the reading's document (its [member state]'s `subs`, [DeskState]): `source` (the words with the pen's marks,
## [DeskScript]), `desk` (every formula as TeX laid it out, `ink`, and the hand's `seed`), `title` and `byline`, laid out on the
## page when the page asks (`writing_lay_out`; a letter or an episode beside it lays out its own, `desk_ensure_doc`). Opens and
## closes as the card table does ([ShowOpening]): the name over the desk far out of focus while the intro holds, focus pulled at
## the first word, black a beat after the last.
##
## The pen writes what the voice says, as it says it: when each action is done, against the words, is its pen part's plan
## ([PenPart]), and the page shows it - the ink at the plan's moment, the pen picked up and set down, the pages turned. The desk
## frames it: the camera on the line being written, a pure function of the voice's time but for its springs, so a seek lands on
## the page as it was and the camera alone eases. A reading started mid-way begins where its first words are (`start_words`).
##
## The pad: a legal pad page (8.5 x 11 in), ruled, filled top to bottom ([method DeskScript.lay_out]) and turned only when
## the next item would run off the foot ([LegalPad]). Each episode's desk is its own ([DeskLook], from the seed), lit by the
## room and candles ([DeskLight]), its look set from its number and what was chosen for it ([method set_look]). It frames the
## page for its page camera ([PageCameraPart], answering `page_shot`): a long lens from high and a little in front, wide over the
## intro and a page turn, closer while the pen writes (its `wide` and `close` settings) - the camera moves it, slowly, by the
## format's row. It answers how long its framing looks ahead (`camera_lead`: as far as the camera looks), which the page picks
## the pen up after.

## Its framings: how far the camera stands from the page and how high it looks down (meters away, degrees above the desk) - wide
## over the intro, a turn and the close, close while the pen writes ([method _frame_page]).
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


var key: String:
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
## A page turn is seen whole: the camera stands back this long before it (its springs are slow) and aims this far down the
## page, so the pad's head, where the page goes round, is in the shot.
const TURN_BACK := 3.0
const TURN_AIM := 0.36

## What the parts beside it lay their page out from ([DeskState]): the reading, the document last laid out, what is round the
## desk and what was chosen for it; the reading as this part's own name too (a test's).
var state := DeskState.new()
var _subs: Object:
	get: return state.subs
	set(x): state.subs = x
## The page the desk's camera frames ([PagePart], the format's `page`), and what it shares ([PageState]): what it has laid out,
## and the moment it is at.
var pg: FormatPart:
	get:
		if (_pg == null or not is_instance_valid(_pg)) and format != null:
			_pg = format.part_by("page")
		return _pg

var _pg: FormatPart = null
var page_st: PageState
## The pen's plan ([PenState]) and the spine's words ([SpineState]), each taken once.
var pen_st: PenState
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	page_st = PageState.of(format)
	pen_st = PenState.of(format)
	spine_st = SpineState.of(format)

## The hand's seed and the desk's look ([method DeskLook.of]: its colors and what is on it, from the episode's seed): the page's,
## which it is drawn in.
var _seed: int:
	get: return page_st.seed
	set(x): page_st.seed = x
var look: Dictionary:
	get: return page_st.look
	set(x): page_st.look = x
## The moment the reading is at, as the page has it.
var _now: float:
	get: return page_st.now

var _root3: Node3D
var _cam: Camera3D
var _attrs: CameraAttributesPractical
var _env: Environment

## The desk's top and the things on it: its set as its [SetPart] last stood it ([method set_stood]), null before.
var _desk: Node3D:
	get: return world_set["root"] if is_instance_valid(world_set.get("root")) else null
## The desk's light beyond its lamp: the room's and the candles' ([DeskLight]).
var _light := DeskLight.new()
## What is round the desk is its state's `environment`, as the document's Environment chooses it ([Surroundings], made safe;
## [method set_environment]): how bright, how strongly its lamp and each kind of candle shine, shafts of light through the haze,
## what drifts in the air. Its light preset is the desk's mood ([method DeskLook.picks_of]).
## What the Environment dresses round the desk is its definition's [EnvironmentPart] (its exposure, the lamp's and candles'
## shares, shafts of light, fog and what drifts in the air): its shafts and air as a test reads them.
var _rays: Node3D:
	get: return _env_rig().rays.root if _env_rig() != null and _env_rig().rays != null else null
var _air: Effects.Air:
	get: return _env_rig().air if _env_rig() != null else null
var _lamp: SpotLight3D
var _fill: DirectionalLight3D
var _dressed := -1                 # the seed the desk was last dressed for
## What its page camera frames ([method page_shot]), framed each frame ([method _frame_page]).
var _shot := PageShot.new()
var _framed := false
## Its framings as its settings say them ([method _take_frames]): far and pitch, wide and close.
var _frames_taken := false
var _wide_far := 1.45
var _wide_pitch := 74.0
var _close_far := 0.82
var _close_pitch := 79.0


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
	var p := format.part_by("environment")
	return p.call(&"rig") if p != null else null


## What the desk's look hands its EnvironmentPart ([method EnvironmentPart._inputs]): the desk's top the air and the shafts are
## over, its mood's light, the way through its window to the light, the wide framing its air is laid out for and its lens, and
## where the room's light is laid out, the window its sun falls through and the page it is fitted to - none of the look's before
## it has one.
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var out := {"offset": Vector3(0.0, LegalPad.DESK_Y, 0.0), "ready": not look.is_empty(), "fov": VFOV}
	if not look.is_empty():
		out["own_preset"] = String(look.get("mood", "lamplight"))
		out["sun"] = (look.get("light", {}) as Dictionary).get("sun")
		out["camera"] = _wide_camera()
		out["room_stage"] = _light.room_stage()
		out["window"] = DeskLook.window_of(_seed, DeskLook.told_by(format))
		out["room_hot"] = DeskLight.paper_lum(look)
	return out


## The desk's own lights as the environment tunes them ([member EnvironmentRig.tune_own]): the lamp, each kind of candle, and the
## room's ambient where the Environment does not light the room.
func environment_tune() -> void:
	_shine_lamp()
	_ambient_now()


## The room's own ambient while the Environment does not light the room ([method EnvironmentRig.lights_room]): none where the
## look has no room light.
func _ambient_now() -> void:
	if _env == null or bool(format.asked("environment_room", [], false)):
		return
	_env.ambient_light_color = AMBIENT
	_env.ambient_light_energy = 0.0 if DeskLook.unlit(look) else AMBIENT_ENERGY


## The document's environment ([param env], made safe): the desk lit and dressed again as it says where it changed. Its light
## preset reaches the desk as its mood, through the picks ([method DeskLook.picks_of]).
func set_environment(env: Dictionary) -> void:
	if env == state.environment:
		return
	state.environment = env
	_dress_environment()


## The lamp at its share of the desk's mood and of the environment's tuning of it (`lamp`), and each kind of candle at its share.
func _shine_lamp() -> void:
	DeskKit.shine_lamp(_lamp, _light, look, state.environment)


## What is round the desk as its state's `environment` says ([EnvironmentRig]): its motes spread over the desk as the wide framing
## sees it, never over wherever the camera happens to be (on first dressing it is placed nowhere yet, and every mote would be put
## in the middle of its region).
func _dress_environment() -> void:
	var p := format.part_by("environment")
	if p != null:
		p.call(&"dress", state.environment)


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
	pg.call(&"take_look")
	var lamp: Dictionary = look["lamp"]
	_lamp.light_color = lamp["color"]
	_shine_lamp()
	_lamp.position = lamp["at"]
	_lamp.look_at_from_position(_lamp.position, Vector3(0.02, 0.0, 0.02), Vector3.UP)
	_fill.light_color = look["fill"]
	_ambient_now()
	_dress_environment()
	# the top, the pad the page is written on and the things round it: the desk's set ([SetPart], its generator [DeskLook]),
	# stood off the app's thread; lit as it lands
	var sp := format.part_by("set")
	if sp != null:
		sp.call(&"generate", {"look": look, "seed": _seed, "face": LegalPad.DESK_Y, "pad": pg.call(&"pad")})
	_tint_title()


## The desk's look from its number [param desk] and what was chosen for it ([param picks]: [method DeskLook.picks_of]), with
## [param pens] lying by the pad where it names more than none ([method DeskLook.pen_rest]), dressed again where they changed. A
## letter and an episode each set their desk here.
func set_look(chosen: Dictionary, desk: int, pens := 0) -> void:
	# the room's light alone changed (an Environment entry's dial): the desk relit as it stands, never stood again
	if desk == _seed and not look.is_empty() and DeskLook.room_alone(chosen, state.picks) \
			and (pens <= 0 or pens == int(look.get("pens", 1))):
		state.picks = chosen
		look["light"] = Lights.sanitize(chosen["room"])
		look["given"] = bool(chosen.get("given", false))
		_relight(format.world_set)
		return
	if chosen != state.picks or (pens > 0 and pens != int(look.get("pens", 1))):
		_dressed = -1
	state.picks = chosen
	_seed = desk
	look = DeskLook.of(_seed, chosen, DeskLook.told_by(format))
	if pens > 0:
		look["pens"] = pens
	_dress()


## The desk's set has stood ([SetPart]): the room's light and the candles that burn on it ([DeskLight]), the flat fill only where
## the look's light writes no room (never where the Environment has no light), each candle at its share, and what casts a candle's
## shadow cut fine enough for its paraboloids ([ShadowCasters], [method Flame.shadow]).
func set_stood(stood: Dictionary) -> void:
	_relight(stood)
	ShadowCasters.cut_under(_root3)


## The desk lit as its look's light says, over the set [param stood] as it stands: the room's light and the candles that burn on
## it, the room's ambient only while it has a light, the flat fill where that light writes no room.
func _relight(stood: Dictionary) -> void:
	_ambient_now()
	_light.build(look, (stood.get("generated", {}) as Dictionary).get("lit", []), _seed)
	_fill.visible = not _light.lights_room() and not DeskLook.unlit(look)
	_shine_lamp()


func settings_changed() -> void:
	_frames_taken = false


func release() -> void:
	_subs = null
	state.doc_key = ""


# --- the Format contract --------------------------------------------------------------------

## The words stay the overlay's to show: the document is read for the page ([method writing_lay_out]).
func bind_captions(subs: Variant) -> bool:
	_subs = subs
	state.doc_key = ""
	return false


## After its parts (the page's before it: the words taken, the pages shown, the pen placed): the page framed for the camera,
## and the light.
func after_advance(_delta: float) -> void:
	_frame_page()
	_light.tick(_now)


func _exit_tree() -> void:
	_light.release()


## (asked of the part that answers `desk_end_fade`, else the desk's own, [method _end_fade_own])
func _end_fade() -> float:
	var by := _answer("desk_end_fade")
	return by.call("desk_end_fade") if by != null else _end_fade_own()


## The close: 1 until the lesson is over, then down to black over the outro ([method ShowOpening.end_fade]).
func _end_fade_own() -> float:
	return ShowOpening.end_fade(_now, spine_st.follower, spine_st.spoken_n, feed.tail())


## The lesson opens a settle before its first word, which the pen's first dictation is ([method Openings.settle]: the
## desk seen sharp, the name gone, before the teacher speaks): INF until it is heard.
## The opening part's answers ([OpeningPart]): where the settle before the lesson begins, and the words as the desk follows them.
func opening_held_at() -> float:
	return _opening()


## The name in the pad's own ink ([member look], [OpeningPart]).
func _tint_title() -> void:
	var op := format.part_by("opening")
	if op != null and op.call(&"title") != null and look.has("ink"):
		op.call(&"title").ink = look["ink"]


## The spine that follows the words ([SpinePart]): its definition's, or, for a desk made bare (a test's), one stood up as its
## [method definition] has it.
func spine() -> FormatPart:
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


## The parts answering the questions a frame asks ([method _answer] of each), asked once: null where the desk's own stands.
func _take_frame_answers() -> void:
	_frame_answers_taken = true
	_opening_by = _answer("desk_opening")
	_framing_by = _answer("desk_framing")
	_ended_by = _answer("desk_ended")
	_wander_by = _answer("desk_wander_time")
	_pace_by = _answer("desk_camera_pace")


var _frame_answers_taken := false
var _opening_by: Object = null
var _framing_by: Object = null
var _ended_by: Object = null
var _wander_by: Object = null
var _pace_by: Object = null


## This desk, for a part that answers its questions ([method _answer]) and reads what it has laid out.
func the_desk() -> Object:
	return self


## The pen part ([PenPart]): when the pen does each thing, against the words - the plan this desk shows.
func pen() -> FormatPart:
	if _pen_part == null or not is_instance_valid(_pen_part):
		_pen_part = format.part_by("pen")
	return _pen_part


var _spine: FormatPart = null
var _pen_part: FormatPart = null


## (asked of the part that answers `desk_opening`, else the desk's own, [method _opening_own])
func _opening() -> float:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _opening_by.call(&"desk_opening") if _opening_by != null else _opening_own()


func _opening_own() -> float:
	var t := spine_st.word_t0(0)
	return t - Openings.settle(t) if t < INF else INF


## How long the framing looks ahead of what it frames (as far as its page camera looks, [method PageCameraPart.lead]): the page's
## pen is picked up once it has had it.
func camera_lead() -> float:
	var cam := _camera()
	return float(cam.call(&"lead")) if cam != null else 0.0


## Its page camera (the format's `page_camera`, reached by its key).
func _camera() -> FormatPart:
	if (_cam_part == null or not is_instance_valid(_cam_part)) and format != null:
		_cam_part = format.part_by("page_camera")
	return _cam_part


var _cam_part: FormatPart = null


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
	if not state.doc_key.is_empty() and not doc_changed(_subs):
		return
	var d: Dictionary = _subs.get(&"document")
	var src := String(d.get("source", ""))
	var desk: Dictionary = d.get("desk", {}) if d.get("desk") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var key := "%d|%s|%d|%s" % [src.hash(), String(desk.get("dir", "")), int(desk.get("seed", 0)),
		" ".join(start)]
	if key == state.doc_key:
		return
	state.doc_key = key
	load_lesson(src, desk, start, int(d.get("start_index", -1)))


## Load a lesson: [param source] (the lesson's text, the pen's marks in it) and [param desk] (`{ink, seed}` - the typeset
## items and the hand's seed); for a reading started mid-way, its first words [param start] (normalized), [param near] the
## index they are about. Public for a test, which hands it one by hand.
func load_lesson(source: String, desk: Dictionary, start := PackedStringArray(), near := -1) -> void:
	_seed = int(desk.get("seed", _seed))
	var told := DeskLook.told_by(format)
	look = DeskLook.of(_seed, DeskLook.picks_of({}, state.environment, _seed, told), told)
	_dress()
	var typeset: Dictionary = desk.get("ink", {}) if desk.get("ink") is Dictionary else {}
	var records := {}
	for r: Variant in typeset.get("items", []):
		if r is Dictionary and bool((r as Dictionary).get("ok", false)):
			records[String((r as Dictionary)["id"])] = r
	var outlines: Dictionary = typeset.get("fonts", {}) if typeset.get("fonts") is Dictionary else {}
	page_st.strokes = {}
	var lengths := {}
	for id: Variant in records:
		var got := Ink.strokes_of(records[id], _seed, outlines)
		var sched := Ink.schedule(got["strokes"], _seed)
		page_st.strokes[id] = sched
		lengths[id] = float(sched["length"])
	page_st.records = records
	var parsed: Dictionary = DeskScript.parse(source, lengths, records)
	page_st.actions = parsed["actions"]
	_begin(parsed["spoken"], start, near, func() -> PackedFloat32Array: return DeskScript.word_starts(parsed))


## The desk begun again on the page's actions, read as [param spoken] (every spoken word, normalized): the voice followed on
## those words - from [param start]'s run, near word [param near], for a reading started mid-way, each word's time from the
## top then [param est_of] (`() -> PackedFloat32Array`, asked only then) - and the plan, the pages and the camera from
## nothing. A lesson, a letter and an episode each lay out their actions and begin here.
func _begin(spoken: PackedStringArray, start: PackedStringArray, near: int, est_of: Callable) -> void:
	var from := WordMatch.find_run(spoken, start, near) if not start.is_empty() else -1
	spine().call(&"follow_words", spoken, PackedByteArray(), from, est_of.call() if from > 0 else PackedFloat32Array(), 0.0,
		false, not start.is_empty())
	pg.call(&"begin")
	var cam := _camera()
	if cam != null:
		cam.call(&"snap")


# --- the camera -------------------------------------------------------------------------------

## (asked of the part that answers `desk_framing`, else the desk's own, [method _framing_own])
func _framing() -> PageShot.Framing:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _framing_by.call(&"desk_framing") if _framing_by != null else _framing_own()


## The framing's target at [member _now]: how close (0 wide, 1 local) and where on the page. Wide until
## the lesson opens, as a page turns and once the last word is said; local on the line being written -
## looked for as far ahead as the camera looks ([method camera_lead]), the springs being late.
func _framing_own() -> PageShot.Framing:
	var k := 0.0
	var turn := false
	var line := Vector2(PW * 0.5, PH * 0.5)
	var opening := _opening()
	var lead := camera_lead()
	# close once the lesson has opened and the pen is picked up for its first stroke (the springs given their lead); wide
	# through talk before it
	var ps := page_st
	var plan := pen_st
	if opening < INF and _now > opening - 1.0 and _now > ps.pick_up(plan).x - lead:
		k = 1.0
	var ahead := _now + lead
	var page := ps.pages(plan).x
	# the page's actions and the next's - an earlier page's frame nothing and turned long ago
	var near: Array = ps.page_actions(page) + ps.page_actions(page + 1)
	for i: int in near:
		var ta := plan.turn_at[i]
		if ta < INF and _now > ta - TURN_BACK and _now < ta + PenPlan.TURN + 0.3:
			k = 0.0         # a turn, though what it turns for begins further ahead
			turn = true
		if plan.start[i] == INF or plan.start[i] > ahead:
			break
		if ps.action_on_point[i]:
			# a point is framed on what it points at
			var b := ps.target_box(ps.actions[i])
			if b.size.x >= 0.0 and ps.action_page[i] == page:
				line = b.get_center()
			continue
		if ps.action_page[i] == page and ps.action_on_line[i]:
			# a drawing is framed on its middle; a line of writing, on its baseline
			line = ps.action_line[i]
	if _ended():
		k = 0.0
	var f := PageShot.Framing.new()
	f.k = k
	f.line = line
	f.turn = turn
	return f


## (asked of the part that answers `desk_ended`, else the desk's own, [method _ended_own])
func _ended() -> bool:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _ended_by.call(&"desk_ended") if _ended_by != null else _ended_own()


## Is the lesson over at [member _now] - its last word said?
func _ended_own() -> bool:
	return spine_st.said_all(_now)


## The page framed for its camera: wide on the whole pad, its binding too, with the desk round it - and as a page turns, its
## head, where the page goes over and round; close on the line being written, held a little below the frame's middle, never off
## the pad (as high as the framing's `top` of it allows, 0.3 for none).
func _frame_page() -> void:
	if not _frames_taken:
		_take_frames()
	var f := _framing()
	var line := f.line
	_shot.eye = _cam
	_shot.k = f.k
	_shot.wide_aim = page_st.world(Vector2(PW * 0.5, PH * (TURN_AIM if f.turn else 0.45)), 0.0)
	_shot.close_aim = page_st.world(Vector2(clampf(line.x, PW * 0.35, PW * 0.65),
		clampf(line.y + 60.0, PH * f.top, PH * 0.72)), 0.0)
	_shot.wide_dist = _wide_far
	_shot.wide_pitch = _wide_pitch
	_shot.close_dist = _close_far
	_shot.close_pitch = _close_pitch
	_shot.page = page_st.pages(pen_st).x
	_shot.now = _now
	_shot.wander_at = _wander_time()
	_shot.pace = _camera_pace()
	_framed = true


## What its page camera frames now: null before the first frame.
func page_shot() -> PageShot:
	return _shot if _framed else null


## Its framings read off its settings (`wide`, `close`).
func _take_frames() -> void:
	_frames_taken = true
	var wide := _wide_frame()
	var close := _local_frame()
	_wide_far = float(wide["dist"])
	_wide_pitch = float(wide["pitch"])
	_close_far = float(close["dist"])
	_close_pitch = float(close["pitch"])


## The camera's wide framing ([constant FIELDS] `wide`).
func _wide_frame() -> Dictionary:
	return setting("wide")


## Where the camera stands in its wide framing, unturned: over the whole pad, as [method _frame_page] frames it.
func _wide_camera() -> Transform3D:
	var aim := page_st.world(Vector2(PW * 0.5, PH * 0.45), 0.0)
	var wide := _wide_frame()
	var p := deg_to_rad(float(wide["pitch"]))
	var eye := aim + Vector3(0.0, sin(p), cos(p)) * float(wide["dist"])
	return Transform3D(Basis.looking_at(aim - eye, Vector3.UP), eye)


## ...and its close one (`close`).
func _local_frame() -> Dictionary:
	return setting("close")


## (asked of the part that answers `desk_wander_time`, else the desk's own, [method _wander_time_own])
func _wander_time() -> float:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _wander_by.call(&"desk_wander_time") if _wander_by != null else _wander_time_own()


## The time the camera's slow wander is read at: now.
func _wander_time_own() -> float:
	return _now


## (asked of the part that answers `desk_camera_pace`, else the desk's own, [method _camera_pace_own])
func _camera_pace() -> float:
	if not _frame_answers_taken:
		_take_frame_answers()
	return _pace_by.call(&"desk_camera_pace") if _pace_by != null else _camera_pace_own()


## What the camera's follow makes of this moment ([method CameraFollow.step]: under 1 quicker): the desk's is its own pace.
func _camera_pace_own() -> float:
	return 1.0

