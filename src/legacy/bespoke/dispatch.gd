extends FormatPart
class_name DispatchPart

## DispatchPart - one desk, late at night, in a hollow under the ground, seen from the chair: the man who works
## it is never seen, and everything on the desk moves on its own. Its devices, its camera, its plan, its captions and what a hand
## carries are its definition's parts (data/formats/dispatch.json; each part's header says what it does). What is left here: the
## document's read ([method load_note]: the script, read on a worker in the app, its seed and the makes chosen for the desk), the
## desk built and dressed ([DispatchSet], [Growth]; the hollow's own lights), its sound plan handed to its synth ([Synth],
## its recipes data/sounds/dispatch.json) and the frame's loop ([method _pose]). A pure function of show time: a render draws what
## the live reading drew, and a scrub lands where the reading is.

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


var document: Dictionary:
	get:
		return format.document
	set(x):
		format.document = x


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


var poses_parts: bool:
	get:
		return format.poses_parts
	set(x):
		format.poses_parts = x


func part_by(key: String) -> FormatPart:
	return format.part_by(key)


func part(script: Script) -> FormatPart:
	return format.part(script)


func where(role: String) -> Vector3:
	return format.where(role)


func part_sounds() -> Array:
	return format.part_sounds()


func now() -> float:
	return format.now()


func part_keys(was: Dictionary) -> Dictionary:
	return format.part_keys(was)


func part_took(parsed: Dictionary, seed: int, fresh: bool) -> void:
	format.part_took(parsed, seed, fresh)


func part_frame(t: float) -> Dictionary:
	return format.part_frame(t)


func doc_changed(subs: Object) -> bool:
	return format.doc_changed(subs)


## The title typed over the opening: a paler phosphor than the terminal's own, taking the hue picked for its text.
const TITLE_INK := Color(0.62, 1.0, 0.68)
const Macros := preload("res://src/core/macros.gd")
## What its things have printed on them, each a face of data/faces/ by what the set knows it as; and how many nights before the
## show's own the chart was printed.
const PRINTED := {"chart": "jupiter_chart", "dial": "shortwave_dial", "keypad": "phone_keypad", "gain": "gain_scale"}
const CHART_PRINTED := 2617
## The environment: the hollow's fog and its ambient light (its haze, exposure, shafts and air are its definition's
## EnvironmentPart's: data/formats/dispatch.json).
const FOG := Color(0.11, 0.12, 0.135)
const AMBIENT := Color(0.18, 0.2, 0.24)
const AMBIENT_ENERGY := 0.22
## The hollow's own light, where the Environment chooses none: the faint fill from above and the cold shaft down through a crack
## behind the desk (where it falls from) - and how strongly candles out of the shot burn where a light chooses candles and no
## lamp.
const FILL_COLOR := Color(0.55, 0.62, 0.75)
const FILL_ENERGY := 0.1
const CRACK_COLOR := Color(0.62, 0.7, 0.82)
const CRACK_ENERGY := 6.0
const CRACK_AT := Vector3(0.5, 3.35, -1.6)
const CRACK_AIM := Vector3(-0.1, 0.4, -1.1)
const CANDLES_ENERGY := 0.45
## What drifts keeps to, as its definition's EnvironmentPart writes it (one source): round the desk and past both its ends, the
## hollow behind it, the whole hollow.
static var AIR_NEAR: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("near"))
static var AIR_FAR: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("far"))
static var AIR_ROOM: AABB = FormatPart.as_box(Format.part_settings("dispatch", "environment").get("room"))

var _subs: Variant = null
var _doc_key := ""                      # the document as last loaded, but for its seed ([member _doc_seed])
var _doc_seed := 0
var _seed := 1
var _parsed := {}
var _parsed_of := ""                    # the source it was read from: handed again (a reading started part way), it is kept
# each word's moment by the steady voice's estimate, made once a source ([method _estimate])
var _est := PackedFloat32Array()
var _actions: Array = []
var _t0 := PackedFloat32Array()        # each action's start (INF until placed)
var _sp := PackedFloat32Array()        # ...and its speed (1, or quicker where its silence was short)
var _chars := {}                        # a typed block's action -> each of its characters' moments
var _wants := {}                        # the things the script uses that only some desks have: clock, tablet
# the makes chosen for the desk's parts, and the desk and its roots ([method DispatchScript.makes_of])
var _makes := {}
# how much snow shows over the security monitor's picture ([method DispatchSet.feed_static])
var _feed_static := 0.12
var _sound_plan: Array = []
var _sound_rev := 0
var _now := 0.0
var _last_now := -1.0
var _last_tick := 0                     # when the desk last advanced (the machine's clock, usec): a stall told from a seek
var _labels := PackedStringArray()
var _built_for := ""
# how the tablet is carried on this desk: what its way bends by, how high ([method DispatchSet.tablet_route])
var _tablet_route := Vector3.ZERO
var _tablet_drawn := Transform3D()      # ...where it is slid out to first ([method DispatchSet.tablet_drawn])
# ...how long the slide takes and the least the carry takes ([method DispatchSet.tablet_secs])
var _feeds := {}                        # what each thing on the desk is fed now ([method _pose]), by thing
## What is round the desk, as the document's Environment chooses it ([Surroundings], made safe; [method _dress_environment]): its
## light (none chosen: the hollow's own), how bright, the shafts that fall through the ceiling, what drifts in the air, and how
## strongly each lit thing on the desk shines.
var _surround := Surroundings.sanitize({})
var _surround_doc: Variant = null       # the document's own as last read ([method _ensure_doc])
## What the Environment dresses round the desk is its definition's [EnvironmentPart]: its shafts (in the crack's place) and air as
## a test reads them.
var _rays: Node3D:
	get: return _env_rig().rays.root if _env_rig() != null and _env_rig().rays != null else null
var _air: Effects.Air:
	get: return _env_rig().air if _env_rig() != null else null
var _crack: SpotLight3D = null          # the hollow's own shaft, down through a crack behind the desk
var _candles: OmniLight3D = null        # candles out of the shot, where the light chosen burns them and no lamp
var _lamp_share := 1.0
var _crack_energy := 0.0                # the hollow's own shaft as dressed, before an `environment:` mark dims it

var _root3: Node3D
var _cam: Camera3D
var _env: Environment
var _set: DispatchSet
var _roots: Growth
var _printed: Dictionary[String, Faces.Shown] = {}   # what its things have printed on them ([constant PRINTED])
var _night := "?"                # the document's night the chart was last handed ([method _print_night]); none yet
var _sounds: Synth                      # the desk heard (data/sounds/dispatch.json)
var _after_censor: BackBufferCopy       # what reads the frame after the censor (the intro's blur) reads it censored
var _fill: DirectionalLight3D


# --- mount -------------------------------------------------------------------------------------------------------------


## What a note sets of its desk on the Format card ([PartRows]): which desk by number (0: the note's own file's), which props
## play its parts and how each of its own parts is drawn.
const FIELDS := {
	"seed": {"was": "seed", "label": "Seed", "type": "seed", "default": 0, "note": true,
		"roll": "Another desk, drawn at random: the roots grown anew, the phones laid again.",
		"blurb": "Which desk, by number: how the roots grow, how the phones lie in their rows, the aircraft on the radar - never what the script does. 0 is the note's own desk, the same every time. Seen at once while the show plays, paused or not."},
	"things": {"was": "things", "label": "Played by", "type": "map", "of": {"type": "map"}, "default": {}, "note": true,
		"blurb": "The props that play the desk's parts, `{role: its make}` - chosen on the Props card ([DispatchProps]); a role left out is the desk's own."},
	"desk": {"was": "desk", "label": "The desk", "type": "map", "default": {}, "note": true,
		"blurb": "How the desk itself: its top, its legs, its wood is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"roots": {"was": "roots", "label": "The roots", "type": "map", "default": {}, "note": true,
		"blurb": "How the roots grown over and round the desk is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"phones": {"was": "phones", "label": "The phones", "type": "map", "default": {}, "note": true,
		"blurb": "How the phones laid out in their rows is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"terminal_screen": {"was": "terminal_screen", "label": "The terminal's screen", "type": "map", "default": {}, "note": true,
		"blurb": "How the terminal's screen: its glass and glow is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"radar_screen": {"was": "radar_screen", "label": "The radar's screen", "type": "map", "default": {}, "note": true,
		"blurb": "How the radar's screen: its sweep and its blips is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"receiver_glow": {"was": "receiver_glow", "label": "The receiver's glow", "type": "map", "default": {}, "note": true,
		"blurb": "How the receiver's dial and its glow is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
	"feed_screen": {"was": "feed_screen", "label": "The feed's screen", "type": "map", "default": {}, "note": true,
		"blurb": "How the screen the live feed plays on is drawn, `{seed, <its fields>}` - rolled or refined on the Props card ([DispatchProps]); none: the desk's own."},
}


## A dispatch desk made as its definition makes it, for a test or a tool that drives one by hand: its part, the format it stands
## in its `format` (mount, advance and release that).
static func made() -> DispatchPart:
	return Format.make("dispatch").part_by("dispatch") as DispatchPart


func mount(st: SubViewport) -> void:
	# (its parts posed in its own frame's loop, [method _pose], with what they feed)
	format.poses_parts = false
	for k: String in PRINTED:
		_printed[k] = Faces.shown(self, Data.read("faces", String(PRINTED[k])))
	_build_world()
	if pictures() != null:
		pictures().call(&"stand_plate", format)
	_after_censor = BackBufferCopy.new()
	_after_censor.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	_after_censor.visible = false
	add_child(_after_censor)
	_sounds = Synth.new("dispatch", self)
	_sounds.set_share("receiver", _env_rig().heard_of("receiver") if _env_rig() != null else 1.0)


## The hollow's world is its definition's [WorldPart] (data/formats/dispatch.json): the root, the environment (the dark, the glow,
## the fog) and the eye; its own lights stand in it here.
func _build_world() -> void:
	_root3 = world_root
	_env = world_env
	_cam = world_camera
	# a faint cold light from somewhere above, so the roots stand out of the dark
	_fill = DirectionalLight3D.new()
	_fill.light_color = FILL_COLOR
	_fill.light_energy = FILL_ENERGY
	_fill.rotation_degrees = Vector3(-62.0, 25.0, 0.0)
	_root3.add_child(_fill)
	# ...and down through a crack in the ceiling behind the desk: cold light falling through the fog onto the roots there
	var crack := SpotLight3D.new()
	crack.light_color = CRACK_COLOR
	crack.light_energy = CRACK_ENERGY
	crack.spot_range = 7.0
	crack.spot_angle = 26.0
	crack.spot_angle_attenuation = 0.8
	crack.shadow_enabled = true
	crack.light_volumetric_fog_energy = 2.5
	_root3.add_child(crack)
	crack.look_at_from_position(CRACK_AT, CRACK_AIM, Vector3.UP)
	_crack = crack
	# candles somewhere in the hollow, out of the shot: lit only where the Environment's light burns candles and no lamp
	_candles = OmniLight3D.new()
	_candles.light_color = Color(1.0, 0.69, 0.4)
	_candles.omni_range = 2.6
	_candles.omni_attenuation = 1.4
	_candles.position = Vector3(-0.7, DispatchSet.DESK_Y + 0.35, 0.55)
	_candles.visible = false
	_root3.add_child(_candles)
	# what is round the desk ([EnvironmentRig]): the tonemapper as the Look has it ([Tonemaps]) at the exposure, the Environment's
	# brightness over it; shafts in the crack's place, falling on the roots round the chair; the hollow's haze; its motes spread
	# over the whole desk as the chair sees it, never over wherever the camera happens to be (on first dressing it is placed
	# nowhere yet, and every mote would be put in the middle of its region)
	world_env = _env
	world_root = _root3
	_dress_environment()


## The desk built for [param labels] and [param seed] (again only when either changed): the screens' labels here, then the set and
## its roots by the desk's [SetPart] (its generator [method DispatchSet.generate]), on a worker while the show waits (a half
## second, most of it the roots), put in as they land ([method set_stood]). A render and a test build where they stand: their
## frames wait for nothing ([method ShowFeed.render_waits]).
func _build_set(labels: PackedStringArray, seed: int) -> void:
	var key := "%s|%d|%s|%s" % [",".join(labels), seed, ",".join(PackedStringArray(_wants.keys())), JSON.stringify(_makes)]
	if key == _built_for:
		return
	_built_for = key
	var tex := {}
	for k: String in _printed:
		tex[k] = _printed[k].texture()
	_dress_inks()
	var sp := part_by("set")
	if sp != null:
		sp.call(&"generate", {"labels": labels, "seed": seed, "tex": tex, "wants": _wants.duplicate(),
			"makes": _makes.duplicate(true)})


## The set its [SetPart] stood, put in: every glass's material, the live picture's camera; the plan's camera, the moves of what a
## hand carries and the sounds, which read the set, made again.
func set_stood(stood: Dictionary) -> void:
	var made: Dictionary = stood.get("generated", {})
	if not (made.get("desk") is DispatchSet):
		return
	_set = made["desk"]
	_roots = made["roots"]
	_tablet_route = made["tablet_route"]
	_tablet_drawn = made["tablet_drawn"]
	attention().call(&"snap")
	if spine_st.built_n > 0:
		spine().call(&"plan_after")


## The terminal's text, the radar's glow and the receiver's oscilloscope as the note keeps them ([method
## DispatchSet.terminal_ink], [method DispatchSet.radar_ink], [method DispatchSet.receiver_inks]): the screens drawn in them, the
## title typed in the terminal's hue; how the scope draws ([method DispatchSet.scope_trace]); and the security monitor's static
## ([method DispatchSet.feed_static]).
func _dress_inks() -> void:
	_feed_static = DispatchSet.feed_static(_makes.get("feed_screen", {}))
	var term := DispatchSet.terminal_ink(_makes.get("terminal_screen", {}))
	if terminal() != null:
		terminal().call(&"set_ink", term, Glass.tinted(DispatchSet.SCREEN_DARK, DispatchSet.PHOSPHOR, term))
	if radar() != null:
		var glow := DispatchSet.radar_ink(_makes.get("radar_screen", {}))
		radar().call(&"set_ink", glow)
	if receiver() != null:
		var trace: Color = DispatchSet.receiver_inks(_makes.get("receiver_glow", {}))["scope"]
		receiver().call(&"set_ink", trace, DispatchSet.scope_trace(_makes.get("receiver_glow", {})))
	var op := part_by("opening")
	if op != null and op.call(&"title") != null:
		op.call(&"title").ink = Glass.tinted(TITLE_INK, DispatchSet.PHOSPHOR, term)


# --- what is round the desk -------------------------------------------------------------------------------------------

## The hollow lit, its shafts and its air as [member _surround] says ([EnvironmentRig]): brightness over the exposure, shafts
## chosen in the crack's place, the haze, what drifts built over the desk and the hollow, each lit thing on the desk at its share
## by its role, and the hollow's own lights ([method _tune_own]).
func _dress_environment() -> void:
	var p := part_by("environment")
	if p != null:
		p.call(&"dress", _surround)


## The rig its EnvironmentPart dresses with (null before the desk's world stands, or for a desk built with no definition).
func _env_rig() -> EnvironmentRig:
	var p := part_by("environment")
	return p.call(&"rig") if p != null else null


## What the hollow hands its EnvironmentPart: the chair's view its air is laid out for and its lens, the way down through the
## crack to its own shafts' light, and its own colors over a light preset's (the crack's, the hollow's fog).
func environment_inputs(_doc: Dictionary = {}) -> Dictionary:
	var home := DispatchSet.home_spot()
	var eye: Vector3 = home["eye"]
	return {"camera": Transform3D(Basis.looking_at((home["aim"] as Vector3) - eye, Vector3.UP), eye), "fov": float(home["fov"]),
		"toward": CRACK_AT - CRACK_AIM, "own_key": CRACK_COLOR, "own_fog": FOG}


## The hollow's own lights as the Environment tunes them ([method _tune_own]).
func environment_tune() -> void:
	_tune_own()


## The hollow's own lights as the Environment tunes them: with no light chosen its own (its ambient, the fill, the shaft through
## the crack, the lamp); a light chosen, its preset's colors and shares of them ([constant Surroundings.LIGHTS]) - candles out of
## the shot where it burns candles and no lamp; the crack gone where shafts are chosen; its ambient the room's light's where the
## Environment lights the room ([method EnvironmentRig.lights_room]); and the receiver as loud as the Environment says.
func _tune_own() -> void:
	var rig := _env_rig()
	if rig == null:
		return
	var own := rig.own()
	var row := rig.row()
	var key := Color.html(String(row["key_color"]))
	if not rig.lights_room():
		_env.ambient_light_color = AMBIENT if own else Color.html(String(row["ambient"]))
		_env.ambient_light_energy = AMBIENT_ENERGY * (1.0 if own else float(row["ambient_energy"]))
	_fill.light_color = FILL_COLOR if own else FILL_COLOR.lerp(key, 0.5)
	_fill.light_energy = FILL_ENERGY * (1.0 if own else float(row["ambient_energy"]))
	_lamp_share = rig.lamp_share(1.0 if own else float(row["lamp"]))
	var candles := not own and int((row["candles"] as Array)[1]) > 0 and _lamp_share <= 0.0
	_candles.visible = candles
	_candles.light_energy = CANDLES_ENERGY if candles else 0.0
	_crack.visible = not Surroundings.has_shafts(rig.spec)
	_crack.light_color = CRACK_COLOR if own else key
	_crack.light_energy = CRACK_ENERGY * (1.0 if own else float(row["key_strength"]))
	_crack_energy = _crack.light_energy
	if _sounds != null:
		_sounds.set_share("receiver", rig.heard_of("receiver"))


func begin_session() -> void:
	_seed = feed.session_seed()
	attention().call(&"snap")


func release() -> void:
	_subs = null
	_doc_key = ""


func _exit_tree() -> void:
	if _sounds != null:
		_sounds.stop()


# --- the Format contract ------------------------------------------------------------------------------------------------


## The subtitles are the spine's to caption ([method SpinePart.captioned]); a picture over the frame covers them ([method
## covered]).
func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_doc_key = ""
	return false


## Its frame before its parts': the document read, where the reading is, the eye snapped where the show jumped, the words handed
## to its spine.
func before_advance(_features: Variant, _delta: float, _bookend: float) -> void:
	var t := maxf(feed.show_time(), 0.0)
	_land_read()
	_ensure_doc()
	_now = float((_subs as Object).call(&"now")) if _subs != null and is_instance_valid(_subs) else t
	var waited := float(Time.get_ticks_usec() - _last_tick) / 1e6 if _last_tick > 0 else 0.0
	_last_tick = Time.get_ticks_usec()
	if jumped(_now - _last_now, waited):
		attention().call(&"snap")
	if _now < _last_now - 1.0:
		rests().call(&"forget_begun")
		spine_st.built_n = -1
	_last_now = _now
	if _subs != null and is_instance_valid(_subs) and not _parsed.is_empty():
		spine().take_words(_subs.words, false)
	if spine_st.fade_at(_now) >= 0.999:
		attention().call(&"snap")


## ...and after them (what is round the desk, the title and the fades, the words and the blacks known for it): the desk posed,
## the pictures shown, the sounds played.
func after_advance(_delta: float) -> void:
	if _set != null:
		# (the camera first, by its part above: a phone at the ear and the mug lifted are held where it is this frame, never the
		# last)
		_pose(_now)
	if pictures() != null:
		pictures().call(&"show", _now)
	if _sounds != null:
		_sounds.land_made()
	_sounds.tick(_now, self)


# --- the document --------------------------------------------------------------------------------------------------------

## The chart printed round [param night] (`YYYY-MM-DD`; the clock's tonight for anything else): its footer's date, long before,
## and where its newest dot is ringed.
func _print_night(night: String) -> void:
	var d := Macros.date_of(night)
	if d.is_empty():
		d = Macros.tonight()
	_printed["chart"].fill({"printed": Macros.written(Macros.shifted(d, -CHART_PRINTED), "MM/DD/YYYY"),
		"night": float(Macros.days_between({"year": 1970, "month": 1, "day": 1}, d))})


func _ensure_doc() -> void:
	if _subs == null or not is_instance_valid(_subs) or _load_task >= 0:
		return
	if not _doc_key.is_empty() and not doc_changed(_subs):
		return
	var d: Dictionary = _subs.document
	# the night its words were filled for: the chart is printed round it
	var night := String(d.get("night", ""))
	if night != _night:
		_night = night
		_print_night(night)
	var env := Surroundings.sanitize(d.get("environment"))
	if env != _surround_doc:
		_surround_doc = env
		_surround = env
		_dress_environment()
	var src := String(d.get("source", ""))
	var dispatch: Dictionary = d.get("dispatch", {}) if d.get("dispatch") is Dictionary else {}
	var start: PackedStringArray = d.get("start_words", PackedStringArray()) \
		if d.get("start_words") is PackedStringArray else PackedStringArray()
	var seed := int(dispatch.get("seed", 0))
	var key := "%d|%d|%d|%d|%d|%s" % [src.hash(), String(dispatch.get("head", "")).hash(),
		hash(dispatch.get("pictures", {})), hash(dispatch.get("clips", {})),
			hash(FilmLengths.of(dispatch.get("films", {})
		if dispatch.get("films") is Dictionary else {})), " ".join(start)]
	if key == _doc_key:
		if seed != _doc_seed:
			_doc_seed = seed
			reseed(_seed_of(seed, src))
		# another make chosen for one of the desk's parts, or the desk or its roots changed: built again, the reading kept where
		# it is
		var makes := DispatchScript.makes_of(dispatch)
		if makes != _makes:
			_makes = makes
			_build_set(_labels, _seed)
		return
	if _read_away(src, dispatch,
		[key, seed, src, dispatch, start, int(d.get("start_index", -1)), float(d.get("start_time", 0.0))]):
		return
	_doc_key = key
	_doc_seed = seed
	load_note(src, dispatch, start, int(d.get("start_index", -1)), float(d.get("start_time", 0.0)))


## The note [param text] ([param dispatch] its block) read on a worker in the app where it must be read anew (a long note's walk
## is a quarter second), its load ([param pending]: `[key, seed, text, dispatch, start, near, since]`) taken as the read lands
## ([method _land_read]): false where it is read here (a render, a test, the same words again).
func _read_away(text: String, dispatch: Dictionary, pending: Array) -> bool:
	if not read_away_in_tests and (not is_inside_tree() or ShowFeed.render_waits()):
		return false
	var source := DispatchScript.whole(text, String(dispatch.get("head", "")))
	var films: Dictionary = dispatch.get("films", {}) if dispatch.get("films") is Dictionary else {}
	var made: Dictionary = dispatch.get("sounds", {}) if dispatch.get("sounds") is Dictionary else {}
	var heard := source + "\n" + JSON.stringify(FilmLengths.of(films)) + JSON.stringify(made)
	if not _parsed.is_empty() and heard == _parsed_of:
		return false
	DispatchScript.warm()
	var box := [{}]
	_load_box = box
	_load_args = pending
	_load_task = WorkerThreadPool.add_task(func() -> void: box[0] = DispatchScript.parse(source, films, made), false,
		"the dispatch desk's script")
	return true


## The note read on a worker, loaded as it lands ([method _read_away]).
func _land_read() -> void:
	if _load_task < 0 or not WorkerThreadPool.is_task_completed(_load_task):
		return
	WorkerThreadPool.wait_for_task_completion(_load_task)
	_load_task = -1
	var a := _load_args
	_doc_key = String(a[0])
	_doc_seed = int(a[1])
	load_note(String(a[2]), a[3], a[4], int(a[5]), float(a[6]), _load_box[0])


var _load_task := -1                    # the note being read on a worker ([method _read_away]), what it reads into, and its load
var _load_box: Array = [{}]
var _load_args: Array = []
## A note read on a worker in a test too, as in the app (a test of the read landing).
static var read_away_in_tests := false


## The note's read let go, never waited for, as the desk goes ([Workers]).
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		Workers.release(_load_task)


## The desk's number a document's [param seed] names, or the words' own where it names none.
static func _seed_of(seed: int, text: String) -> int:
	return seed if seed > 0 else 1 + absi(text.hash()) % 99999


## The desk drawn again as desk number [param seed] while the note plays: the set and its roots, the radar's clutter, how each
## picture drifts and the receiver's storms - never when anything happens, so the reading keeps its place. Public for a test.
func reseed(seed: int) -> void:
	_seed = seed
	for p in parts:
		if p != self and p.has_method("reseed"):
			p.call("reseed", seed)
	_build_set(_labels, _seed)


## Load a note: [param source] (its text, its marks in it) and [param dispatch] (`{seed, pictures, clips, films, head}`, any
## missing: `head` the note's frontmatter, put on words that come without it); for a reading started mid-way its first words
## [param start] (normalized), [param near] the index they are about, [param since] how far into the reading it starts (seconds; 0
## when not known); [param parsed] its walk where it was read on a worker ([method _read_away]). Public for a test, which hands
## it one by hand.
func load_note(text: String, dispatch: Dictionary, start := PackedStringArray(), near := -1, since := 0.0, parsed := {}) -> void:
	var source := DispatchScript.whole(text, String(dispatch.get("head", "")))
	var seed := _seed_of(int(dispatch.get("seed", 0)), text)
	_seed = seed
	# The note read once: a seek starts the reading again part way and hands the same words over, and reading them (every
	# mark, every sentence's end, each glass's words) is a quarter of a second of this thread for a long note.
	var films: Dictionary = dispatch.get("films", {}) if dispatch.get("films") is Dictionary else {}
	var made: Dictionary = dispatch.get("sounds", {}) if dispatch.get("sounds") is Dictionary else {}
	var heard := source + "\n" + JSON.stringify(FilmLengths.of(films)) + JSON.stringify(made)
	var read := _parsed.is_empty() or heard != _parsed_of
	if films_part() != null:
		films_part().call(&"take", films)
	if _sounds != null:
		_sounds.take_made(made)
	if read:
		_parsed_of = heard
		_parsed = parsed if not parsed.is_empty() else DispatchScript.parse(source, films, made)
		_est = PackedFloat32Array()
	_actions = _parsed["actions"]
	var spoken: PackedStringArray = _parsed["spoken"]
	_wants = DispatchScript.wants_of(_parsed, source)
	_makes = DispatchScript.makes_of(dispatch)
	if screens() != null:
		screens().call(&"take_clips", dispatch.get("clips", {}) if dispatch.get("clips") is Dictionary else {})
	# each part takes its own of the script; nothing placed yet, before the set is built: a set landing rebuilds what is placed,
	# and the last note's times are not this one's (a note with more actions than the last would read past them)
	part_took(_parsed, _seed, read)
	spine_st.built_n = -1
	_t0 = rests().call(&"starts")
	_sp = rests().call(&"speeds")
	_chars = {}
	_labels = _parsed["phones"]
	_build_set(_labels, _seed)
	if pictures() != null:
		pictures().call(&"load_pictures", dispatch.get("pictures", {}) if dispatch.get("pictures") is Dictionary else {})
	var from := WordMatch.find_run(spoken, start, near) if not start.is_empty() else -1
	var est := _estimate() if from > 0 else PackedFloat32Array()
	spine_st.follow_words(spoken, ScriptWalk.sentence_ends(_parsed), from, est, since, bool(_parsed.get("dark", false)),
		not start.is_empty())
	attention().call(&"snap")


## Each spoken word's moment as a steady voice would say the note ([method ScriptWalk.rehearsal]): where a reading
## started part way puts what came before it. A pass over every word, made once for the note loaded.
func _estimate() -> PackedFloat32Array:
	if _est.is_empty():
		for w: Variant in ScriptWalk.rehearsal(_parsed):
			_est.append(float((w as Dictionary)["t0"]))
	return _est


## The voice's words so far, handed to the spine ([method SpinePart.take_words]), which makes the plan again where more came.
## Public for a test, which hands it words as a live reading would.
func take_words(words: Array, _again: bool) -> void:
	spine().take_words(words, false)


## What follows from where the acts fell ([method SpinePart.plan], each placed in its silence by [RestsPart], what has begun
## kept): the typed characters' moments, where the camera looks, the phones' and the mug's moves (their ways as the camera has
## them), and what is heard.
func planned_first() -> void:
	_t0 = rests().call(&"starts")
	_sp = rests().call(&"speeds")
	# each typed act's keys, its device's ([method Format.part_keys])
	_chars = part_keys(_chars)


## The plan's last word, once the parts have worked out theirs and the eye its looks ([method SpinePart.plan_after]): what is
## heard.
func all_planned() -> void:
	if _set != null:
		_build_sound()


## When action [param i] ends: its start and its length, at its speed.
func _end_of(i: int) -> float:
	return _t0[i] + float((_actions[i] as Dictionary)["len"]) / _sp[i]


func pictures() -> FormatPart:
	return part_by("pictures")


## How snowy the security monitor's static is (its make's, [method DispatchSet.feed_static]).
func feed_static() -> float:
	return _feed_static


func screens() -> FormatPart:
	return part_by("screens")


## How much of the receiver's own sound is let through (its synth's share, [method Synth.share]): what its scope draws.
func receiver_share() -> float:
	return _sounds.share("receiver") if _sounds != null else 1.0


func lift() -> FormatPart:
	return part_by("lift")


## How much of its own light the lamp gives, as the Environment's light tunes it ([method _tune_own]).
func lamp_share() -> float:
	return _lamp_share


func spine() -> FormatPart:
	return part_by("spine")


## ...and the words as it follows them ([SpineState]), taken once.
var spine_st: SpineState


## What it reads of the other parts, taken once they are all made ([method FormatPart.took_parts]).
func took_parts() -> void:
	spine_st = SpineState.of(format)


func rests() -> FormatPart:
	return part_by("rests")


func phones() -> FormatPart:
	return part_by("phones")


func tablet() -> FormatPart:
	return part_by("tablet")


func films_part() -> FormatPart:
	return part_by("films")


func receiver() -> FormatPart:
	return part_by("receiver")


func terminal() -> FormatPart:
	return part_by("terminal")


func clock() -> FormatPart:
	return part_by("clock")


func radar() -> FormatPart:
	return part_by("radar")


## The acts as placed ([method Format.act_plan]): the script's actions, each's start and speed, each typed one's keys, what has
## begun and the show's time.
func acts_planned() -> Dictionary:
	return {"acts": _actions, "t0": _t0, "sp": _sp, "chars": _chars, "begun": rests().call(&"held") if rests() != null else {},
		"now": _now}


var _held_plan := Format.ActPlan.new()


## The acts as placed, typed ([method Format.held_plan]): [method acts_planned]'s arrays, no dictionary made.
func plan_held() -> Format.ActPlan:
	_held_plan.acts = _actions
	_held_plan.t0 = _t0
	_held_plan.sp = _sp
	_held_plan.chars = _chars
	_held_plan.now = _now
	return _held_plan


## What crosses over the desk as it is heard, for the radar ([method RadarPart.build]): each jet, nearest
## its recipe's `closest` seconds into it (data/sounds/dispatch.json).
func overhead() -> Array:
	var out: Array = []
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		if String(a["kind"]) == "sound" and String(a.get("sound", "")) == "jet" and not a.has("made") and _t0[i] < INF:
			out.append({"t0": _t0[i], "t1": _end_of(i), "closest": float(Synth.sound("dispatch", "jet")["closest"])})
	return out


func attention() -> FormatPart:
	return part_by("attention")


## What is heard and when ([Synth]): each `{t, t1?, what | kind, at, ...}`, by time - its recipe `what` or `kind`.
func _build_sound() -> void:
	if clock() != null:
		clock().call(&"clock_planned")
	var out: Array = []
	for i in _actions.size():
		var a: Dictionary = _actions[i]
		var t := _t0[i]
		if t == INF:
			continue
		var e := _end_of(i)
		match String(a["kind"]):
			"sound":
				# a sound made from its words plays as made; else the jet the desk knows
				if a.has("made"):
					out.append({"t": t, "t1": e, "kind": "clip", "key": String(a["made"]),
						"gain": db_to_linear(_sounds.made_level(String(a["made"])))})
				elif String(a["sound"]) == "jet":
					out.append({"t": t, "t1": e, "kind": "jet"})
	# what each of the desk's parts is heard doing
	out.append_array(part_sounds())
	# what goes on from one moment to another heard from where it stands
	for x: Dictionary in out:
		if (x as Dictionary).has("kind") and x.has("at") and not x.has("ears"):
			x["ears"] = Synth.ears_in("dispatch", x["at"])
		# a beep as long as the desk's bell rings
		if String(x.get("kind", "")) == "bell" and not x.has("t1"):
			x["t1"] = float(x["t"]) + float(Synth.sound("dispatch", "bell")["secs"])
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x["t"]) < float(y["t"]))
	_sound_plan = out
	_sound_rev += 1


## The desk's sound plan, and its revision ([Synth]).
func sound_plan() -> Array:
	return _sound_plan


func sound_rev() -> int:
	return _sound_rev


# --- the desk at a moment ---------------------------------------------------------------------------------------------

## Everything on the desk at [param t]: the phones, the terminal, the radar, the receiver, the printer, the screens, the
## switch, the mug, the roots. What a thing's parts do is its make's: each is fed what the script has it at now ([member _feeds],
## by thing: the receiver's signal, the radar's gain, the switch's side, the lamp's light...) and its rig poses it
## ([method DispatchSet.pose]).
func _pose(t: float) -> void:
	_feeds = part_frame(t)
	# what reads the frame after the censor (the intro's blur) reads it censored
	var cp := part_by("censor")
	var op := part_by("opening")
	_after_censor.visible = cp != null and cp.call(&"showing") and op != null and op.call(&"blur") != null \
		and op.call(&"blur").visible
	var ep := part_by("environment")
	var levels: Dictionary = ep.call(&"levels_at", t) if ep != null else {}
	if _crack != null:
		_crack.light_energy = _crack_energy * float(levels.get(-1, 1.0))


# --- the camera --------------------------------------------------------------------------------------------------------

## Whether the clock moving [param moved] seconds while [param waited] went by on the machine's clock is a jump the camera is put
## across (a seek, a reading begun elsewhere) - not a stall of the app's thread (a heavy frame, a note coming up on a screen),
## which moves the clock as far as the time it took and is eased out of.
static func jumped(moved: float, waited: float) -> bool:
	return moved > waited + 1.0 or moved < -1.0


# --- the pictures over the whole screen ---------------------------------------------------------------------------------

# --- for a test --------------------------------------------------------------------------------------------------------

## Where phone [param label] IS at [param t] in its moves: "row", "ear", "desk" or "moving".
func phone_at(label: String, t: float) -> String:
	return phones().call(&"phone_at", label, t) if phones() != null else "row"


## What the camera turns to at [param t]: the key of [member DispatchSet.spots] its aim is, or "phone" for a phone's own.
func looking_at(t: float) -> String:
	var want: Variant = attention().call(&"at", t)
	for k: Variant in _set.spots:
		if (_set.spots[k] as Dictionary)["aim"] == want["aim"]:
			return String(k)
	return "phone"


## Each action's placed start (INF until it is).
func act_starts() -> PackedFloat32Array:
	return _t0
