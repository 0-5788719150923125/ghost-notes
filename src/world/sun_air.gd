extends RefCounted
class_name SunAir

## SunAir - what the sun does in the air over a place: shafts of it coming through gaps in the clouds far off, and rainbows
## opposite it. Two things of the Environment card (`sun_rays`, `rainbow`), both where the sky of the moment has its sun
## ([SkyLook]): rays open from it and are seen looking its way, a bow stands round the point opposite it and is seen with the sun
## behind. So a rainbow is never turned to a camera: a pass that is to have one looks away from the sun, and the lower the sun the
## more of it stands. Lengths are the place's own, in true meters ([TrueLengths]).
##
## Light shafts (`shafts`) are a room's, through a window. Drawn by [SunAirPart].
##
## Test: tests/world/sun_air_unit.gd.

const SHADER := preload("res://shaders/sun_air.gdshader")
const RAYS := "sun_rays"
const BOW := "rainbow"
## How far apart the gaps the sun comes through are, and how far off a rainbow's rain falls, at their dials' 1 (km).
const GAPS_KM := 0.45
const RAIN_KM := 1.0
## How far out from the point opposite the sun a rainbow stands (degrees).
const BOW_OUT := 42.4

const RAY_FIELDS := {
	"strength": {"label": "Strength", "blurb": "How bright the rays are.", "type": "fraction", "default": 0.5,
		"roll": [0.35, 0.65, 0.01]},
	"wide": {"label": "Width", "blurb": "How wide each is, times about 450 m: 0.2 a fan of thin ones, 3 a few great ones.",
		"type": "times", "min": 0.05, "max": 8.0, "default": 1.0, "roll": [0.6, 1.6]},
	"gaps": {"label": "Gaps", "blurb": "How much of the sun comes through the clouds: little, a few rays; all, a glow.",
		"type": "fraction", "default": 0.4, "roll": [0.3, 0.55, 0.01]},
	"solids": {"label": "Cut by what stands",
		"blurb": "How much what stands before the sun cuts rays of its own: a tower, a ridge, a thing in the air.",
		"type": "fraction", "default": 0.6},
	"around": {"label": "From every side",
		"blurb": "How much they show looking down or away from the sun too: 0 only toward it, as in air; 0.3 to 0.6 in deep water or thick dust, which throw light every way.",
		"type": "fraction", "default": 0.0},
}
const BOW_FIELDS := {
	"strength": {"label": "Strength", "blurb": "How bright the rainbow is.", "type": "fraction", "default": 0.5,
		"roll": [0.35, 0.65, 0.01]},
	"second": {"label": "Second bow",
		"blurb": "How much of a second shows outside it, its colors the other way about: 0, one rainbow alone.",
		"type": "fraction", "default": 0.0},
	"wide": {"label": "Width", "blurb": "How wide its band of colors is, times a real one's.", "type": "times", "min": 0.3,
		"default": 1.0},
	"patchy": {"label": "In patches", "blurb": "How much of it is missing here and there, coming and going.", "type": "fraction",
		"default": 0.4, "roll": [0.2, 0.6, 0.01]},
	"rain": {"label": "How far off", "blurb": "How far off its rain falls, times 1 km: what is nearer stands before it, so past a town's far edge it comes down beyond the town.",
		"type": "times", "min": 0.05, "max": 10.0, "default": 2.0},
}


## The dials of kind [param kind] in use in block [param spec], {} with none.
static func dials_of(spec: Dictionary, kind: String) -> Dictionary:
	for el: Dictionary in Surroundings.in_use(spec, "light"):
		if String(el["kind"]) == kind:
			return Surroundings.values_of(el)
	return {}


