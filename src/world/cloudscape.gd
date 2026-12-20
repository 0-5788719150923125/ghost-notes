extends RefCounted
class_name Cloudscape

## Cloudscape - a whole sky of cloud at one scale, as an Environment card's Cloudscape says ([constant
## Surroundings.CLOUDSCAPE_FIELDS]) and the kind it names (a file of data/cloudscapes/, [constant SCHEMA], its lengths in true
## kilometers): where clouds stand, how high each piles and how it billows are worked out of noise at every place of the sky by
## `cloudscape.gdshader`, out to the horizon. Any number may hang over one place, each at a scale of its own - heaps low and near,
## towers kilometers up behind them, ice over all - drawn the highest first. A new kind of sky is a file, never code.
##
## [Cumulus] is the other way of making clouds: a few heaped one by one over a place, to fly among. These are the sky's.
##
## Pure but for its noise ([method noise]: seconds of work, made once on whatever thread asks). Drawn by [CloudscapePart].
##
## Test: tests/world/cloudscape_unit.gd.

const SHADER := preload("res://shaders/cloudscape.gdshader")
const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is called."},
	"blurb": {"type": "text", "default": "", "blurb": "What it looks like."},
	"size": {"type": "number", "min": 0.05, "max": 60.0, "required": true, "blurb": "About how far apart its clouds stand (km)."},
	"height": {"type": "number", "min": 0.02, "max": 20.0, "required": true,
		"blurb": "How high over the ground their bases are (km)."},
	"tall": {"type": "number", "min": 0.02, "max": 20.0, "required": true,
		"blurb": "How high the tallest piles over its base (km)."},
	"cover": {"type": "fraction", "required": true, "blurb": "How much of the sky they cover."},
	"tower": {"type": "fraction", "default": 0.4,
		"blurb": "How unalike they are in height: 0 all as tall, 1 a few far over the rest."},
	"taper": {"type": "number", "min": 0.3, "max": 8.0, "default": 2.0,
		"blurb": "How late a cloud narrows as it rises: 1 a cone, 4 a block."},
	"edge": {"type": "fraction", "default": 0.35, "blurb": "Where a cloud begins: higher, less of it."},
	"sharp": {"type": "number", "min": 0.2, "max": 12.0, "default": 3.4, "blurb": "How hard its edge is: 0.7 a veil, 4 cut out."},
	"octaves": {"type": "vec3", "default": [0.55, 0.3, 0.15],
		"blurb": "How much of each of three scales of billow it shows, the coarsest first."},
	"grain": {"type": "number", "min": 0.3, "max": 12.0, "default": 2.5,
		"blurb": "How many of the coarsest billows there are across a cloud's size."},
	"stretch": {"type": "number", "min": 0.2, "max": 12.0, "default": 1.0,
		"blurb": "How many times longer they are down the wind than across it."},
	"thin": {"type": "number", "min": 0.01, "max": 4.0, "default": 1.0,
		"blurb": "How solid it is beside cloud of water: ice 0.05 to 0.1."},
	"sees": {"type": "number", "min": 2.0, "max": 400.0, "default": 60.0, "blurb": "How far off they are lost in the air (km)."}}}
const SHAPE := "towers"
## The most drawn over one place: each is worked through at every pixel of the sky.
const MOST := 4
## Its noise: pixels to a side, and how many billows across that.
const PX := 96
const CELLS := 5.0

## The map of where clouds gather: pixels to a side, and how many gatherings across it (the shader's ACROSS).
const MAP := 1024
const ACROSS := 24.0

static var _noise: ImageTexture3D = null
static var _map: ImageTexture = null


## The kind of sky [param values] name (`shape`); the default one where it names none there is.
static func shape_of(values: Dictionary) -> Dictionary:
	var key := String(values.get("shape", SHAPE))
	return Data.read("cloudscapes", key if Data.keys("cloudscapes").has(key) else SHAPE)


