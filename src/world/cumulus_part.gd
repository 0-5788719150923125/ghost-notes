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
## A frame moves each cloud and sets its fade and the clock: nothing is built after the clouds are laid out.
##
## Test: tests/world/cumulus_unit.gd.

const SHADER := preload("res://shaders/cumulus.gdshader")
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
## number as `seed`; {} where it has none.
static func cumulus_of(spec: Dictionary) -> Dictionary:
	for el: Variant in Surroundings.in_use(spec):
		if String((el as Dictionary)["kind"]) == KIND:
			var v := Surroundings.values_of(el)
			v["seed"] = int((el as Dictionary)["seed"])
			return v
	return {}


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


func took_document(doc: Dictionary, changed: PackedStringArray) -> void:
	var told := EpisodePlan.handed(doc, "table")
	if told.has("seed"):
		_seed = int(told["seed"])
	if changed.has("environment") or not _read:
		_read = true
		_values = cumulus_of(Surroundings.sanitize(doc.get("environment", {})))
		_take()
		_paint()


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
	_blot = blot_of(_core)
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
		for j in mini(c.puffs.size(), Cumulus.PUFFS):
			var p := c.puffs[j]
			puffs[i * Cumulus.PUFFS + j] = Vector4(p.x - mid.x, p.y - mid.y, p.z - mid.z, p.w)
		var shown := MeshInstance3D.new()
		shown.name = "Cloud %d" % (i + 1)
		var cube := BoxMesh.new()
		cube.size = c.bounds.size
		shown.mesh = cube
		shown.material_override = _mat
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
		_root.add_child(shade)
		_casters.append(shade)
		var dark := Decal.new()
		dark.name = "Shade %d" % (i + 1)
		dark.texture_albedo = _blot
		dark.albedo_mix = 1.0
		var depth := (box.size.y if box.size.y > 0.0 else SHADE_DEPTH) + SHADE_MARGIN + SHADE_BELOW
		dark.size = Vector3(c.bounds.size.x * spread, depth, c.bounds.size.z * spread)
		dark.upper_fade = 0.0
		dark.lower_fade = 0.0
		dark.normal_fade = 0.0
		dark.cull_mask = 0xFFFFF & ~(SHEETS | LAYER)
		dark.visible = false
		_root.add_child(dark)
		_shades.append(dark)
	_mat.set_shader_parameter("puffs", puffs)


## The world's moon (its brightest directional light: toward it, and its light), its sky and its fog, into the material.
func _light() -> void:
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
		_mat.set_shader_parameter("light_color", Vector3(c.r, c.g, c.b) * best.light_energy)
	var env := format.world_env
	if env != null:
		var a := env.ambient_light_color.srgb_to_linear()
		_mat.set_shader_parameter("sky", Vector3(a.r, a.g, a.b) * env.ambient_light_energy)
		var f := env.fog_light_color.srgb_to_linear()
		_mat.set_shader_parameter("fog", Vector4(f.r, f.g, f.b, env.fog_density if env.fog_enabled else 0.0))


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
	var of := [box, _seed, _values]
	if of != _laid_of:
		_laid_of = of
		_box = box
		_lay(box)
		_light()
		_glow_found = false
		_glow_looks = 0
	_look_for_glow()
	var t := format.now()
	_mat.set_shader_parameter("clock", t)
	var dark := _dark
	var toward := _toward
	var floor_y := Cumulus.middle_of(_box).y
	var run := _wind * t
	var plan: Weather.Plan = _weather.call() if _weather.is_valid() else null
	if plan != null:
		run = Weather.carried(plan, t) * _aloft
	for i in _clouds.size():
		var c := _clouds[i]
		var at := Cumulus.carried(c, run, _box, _half)
		var mid := at + c.bounds.get_center()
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
		shown.set_instance_shader_parameter("top_y", at.y + c.bounds.end.y / Cumulus.SOFT)
		shown.visible = fade > 0.001
		_casters[i].position = mid
		_casters[i].visible = fade > 0.5 and _casts


func release() -> void:
	if _root != null and is_instance_valid(_root):
		_root.queue_free()
	_root = null
	_boxes.clear()
	_casters.clear()
	_shades.clear()
	_clouds.clear()
	_laid_of = []
	_deck = AABB()
