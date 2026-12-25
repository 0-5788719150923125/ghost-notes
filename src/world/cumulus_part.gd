extends FormatPart
class_name CumulusPart

## CumulusPart - billowing clouds heaped over what stands, as the Environment card's Billowing clouds say ([constant
## Surroundings.CUMULUS_FIELDS]; none while it has none): [Cumulus] lays them out over the box what stands fills (`stood_box`,
## [DistributedPart]) and drifts them on the show's clock; each is drawn on the box that holds it by `cumulus.gdshader` (one
## material for them all, a cloud's puffs in its array, which cloud an instance's own), lit by the world's moon and its sky, and
## from beneath by what glows in the city (`glow_below`), as its kind's `look` says (data/billows/). Each casts its shadow on the
## city twice: through the moon's shadows (a few low-poly balls a cloud, seen by the shadows alone), and as a soft dark decal
## laid along the moon's slant that takes the element's `shade` of the color off what it falls on - the moon's light and the
## sky's alike, never what glows, so a lit window stays lit in it. It answers `cloud_deck`, the band the clouds fill, for what
## flies among them. Where the format's wind blows (`weather_plan`, an Environment Wind) they go with it, as much farther than the
## air at the ground as their kind's `aloft` says; with none they drift on their own `drift`.
##
## Over a world bent onto a ribbon (`ribbon_under`) they stand along the band instead, each over its own ground ([CumulusBand]). A
## stretch of it that says it has clouds ([Climes]) brings its own, with no element too: then those alone stand ([method
## brought]). Under some of them rain or snow falls, as many as the element's `falls` says. An episode may say how its clouds are
## (its `distributions.json`'s `seen.clouds`, handed by `what_stands`): what the card's element does not set is as that says.
##
## A frame moves each cloud and sets its fade and the clock: nothing is built after the clouds are laid out.
##
## Test: tests/world/cumulus_unit.gd.

const SHADER := preload("res://shaders/cumulus.gdshader")
## The least and the most the wind slants what falls (0 still to 1).
const BREEZE := Vector2(0.35, 0.8)
## The Environment card's kind of element it shows ([method Surroundings.hosted]).
const KIND := "cumulus"
## Drawn after the fog layers ([constant FogLayers.PRIORITY]), what it lies over.
const PRIORITY := 62
## How much of a puff's radius its shadow's ball fills, and how far a cloud fades in from the deck's edge (a share of its size).
const SHADOW_SHARE := 0.85
const FADE := 0.6
## How far above what stands and below its floor a cloud's shadow reaches (m), the land dipping there too, and how deep it is
## with nothing standing.
const SHADE_MARGIN := 0.04
const SHADE_BELOW := 0.3
const SHADE_DEPTH := 0.4
## The clouds' own layer, and the tilt-shift sheets' ([CirclingPart]): a shadow is laid on neither.
const LAYER := 1 << 11
const SHEETS := (1 << 8) | (1 << 9)

var _root: Node3D = null
var _mat := ShaderMaterial.new()
var _clouds: Array[Cumulus.Cloud] = []
var _boxes: Array[MeshInstance3D] = []
var _casters: Array[MultiMeshInstance3D] = []
var _stood := Callable()
var _glow_image := Callable()
var _glow_rect := Callable()
var _weather := Callable()
var _under := Callable()
var _land := Callable()
var _stands := Callable()
var _climes := Callable()
var _over: CumulusBand = null
var _falling: ShaderMaterial = null
var _falls: Array[MeshInstance3D] = []
var _raining: Array[bool] = []
var _share := 0.0
# the light of the suns down a ribbon's coil (linear), black with none; a kind's grain, sharpness and billows
var _hung := Vector3.ZERO
var _look := Vector3.ZERO
var _said := {}
var _scale := 0.0               # its place's (true meters to a meter of its model), 0 where it names none
var _block := {}
var _seed := 0
var _read := false
var _values := {}
var _laid_of: Array = []
# what the element and its kind say, read as the document comes: a frame reads these, never a row by its key
var _own_seed := 0
var _casts := true
var _dark := 0.0
var _aloft := 2.0
var _spread := 1.0
var _core := 0.45
var _wind := Vector2.ZERO
var _box := AABB()
var _half := 0.0
var _deck := AABB()
var _shades: Array[Decal] = []
var _toward := Vector3(0.3, 0.8, 0.4).normalized()
var _blot: GradientTexture2D = null
var _glow_found := false
var _glow_looks := 0


