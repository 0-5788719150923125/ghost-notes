extends RefCounted
class_name SetSpots

## SetSpots - where the camera goes to look at each thing of a set, by the rows of a recipe's `spots` ([constant SCHEMA]): what it
## aims at, read off the things where they stand ([StoodOn], their rigs' faces), where the eye leans to from its seat, and the
## lens. Asked of a place a thing is being tried at ([method of]), so what is packed is kept out of its own close-up's way.
##
## What a row aims at ([constant AIM]): a `face` of a thing's make ("radar/scope") wherever the make has it, or the `middle` of
## one; the `place` a thing stands, or the middle of a block of its `rows`; what is `held`; else the top's own middle - and `off`
## from there. Where the eye is ([constant EYE]): `off` from its seat; leaned `toward` what it looks at; `at` a height and a
## distance of its own, square before it; squarely `before` the face, up and back, no further off its seat than it can `lean`; or
## standing over a sheet that lies flat, `away` from its middle and looking `down`, its head at the top of the picture. An
## offset's x is mirrored with the set (`set`) or by the side the thing stands (`side`).
##
## A row may be `as` another's, read again `with` a thing that stands where only some sets have it, and is no spot of a set
## without what it `needs`.
##
## Test: tests/world/set_spots_unit.gd.

const AIM := {
	"face": {"type": "text", "blurb": "A thing and a face of its make: `radar/scope`."},
	"middle": {"type": "text", "blurb": "The same, the middle of the box the face fills."},
	"place": {"type": "key", "blurb": "What a layout placed, where it stands; where its make lacks the face, what is aimed at."},
	"rows": {"type": "data",
		"blurb": "The middle of a block of the recipe's rows, `[columns, rows]` from the first; across only."},
	"held": {"type": "toggle", "blurb": "Where the thing taken up is held."},
	"or": {"type": "vec3", "blurb": "Off its place, where its make lacks the face."},
	"off": {"type": "vec3", "default": [0.0, 0.0, 0.0], "blurb": "How far off that: across, up, toward the viewer (m)."},
	"mirror": {"type": "choice", "options": ["", "set", "side"], "default": "", "blurb": "What turns the offset's x about."},
}

const EYE := {
	"off": {"type": "vec3", "default": [0.0, 0.0, 0.0], "blurb": "How far off its seat."},
	"mirror": {"type": "choice", "options": ["", "set", "side"], "default": "", "blurb": "What turns the offset's x about."},
	"toward": {"type": "number", "blurb": "Leaned this share of the way to what it looks at, then `off`."},
	"at": {"type": "data", "blurb": "Square before it: `[how far over it, where it is toward the viewer]`."},
	"before": {"type": "meters", "blurb": "Squarely before the face by this much..."},
	"up": {"type": "meters", "default": 0.0, "blurb": "...this far over it..."},
	"back": {"type": "meters", "default": 0.0, "blurb": "...drawn back toward its seat..."},
	"lean": {"type": "meters", "default": 0.4, "blurb": "...and never further from its seat than this."},
	"away": {"type": "meters", "blurb": "Over a sheet lying flat, this far from its middle..."},
	"down": {"type": "degrees", "default": 60.0, "blurb": "...looking down at it this steeply (from level)."},
}

const SCHEMA := {"type": "map", "of": {"type": "record", "fields": {
	"label": {"type": "text", "blurb": "What a script calls it; a spot with none is never offered."},
	"blurb": {"type": "text"},
	"as": {"type": "key", "blurb": "Another spot's row, whole."},
	"aim": {"type": "map", "fields": AIM},
	"eye": {"type": "data", "blurb": "A row of [constant EYE], or the name of one spots share ([member leaning])."},
	"fov": {"type": "degrees", "blurb": "How wide the lens is, up and down."},
	"needs": {"type": "key", "blurb": "What must stand for it to be a spot at all."},
	"with": {"type": "data", "blurb": "`{thing: {aim, eye, fov}}`: fields read instead where that stands."}}}}

var rows: Dictionary
## What the recipe's `rows` aim reads: `(column, row) -> Vector2`, a thing of its rows' place.
var row_place := Callable()
## Which way the set is mirrored, and where what is taken up is held.
var flip := 1.0
var held := Transform3D()
## Ways of leaning more than one spot shares ([constant EYE] rows by name): a row's `eye` may be one's name.
var leaning := {}

var _on: StoodOn
var _rigs: Dictionary


## The spots of [param from] (a recipe's `spots`), read off [param on] and its makes' [param rigs] (by thing).
func _init(from: Dictionary, on: StoodOn, rigs: Dictionary) -> void:
	rows = from
	_on = on
	_rigs = rigs


## Every spot a script may name on this set: `{key: {aim, eye, fov}}`.
func offered() -> Dictionary:
	var out := {}
	for k: String in rows:
		if not String((rows[k] as Dictionary).get("label", "")).is_empty():
			var s := of(k)
			if not s.is_empty():
				out[k] = s
	return out


