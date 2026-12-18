class_name SkyField

## SkyField - a distribution of the sky a place stands under: its colors from overhead to the horizon, the sun or the moon in it,
## its clouds and stars, and what it does to the place - the light it throws, the light it fills the shade with, and how far one
## sees before everything is lost in its haze. A sky is a few numbers ([constant NUMBERS], [constant COLORS]), never a picture:
## [SkyPart] draws it behind the world from every side, and dresses the world in its light.
##
## Each is a file of `data/draws/` named `sky_*` ([Draws]) whose one tier, `sky`, gives a sky, its numbers rolls; an episode is
## under the one its `distributions.json` names (`seen.sky`: a file's key, or a sky written for it), and under none - the dark its
## format is seen in - where it names none ([method sky_of]).
##
## Test: tests/world/sky_field_unit.gd.

const PREFIX := "sky_"
## A sky's colors: `[default, what]` each.
const COLORS := {
	"top": ["#2f6fb8", "the sky overhead"],
	"horizon": ["#c9dcea", "the sky at the horizon, and the haze the far land fades into"],
	"sun": ["#fff1d8", "the sun's or the moon's light"],
	"glow": ["#ffe2b0", "the glow round the sun, spread along the horizon under it"],
	"fill": ["#8fb0d8", "the light the shade is filled with, from the whole sky"],
	"cloud": ["#ffffff", "the clouds where the light falls on them"],
	"cloud_shade": ["#8c9ab0", "the clouds where it does not"],
}
## A sky's numbers: `[least, most, default, what]` each.
const NUMBERS := {
	"sun_height": [2.0, 88.0, 35.0, "how high the sun or the moon stands (degrees over the horizon): low, the shadows are long"],
	"sun_turn": [-180.0, 180.0, 40.0, "which way round it stands (degrees)"],
	"sun_size": [0.0, 8.0, 1.2, "how wide its disc is (degrees; 0: none to be seen)"],
	"light": [0.0, 4.0, 1.6, "how strong its light is: 0.2 a moon, 1.6 a sunny day"],
	"fill_light": [0.0, 2.0, 0.6, "how strong the light in the shade is: 0.2 a night, 0.6 a day, 1 an overcast one"],
	"glow_reach": [0.0, 1.0, 0.4, "how far the glow round the sun spreads"],
	"haze": [0.0, 1.0, 0.35, "how high the horizon's color climbs the sky"],
	"sight": [400.0, 20000.0, 5000.0,
		"how far one sees before the land is lost in the haze (cm): 1500 a misty morning, 5000 a clear day, 12000 mountain air"],
	"clouds": [0.0, 1.0, 0.35, "how much of the sky its high clouds cover"],
	"cloud_size": [0.1, 4.0, 1.0, "how large they are"],
	"cloud_soft": [0.0, 1.0, 0.5, "how soft their edges are: 0 heaped, 1 thin veils"],
	"cloud_drift": [0.0, 1.0, 0.15, "how fast they drift"],
	"stars": [0.0, 1.0, 0.0, "how many stars show"],
	"bloom": [0.0, 1.0, 0.25, "how much what shines bleeds into what is round it: 0.1 by day, 1 a neon night"],
}


