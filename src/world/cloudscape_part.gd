extends FormatPart
class_name CloudscapePart

## CloudscapePart - the skies of cloud over a format's world ([Cloudscape]), one to each Cloudscape in use on the Environment
## card: or, where the card has none, to each its episode names (`seen.skies`, handed by `what_stands`): each a quad that is the
## whole frame, the highest drawn first and all of them behind the fog that lies over the land, lit as the sky of the moment is
## (asked as `sky_now`; none is drawn with no sky). They go with the format's wind where one blows, as much faster as they are
## higher, and by their own `drift`: where they are follows from the show's clock alone.
##
## Their noise is made once, on a worker while the show goes on - or at once where a render waits for what it draws.
##
## Test: tests/world/cloudscape_unit.gd.

const PRIORITY := 50
## How much faster than the air at the ground the wind is at a kilometer up.
const ALOFT := 2.5

var _root: Node3D = null
var _quads: Array[MeshInstance3D] = []
var _mats: Array[ShaderMaterial] = []
var _skies: Array[Cloudscape.Hung] = []
var _card: Array[Cloudscape.Hung] = []      # the card's own
var _told: Array = []                  # the episode's, and whether they are what is drawn
var _sky := Callable()
var _stands := Callable()
var _weather := Callable()
var _under := Callable()
var _read := false
var _making := false
var _stood := {}                       # what stands, as last read ([method _take])
var _km := 0.1                         # kilometers of it to a meter of its model
var _told_km := -1.0
var _lit: SkyLook = null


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
	_card = Cloudscape.of(Surroundings.sanitize(doc.get("environment", {})))
	_hang()


## The skies there are now: the card's, else the episode's.
func _hang() -> void:
	_skies = _card if not _card.is_empty() else Cloudscape.of({"elements": _told})
	_told_km = -1.0
	_lit = null
	if not _skies.is_empty():
		_make_noise()


func _make_noise() -> void:
	if Cloudscape.is_made() or _making:
		return
	if ShowFeed.render_waits() or not format.is_inside_tree():
		Cloudscape.noise()
		Cloudscape.gather()
		return
	_making = true
	var made: Array = await Workers.away(func() -> Array: return [Cloudscape.made(), Cloudscape.gathered()], "a sky's billows")
	Cloudscape.take(made[0] as ImageTexture3D, made[1] as Image)
	_making = false


## What stands [param stood], another than the last: its own skies, and its scale.
func _take(stood: Dictionary) -> void:
	_stood = stood
	_told = stood.get("skies", [])
	var scale := float(stood.get("scale", 0.0))
	_km = (scale if scale > 0.0 else 100.0) * 0.001
	_hang()


func after_advance(_delta: float) -> void:
	var stood: Dictionary = _stands.call() if _stands.is_valid() else {}
	var changed := not is_same(stood, _stood)
	if changed:
		_take(stood)
	var look: SkyLook = _sky.call() if _sky.is_valid() else null
	var bent: bool = _under.is_valid() and _under.call() != null
	var shown := not _skies.is_empty() and look != null and not bent and Cloudscape.is_made() and format.world_root != null
	if _root != null:
		_root.visible = shown
	if not shown:
		return
	if _root == null or _quads.size() != _skies.size():
		_stand()
	if _km != _told_km:
		_told_km = _km
		for k in _skies.size():
			Cloudscape.tell(_mats[k], _skies[k], _km)
	if look != _lit:
		_lit = look
		for mat in _mats:
			Cloudscape.light(mat, look)
	var t := format.whole_now()
	var plan: Weather.Plan = _weather.call() if _weather.is_valid() else null
	var blown := Weather.carried(plan, t) * _km if plan != null else Vector2.ZERO
	for k in _skies.size():
		var sky := _skies[k]
		_mats[k].set_shader_parameter("clock", t)
		_mats[k].set_shader_parameter("gone", blown * ALOFT * maxf(sky.height, 0.4) + sky.drift * t)


func _stand() -> void:
	release()
	_root = Node3D.new()
	_root.name = "Cloudscape"
	format.world_root.add_child(_root)
	_told_km = -1.0
	_lit = null
	for k in _skies.size():
		var mat := ShaderMaterial.new()
		mat.render_priority = PRIORITY + k
		mat.set_shader_parameter("billows", Cloudscape.noise())
		mat.set_shader_parameter("gather", Cloudscape.gather())
		var quad := SkyLook.quad(mat, Cloudscape.SHADER)
		quad.name = "Sky %d" % (k + 1)
		_root.add_child(quad)
		_quads.append(quad)
		_mats.append(mat)


func release() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_quads.clear()
	_mats.clear()
