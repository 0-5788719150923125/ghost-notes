extends RefCounted
class_name CumulusBand

## CumulusBand - billowing clouds ([Cumulus]) over a world bent onto a [Ribbon], and the rain or snow falling from some of them:
## each stands over its own ground wherever the band has taken it - under it at the top of a loop - and is shaded, drifts and
## rains the way that ground lies. Laid by [method places]: so many to a stretch, fewer far off, each as much larger and higher
## than the element says as the band is wider than a city ([constant Cumulus.WIDTH]), none against a sun of its coil.
##
## A cloud drifts no farther than [constant STRAY] about its place and fades at both ends, in the shaders (`band_drift`): a frame
## tells them how far the air has gone and moves only the shadows whose turn it is ([constant TURNS] a second each, so a shadow
## moves by less than is seen), however many clouds there are. An eye within one sees through it: a camera flies on in the clear.
##
## The rain and the snow of a level city's clouds are told here too ([method fall_of], [method snows]).
##
## Test: tests/world/cumulus_unit.gd, tests/world/cumulus_band_check.gd (pixels).

## The most clouds; how long a stretch holds the element's number of them (cm), how far off they are as many as that, and the
## share of them beyond.
const MOST := 300
const STRETCH := 1200.0
const NEAR := 12000.0
const BEYOND := 0.35
## How far one strays along the band from its place (m), and how often a shadow is moved (a second).
const STRAY := 0.6
## How far along a band each way its curve is measured (m).
const CURVE_BY := 1.0
const TURNS := 4.0
## How wide what falls is, a share of its cloud's width, and how far off its shadow is drawn (m).
const FALL_WIDE := 0.75
## How much wider snow is at the ground than at its cloud, each way, for each meter it falls (shaders/snow_fan.gdshaderinc).
const FAN := 0.75
const SHADE_FAR := 70.0
## How much finer and rougher its billows are than a city's clouds', and how much softer it turns solid: larger ones, seen whole.
const FINER := 1.45
const ROUGHER := 1.6
const SOFTER := 0.55
## Clouds never stand nearer a sun's middle than this many of its radii.
const SUN_CLEAR := 1.6
## How low a clime's snow clouds hang, a share of how high the rest do, and the flakes under each.
const SNOWS_LOW := 0.62
const FLAKES := 5000
const FLAKE_SHADER := preload("res://shaders/cloud_flakes.gdshader")
const FALL_SHADER := preload("res://shaders/cloud_fall.gdshader")
const SHAPES := 16
## How clouds gather: the spells of many and few along the band (m), and how far one is drawn toward the nearest gathering.
const GATHERS := 14.0
const GATHERED := 0.55


## One cloud over the band: where its base's middle is over the level ground (m: across, up, along), how much larger it is than
## its shape, which shape, its own number, and whether rain or snow falls from it.
class Place:
	var at := Vector3.ZERO
	var big := 1.0
	var shape := 0
	var own := 0.0
	var falls := false
	var snow := false


var _ribbon: Ribbon
var _places: Array[Place] = []
var _shades: Array[Decal] = []
var _turns := PackedInt64Array()
var _floor := 0.0
var _high := 0.0


## Where the clouds [param values] say stand over [param ribbon], its land [param land] (null: level), by [param seed], and
## over them those of its [param climes], raining or snowing as each says - these alone where they brought them (`brought`,
## [method CumulusPart.brought]). Pure.
static func places(seed: int, values: Dictionary, ribbon: Ribbon, land: Landform,
	climes: Array[Climes.Clime] = []) -> Array[Place]:
	var out: Array[Place] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cumulus band"])
	var kind := Cumulus.shape_of(values)
	var sizes := Cumulus._v2((kind["deck"] as Dictionary)["sizes"])
	var lift := float((kind["deck"] as Dictionary)["lift"])
	var larger := larger_of(ribbon)
	var size := float(values.get("size", 45.0)) * 0.01 * larger
	var up := float(values.get("height", 45.0)) * 0.01 * larger
	var half := ribbon.width * 0.005
	var step := STRETCH / maxf(float(values.get("count", 12)), 1.0)
	# (the middle first: where the most are asked for, the far ends go without)
	for way: float in [1.0, -1.0] if not values.has("brought") else []:
		var most := MOST / 2
		var s := step * (0.25 if way > 0.0 else 0.75)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var put := 0
		while put < most:
			var z := way * (s + rng.randf_range(-0.35, 0.35) * step)
			if z > ribbon.to or z < ribbon.from:
				break
			s += step / (1.0 if s < NEAR else BEYOND)
			var p := Place.new()
			p.big = rng.randf_range(sizes.x, sizes.y) * larger
			var room := maxf(half - size * 0.3, 0.0)
			# (from side to side, so no two in a row stand in each other)
			p.at = Vector3(side * room * rng.randf_range(0.05, 1.0), up + rng.randf_range(-lift, lift) * larger,
				_gathered(z * 0.01, seed))
			side = -side
			p.shape = rng.randi() % SHAPES
			p.own = rng.randf()
			p.falls = rng.randf() < float(values.get("falls", 0.0))
			p.snow = p.falls and snows(values, land, p.at, size * 0.5)
			if _sunless(ribbon, p, size):
				out.append(p)
				put += 1
	for i in climes.size():
		out.append_array(_of_clime(hash([seed, "clime", i]), climes[i], values, ribbon, size, up, lift * larger, sizes * larger,
			step))
	return out


## The most clouds a clime brings.
const MOST_CLIME := 60


# Clime [param c]'s own clouds over [param ribbon], as many as it says of those a sky has one every [param step] (cm) of.
static func _of_clime(seed: int, c: Climes.Clime, values: Dictionary, ribbon: Ribbon, size: float, up: float, lift: float,
		sizes: Vector2, step: float) -> Array[Place]:
	var out: Array[Place] = []
	if c.clouds <= 0.0:
		return out
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var many := mini(ceili(c.half * 200.0 / step * c.clouds), MOST_CLIME)
	var room := maxf(ribbon.width * 0.005 - size * 0.3, 0.0)
	for k in many:
		var z := c.at.y - c.half + (float(k) + rng.randf_range(0.1, 0.9)) / float(many) * c.half * 2.0
		var p := Place.new()
		p.big = rng.randf_range(sizes.x, sizes.y)
		p.at = Vector3((1.0 if k % 2 == 0 else -1.0) * room * rng.randf_range(0.05, 1.0), up + rng.randf_range(-lift, lift), z)
		p.shape = rng.randi() % SHAPES
		p.own = rng.randf()
		p.falls = rng.randf() < c.falls * c.there(z - c.at.y)
		p.snow = p.falls and c.snow > 0.0
		if p.snow:
			p.at.y *= SNOWS_LOW
		if z * 100.0 < ribbon.to and z * 100.0 > ribbon.from and _sunless(ribbon, p, size):
			out.append(p)
	return out


# The place [param z] (m along the band) drawn toward the middle of the gathering it is in, so they come in crowds with sky
# between.
static func _gathered(z: float, seed: int) -> float:
	var k := floori(z / GATHERS)
	var mid := (float(k) + 0.5 + (float(hash([seed, "gathers", k]) % 1000) / 1000.0 - 0.5) * 0.4) * GATHERS
	return lerpf(z, mid, GATHERED * exp(-0.5 * pow((z - mid) / (GATHERS * 0.3), 2.0)))


## How much larger than a city's a cloud over [param ribbon] is.
static func larger_of(ribbon: Ribbon) -> float:
	return maxf(ribbon.width * 0.01 / Cumulus.WIDTH, 1.0)


static func _sunless(ribbon: Ribbon, p: Place, size: float) -> bool:
	var at := ribbon.point(p.at)
	for sun: Array in ribbon.hung_suns:
		if at.distance_to(sun[0] as Vector3) < float(sun[1]) * SUN_CLEAR + size:
			return false
	return true


## Whether what falls at [param at] (m, over the level ground) on [param land] is snow, as [param values]' `cold` says: where the
## land within [param round_it] (m) of it stands as high as its own snow lies (its paint's `high_from`) at 0.5, higher the less.
static func snows(values: Dictionary, land: Landform, at: Vector3, round_it: float) -> bool:
	var cold := clampf(float(values.get("cold", 0.5)), 0.0, 1.0)
	if cold <= 0.0 or cold >= 1.0 or land == null:
		return cold >= 1.0
	var paint: Dictionary = land.spec.get("paint", {})
	if not paint.has("high_from"):
		return false
	var tallest := -INF
	for x in 3:
		for z in 3:
			tallest = maxf(tallest,
				land.height_at((at.x + float(x - 1) * round_it) * 100.0, (at.z + float(z - 1) * round_it) * 100.0))
	return tallest >= float(paint["high_from"]) * 2.0 * (1.0 - cold)


