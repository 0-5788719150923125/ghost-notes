extends RefCounted
class_name LandKind

## LandKind - a kind of modeled land ([ModeledLand]), a row of `data/lands/` ([constant SCHEMA]): how big its board is, what may
## be written on it and how big each may be, its colors and its trees. It makes a land as written safe to build ([method
## sanitize]), is the map a figure is stood on ([method map_of], [method place_at]), and is told in words ([method told], [method
## takes]).
##
## A land is data: `ground` (one of [constant GROUNDS]), `hills`, `rivers`, `lakes`, `roads`, `woods`, `places`, `colors`,
## `materials`. It is in centimeters from the board's far left corner, x across to the right and z toward the viewer; on the table
## it is in meters, the board's middle at [member middle] and its bottom on the top.
##
## Pure. Test: tests/world/modeled_land_unit.gd.

## What the ground is: `land`, modeled country (flock, hills, resin water, woods), or `floor`, the inside of somewhere seen with
## its roof off - flat, plain and dry, its rooms and halls the places standing on it.
const GROUNDS := ["land", "floor"]
## What of a land is a way, its points under `path`; the rest are round a point, `at`.
const WAYS := ["rivers", "roads"]
## What a floor has none of: what is in a room is built in the room.
const OUTDOORS := ["hills", "rivers", "lakes", "woods"]
## The most points a way has, and how far past the board's edge it may run (centimeters).
const PATH_MOST := 32
const PATH_PAST := 10.0

## What stands at a place already is within this of it (centimeters); one more stands so far off it, and so much farther and round
## (radians) for each.
const ROUND_NEAR := 6.0
const ROUND_FIRST := 3.2
const ROUND_MORE := 0.35
const ROUND_TURN := 2.4

const _MOST := {"type": "count", "required": true, "blurb": "The most of them."}
const _RANGE := {"type": "list", "of": {"type": "number"}, "required": true,
	"blurb": "Its usual, its least and its most (centimeters, unless it is a count or a share)."}
const _COLOR := {"type": "text", "required": true, "blurb": "As hex."}
const _POINT := {"type": "list", "of": {"type": "number"}, "required": true, "blurb": "Where, x, y, z, of a tree one tall."}
const _LIGHT := {"type": "fraction", "default": 0.0, "blurb": "How much lighter than its color."}

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "What it is."},
	"blurb": {"type": "text", "required": true, "blurb": "How it is built, in a sentence."},
	"size": {"type": "pair", "min": 1.0, "max": 1000.0, "required": true, "blurb": "Across and deep (centimeters)."},
	"thick": {"type": "number", "min": 0.1, "max": 100.0, "required": true,
		"blurb": "How thick it is under its flat ground (centimeters): a river is cut into it, never through."},
	"cell": {"type": "number", "min": 0.1, "max": 20.0, "default": 1.0, "blurb": "One cell of the ground's grid (centimeters)."},
	"water_down": {"type": "number", "min": 0.0, "max": 20.0, "default": 0.35,
		"blurb": "The water's surface under the flat ground (centimeters): what is cut deeper is water."},
	"pad": {"type": "number", "min": 0.0, "max": 20.0, "default": 1.5,
		"blurb": "How far past a place's own outline the ground is flat for it (centimeters)."},
	"trees": {"type": "count", "default": 1000, "blurb": "The most trees in all its woods."},
	"grain": {"type": "number", "min": 0.1, "max": 100.0, "default": 9.0,
		"blurb": "How many times the flock's grain repeats a meter."},
	"told": {"type": "text", "default": "", "blurb": "The rules' words a land is told by, to whoever tells what happens on it."},
	"takes": {"type": "text", "default": "", "blurb": "The rules' words for what may be written, to whoever models it."},
	"lists": {"type": "record", "required": true, "blurb": "What may be on it, how many and how big.", "fields": {
		"hills": {"type": "record", "required": true, "blurb": "Hills; one of less than no height is a hollow.", "fields": {
			"most": _MOST, "radius": _RANGE, "height": _RANGE, "rough": _RANGE}},
		"rivers": {"type": "record", "required": true, "blurb": "Rivers, cut into the ground.",
			"fields": {"most": _MOST, "width": _RANGE, "depth": _RANGE}},
		"lakes": {"type": "record", "required": true, "blurb": "Lakes.", "fields": {"most": _MOST, "radius": _RANGE}},
		"roads": {"type": "record", "required": true, "blurb": "Roads.", "fields": {"most": _MOST, "width": _RANGE}},
		"woods": {"type": "record", "required": true, "blurb": "Woods.",
			"fields": {"most": _MOST, "radius": _RANGE, "trees": _RANGE, "tall": _RANGE}},
		"places": {"type": "record", "required": true, "blurb": "Places, each a thing standing on it.",
			"fields": {"most": _MOST}}}},
	"colors": {"type": "record", "required": true, "blurb": "The ground's colors where a land says none.", "fields": {
		"grass": _COLOR, "earth": _COLOR, "stone": _COLOR, "road": _COLOR, "water": _COLOR, "floor": _COLOR}},
	"paint": {"type": "record", "required": true, "blurb": "The colors a land never says.", "fields": {
		"dry": {"type": "text", "required": true, "blurb": "What the grass fades to in patches."},
		"bed": {"type": "text", "required": true, "blurb": "A riverbed."},
		"edge": {"type": "text", "required": true, "blurb": "The board's painted edge."},
		"high": {"type": "text", "required": true, "blurb": "High ground on its plan."},
		"woods": {"type": "text", "required": true, "blurb": "Woods on its plan."},
		"mark": {"type": "text", "required": true, "blurb": "A place on its plan."}}},
	"sorts": {"type": "map", "required": true, "blurb": "Its sorts of tree, the first the usual one.",
		"of": {"type": "record", "fields": {
		"cones": {"type": "list", "default": [], "blurb": "Trunks, sticks and skirts.", "of": {"type": "record", "fields": {
			"at": _POINT,
			"wide": {"type": "pair", "min": 0.0, "max": 10.0, "required": true,
				"blurb": "Its radius at its foot and at its top."},
			"tall": {"type": "number", "min": 0.0, "max": 10.0, "required": true, "blurb": "How tall."},
			"lean": {"type": "pair", "min": -10.0, "max": 10.0, "default": [0.0, 0.0],
				"blurb": "How far its top stands off its foot, x and z."},
			"sides": {"type": "count", "default": 6, "blurb": "How many sides."},
			"color": _COLOR, "light": _LIGHT}}},
		"lumps": {"type": "list", "default": [], "blurb": "Clumps of flock.", "of": {"type": "record", "fields": {
			"at": _POINT,
			"radius": {"type": "number", "min": 0.0, "max": 10.0, "required": true, "blurb": "Its radius."},
			"turn": {"type": "number", "min": -100.0, "max": 100.0, "default": 0.0,
				"blurb": "How its bumps are turned (radians)."},
			"color": _COLOR, "light": _LIGHT}}}}}}}}

