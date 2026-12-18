extends FormatPart
class_name SkyPart

## SkyPart - the sky over a format's world: the one its episode's distributions name (asked as `episode_sky`, [SkyField]), as the
## Environment card's Sky element tunes it, drawn behind everything from wherever an eye looks (`sky.gdshader`, one quad that is
## always the whole frame at the farthest depth, so each camera of a dissolve sees it its own way) - and the world dressed in it:
## the set's key light turned to its sun in its color, its second light put out, the shade filled with its light, the far land
## lost in the color of its horizon over the distance it says, and what shines bleeding as much as it says.
##
## With no sky named the world is left as the format's definition has it, and given back so when a sky goes.
##
## Its clouds drift on show time: a render, a scrub and the live show see one sky.
##
## Test: tests/world/sky_field_unit.gd.

const FIELDS := {
	"key": {"label": "Key light", "type": "text", "default": "Key",
		"blurb": "The set's light that is its sun or its moon, by name: turned to where the sky has it."},
	"fill": {"label": "Second light", "type": "text", "default": "Fill",
		"blurb": "The set's light that stands down under a sky, whose whole light fills the shade."},
}
const SHADER := preload("res://shaders/sky.gdshader")
## The Environment card's kind of element that tunes it.
const KIND := "skybox"

var _quad: MeshInstance3D = null
var _mat := ShaderMaterial.new()
var _asks := Callable()
var _seed := 0
var _dials := {}
var _read := false
## What a sky's light and the light in its shade are to the scene's lights: a model city is seen dim, a day is not.
const SUN := 1.5
const FILL := 1.7
## How much of a thing its haze hides at the most, and how much of its sight is clear before it.
const FOG_MOST := 0.96
const CLEAR_SHARE := 0.07

var _sky := {}                    # the sky as dressed ({} none)
var _of: Array = []               # what it was dressed from: the episode's sky, the card's, the set that stood
var _was := {}                    # the world as its definition has it, kept while a sky is over it


## The values of block [param spec]'s Sky in use, {} where it has none.
static func dials_of(spec: Dictionary) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec, "light"):
		if String((el as Dictionary)["kind"]) == KIND:
			return Surroundings.values_of(el)
	return {}


## The sky over the world now ({} none).
func sky_now() -> Dictionary:
	return _sky


func took_parts() -> void:
	var who: Object = format.answerer("episode_sky")
	_asks = Callable(who, "episode_sky") if who != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := EpisodePlan.handed(doc, "table")
	if told.has("seed"):
		_seed = int(told["seed"])
	if changed.has("environment") or not _read:
		_read = true
		_dials = dials_of(Surroundings.sanitize(doc.get("environment", {})))


func advance(_features: Variant, _delta: float, _bookend: float) -> void:
	if format.world_env == null or format.world_root == null:
		return
	var asked: Dictionary = _asks.call() if _asks.is_valid() else {}
	if _changed(asked):
		_of = [asked, _dials, format.world_set]
		_dress(SkyField.tuned(asked, _dials, _seed))
	if not _sky.is_empty():
		_mat.set_shader_parameter("clock", format.feed.show_time() if format.feed != null else 0.0)


## Whether the sky is to be dressed again: another is [param asked], the card's dials moved, or another set stands.
func _changed(asked: Dictionary) -> bool:
	return _of.size() != 3 or not is_same(_of[0], asked) or _of[1] != _dials or not is_same(_of[2], format.world_set)