## A sky as written ([param raw]) made sure of: every color a color, every number in its range.
static func sanitize(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if raw is Dictionary else {}
	var out := {}
	for k: String in COLORS:
		out[k] = String(d[k]) if d.get(k) is String and Color.html_is_valid(String(d[k])) else String((COLORS[k] as Array)[0])
	for k: String in NUMBERS:
		var f: Array = NUMBERS[k]
		var v: Variant = d.get(k)
		out[k] = clampf(float(v), float(f[0]), float(f[1])) if v is float or v is int else float(f[2])
	return out


## How thick the haze of [param env] is to what draws its own (a share lost each meter, as an even fog's `fog_density`): 0 none.
static func thickness(env: Environment) -> float:
	if env == null or not env.fog_enabled:
		return 0.0
	return 1.6 / maxf(env.fog_depth_end, 0.1) if env.fog_mode == Environment.FOG_MODE_DEPTH else env.fog_density


## Every sky there is: its key and its label.
static func files() -> Dictionary:
	return AirField.files(PREFIX)


## What is wrong with `seen.sky` [param sky], a line each.
static func problems(sky: Variant) -> PackedStringArray:
	var out := PackedStringArray()
	if sky is String:
		if not files().has(sky):
			out.append("seen.sky: \"%s\" is no sky (%s)" % [sky, ", ".join(PackedStringArray(files().keys()))])
	elif sky is Dictionary:
		var why := Draws.why_not(sky, PackedStringArray(), "seen.sky")
		if not why.is_empty():
			out.append(why)
			return out
		var d: Dictionary = Draws.drawn(sky, Draws.rng("own sky", 0, "sky"))
		for k: Variant in d:
			if COLORS.has(k):
				if not (d[k] is String and Color.html_is_valid(String(d[k]))):
					out.append("seen.sky.%s: a color, \"#rrggbb\"" % k)
			elif NUMBERS.has(k):
				if not (d[k] is float or d[k] is int):
					out.append("seen.sky.%s: a number" % k)
			else:
				out.append("seen.sky: \"%s\" is not what a sky is told (%s)" % [k,
					", ".join(PackedStringArray(COLORS.keys() + NUMBERS.keys()))])
	elif sky != null:
		out.append("seen.sky: a sky's key, or a sky ({top, horizon, sun_height, ...})")
	return out


## Sky [param key] drawn with [param seed]; {} where there is none of it.
static func of(key: String, seed: int) -> Dictionary:
	if not files().has(key):
		return {}
	var row := Data.read("draws", key, Draws.SCHEMA)
	var got: Variant = Draws.drawn(row["gives"], Draws.rng(String(row["salt"]), seed, "sky"))
	return sanitize((got as Dictionary).get("sky")) if got is Dictionary else {}


## The sky an episode whose `distributions.json` is [param file] is under, drawn with its number [param seed]; {} for none.
static func sky_of(file: Variant, seed: int, notes := PackedStringArray()) -> Dictionary:
	var named: Variant = AirField._seen(file).get("sky")
	if named is String:
		if not files().has(named):
			notes.append("seen.sky: \"%s\" is no sky - none" % named)
		return of(String(named), seed)
	if named is Dictionary:
		return sanitize(Draws.drawn(named, Draws.rng("own sky", seed, "sky")))
	return {}


## Sky [param sky] as the Environment card's Sky element [param dials] tunes it ([constant Surroundings.SKYBOX_FIELDS]; {} as it
## is), with episode number [param seed]: another sky in its place, its light, haze and clouds so many times as much, turned.
static func tuned(sky: Dictionary, dials: Dictionary, seed: int) -> Dictionary:
	if dials.is_empty():
		return sky
	var key := String(dials.get("sky", ""))
	var out := (of(key, seed) if files().has(key) else sky).duplicate()
	if out.is_empty():
		return {}
	for pair: Array in [["light", "brightness"], ["fill_light", "brightness"], ["clouds", "clouds"], ["bloom", "bloom"]]:
		var f: Array = NUMBERS[pair[0]]
		out[pair[0]] = clampf(float(out[pair[0]]) * float(dials.get(pair[1], 1.0)), float(f[0]), float(f[1]))
	out["sight"] = clampf(float(out["sight"]) / maxf(float(dials.get("haze", 1.0)), 0.05), 400.0, 20000.0)
	out["sun_turn"] = wrapf(float(out["sun_turn"]) + float(dials.get("turn", 0.0)), -180.0, 180.0)
	return out


## The way to the sun of sky [param sky] (a unit vector).
static func toward_sun(sky: Dictionary) -> Vector3:
	var up := deg_to_rad(float(sky["sun_height"]))
	var round := deg_to_rad(float(sky["sun_turn"]))
	return Vector3(sin(round) * cos(up), sin(up), cos(round) * cos(up))


## What a sky is told, a line a name, for whoever writes one.
static func told_fields() -> Dictionary:
	return {"colors": COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": (COLORS[k] as Array)[1]}),
		"numbers": NUMBERS.keys().map(func(k: String) -> Dictionary:
			var f: Array = NUMBERS[k]
			return {"name": k, "least": f[0], "most": f[1], "default": f[2], "what": f[3]})}
