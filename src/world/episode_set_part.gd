extends FormatPart
class_name EpisodeSetPart

## EpisodeSetPart - a show whose set is an episode's files, stood as they land: what stands, what is done there and what is
## painted are files of the episode's folder ([constant STANDS_OF], its pictures), read when it loads and looked at again as one
## changes. What it is a set of is the definition's: the places it is seated in, the marks its script is written with and what is
## dealt are settings, and the rest of the show is parts beside it, reached by key and handed what they read: the episode
## (`episode`), the world and its eye (`world`, `tripod`), the light (`light`), the room past it (`room`), what it rides (`ride`),
## the air (`air`), the words followed and the acts placed (`spine`, `gaps`, `beats`), the work (`work`), what stands (`set`),
## what is dealt on it (`dealt`) and the opening (`opening`).
##
## It holds the show's plan ([EpisodePlan]: one seeded stream deciding the eye, the lamp, the pile and the places together) and
## stands the episode from it: the eye, the lamp and the room's dark, the top ([BuiltTop.Stood]) and the things on it, the light,
## the air, the work, the pictures as they land - what is dealt made for the plan before the set stands round it, its mixes
## planned once it stands. Everything is a function of show time: the acts are the reading's own marks, placed in the rests the
## voice left for them by the `gaps` part, so a render draws exactly what the live reading drew, and a scrub lands the set where
## the reading is. Its frame ticks the parts beside it in their order: what is dealt, the eye, the ride, the work, the light, the
## air.
##
## Nothing is built on the app's thread: an episode is stood on a worker, its format out of the tree, the show waiting for it as
## it waits for its bake, and put back ([method Format.build_away]). A render and a test build where they stand, their frames
## waiting for nothing; a preview's set is built aside too ([member Format.aside]).
##
## A thing moved on the Props card ([method SetPlaces.of_pay]) is shown there at once, the set left standing ([method
## _move_things]), and rests there as the set is next built.
##
## Test: tests/world/table_plan_check.gd, tests/world/table_work_live_check.gd,
## tests/world/table_thread_check.gd, tests/world/table_moved_check.gd.

const FIELDS := {
	"places": {"label": "Places", "type": "key", "default": "table",
		"blurb": "Where it is seated, what the eye sees and where its air and its things may be (data/places/, and the recipe of that name in data/layouts/)."},
	"moves": {"label": "Moves", "type": "ref", "to": "moves", "default": "table",
		"blurb": "The marks its script is written with."},
	"dealt": {"label": "Dealt", "type": "ref", "to": "dealt", "default": "cards",
		"blurb": "What is dealt on it, where anything is."},
	"unset": {"label": "Unset", "type": "ref", "to": "draws", "default": "unset_table",
		"blurb": "What draws the things that stand there before the episode's set is described."},
}

## The files a set and its work are built from.
const STANDS_OF: PackedStringArray = ["table.json", "acts.json", "skin.json", WorkInk.FILE]
## ...and the ones looked at while it stands: its painting, the painting's depth and how that lies under it, the room.
const SEEN: PackedStringArray = ["surface.png", "height.png", "height.json", "backdrop.png", "backdrop.json"]

## A test that builds a set played as the app does, on a worker.
static var away_in_tests := false


## The part of the format keyed [param format_key], made from its definition, for a test or a tool that drives one by hand: the
## format it stands in is its `format` (mount, advance and release that).
static func made(format_key: String) -> EpisodeSetPart:
	return Format.make(format_key).part_by("episode_set") as EpisodeSetPart


# --- what it reads of the parts beside it, by key and never by class ---------------------------------

## The part beside it keyed [param k] in its definition.
func _beside(k: String) -> Object:
	return format.part_by(k)


var _root3: Node3D:
	get:
		return format.world_root
	set(x):
		format.world_root = x
var _cam: Camera3D:
	get:
		return format.world_camera
	set(x):
		format.world_camera = x
var _env: Environment:
	get:
		return format.world_env
	set(x):
		format.world_env = x
var _attrs: CameraAttributesPractical:
	get:
		return format.world_camera.attributes as CameraAttributesPractical if format.world_camera != null else null
var _lamp: SpotLight3D:
	get:
		return _beside("light").get(&"lamp")
var _fill: DirectionalLight3D:
	get:
		return _beside("light").get(&"fill")
var _noise: FastNoiseLite:
	get:
		return _beside("light").get(&"noise")
var _light_part: SetLight:
	get:
		return _beside("light").get(&"rig")
var _lights: Array:
	get:
		return _beside("light").get(&"lights")
var _backdrop: MeshInstance3D:
	get:
		return _beside("room").get(&"backdrop")
var _backdrop_mat: ShaderMaterial:
	get:
		return _beside("room").get(&"material")
var _wind: Dictionary:
	get:
		return _beside("ride").get(&"wind")
	set(x):
		_beside("ride").set(&"wind", x)
var _air: Effects.Air:
	get:
		return _beside("air").get(&"effects")
## What stands, and where ([LayoutPlacer]): the set's, as its generator placed it.
var placer: LayoutPlacer:
	get:
		return _beside("set").get(&"placer")
## The words as the spine follows them ([SpineState]), taken once the parts are made.
var spine_st: SpineState
var _follow: ReadingFollower:
	get:
		return spine_st.follower


# --- what it holds ------------------------------------------------------------------------------------

## What the episode decided ([EpisodePlan]): written when it loads, read by everything after.
var _plan := EpisodePlan.new():
	set(x):
		_plan = x
		_tell_dealt()
## Where the acts fell, from the placing part ([method planned_first]): `[{a, t0, s}]`.
var _sched: Array = []:
	set(x):
		_sched = x
		_tell_dealt()
## The episode's clock (seconds): the reading's, on the clock of the one the set was made for ([method advance]).
var _now := 0.0:
	set(x):
		_now = x
		_tell_dealt()
## The top standing, with the painting as it is laid on it.
var top := BuiltTop.Stood.new()
## The episode's pictures as they land, read again where one is painted over.
var pictures := PicturesRead.new(Callable())
## The episode's files, as the set standing was built from them.
var files := FolderRead.new()