## The material of what falls, lit as [param light] (linear) with [param fog] before it; `run` and `clock` are told each frame.
static func fall_material(light: Vector3, fog: Vector4, on_band: bool) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = FALL_SHADER
	mat.render_priority = CumulusPart.PRIORITY
	mat.set_shader_parameter("lattice", FogLayers.lattice())
	mat.set_shader_parameter("light", light)
	mat.set_shader_parameter("fog", fog)
	mat.set_shader_parameter("band", on_band)
	mat.set_shader_parameter("stray", STRAY)
	var flakes := ShaderMaterial.new()
	flakes.shader = FLAKE_SHADER
	# (among the clouds by how far off each is, so one nearer hides what falls behind and under it)
	flakes.render_priority = CumulusPart.PRIORITY
	flakes.set_shader_parameter("light", light)
	flakes.set_shader_parameter("band", on_band)
	flakes.set_shader_parameter("stray", STRAY)
	mat.set_meta(&"flakes", flakes)
	return mat


## The material of the flakes within what [param mat] ([method fall_material]) draws, told the same each frame.
static func flakes_of(mat: ShaderMaterial) -> ShaderMaterial:
	return mat.get_meta(&"flakes") as ShaderMaterial


static var _flakes: MultiMesh = null


# The flakes every column of snow shares, placed by their shader.
static func _flake_mesh() -> MultiMesh:
	if _flakes == null:
		_flakes = MultiMesh.new()
		_flakes.transform_format = MultiMesh.TRANSFORM_3D
		var card := QuadMesh.new()
		card.size = Vector2.ONE
		_flakes.mesh = card
		_flakes.instance_count = FLAKES
		for i in FLAKES:
			_flakes.set_instance_transform(i, Transform3D.IDENTITY)
	return _flakes


