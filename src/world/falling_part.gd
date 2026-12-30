extends FormatPart
class_name FallingPart

## FallingPart - rain and snow round a format's eye at every distance at once ([Falling]): what the Environment card's Rain and
## snow says, else what its episode's air gives (a field's `falling`, handed by `what_stands`), and, over a world with stretches
## of weather ([Climes]), what comes down in the stretch the eye is in. It thickens as a shower of the world's weather passes,
## leans and goes with its one wind, and is lit as the sky of the moment is.
##
## What a band's clouds shed under them is seen from outside by [CumulusBand]'s columns; this is being in it.
##
## Test: tests/world/falling_unit.gd.

const PRIORITY := 62
## How strong rain and snow of a stretch of weather are, and how its near and far stand (its columns are the far).
const BROUGHT := {"amount": 0.6, "near": 0.7, "middle": 0.8, "far": 0.0}
## Where a band is looked for under the eye: every so many centimeters.
const ALONG := 60.0

var _root: Node3D = null
var _sky := Callable()
var _stands := Callable()
var _weather := Callable()
var _under := Callable()
var _climes := Callable()
var _card: Array[Falling.Fall] = []
var _told: Array = []
var _falls: Array[Falling.Fall] = []
var _mats: Array = []            # an Array[ShaderMaterial] to a fall: its boxes, then its curtains
var _nodes: Array = []           # ...and their nodes
var _over: Climes.Stood = null
var _seed := 0
var _stood := {}                 # what stands, as last read ([method _take])
## The water it stands in ([Ebb]); null for none.
var _ebb: Ebb = null
var _per := 100.0                # true meters to a meter of its model
var _read := false
var _hung := false


func took_parts() -> void:
	_sky = _answer("sky_now")
	_stands = _answer("what_stands")
	_weather = _answer("weather_plan")
	_under = _answer("ribbon_under")
	_climes = _answer("climes_over")


func _answer(what: String) -> Callable:
	var who: Object = format.answerer(what)
	return Callable(who, what) if who != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	if not changed.has("environment") and _read:
		return
	_read = true
	_card = Falling.of(Surroundings.sanitize(doc.get("environment", {})))
	_hung = false


## What falls now: the card's, else the episode's own air's, else what a stretch of weather brings.
func _hang() -> void:
	_hung = true
	release()
	_falls = _card.duplicate()
	if _falls.is_empty():
		_falls = Falling.of({"elements": _told})
	if _falls.is_empty() and _over != null and _over.falls:
		for snow: bool in [false, true]:
			if _over.list.any(func(c: Climes.Clime) -> bool: return c.falls > 0.0 and (c.snow > 0.0) == snow):
				_falls.append(Falling.stands(BROUGHT.merged({"what": "snow" if snow else "rain"}), 1 + int(snow)))
	if _falls.is_empty() or format.world_root == null:
		return
	_root = Node3D.new()
	_root.name = "Falling"
	format.world_root.add_child(_root)
	for f in _falls:
		var mats: Array[ShaderMaterial] = []
		var nodes: Array[GeometryInstance3D] = []
		for k in Falling.BOXES.size():
			nodes.append(Falling.drops(f, k, _per))
		nodes.append(Falling.curtains(f, _per))
		for n in nodes:
			_root.add_child(n)
			mats.append(n.material_override as ShaderMaterial)
			mats[-1].render_priority = PRIORITY
		mats[-1].render_priority = PRIORITY - 1
		_mats.append(mats)
		_nodes.append(nodes)


## What stands [param stood], another than the last: what its own air sheds, and its scale.
func _take(stood: Dictionary) -> void:
	_stood = stood
	_ebb = stood.get("ebb") as Ebb
	_told = (stood.get("air", []) as Array).filter(func(e: Dictionary) -> bool: return String(e["kind"]) == "falling")
	var scale := float(stood.get("scale", 0.0))
	_per = scale if scale > 0.0 else 100.0
	_hung = false