var _told := {}                      # what [EpisodePlan] plans by: its own settings, and the episode's block
var _places: NamedPlaces             # the places it is seated in
var _subs: Object = null
var _source := ""                    # the reading's script
var _key := ""                       # the episode as last taken (its folder, number and script), "" for none yet
var _built_key := ""                 # ...the one the set standing was built for ([method _seek_to])
# let go by the session that had it ([method release]) - what makes the next reading of it a seek
var _released := false
var _props: Node3D                   # the things' node
# the top's linear luminance where flames may stand ([member NamedPlaces.seen]); empty: not yet built
var _ground := PackedFloat32Array()
var _pics_dirty := true              # a file of the episode changed ([FileWatch], [method _landed]): look again at the next frame
var _acts_raw: Variant = null        # the acts the work was last bound to, as written
var _idle_spec := {}                 # the set what nobody needs was last hidden on
var _built_spec := {}                # the set as it was last built from, to tell a change of its air alone
# what it stands on changed live: built again on a worker, never on this thread ([method advance])
var _rebuild_wanted := false
## Where the episode's Props card moves its things (`{name: place}`, [constant SetPlaces.FACET]): as the set standing was stood
## with them, and as it is shown now ([method _move_things]).
var _moved_stood := {}
var _moved_shown := {}
var _dealing_due := false            # a thing moved since the mixes were planned round what stands
var _est := PackedFloat32Array()     # each spoken word's estimated time ([method word_times])
var _held_plan := Format.ActPlan.new()


## What is dealt told where the acts fell and the clock.
func _tell_dealt() -> void:
	if _plan.dealt != null:
		_plan.dealt.acts = _sched
		_plan.dealt.now = _now


## The work is the definition's `work` part's, its acts the episode's written ones: what working parts do by themselves - a
## clock's hands, steam off a brew - and the acts the reading cues. The set builds it, has it placed and ticks it in its frame
## through that part.
var _work: Work:
	get:
		return _tw.work
## ...and what the set's things do in it ([WrittenWork]): the work's first member, made as the work is first asked for.
var _tw: WrittenWork:
	get:
		if _tw_held == null:
			_tw_held = WrittenWork.new(_beside("work").get(&"work"))
			_tw_held.moves = String(setting("moves"))
			_tw_held.stand = Here.new(self)
		return _tw_held
var _tw_held: WrittenWork = null


## Where the work's things stand: on this set, as it is now.
class Here extends WrittenWork.Stand:
	var _on: WeakRef
	var on: EpisodeSetPart:
		get:
			return _on.get_ref() as EpisodeSetPart

	func _init(part: EpisodeSetPart) -> void:
		_on = weakref(part)

	func root() -> Node3D:
		return on._root3

	func eye() -> Transform3D:
		return on._plan.cam_base

	func fov() -> float:
		return on._plan.fov

	func number() -> int:
		return on._plan.seed_value

	func top() -> Dictionary:
		return on.top.top

	func bounds() -> Variant:
		return on.top.built.get("bounds")

	func spot(feet: Array) -> Vector3:
		return on._plan.work_spot(on.top.outline, feet)

	func air_stage() -> Variant:
		return on._air_stage()

	func wind() -> Variant:
		return on._wind

	func breathe() -> void:
		on.format.breathe()

	func on_stage() -> bool:
		return on.is_inside_tree()

	func solves_here() -> bool:
		return on.format.solves_here()

	func of_format() -> Format:
		return on.format


# --- the show -----------------------------------------------------------------------------------------

## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)
	_places = NamedPlaces.of(String(setting("places")))
	_told = Schema.filled(settings, {"type": "record", "fields": FIELDS})
	_told["block"] = (_beside("episode") as FormatPart).setting("block")
	_plan = EpisodePlan.new(String(setting("dealt")))
	pictures.measure = _measure


func mount(_st: SubViewport) -> void:
	# (the work and the set's member of it made here, on the app's thread, before any build asks for them)
	_tw.stand = Here.new(self)
	_beside("tripod").set(&"dressed", ShotReach.ASPECT)
	_props = Node3D.new()
	_root3.add_child(_props)


func owns_bookend() -> bool:
	return true


## The words are spoken, not printed: the karaoke line stays (return false). Its clock is the set's.
func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_key = ""
	return false


func begin_session() -> void:
	_key = ""


func release() -> void:
	# (a set built and not yet taken back, put back, so the stage it is on lets it go with the rest)
	format.settle_away()
	_subs = null
	_key = ""
	_released = true


## Its session over while a worker builds it ([member Format.given_up]): the show held for it no longer, its words let go.
func build_left() -> void:
	_beside("work").call(&"let_go")
	_key = ""
	_released = true


func _exit_tree() -> void:
	# (taken out to be built on a worker, and coming back: its show, its stage and its sounds are its own still)
	if format.away:
		return
	# ...its sounds stopped, and the show's time never waits on a set that is gone (only on this one's: a preview's never
	# waited)
	_beside("work").call(&"let_go")
	# the physics' own thread stopped with it (what is asked after bakes on the caller's thread: [method WorkPhysics.clear])
	if _work != null and _tw.physics != null:
		_tw.physics.clear()


## What the work draws off where it first stood, and why, for a feedback capture ([method WrittenWork.drawn_report]).
func work_report() -> Array:
	return _tw.drawn_report(_now) if _work != null and not format.building() else []


## The moment the acts are placed against ([method Format.now], [method Format.held_plan]): the episode's clock ([member _now]),
## which a scrub keeps going from where its first word was heard, never the reading's own, which starts again at 0 - what the
## spine weighs the words it knows against before it plans again, and the work places its runs by.
func plan_held() -> Format.ActPlan:
	_held_plan.now = _now
	return _held_plan