## What an episode may say of its skies (`seen.skies`, a list of them), each a Cloudscape's properties.
const SAID: PackedStringArray = ["shape", "scale", "cover", "height", "density", "billow", "bright", "drift", "turn"]


## The skies [param raw] (`seen.skies`) as elements of an Environment, numbered from [param seed]; [] where it says none that
## read.
static func said(raw: Variant, seed := 0) -> Array:
	var out: Array = []
	if not (raw is Array) or not problems(raw).is_empty():
		return out
	for k in mini((raw as Array).size(), MOST):
		var el: Dictionary = ((raw as Array)[k] as Dictionary).duplicate()
		el["kind"] = "cloudscape"
		el["seed"] = absi(hash([seed, "a sky", k])) % 1000000
		out.append(Surroundings.element(el))
	return out


## What is wrong with `seen.skies` [param raw], a line each.
static func problems(raw: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if raw == null:
		return out
	if not (raw is Array):
		out.append("seen.skies: a list, each {%s}" % ", ".join(SAID))
		return out
	if (raw as Array).size() > MOST:
		out.append("seen.skies: %d of them, %d at the most" % [(raw as Array).size(), MOST])
	for k in (raw as Array).size():
		var one: Variant = (raw as Array)[k]
		if not (one is Dictionary):
			out.append("seen.skies[%d]: {%s}" % [k, ", ".join(SAID)])
			continue
		for key: Variant in one:
			if not SAID.has(String(key)):
				out.append("seen.skies[%d]: \"%s\" is not what a sky is told (%s)" % [k, key, ", ".join(SAID)])
			elif String(key) == "shape":
				if not Data.keys("cloudscapes").has(String(one[key])):
					out.append("seen.skies[%d].shape: one of %s" % [k, ", ".join(Data.keys("cloudscapes"))])
			elif not typeof(one[key]) in [TYPE_INT, TYPE_FLOAT]:
				out.append("seen.skies[%d].%s: a number" % [k, key])
	return out


## The kinds of sky there are, as an agent is told: `[{key, what}]`, and what each may be told: `[{name, what}]`.
static func told() -> Array:
	var out: Array = []
	for key: String in Data.keys("cloudscapes"):
		var row := Data.read("cloudscapes", key)
		out.append({"key": key, "what": "%s About %s km across, %s km up, %s km tall."
			% [row["blurb"], row["size"], row["height"],
			row["tall"]]})
	return out


static func told_fields() -> Array:
	var out: Array = []
	for k in SAID:
		if k != "shape":
			var f: Dictionary = Surroundings.CLOUDSCAPE_FIELDS[k]
			out.append({"name": k, "what": String(f["blurb"])})
	return out


## One sky of cloud as it stands: what its kind and its dials come to, its lengths in kilometers, its `drift` in kilometers a
## second.
class Hung:
	var kind := {}
	var seed := 0
	var size := 1.0
	var tall := 1.0
	var height := 1.0
	var sees := 60.0
	var cover := 0.4
	var solid := 1.0
	var billow := 1.0
	var bright := 1.0
	var drift := Vector2.ZERO
	var turn := 0.0


## The Cloudscapes of block [param spec] in use, the highest first, [constant MOST] at the most.
static func of(spec: Dictionary) -> Array[Hung]:
	var out: Array[Hung] = []
	for el: Dictionary in Surroundings.in_use(spec, "light"):
		if String(el["kind"]) != "cloudscape" or out.size() >= MOST:
			continue
		out.append(stands(Surroundings.values_of(el), int(el["seed"])))
	out.sort_custom(func(a: Hung, b: Hung) -> bool: return a.height > b.height)
	return out


## Values [param v] on number [param seed] as they stand ([method of]).
static func stands(v: Dictionary, seed: int) -> Hung:
	var s := Hung.new()
	s.kind = shape_of(v)
	s.seed = seed
	var scale := float(v.get("scale", 1.0))
	s.size = float(s.kind["size"]) * scale
	s.tall = float(s.kind["tall"]) * scale
	s.height = float(s.kind["height"]) * float(v.get("height", 1.0))
	s.sees = float(s.kind["sees"]) * maxf(1.0, sqrt(scale))
	s.cover = clampf(float(s.kind["cover"]) * float(v.get("cover", 1.0)), 0.0, 1.0)
	s.solid = float(v.get("density", 1.0))
	s.billow = float(v.get("billow", 1.0))
	s.bright = float(v.get("bright", 1.0))
	s.turn = deg_to_rad(float(v.get("turn", 0.0)))
	s.drift = Vector2.from_angle(s.turn) * float(v.get("drift", 0.0)) * 0.001
	return s


## What the shader is told of [param sky], [param km] kilometers of it to a meter of its place's model.
static func tell(mat: ShaderMaterial, sky: Hung, km: float) -> void:
	for k: String in ["size", "height", "tall", "sees", "cover", "solid", "billow", "bright"]:
		mat.set_shader_parameter(k, sky.get(k))
	for k: String in ["tower", "taper", "edge", "sharp", "grain", "stretch", "thin"]:
		mat.set_shader_parameter(k, float(sky.kind[k]))
	var a: Array = sky.kind["octaves"]
	mat.set_shader_parameter("octaves", Vector3(float(a[0]), float(a[1]), float(a[2])))
	mat.set_shader_parameter("km", km)
	mat.set_shader_parameter("way", Vector2.from_angle(sky.turn))
	var r := RandomNumberGenerator.new()
	r.seed = sky.seed
	mat.set_shader_parameter("from", Vector2(r.randf_range(-400.0, 400.0), r.randf_range(-400.0, 400.0)))


## The sky [param look] it hangs in, into [param mat]: where its light comes from, and its colors.
static func light(mat: ShaderMaterial, look: SkyLook) -> void:
	mat.set_shader_parameter("to_sun", look.toward_sun())
	for k: String in ["sun", "glow", "cloud", "cloud_shade", "top", "horizon"]:
		mat.set_shader_parameter(k, look.get(k))
	mat.set_shader_parameter("light", look.light)


## Billows: rounded cells heaped at three scales, the same on every side so that it goes on without a seam. Made once.
static func noise() -> ImageTexture3D:
	if _noise == null:
		_noise = made()
	return _noise


static func is_made() -> bool:
	return _noise != null and _map != null


## Where clouds gather: a wide field of places, the same on every side. Made once.
static func gather() -> ImageTexture:
	if _map == null:
		_map = ImageTexture.create_from_image(gathered())
	return _map


## ...made by the thread that asks.
static func gathered() -> Image:
	var f := FastNoiseLite.new()
	f.seed = 911
	f.noise_type = FastNoiseLite.TYPE_VALUE
	f.fractal_type = FastNoiseLite.FRACTAL_FBM
	f.fractal_octaves = 3
	f.fractal_gain = 0.44
	f.fractal_lacunarity = 2.25
	f.frequency = ACROSS / float(MAP)
	f.domain_warp_enabled = true
	f.domain_warp_amplitude = float(MAP) / ACROSS * 0.35
	f.domain_warp_frequency = ACROSS * 1.7 / float(MAP)
	return f.get_seamless_image(MAP, MAP, false, false, 0.12, true)


## ...made by the thread that asks.
static func made() -> ImageTexture3D:
	var all := slices()
	var tex := ImageTexture3D.new()
	tex.create(all[0].get_format(), PX, PX, PX, false, all)
	return tex


## Its pictures, one behind another.
static func slices() -> Array[Image]:
	var f := FastNoiseLite.new()
	f.seed = 4127
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	f.fractal_type = FastNoiseLite.FRACTAL_FBM
	f.fractal_octaves = 2
	f.frequency = CELLS / float(PX)
	return f.get_seamless_image_3d(PX, PX, PX, true, 0.15, true)


## What a worker made of both, kept ([method made], [method gathered]).
static func take(tex: ImageTexture3D, map: Image) -> void:
	_noise = tex
	_map = ImageTexture.create_from_image(map)
