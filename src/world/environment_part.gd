extends FormatPart
class_name EnvironmentPart

## EnvironmentPart - what is round a format's world (next/environment.md), a part any format with a 3D world names in its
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
## and `fov` (where its air is laid out for) - and its own lights the block tunes by answering `environment_tune()` ([member
## EnvironmentRig.tune_own]: a lamp, candles). One whose look changed says [method redress]. One whose own lights flicker hands
## each frame's levels by answering `environment_levels(t)`.
##
## Applied as the reading's document changes ([LiveDocument], counted here, never compared), ticked each frame, let go as the
## format leaves (a session's end only forgets the document, so the next one dresses it again with its own seed).
##
## Test: tests/table/environment_rig_check.gd (every format that dresses an environment, by script or by this part).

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
	"rays_reach": {"label": "Shafts' reach", "type": "num", "default": 2.2, "blurb": "How far shafts fall (meters)."},
	"fog_length": {"label": "Fog length", "type": "num", "default": 6.0,
		"blurb": "How far from the eye the fog is worked out (meters)."},
	"eye": {"label": "Eye", "type": "vec3", "default": null,
		"blurb": "Where the camera the air is laid out for stands (none: where the world's eye stands, [WorldPart])."},
	"look": {"label": "Looks at", "type": "vec3", "default": null,
		"blurb": "What that camera looks at (none: what the world's eye looks at)."},
	"fov": {"label": "Lens", "type": "num", "default": null,
		"blurb": "Its lens: degrees, the frame's short side (none: the world's eye's)."},
	"around": {"label": "Turns round", "type": "bool", "default": true,
		"blurb": "Whether the camera turns round the scene (the air laid all round)."},
	"air_salt": {"label": "Air's word", "type": "text", "default": "air",
		"blurb": "The word every draw of its air is salted with, with the session's seed."},
	"shares": {"label": "Shares", "type": "map", "default": {},
		"blurb": "A role another stands for in the light's shares (`{\"block_a\": \"block\"}`)."},
	"near_more": {"label": "More near", "type": "num", "default": 1.0,
		"blurb": "How many more motes round the work than an element's own count."},
	"exposure": {"label": "Exposure", "type": "num", "default": 1.0, "blurb": "The exposure the light's brightness multiplies."},
	"fog_density": {"label": "Haze", "type": "num", "default": 0.0,
		"blurb": "Its own volumetric haze where no fog is chosen (0: none)."},
	"fog_albedo": {"label": "Haze color", "type": "color", "default": null,
		"blurb": "Its haze's color, `[r, g, b]` (none: as the fog has it)."},
	"reads_document": {"label": "Reads the document", "type": "bool", "default": true,
		"blurb": "Whether it reads the note's environment off the document itself; a format that hands it in says [method dress]."},
}

var _rig: EnvironmentRig = null
var _subs: Object = null
var _seen := -2
var _shone: Dictionary = {}


## The rig that dresses it, once the format's world stands (null before): for a test to look through.
func rig() -> EnvironmentRig:
	return _rig


func begin_session() -> void:
	_seen = -2


func bind_captions(subs) -> bool:
	_subs = subs
	_seen = -2
	return false


func advance(_features, _delta: float, _bookend: float) -> void:
	if not _ensure_rig():
		return
	_shine()
	if bool(setting("reads_document")) and _subs != null and is_instance_valid(_subs):
		var v := LiveDocument.version(_subs)
		if v < 0 or v != _seen:
			_seen = v
			apply(_subs.get("document"))
	elif not bool(setting("reads_document")) and _seen == -2 and _handed != null:
		apply({"environment": _handed})
		_seen = 0
	var now: float = _subs.now() if _subs != null and is_instance_valid(_subs) and _subs.has_method("now") \
		else maxf(format.feed.show_time(), 0.0)
	_rig.tick(now, format.call("environment_levels", now) if format.has_method("environment_levels") else {})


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
	if format.world_rigs != _shone and not format.world_rigs.is_empty():
		_shone = format.world_rigs
		var as_role: Dictionary = setting("shares")
		_rig.shine(_shone, func(k: String) -> String: return String(as_role.get(k, k)))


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
		_rig.fog_albedo = Color(float(albedo[0]), float(albedo[1]), float(albedo[2])) if albedo is Array else null
		if format.has_method("environment_tune"):
			_rig.tune_own = Callable(format, "environment_tune")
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
	_rig.air_seed = hash([format.feed.session_seed(), String(setting("air_salt"))])
	_rig.apply(d.get("environment"), given.get("elements", []) if given.get("elements") is Array else [])


## Dressed again at the next frame: what a format whose look changed says.
func redress() -> void:
	_seen = -2


## What the format's look hands in for document [param doc] ({} for a format with none), and what each other part answering
## `environment_inputs(doc)` adds (its `elements` beside the format's: a table show's episode's own, [EpisodePart]).
func _inputs(doc: Dictionary = {}) -> Dictionary:
	if format == null:
		return {}
	var out: Dictionary = format.call("environment_inputs", doc) if format.has_method("environment_inputs") else {}
	for p in format.parts:
		if p == self or not p.has_method("environment_inputs"):
			continue
		var more: Dictionary = p.call("environment_inputs", doc)
		for k in more:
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