## The script's words followed from word [param from] (-1 from the top), its acts handed to the placing part and none placed: a
## mid-way start's past just before 0 ([member ReadingFollower.near_past]), what its acts did baked before the first frame.
func _follow_from(from: int) -> void:
	_follow.near_past = true
	spine_st.follow_words(_plan.spoken(), PackedByteArray(), from, _est)
	_beside("gaps").call(&"take_acts", _plan.parse.get("actions", []) if not _plan.parse.is_empty() else [])
	_sched = []


## Where the acts fell, from the placing part, handed to the work ([method BeatsPart.place]): asked by the spine each time it
## plans.
func planned_first() -> void:
	_sched = _beside("gaps").call(&"schedule")
	_place_work()


func _place_work() -> void:
	_beside("work").call(&"place_written", _sched, _plan.parse, _follow.said0, _follow.said1, _est, _now)


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	var t := maxf(format.feed.show_time(), 0.0)
	# The episode's clock: the reading's, and a reading started again in it (a scrub, [method _seek_to]) on the clock of
	# the one the set was made for ([member ReadingFollower.offset])
	_now = heard_now(_subs, t) + _follow.offset
	# ...a set being built on a worker: nothing of it touched until it is done and back
	if format.building():
		if not format.built():
			return
		format.settle_away()
	_ensure_doc()
	if format.building():
		return
	if pictures.reading() and pictures.take():
		_pics_dirty = true
	if _pics_dirty:
		_pics_dirty = false
		_look_again()
		# what it stands on changed while it plays (a hand's edit, a set landing): the episode made again on a worker, the show
		# held as for any build
		if _rebuild_wanted:
			_rebuild_wanted = false
			if _goes_away() and _subs != null and is_instance_valid(_subs):
				_build_away(_subs.get(&"document"), _source, format.feed.intro_hold)
				return
			_stand_set()
	if not _plan.parse.is_empty() and _subs != null and is_instance_valid(_subs):
		# the words heard handed to the spine, which has its placing part place the acts where more came ([method planned_first])
		_now = heard_now(_subs, t) + _follow.offset
		_beside("spine").call(&"take_words", heard_words(_subs), false)
		_now = heard_now(_subs, t) + _follow.offset
		# ...and to a game's pictures, whose mouths and cuts follow who says what ([method PlayedTop.hear])
		if _tw.game != null:
			_tw.game.hear(heard_words(_subs), heard_phones(_subs), _follow.offset)
	format.asked("pose_dealt", [_now])
	_tick_camera(_now)
	_beside("ride").call(&"tick", _now)
	# the work played here in the frame, after what is dealt, the eye and the ride, before what follows it; then the show held
	# while what is in things, the bricks' record or the game's is behind it ([method WorkPart.waits], the episode's clock its
	# follower's offset ahead of the show's), and the work heard ([WorkSounds], [method WorkPart.heard]): the set on the stage
	# only - a preview stands one and never advances it
	var work_part := _beside("work")
	work_part.call(&"tick", _now)
	work_part.call(&"waits", _now, _follow.offset)
	work_part.call(&"heard", _now, self)
	_beside("light").call(&"tick", _now)
	_tick_air(_now)


## The eye at show time [param t] ([TripodPart]): at the plan's base and through its lens (or its camera's own Lens, [Cameras]) -
## or a game's shot ([PlayedTop]) - turned about the middle of the reading when let go of.
func _tick_camera(t: float) -> void:
	_beside("tripod").call(&"tick", t, _plan.cam_base, _plan.dealt.pile.middle, _tw.game, _plan.fov)


## What the eye sees at a distance of one, half across and half up, in the frame it is shown in ([method TripodPart.lens]).
func lens() -> Vector2:
	return _beside("tripod").call(&"lens")


## The air at show time [param t], its bursts on the acts where they fell ([method AirPart.tick]).
func _tick_air(t: float) -> void:
	_beside("air").call(&"tick", t, _sched)


## When the intro is over: the set seen sharp, its name gone, [method Openings.settle] before the reading opens - its opening
## verb's moment ([member Moves.Move.source]). INF until the opening is placed. [OpeningPart] asks it.
func opening_held_at() -> float:
	var o := INF
	for e: Dictionary in _sched:
		if not Moves.of(String(setting("moves"))).move(String((e["a"] as Dictionary)["kind"])).source.is_empty():
			o = minf(o, float(e["t0"]))
	return o - Openings.settle(o) if o < INF else INF


# --- the episode ----------------------------------------------------------------------------------------

func _handed(d: Dictionary) -> Dictionary:
	return DataPath.record(d.get(String(_told["block"])))


func _ensure_doc() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	if not _key.is_empty() and not format.doc_changed(_subs):
		return
	var d: Dictionary = _subs.get(&"document")
	var pay := _handed(d)
	var src := String(d.get("source", ""))
	var key := "%s|%d|%d" % [String(pay.get("dir", "")), int(pay.get("seed", 0)), hash(src)]
	if key == _key:
		# a thing moved on the Props card: shown there at once, the set left standing
		if _work != null:
			_move_again(SetPlaces.of_pay(pay))
		return
	# The same episode read again from another word (a scrub) is a seek: the set standing, its acts and what was baked
	# of them stand - while its set and its acts are as they were built from (blocked again, it is a new one). Only
	# as a session let it go: whoever empties the key itself means a set built again
	var again := _released and key == _built_key and _work != null and not _plan.parse.is_empty() and _as_built(pay)
	_released = false
	_key = key
	if again:
		_seek_to(d)
		_move_again(SetPlaces.of_pay(pay))
		# (the mixes planned again round what stands now: too long to plan at every step of a dial)
		if _dealing_due:
			_dealing_due = false
			_deal_round()
		return
	_built_key = key
	if _goes_away():
		_build_away(d, src, format.feed.intro_hold)
	else:
		_make_episode(d, src, format.feed.intro_hold)


## Whether an episode is stood on a worker, the show held for it: one on the stage, where the app plays it.
func _goes_away() -> bool:
	return not format.aside and is_inside_tree() and (away_in_tests or not ShowFeed.render_waits())


