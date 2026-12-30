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
## A SKY MAY BECOME ANOTHER over its show (`later`, [constant LATER]): a dawn, a storm coming, a nightfall - the colors and
## numbers that are different by then, and from when to when they change, in shares of the show ([SkyLook]). It may change more
## than once (`later` a list, in order) and a change may go back to how it was (`back`, from when to when): a world swapped
## round a place for a moment.
##
## Test: tests/world/sky_field_unit.gd.

## Which of its numbers are lengths ([TrueLengths]).
const LENGTHS := ["sight"]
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
	"aurora_foot": ["#45ff9a", "the aurora's foot, the bright lower edge of each curtain: a real one's oxygen green"],
	"aurora_crown": ["#ff3d6e", "the aurora's crown, high in each curtain where it fades: a real one's red"],
}
## A sky's numbers: `[least, most, default, what]` each.
const NUMBERS := {
	"sun_height": [2.0, 88.0, 35.0, "how high the sun or the moon stands (degrees over the horizon): low, the shadows are long"],
	"sun_turn": [-180.0, 180.0, 40.0, "which way round it stands (degrees)"],
	"sun_size": [0.0, 8.0, 1.2, "how wide its disc is (degrees; 0: none to be seen)"],
	"light": [0.0, 4.0, 1.6,
		"how strong its light is: 0.2 a moon, 1.2 to 1.6 a sunny day; past it pale ground and white walls burn out"],
	"fill_light": [0.0, 2.0, 0.6, "how strong the light in the shade is: 0.2 a night, 0.6 a day, 1 an overcast one"],
	"glow_reach": [0.0, 1.0, 0.4, "how far the glow round the sun spreads"],
	"haze": [0.0, 1.0, 0.35, "how high the horizon's color climbs the sky"],
	"sight": [400.0, 60000.0, 5000.0,
		"how far one sees before the land is lost in the haze (m): 1500 a misty morning, 5000 a clear day, 12000 mountain air, 40000 the clearest night"],
	"clouds": [0.0, 1.0, 0.35, "how much of the sky its high clouds cover"],
	"cloud_size": [0.1, 4.0, 1.0, "how large they are"],
	"cloud_soft": [0.0, 1.0, 0.5, "how soft their edges are: 0 heaped, 1 thin veils"],
	"cloud_drift": [0.0, 1.0, 0.15, "how fast they drift"],
	"cloud_shadow": [0.0, 1.0, 0.0,
		"how dark the shadows are that its clouds draw over the land as they drift: 0 none, 0.75 heaped clouds on a bright day"],
	"stars": [0.0, 1.0, 0.0, "how many stars show"],
	"aurora": [0.0, 1.0, 0.0,
		"how bright the slow curtains of light hung high in it are, `aurora_foot` below and `aurora_crown` above: 0 none, 0.4 a faint drape, 1 a full display"],
	"banks": [0.0, 1.0, 0.0,
		"how high far banks of cloud heap along the horizon, lit from over them by the aurora and the glow, the aurora's feet sinking into them: 0 none, 0.6 a wall of them far off"],
	"under": [0.0, 1.0, 0.0,
		"how much sky there is below as well: 0 a sky over land; 1 for what hangs or floats with no ground under it, blue and clouds beneath it too"],
	"space": [0.0, 1.0, 0.0,
		"how much it is open space and no sky: 0 a sky over land; 1 the dark of `top` every way one looks, stars underfoot too, no horizon and no haze, a far cloud of `glow` across it"],
	"bloom": [0.0, 1.0, 0.25, "how much what shines bleeds into what is round it: 0.1 by day, 1 a neon night"],
}

## What of a sky may be another by the end: every color, and these numbers (its clouds keep their size and how they drift, or they
## would jump).
const LATER := ["sun_height", "sun_turn", "light", "fill_light", "glow_reach", "haze", "sight", "clouds", "cloud_soft",
	"cloud_shadow", "stars", "aurora", "banks", "bloom"]
## The least share of a show a change takes: none to the eye, so one that begins and ends where a shot does is there with its
## first picture.
const AT_ONCE := 1e-6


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
	var changes: Array = []
	for l: Variant in changes_in(d.get("later")):
		var later := {}
		for k: String in COLORS:
			if (l as Dictionary).get(k) is String and Color.html_is_valid(String(l[k])):
				later[k] = String(l[k])
		for k: String in LATER:
			if (l as Dictionary).get(k) is float or (l as Dictionary).get(k) is int:
				later[k] = clampf(float(l[k]), float((NUMBERS[k] as Array)[0]), float((NUMBERS[k] as Array)[1]))
		if later.is_empty():
			continue
		var over := Layouts._v2(l, "over", Vector2(0.0, 1.0)).clamp(Vector2.ZERO, Vector2.ONE)
		later["over"] = [over.x, maxf(over.y, over.x + AT_ONCE)]
		if (l as Dictionary).has("back"):
			var back := Layouts._v2(l, "back", Vector2(1.0, 1.0)).clamp(Vector2.ZERO, Vector2.ONE)
			back.x = maxf(back.x, float(later["over"][1]))
			later["back"] = [back.x, maxf(back.y, back.x + AT_ONCE)]
		changes.append(later)
	if not changes.is_empty():
		out["later"] = changes
	return out


## The changes a sky's `later` as written holds, in order: one written as a record is a list of one.
static func changes_in(later: Variant) -> Array:
	if later is Dictionary:
		return [later]
	if later is Array:
		return (later as Array).filter(func(l: Variant) -> bool: return l is Dictionary)
	return []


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
		var later: Variant = d.get("later")
		d.erase("later")
		_wrong(d, NUMBERS.keys(), "seen.sky", out)
		if later is Dictionary or later is Array:
			for l: Variant in changes_in(later):
				var c := (l as Dictionary).duplicate()
				for k: String in ["over", "back"]:
					var span: Variant = c.get(k, [0.0, 1.0])
					c.erase(k)
					if not (span is Array and (span as Array).size() == 2 and float(span[0]) <= float(span[1])):
						out.append("seen.sky.later.%s: [from, to], shares of the show, 0 to 1" % k)
				_wrong(c, LATER, "seen.sky.later", out)
		elif later != null:
			out.append("seen.sky.later: what of it is different by then ({over: [from, to], back?: [from, to], horizon, ...}), or a list of such changes in order")
	elif sky != null:
		out.append("seen.sky: a sky's key, or a sky ({top, horizon, sun_height, ...})")
	return out


## What of [param d] is no color and none of [param numbers], a line each into [param out].
static func _wrong(d: Dictionary, numbers: Array, where: String, out: PackedStringArray) -> void:
	for k: Variant in d:
		if COLORS.has(k):
			if not (d[k] is String and Color.html_is_valid(String(d[k]))):
				out.append("%s.%s: a color, \"#rrggbb\"" % [where, k])
		elif numbers.has(k):
			if not (d[k] is float or d[k] is int):
				out.append("%s.%s: a number" % [where, k])
		else:
			out.append("%s: \"%s\" is not what it is told (%s)"
				% [where, k, ", ".join(PackedStringArray(COLORS.keys() + numbers))])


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
	_tune(out, dials)
	if out.has("later"):
		var changes: Array = []
		for l: Variant in changes_in(out["later"]):
			var c := (l as Dictionary).duplicate()
			_tune(c, dials)
			changes.append(c)
		out["later"] = changes
	return out


static func _tune(out: Dictionary, dials: Dictionary) -> void:
	for pair: Array in [["light", "brightness"], ["fill_light", "brightness"], ["clouds", "clouds"], ["bloom", "bloom"]]:
		var f: Array = NUMBERS[pair[0]]
		if out.has(pair[0]):
			out[pair[0]] = clampf(float(out[pair[0]]) * float(dials.get(pair[1], 1.0)), float(f[0]), float(f[1]))
	if out.has("aurora"):
		out["aurora"] = clampf(float(out["aurora"]) + float(dials.get("aurora", 0.0)), 0.0, 1.0)
	if out.has("sight"):
		out["sight"] = clampf(float(out["sight"]) / maxf(float(dials.get("haze", 1.0)), 0.05), 400.0, float(NUMBERS["sight"][1]))
	if out.has("sun_turn"):
		out["sun_turn"] = wrapf(float(out["sun_turn"]) + float(dials.get("turn", 0.0)), -180.0, 180.0)


## What a sky is told, a line a name, for whoever writes one.
static func told_fields() -> Dictionary:
	return {"colors": COLORS.keys().map(func(k: String) -> Dictionary: return {"name": k, "what": (COLORS[k] as Array)[1]}),
		"numbers": NUMBERS.keys().map(func(k: String) -> Dictionary:
			var f: Array = NUMBERS[k]
			return {"name": k, "least": f[0], "most": f[1], "default": f[2], "what": f[3]}),
		"later": LATER}