func after_advance(_delta: float) -> void:
	var stood: Dictionary = _stands.call() if _stands.is_valid() else {}
	var over: Climes.Stood = _climes.call() if _climes.is_valid() else null
	var changed := over != _over or not is_same(stood, _stood)
	if changed:
		_over = over
		_take(stood)
	if not _hung:
		_hang()
	if _root == null:
		return
	var t := format.whole_now()
	var ribbon: Ribbon = _under.call() if _under.is_valid() else null
	var eye := format.eye_drawn()
	var lies := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var along := 0.0
	if ribbon != null:
		along = along_under(ribbon, eye)
		lies = ribbon.frame(along)
	var at := lies.affine_inverse() * eye
	at.z += along * 0.01
	var plan: Weather.Plan = _weather.call() if _weather.is_valid() else null
	var blown := Weather.carried(plan, t) if plan != null else Vector2.ZERO
	var afloat := 1.0
	if _ebb != null:
		afloat = _ebb.afloat(t)
		var off := _ebb.at(t)
		blown += Vector2(off.x, off.z)
	var wind := Weather.velocity_at(plan, t) if plan != null else Vector2.ZERO
	var wet := Weather.showers_at(plan, t) if plan != null else 1.0
	var here := Climes.at(over.list, Vector2(at.x, at.z), ribbon != null) if over != null and over.falls else null
	var look: SkyLook = _sky.call() if _sky.is_valid() else null
	var lit := light_of(look, here.night if here != null else 0.0)
	for i in _falls.size():
		var f := _falls[i]
		var there := 1.0
		if here != null and _card.is_empty() and _told.is_empty():
			there = clampf(here.falls * 2.0, 0.0, 1.0) if (here.snow > 0.0) == f.snow else 0.0
		var mats: Array[ShaderMaterial] = _mats[i]
		var nodes: Array[GeometryInstance3D] = _nodes[i]
		for k in mats.size():
			var m := mats[k]
			var far := k == mats.size() - 1
			var shows := (f.far * (0.3 + f.amount * 0.7) if far else 1.0) * there
			nodes[k].visible = shows > 0.004 and (far or f.share(k) > 0.0)
			if not nodes[k].visible:
				continue
			m.set_shader_parameter("shows", shows * clampf(0.55 + 0.45 * wet, 0.0, 1.2))
			m.set_shader_parameter("clock", t)
			m.set_shader_parameter("frame", lies.basis)
			m.set_shader_parameter("eye", at)
			m.set_shader_parameter("carried", blown)
			m.set_shader_parameter("lit", lit * (1.15 if f.snow else 0.85))
			if far:
				m.set_shader_parameter("lean", wind * _per / maxf(absf(Falling.pace(f)), 0.1))
			else:
				m.set_shader_parameter("share", f.share(k) * afloat)
				m.set_shader_parameter("wind", wind)


## How far along [param ribbon] (cm) what is under [param eye] is: the nearest of its places.
static func along_under(ribbon: Ribbon, eye: Vector3) -> float:
	var strip := ribbon.strip()
	var best := strip.position.y
	var least := INF
	var z := strip.position.y
	while z <= strip.end.y:
		var d := ribbon.frame(z).origin.distance_squared_to(eye)
		if d < least:
			least = d
			best = z
		z += ALONG
	# (then straight to where the eye is beside the band there)
	for j in 3:
		best = clampf(best + (ribbon.frame(best).affine_inverse() * eye).z * 100.0, strip.position.y, strip.end.y)
	return best


## The light on what falls under [param look] (null: the dark over a lit city), [param night] of it gone (linear).
static func light_of(look: SkyLook, night: float) -> Vector3:
	var c := Color(0.34, 0.38, 0.48) if look == null \
		else look.horizon.lerp(look.fill, 0.4).lerp(Color.WHITE, 0.35) * clampf(0.35 + look.light * 0.4, 0.2, 1.1)
	c = c.srgb_to_linear()
	return Vector3(c.r, c.g, c.b) * (1.0 - night * 0.7)


func release() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_mats.clear()
	_nodes.clear()