## The episode in document [param d] (its script [param src]) made and stood, the show's intro held [param hold] - where it
## stands, or on a worker ([method _build_away]). A new episode is a new plan ([method EpisodePlan.make]), and nothing of the last
## one's survives into it.
func _make_episode(d: Dictionary, src: String, hold: float) -> void:
	var t0 := Time.get_ticks_msec()
	_source = src
	files.dir = String(_handed(d).get("dir", ""))
	_plan = EpisodePlan.make(d, files.json("table.json"), hold, _told)
	_est = word_times()
	_follow_from(_plan.start_si)
	if format.given_up:
		return
	_stand_episode()
	if format.given_up:
		return
	print("ghost: episode set - %s #%d, %d dealt, %d actions, %d things (built in %d ms%s)"
		% [String(_plan.pay.get("show", "?")), _plan.seed_value, (_plan.pay.get("cards", []) as Array).size(),
		(_plan.parse.get("actions", []) as Array).size(), placer.on_table.size(), Time.get_ticks_msec() - t0,
		", on a worker" if format.live_build else ""])


## ...stood on a worker ([method Format.build_away]), the show held meanwhile as for its bake, the last set's sounds and bake
## stopped first (its thread reads what is built again).
func _build_away(d: Dictionary, src: String, hold: float) -> void:
	_beside("work").call(&"hush")
	if _work != null and _tw.physics != null:
		_tw.physics.clear()
	_beside("work").call(&"hold_show")
	format.build_away(_make_episode.bind(d, src, hold), "the episode's set")


## The episode stood from what its plan decided ([member _plan]): the eye, the light, what is dealt ([DealtPart]), the set, the
## room.
func _stand_episode() -> void:
	_cam.transform = _plan.cam_base
	_cam.fov = _plan.fov
	_beside("light").call(&"aim", _plan.lamp_at, Vector3(0.0, 0.0, -0.1), _plan.lamp_color, _plan.lamp_base, _plan.fill)
	_env.background_color = _plan.background
	_env.ambient_light_color = _plan.ambient["color"]
	# This episode's pictures are kept across its sessions (each Play, each scrub): decoding a dozen full-size
	# paintings on the main thread is a visible hitch. Another episode's go.
	pictures.keep_only(files.dir)
	# What is dealt, made for the plan before the set stands round it
	var g := _plan.dealt
	g.picture = _picture
	g.picture_key = _picture_key
	g.mixes.stands = func() -> Array: return [placer.standing_c, placer.standing_r]
	format.asked("dealt_made", [g])
	_stand_set(_plan.table)
	_room().call(&"place")
	_look_again()
	# ...what casts a flame's shadow cut fine enough for its paraboloids ([ShadowCasters], [method Flame.shadow])
	ShadowCasters.cut_under(_root3)


# --- the same episode again -----------------------------------------------------------------------------

## Each spoken word's time as it is planned on: a kept take's, where the episode has one made from its script (`take`, the
## document's - [method ReadingFollower.timed]), else the estimate ([method ReadingFollower.guessed]).
func word_times() -> PackedFloat32Array:
	var spoken := _plan.spoken()
	return ReadingFollower.timed(spoken, ReadingFollower.guessed(_plan.parse, spoken.size(), _plan.hold),
		String(_plan.pay.get("take", "")))


## Whether episode [param pay]'s set and acts are as the set standing was built from, and no thing an act names is moved since
## ([method _acts_moved]).
func _as_built(pay: Dictionary) -> bool:
	return not _acts_moved() and files.dir == String(pay.get("dir", "")) and not files.stale(STANDS_OF)


## A scrub in the episode standing, [param d] the reading started again ([ReadingFollower.seek]). Nothing is built or
## baked again: the set keeps the clock of the reading it was made for, the new reading's words come on it where they
## were heard before, and every act planned from them stands - so returning to a moment baked is looking its frames up,
## and a moment never reached is baked on from where the bake had got to. A reading from the top is no scrub: it has an intro of
## its own ([method _restart]).
func _seek_to(d: Dictionary) -> void:
	var sw: Variant = d.get("start_words", PackedStringArray())
	if not (sw is PackedStringArray and not (sw as PackedStringArray).is_empty()):
		_restart()
		return
	var spoken := _plan.spoken()
	var si := maxi(WordMatch.find_run(spoken, sw, int(d.get("start_index", -1))), 0) if not spoken.is_empty() else 0
	# ...where its first word was heard - or, never heard, guessed on from the last word that was, at the plan's own pace
	var at := 0.0
	if si < _follow.st0.size() and _follow.st0[si] != ReadingFollower.NO_TIME:
		at = _follow.st0[si]
	else:
		var last := _follow.known_last()
		if last >= 0 and si < _est.size() and last < _est.size():
			at = _follow.said1[last] + maxf(_est[si] - _est[last], 0.0)
		elif si < _est.size():
			at = _est[si]
	_follow.seek(si, at, _est)
	spine_st.built_n = -1
	_work.last_now = -INF
	# ...and what lies ahead of it has not begun, in this reading: each is placed again by its words as they come - the same
	# place, where the voice says them as it did; and a stretch only guessed at before, now heard, moves them where it should
	# ([method BeatsPart.place])
	for nm: Variant in _work.begun.keys():
		if float((_work.begun[nm] as Array)[0]) >= at:
			_work.begun.erase(nm)
	_work._full = true
	print("ghost: episode set - the same episode again from word %d, at %.1f s of it: the set and its bake stand (baked to %.1f s)" % [
		si, at, _tw.physics.baked_to() if _tw.physics != null else 0.0])


## The same episode read again from the top (a Stop, then a Play): the set and what was baked of it stand, but its
## clock and its plan's times start over, with the intro the show holds now - its words come on the new reading's own
## clock, intro and all, and every act begins again as its words come. A scrub's seek would keep the last reading's
## clock, so the set would stand ahead of the voice through a changed intro.
func _restart() -> void:
	_plan.hold = format.feed.intro_hold
	_est = word_times()
	_follow_from(-1)
	_work.last_now = -INF
	_work.begun = {}
	_work._full = true
	print("ghost: episode set - the same episode again from the top, its intro %.1f s: the set and its bake stand (baked to %.1f s)" % [
		_plan.hold, _tw.physics.baked_to() if _tw.physics != null else 0.0])