## The values of block [param spec]'s Billowing clouds in use (made safe, [method Surroundings.sanitize]) with the element's
## number as `seed`, what it does not set as the episode's own [param said] (`seen.clouds`) says, as a place at [param scale]
## draws them ([method Surroundings.staged]); {} where there are none.
static func cumulus_of(spec: Dictionary, said := {}, scale := 0.0) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec):
		if String((el as Dictionary)["kind"]) == KIND:
			var v := Surroundings.values_of(Surroundings.staged(el as Dictionary, said, scale))
			v["seed"] = int((el as Dictionary)["seed"])
			return v
	return {}


## The clouds the stretches [param climes] of a world bring with no Billowing clouds on the card, as the episode's own [param
## said] says they are: {} where none brings any.
static func brought(climes: Climes.Stood, said: Dictionary, seed: int, scale := 0.0) -> Dictionary:
	if climes == null or not climes.list.any(func(c: Climes.Clime) -> bool: return c.clouds > 0.0):
		return {}
	var v := Surroundings.values_of(Surroundings.staged({"kind": KIND, "seed": seed}, said, scale))
	v["seed"] = seed
	v["brought"] = true
	return v


## The band the clouds fill (m), empty with none.
func cloud_deck() -> AABB:
	return _deck


func took_parts() -> void:
	var who: Object = format.answerer("stood_box")
	_stood = Callable(who, "stood_box") if who != null else Callable()
	var glows: Object = format.answerer("glow_image")
	_glow_image = Callable(glows, "glow_image") if glows != null else Callable()
	_glow_rect = Callable(glows, "glow_rect") if glows != null else Callable()
	var winds: Object = format.answerer("weather_plan")
	_weather = Callable(winds, "weather_plan") if winds != null else Callable()
	var bands: Object = format.answerer("ribbon_under")
	_under = Callable(bands, "ribbon_under") if bands != null else Callable()
	var lands: Object = format.answerer("land_under")
	_land = Callable(lands, "land_under") if lands != null else Callable()
	var stands: Object = format.answerer("what_stands")
	_stands = Callable(stands, "what_stands") if stands != null else Callable()
	var skies: Object = format.answerer("climes_over")
	_climes = Callable(skies, "climes_over") if skies != null else Callable()


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := DataPath.record(doc.get("table"))
	if told.has("seed"):
		_seed = int(told["seed"])
	if changed.has("environment") or not _read:
		_read = true
		_block = Surroundings.sanitize(doc.get("environment", {}))
		_say()


func _say() -> void:
	_values = cumulus_of(_block, _said, _scale)
	if _values.is_empty():
		_values = brought(_climes.call() as Climes.Stood if _climes.is_valid() else null, _said, _seed, _scale)
	_take()
	_paint()


## What the episode standing says of its clouds, taken as the world is dressed ([EnvironmentPart], each time another stands), with
## the light of the suns down its ribbon's coil.
func dressed(_rig: EnvironmentRig) -> void:
	var ribbon: Ribbon = _under.call() if _under.is_valid() else null
	_hung = Vector3.ZERO
	if ribbon != null and not ribbon.hung_suns.is_empty():
		var suns: Dictionary = ribbon.spec["suns"]
		var c := Color.html(String(suns["color"])).srgb_to_linear()
		_hung = Vector3(c.r, c.g, c.b) * float(suns["light"])
	var stood: Dictionary = _stands.call() if _stands.is_valid() else {}
	var said: Dictionary = stood.get("clouds", {})
	var scale := float(stood.get("scale", 0.0))
	if said == _said and scale == _scale and not _values.is_empty() and not _values.has("brought"):
		return
	_said = said
	_scale = scale
	_say()


## What the element and its kind say that a frame reads, into fields.
func _take() -> void:
	if _values.is_empty():
		return
	var kind := Cumulus.shape_of(_values)
	var shade: Dictionary = kind["shade"]
	_own_seed = int(_values.get("seed", 0))
	_casts = bool(_values.get("shadows", true))
	_dark = clampf(float(_values.get("shade", 0.0)), 0.0, 1.0)
	_aloft = float((kind["deck"] as Dictionary)["aloft"])
	_spread = float(shade["spread"])
	_core = float(shade["core"])
	_share = float(_values.get("falls", 0.0))
	var look: Dictionary = kind["look"]
	_look = Vector3(float(look["grain"]), float(look["sharp"]), float(_values.get("billow", 0.35)))


func mount(_st: SubViewport) -> void:
	_root = Node3D.new()
	_root.name = "Cumulus"
	_mat.shader = SHADER
	_mat.render_priority = PRIORITY
	_mat.set_shader_parameter("lattice", FogLayers.lattice())
	if format.world_root != null:
		format.world_root.add_child(_root)


## The material's own numbers as the element says.
func _paint() -> void:
	if _values.is_empty():
		return
	var c := Color.html(String(_values.get("color", "#d4dbea"))) if Color.html_is_valid(String(_values.get("color", ""))) \
		else Color.html("#d4dbea")
	_mat.set_shader_parameter("color", c)
	_mat.set_shader_parameter("underlight", float(_values.get("underlight", 0.6)))
	_mat.set_shader_parameter("density", float(_values.get("density", 0.85)))
	_mat.set_shader_parameter("billow", float(_values.get("billow", 0.35)))
	var look: Dictionary = Cumulus.shape_of(_values)["look"]
	for k: String in ["edge", "sharp", "grain", "forward", "moonlit", "skylit", "glow", "soft_far"]:
		_mat.set_shader_parameter(k, float(look[k]))
	for k: String in ["octaves", "veil"]:
		var a: Array = look[k]
		_mat.set_shader_parameter(k, Vector3(float(a[0]), float(a[1]), float(a[2])))


## A soft round shadow, dark through [param core] of its radius and fading to nothing at its edge.
static func blot_of(core: float) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(0.0, 0.0, 0.0, 1.0))
	g.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	g.add_point(clampf(core, 0.0, 0.95), Color(0.0, 0.0, 0.0, 0.85))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	return tex


## The clouds laid out again over [param box]: a box and its shadow's balls a cloud, the puffs into the material's array.
func _lay(box: AABB) -> void:
	for n: Node in _root.get_children():
		n.queue_free()
	_boxes.clear()
	_casters.clear()
	_shades.clear()
	_falls.clear()
	_raining.clear()
	_clouds.clear()
	_over = null
	_blot = blot_of(_core)
	# (a band's clouds have finer ones: [CumulusBand])
	_mat.set_shader_parameter("grain", _look.x)
	_mat.set_shader_parameter("sharp", _look.y)
	_mat.set_shader_parameter("billow", _look.z)
	_light()
	var ribbon: Ribbon = _under.call() if _under.is_valid() else null
	var land: Landform = _land.call() if _land.is_valid() else null
	_mat.set_shader_parameter("band", ribbon != null)
	_falling = null
	var over: Climes.Stood = _climes.call() if _climes.is_valid() else null
	if over == null:
		over = Climes.Stood.new()
	if _share > 0.0 or ribbon != null and over.falls:
		_falling = CumulusBand.fall_material(_falls_lit, _fog, ribbon != null)
	for m: ShaderMaterial in [_mat, _falling, CumulusBand.flakes_of(_falling) if _falling != null else null]:
		if m != null:
			Climes.tell(m, over.seen)
	if ribbon != null:
		var seed := hash([_seed, _own_seed])
		_wind = Cumulus.wind_of(seed, _values)
		_deck = AABB()
		_over = CumulusBand.stood(_root, CumulusBand.places(seed, _values, ribbon, land, over.list), ribbon, _values, seed, _mat,
			_falling,
			_blot, _dark)
		return
	var spread := _spread
	_half = Cumulus.half_of(box, _values)
	_clouds = Cumulus.clouds(hash([_seed, _own_seed]), _values, box)
	_wind = Cumulus.wind_of(hash([_seed, _own_seed]), _values)
	_deck = Cumulus.deck(_clouds, _values, box)
	var puffs := PackedVector4Array()
	puffs.resize(Cumulus.MOST * Cumulus.PUFFS)
	var ball := SphereMesh.new()
	ball.radial_segments = 10
	ball.rings = 6
	var casts := _casts
	for i in _clouds.size():
		var c := _clouds[i]
		var mid := c.bounds.get_center()
		var whole := c.whole()
		for j in mini(c.puffs.size(), Cumulus.PUFFS):
			var p := c.puffs[j]
			puffs[i * Cumulus.PUFFS + j] = Vector4(p.x - mid.x, p.y - mid.y, p.z - mid.z, p.w)
		var shown := MeshInstance3D.new()
		shown.name = "Cloud %d" % (i + 1)
		var cube := BoxMesh.new()
		cube.size = c.bounds.size
		shown.mesh = cube
		shown.material_override = _mat
		shown.basis = c.lies()
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.layers = LAYER
		_root.add_child(shown)
		shown.set_instance_shader_parameter("cloud", i)
		shown.set_instance_shader_parameter("half_size", c.bounds.size * 0.5)
		_boxes.append(shown)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = ball
		mm.instance_count = c.puffs.size()
		for j in c.puffs.size():
			var p := c.puffs[j]
			var r := p.w * SHADOW_SHARE * 2.0
			mm.set_instance_transform(j, Transform3D(Basis.from_scale(Vector3(r, r * 0.8, r)), Vector3(p.x, p.y, p.z) - mid))
		var shade := MultiMeshInstance3D.new()
		shade.name = "Shadow %d" % (i + 1)
		shade.multimesh = mm
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visible = casts
		shade.basis = c.lies()
		_root.add_child(shade)
		_casters.append(shade)
		var dark := Decal.new()
		dark.name = "Shade %d" % (i + 1)
		dark.texture_albedo = _blot
		dark.albedo_mix = 1.0
		var depth := (box.size.y if box.size.y > 0.0 else SHADE_DEPTH) + SHADE_MARGIN + SHADE_BELOW
		dark.size = Vector3(whole.size.x * spread, depth, whole.size.z * spread)
		# (never 0: the engine raises 0 to it where the box ends, a pixel that is no number and burns under the glow)
		dark.upper_fade = 0.001
		dark.lower_fade = 0.001
		dark.normal_fade = 0.0
		dark.cull_mask = 0xFFFFF & ~(SHEETS | LAYER)
		dark.visible = false
		_root.add_child(dark)
		_shades.append(dark)
		if _falling != null:
			var own := RandomNumberGenerator.new()
			own.seed = hash([_seed, _own_seed, "falls", i])
			var falls := own.randf() < _share
			var fall := CumulusBand.fall_of(_falling, whole.size.x * CumulusBand.FALL_WIDE,
				whole.size.z * CumulusBand.FALL_WIDE,
				maxf(c.at.y - Cumulus.middle_of(box).y, 0.01) + whole.size.y * 0.3, own.randf(),
				CumulusBand.snows(_values, land, c.at, c.size * 0.5))
			_raining.append(falls)
			fall.visible = falls
			_root.add_child(fall)
			_falls.append(fall)
	_mat.set_shader_parameter("puffs", puffs)