## The board across and deep (centimeters), and its middle on the table (meters).
var size := Vector2.ONE
var middle := Vector2.ZERO
var thick := 1.0
var cell := 1.0
var water_down := 0.0
var pad := 0.0
var row := {}


func _init(of_row: Dictionary, at := Vector2.ZERO) -> void:
	row = Schema.filled(of_row, SCHEMA)
	size = Vector2(float(row["size"][0]), float(row["size"][1]))
	middle = at
	thick = float(row["thick"])
	cell = float(row["cell"])
	water_down = float(row["water_down"])
	pad = float(row["pad"])


static func of(key: String, at := Vector2.ZERO) -> LandKind:
	return LandKind.new(Data.read("lands", key), at)


## How high the highest hill may be (centimeters).
func hill_most() -> float:
	return float(row["lists"]["hills"]["height"][2])


func paint(key: String) -> Color:
	return Color(String(row["paint"][key]))


# --- a land as written


## [param raw] made buildable: every list bounded, every number in range, every place's thing one a prop's sanitizing can build
## ([method Props.sanitize]) - KEPT AS WRITTEN, with its materials as written: what [method Props.sanitize] makes does not survive
## JSON, and made safe again from its own output a lathe is lost, so a thing is made safe only where it is built ([method
## ModeledLand.build]).
func sanitize(raw: Dictionary) -> Dictionary:
	var out := {"name": Props.word(raw.get("name"), "").strip_edges().left(80)}
	var ground := Props.word(raw.get("ground"), "").strip_edges().to_lower()
	out["ground"] = ground if GROUNDS.has(ground) else String(GROUNDS[0])
	var bounds: Dictionary = row["lists"]
	for key: String in bounds:
		if key != "places":
			out[key] = [] if out["ground"] == "floor" and OUTDOORS.has(key) else _bounded(raw, key, bounds[key])
	var colors := (row["colors"] as Dictionary).duplicate()
	var given: Dictionary = raw.get("colors", {}) if raw.get("colors") is Dictionary else {}
	for k: String in colors:
		if Color.html_is_valid(Props.word(given.get(k), "")):
			colors[k] = String(given[k])
	out["colors"] = colors
	var mats: Dictionary = (raw.get("materials", {}) as Dictionary).duplicate(true) if raw.get("materials") is Dictionary else {}
	out["places"] = _places(raw, mats)
	out["materials"] = mats
	return out