# --- the set stood ---------------------------------------------------------------------------------------

## The set stood from its file ([param spec] it made safe when it was just read) and what is dealt dealt round what stands.
func _stand_set(spec: Dictionary = {}) -> void:
	_build_set(spec if not spec.is_empty() else _set_spec())
	_deal_round()


## The set made safe - or, before it is described, what stands unset. Read from the file, as the pictures are, so a render (a
## second process) stands what the live show stood.
func _set_spec() -> Dictionary:
	return EpisodePlan.set_of(files.json("table.json"), _plan.look, _plan.seed_value, _told)


## Set [param spec] without its air and what is heard (`effects`, `sound`, what of the environment is set aside), as text: two the
## same but for those are one to build.
static func _bare(spec: Dictionary) -> String:
	var t := spec.duplicate(true)
	for k: Variant in ["effects", "sound", SetSurroundings.ASIDE]:
		t.erase(k)
	return JSON.stringify(t, "", true)


## Set [param spec] built: the top with its painting, the light handed what it reads, the things stood round what is dealt and
## worked, each lit, shaded and handed to the work, then the air and the work over it all. Run inside the format's build, on a
## worker with the whole format out of the tree: nothing here may need the tree.
func _build_set(spec: Dictionary) -> void:
	for c in _props.get_children():
		c.queue_free()
	_built_spec = spec
	var seed := _plan.seed_value
	top.stand({"top": spec["top"], "layers": spec["layers"]}, seed, _root3)
	top.lay(files.dir)
	# its lightness before anything stands on it: a flame looks for dark ground
	_ground = _lightness()
	_beside("light").set(&"lights", [])
	_work.clear()
	_work.materials = spec["materials"]
	_tw.assembly_spec = _part_of(spec, "assembly")
	# A game played here ([PlayedTop]): what its session came to, and where what it had painted is
	_tw.game_spec = _part_of(_plan.pay, "game")
	_tw.game_dir = files.dir
	_tw.game_seed = seed
	# What the set is aboard, planned before anything stands on it: each thing's moving parts are made ready to answer it as they
	# are put ([method LayoutPlacer.put])
	_beside("ride").call(&"board", _part_of(spec, "ride"), hash([seed, "ride"]))
	# ...and the light handed what it reads before anything stands on it (the box's shade is its)
	_hand_light()
	# the name over this set is printed in the color it was given to stand out from it
	var name_card: TitledOver = format.asked("opening_title")
	name_card.ink = TitledOver.ink_of(spec)
	name_card.queue_redraw()
	_stand_things(spec)
	# ...then each lit, shaded and handed to the work, in the order it stood
	_light_part.dress(placer, [LayoutPlacer.APART] if _plan.dealt.lidded else [], func(t: Dictionary, b: Dictionary, node: Node3D, shades: Array) -> void:
		_beside("ride").call(&"take_movers", b, node)
		_work.take(t, b, node, shades))
	var bounds: AABB = top.bounds()
	for th: Dictionary in placer.on_table:
		bounds = bounds.merge(th["box"] as AABB)
	_light_part.build(_part_of(spec, "light"), bounds)
	_wind = _light_part.wind
	_relight()
	_beside("light").call(&"reflect")
	_build_air(spec)
	_build_work(spec)


static func _part_of(spec: Dictionary, k: String) -> Dictionary:
	return spec[k] if spec.get(k) is Dictionary else {}


## The things stood round what is dealt and worked by the format's set ([LayoutPlacer]), what that is kept in first, each moved
## where the episode's Props card moves it ([method SetPlaces.of_pay]) and rested.
func _stand_things(spec: Dictionary) -> void:
	var moved := SetPlaces.of_pay(_plan.pay)
	_moved_stood = moved
	_moved_shown = moved
	_dealing_due = false
	var dealt := _plan.dealt
	var stock := _plan.stock("#c9b38a")
	_beside("set").call(&"stand_now", {"spec": spec, "seed": _plan.seed_value, "root": _props, "top": top.top,
		"names": {"camera": _plan.cam_base, "fov": _cam.fov, "heat": _light_part.heat_cell},
		"side": dealt.pile.side, "middle": dealt.pile.middle, "kept_clear": kept_clear, "breathe": format.breathe,
		"apart": {"style": "lidded" if dealt.lidded else "open", "room": dealt.room(), "lid_told": {"stock": stock},
			"told": {"keeps": dealt.size.x * 100.0, "stock": "#" + Colors.color(stock).to_html(false)}} if dealt.hollow else {}},
				moved)
	# (what stood followed where the rest moved it, so it is lit, shaded and judged where it stands)
	placer.follow_moved()
	# ...and what is dealt gone round what was moved onto its place
	step_clear()


## Where nothing may stand (x by z): what the work keeps clear, and what is dealt - [param box] what that is kept in, once it
## stands.
func kept_clear(box: AABB) -> Array:
	return _tw.kept_clear(_plan.cam_base, EpisodePlan.plays(_plan.written())) + _plan.dealt.kept_clear(box)


## The work, built over the things as they stand by the format's `work` part, from the episode's files ([method WrittenWork.hand];
## read from the disk, as the set is, so a render stands what the live show stood) - and placed again where its acts fell.
func _build_work(spec: Dictionary) -> void:
	_work.since = _plan.since
	var raw: Variant = _tw.hand(files, _plan.pay.get("tune", {}), _plan.seed_value)
	_beside("work").call(&"build_written", raw, _plan.beats(), _part_of(spec, "sound"))
	for n in _work.notes:
		print("ghost: episode set - work: %s" % n)
	if not _sched.is_empty():
		_place_work()
	_acts_raw = raw
	hide_idle(spec)