var _falls_lit := Vector3.ONE
var _fog := Vector4.ZERO


## The world's moon (its brightest directional light: toward it, and its light), its sky and its fog, into the material; over a
## ribbon with suns down its coil, theirs too, from straight over each place.
func _light() -> void:
	_falls_lit = Vector3.ZERO
	var best: DirectionalLight3D = null
	if format.world_root != null:
		for n in format.world_root.find_children("*", "DirectionalLight3D", true, false):
			var sun := n as DirectionalLight3D
			if sun.visible and (best == null or sun.light_energy > best.light_energy):
				best = sun
	if best != null:
		var c := best.light_color.srgb_to_linear()
		_toward = best.global_transform.basis.z.normalized()
		_mat.set_shader_parameter("light_dir", _toward)
		_falls_lit = Vector3(c.r, c.g, c.b) * best.light_energy
	var hung := _hung != Vector3.ZERO
	_falls_lit += _hung
	_mat.set_shader_parameter("overhead", 0.8 if hung else 0.0)
	if best != null or hung:
		_mat.set_shader_parameter("light_color", _falls_lit)
	var env := format.world_env
	if env != null:
		var a := env.ambient_light_color.srgb_to_linear()
		_mat.set_shader_parameter("sky", Vector3(a.r, a.g, a.b) * env.ambient_light_energy)
		_falls_lit += Vector3(a.r, a.g, a.b) * env.ambient_light_energy
		var f := env.fog_light_color.srgb_to_linear()
		_fog = Vector4(f.r, f.g, f.b, SkyField.thickness(env))
		_mat.set_shader_parameter("fog", _fog)
	_falls_lit = (_falls_lit * 0.6).min(Vector3.ONE * 0.9)


## What glows in the city under the clouds, once what stands hands it ([method DistributedPart.glow_below]): looked for every
## so often until it is there.
func _look_for_glow() -> void:
	_glow_looks += 1
	if _glow_found or not _glow_image.is_valid() or _glow_looks % 30 != 1:
		return
	var image: Image = _glow_image.call()
	if image == null:
		return
	var rect: Rect2 = _glow_rect.call()
	_glow_found = true
	_mat.set_shader_parameter("glow_map", ImageTexture.create_from_image(image))
	_mat.set_shader_parameter("glow_rect", Vector4(rect.position.x, rect.position.y, rect.size.x, rect.size.y))