## The label and blurb of every spot [param from] offers, for a list: `{key: {label, blurb}}`.
static func named(from: Dictionary) -> Dictionary:
	var out := {}
	for k: String in from:
		var row: Dictionary = from[k]
		if row.has("label"):
			out[k] = {"label": row["label"], "blurb": String(row.get("blurb", ""))}
	return out


## Where the eye leans to look at [param key], its seat where it has no spot.
func leans(key: String) -> Vector3:
	return of(key).get("eye", _on.eye)


## The spot of [param key] as things stand now: `{aim, eye, fov}`, {} where this set has none.
func of(key: String) -> Dictionary:
	if not rows.has(key):
		return {}
	var row: Dictionary = rows[key]
	if row.has("as"):
		return of(String(row["as"]))
	if row.has("needs") and not _stands(String(row["needs"])):
		return {}
	var also: Dictionary = row.get("with", {})
	for k: String in also:
		if _stands(k):
			row = row.merged(also[k] as Dictionary, true)
	var aim: Dictionary = row["aim"]
	var face := _face_of(String(aim.get("face", aim.get("middle", ""))))
	if face == null and (aim.has("middle") or (aim.has("face") and not aim.has("place"))):
		return {}
	var at := _aimed(aim, face)
	var eye: Variant = row.get("eye", {})
	var by: Dictionary = leaning.get(eye, {}) if eye is String else eye
	return {"aim": at, "eye": _eye(by, at, face, aim), "fov": float(row["fov"])}


func _stands(key: String) -> bool:
	return _on.at.has(key) or _on.things.has(key) or _rigs.has(key)


## The face "thing/face" names, or null.
func _face_of(path: String) -> MeshInstance3D:
	var cut := path.find("/")
	if cut < 0:
		return null
	var rig: PropRig = _rigs.get(path.left(cut))
	return rig.face(path.substr(cut + 1)) if rig != null else null


func _aimed(aim: Dictionary, face: MeshInstance3D) -> Vector3:
	var off: Array = aim.get("off", [0.0, 0.0, 0.0])
	var place := _on.at_of(String(aim.get("place", "")))
	var turned := _mirror(String(aim.get("mirror", "")), place)
	if face != null:
		var on := _on.bounds(face).get_center() if aim.has("middle") else _on.place_of(face).origin
		return on + summed(off, 0.0, 0.0, 0.0, turned)
	if bool(aim.get("held", false)):
		return held.origin + summed(off, 0.0, 0.0, 0.0, turned)
	var y := float(_on.top["y"])
	if aim.has("rows"):
		var block: Array = aim["rows"]
		var first: Vector2 = row_place.call(0, 0)
		var last: Vector2 = row_place.call(int(block[0]) - 1, int(block[1]) - 1)
		return summed(off, ((first + last) * 0.5).x, y, 0.0, turned)
	if aim.has("or"):
		off = aim["or"]
	return summed(off, place.x, y, place.y, turned)


func _eye(eye: Dictionary, aim: Vector3, face: MeshInstance3D, aimed: Dictionary) -> Vector3:
	var seat := _on.eye
	var off := summed(eye.get("off", [0.0, 0.0, 0.0]), 0.0, 0.0, 0.0,
		_mirror(String(eye.get("mirror", "")), _on.at_of(String(aimed.get("place", "")))))
	if eye.has("toward"):
		return seat.lerp(aim, float(eye["toward"])) + off
	if eye.has("at"):
		var at: Array = eye["at"]
		return Vector3(aim.x, aim.y + float(at[0]), float(at[1]))
	if eye.has("before"):
		return before(eye, seat, aim, (_on.place_of(face).basis * Vector3.BACK).normalized() if face != null else Vector3.BACK)
	if eye.has("away"):
		var head := _on.place_of(face).basis.y if face != null \
			else Basis(Vector3.UP, deg_to_rad(float(_on.turn.get(String(aimed.get("place", "")), 0.0)))) * Vector3.FORWARD
		head = Vector3(head.x, 0.0, head.z).normalized()
		var down := deg_to_rad(float(eye["down"]))
		var away := float(eye["away"])
		return aim - head * away * cos(down) + Vector3.UP * away * sin(down)
	return seat + off


## Where the eye at [param seat] leans to look squarely at a face at [param c] facing [param normal], by [param eye] (its
## `before`, `up`, `back` and `lean`).
static func before(eye: Dictionary, seat: Vector3, c: Vector3, normal: Vector3) -> Vector3:
	var e := c + normal * float(eye["before"]) + Vector3(0, float(eye["up"]), 0) + (seat - c).normalized() * float(eye["back"])
	return seat + (e - seat).limit_length(float(eye["lean"]))


## Which way an offset's x goes: as the set is mirrored, or toward the side [param place] is on (the right, near the middle).
func _mirror(by: String, place: Vector2) -> float:
	match by:
		"set":
			return flip
		"side":
			return signf(place.x) if absf(place.x) > 0.05 else 1.0
	return 1.0


## Offset [param a] (its x times [param mx]) from (`x`, `y`, `z`), summed as the numbers they are before it is a point.
static func summed(a: Array, x: float, y: float, z: float, mx := 1.0) -> Vector3:
	return Vector3(x + float(a[0]) * mx, y + float(a[1]), z + float(a[2]))