## What falls from a cloud, [param wide], [param long] and [param tall] (m), as [param mat] draws it: its box about its own
## middle. Snow spreads as it sinks, so its box is wider than its cloud by [constant FAN].
static func fall_of(mat: ShaderMaterial, wide: float, long: float, tall: float, own: float, snow: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = "Snow" if snow else "Rain"
	var cube := BoxMesh.new()
	node.mesh = cube
	node.material_override = mat
	var fan := tall * FAN if snow else 0.0
	node.scale = Vector3(wide + fan * 2.0, tall, long + fan * 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers = CumulusPart.LAYER
	node.set_instance_shader_parameter("own", own)
	node.set_instance_shader_parameter("fan", fan)
	node.set_instance_shader_parameter("snowing", 1.0 if snow else 0.0)
	if snow:
		var flakes := MultiMeshInstance3D.new()
		flakes.name = "Flakes"
		flakes.multimesh = _flake_mesh()
		flakes.material_override = flakes_of(mat)
		flakes.custom_aabb = AABB(Vector3.ONE * -0.75, Vector3.ONE * 1.5)
		flakes.extra_cull_margin = STRAY
		flakes.sorting_offset = 0.02      # (after the column they fall in, whose middle is theirs)
		flakes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flakes.layers = CumulusPart.LAYER
		flakes.set_instance_shader_parameter("own", own)
		flakes.set_instance_shader_parameter("fan", fan)
		node.add_child(flakes)
	return node


# Snow [param fall] over the place [param at] (m) of [param ribbon], told how the ground curves up
# along the band there and how far off the band's walls are.
static func _on_band(fall: MeshInstance3D, ribbon: Ribbon, at: Vector3) -> void:
	var here := ribbon.bent(Transform3D(Basis.IDENTITY, Vector3(at.x, 0.0, at.z)))
	var curve := 0.0
	for side: float in [-1.0, 1.0]:
		var there := here.affine_inverse() * ribbon.point(Vector3(at.x, 0.0, at.z + side * CURVE_BY))
		curve += there.y / maxf(there.z * there.z, 1e-4) * 0.5
	var half := ribbon.width * 0.005
	for n: GeometryInstance3D in [fall, fall.get_child(0)]:
		n.set_instance_shader_parameter("bend", curve)
		n.set_instance_shader_parameter("walls", Vector2(-half - at.x, half - at.x))


## The clouds stood under [param root]: [param list] ([method places]) over [param ribbon], their shapes and look [param values]'
## drawn by [param mat] (told their puffs here), what falls from them by [param falling], their shadows [param blot] as dark as
## [param dark].
static func stood(root: Node3D, list: Array[Place], ribbon: Ribbon, values: Dictionary, seed: int, mat: ShaderMaterial,
		falling: ShaderMaterial, blot: Texture2D, dark: float) -> CumulusBand:
	var b := CumulusBand.new()
	b._ribbon = ribbon
	b._places = list
	var kind := Cumulus.shape_of(values)
	var heaps := Cumulus._v2((kind["deck"] as Dictionary)["heaps"])
	var spread := float((kind["shade"] as Dictionary)["spread"])
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed, "cumulus shapes"])
	var boxes: Array[AABB] = []
	var cubes: Array[BoxMesh] = []
	var draws: Array[Vector3] = []
	var puffs := PackedVector4Array()
	puffs.resize(Cumulus.MOST * Cumulus.PUFFS)
	for i in SHAPES:
		# (each lies along the band, the way its air goes)
		var made := Cumulus.shaped(rng, float(values.get("size", 45.0)) * 0.01,
			float(values.get("heap", 0.5)) * rng.randf_range(heaps.x, heaps.y), kind)
		var own := made.puffs
		var box := made.bounds
		var drawn := made.drawn
		var mid := box.get_center()
		for j in mini(own.size(), Cumulus.PUFFS):
			puffs[i * Cumulus.PUFFS + j] = own[j] - Vector4(mid.x, mid.y, mid.z, 0.0)
		var cube := BoxMesh.new()
		cube.size = box.size
		boxes.append(AABB(box.position * drawn, box.size * drawn))
		draws.append(drawn)
		cubes.append(cube)
	mat.set_shader_parameter("puffs", puffs)
	var look: Dictionary = kind["look"]
	mat.set_shader_parameter("grain", float(look["grain"]) * FINER)
	mat.set_shader_parameter("billow", float(values.get("billow", 0.35)) * ROUGHER)
	mat.set_shader_parameter("sharp", float(look["sharp"]) * SOFTER)
	mat.set_shader_parameter("stray", STRAY)
	# (a shadow goes no deeper than the band is thick, or it would fall on what is under it)
	b._floor = -float(ribbon.spec["thick"]) * 0.008
	for p in list:
		var box := boxes[p.shape]
		var shown := MeshInstance3D.new()
		shown.name = "Cloud"
		shown.mesh = cubes[p.shape]
		shown.material_override = mat
		shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shown.layers = CumulusPart.LAYER
		shown.extra_cull_margin = STRAY
		shown.transform = ribbon.bent(Transform3D(Basis.from_scale(draws[p.shape] * p.big), p.at + box.get_center() * p.big))
		root.add_child(shown)
		shown.set_instance_shader_parameter("cloud", p.shape)
		shown.set_instance_shader_parameter("half_size", box.size * 0.5 / draws[p.shape])
		shown.set_instance_shader_parameter("own", p.own)
		if p.falls:
			var tall := p.at.y + box.size.y * p.big * 0.3
			var fall := fall_of(falling, box.size.x * p.big * FALL_WIDE, box.size.z * p.big * FALL_WIDE, tall, p.own, p.snow)
			fall.extra_cull_margin = STRAY
			fall.transform = ribbon.bent(Transform3D(Basis.from_scale(fall.scale), Vector3(p.at.x, tall * 0.5, p.at.z)))
			if p.snow:
				_on_band(fall, ribbon, p.at)
			root.add_child(fall)
		if dark > 0.0:
			var shade := Decal.new()
			shade.name = "Shade"
			shade.texture_albedo = blot
			shade.size = Vector3(box.size.x * p.big * spread, p.at.y - b._floor, box.size.z * p.big * spread)
			# (never 0: the engine raises 0 to it where the box ends, a pixel that is no number and burns under the glow)
			shade.upper_fade = 0.001
			shade.lower_fade = 0.001
			shade.normal_fade = 0.0
			shade.cull_mask = 0xFFFFF & ~(CumulusPart.SHEETS | CumulusPart.LAYER)
			shade.distance_fade_enabled = true
			shade.distance_fade_begin = SHADE_FAR
			shade.distance_fade_length = SHADE_FAR * 0.2
			root.add_child(shade)
			b._shades.append(shade)
			b._turns.append(-1)
	b._high = dark
	return b


## Its shadows as the air has carried the clouds by show time [param t], [param run_at] telling how far (m) at any: those whose
## turn has come, each where it is at that turn, so a moment has the same shadows however it is come to.
func tick(t: float, run_at: Callable) -> void:
	for i in _shades.size():
		var late := float(i % 16) / 16.0
		var turn := floori(t * TURNS + late)
		if turn == _turns[i]:
			continue
		_turns[i] = turn
		var p := _places[i]
		var u := fposmod(p.own + float(run_at.call((float(turn) - late) / TURNS)) / (STRAY * 2.0), 1.0)
		var shade := _shades[i]
		shade.transform = _ribbon.bent(Transform3D(Basis.IDENTITY, Vector3(p.at.x, (p.at.y + _floor) * 0.5,
			p.at.z + (u * 2.0 - 1.0) * STRAY)))
		shade.modulate = Color(1.0, 1.0, 1.0, _high * smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.84, 1.0, u)))