func after_advance(_delta: float) -> void:
	# a show stopped lets go of what it drew ([method release]) and the format lives on to play again: drawn again here
	if _root == null:
		if format.stage == null:
			return
		mount(format.stage)
	if _root.get_parent() == null and format.world_root != null:
		format.world_root.add_child(_root)
	if _values.is_empty():
		_root.visible = false
		_deck = AABB()
		return
	_root.visible = true
	var box: AABB = _stood.call() if _stood.is_valid() else AABB()
	var under: Ribbon = _under.call() if _under.is_valid() else null
	var of := [box, _seed, _values, under, _hung]
	if of != _laid_of:
		_laid_of = of
		_box = box
		_lay(box)
		_glow_found = false
		_glow_looks = 0
	_look_for_glow()
	var t := format.whole_now()
	_mat.set_shader_parameter("clock", t)
	var dark := _dark
	var toward := _toward
	var floor_y := Cumulus.middle_of(_box).y
	var run := _wind * t
	var plan: Weather.Plan = _weather.call() if _weather.is_valid() else null
	if _falling != null:
		_falling.set_shader_parameter("clock", t)
		CumulusBand.flakes_of(_falling).set_shader_parameter("clock", t)
		if plan != null:
			# (the way it goes on the whole: its gusts are the shaders' own, each stretch's at its own time)
			var blow := plan.way * clampf(plan.breeze / Winds.FULL, BREEZE.x, BREEZE.y)
			_falling.set_shader_parameter("blow", blow)
			CumulusBand.flakes_of(_falling).set_shader_parameter("blow", blow)
	if _over != null:
		_plan = plan
		var gone := gone_by(t)
		_mat.set_shader_parameter("run", gone)
		if _falling != null:
			_falling.set_shader_parameter("run", gone)
			CumulusBand.flakes_of(_falling).set_shader_parameter("run", gone)
		_over.tick(t, gone_by)
		return
	if plan != null:
		run = Weather.carried(plan, t) * _aloft
	for i in _clouds.size():
		var c := _clouds[i]
		var at := Cumulus.carried(c, run, _box, _half)
		var mid := at + c.lies() * c.bounds.get_center()
		var fade := Cumulus.fade_at(at, _box, _half, c.size * FADE)
		var shadow := _shades[i]
		shadow.visible = dark > 0.0 and fade > 0.001
		if shadow.visible:
			var up := maxf(at.y - floor_y, 0.0)
			var slant := Vector2(toward.x, toward.z) * (up / maxf(toward.y, 0.2))
			shadow.position = Vector3(mid.x - slant.x, floor_y + shadow.size.y * 0.5 - SHADE_BELOW, mid.z - slant.y)
			shadow.modulate = Color(1.0, 1.0, 1.0, clampf(dark, 0.0, 1.0) * fade)
		var shown := _boxes[i]
		shown.position = mid
		shown.set_instance_shader_parameter("fade", fade)
		shown.set_instance_shader_parameter("base_y", at.y)
		shown.set_instance_shader_parameter("top_y", at.y + c.bounds.end.y * c.drawn.y / Cumulus.SOFT)
		shown.visible = fade > 0.001
		if i < _falls.size() and _raining[i]:
			_falls[i].position = Vector3(mid.x, floor_y + _falls[i].scale.y * 0.5, mid.z)
			_falls[i].visible = fade > 0.001
			_falls[i].set_instance_shader_parameter("fade", fade)
			if _falls[i].get_child_count() > 0:
				(_falls[i].get_child(0) as GeometryInstance3D).set_instance_shader_parameter("fade", fade)
		_casters[i].position = mid
		_casters[i].visible = fade > 0.5 and _casts


var _plan: Weather.Plan = null


## How far along a band the air has carried its clouds by show time [param t] (m): the weather's way as it goes on the whole, or
## the element's own `drift`.
func gone_by(t: float) -> float:
	return Weather.carried(_plan, t).dot(_plan.way) * _aloft if _plan != null else _wind.length() * t


func release() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_boxes.clear()
	_casters.clear()
	_shades.clear()
	_falls.clear()
	_clouds.clear()
	_over = null
	_laid_of = []
	_deck = AABB()