## The same set, other acts ([param raw], as `acts.json` holds them): the work bound to them again and planned again
## on the schedule, nothing of the set built again ([method Work.rebind]) - what the next blocking asks of the set that stood for
## the last. The acts' file, if it says the same, is not read again.
func rework(raw: Variant) -> void:
	if _work == null or _work.things.is_empty():
		return
	_tw.hand(files, _plan.pay.get("tune", {}), _plan.seed_value)
	_beside("work").call(&"rebind_written", raw, _plan.beats())
	if not _sched.is_empty():
		_place_work()
	_acts_raw = raw
	hide_idle(_idle_spec)


## What is dealt, dealt round what stands now, its mixes' tables - seconds of arithmetic for a wash, that the first frame to pose
## them would else spend on the app's thread - worked here where the set is built on a worker, on a worker of their own where one
## standing plans again, and as they are asked in a render or a test.
func _deal_round() -> void:
	var when := GroupLaws.Worked.LAZILY
	if format.live_build:
		when = GroupLaws.Worked.NOW
	elif is_inside_tree() and (away_in_tests or not ShowFeed.render_waits()):
		when = GroupLaws.Worked.AHEAD
	format.asked("dealt_round", [_plan.dealt.mixing_room(_plan.parse, word_times()), when])


## What stands out of the shot for nobody hidden ([method SetPart.hide_unseen]), of set [param spec]: nothing where a game moves
## the eye.
func hide_idle(spec: Dictionary) -> void:
	_idle_spec = spec
	if _work == null or _tw.game != null:
		_beside("set").call(&"show_unseen")
	else:
		_beside("set").call(&"hide_unseen", spec["things"] if spec.get("things") is Array else [], _acts_raw, _moved_shown,
			_plan.cam_base, _cam.fov)


# --- a thing moved ---------------------------------------------------------------------------------------

func _move_again(moved: Dictionary) -> void:
	if JSON.stringify(moved) != JSON.stringify(_moved_shown):
		_move_things(moved)


## The things shown where [param moved] puts them ([method SetPart.move_to]), the set left standing: each moved from where it was
## rested, its flames with it, its record followed ([method LayoutPlacer.follow_moved]) and what is hidden out of the shot judged
## again; what is dealt goes round where it stands from when the reading starts again. It rests where the set is next built; a
## thing an act names is built again with the set as the reading starts again ([method _as_built]).
func _move_things(moved: Dictionary) -> void:
	_moved_shown = moved.duplicate(true)
	_beside("set").call(&"move_to", moved)
	var relit := false
	for m: Dictionary in placer.follow_moved():
		relit = _light_part.move_lights((placer.on_table[int(m["at"])] as Dictionary).get("lights", []), m["by"]) or relit
	if relit:
		_relight()
	step_clear()
	hide_idle(_idle_spec)
	_dealing_due = true


## What is dealt stepped aside from each thing moved onto it ([method LaidFlat.stepped_clear]): the things stand where they are
## moved, and it goes round them - back where it was planned once nothing is on its place.
func step_clear() -> void:
	var outlines: Array = []
	for e: Dictionary in placer.on_table:
		if _moved_shown.has(String(e.get("name", ""))):
			outlines.append(e["outline"])
	_plan.dealt.step_clear(outlines, _places.seated(_plan.seed_value), _plan.table.get("top", {}))


## Whether a thing an act names is shown moved from where the set standing was stood ([method _move_things]): its acts were
## placed where it stood.
func _acts_moved() -> bool:
	for name: Variant in _moved_stood.keys() + _moved_shown.keys():
		if JSON.stringify(_moved_stood.get(name, {})) != JSON.stringify(_moved_shown.get(name, {})) \
				and ShotReach.named_in(_acts_raw, String(name)):
			return true
	return false


# --- its files as they land --------------------------------------------------------------------------------

## What has landed since last looked - live, a reading can start while the pictures are still being painted.
func _look_again() -> void:
	var dir := files.dir
	if dir.is_empty():
		return
	_watch_files(dir)
	# ...what is dealt's own: each one's picture and each printing's back
	format.asked("dealt_pictures", [dir])
	# The painting of the episode's surface, laid wherever the top takes it ([BuiltTop]: its cloth, its top, a runner...) - or
	# each such surface's own color until it is painted - and its depth, where a height map that lies under it was drawn
	# (`height.json` beside it is its fit)
	var was := top.painting
	if top.take(dir, _picture) and top.painting != was:
		_ground = _lightness()
		_light_part.hand_ground(_ground, BuiltTop.lightness(_plan.unpainted()))
	# a painting that landed after the flames stood (live, it is painted while a reading can already
	# be playing) lights the set again
	if top.painting != _beside("light").get(&"lit_for"):
		_relight()
		_beside("light").call(&"reflect")
	# The set, described while a reading can already be playing: built again when it lands, and the mixes with it - a wash keeps
	# clear of whatever stands. A change of its air alone (the Environment card: what drifts and what is heard) is drawn at
	# once, the things left standing; the reading hears its sound again itself
	if files.stale(["table.json"]):
		set_changed()
	# ...and the work, blocked while it can already be playing: built again over the set as it stands
	if files.stale(["acts.json", "skin.json", WorkInk.FILE]):
		_rebuild_wanted = true
	# The room past it ([RoomPart]), a dark shade of the palette until it is painted; a set seen from every side stands in the
	# dark ([member EpisodePlan.dark_room])
	if _room().call(&"take", _picture(dir.path_join("backdrop.png")), _plan.dark_room,
			Colors.color(String(PrintedFace.palette_of(_plan.look)[0])).darkened(0.25)):
		_beside("light").call(&"reflect")


## Every file of folder [param dir] the set reads as it lands, watched ([FileWatch], once a second for every watcher together).
func _watch_files(dir: String) -> void:
	files.watch(dir, SEEN + STANDS_OF + (format.asked("dealt_files", [], PackedStringArray()) as PackedStringArray), self,
		_landed)


func _landed(_path: String) -> void:
	_pics_dirty = true


## The episode's set read again as it stands now - told at once by what changed it (the Environment card), or seen at the next
## look ([method _look_again]; a file's time is whole seconds, so a change a moment after another may wait for a later one): a
## change of its air and sound alone drawn at once, the things standing; any other built again on a worker ([member
## _rebuild_wanted]).
func set_changed() -> void:
	if format.building() or files.dir.is_empty():
		return
	var now_spec := _set_spec()
	if not _built_spec.is_empty() and _bare(now_spec) == _bare(_built_spec):
		_build_air(now_spec)
		_built_spec = now_spec
	else:
		_rebuild_wanted = true


## The picture at [param path] as it is now, null for none: read on a worker while the show plays (then it looks again), and
## here where a render or a test waits for nothing ([method PicturesRead.latest]).
func _picture(path: String) -> Texture2D:
	return pictures.latest(path, not is_inside_tree() or (ShowFeed.render_waits() and not away_in_tests))


## What is measured of each of the episode's pictures as it is read: the foil key what is dealt is printed by, and its small copy
## in linear light, which the light reads the top's lightness from.
static func _measure(img: Image) -> Dictionary:
	return {"key": FoilPrint.key_of(img), "small": BuiltTop.small_light(img)}


func _picture_key(path: String) -> Vector2:
	return (pictures.measured(path, {}) as Dictionary).get("key", Vector2(0.8, 0.95))


# --- the light, the room and the air -------------------------------------------------------------------------

## The top's lightness where flames may stand ([member NamedPlaces.seen], row by row, linear): whatever lies uppermost there.
func _lightness() -> PackedFloat32Array:
	var small: Variant = (pictures.measured(files.dir.path_join("surface.png"), {}) as Dictionary).get("small")
	return top.lightness(small as Image, _places.seen, _places.seen_by, _plan.unpainted())


## What the light reads of the set, handed to it ([LightPart]) as one is built: where its flames and shades stand, the eye, the
## episode's number, the room, the lamp's base, what the set is aboard, the ground's lightness and the stock's of what is dealt,
## the ground the eye sees - none lit yet.
func _hand_light() -> void:
	_beside("light").call(&"hand", {"props": _props, "camera": _plan.cam_base, "seed": _plan.seed_value,
		"middle": Vector3(BuiltTop.ORIGIN.x, 0.0, BuiltTop.ORIGIN.y), "lying_at": _plan.dealt.pile.middle, "room": _backdrop_mat,
		"lamp_base": _plan.lamp_base, "ambient": _plan.ambient, "ride": _beside("ride").get(&"ride"),
		"lum_rect": _places.seen, "lum_grid": _places.seen_by, "lum": _ground, "flat": BuiltTop.lightness(_plan.unpainted()),
		"seen": TopView.seen_points(_plan.cam_base, _cam.fov, top.top, _places.seen, _places.seen_by),
		"paper_lum": BuiltTop.lightness(Colors.color(_plan.stock("#efe6d2")))})


## The set lit again ([method LightPart.relight]) for the painting it is lit for.
func _relight() -> void:
	_beside("light").call(&"relight", top.painting)


## The room past the set ([RoomPart]), told where it stands as the plan has it now: past the eye, the horizon of a picture with no
## view on the far edge of the plain top, its picture in the episode's folder.
func _room() -> Object:
	var room := _beside("room")
	room.call(&"stand", _plan.cam_base, Vector3(0.0, 0.0, BuiltTop.far_edge()), files.dir)
	return room


## The air ([method AirPart.fill_air]): set [param spec]'s, built for this eye, the light told whether it is foggy. One dealt is
## twirled where a burst marks it ([member Dealt.twirls]).
func _build_air(spec: Dictionary) -> void:
	var air := _beside("air")
	_plan.dealt.twirls = air.call(&"marks", spec, "pirouette")
	var palette: Array = _plan.look["palette"] if _plan.look.get("palette") is Array else []
	_beside("light").call(&"fog", air.call(&"fill_air", spec, _air_stage(), _places, palette, _plan.seed_value))


## Where the air may be, the eye it is seen through and what stands in it ([method AirPart.staged]): the top, the things on it and
## what is dealt (its box too, `stands_in_air`).
func _air_stage() -> Dictionary:
	var standing: Array = placer.on_table.map(func(th: Dictionary) -> AABB: return th["box"])
	standing.append_array(format.asked("stands_in_air", [], []))
	_room()
	return _beside("air").call(&"staged", _places, _plan.cam_base, top.bounds(), standing, top.top, _wind)


# --- asked of it from outside --------------------------------------------------------------------------------

## The folder of the episode standing, "" while none does.
func standing_dir() -> String:
	return files.dir if not _built_key.is_empty() and _cam != null else ""


## The set standing as it was described, made safe ({} while none does).
func standing() -> Dictionary:
	return _built_spec


# --- stood to one side, held still ----------------------------------------------------------------------------------------------

var _carried: Variant = null     # what the set standing before baked, taken up once this one stands


## Its format stood to one side ([StoodAside]) in place of [param before], whose decoded pictures go on to this one, and what it
## baked ([method WorkPhysics.carry]): over the same set it bakes only from where the two plans part.
func went_aside(before: Format) -> void:
	var was := before.part_by("episode_set") as EpisodeSetPart if before != null else null
	if was == null:
		return
	pictures.share(was.pictures)
	if was._work != null and was._tw.physics != null:
		_carried = was._tw.physics.carry()


func build_aside() -> void:
	_key = ""
	_ensure_doc()


func stood_aside(_before: Format) -> void:
	if _carried != null and _work != null and _tw.physics != null:
		_tw.physics.adopt(_carried)
	_carried = null


func halt_aside() -> void:
	if _work != null and _tw.physics != null:
		_tw.physics.halt()


