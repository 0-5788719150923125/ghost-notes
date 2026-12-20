extends FormatPart
class_name SunAirPart

## SunAirPart - the sun's rays and the rainbows in the air over a format's world ([SunAir]), as the Environment card's Sun rays
## and Rainbow say: one quad that is the whole frame, its light added over the clouds and the fog, its sun the sky's of the moment
## (asked as `sky_now`; nothing with no sky, or over a world bent onto a ribbon). Where the card has neither, they are what the
## episode says (`seen.sun_rays`, `seen.rainbow`, handed by `what_stands`). The gaps go with the format's wind.
##
## Test: tests/world/sun_air_unit.gd.

## Over the fog ([constant FogLayers.PRIORITY]), under the rain and the clouds flown among.
const PRIORITY := 61
## How much faster than the air at the ground the wind is where the clouds are.
const ALOFT := 2.5

var _quad: MeshInstance3D = null
var _mat := ShaderMaterial.new()
var _rays := {}
var _bow := {}
var _card := false                     # whether the card has either
var _read := false
var _told := false
var _stood := {}
var _km := 0.1
var _lit: SkyLook = null
var _sky := Callable()
var _stands := Callable()
var _weather := Callable()
var _under := Callable()


func took_parts() -> void:
	_sky = _answer("sky_now")
	_stands = _answer("what_stands")
	_weather = _answer("weather_plan")
	_under = _answer("ribbon_under")


func _answer(what: String) -> Callable:
	var who: Object = format.answerer(what)
	return Callable(who, what) if who != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not changed.has("environment") and _read:
		return
	_read = true
	var spec := Surroundings.sanitize(doc.get("environment", {}))
	_rays = SunAir.dials_of(spec, SunAir.RAYS)
	_bow = SunAir.dials_of(spec, SunAir.BOW)
	_card = not (_rays.is_empty() and _bow.is_empty())
	_stood = {}
	_told = false


## What stands [param stood], another than the last: its scale, and what its episode says of them where the card has neither.
func _take(stood: Dictionary) -> void:
	_stood = stood
	_km = SunAir.km_of(stood)
	_told = false
	if not _card:
		_rays = SunAir.of_stood(stood, SunAir.RAYS)
		_bow = SunAir.of_stood(stood, SunAir.BOW)


func after_advance(_delta: float) -> void:
	var stood: Dictionary = _stands.call() if _stands.is_valid() else {}
	if not is_same(stood, _stood):
		_take(stood)
	var look: SkyLook = _sky.call() if _sky.is_valid() else null
	var bent: bool = _under.is_valid() and _under.call() != null
	var shown := not (_rays.is_empty() and _bow.is_empty()) and look != null and not bent and format.world_root != null
	if _quad != null:
		_quad.visible = shown
	if not shown:
		return
	if _quad == null:
		_stand()
	if not _told:
		_told = true
		SunAir.tell(_mat, _rays, _bow, _km)
	if look != _lit:
		_lit = look
		SunAir.light(_mat, look)
	var t := format.whole_now()
	var plan: Weather.Plan = _weather.call() if _weather.is_valid() else null
	_mat.set_shader_parameter("clock", t)
	_mat.set_shader_parameter("gone", Weather.carried(plan, t) * _km * ALOFT if plan != null else Vector2.ZERO)


func _stand() -> void:
	_mat.render_priority = PRIORITY
	_mat.set_shader_parameter("lattice", FogLayers.lattice())
	_mat.set_shader_parameter("lattice_size", float(FogLayers.LATTICE))
	_quad = SkyLook.quad(_mat, SunAir.SHADER)
	_quad.name = "SunAir"
	format.world_root.add_child(_quad)


func release() -> void:
	if _quad != null and is_instance_valid(_quad):
		_quad.queue_free()
	_quad = null
	_lit = null