# The list [param key] of [param raw], each of its numbers its usual one where it is not said and brought into [param bounds].
func _bounded(raw: Dictionary, key: String, bounds: Dictionary) -> Array:
	var out: Array = []
	for given in _list(raw, key):
		var one := {}
		if WAYS.has(key):
			one["path"] = _path(given.get("path"))
			if (one["path"] as Array).size() < 2:
				continue
		else:
			one["at"] = _at(given.get("at"))
		for f: String in bounds:
			if f != "most":
				var r: Array = bounds[f]
				one[f] = clampf(_num(given, f, float(r[0])), float(r[1]), float(r[2]))
		if key == "woods":
			one["trees"] = int(float(one["trees"]))
			one["sort"] = Registry.key_in(row["sorts"], given.get("sort"), String((row["sorts"] as Dictionary).keys()[0]))
		out.append(one)
	return out


# Each place once, its thing as written where it can be built. A thing's own name is what it is, generic (it may be kept and stand
# on other boards); what can be built is matched back by its place's.
func _places(raw: Dictionary, mats: Dictionary) -> Array:
	var out: Array = []
	var things: Array = []
	var named := {}
	for p in _list(raw, "places"):
		var name := Props.word(p.get("name"), "").strip_edges().left(60)
		if name.is_empty() or named.has(name.to_lower()):
			continue
		var thing: Dictionary = (p.get("thing", {}) as Dictionary).duplicate(true) if p.get("thing") is Dictionary else {}
		var line := Props.word(p.get("line"), "")
		var generic := Props.word(thing.get("name"), "").strip_edges()
		if generic.is_empty():
			generic = line.strip_edges() if not line.strip_edges().is_empty() else name
		var tried := thing.duplicate()
		tried["name"] = name
		things.append(tried)
		thing["name"] = generic.left(80)
		named[name.to_lower()] = thing
		out.append({"name": name, "at": _at(p.get("at")), "turn": fposmod(_num(p, "turn", 0.0), 360.0), "line": line.left(160),
			"library": Props.word(p.get("library"), "").left(80)})
	var buildable := {}
	for t: Dictionary in Props.sanitize({"things": things, "materials": mats}, [])["things"]:
		buildable[String(t.get("name", ""))] = true
	for place: Dictionary in out:
		if buildable.has(String(place["name"])):
			place["thing"] = named[String(place["name"]).to_lower()]
	return out