## The world under [param sky], or ({}) as its definition has it.
func _dress(sky: Dictionary) -> void:
	_give_back()
	_sky = sky
	if sky.is_empty():
		if _quad != null:
			_quad.visible = false
		_redress()
		return
	var env := format.world_env
	_was = {"env": env, "props": {}, "lights": []}
	var horizon := Color.html(String(sky["horizon"]))
	_put(env, "background_color", horizon)
	_put(env, "ambient_light_color", Color.html(String(sky["fill"])))
	_put(env, "ambient_light_energy", float(sky["fill_light"]) * FILL)
	_put(env, "fog_enabled", true)
	_put(env, "fog_light_color", horizon)
	_put(env, "fog_light_energy", 1.0)
	_put(env, "fog_sun_scatter", 0.0)
	# (what is near stands clear, and the haze thickens out to its sight, where all but a little is lost)
	var sight := float(sky["sight"]) * 0.01
	_put(env, "fog_mode", Environment.FOG_MODE_DEPTH)
	_put(env, "fog_density", FOG_MOST)
	_put(env, "fog_depth_begin", sight * CLEAR_SHARE)
	_put(env, "fog_depth_end", sight * 1.15)
	_put(env, "fog_depth_curve", 0.8)
	_put(env, "fog_sky_affect", 0.0)
	_put(env, "glow_intensity", env.glow_intensity * float(sky["bloom"]))
	_put(env, "glow_bloom", env.glow_bloom * float(sky["bloom"]))
	_put(env, "glow_hdr_threshold", lerpf(1.25, env.glow_hdr_threshold, float(sky["bloom"])))
	var to := SkyField.toward_sun(sky)
	for n in format.world_root.find_children("*", "DirectionalLight3D", true, false):
		var light := n as DirectionalLight3D
		if light.name == String(setting("key")) or light.name == String(setting("fill")):
			(_was["lights"] as Array).append([light, light.transform, light.light_color, light.light_energy, light.visible])
			if light.name == String(setting("fill")):
				light.visible = false
				continue
			light.global_transform = Transform3D(Basis.looking_at(-to, Vector3.UP if absf(to.y) < 0.99 else Vector3.BACK),
				light.global_position)
			light.light_color = Color.html(String(sky["sun"]))
			light.light_energy = float(sky["light"]) * SUN
	_draw(to)
	_redress()


func _put(env: Environment, name: String, v: Variant) -> void:
	(_was["props"] as Dictionary)[name] = env.get(name)
	env.set(name, v)


func _give_back() -> void:
	if _was.is_empty():
		return
	var env: Environment = _was["env"]
	for k: String in _was["props"]:
		env.set(k, (_was["props"] as Dictionary)[k])
	for row: Array in _was["lights"]:
		if is_instance_valid(row[0]):
			var light := row[0] as DirectionalLight3D
			light.transform = row[1]
			light.light_color = row[2]
			light.light_energy = row[3]
			light.visible = row[4]
	_was = {}


func _draw(to: Vector3) -> void:
	if _quad == null or not is_instance_valid(_quad):
		_quad = MeshInstance3D.new()
		_quad.name = "Sky"
		var mesh := QuadMesh.new()
		mesh.size = Vector2(2.0, 2.0)
		_quad.mesh = mesh
		_mat.shader = SHADER
		_quad.material_override = _mat
		_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# (the whole frame from anywhere: never left out for where it stands)
		_quad.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
		format.world_root.add_child(_quad)
	_quad.visible = true
	for k: String in SkyField.COLORS:
		if k != "fill":
			_mat.set_shader_parameter(k, Color.html(String(_sky[k])))
	for k: String in ["sun_size", "glow_reach", "haze", "clouds", "cloud_size", "cloud_soft", "cloud_drift", "stars"]:
		_mat.set_shader_parameter(k, float(_sky[k]))
	_mat.set_shader_parameter("light", minf(float(_sky["light"]), 2.0))
	_mat.set_shader_parameter("to_sun", to)
	_mat.set_shader_parameter("salt", absi(hash([_seed, "sky"])) % 100000)


## The Environment's fog and air dressed again: they are lit by what the world is lit by.
func _redress() -> void:
	var env := format.part_by("environment")
	if env != null and env.has_method("redress"):
		env.call("redress")


func release() -> void:
	_give_back()
	if _quad != null and is_instance_valid(_quad):
		_quad.queue_free()
	_quad = null
	_sky = {}
	_of = []
