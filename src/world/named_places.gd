extends RefCounted
class_name NamedPlaces

## NamedPlaces - the places of a set by the names an agent dresses it with, rows of `data/places/` ([constant SCHEMA]): where a
## thing may stand (`zones`), the stretches of air an effect may fill (`air`, [Effects]), the moments a burst can mark (`moments`),
## and the stretch of it the camera sees. Meters, in the set's own space: x to the viewer's right, y up from what things stand on,
## z toward the viewer.
##
## Pure, any thread. Test: tests/world/top_view_unit.gd.

const SCHEMA := {"type": "record", "fields": {
	"label": {"type": "text", "required": true, "blurb": "Whose places they are."},
	"blurb": {"type": "text", "required": true, "blurb": "What is dressed by them, in a sentence."},
	"seen": {"type": "rect", "required": true, "blurb": "The stretch of it a camera can see: where its lightness is read."},
	"seen_by": {"type": "pair", "default": [35, 31], "blurb": "How many samples across and deep that is read by."},
	"zones": {"type": "map", "default": {}, "blurb": "Where a thing may stand, by name.",
		"of": {"type": "record", "fields": {
			"aim": {"type": "pair", "required": true,
				"blurb": "Its middle - or, `beside` what the set keeps to one side, how much further out and how much nearer."},
			"beside": {"type": "toggle", "default": false, "blurb": "Aimed from what the set keeps to one side."},
			"about": {"type": "told", "required": true, "blurb": "What it is."}}}},
	"fallback": {"type": "key", "default": "", "blurb": "The zone an unknown name is taken for."},
	"air": {"type": "map", "default": {}, "blurb": "The stretches of air, by name.", "of": {"type": "record", "fields": {
		"box": {"type": "box", "required": true, "blurb": "The stretch."},
		"floor": {"type": "meters", "default": 0.0, "blurb": "The height fog lies on."},
		"sight": {"type": "meters", "default": 1.0,
			"blurb": "How much of it a line of sight crosses: what a fog's density is judged over."},
		"motes": {"type": "box", "blurb": "Where motes fly in it, where that is not the whole of it."},
		"about": {"type": "told", "required": true, "blurb": "What it is."}}}},
	"moments": {"type": "map", "default": {}, "blurb": "The moments a burst can mark, by name: what each is.", "of": {"type": "told"}}}}

## Where an agent names a zone there is none of.
var fallback := ""
var seen: Rect2
var seen_by := Vector2i(35, 31)
## Each zone by its name: `{aim: Vector2, beside, about}`.
var zones := {}
## Each stretch of air by its name, as [Effects] reads them: `{box: AABB, floor, sight, motes: AABB, about}`.
var air := {}
var moments := {}
static var _read: Dictionary[String, NamedPlaces] = {}
static var _lock := Mutex.new()


func _init(of_row: Dictionary) -> void:
	var row: Dictionary = Schema.filled(of_row, SCHEMA)
	var s: Array = row["seen"]
	seen = Rect2(float(s[0]), float(s[1]), float(s[2]), float(s[3]))
	seen_by = Vector2i(int((row["seen_by"] as Array)[0]), int((row["seen_by"] as Array)[1]))
	for k: String in row["zones"]:
		var z: Dictionary = row["zones"][k]
		var aim: Array = z["aim"]
		zones[k] = {"aim": Vector2(float(aim[0]), float(aim[1])), "beside": bool(z["beside"]), "about": String(z["about"])}
	fallback = String(row["fallback"])
	for k: String in row["air"]:
		var a: Dictionary = row["air"][k]
		var out := {"box": _box(a["box"]), "floor": float(a["floor"]), "sight": float(a["sight"]), "about": String(a["about"])}
		if a.get("motes") is Array:
			out["motes"] = _box(a["motes"])
		air[k] = out
	moments = row["moments"]
	zones.make_read_only()
	air.make_read_only()


## The places of `data/places/`[param key], read once.
static func of(key: String) -> NamedPlaces:
	_lock.lock()
	var out: NamedPlaces = _read.get(key)
	_lock.unlock()
	if out == null:
		out = NamedPlaces.new(Data.read("places", key))
		_lock.lock()
		_read[key] = out
		_lock.unlock()
	return out


## The middle of zone [param zone] (x by z), what the set keeps to one side standing at [param kept].
func aim(zone: String, kept: Vector3) -> Vector2:
	var z: Dictionary = zones.get(zone, zones[fallback])
	var at: Vector2 = z["aim"]
	return Vector2(kept.x + signf(kept.x) * at.x, kept.z + at.y) if bool(z["beside"]) else at


static func _box(b: Array) -> AABB:
	return AABB(Vector3(float(b[0]), float(b[1]), float(b[2])), Vector3(float(b[3]), float(b[4]), float(b[5])))