func _list(raw: Dictionary, key: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var most := int(row["lists"][key]["most"])
	for v: Variant in (raw.get(key, []) if raw.get(key) is Array else []):
		if v is Dictionary and out.size() < most:
			out.append(v as Dictionary)
	return out


static func _is_num(v: Variant) -> bool:
	return v is float or v is int


static func _num(d: Dictionary, key: String, fallback: float) -> float:
	var v: Variant = d.get(key)
	return float(v) if _is_num(v) else fallback


# A point said, on the board; its middle where none is.
func _at(v: Variant) -> Array:
	if v is Array and (v as Array).size() >= 2 and _is_num(v[0]) and _is_num(v[1]):
		return [clampf(float(v[0]), 0.0, size.x), clampf(float(v[1]), 0.0, size.y)]
	return [size.x * 0.5, size.y * 0.5]


# A way's points; it may run off the board's edge, as a river does.
func _path(v: Variant) -> Array:
	var out: Array = []
	if v is Array:
		for p: Variant in v:
			if out.size() < PATH_MOST and p is Array and (p as Array).size() >= 2 and _is_num(p[0]) and _is_num(p[1]):
				out.append([clampf(float(p[0]), -PATH_PAST, size.x + PATH_PAST),
					clampf(float(p[1]), -PATH_PAST, size.y + PATH_PAST)])
	return out


# --- the board as a map


## [param land] as a map ([SatRound]): centimeters, no squares, its places' names.
func map_of(land: Dictionary) -> Dictionary:
	var names: Array = []
	for p: Dictionary in land.get("places", []):
		names.append(String(p.get("name", "")))
	return {"name": Props.word(land.get("name"), "the board"), "size": [size.x, size.y], "grid": false, "unit": "cm",
		"model": true,
		"places": names}


## Where the place of [param land] named [param name] stands ([x, z] centimeters), or [] where no place has that name; any case,
## and a leading "the" or not.
static func place_at(land: Dictionary, name: String) -> Array:
	var want := _plain(name)
	for p: Dictionary in land.get("places", []):
		if _plain(String(p.get("name", ""))) == want:
			return p["at"]
	return []


## Where one more is set down at the place of [param land] named [param name], on it, or round whatever of [param taken] (`[x, z]`
## each) stands there already; [] where no place has that name.
func room_at(land: Dictionary, name: String, taken: Array) -> Array:
	var at := place_at(land, name)
	if at.is_empty():
		return []
	var k := taken.filter(func(one: Array) -> bool:
		return Vector2(float(one[0]), float(one[1])).distance_to(Vector2(float(at[0]), float(at[1]))) < ROUND_NEAR).size()
	var a := float(k) * ROUND_TURN
	var r := 0.0 if k == 0 else ROUND_FIRST + float(k) * ROUND_MORE
	return [clampf(float(at[0]) + cos(a) * r, 0.0, size.x), clampf(float(at[1]) + sin(a) * r, 0.0, size.y)]


static func _plain(s: String) -> String:
	return s.strip_edges().to_lower().trim_prefix("the ").strip_edges()


## The board's far left corner on the table (meters).
func corner() -> Vector2:
	return middle - size * 0.005


## Where [param at] (centimeters on the board) is on the table (meters).
func world_of(at: Vector2) -> Vector2:
	return corner() + at * 0.01


## The board as a box, as triangles (meters), its bottom left out: what is thrown at it bounces off.
func solid() -> Dictionary:
	var c := corner()
	var box := AABB(Vector3(c.x, 0.0, c.y), Vector3(size.x, thick, size.y) * 0.01)
	var faces := PackedVector3Array()
	for side: Array in _SIDES:
		for k: int in [0, 1, 2, 0, 2, 3]:
			faces.append(box.position + box.size * (side[k] as Vector3))
	return {"faces": faces}


const _SIDES := [[Vector3(0, 1, 0), Vector3(1, 1, 0), Vector3(1, 1, 1), Vector3(0, 1, 1)],
	[Vector3(0, 0, 0), Vector3(1, 0, 0), Vector3(1, 1, 0), Vector3(0, 1, 0)],
		[Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, 1), Vector3(1, 1, 0)],
	[Vector3(1, 0, 1), Vector3(0, 0, 1), Vector3(0, 1, 1), Vector3(1, 1, 1)],
		[Vector3(0, 0, 1), Vector3(0, 0, 0), Vector3(0, 1, 0), Vector3(0, 1, 1)]]


# --- in words


## What [param land] is, for whoever tells what happens on it: its places, rivers and woods, and where each is.
func told(land: Dictionary) -> String:
	var places: Array = []
	for d: Dictionary in land.get("places", []):
		places.append({"name": String(d["name"]), "x": roundi(float(d["at"][0])), "z": roundi(float(d["at"][1])),
			"line": Props.word(d.get("line"), "")})
	var rivers: Array = []
	for r: Dictionary in land.get("rivers", []):
		var path: Array = r["path"]
		rivers.append({"x0": roundi(float(path[0][0])), "z0": roundi(float(path[0][1])), "x1": roundi(float(path[-1][0])),
			"z1": roundi(float(path[-1][1]))})
	var woods: Array = []
	for w: Dictionary in land.get("woods", []):
		woods.append({"sort": String(w["sort"]), "x": roundi(float(w["at"][0])), "z": roundi(float(w["at"][1]))})
	return Rules.say(String(row["told"]), {"inside": Props.word(land.get("ground"), "") == "floor", "width": int(size.x),
		"depth": int(size.y), "places": places, "rivers": rivers, "woods": woods})


## What may be written of a land, for whoever models it: each bound under its list, its field and `least` or `most`
## (`hills_height_most`).
func takes() -> String:
	var sorts := PackedStringArray((row["sorts"] as Dictionary).keys())
	var last := sorts[-1]
	sorts.remove_at(sorts.size() - 1)
	var vars := {"width": int(size.x), "depth": int(size.y), "sorts": last if sorts.is_empty() else ", ".join(sorts) + " or "
		+ last}
	var bounds: Dictionary = row["lists"]
	for key: String in bounds:
		for f: String in bounds[key]:
			if f != "most":
				vars["%s_%s_least" % [key, f]] = String.num(float(bounds[key][f][1])).trim_suffix(".0")
				vars["%s_%s_most" % [key, f]] = String.num(float(bounds[key][f][2])).trim_suffix(".0")
	return Rules.say(String(row["takes"]), vars)