## What an episode says of them ([param seen], its `seen`: `sun_rays` and `rainbow`, each its dials or {} for its own), as
## elements of an Environment by kind, numbered from [param seed]; {} where it says none that read.
static func said(seen: Variant, seed := 0) -> Dictionary:
	var out := {}
	if not (seen is Dictionary) or not problems(seen).is_empty():
		return out
	for kind: String in [RAYS, BOW]:
		if (seen as Dictionary).has(kind):
			var el: Dictionary = ((seen as Dictionary)[kind] as Dictionary).duplicate()
			el["kind"] = kind
			el["seed"] = absi(hash([seed, kind])) % 1000000
			out[kind] = Surroundings.values_of(Surroundings.element(el))
	return out


## How long a kilometer is in the model of what stands [param stood] (m).
static func km_of(stood: Dictionary) -> float:
	var scale := float(stood.get("scale", 0.0))
	return (scale if scale > 0.0 else 100.0) * 0.001


## The dials of [param kind] what stands [param stood] says for itself ([method said]), {} for none.
static func of_stood(stood: Dictionary, kind: String) -> Dictionary:
	return (stood.get("sun_air", {}) as Dictionary).get(kind, {})


## What is wrong with the `sun_rays` and `rainbow` of [param seen], a line each.
static func problems(seen: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if not (seen is Dictionary):
		return out
	for kind: String in [RAYS, BOW]:
		if not (seen as Dictionary).has(kind):
			continue
		var fields := RAY_FIELDS if kind == RAYS else BOW_FIELDS
		var one: Variant = (seen as Dictionary)[kind]
		if not (one is Dictionary):
			out.append("seen.%s: {%s}" % [kind, ", ".join(PackedStringArray(fields.keys()))])
			continue
		for key: Variant in one:
			if not fields.has(String(key)):
				out.append("seen.%s: \"%s\" is not what it is told (%s)"
					% [kind, key, ", ".join(PackedStringArray(fields.keys()))])
			elif not typeof(one[key]) in [TYPE_INT, TYPE_FLOAT]:
				out.append("seen.%s.%s: a number" % [kind, key])
	return out


## What each may be told, as an agent is: `[{name, what}]`, of kind [param kind].
static func told_fields(kind: String) -> Array:
	var out: Array = []
	var fields := RAY_FIELDS if kind == RAYS else BOW_FIELDS
	for k: String in fields:
		out.append({"name": k, "what": String((fields[k] as Dictionary)["blurb"])})
	return out


## What the shader is told of rays [param rays] and rainbow [param bow] ([method dials_of]), [param km] kilometers of the place
## to a meter of its model.
static func tell(mat: ShaderMaterial, rays: Dictionary, bow: Dictionary, km: float) -> void:
	mat.set_shader_parameter("km", km)
	mat.set_shader_parameter("rays", float(rays.get("strength", 0.0)) * 1.6)
	if not rays.is_empty():
		mat.set_shader_parameter("wide", float(rays["wide"]) * GAPS_KM)
		mat.set_shader_parameter("gaps", float(rays["gaps"]))
		mat.set_shader_parameter("solids", float(rays["solids"]))
		mat.set_shader_parameter("around", float(rays["around"]))
	mat.set_shader_parameter("bow", float(bow.get("strength", 0.0)))
	if not bow.is_empty():
		mat.set_shader_parameter("second", float(bow["second"]))
		mat.set_shader_parameter("bow_wide", float(bow["wide"]))
		mat.set_shader_parameter("patchy", float(bow["patchy"]))
		mat.set_shader_parameter("rain", float(bow["rain"]) * RAIN_KM)


## The sun of sky [param look], into [param mat].
static func light(mat: ShaderMaterial, look: SkyLook) -> void:
	mat.set_shader_parameter("to_sun", look.toward_sun())
	mat.set_shader_parameter("sun", look.sun)
	mat.set_shader_parameter("glow", look.glow)
	mat.set_shader_parameter("light", look.light)


## How high over the horizon the top of a rainbow stands under sky [param look] (degrees); 0 or less, none over the land.
static func bow_top(look: SkyLook) -> float:
	return BOW_OUT - rad_to_deg(look.sun_height)
