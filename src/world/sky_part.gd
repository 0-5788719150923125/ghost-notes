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
## Its clouds drift on show time, and a sky that becomes another ([method SkyLook.at]) is as far on as the show is: a render, a
## scrub and the live show see one sky.
##
## Test: tests/world/sky_field_unit.gd.

const FIELDS := {
	"key": {"label": "Key light", "type": "text", "default": "Key",
		"blurb": "The set's light that is its sun or its moon, by name: turned to where the sky has it."},
	"fill": {"label": "Second light", "type": "text", "default": "Fill",
		"blurb": "The set's light that stands down under a sky, whose whole light fills the shade."},
}
## The Environment card's kind of element that tunes it.
const KIND := "skybox"

var _quad: MeshInstance3D = null
var _mat := ShaderMaterial.new()
var _asks := Callable()
var _bands := Callable()      # the ribbon the world is bent onto, if it is
var _seed := 0
var _dials := {}
var _read := false
## How long one moment of a sky that changes is held (s): less than an eye sees a step in.
const HELD := 0.1

var _sky: SkyLook = null          # the sky as dressed (null: none)
var _now: SkyLook = null          # ...as it is at this moment
var _when := -1.0                 # which moment ([method SkyLook.moment])
var _light: DirectionalLight3D = null
var _shone := Vector3.ZERO        # the glow, its bloom and its threshold as the definition has them
var _of: Array = []               # what it was dressed from: the episode's sky, the card's, the set that stood
var _env: Environment = null      # the world's while a sky is over it, and as its definition has it
var _was: Environment = null
var _lights: Array = []           # its lights as its definition has them, a row each


## The values of block [param spec]'s Sky in use, {} where it has none.
static func dials_of(spec: Dictionary) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec, "light"):
		if String((el as Dictionary)["kind"]) == KIND:
			return Surroundings.values_of(el)
	return {}



## The light that is its sun or its moon, null where it has none.
func key_light() -> DirectionalLight3D:
	return _light if _light != null and is_instance_valid(_light) else null


## The sky over the world now (null: none).
func sky_now() -> SkyLook:
	return _now


func took_parts() -> void:
	var who: Object = format.answerer("episode_sky")
	_asks = Callable(who, "episode_sky") if who != null else Callable()
	var bands: Object = format.answerer("ribbon_under")
	_bands = Callable(bands, "ribbon_under") if bands != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := DataPath.record(doc.get("table"))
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
	if _sky == null:
		return
	var t := format.feed.whole_time() if format.feed != null else 0.0
	_mat.set_shader_parameter("clock", t)
	var length := format.feed.whole_length() if format.feed != null and not _sky.changes.is_empty() else 0.0
	var moment := _sky.moment(clampf(t / length, 0.0, 1.0), HELD / length) if length > 0.0 else 0.0
	if not _sky.changes.is_empty() and moment != _when:
		_when = moment
		_now = _sky.at(moment)
		_shine()


## Whether the sky is to be dressed again: another is [param asked], the card's dials moved, or another set stands.
func _changed(asked: Dictionary) -> bool:
	return _of.size() != 3 or not is_same(_of[0], asked) or _of[1] != _dials or not is_same(_of[2], format.world_set)


## The world under [param sky], or ({}) as its definition has it.
func _dress(sky: Dictionary) -> void:
	_give_back()
	_sky = SkyLook.of(sky)
	_when = -1.0
	_now = _sky.at(0.0) if _sky != null else null
	_light = null
	if _sky == null:
		if _quad != null:
			_quad.visible = false
		_redress()
		return
	var env := format.world_env
	_env = env
	_was = env.duplicate() as Environment
	_shone = Vector3(env.glow_intensity, env.glow_bloom, env.glow_hdr_threshold)
	for n in format.world_root.find_children("*", "DirectionalLight3D", true, false):
		var light := n as DirectionalLight3D
		if light.name == String(setting("key")) or light.name == String(setting("fill")):
			_lights.append([light, light.transform, light.light_color, light.light_energy, light.visible,
				light.light_angular_distance, light.shadow_blur, light.shadow_bias, light.shadow_normal_bias])
			if light.name == String(setting("fill")):
				light.visible = false
			else:
				_light = light
	_shine()
	_redress()


## The world in the light of the sky as it is at this moment.
func _shine() -> void:
	_now.dress(_env)
	_env.glow_intensity = _shone.x * _now.bloom
	_env.glow_bloom = _shone.y * _now.bloom
	_env.glow_hdr_threshold = lerpf(1.25, _shone.z, _now.bloom)
	if _light != null and is_instance_valid(_light):
		_now.shine_on(_light, _bands.is_valid() and _bands.call() != null)
	_draw()


func _give_back() -> void:
	if _was == null:
		return
	SkyLook.undress(_env, _was)
	_env.glow_intensity = _shone.x
	_env.glow_bloom = _shone.y
	_env.glow_hdr_threshold = _shone.z
	for row: Array in _lights:
		if is_instance_valid(row[0]):
			var light := row[0] as DirectionalLight3D
			light.transform = row[1]
			light.light_color = row[2]
			light.light_energy = row[3]
			light.visible = row[4]
			light.light_angular_distance = row[5]
			light.shadow_blur = row[6]
			light.shadow_bias = row[7]
			light.shadow_normal_bias = row[8]
	_lights = []
	_env = null
	_was = null


func _draw() -> void:
	if _quad == null or not is_instance_valid(_quad):
		_quad = SkyLook.quad(_mat)
		_quad.add_to_group(LensFlare.SKY_SUNS)
		format.world_root.add_child(_quad)
	_quad.visible = true
	_now.draw(_mat, _seed)
	# (the sun a lens flares at)
	_quad.set_meta(&"toward", _now.toward_sun())
	_quad.set_meta(&"color", _now.sun)
	_quad.set_meta(&"radius", deg_to_rad(_now.sun_size) * 0.5)
	_quad.set_meta(&"bright", clampf(_now.light, 0.0, 1.0) if _now.sun_size > 0.0 and _now.sun_height > -0.02 else 0.0)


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
	_sky = null
	_now = null
	_light = null
	_of = []
