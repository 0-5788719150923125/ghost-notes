extends RefCounted
class_name WorldMoves

## WorldMoves - a world moved whole over the show (`world.moves`, [constant SCHEMA]): keys of how it has turned and where its
## middle has gone, each reached at a share of the show and eased there from the key before - a city tipped, looped, flipped and
## dropped, everything standing on it with it. Before its first key it stands as that key has it, after its last as the last has
## it; where it is the first load of its line ([Conveyed], `world.line` with `world`), it rides on with the carrier it was set on.
##
## A camera way that `follows` it ([Passes]) is carried with its middle and never turned with it: the world turns before it.
##
## Use: [method of] once the file is read (its lengths the model's, [TrueLengths]); [method Moved.at] at any moment. Pure.
##
## Test: tests/world/world_moves_unit.gd.

## The most keys a world is moved by.
const MOST := 24
## How it goes from one key to the next ([method eased]).
const EASES := ["smooth", "falls", "settles", "even"]
const KEY := {"type": "record", "fields": {
	"at": {"type": "fraction", "required": true, "blurb": "How far into the show it is reached, 0 to 1."},
	"turn": {"type": "list", "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "How far it has turned from as it was built, [x, y, z] (degrees, about its middle): x tips its far side down, y spins it about the vertical, z rolls it to its right. Turns add up: 720 about x from 0 is two whole loops."},
	"shift": {"type": "list", "length": true, "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "Where its middle has gone from where it was built, [x, y, z] (m)."},
	"ease": {"type": "choice", "options": EASES, "default": "smooth",
		"blurb": "How it goes there from the key before: `smooth` away gently and gently there; `falls` gathering speed as a dropped thing does; `settles` quick at first and slowing into it; `even` at one pace."},
	"spin": {"type": "choice", "options": ["with it", "smooth", "falls", "settles", "even"], "default": "with it",
		"blurb": "How it turns there, where that is not as it moves (`with it`): `even` spins at one pace as a tossed coin does, rising slowed (`settles`) and falling (`falls`)."}}}
const SCHEMA := {"type": "list", "of": KEY, "default": [],
	"blurb": "How the whole world moves over the show, key by key, everything standing on it with it ([WorldMoves]). None: it stands where it was built."}


## A world's moves, read: its keys in order and the line it rides where it is that line's first load.
class Moved:
	extends RefCounted
	## Each key: `{at, turn (Vector3, degrees), shift (Vector3, m), ease, spin}`, in order of `at`.
	var keys: Array[Dictionary] = []
	## The line whose first carrier it is set on ([member Conveyed.Plan.world]), null for none.
	var line: Conveyed.Plan = null

	## Where the world stands and how it is turned at show time [param t] of a show [param length] seconds long (m).
	func at(t: float, length: float) -> Transform3D:
		var share := clampf(t / length, 0.0, 1.0) if length > 0.0 else 0.0
		var pose := WorldMoves.pose_at(keys, share)
		if line != null and line.world:
			# (an arm that catches it has it from then on, and sets it in its seat: [method Conveyed.world_at])
			var held: Variant = Conveyed.world_at(line, t, length)
			pose.origin = held if held is Vector3 else pose.origin + line.carried(t, length)
		return pose

	## Where its middle is at show time [param t] (m): where a camera that follows it is carried from.
	func middle_at(t: float, length: float) -> Vector3:
		return at(t, length).origin


## The moves [param said] (`world.moves` as read, its lengths the model's centimeters) beside the line [param line] (null none):
## null where it never moves.
static func of(said: Variant, line: Conveyed.Plan = null) -> Moved:
	var out := Moved.new()
	if said is Array:
		for k: Variant in (said as Array).slice(0, MOST):
			if not k is Dictionary:
				continue
			var d: Dictionary = Schema.filled(k, KEY)
			out.keys.append({"at": clampf(float(d["at"]), 0.0, 1.0), "turn": _vec3(d["turn"]),
				"shift": _vec3(d["shift"]) * 0.01, "ease": String(d["ease"]), "spin": String(d["spin"])})
	out.keys.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	if line != null and line.world:
		out.line = line
	return out if not out.keys.is_empty() or out.line != null else null


## What is wrong with the moves [param said] beside their shape, a line each: keys out of order, a turn or shift that is not three
## numbers.
static func problems(said: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not said is Array:
		return out
	var keys: Array = said
	if keys.size() > MOST:
		out.append("%s: at most %d keys" % [at, MOST])
	var last := -1.0
	for i in keys.size():
		var k: Variant = keys[i]
		if not k is Dictionary:
			continue
		for f: String in ["turn", "shift"]:
			if (k as Dictionary).has(f) and not ((k as Dictionary)[f] is Array and ((k as Dictionary)[f] as Array).size() == 3):
				out.append("%s[%d].%s: three numbers, [x, y, z]" % [at, i, f])
		var when := float((k as Dictionary).get("at", 0.0))
		if when < last:
			out.append("%s[%d].at: %.2f comes before the key ahead of it (%.2f): keys go in order" % [at, i, when, last])
		last = when
	return out


## The world's pose at [param share] of the show by keys [param keys] ([method of]'s), as built where there are none.
static func pose_at(keys: Array[Dictionary], share: float) -> Transform3D:
	if keys.is_empty():
		return Transform3D.IDENTITY
	var i := 0
	while i < keys.size() and float(keys[i]["at"]) <= share:
		i += 1
	if i == 0:
		return _pose(keys[0]["turn"], keys[0]["shift"])
	if i == keys.size():
		return _pose(keys[i - 1]["turn"], keys[i - 1]["shift"])
	var a := keys[i - 1]
	var b := keys[i]
	var x := (share - float(a["at"])) / maxf(float(b["at"]) - float(a["at"]), 1e-6)
	var w := eased(x, String(b["ease"]))
	var spin := String(b.get("spin", "with it"))
	var turned := w if spin == "with it" else eased(x, spin)
	return _pose((a["turn"] as Vector3).lerp(b["turn"], turned), (a["shift"] as Vector3).lerp(b["shift"], w))


## How far from one key to the next a move is [param x] (0 to 1) of the way, as [param how] ([constant EASES]) goes.
static func eased(x: float, how: String) -> float:
	var u := clampf(x, 0.0, 1.0)
	match how:
		"falls":
			return u * u
		"settles":
			return 1.0 - (1.0 - u) * (1.0 - u)
		"even":
			return u
	return u * u * (3.0 - 2.0 * u)


static func _pose(turn: Vector3, shift: Vector3) -> Transform3D:
	return Transform3D(Basis.from_euler(turn * (PI / 180.0), EULER_ORDER_YXZ), shift)


static func _vec3(v: Variant) -> Vector3:
	var a: Array = v if v is Array else []
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO
