extends FormatPart
class_name EnvironmentPart

## EnvironmentPart - what is round a format's world, a part any format with a 3D world names in its
## definition (next/formats_as_data.md): the Environment card's elements dressed into the world the format builds ([member
## Format.world_env], [member Format.world_root]) by one [EnvironmentRig], told as this part's settings where its air keeps to,
## where its shafts come from and fall onto, how far its fog is worked out and the camera its air is laid out for. Each lit thing
## ([member Format.world_rigs]) at its share of the light, by its role (`shares` names the role another stands for: both blocks
## are a "block").
##
## A FORMAT WITH A LOOK OF ITS OWN hands in what its look decides by answering `environment_inputs(doc)` (asked each time it is
## dressed, with the document it is dressed from; any other part may answer it too): `elements` (more elements beside the note's:
## a show's own, as its table's air and sound), `ready` (false while it has no look yet), `offset` (added to every region and what
## the shafts fall onto: a desk's top), `own_preset` (its own light where the block chooses none: its mood), `sun` (the way
## through its window to the light, [method EnvironmentRig.toward_window], `rays_from` where it has none) or `toward` (the way to
## its own shafts' light) with `reach` (how far they fall), `own_key` and `own_fog` (its own colors over the preset's), `camera`
## and `fov` (where its air is laid out for), `regions` (its own places for the air, in place of this part's boxes), `stage` (what
## the air is laid out in beside them, [member EnvironmentRig.stage_more]), `air_seed` (what varies the air, in place of the
## session's), `room_stage`, `window` and `room_hot` (where the room's light is laid out, what its sun falls through and the
## palest thing it falls on: [member EnvironmentRig.room_stage]), `own_room` (the room's light its look draws, where the block has
## no entry of one: [member EnvironmentRig.own_room]) - and its own lights the block tunes by answering `environment_tune()`
## ([member EnvironmentRig.tune_own]: a lamp, candles). One whose look changed says [method redress]. A part with a room light of
## its own asks `environment_room` whether the Environment lights the room instead ([method environment_room]).
##
## A format whose world is built small names its weather's recipe (`weather`, [Weather]): where the note has a Wind this part
## answers `wind_carried`, the one wind its fog follows and its other parts drift on.
##
## Applied as the reading's document changes ([LiveDocument], counted here, never compared), ticked each frame, let go as the
## format leaves (a session's end only forgets the document, so the next one dresses it again with its own seed).
##
## Test: tests/world/environment_rig_check.gd (every format that dresses an environment, by script or by this part).

const FIELDS := {
	"near": {"label": "Air near", "type": "box", "default": [-0.5, 0.85, -1.0, 1.0, 0.6, 0.75],
		"blurb": "Where more of what drifts in the air keeps to, round the work (meters, the world's: x, y, z, then its size)."},
	"far": {"label": "Air far", "type": "box", "default": [-2.0, 0.2, -3.2, 4.0, 2.4, 1.9],
		"blurb": "Where what drifts keeps to far off, past the work (out of focus: the room's depth)."},
	"room": {"label": "Air room", "type": "box", "default": [-2.0, 0.0, -2.8, 4.0, 2.6, 3.6],
		"blurb": "The room all round, where the rest of what drifts keeps to."},
	"rays_from": {"label": "Shafts from", "type": "vec2", "default": [250.0, 50.0],
		"blurb": "Where shafts of light come from: degrees round, then up ([method Surroundings.toward])."},
	"rays_onto": {"label": "Shafts onto", "type": "boxes", "default": [[-1.4, 0.0, -1.8, 2.8, 0.0, 2.2]],
		"blurb": "What shafts fall onto, each box's top."},
	"rays_reach": {"label": "Shafts' reach", "type": "meters", "default": 2.2, "blurb": "How far shafts fall."},
	"fog_length": {"label": "Fog length", "type": "meters", "default": 6.0,
		"blurb": "How far from the eye the fog is worked out."},
	"eye": {"label": "Eye", "type": "vec3", "default": null,
		"blurb": "Where the camera the air is laid out for stands (none: where the world's eye stands, [WorldPart])."},
	"look": {"label": "Looks at", "type": "vec3", "default": null,
		"blurb": "What that camera looks at (none: what the world's eye looks at)."},
	"fov": {"label": "Lens", "type": "degrees", "default": null,
		"blurb": "Its lens: degrees, the frame's short side (none: the world's eye's)."},
	"around": {"label": "Turns round", "type": "toggle", "default": true,
		"blurb": "Whether the camera turns round the scene (the air laid all round)."},
	"air_salt": {"label": "Air's word", "type": "text", "default": "air",
		"blurb": "The word every draw of its air is salted with, with the session's seed."},
	"shares": {"label": "Shares", "type": "map", "of": {"type": "ref", "to": "roles"}, "default": {},
		"blurb": "A role another stands for in the light's shares (`{\"block_a\": \"block\"}`)."},
	"near_more": {"label": "More near", "type": "times", "default": 1.0,
		"blurb": "How many more motes round the work than an element's own count."},
	"exposure": {"label": "Exposure", "type": "number", "default": 1.0,
		"blurb": "The exposure the light's brightness multiplies, a definition's to set; a note brightens its picture on the Look card."},
	"fog_density": {"label": "Haze", "type": "number", "default": 0.0,
		"blurb": "Its own volumetric haze where no fog is chosen (0: none)."},
	"fog_albedo": {"label": "Haze color", "type": "color", "default": null,
		"blurb": "Its haze's color (none: as the fog has it)."},
	"reads_document": {"label": "Reads the document", "type": "toggle", "default": true,
		"blurb": "Whether it reads the note's environment off the document itself; a format that hands it in says [method dress]."},
	"start": {"label": "Starting entries", "type": "list",
		"of": {"type": "map",
		"blurb": "An Environment element: its `kind` and that kind's fields ([method Surroundings.fields_of])."}, "default": [],
		"blurb": "The Environment entries a note shown in it starts with, placed in its block once ([method Surroundings.placed]): the light it opens in, which the note can change or take away (none, and nothing lights the scene but what burns or shines in it)."},
	"weather": {"label": "Weather", "type": "text", "default": "",
		"blurb": "The recipe of its world's weather, a file of `data/draws/` (`weather_city`: its scale, its stretches of weather, squalls and showers, [Weather]): where the note has a Wind, one wind at the world's scale that its fog follows and its parts ask (`wind_carried`). None: the wind is only heard and leans flames."},
}

var _rig: EnvironmentRig = null
var _subs: Object = null
# how near its eye comes to what it looks at was asked of these shots, for this air
var _air_shots: ShownShots = null
var _air_of: Effects.Air = null
const LOOKS := 60
var _seen := -2
var _rigs_seen: Dictionary = {}


## The rig that dresses it, once the format's world stands (null before): for a test to look through.
func rig() -> EnvironmentRig:
	return _rig


## Whether the note's Environment lights the room itself ([method EnvironmentRig.lights_room]): a part's own room light stands
## down while it does.
func environment_room() -> bool:
	return _rig != null and _rig.lights_room()


func begin_session() -> void:
	_seen = -2


# The air told how near what it looks at the show's eye ever comes, and how near it is now ([method Effects.Air.comes_near]).
func _come_near() -> void:
	if _rig.air == null:
		return
	var who: Object = format.answerer("shown_shots")
	var shots := who.call(&"shown_shots") as ShownShots if who != null else null
	if shots == null or shots.spans.is_empty():
		return
	if not is_same(shots, _air_shots) or not is_same(_rig.air, _air_of):
		_air_shots = shots
		_air_of = _rig.air
		var nearest := INF
		var from := shots.spans[0].x
		var to := shots.spans[-1].y
		for i in LOOKS:
			var s := shots.eye.call(lerpf(from, to, float(i) / LOOKS)) as EyeShot
			if s != null:
				nearest = minf(nearest, s.at.distance_to(s.eye))
		_rig.air.comes_near(nearest)
	var now := shots.eye.call(format.whole_now()) as EyeShot
	if now != null:
		_rig.air.looks_from(now.at.distance_to(now.eye))


func bind_captions(subs: Variant) -> bool:
	_subs = subs
	_seen = -2
	return false


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if not _ensure_rig():
		return
	_shine()
	if not _settings_taken:
		_take_settings()
	_again = false
	_dress_due()
	_tick()


## What was asked to be dressed again as this frame was made (a place just stood, its sky just come), dressed in it: a frame later
## its fog would come in at once over what is already seen.
func once_placed(_delta: float) -> void:
	if not _again or _rig == null:
		return
	_again = false
	_dress_due()
	_tick()


var _again := false     # asked to be dressed again since it last was ([method redress])


# The environment dressed where the document is another, or it is to be dressed again.
func _dress_due() -> void:
	if _reads_document and _subs != null and is_instance_valid(_subs):
		var v := LiveDocument.version(_subs)
		if v < 0 or v != _seen:
			_seen = v
			var doc: Variant = _subs.get("document")
			if doc is Dictionary:
				doc = (doc as Dictionary).merged({"environment": placed((doc as Dictionary).get("environment"))}, true)
			apply(doc)
	elif not _reads_document and _seen == -2 and _handed != null:
		apply({"environment": _handed})
		_seen = 0


# It as at this moment of the show.
func _tick() -> void:
	var now := heard_now(_subs, maxf(format.feed.show_time(), 0.0))
	var levels := levels_at(now)
	_come_near()
	_rig.tick(now, levels)
	# (the air's layers lie on the world, wherever it is moved: [method FogLayers.carried])
	var moves: Object = format.answerer("world_moved")
	if _rig.air != null and moves != null:
		var moved := moves.call(&"world_moved") as WorldMoves.Moved
		if moved != null:
			var t := format.feed.whole_time()
			var whole := format.feed.whole_length()
			FogLayers.carried(_rig.air.layers, moved.at(t, whole), FogLayers.still_at(moved, t, whole))


## A note set its exposure ([method Format.take_note]): the light brightened by it at once.
func settings_changed() -> void:
	_settings_taken = false
	if _rig == null:
		return
	_rig.exposure = float(setting("exposure"))
	if not bool(setting("reads_document")) and _handed != null:
		apply({"environment": _handed})
	else:
		_seen = -2


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_reads_document = bool(setting("reads_document"))


var _settings_taken := false
var _reads_document := false


## The environment [param environment] dressed now, as a format that hands it in says (the desk's, as its document or a test sets
## it); dressed again with it as the format's look changes ([method redress]).
func dress(environment: Variant) -> void:
	_handed = environment
	if _ensure_rig():
		apply({"environment": environment})
		_seen = 0


var _handed: Variant = null


## Each lit thing the format's world stands ([member Format.world_rigs]) shone at its share by its role, once a set of them.
func _shine() -> void:
	if format.world_rigs != _rigs_seen and not format.world_rigs.is_empty():
		_rigs_seen = format.world_rigs
		_shares = setting("shares")
		# (what its set's generator stood beside its things shines too: the desk itself, [SetPart] `fixtures`)
		_rig.shine(_rigs_seen.merged(format.world_set.get("fixtures", {})), _shared_as)


var _shares := {}   # each role's share by the role it shines as (`shares`, [method _shine])


## The role a thing of role [param k] shines as (`shares`): its own where none is said.
func _shared_as(k: String) -> String:
	return String(_shares.get(k, k))


## The rig, made once the format's world stands: false before.
func _ensure_rig() -> bool:
	if _rig == null:
		if format == null or format.world_env == null or format.world_root == null:
			return false
		_rig = EnvironmentRig.new(format.world_env, format.world_root)
		var off: Vector3 = _inputs().get("offset", Vector3.ZERO)
		_rig.regions = {"near": _moved_by(box("near"), off), "far": _moved_by(box("far"), off),
			"room": _moved_by(box("room"), off)}
		var from := vec2("rays_from")
		_rig.toward = Surroundings.toward(from.x, from.y)
		_rig.onto = boxes("rays_onto").map(func(b: AABB) -> AABB: return _moved_by(b, off))
		_rig.reach = float(setting("rays_reach"))
		_rig.fog_length = float(setting("fog_length"))
		var cam := format.world_camera
		if setting("eye") != null and setting("look") != null:
			_rig.camera = Transform3D(Basis.looking_at(vec3("look") - vec3("eye"), Vector3.UP), vec3("eye"))
		elif cam != null:
			_rig.camera = cam.transform
		_rig.fov = float(setting("fov")) if setting("fov") != null else (cam.fov if cam != null else 50.0)
		_rig.around = bool(setting("around"))
		_rig.near_more = float(setting("near_more"))
		_rig.exposure = float(setting("exposure"))
		_rig.fog_density = float(setting("fog_density"))
		var albedo: Variant = setting("fog_albedo")
		_rig.fog_albedo = FormatPart.as_color(albedo) if albedo is String and not (albedo as String).is_empty() else null
		if format.answerer("environment_tune") != null:
			_rig.tune_own = Callable(format.answerer("environment_tune"), "environment_tune")
	return true


## The note's environment in [param doc] dressed, with what the format's look hands in beside it ([method _inputs]: more elements,
## its light, its camera); not before it has one.
func apply(doc: Variant) -> void:
	if _rig == null or not (doc is Dictionary):
		return
	var d: Dictionary = doc
	_shine()
	var given := _inputs(d)
	if not bool(given.get("ready", true)):
		_seen = -2
		return
	if given.has("own_preset"):
		_rig.own_preset = String(given["own_preset"])
	if given.has("sun"):
		_rig.toward = EnvironmentRig.toward_window(given["sun"], vec2("rays_from"))
	if given.get("toward") is Vector3:
		_rig.toward = given["toward"]
	if given.has("reach"):
		_rig.reach = float(given["reach"])
	if given.has("own_key"):
		_rig.own_key = given["own_key"]
	if given.has("own_fog"):
		_rig.own_fog = given["own_fog"]
	if given.get("camera") is Transform3D:
		_rig.camera = given["camera"]
	if given.has("fov"):
		_rig.fov = float(given["fov"])
	if given.get("regions") is Dictionary:
		_rig.regions = given["regions"]
	if given.get("stage") is Dictionary:
		_rig.stage_more = given["stage"]
	if given.get("room_stage") is Dictionary:
		_rig.room_stage = given["room_stage"]
	if given.get("window") is Dictionary:
		_rig.window = given["window"]
	if given.get("own_room") is Dictionary:
		_rig.own_room = given["own_room"]
	if given.has("room_hot"):
		_rig.room_hot = float(given["room_hot"])
	_rig.air_seed = int(given["air_seed"]) if given.has("air_seed") \
		else hash([format.feed.session_seed(), String(setting("air_salt"))])
	_rig.weather_key = String(setting("weather")) if setting("weather") is String else ""
	_rig.apply(d.get("environment"), given.get("elements", []) if given.get("elements") is Array else [])
	for p in format.parts:
		if p.has_method("dressed"):
			p.call("dressed", _rig)


## The document's Environment block [param raw] with its definition's starting entries placed in it (`start`, [method
## Surroundings.placed]).
func placed(raw: Variant) -> Dictionary:
	return Surroundings.placed(raw, setting("start"))


## The world's one wind at show time [param t] ([constant Format.QUESTIONS] `wind_carried`, [method EnvironmentRig.wind_carried]):
## `{carried, velocity, strength}` (m and m/s as Vector3 in xz, 0-1), {} with no weather.
func wind_carried(t: float) -> Dictionary:
	return _rig.wind_carried(t) if _rig != null else {}


## The world's weather as planned ([constant Format.QUESTIONS] `weather_plan`), null with no Wind or no weather.
func weather_plan() -> Weather.Plan:
	return _rig.weather if _rig != null else null


## Dressed again before the frame is drawn ([method once_placed]), or at the next: what a format whose look changed says.
func redress() -> void:
	_seen = -2
	_again = true


## What the format's look hands in for document [param doc] ({} for a format with none), and what each other part answering
## `environment_inputs(doc)` adds (its `elements` beside the format's: a show's own, [BroughtPart]).
func _inputs(doc: Dictionary = {}) -> Dictionary:
	if format == null:
		return {}
	# (the format's own, then each part's beside it)
	var out: Dictionary = format.call("environment_inputs", doc) if format.has_method("environment_inputs") else {}
	for p in format.parts:
		if p == self or not p.has_method("environment_inputs"):
			continue
		var more: Dictionary = p.call("environment_inputs", doc)
		for k: Variant in more:
			if k == "elements" and out.get("elements") is Array and more[k] is Array:
				out["elements"] = (out["elements"] as Array) + (more[k] as Array)
			else:
				out[k] = more[k]
	return out


static func _moved_by(b: AABB, off: Vector3) -> AABB:
	return AABB(b.position + off, b.size)


func release() -> void:
	_subs = null
	_seen = -2


func _exit_tree() -> void:
	if _rig != null:
		_rig.release()


## Each element's share of itself at [param t] as the script's `environment` acts switched it ([method Format.act_plan]): its
## place in the block's `elements` -> 0 to 1 (-1 the format's own shaft, where the block chooses no shafts and a mark names them),
## eased over each act's seconds; before the first act that names it, the other way. An element no act names is not in it (whole).
func levels_at(t: float) -> Dictionary:
	var out := {}
	var plan := format.held_plan() if format != null else Format.ActPlan.new()
	var acts := plan.acts
	var t0s := plan.t0
	if not is_same(acts, _env_seen):
		_env_seen = acts
		_env_acts = PackedInt32Array()
		_env_secs = PackedFloat32Array()
		_env_sets = []
		for i in acts.size():
			var a: Dictionary = acts[i]
			if String(a["kind"]) == "environment":
				_env_acts.append(i)
				_env_secs.append(maxf(float(a["secs"]), 1e-3))
				_env_sets.append(a["set"])
	for n in _env_acts.size():
		var i := _env_acts[n]
		if i >= t0s.size():
			continue
		var begun := t0s[i] < INF and t0s[i] <= t
		var u := clampf((t - t0s[i]) / _env_secs[n], 0.0, 1.0) if begun else 0.0
		var sets: Dictionary = _env_sets[n]
		for name: Variant in sets:
			var to := 1.0 if bool(sets[name]) else 0.0
			for e: Variant in _named(String(name)):
				if not out.has(e):
					out[e] = 1.0 - to
				if begun:
					out[e] = lerpf(float(out[e]), to, u)
	return out


var _env_seen: Array = []                # the acts the environment acts were found in ([method levels_at]), and their places
var _env_acts := PackedInt32Array()
var _env_secs := PackedFloat32Array()   # ...each one's seconds, and what it sets ({name: on})
var _env_sets: Array = []


## The elements [param name] names in what is round the world ([method Surroundings.named]); `shafts` with none chosen, the
## format's own (-1).
func _named(name: String) -> Array:
	var spec: Dictionary = _rig.spec if _rig != null else Surroundings.sanitize(_handed)
	var out := Array(Surroundings.named(spec, name))
	if out.is_empty() and name.strip_edges().to_lower() == "shafts" and not Surroundings.has_shafts(spec):
		out.append(-1)
	return out


# --- in a script ([ScriptWalk]) -----------------------------------------------------------------------------------------------

## The marks of a script this part answers ([ScriptWalk]).
const MARKS := {"environment": "mark_environment"}
## An Environment element switched on or off (`environment: beams on`): the voice's rest, and how long it takes to come up or go
## down when the mark says no seconds.
const ENVIRONMENT := 0.3
const ENVIRONMENT_FADE := 0.4


## An `environment:` mark's words: `{set: {name: on}, secs, bad}` - each part `NAME on` or `NAME off` (an element's kind or the
## name it was kept under, lowered), a bare number the seconds it takes (else [constant ENVIRONMENT_FADE]), and the parts that are
## neither.
static func environment_of(arg: String) -> Dictionary:
	var set := {}
	var bad := PackedStringArray()
	var secs := ENVIRONMENT_FADE
	for part in arg.split(",", false):
		var p := String(part).strip_edges().to_lower()
		if p.is_valid_float():
			secs = clampf(float(p), 0.0, 30.0)
			continue
		var m := ScriptWalk.rx("^(.+?)\\s+(on|off)$").search(p)
		if m == null:
			bad.append(p)
			continue
		set[m.get_string(1).strip_edges()] = m.get_string(2) == "on"
	return {"set": set, "secs": secs, "bad": bad}


## The `environment` mark ([ScriptWalk]): elements switched on or off over seconds ([method levels_at]).
static func mark_environment(c: ScriptWalk, blk: Dictionary, _bi: int) -> void:
	var arg := String(blk["arg"])
	var at := c.spoken.size()
	var env := environment_of(arg)
	if (env["set"] as Dictionary).is_empty():
		c.warnings.append("environment: %s - elements to switch, each on or off (beams on, shafts off), and seconds" % arg)
		return
	for bad: Variant in env["bad"]:
		c.warnings.append("environment: %s - an element's kind or name, then on or off" % bad)
	c.act(at, {"kind": "environment", "set": env["set"], "secs": env["secs"]},
		ENVIRONMENT,
		maxf(ENVIRONMENT, float(env["secs"])))


## Its format stood to one side ([StoodAside]): what is round it dressed from the set's own elements.
func stood_aside(_before: Format) -> void:
	dress(null)