## Held still at [param t]: what is dealt all laid, its work, its ride and its air as they are then, its light at [param light_at]
## - below 0, as it mostly is ([method quiet]) - and the frame sharp.
func pose_aside(t: float, light_at: float) -> void:
	_beside("dealt").call(&"lay_all")
	_tick_camera(0.0)
	_beside("ride").call(&"tick", t)
	if _work != null:
		_work.tick(t)
	_light_part.tick_props(t)
	_light_part.tick(light_at if light_at >= 0.0 else quiet(StoodAside.STILL_AT))
	_clear_frame(t, 1.0)


## Held still as its opening is at [param t], thrown out of focus; its name is the opening's own to show.
func open_aside(t: float) -> void:
	_beside("set").call(&"pose", t)
	_beside("dealt").call(&"pose_dealt", t)
	_tick_camera(0.0)
	_light_part.tick_props(t)
	_light_part.tick(quiet(t))
	_clear_frame(t, 0.0)


func _clear_frame(t: float, pull: float) -> void:
	_tick_air(t)
	var round := _beside("environment")
	if round != null and round.call(&"rig") != null:
		(round.call(&"rig") as EnvironmentRig).tick(t, {})
	_env.adjustment_brightness = 1.0
	sharpen(pull)


## Its lens at [param pull] of the opening's focus pull (0 the intro's blur, 1 sharp).
func sharpen(pull: float) -> void:
	ShowOpening.lens(pull, _beside("opening").call(&"blur"), _attrs)


## A moment at or after [param t] when its light is as it mostly is: the sun out, no bird crossing.
func quiet(t: float) -> float:
	return _light_part._rig.quiet_near(t) if _light_part._rig != null else t


## Its plan from above ([TopPlan]): what is dealt and the pile beside it, the stretch that is worked, the line flames stand behind
## - and, with [param work], the spot things are brought to; {} before it stands.
func plan_of(work := false) -> Dictionary:
	if standing().is_empty():
		return {}
	var d := _plan.dealt
	var laid: Array = []
	for at: Dictionary in d.places:
		laid.append({"outline": Layout.footprint(Vector2((at["pos"] as Vector3).x, (at["pos"] as Vector3).z), d.size * 0.5,
			float(at["yaw"]))})
	if d.source != "none":
		laid.append({"outline": Layout.footprint(Vector2(d.pile.side.x, d.pile.side.z), d.size * 0.5, 0.0), "full": true,
			"label": Rules.say("table/table_preview.plan_pile").strip_edges()})
	var areas: Array = []
	if d.mixed_over().has_area():
		areas.append({"rect": d.mixed_over(), "label": Rules.say("table/table_preview.plan_kept").strip_edges(), "dotted": false})
	if placer.workspace().has_area():
		areas.append({"rect": placer.workspace(), "label": Rules.say("table/table_preview.plan_hands").strip_edges()})
	var words := {}
	for w: String in TopPlan.WORDS:
		words[w] = Rules.say("table/table_preview.plan_" + w).strip_edges()
	var out := TopPlan.of(placer, top.top, standing().get("layers", []), kept_clear(placer.apart()),
		{"words": words, "laid": laid, "areas": areas,
		"lines": [{"z": float(placer.names["flame_line"]), "label": Rules.say("table/table_preview.plan_flames").strip_edges()}]})
	if work:
		var feet: Array = (out["things"] as Array).map(func(t: Dictionary) -> Rect2: return t["bb"]).filter(func(r: Rect2) -> bool: return r.has_area())
		var spot: Vector3 = _plan.work_spot(top.outline, feet)
		out["spots"] = [{"at": Vector2(spot.x, spot.z), "label": Rules.say("table/table_preview.plan_spot").strip_edges()}]
	return out


## Other acts are taken up as it stands ([method rework]), where it stands with acts.
func rework_aside(changed: Array, was: Dictionary, now: Dictionary) -> Callable:
	if changed.any(func(f: String) -> bool: return f != "acts.json") or not was.has("acts.json") or not now.has("acts.json"):
		return Callable()
	return rework.bind(JSON.parse_string(now["acts.json"])) if _work != null and _tw.physics != null else Callable()


## Where each thing stood and what did not ([method LayoutPlacer.told]), what leads its light ([method SetLight.told]), what is
## built into what ([method WrittenWork.laid_told]), how many are dealt (`cards`) and where what is left of them lies (`deck`, ""
## for none).
func told_aside() -> Dictionary:
	var out := placer.told(standing().get("things", []), _plan.cam_base, _cam.fov, _root3)
	out.merge(_light_part.told(out["by_light"]))
	out.erase("by_light")
	var side := "deck_right" if _plan.dealt.pile.side.x > 0.0 else "deck_left"
	return out.merged({"laid": _tw.laid_told() if _work != null else [], "cards": _plan.dealt.places.size(),
		"deck": "" if String(_plan.dealt.source) == "none" else Rules.say("table/table_preview." + side)})


func boxes_aside() -> Variant:
	return placer.on_table


func ground_aside() -> Variant:
	return {"bounds": top.bounds(), "y": 0.0}


## Its plan ([method plan_of]), each thing numbered by `numbers`; `placed` where everything stood, `work` the spot things are
## brought to, where `worked` says any are.
func seen_plan(_aside: StoodAside, args: Dictionary) -> Dictionary:
	var drawn := plan_of(bool(args.get("worked", false)))
	var out := StoodAside.shown(await TopPlan.picture(drawn, args.get("numbers", {})))
	if not out.has("error"):
		out["placed"] = told_aside()
		if drawn.has("spots"):
			out["work"] = (drawn["spots"] as Array)[0]["at"]
	return out


## What on it can be worked, in words ([method Work.parts_report]).
func seen_parts(_aside: StoodAside, _args: Dictionary) -> Dictionary:
	return {"parts": _work.parts_report()}


func seen_checks(aside: StoodAside, args: Dictionary) -> Dictionary:
	return await _tw.checked_aside(aside, args["names"])


func seen_act(aside: StoodAside, args: Dictionary) -> Dictionary:
	return await _tw.act_aside(aside, String(args["name"]))


func seen_built(aside: StoodAside, args: Dictionary) -> Dictionary:
	return await _tw.built_aside(aside, String(args["name"]))
