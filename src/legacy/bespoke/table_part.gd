extends FormatPart
class_name TablePart

## TablePart - a show at a table, seen from its head: what any table show is in the table's definition (data/formats/table.json),
## whatever is done at it - cards read, a face painted, a game played. The rest of the show is parts beside it, reached by key and
## handed their inputs: the world and its eye (`world`, `tripod`), the light (`light`), the room past the table (`room`), what the
## table rides (`ride`), the air (`air`), the words followed and the acts placed (`spine`, `gaps`, `beats`), the work (`work`),
## what stands (`set`), the cards dealt on it (`cards`: none in an episode that draws none) and the opening (`opening`).
##
## It holds the show's plan ([TablePlan]: one seeded stream deciding the eye, the lamp, the deck and the spread together) in its
## [member state], what the parts beside it read ([TableState]), and builds the episode from it: the eye, the lamp and the room's
## dark, the table and its things ([TableBuild]), the pictures as they land - the cards made for the plan before the table stands
## round them, their shuffle planned once it stands. Everything is a function of show time: the acts are the reading's own marks,
## placed in the rests the voice left for them by the `gaps` part, so a render draws exactly what the live reading drew, and a
## scrub lands the table where the reading is. Its frame ticks the parts beside it in their order: the cards, the eye, the ride,
## the work, the light, the air.
##
## The look is the episode's. The cloth and the room are its pictures; the table itself (its top's shape, edge and wood, and the
## cloths laid on it) is the set dresser's, built by [Tables]; the props and the light come from its look through [TableLook]'s
## registries, and the rest (the camera's height, where the deck sits) is sampled from the episode's seed. A picture still being
## painted is a placeholder until it lands.
##
## Nothing is built on the app's thread: an episode's table is built on a worker, out of the tree, the show waiting for it as it
## waits for its bake, and put back ([method _build_away]). A render and a test build where they stand, their frames waiting for
## nothing; a preview's table is built aside too ([method TablePreview._stand]).
##
## A thing moved on the Props card ([method moved_of]) is shown there at once, the table left standing ([method _move_things]),
## and rests there as the table is next built.
##
## Test: tests/legacy/bespoke/table_plan_check.gd, tests/legacy/bespoke/table_work_live_check.gd,
## tests/legacy/bespoke/table_thread_check.gd, tests/legacy/bespoke/table_moved_check.gd.

## A table as its definition makes it, for a test or a tool that drives one by hand: the format it stands in is its `format`
## (mount, advance and release that).
static func made() -> TablePart:
	return Format.make("table").part_by("table") as TablePart

# What it reads of the format it is a part of ([Format]): asked of it, never held.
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


var stage: SubViewport:
	get:
		return format.stage
	set(x):
		format.stage = x


func part(script: Script) -> FormatPart:
	return format.part(script)


func where(role: String) -> Vector3:
	return format.where(role)


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs)


# What it reads of the parts beside it, reached by key and never by class: the world's root, environment and eye ([member
# Format.world_root]); the light's lamp, fill, flames and rig ([LightPart]); the room's picture ([RoomPart]); what the table rides
# and its wind ([RidePart]); the air's staging ([AirPart]); whether the eye is photographed for its agents ([TripodPart]). The
# table's own scripts and its tests read them here.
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
		return (_beside("light")).get(&"lamp")
var _fill: DirectionalLight3D:
	get:
		return (_beside("light")).get(&"fill")
var _noise: FastNoiseLite:
	get:
		return (_beside("light")).get(&"noise")
var _light_part: SetLight:
	get:
		return (_beside("light")).get(&"rig")
var _lights: Array:
	get:
		return (_beside("light")).get(&"lights")
	set(x):
		(_beside("light")).set(&"lights", x)
var _backdrop: MeshInstance3D:
	get:
		return (_beside("room")).get(&"backdrop")
var _backdrop_mat: ShaderMaterial:
	get:
		return (_beside("room")).get(&"material")
var _ride: Dictionary:
	get:
		return (_beside("ride")).get(&"ride")
	set(x):
		(_beside("ride")).set(&"ride", x)
var _wind: Dictionary:
	get:
		return (_beside("ride")).get(&"wind")
	set(x):
		(_beside("ride")).set(&"wind", x)
var _movers: Array:
	get:
		return (_beside("ride")).get(&"movers")
	set(x):
		(_beside("ride")).set(&"movers", x)
var _air: Effects.Air:
	get:
		return (_beside("air")).get(&"effects")
## Photographed for the agents who make it ([TablePreview]) rather than shown: seen in the frame it is dressed for, whatever frame
## the show is in (the eye's).
var previewed: bool:
	get:
		return (_beside("tripod")).get(&"previewed")
	set(x):
		(_beside("tripod")).set(&"previewed", x)


## The part beside it keyed [param k] in its definition.
func _beside(k: String) -> FormatPart:
	return format.part_by(k)

## The table every episode had before (width, thickness, depth), centered at TABLE_Z, its top at y = 0 ([constant
## Tables.DEFAULT_TOP]; the room measures from its far edge); the cloth on it.
const TABLE := Vector3(1.9, 0.05, 0.85)
const TABLE_Z := 0.02
const VFOV := TableLook.VFOV
## Where the cloth's lightness is gathered for the light ([member SetLight.lum]): the stretch of the table the camera can see.
const LUM_RECT := TableLook.SEEN_RECT
const LUM_GRID := TableLook.SEEN_GRID
## The render layer of a thing with no flame: off the cloth's layer, so the shade a thing presses
## into the cloth falls on the cloth alone.
const THING_LAYER := 1 << 1
## The intro's focus pull: it starts this long before the reading opens and takes this long after it
## (seconds) - the opening every show at a table or a desk shares ([ShowOpening]).
const FOCUS_PULL := ShowOpening.FOCUS_PULL
## Lead and tail around each action group: as its placing part places them, which the plan sizes the script's rests by.
const LEAD := ReadingFollower.GAP_LEAD
const TAIL := ReadingFollower.GAP_TAIL


## The table standing as the parts beside it read it ([TableState]): the plan, where the acts fell, the episode's clock, what
## stands, the top's outline, the pictures as they land and whether it is built aside. Its fields are read and written here by
## the names below.
var state := TableState.new()
## What the episode decided ([TablePlan]): written when it loads, read by everything after.
var _plan: TablePlan:
	get:
		return state.plan
	set(x):
		state.plan = x
## Where the acts fell, from the placing part ([method planned_first]).
var _sched: Array:
	get:
		return state.sched
	set(x):
		state.sched = x
## The episode's clock ([method advance]).
var _now: float:
	get:
		return state.now
	set(x):
		state.now = x
## The top's outline, read once (Tables.sdf), for the thousands of spots a thing is tried at.
var _top_o: Dictionary:
	get:
		return state.top_o
	set(x):
		state.top_o = x
## Built aside, on a worker thread ([method TablePreview._stand]): its long loops then [method _breathe].
var aside: bool:
	get:
		return state.aside
	set(x):
		state.aside = x
## The cards dealt on the table ([CardsPart]), its `cards` beside it, reached by key; null where none is beside it. Taken once its
## parts are made ([method took_parts]), with what the air asks of it: what covers the cloth and the moments it can burst on.
var _cards_beside: FormatPart = null
var _cover := Callable()
var _moments := Callable()

var _subs: Object = null
var _source := ""                   # the reading's script
## The words as heard and matched to the script's: the spine's ([SpineState], the part before it in its definition), taken once.
var _follow: ReadingFollower:
	get:
		return spine_st.follower
var _built_key := ""             # the episode the table standing was built for ([method _seek_to])
var _released := false           # let go by the session that had it ([method release]) - what makes the next reading of it a seek
var _key := ""

var _furniture := {}                 # the table itself, built (Tables.build): its top and its layers
var _top := {}                       # ...its top, made safe: where cards and things may lie
var _painting_tex: Texture2D = null  # the episode's surface painting, as laid on the table
var _height_tex: Texture2D = null    # ...the painter's height map of it, when one lined up with it
var _props: Node3D
var _probe: ReflectionProbe
var _lum := PackedFloat32Array()      # the table's linear luminance where candles may stand (LUM_RECT); empty: not yet built
var _table_mt := -2                   # the table file's time when it was last built (-1: none)

var _mtimes := {}
var _textures := {}
# an episode file the table reads changed ([FileWatch], [method _landed]): look again at the next frame
var _pics_dirty := true
var _watching := {}                # path -> true: the episode's files watched ([method _watch_files])
var _loading := {}                 # path -> its _Reading: a picture read on a worker ([method _picture])
## Whether what stands out of the shot for nobody is hidden ([method hide_idle]): on a table played, never on a preview, whose
## acts are still being written ([TablePreview]).
var hides_idle := true
var _acts_raw: Variant = null       # the acts the work was last bound to, as written
var _idle: Array = []               # the things hidden out of the shot for nobody ([method hide_idle])
var _idle_spec := {}                # the table they were judged on
## A table played is built on a worker too, the show waiting for it as it waits for its bake: taken out of the tree and
## built aside ([method _build_away]) - the build in hand, -1 when none - and put back where it was. Its leaving then is
## no teardown (`_away`, [method _exit_tree]); and a table built aside for the show bakes on a thread of its own once it
## is back (`live_build`, [method WorkPhysics.build]). A render and a test build where they stand.
var _build_task := -1
var _away := false
var live_build := false
## ...and a test that builds a table played as the app does, on a worker (tests/legacy/bespoke/table_thread_check.gd).
static var away_in_tests := false
var _away_from: Node = null
var _away_at := -1
var _resized_away := false


## The table stood from its set dresser's `table.json` is a part of its own ([TableBuild]): the furniture, the things and the deck
## box, the light, the air and the work, on the table's worker.
var _builder := TableBuild.new()


func _init() -> void:
	_builder.tp = self
	_things_part.format = self
	state.things = _things_part
	state.picture = _picture
	state.picture_key = _picture_key


## The things on the table are a part of their own ([TableThings]): where each stands, and what stands where - the
## light, the wash and the blueprint read what stood.
var _things_part := TableThings.new()


## The work at the table is the definition's `work` part's, its acts the episode's written ones: what the
## set dresser's working parts do by themselves - a clock's hands, steam off a brew - and the puppeteer's acts, run when the
## reading cues them. The table builds it, has it placed and ticks it in its frame through that part.
var _work: Work:
	get:
		return _tw.work
## ...and its table part, which holds what the table built and works by ([WorkActs]): the work's first member, made as the
## work is first asked for.
var _tw: WorkActs:
	get:
		if _tw_held == null:
			_tw_held = WorkActs.new((format.part_by("work")).get(&"work"))
			_tw_held.format = self
		return _tw_held
var _tw_held: WorkActs = null
# the table as it was last built from ([method _build_table]), to tell a change of its air alone
var _built_spec := {}
# what it stands on changed live: built again on a worker, never on this thread ([method advance])
var _rebuild_wanted := false
## Where the episode's Props card moves its things (`{name: place}`, [constant SetPlaces.FACET]): as the table standing was
## stood with them, and as it is shown now ([method _move_things]).
var _moved_stood := {}
var _moved_shown := {}
var _slots_planned: Array = []   # the spread as the plan laid it, before it stepped aside from a moved thing
var _slots_for: TablePlan = null
var _cards_due := false               # a thing moved since the cards' shuffle was planned round what stands
var _acts_mt := -2                    # the acts file's time when the work was last built (-1: none)
var _ink_mt := -2                     # ...and TeX's layout of what it writes ([WorkInk]), likewise
var _skin_mt := -2                    # ...and the designs painted on it ([WorkPaint], `skin.json`)
var _est := PackedFloat32Array()      # each spoken word's estimated time ([method TablePlan.estimated_times])


# --- mount -----------------------------------------------------------------------------------

func mount(_st: SubViewport) -> void:
	# (the work and the table's member of it made here, on the app's thread, before any build asks for them)
	_tw.format = self
	(_beside("tripod")).set(&"dressed", TableLook.DRESSED)
	_build_world()


## What the table stands in its world (data/formats/table.json: its root, its eye and its light are the parts' before it, the room
## past the table too): the things' node and what they reflect.
func _build_world() -> void:
	_props = Node3D.new()
	_root3.add_child(_props)
	_builder._make_probe()


# --- the Format contract -----------------------------------------------------------------------

func owns_bookend() -> bool:
	return true


## The words are spoken, not printed: the karaoke line stays (return false). Its clock is the
## table's.
func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_key = ""
	return false


func begin_session() -> void:
	_key = ""


func release() -> void:
	# ...a table being built is waited for and put back, so the stage it is on lets it go with the rest
	_settle_away()
	_subs = null
	_key = ""
	_released = true


func _exit_tree() -> void:
	# (taken out to be built on a worker, and coming back: its show, its stage and its sounds are its own still)
	if _away:
		return
	# ...its sounds stopped, and the show's time never waits on a table that is gone (only on this one's: a preview's never
	# waited)
	(format.part_by("work")).call(&"let_go")
	# the physics' own thread stopped with it (what is asked after bakes on the caller's thread: [method WorkPhysics.clear])
	if _work != null and _tw.physics != null:
		_tw.physics.clear()


func on_stage_resized(_size: Vector2) -> void:
	if _build_task >= 0:
		_resized_away = true
		return


## What the work draws off where it first stood, and why, for a feedback capture ([method WorkActs.drawn_report]).
func work_report() -> Array:
	return _tw.drawn_report(_now) if _work != null and _build_task < 0 else []


## Which episode is playing, and where (a report from the feedback console): its folder, show and seed,
## and the episode's own time now.
func episode_report() -> Dictionary:
	if _plan == null:
		return {}
	return {"dir": String(_plan.pay.get("dir", "")), "show": String(_plan.pay.get("show", "")),
		"seed": int(_plan.pay.get("seed", 0)), "at": snappedf(_now, 0.01)}


## The spine, the part that follows the words heard ([SpinePart]), and the words as it follows them ([SpineState]).
func spine() -> FormatPart:
	return format.part_by("spine")


var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]): the words as the spine
## follows them, and the cards beside it.
func took_parts() -> void:
	spine_st = SpineState.of(format)
	_cards_beside = format.part_by("cards")
	_cover = Callable(_cards_beside, &"cover_at") if _cards_beside != null else _uncovered
	_moments = Callable(_cards_beside, &"air_moments") if _cards_beside != null else _no_moments


## The script's words [param spoken] followed from word [param from] (-1 from the top), its acts handed to the placing part and
## none placed: a mid-way start's past just before 0 ([member ReadingFollower.near_past]).
func _follow_from(spoken: PackedStringArray, from: int) -> void:
	_follow.near_past = true
	spine_st.follow_words(spoken, PackedByteArray(), from, _est)
	(format.part_by("gaps")).call(&"take_acts", _plan.parse.get("actions", []) if not _plan.parse.is_empty() else [])
	_sched = []


## Where the acts fell, from the placing part, handed to the work ([method BeatsPart.place]): asked by the spine each time it
## plans.
func planned_first() -> void:
	_sched = (format.part_by("gaps")).call(&"schedule")
	(format.part_by("work")).call(&"place_written", _sched, _plan.parse, _follow.said0, _follow.said1, _est, _now)


func advance(_features: Variant, delta: float, _bookend: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	# The episode's clock: the reading's, and a reading started again in it (a scrub, [method _seek_to]) on the clock of
	# the one the table was made for ([member ReadingFollower.offset])
	_now = heard_now(_subs, t) + _follow.offset
	# ...a table being built on a worker: nothing of it touched until it is done and back
	if _build_task >= 0:
		if not WorkerThreadPool.is_task_completed(_build_task):
			return
		_settle_away()
	_ensure_doc()
	if _build_task >= 0:
		return
	if not _loading.is_empty():
		_take_pictures()
	if _pics_dirty:
		_pics_dirty = false
		_poll_pictures()
		# what it stands on changed while it plays (a hand's edit, the set dresser landing): the episode made again on a worker,
		# the show held as for any build - built here, a table of twenty things held this thread half a minute while the sound
		# played on
		if _rebuild_wanted:
			_rebuild_wanted = false
			if not aside and is_inside_tree() and _subs != null and is_instance_valid(_subs) \
					and (away_in_tests or not ShowFeed.render_waits()):
				_build_away(_subs.get(&"document"), _plan.pay, _source, feed.intro_hold)
				return
			_stand_table()
	if not _plan.parse.is_empty() and _subs != null and is_instance_valid(_subs):
		# the words heard handed to the spine, which has its placing part place the acts where more came ([method planned_first])
		_now = heard_now(_subs, t) + _follow.offset
		spine().take_words(heard_words(_subs), false)
		_now = heard_now(_subs, t) + _follow.offset
		if _scrub_said >= 0 and _scrub_said < SCRUB_SAID and not is_same(_sched, _sched_said):
			_say_scrub_plan()
		# ...and to a game's pictures, whose mouths and cuts follow who says what ([method WorkGame.hear])
		if _tw.game != null:
			_tw.game.hear(heard_words(_subs), heard_phones(_subs), _follow.offset)
	if _cards_beside != null:
		_cards_beside.call(&"pose_cards", _now)
	_tick_camera(_now)
	_tick_ride(_now)
	# the work played here in the frame, after the cards, the eye and the ride, before what follows it; then the show held while
	# what is in things, the bricks' record or the game's is behind it ([method WorkPart.waits], the episode's clock its
	# follower's offset ahead of the show's), and the work heard ([WorkSounds], [method WorkPart.heard]): the table on the stage
	# only - a preview stands one and never advances it
	var work_part := format.part_by("work")
	work_part.call(&"tick", _now)
	work_part.call(&"waits", _now, _follow.offset)
	work_part.call(&"heard", _now, self)
	((_beside("light")) as Object).call(&"tick", _now)
	_tick_air(_now)

# --- the episode ----------------------------------------------------------------------------------

func _ensure_doc() -> void:
	if _subs == null or not is_instance_valid(_subs):
		return
	if not _key.is_empty() and not doc_changed(_subs):
		return
	var d: Dictionary = _subs.get(&"document")
	var pay: Dictionary = d.get("table", {}) if d.get("table") is Dictionary else {}
	var src := String(d.get("source", ""))
	var key := "%s|%d|%d" % [String(pay.get("dir", "")), int(pay.get("seed", 0)), hash(src)]
	if key == _key:
		# a thing moved on the Props card: shown there at once, the table left standing
		var moved := moved_of(pay)
		if _work != null and JSON.stringify(moved) != JSON.stringify(_moved_shown):
			_move_things(moved)
		return
	# The same episode read again from another word (a scrub) is a seek: the table standing, its acts and what was baked
	# of them stand - while its table and its acts are as they were built from (blocked again, it is a new table). Only
	# as a session let it go: whoever empties the key itself means a table built again
	var again := _released and key == _built_key and _work != null and not _plan.parse.is_empty() and _as_built(pay)
	_released = false
	if again:
		_key = key
		_seek_to(d)
		if JSON.stringify(moved_of(pay)) != JSON.stringify(_moved_shown):
			_move_things(moved_of(pay))
		# (the cards' shuffle planned again round what stands now: too long to plan at every step of a dial)
		if _cards_due and _cards_beside != null:
			_cards_due = false
			_cards_beside.call(&"table_stood")
		return
	_key = key
	_built_key = key
	if not aside and is_inside_tree() and (away_in_tests or not ShowFeed.render_waits()):
		_build_away(d, pay, src, feed.intro_hold)
	else:
		_make_episode(d, pay, src, feed.intro_hold)


## The episode [param d] (its `table` [param pay], its script [param src]) made and built, the show's intro held [param hold] -
## where it stands, or on a worker ([method _build_away]).
func _make_episode(d: Dictionary, pay: Dictionary, src: String, hold: float) -> void:
	# A new episode is a new plan ([method TablePlan.make]): a function of the document, the set dresser's table as its
	# file says now and the show's intro hold, and nothing of the last one's survives into it. The format builds from it
	# and decides nothing of its own.
	_source = src
	_plan = TablePlan.make(d, _builder._table_json(pay), hold)
	var spoken: PackedStringArray = _plan.parse.get("spoken", PackedStringArray()) if not _plan.parse.is_empty() \
		else PackedStringArray()
	_est = _word_times(spoken)
	# ...a mid-way start's past just before 0 ([member ReadingFollower.near_past]): what its acts did is baked before the first
	# frame
	_follow_from(spoken, _plan.start_si)
	var t0 := Time.get_ticks_msec()
	_build_episode()
	print("ghost: card table - %s #%d, %d cards, %d actions, %d things (built in %d ms%s)"
		% [String(pay.get("show", "?")), _plan.seed_value,
		(pay.get("cards", []) as Array).size(), (_plan.parse.get("actions", []) as Array).size(), _things_part.on_table.size(),
		Time.get_ticks_msec() - t0, ", on a worker" if live_build else ""])


## The episode built on a worker ([member _build_task]), the show held meanwhile as for its bake: out of the tree first
## (a worker may touch no node in it), the last table's sounds and bake stopped (its thread reads what is built again),
## and back in [method _settle_away]. The reflection probe is freed first and made again as the table comes back: a
## probe that updates once catches its six faces a frame each, and one taken out of the world partway stays on the
## renderer's list with no world to draw.
func _build_away(d: Dictionary, pay: Dictionary, src: String, hold: float) -> void:
	(format.part_by("work")).call(&"hush")
	if _work != null and _tw.physics != null:
		_tw.physics.clear()
	_builder._drop_probe()
	var away := _away_node()
	_away_from = away.get_parent()
	_away_at = away.get_index()
	_away = true
	aside = true
	live_build = true
	_away_from.remove_child(away)
	(format.part_by("work")).call(&"hold_show")
	_build_task = WorkerThreadPool.add_task(_make_episode.bind(d, pay, src, hold), false, "the episode's table")


## What leaves the tree while the table is built on a worker: its whole format, its world with it (the eye and the environment the
## build sets are its [WorldPart]'s) - the part alone where no format holds it.
func _away_node() -> Node:
	return format if format != null and (format.get_parent() != null or _away) else self


## A table built on a worker, done ([method Workers.wait]ed for, if it is not yet: a session let go mid-build) and put back.
func _settle_away() -> void:
	if _build_task < 0:
		return
	Workers.wait(_build_task)
	_build_task = -1
	aside = false
	live_build = false
	if _away_from != null and is_instance_valid(_away_from):
		var away := _away_node()
		_away_from.add_child(away)
		_away_from.move_child(away, mini(_away_at, _away_from.get_child_count() - 1))
	if _probe == null:
		_builder._make_probe()
	_away = false
	_away_from = null
	if _resized_away:
		_resized_away = false
		on_stage_resized(Vector2(stage.size) if stage != null else Vector2.ZERO)


## Where episode [param pay]'s Props card moves its things (`{name: place}`, [constant SetPlaces.FACET]): as its document hands
## them, else as its folder keeps them ([method SetPlaces.of_episode]) - never a version of the set dresser's table.
static func moved_of(pay: Dictionary) -> Dictionary:
	return SetPlaces.each_safe(pay["moved"]) if pay.get("moved") is Dictionary \
		else SetPlaces.of_episode(String(pay.get("dir", "")))


## The things shown where [param moved] puts them ([method SetPart.move_to]), the table left standing: each moved from where the
## table rested it, its flames with it, its record followed ([method LayoutPlacer.follow_moved]) and what is hidden out of the
## shot judged again; the cards go round where it stands from when the reading starts again. It rests where the table is next
## built ([method TableBuild._build_table]); a thing an act names is built
## again with the table as the reading starts again ([method _as_built]).
func _move_things(moved: Dictionary) -> void:
	_moved_shown = moved.duplicate(true)
	format.part_by("set").call(&"move_to", moved)
	var relit := false
	for m: Dictionary in _things_part.placer.follow_moved():
		relit = _light_part.move_lights((_things_part.on_table[int(m["at"])] as Dictionary).get("lights", []), m["by"]) or relit
	if relit:
		_relight()
	step_cards_clear()
	hide_idle(_idle_spec)
	_cards_due = true


## The spread stepped aside from each thing moved onto it ([method CardPositions.stepped_clear]): the things stand where they
## are moved, and the cards go round them - back where they were planned once nothing is on their place.
func step_cards_clear() -> void:
	if _plan == null:
		return
	if _slots_planned.is_empty() or not is_same(_slots_for, _plan):
		_slots_for = _plan
		_slots_planned = _plan.slots
	var outlines: Array = []
	for e: Dictionary in _things_part.on_table:
		if _moved_shown.has(String(e.get("name", ""))):
			outlines.append(e["outline"])
	var slots := CardPositions.stepped_clear(_slots_planned, outlines, _plan.seed_value, _plan.table.get("top", {}),
		_plan.box_keep(), _plan.box_center())
	if not is_same(slots, _plan.slots):
		_plan.slots = slots


## Whether a thing an act names is shown moved from where the table standing was stood ([method _move_things]): its acts were
## placed where it stood.
func _acts_moved() -> bool:
	for name: Variant in _moved_stood.keys() + _moved_shown.keys():
		if JSON.stringify(_moved_stood.get(name, {})) != JSON.stringify(_moved_shown.get(name, {})) \
				and ShotReach.named_in(_acts_raw, String(name)):
			return true
	return false


## Whether episode [param pay]'s `table.json` and `acts.json` are as the table standing was built from, and no thing an act names
## is moved since ([method _acts_moved]).
func _as_built(pay: Dictionary) -> bool:
	if _acts_moved():
		return false
	var dir := String(pay.get("dir", ""))
	var mt := func(f: String) -> int: return FileAccess.get_modified_time(dir.path_join(f)) if FileAccess.file_exists(dir.path_join(f)) else -1
	return int(mt.call("table.json")) == _table_mt and int(mt.call("acts.json")) == _acts_mt and int(mt.call("skin.json")) \
		== _skin_mt \
		and int(mt.call(WorkInk.FILE)) == _ink_mt


## A scrub in the episode standing, [param d] the reading started again ([ReadingFollower.seek]). Nothing is built or
## baked again: the table keeps the clock of the reading it was made for, the new reading's words come on it where they
## were heard before, and every act planned from them stands - so returning to a moment baked is looking its frames up,
## and a moment never reached is baked on from where the bake had got to.
func _seek_to(d: Dictionary) -> void:
	var spoken: PackedStringArray = _plan.parse.get("spoken", PackedStringArray())
	var si := 0
	var sw: Variant = d.get("start_words", PackedStringArray())
	# ...a reading from the top is no scrub: it has an intro of its own ([method _restart])
	if not (sw is PackedStringArray and not (sw as PackedStringArray).is_empty()):
		_restart()
		return
	if sw is PackedStringArray and not (sw as PackedStringArray).is_empty() and not spoken.is_empty():
		si = maxi(WordMatch.find_run(spoken, sw, int(d.get("start_index", -1))), 0)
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
	_scrub_said = 0
	print("ghost: card table - the same episode again from word %d, at %.1f s of it: the table and its bake stand (baked to %.1f s)" % [
		si, at, _tw.physics.baked_to() if _tw.physics != null else 0.0])


## How many of a scrub's plans the log says ([method _say_scrub_plan]), and how many it has said (-1: no scrub yet).
const SCRUB_SAID := 12
var _scrub_said := -1
var _sched_said: Array = []


## A plan made after a scrub, said in the log: the clock, how far the words heard are matched into the script and when, and
## when each card's act falls - what a card held up past its moment is read from.
func _say_scrub_plan() -> void:
	_sched_said = _sched
	_scrub_said += 1
	var known := _follow.known_last()
	var acts := PackedStringArray()
	for e: Variant in _sched:
		var kind := String(((e as Dictionary)["a"] as Dictionary).get("kind", ""))
		if CardActions.REGISTRY.has(kind) or not CardActions.source_of(kind).is_empty():
			acts.append("%s %.1f" % [kind, float((e as Dictionary)["t0"])])
	print("ghost: card table - after the scrub, plan %d: the clock %.1f, %d words heard, matched to word %d (said at %.1f); %s"
		% [_scrub_said, _now, heard_words(_subs).size(), known, _follow.said1[known] if known >= 0 else -1.0, ", ".join(acts)])


## Each spoken word's time as the table plans on it: a kept take's, where the episode has one made from its script (`take`, the
## document's - [method TablePlan.take_times]), else the estimate ([method TablePlan.estimated_times]).
func _word_times(spoken: PackedStringArray) -> PackedFloat32Array:
	var est := _plan.estimated_times(spoken.size())
	var take := String(_plan.pay.get("take", ""))
	if take.is_empty() or not FileAccess.file_exists(take.get_basename() + ".json"):
		return est
	var side: Variant = JSON.parse_string(FileAccess.get_file_as_string(take.get_basename() + ".json"))
	var words: Array = (side as Dictionary).get("words", []) if side is Dictionary \
		and (side as Dictionary).get("words") is Array else []
	return TablePlan.take_times(spoken, est, words)


## The same episode read again from the top (a Stop, then a Play): the table and what was baked of it stand, but its
## clock and its plan's times start over, with the intro the show holds now - its words come on the new reading's own
## clock, intro and all, and every act begins again as its words come. A scrub's seek would keep the last reading's
## clock, so the table would stand ahead of the voice through a changed intro.
func _restart() -> void:
	var spoken: PackedStringArray = _plan.parse.get("spoken", PackedStringArray())
	_plan.hold = feed.intro_hold
	_est = _word_times(spoken)
	_follow_from(spoken, -1)
	_work.last_now = -INF
	_work.begun = {}
	_work._full = true
	print("ghost: card table - the same episode again from the top, its intro %.1f s: the table and its bake stand (baked to %.1f s)" % [
		_plan.hold, _tw.physics.baked_to() if _tw.physics != null else 0.0])


## The episode built from what its plan decided ([member _plan]): the camera, the light, the cards ([CardsPart]), the table and
## its things, the room.
func _build_episode() -> void:
	# The camera, the light and the room's dark, as the plan decided them: the lamp aimed at the middle of the table
	_cam.transform = _plan.cam_base
	_cam.fov = _plan.fov
	((_beside("light")) as Object).call(&"aim", _plan.lamp_at, Vector3(0.0, 0.0, -0.1), _plan.lamp_color, _plan.lamp_base,
		_plan.fill)
	_env.background_color = _plan.background
	_env.ambient_light_color = _plan.ambient["color"]
	# This episode's pictures are kept across its sessions (each Play, each scrub): decoding a dozen full-size
	# paintings on the main thread is a visible hitch. Another episode's go.
	var keep_dir := String(_plan.pay.get("dir", "")) + "/"
	for k: Variant in _textures.keys():
		if not String(k).begins_with(keep_dir):
			_textures.erase(k)
			_mtimes.erase(String(k))
	# The cards, made for the plan before the table stands round them
	if _cards_beside != null:
		_cards_beside.call(&"make_cards")
	_stand_table(_plan.table)
	_place_backdrop()
	_poll_pictures()
	# ...what casts a candle's shadow cut fine enough for its paraboloids ([ShadowCasters], [method Flame.shadow])
	ShadowCasters.cut_under(_root3)


## The table stood from its set dresser's file ([TableBuild], [param spec] the table made safe when it was just read) and the
## deck's shuffle planned round what stands ([CardsPart]).
func _stand_table(spec: Dictionary = {}) -> void:
	_builder._build_table(spec)
	if _cards_beside != null:
		_cards_beside.call(&"table_stood")


## What the deck stands first among the things ([CardsPart]: its box, `{}` where it has none), on the table's worker: the table's
## things stand round it.
func _stand_deck(things: Array, built: Array) -> Dictionary:
	return _cards_beside.call(&"stand_box", things, built) if _cards_beside != null else {}


## Pictures that have landed since last looked - live, a reading can start while the deck is
## still being painted.
func _poll_pictures(force := false) -> void:
	var dir := String(_plan.pay.get("dir", ""))
	if dir.is_empty():
		return
	_watch_files(dir)
	# ...the cards' own: each card's picture and each printing's back ([CardsPart])
	if _cards_beside != null:
		_cards_beside.call(&"poll_pictures", dir, force)
	# The painting of the episode's surface, laid wherever the table takes it ([Tables]: its cloth, its top, a runner...)
	# - or each such surface's own color until it is painted
	var cloth := _picture(dir.path_join("surface.png"), force)
	# ...and its depth, where the painter drew a height map that lies under it (`height.json` beside it is its fit:
	# TableProducer._land_height)
	var depth := _picture(dir.path_join("height.png"), force) if FileAccess.file_exists(dir.path_join("height.json")) else null
	if cloth != _painting_tex or depth != _height_tex:
		var relit := cloth != _painting_tex
		_painting_tex = cloth
		_height_tex = depth
		_apply_painting()
		if relit:
			_lum = _surface_lum()
			_light_part.hand_ground(_lum, _cloth_lum())
	# a cloth that landed after the candles stood (live, it is painted while a reading can already
	# be playing) lights the table again
	if _painting_tex != (_beside("light")).get(&"lit_for"):
		_relight()
		_builder._reflect()
	# The table, set while a reading can already be playing (live, the set dresser works beside the painter): built again when it
	# lands, and the shuffle's chain with it - a wash goes round whatever stands A change of its air alone (the Environment card:
	# what drifts and what is heard) is drawn at once, the things left standing; the reading hears its sound again itself
	var tpath := dir.path_join("table.json")
	if (FileAccess.get_modified_time(tpath) if FileAccess.file_exists(tpath) else -1) != _table_mt:
		table_changed()
	# ...and the work, blocked while it can already be playing: built again over the table as it stands
	var apath := dir.path_join("acts.json")
	var spath := dir.path_join("skin.json")
	var ipath := dir.path_join(WorkInk.FILE)
	if (FileAccess.get_modified_time(apath) if FileAccess.file_exists(apath) else -1) != _acts_mt \
			or (FileAccess.get_modified_time(spath) if FileAccess.file_exists(spath) else -1) != _skin_mt \
			or (FileAccess.get_modified_time(ipath) if FileAccess.file_exists(ipath) else -1) != _ink_mt:
		_acts_mt = FileAccess.get_modified_time(apath) if FileAccess.file_exists(apath) else -1
		_skin_mt = FileAccess.get_modified_time(spath) if FileAccess.file_exists(spath) else -1
		_ink_mt = FileAccess.get_modified_time(ipath) if FileAccess.file_exists(ipath) else -1
		_rebuild_wanted = true
	# The room past the table ([RoomPart]), a dark shade of the palette until it is painted; a game's table stands in the dark,
	# seen from every side ([member TablePlan.dark_room]): no room picture behind it
	var room := _picture(dir.path_join("backdrop.png"), force)
	var pal2: Array = _plan.look.get("palette", TableLook.FALLBACK_PALETTE)
	if _room().call(&"take", room, _plan.dark_room, Colors.color(String(pal2[0])).darkened(0.25)):
		_builder._reflect()

## The painting and its height map laid on whatever surfaces of the table take them, the map shifted
## onto the painting as its fit found (`height.json`).
func _apply_painting() -> void:
	var shift := Vector2.ZERO
	var fit_path := String(_plan.pay.get("dir", "")).path_join("height.json")
	if _height_tex != null and FileAccess.file_exists(fit_path):
		var fit: Variant = JSON.parse_string(FileAccess.get_file_as_string(fit_path))
		if fit is Dictionary and (fit as Dictionary).get("shift") is Array and ((fit as Dictionary)["shift"] as Array).size() \
			== 2:
			shift = Vector2(float(fit["shift"][0]), float(fit["shift"][1]))
	Tables.apply_painting(_furniture, _painting_tex, _height_tex, shift)


## The painting small, in linear light - what [method Tables.surface_lum] reads the table's lightness from. Made once
## per picture, from the file rather than read back from the GPU (which a probe's dummy renderer cannot do). Null when
## there is no picture.
func _painting_small(path: String) -> Image:
	var key := path + "|small"
	if _textures.has(key) and int(_mtimes.get(key, -1)) == int(_mtimes.get(path, -2)):
		return _textures[key]
	var img := Image.load_from_file(path) if FileAccess.file_exists(path) else null
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.convert(Image.FORMAT_RGB8)
	img.srgb_to_linear()
	img.resize(96, 64, Image.INTERPOLATE_LANCZOS)
	_textures[key] = img
	_mtimes[key] = _mtimes.get(path, -2)
	return img


## The table's lightness where candles may stand ([constant LUM_RECT], row by row, linear): whatever lies uppermost
## there - a layer, the top - for [method _heat].
func _surface_lum() -> PackedFloat32Array:
	if _furniture.is_empty():
		return PackedFloat32Array()
	var path := String(_plan.pay.get("dir", "")).path_join("surface.png")
	return Tables.surface_lum(_furniture["spec"], _painting_small(path) if _painting_tex != null else null, LUM_RECT, LUM_GRID,
		_cloth_fallback())


## The cloth an episode gets while its own is not painted: a dark shade of its palette.
func _cloth_fallback() -> Color:
	var pal: Array = _plan.look.get("palette", TableLook.FALLBACK_PALETTE)
	return Colors.color(String(pal[min(4, pal.size() - 1)])).darkened(0.35)


## [method _cloth_fallback]'s lightness (linear luminance): the light's ground before the table is built.
func _cloth_lum() -> float:
	var c := _cloth_fallback().srgb_to_linear()
	return c.r * 0.2126 + c.g * 0.7152 + c.b * 0.0722


## What the light reads of the table, handed to it ([LightPart]) as a table is built: where its flames and shades stand, the eye,
## the episode's number, the room, the lamp's base, what the table is aboard, the cloth's lightness and the card stock's, the
## table the camera sees - none lit yet.
func _hand_light() -> void:
	var stock := Colors.color(String((_plan.look.get("frame", {}) as Dictionary).get("stock", "#efe6d2"))).srgb_to_linear()
	((_beside("light")) as Object).call(&"hand", {"props": _props, "camera": _plan.cam_base, "seed": _plan.seed_value,
		"middle": Vector3(Tables.ORIGIN.x, 0.0, Tables.ORIGIN.y), "lying_at": _plan.mid, "room": _backdrop_mat,
		"lamp_base": _plan.lamp_base, "ambient": _plan.ambient, "ride": _ride, "lum_rect": LUM_RECT, "lum_grid": LUM_GRID,
		"lum": _lum, "flat": _cloth_lum(), "seen": TableLook.seen_points(_plan.cam_base, _cam.fov, _top),
		"paper_lum": stock.r * 0.2126 + stock.g * 0.7152 + stock.b * 0.0722})


## The table lit again ([method LightPart.relight]) for the painting it is lit for.
func _relight() -> void:
	((_beside("light")) as Object).call(&"relight", _painting_tex)


## The episode files the table reads as they land ([method _poll_pictures]) watched in [param dir]: a change to any looks again
## ([FileWatch], once a second for every watcher together), never a look of the table's own each second.
func _watch_files(dir: String) -> void:
	var paths := PackedStringArray(["surface.png", "height.png", "height.json", "table.json", "acts.json", "skin.json",
		WorkInk.FILE,
		"backdrop.png", "backdrop.json"])
	# ...and the cards' ([method CardsPart.files])
	if _cards_beside != null:
		paths.append_array(_cards_beside.call(&"files"))
	for k: Variant in _watching.keys():
		if not String(k).begins_with(dir + "/"):
			FileWatch.unwatch(String(k), self)
			_watching.erase(k)
	for f in paths:
		var path := dir.path_join(f)
		if not _watching.has(path):
			_watching[path] = true
			FileWatch.watch(path, self, _landed)


func _landed(_path: String) -> void:
	_pics_dirty = true


## The picture at [param path] as a texture, read again when the file changes; null when absent. Read on a worker while the
## table plays (the one there before, or null, until it lands - then the table looks again); where a render or a test waits for
## nothing, read here. Each picture's foil key is measured as it is read ([method _read_picture]).
func _picture(path: String, force := false) -> Texture2D:
	if not FileAccess.file_exists(path):
		return null
	var mt := FileAccess.get_modified_time(path)
	if not force and int(_mtimes.get(path, -1)) == mt and _textures.has(path):
		return _textures[path]
	if not is_inside_tree() or (ShowFeed.render_waits() and not away_in_tests):
		var got := _read_picture(path)
		_mtimes[path] = mt
		return _land_picture(path, got)
	var was: _Reading = _loading.get(path)
	if was == null or was.mt != mt:
		var job := _Reading.new()
		job.mt = mt
		var box := job.box
		job.task = WorkerThreadPool.add_task(func() -> void: box["got"] = _read_picture(path), false, "a table's picture")
		_loading[path] = job
	return _textures.get(path)


## A picture being read on a worker ([method _picture]): its task, the file's time it reads, and the box the worker writes
## what it read into (`got`, [method _read_picture]).
class _Reading:
	var task := -1
	var mt := 0
	var box := {}


## The pictures read on workers, put up: each a texture, its key and its small linear copy; then the table looks again.
func _take_pictures() -> void:
	for path: Variant in _loading.keys():
		var job: _Reading = _loading[path]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_loading.erase(path)
		_mtimes[path] = job.mt
		_land_picture(String(path), job.box.get("got", {}))
		_pics_dirty = true


## The foil key measured from the picture at [param path] as it was read ([method _read_picture]): the cards' faces key their
## foil by it ([member TableState.picture_key]).
func _picture_key(path: String) -> Vector2:
	return _textures.get(path + "|key", Vector2(0.8, 0.95))


## What [method _read_picture] read of [param path], kept: its texture (null for none), its foil key and its small linear copy.
func _land_picture(path: String, got: Dictionary) -> Texture2D:
	if got.is_empty():
		_textures.erase(path)
		return null
	_textures[path + "|key"] = got["key"]
	_textures[path + "|small"] = got["small"]
	_mtimes[path + "|small"] = _mtimes.get(path, -2)
	var tex := ImageTexture.create_from_image(got["img"])
	_textures[path] = tex
	return tex


## The picture at [param path] read whole, off the tree: `{img (mipmapped), key, small}` - {} where it cannot be read. Its foil
## key is the 90th and 98th percentile of its own luminance, so a dark painting's stars glow and a pale one's highlights do;
## `small` is it at 96 x 64 in linear light ([method _painting_small]).
static func _read_picture(path: String) -> Dictionary:
	var img := Image.load_from_file(path)
	if img == null or img.is_empty():
		return {}
	var small := img.duplicate() as Image
	small.resize(48, 72, Image.INTERPOLATE_BILINEAR)
	var lums := PackedFloat32Array()
	for y in small.get_height():
		for x in small.get_width():
			lums.append(small.get_pixel(x, y).get_luminance())
	lums.sort()
	# In linear light: the shader samples the face as `source_color`, so it compares linear values (a threshold measured
	# on sRGB pixels sits above the very regions it was taken from)
	var lo := Color(lums[int(lums.size() * 0.9)], 0, 0).srgb_to_linear().r
	var hi := Color(lums[int(lums.size() * 0.985)], 0, 0).srgb_to_linear().r
	var lin := img.duplicate() as Image
	if lin.is_compressed():
		lin.decompress()
	lin.clear_mipmaps()
	lin.convert(Image.FORMAT_RGB8)
	lin.srgb_to_linear()
	lin.resize(96, 64, Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	return {"img": img, "key": Vector2(lo, maxf(hi, lo + 0.03)), "small": lin}


## The room past the table ([RoomPart]), told where it stands as the plan has it now: past the reader's eye, the horizon of a
## picture with no view on the far edge of the table every episode had before, its picture in the episode's folder.
func _room() -> FormatPart:
	var room := _beside("room")
	(room as Object).call(&"stand", _plan.cam_base, Vector3(0.0, 0.0, TABLE_Z - TABLE.z * 0.5), String(_plan.pay.get("dir", "")))
	return room


## The room placed for the reader's eye ([method RoomPart.place]).
func _place_backdrop() -> void:
	_room().call(&"place")


## How far out the room's picture stands from the camera ([method RoomPart.reach]).
func _room_reach(level: bool) -> float:
	return _room().call(&"reach", level)


## The table's things: what the set dresser described for this episode (`table.json` in its folder, made safe by [method
## TableLook.sanitize_table]), or the look's candles alone until it has - each built ([Props]), stood where [method
## TableThings.place] finds it room, its wicks lit - on the table itself, built first ([Tables]): its top and the layers laid on
## it, the painting on whatever takes it. [param spec]: the table made safe, when it was just read. The episode's table read again
## as it stands now - told at once by what changed it (the Environment card), or seen at the next look ([method _poll_pictures]; a
## file's time is whole seconds, so a change a moment after another may wait for a later one): a change of its air and sound alone
## drawn at once, the things standing; any other built again on a worker ([member _rebuild_wanted]).
func table_changed() -> void:
	if _plan == null or _build_task >= 0 or String(_plan.pay.get("dir", "")).is_empty():
		return
	var now_spec := _builder._table_spec()
	if not _built_spec.is_empty() and TableBuild._bare(now_spec) == TableBuild._bare(_built_spec):
		_build_air(now_spec)
		_built_spec = now_spec
	else:
		_rebuild_wanted = true


## What stands out of the shot for nobody hidden ([ShotReach]): a thing wholly out of the frame that no act names, with no flame
## of its own, whose shadow falls nowhere in the frame and that sends nothing up into it. Hidden, it costs no draw and no shadow,
## and it is still there - the physics holds it as it stands. Never on a preview ([member hides_idle]) nor where a game moves the
## camera, nor one a hand moved on the Props card ([method moved_of]); the free look shows it ([method free_look]).
func hide_idle(spec: Dictionary) -> void:
	for n: Variant in _idle:
		if is_instance_valid(n):
			(n as Node3D).visible = true
	_idle = []
	_idle_spec = spec
	if not hides_idle or _work == null or _tw.game != null:
		return
	var by_name := {}
	for t: Variant in (spec.get("things", []) if spec.get("things") is Array else []):
		if t is Dictionary:
			by_name[String((t as Dictionary).get("name", ""))] = t
	# what something rests on stays: hidden, it would leave what is on it standing on nothing
	var holds := {}
	for th: Variant in _things_part.on_table:
		holds[String((th as Dictionary).get("on", ""))] = true
	for d: Dictionary in _things_part.on_table:
		var node := d.get("node") as Node3D
		if node == null or not (d.get("rect") is Rect2) or not (d.get("box") is AABB) or ShotReach.shown(d["rect"]) \
			>= ShotReach.OUT:
			continue
		var name := String(d.get("name", ""))
		# (nor one a hand moved on the Props card: put where a person looks at it)
		if ShotReach.named_in(_acts_raw, name) or holds.has(name) or _moved_shown.has(name):
			continue
		var lit := not (d.get("lights", []) as Array).is_empty()
		if not ShotReach.gives(by_name.get(name, {}), Transform3D.IDENTITY, d["box"], lit, _root3, _plan.cam_base,
			_cam.fov).is_empty():
			continue
		node.visible = looking_freely()
		_idle.append(node)


## The things hidden out of the shot for nobody ([method hide_idle]), by name.
func idle_names() -> Array:
	var out: Array = []
	for th: Variant in _things_part.on_table:
		if _idle.has((th as Dictionary).get("node")):
			out.append(String((th as Dictionary).get("name", "")))
	return out


## The same table, other acts ([param raw], as `acts.json` holds them): the work bound to them again and planned again
## on the schedule, nothing of the table built again ([method Work.rebind]) - what a puppeteer's next `act` asks of
## the table it stood for the last ([TablePreview]). The acts' file, if it says the same, is not read again.
func rework(raw: Variant) -> void:
	if _work == null or _work.things.is_empty():
		return
	var path := String(_plan.pay.get("dir", "")).path_join("acts.json")
	_acts_mt = FileAccess.get_modified_time(path) if FileAccess.file_exists(path) else -1
	var beats := maxi(TableLook.beats(_plan.pay.get("plan", {}) if _plan.pay.get("plan") is Dictionary else {}),
		(_plan.pay.get("cards", []) as Array).size())
	_tw.skin_doc = _builder._skin_json()
	_builder._ink_json()
	_tw.tune = WorkTune.sanitize(_plan.pay.get("tune", {}))["values"]
	_builder._skin_picture()
	(format.part_by("work")).call(&"rebind_written", raw, beats)
	if not _sched.is_empty():
		(format.part_by("work")).call(&"place_written", _sched, _plan.parse, _follow.said0, _follow.said1, _est, _now)
	_acts_raw = raw
	hide_idle(_idle_spec)

## A breath for the app, in a table built [member aside] ([method TableState.breathe]).
func _breathe() -> void:
	state.breathe()


# --- the camera ----------------------------------------------------------------------------------------

## The sorts of camera a table sees through beyond its own, its answer for an episode ([param game]: one that plays a game): a
## game's cuts; a reading none. What registers them with the show ([method ShowFeed.see_cameras]) is the card that opens the
## episode, as it opens it and as its plan is made ([method EpisodeCard._see_cameras]) - never the table as it plays.
static func cameras_seen(game: bool) -> PackedStringArray:
	return PackedStringArray(Cameras.of("table")) if game else PackedStringArray()


## What the camera sees at a distance of one, half across and half up, in the frame it is shown in ([method TripodPart.lens]).
func lens() -> Vector2:
	return ((_beside("tripod")) as Object).call(&"lens")


## The reader's eye at show time [param t] ([TripodPart]): at the plan's base and through its lens (or the At the table camera's
## own Lens, [Cameras]) - or a game's shot ([WorkGame]) - turned about the middle of the reading when let go of.
func _tick_camera(t: float) -> void:
	((_beside("tripod")) as Object).call(&"tick", t, _plan.cam_base, _plan.mid, _tw.game, _plan.fov)


## A free look at the table, and the set seen whole: what is hidden out of
## the shot for nobody stands again while the eye is free.
func free_look(on: bool) -> void:
	((_beside("tripod")) as Object).call(&"free_look", on)
	for n: Variant in _idle:
		if is_instance_valid(n):
			(n as Node3D).visible = looking_freely()


## Whether the eye is let go of ([method free_look]).
func looking_freely() -> bool:
	return ((_beside("tripod")) as Object).call(&"looking_freely")


## The table standing, from above ([method TableThings.blueprint], as [TableBlueprint] draws it): its top, its cards, where
## nothing may stand and each thing as it stood - for a plan a person moves things on. {} before one
## stands.
func blueprint() -> Dictionary:
	if _built_key.is_empty() or _cam == null:
		return {}
	return _things_part.blueprint()


## The folder of the episode standing on the table, "" for none: whose [method blueprint] it is.
func standing_dir() -> String:
	return String(episode_report().get("dir", ""))


## What is at [param at] (pixels of the view the table is seen in): `{thing, part}` for the nearest thing standing there, {} for
## none. The reader's eye as it is now ([method ray_pick] over what stands, [member
## TableThings.on_table]).
func pick(at: Vector2) -> Dictionary:
	if _cam == null or not _cam.is_inside_tree():
		return {}
	return ray_pick(_cam.project_ray_origin(at), _cam.project_ray_normal(at), _things_part.on_table)


## The thing a ray from [param from] along [param dir] meets first among [param things] (`on_table`'s shape: `{name, meshes}`):
## each mesh's box where it stands now, the nearest met naming the thing and the part (its mesh's name). {} for none met.
static func ray_pick(from: Vector3, dir: Vector3, things: Array) -> Dictionary:
	var best := {}
	var best_d := INF
	for t: Variant in things:
		if not (t is Dictionary):
			continue
		for m: Variant in (t as Dictionary).get("meshes", []):
			var mi := m as MeshInstance3D
			if mi == null or not is_instance_valid(mi) or not mi.is_inside_tree() or not mi.is_visible_in_tree():
				continue
			var hit: Variant = (mi.global_transform * mi.get_aabb()).intersects_ray(from, dir)
			if hit is Vector3 and from.distance_to(hit) < best_d:
				best_d = from.distance_to(hit)
				# a part is named where its mesh was given a name; one Godot named for itself says nothing
				var part := String(mi.name)
				best = {"thing": String((t as Dictionary).get("name", "")),
					"part": "" if part.begins_with("@") or part.begins_with("MeshInstance3D") else part}
	return best


# --- what moves ----------------------------------------------------------------------------------------

## A thing's moving parts made ready to answer the ride and the wind ([method RidePart.take_movers]).
func _take_movers(b: Dictionary, node: Node3D) -> void:
	((_beside("ride")) as Object).call(&"take_movers", b, node)


## Every moving part at show time [param t] ([method RidePart.tick]).
func _tick_ride(t: float) -> void:
	((_beside("ride")) as Object).call(&"tick", t)


# --- the air ---------------------------------------------------------------------------------------------

## The air ([AirPart]): the set dresser's staging in it (its table's `effects`, [Effects]: bursts and what the wind carries) built
## for this camera, its fog and motes handed to the Environment as the table's own elements ([SetSurroundings]) in its places for
## the air ([constant TableLook.AIR], the Environment's `far`, `near` and `room` among them), with the stage's volumetric fog on
## only while there is fog to draw - and the light told so. The cards are told what bursts ([method CardsPart.took_effects]).
func _build_air(spec: Dictionary) -> void:
	var all_fx: Array = spec.get("effects", []) if spec.get("effects") is Array else []
	# (its fog and motes are the Environment's; what stays the table's is the set dresser's staging: bursts and what the wind
	# carries)
	var fx := all_fx.filter(func(e: Variant) -> bool:
		return e is Dictionary and String((e as Dictionary).get("kind", "")) in ["burst", "drift"])
	if _cards_beside != null:
		_cards_beside.call(&"took_effects", fx)
	var foggy: bool = all_fx.any(func(e: Variant) -> bool:
		return e is Dictionary and String((e as Dictionary).get("kind", "")) == "fog")
	var regions := TableLook.AIR.duplicate()
	for k: Variant in SetSurroundings.PLACES:
		regions[k] = TableLook.AIR[SetSurroundings.PLACES[k]]
	var els := TableLook.surroundings_of(spec, _plan.seed_value,
		_plan.look.get("palette", []) if _plan.look.get("palette") is Array else [])
	((_beside("air")) as Object).call(&"build", fx, _air_stage(), foggy, els, regions, _plan.cam_base, _plan.seed_value)
	((_beside("light")) as Object).call(&"fog", foggy)


## Where the air may be, the camera it is seen through, and what stands in it - the table and the things on it (the cards' box
## too, [method CardsPart.occluders]), which motes are homed in front of and fly over; the wind, the table's top, where what
## drifts can lie, and what covers it at a time ([method CardsPart.cover_at]). And the lens: sharp over the table (its nearest
## corner to its farthest, along the camera's axis), blurring past it as the room is ([RoomPart]: its blur of the frame's width,
## as far out as it stands) - and the air ending just short of the room's picture.
func _air_stage() -> Dictionary:
	var table: AABB = _furniture.get("bounds", AABB(Vector3(-TABLE.x * 0.5, -TABLE.y, TABLE_Z - TABLE.z * 0.5), TABLE))
	var under: Array = [table]
	for th: Variant in _things_part.on_table:
		under.append((th as Dictionary)["box"])
	if _cards_beside != null:
		under.append_array(_cards_beside.call(&"occluders"))
	var fwd := -_plan.cam_base.basis.z
	var near := INF
	var far := 0.0
	for i in 8:
		var d := (table.get_endpoint(i) - _plan.cam_base.origin).dot(fwd)
		near = minf(near, d)
		far = maxf(far, d)
	var top: Dictionary = (_furniture.get("spec", {}) as Dictionary).get("top", Tables.DEFAULT_TOP)
	var reach := _room_reach(false)
	return {"regions": TableLook.AIR, "camera": _plan.cam_base, "fov": _cam.fov,
		"aspect": float(format.asked("aspect", [], TableLook.DRESSED)), "occluders": under,
		"wind": _wind, "on_top": func(p: Vector2) -> bool: return Tables.inside(top, p, 0.01), "cover": _cover,
		"sharp": Vector2(near, far), "defocus": _room().call(&"defocus", far),
		"deep": reach * 0.9}


## Nothing covers the cloth: a table with no cards beside it ([method _air_stage]).
func _uncovered(_p: Vector2, _t: float, _r: float) -> float:
	return -INF


## The air at show time [param t] ([method AirPart.tick]): its bursts planned again on the schedule's moments whenever it moved
## ([method CardsPart.air_moments]).
func _tick_air(t: float) -> void:
	((_beside("air")) as Object).call(&"tick", t, _sched, _moments)


## No moment for the air to burst on: a table with no cards beside it ([method _tick_air]).
func _no_moments() -> Dictionary:
	return {}


# --- the title -------------------------------------------------------------------------------------------

## Whether a hand has thing [param key] now - an act running that moves it ([member Work.runs]): what the show audit never faults
## a thing for ([method SetPart.audit_things]).
func holds(key: String) -> bool:
	for r: Variant in _work.runs:
		if float(r["t0"]) <= _now and _now < float(r["t1"]):
			for tr in _work.acts[int(r["i"])].tracks:
				if tr.thing == key:
					return true
	return false


## Where the opening's settle begins, the table's own ([OpeningPart] asks it: the name over the table out of focus, the focus
## pulled as the reading opens).
func opening_held_at() -> float:
	return _intro_end()

## When the intro is over: the table seen sharp, its name gone, [method Openings.settle] before the reading opens - its opening
## verb's moment ([method CardActions.source_of]: the deck's shuffle, the box's opening, a cardless show's first words). INF until
## the opening is placed.
func _intro_end() -> float:
	var o := INF
	for e: Variant in _sched:
		if not CardActions.source_of(String(((e as Dictionary)["a"] as Dictionary)["kind"])).is_empty():
			o = minf(o, float((e as Dictionary)["t0"]))
	return o - Openings.settle(o) if o < INF else INF
