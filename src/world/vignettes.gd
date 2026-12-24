extends RefCounted
class_name Vignettes

## Vignettes - small scenes set apart in a world (`world.vignettes`, [constant SCHEMA]): a few of the set's things laid at a
## place, seen only between two moments of the show and rising out of the ground as it comes and going back down as it goes, snow
## falling over them where it says
## - a glimpse of somewhere else at the end of a street, a scene inside the scene. Each stands on the world and moves with it.
## What stands round it gives way while it is seen (`clears`), so it may stand inside a place; a storm may fill the air far round
## it (`storm`) while the sky is swapped for another ([SkyField] `later` with `back`). Its things may lean (`tilt`), lights of its
## own come up with it (`lights`), and strings of lights hang from one place to many (`strings`: a tree's crown to the roofs).
##
## Use: [method of] once the file is read (its lengths the model's, [TrueLengths]); [method seen] at any moment for how much of
## one shows. Drawn by [VignettesDrawn], under what a [DistributedPart] stands. Pure.
##
## Test: tests/world/vignettes_unit.gd.

## The most vignettes in a world, and things in one.
const MOST := 8
const MOST_THINGS := 96
## The most bulbs a vignette's strings hold in all.
const MOST_BULBS := 6000
const THING := {"type": "record", "fields": {
	"thing": {"type": "key", "default": "", "blurb": "The thing of the set it is (`member_31`...)."},
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "Where the middle of its foot stands, [x, y, z] from the vignette's own place, turned with it (m)."},
	"size": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How large it is drawn, [width, height, depth] (m): the thing stretched to it. None: as it was made."},
	"turn": {"type": "number", "min": -360.0, "max": 360.0, "default": 0.0,
		"blurb": "How far it is turned about the vertical (degrees)."},
	"tilt": {"type": "number", "min": -45.0, "max": 45.0, "default": 0.0,
		"blurb": "How far it leans, about its own width (degrees): a crooked house."}}}
## Strings of lights hung from one place to others, each sagging between its ends, its bulbs lit from the first place on as it
## comes.
const STRING := {"type": "record", "fields": {
	"from": {"type": "list", "length": true, "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "Where every string of it is hung from, [x, y, z] from the vignette's place (m): a tree's crown."},
	"to": {"type": "list", "of": {"type": "list", "length": true, "of": {"type": "number"}}, "default": [],
		"blurb": "Where each string ends, [x, y, z] each (m): the roofs round it."},
	"sag": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How far each sags below the straight line at its middle (m)."},
	"every": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How far apart its bulbs hang (m)."},
	"bulb": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0, "blurb": "How large a bulb is (m)."},
	"colors": {"type": "list", "of": {"type": "color"}, "default": ["#ff3b30", "#ffd23b", "#38e070", "#3ba8ff"],
		"blurb": "The bulbs' colors, in turn along each string."}}}
const SNOW := {"type": "record", "fields": {
	"amount": {"type": "fraction", "default": 0.0, "blurb": "How thickly snow falls over it: 0 none, 1 a blizzard."},
	"wide": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How wide the fall is round its middle (m)."},
	"high": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How high over its foot the snow begins to fall (m)."},
	"flake": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How large a flake is drawn (m): larger than true where it is seen from far off."}}}
## A light that comes with it: a [LitRow] row, its place and the place it is aimed at from the vignette's middle (m).
const LIGHT := {"type": "record", "fields": {
	"kind": {"type": "choice", "options": ["spot", "directional", "omni"], "default": "directional"},
	"color": {"type": "color", "default": "#ffffff"}, "energy": {"type": "number", "min": 0.0, "max": 16.0, "default": 1.0},
	"at": {"type": "vec3", "default": [0.0, 0.0, 0.0]}, "aim": {"type": "vec3", "default": [0.0, 0.0, -100.0]},
	"rotation": {"type": "vec3", "default": [0.0, 0.0, 0.0],
		"blurb": "A directional one's turn (degrees): [90, 0, 0] shines up."},
	"range": {"type": "number", "min": 0.0, "max": 1.0e9, "default": 400.0}, "angle": {"type": "degrees", "default": 38.0}}}

const VIGNETTE := {"type": "record", "fields": {
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "required": true,
		"blurb": "Where the middle of its ground stands, [x, y, z] (m)."},
	"turn": {"type": "number", "min": -360.0, "max": 360.0, "default": 0.0,
		"blurb": "How far the whole of it is turned about the vertical (degrees)."},
	"from": {"type": "fraction", "required": true, "blurb": "How far into the show it is wholly there, 0 to 1."},
	"until": {"type": "fraction", "required": true, "blurb": "How far into the show it begins to go, 0 to 1."},
	"fade": {"type": "seconds", "min": 0.0, "max": 30.0, "default": 2.0,
		"blurb": "How long it takes to come before `from` and to go after `until` (s)."},
	"things": {"type": "list", "of": THING, "default": [], "blurb": "What it is made of, each one of the set's things."},
	"clears": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How far round its middle what stands gives way while it is seen, sinking into its foot as it comes and rising as it goes (m). None: nothing does."},
	"snow": SNOW,
	"storm": SNOW,
	"strings": {"type": "list", "of": STRING, "default": [],
		"blurb": "Strings of lights hung over it, each from one place down to others, lit from the top as it comes."},
	"lights": {"type": "list", "of": LIGHT, "default": [],
		"blurb": "Lights that come on with it and go out as it goes, each where it says from its middle (m): a directional one lights all the world from its way, as a light beyond it would."}}}
const SCHEMA := {"type": "list", "of": VIGNETTE, "default": [],
	"blurb": "Small scenes set apart in the world, each seen for a while ([Vignettes]). None: there are none."}


## One vignette as read: its lengths in meters of the place's model.
class Vignette:
	extends RefCounted
	var at := Vector3.ZERO
	var turn := 0.0
	var from := 0.0
	var until := 0.0
	var fade := 2.0
	## Each `{thing: String, at: Vector3, size: Vector3, turn: float}`.
	var things: Array[Dictionary] = []
	## Its lights as [LitRow] rows, their places and reach the model's.
	var lights: Array[Dictionary] = []
	## `{amount, wide, high, flake}`: no snow where `amount` is 0. The storm is a second, wide fall round it.
	var snow := {}
	var storm := {}
	## How far round its middle what stands gives way while it is seen (m).
	var clears := 0.0
	## Its strings of lights, their bulbs where they hang ([method bulbs_of]): `{at: PackedVector3Array, along: PackedFloat32Array
	## (0 at the place they hang from, 1 at the far end), colors: PackedColorArray, bulb: float}`, the model's lengths; {} none.
	var bulbs := {}

	## Where the middle of its ground stands and how it is turned, in what stands.
	func place() -> Transform3D:
		return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)


## The vignettes [param said] (`world.vignettes` as read, its lengths the model's centimeters), [constant MOST] at the most.
static func of(said: Variant) -> Array[Vignette]:
	var out: Array[Vignette] = []
	if not said is Array:
		return out
	for d: Variant in (said as Array).slice(0, MOST):
		if not d is Dictionary or not (d as Dictionary).get("at") is Array or ((d as Dictionary)["at"] as Array).size() != 3:
			continue
		var r: Dictionary = Schema.filled(d, VIGNETTE)
		var v := Vignette.new()
		v.at = _vec3(r["at"]) * 0.01
		v.turn = float(r["turn"])
		v.from = float(r["from"])
		v.until = maxf(float(r["until"]), v.from)
		v.fade = float(r["fade"])
		for t: Variant in (r.get("things", []) as Array).slice(0, MOST_THINGS):
			var th: Dictionary = Schema.filled(t if t is Dictionary else {}, THING)
			if not String(th["thing"]).is_empty():
				v.things.append({"thing": String(th["thing"]), "at": _vec3(th["at"]) * 0.01, "size": _vec3(th["size"]) * 0.01,
					"turn": float(th["turn"]), "tilt": float(th["tilt"])})
		v.bulbs = bulbs_of(r.get("strings", []))
		v.snow = _snow(r.get("snow"))
		v.storm = _snow(r.get("storm"))
		v.clears = float(r["clears"]) * 0.01
		for l: Variant in (r.get("lights", []) as Array).slice(0, MOST_THINGS):
			if not l is Dictionary:
				continue
			var row: Dictionary = Schema.filled(l, LIGHT)
			for k: String in ["at", "aim"]:
				if row.get(k) is Array and (row[k] as Array).size() == 3:
					row[k] = [float(row[k][0]) * 0.01, float(row[k][1]) * 0.01, float(row[k][2]) * 0.01]
			if row.has("range"):
				row["range"] = float(row["range"]) * 0.01
			v.lights.append(row)
		out.append(v)
	return out


## How much of [param v] shows at show time [param t] of a show [param length] seconds long: 0 before it comes and after it has
## gone, 1 between `from` and `until`, eased between.
static func seen(v: Vignette, t: float, length: float) -> float:
	var come := v.from * length
	var go := v.until * length
	if v.fade <= 0.0:
		return 1.0 if t >= come and t <= go else 0.0
	var k := minf(clampf((t - (come - v.fade)) / v.fade, 0.0, 1.0), clampf(1.0 - (t - go) / v.fade, 0.0, 1.0))
	return k * k * (3.0 - 2.0 * k)


## What is wrong with the vignettes [param said] beside their shape, a line each: one that goes before it is wholly there.
static func problems(said: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not said is Array:
		return out
	for i in (said as Array).size():
		var d: Variant = (said as Array)[i]
		if d is Dictionary and float((d as Dictionary).get("until", 1.0)) < float((d as Dictionary).get("from", 0.0)):
			out.append("%s[%d]: `until` is before `from`" % [at, i])
	return out


## The bulbs of strings [param said] (as written, the lengths meters): each string from its `from` to each of its `to`, sagging
## `sag` at its middle (a parabola), a bulb every `every` along it, colored in turn; [constant MOST_BULBS] at the most. {} for
## none.
static func bulbs_of(said: Variant) -> Dictionary:
	var at := PackedVector3Array()
	var along := PackedFloat32Array()
	var colors := PackedColorArray()
	var size := 0.0
	if not said is Array:
		return {}
	for raw: Variant in said:
		var st: Dictionary = Schema.filled(raw if raw is Dictionary else {}, STRING)
		var from := _vec3(st["from"]) * 0.01
		var sag := float(st["sag"]) * 0.01
		var every := maxf(float(st["every"]) * 0.01, 1e-4)
		size = maxf(size, float(st["bulb"]) * 0.01)
		var hues := PackedColorArray()
		for c: Variant in st["colors"]:
			hues.append(Color.html(String(c)) if Color.html_is_valid(String(c)) else Color.WHITE)
		if hues.is_empty():
			hues.append(Color.WHITE)
		for end: Variant in st["to"]:
			if not end is Array or (end as Array).size() != 3:
				continue
			var to := _vec3(end) * 0.01
			var n := maxi(int(ceil(from.distance_to(to) / every)), 1)
			for j in n + 1:
				if at.size() >= MOST_BULBS:
					break
				var u := float(j) / float(n)
				at.append(from.lerp(to, u) - Vector3.UP * sag * 4.0 * u * (1.0 - u))
				along.append(u)
				colors.append(hues[j % hues.size()])
	if at.is_empty():
		return {}
	return {"at": at, "along": along, "colors": colors, "bulb": size}


# A fall of snow as written, its lengths the model's: {} for none.
static func _snow(said: Variant) -> Dictionary:
	var s: Dictionary = Schema.filled(said if said is Dictionary else {}, SNOW)
	if float(s["amount"]) <= 0.0:
		return {}
	return {"amount": float(s["amount"]), "wide": float(s["wide"]) * 0.01, "high": float(s["high"]) * 0.01,
		"flake": float(s["flake"]) * 0.01}


static func _vec3(v: Variant) -> Vector3:
	var a: Array = v if v is Array else []
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO
