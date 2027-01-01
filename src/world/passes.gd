extends RefCounted
class_name Passes

## Passes - the ways a camera goes through a world, written with it ([constant SCHEMA], `world.passes`): into a cavern and along
## it, round the floor of a hall, in at a tree's door and out on a balcony, low beside what lies on a plain. A pass follows the
## places written for it, a street the place was laid along, or the middle of a round form ([RoundForm]), from one end to the
## other over the whole of its turn, so it goes as fast as its turn is short; it looks ahead along its way, at one place all the
## while, or from one place to the next as it goes (`looks`). A `spiral` goes round one place, drawing out from it or in: each
## second as many times farther off as the one before, so what is in the frame grows as evenly at the first inch as at the last,
## or from each distance of a list to the next (`out`): quickly here, lazily there. It is steeper where anything would be in its
## way ([ClearWay], [method lifts_of]). A way may be `led`: one of the show's creatures goes along it, and the camera with it
## ([LedWay]).
##
## Each takes a turn among the Camera card's own ([Cameras]' sort `pass`), or with `only` the world is seen by its passes alone: a
## place with no outside. Flown by [CirclingPart].
##
## Pure. Test: tests/world/passes_unit.gd.

const MOST := 48
const PLACES := 240
## The share of a way's turn left as its `reveals` turn begins, the share left once it is all the way round (held there to the
## end, so what it turned to is seen a while), how sharply that turn slows (a log's), and how far off the frame's middle what it
## looked at ends, a share of the half-lens.
const REVEAL := 0.55
const HELD := 0.3
const REVEAL_SLOWS := 12.0
const EDGE := 0.78
const POINT := {"type": "list", "of": {"type": "number"}}

## What flies beside the camera on its way ([method Flights.beside]).
const FLOWN := {"type": "record", "blurb": "One of the show's small agents that fly comes in beside the camera on this way, keeps with it a while, hardly moving in the frame, and goes on toward a place.", "fields": {
	"from": {"type": "choice", "options": ["right", "left"], "default": "right",
		"blurb": "The side of the frame it comes in from: the one the camera is moving away from, so the two go the same way."},
	"to": {"type": "list", "length": true, "required": true, "of": {"type": "number"},
		"blurb": "Where it goes on toward, [x, y, z] (m), by the same heights as `path`."},
	"size": {"type": "fraction", "default": 0.14,
		"blurb": "How much of the frame's width it is long while it keeps with the camera."}}}

## A way round and round one place ([method _wound]).
const SPIRAL := {"type": "record", "blurb": "In place of `path`: round and round one place, always looking at it, drawing out from it as it goes (or in): from a leaf to the whole country, as evenly all the way. It rises as it draws out; leave it the most of the show, and its middle clear of what is tall.", "fields": {
	"at": {"type": "list", "length": true, "required": true, "of": {"type": "number"},
		"blurb": "The place it goes round and looks at, [x, y, z] (m), by the same heights as `path`."},
	"near": {"type": "centimeters", "min": 0.5, "max": 100000.0, "default": 10.0,
		"blurb": "How far from that place it begins (m)."},
	"far": {"type": "centimeters", "min": 0.5, "max": 100000.0, "default": 1000.0, "blurb": "How far from it it ends (m)."},
	"out": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "In place of `near` and `far`: how far from it it is (m), several gone through in order, evenly in time: [0.00005, 0.002, 0.008, 0.02, 0.05] flies out of a grain of dust in the first quarter and is lazy ever after. Each about 2.5 times the one before is lazy where one comes every 25 seconds; ten times is a rush."},
	"lamp": {"type": "record", "blurb": "A light that goes with the camera while it is close, as a microscope has one: what is smaller than a fingertip lies in the shade of everything round it.", "fields": {
		"color": {"type": "color", "default": "#fff0d8", "blurb": "Its color."},
		"bright": {"type": "number", "min": 0.0, "max": 8.0, "default": 1.5, "blurb": "How bright: the sun is 1 to 2."},
		"until": {"type": "centimeters", "min": 0.001, "max": 10000.0, "default": 1.0,
			"blurb": "How far off the place it has gone out (m)."}}},
	"turns": {"type": "number", "min": 0.0, "max": 20.0, "default": 4.0,
		"blurb": "How many times round it goes: one in 30 to 45 seconds is a lazy one."},
	"begins": {"type": "degrees", "min": -360.0, "default": 0.0,
		"blurb": "Which side of the place it begins on: 0 its front, 90 its right."},
	"up": {"type": "list", "of": {"type": "number"}, "default": [35.0],
		"blurb": "How steeply it looks down on the place (degrees), one all the way or several gone through in order, evenly along it: low beside the first small thing, higher where tall things stand round it, low again where the horizon should come into the picture. AN UPRIGHT FRAME SEES FAR UP: with `lens` 36 the horizon is in it below 32 and never above 42; with 50, below 40 and never above 50. It goes steeper by itself wherever something would be in its way."}}}

## One way through.
const WAY := {"type": "record", "fields": {
	"key": {"type": "key", "required": true, "blurb": "Its name."},
	"path": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "The places it goes through, [[x, y, z], ...] (m, y up), curving from each to the next."},
	"spiral": SPIRAL,
	"over": {"type": "choice", "options": ["level", "ground"], "default": "level", "blurb": "What the heights of `path` and `look` are from: the world's own level, or the land under each place (a crater's floor in a crater)."},
	"street": {"type": "list", "length": true, "of": {"type": "number"}, "default": [], "blurb": "With no `path`: near what place, [x, z] (m), the street or lane is that it goes down, `above` over the ground: where people are."},
	"far": {"type": "centimeters", "min": 10.0, "max": 4000.0, "default": 120.0,
		"blurb": "How much of that street it goes down (m)."},
	"above": {"type": "centimeters", "min": 0.2, "max": 200.0, "default": 2.0, "blurb": "How high over that street (m)."},
	"form": {"type": "key", "default": "", "blurb": "With neither: the form of `world.forms` whose middle it follows."},
	"along": {"type": "vec2", "default": [0.0, 1.0],
		"blurb": "From where along that form to where, 0 to 1 (the larger first: the other way)."},
	"high": {"type": "number", "min": -0.9, "max": 0.9, "default": -0.25,
		"blurb": "How far over the form's middle it goes, in its radius there: -0.5 halfway down to the floor."},
	"look": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "One place it looks at throughout, [x, y, z] (m); none: ahead along its way."},
	"looks": {"type": "list", "length": true, "of": POINT, "default": [],
		"blurb": "Places it turns from one to the next of as it goes, [[x, y, z], ...] (m), evenly along its way and gently: the first as it sets out, the last as it ends (one written twice is looked at for longer). In place of `look`: a pan from a crowd to one alone."},
	"reveals": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "A place it turns toward as it ends, [x, y, z] (m): what it looked at last held a while, then a turn quick at first and slowing, toward the side this place is on, till what it looked at sits near that frame's other edge - one alone, close, beside the crowd it turns to show. End its path near what it looked at last, with this place a little to one side beyond it."},
	"ahead": {"type": "centimeters", "min": 1.0, "max": 4000.0, "default": 60.0,
		"blurb": "How far ahead along its way it looks (m)."},
	"from": {"type": "fraction", "default": 0.0, "blurb": "How far into the show its turn begins, 0 to 1."},
	"rolls": {"type": "list", "of": {"type": "number"}, "default": [],
		"blurb": "How far the frame is turned about the way it looks (degrees; 180 upside down): one, held all along it; several, turned through in order along it, as `looks` are. None: level."},
	"follows": {"type": "toggle", "default": false,
		"blurb": "Whether it keeps with the world as the world moves (`world.moves`): its `path` and `look` are where they are from the world's middle, carried with it as it goes but never turned with it, so the world turns before it - a thing thrown, looping and falling, chased."},
	"transition": {"type": "choice", "options": ["fly", "dissolve", "black"], "default": "fly",
		"blurb": "How it hands over to the way after it: `fly`, the camera itself going from the one to the other in one unbroken move, past what stands between, slowing out of the one and settling into the other: what nearly every way does, through open air; `dissolve`, the one fading into the other, only where the direction asks for it; `black`, for another part of the story, or into or out of somewhere closed."},
	"sets_off": {"type": "fraction", "default": 0.0,
		"blurb": "How much of its turn it takes to gather speed from a sixth or so of it, after which it goes on at one steady speed to its end: for a way much faster than the one before it, so it pulls away slowly instead of leaping off. 0: eased gently away and gently there."},
	"glide": {"type": "seconds", "max": 20.0, "default": 2.5,
		"blurb": "How long that takes (s); 0 a cut. A flight takes longer where this would rush it: up to half the turn of the way it flies to, three quarters where that is still a rush, that way's path going on meanwhile, so one flown to begins well back and wide. Where the two go the same way round one thing it keeps on that way round, taking up to the whole of that turn."},
	"lens": {"type": "degrees", "min": 8.0, "max": 100.0, "default": 62.0,
		"blurb": "How much it takes in, across the frame's short side."},
	"miniature": {"type": "fraction", "default": 0.0,
		"blurb": "How much it looks like a photograph of a model: 0 sharp throughout."},
	"bokeh": {"type": "fraction", "default": 1.0,
		"blurb": "How much of the Look's bokeh it has, which softens what is far behind what is looked at: 0 none, all of it is sharp."},
	"sharp": {"type": "centimeters", "length": true, "default": 0.0,
		"blurb": "How far off everything is sharp whatever the Look's bokeh says (m), which is there in full at twice that: for somewhere seen deep into, a lit tunnel or a hall, whose own length is to be sharp and the dark outside it soft. 0: as the Look says."},
	"flown": FLOWN,
	"led": LedWay.SCHEMA,
	"with": {"type": "list", "of": LedWay.CAST, "default": [],
		"blurb": "Other creatures of the show seen in this shot, each on a way of its own: what lives there, going about its business. One named in any shot is seen in those alone."}}}
const SCHEMA := {"type": "record", "blurb": "The ways the cameras go through this world, for what is not seen from over it.",
	"fields": {
	"only": {"type": "toggle", "default": false, "blurb": "Whether the world is seen by these alone, the Camera card's own cameras left out: for a place with no outside."},
	"unbroken": {"type": "toggle", "default": false, "blurb": "Whether the camera flies every hand-over, however hurried, never dissolving one way into the next: one continuous shot."},
	"ways": {"type": "list", "required": true, "of": WAY,
		"blurb": "Each way through it, each a turn of the show."}}}


## What is wrong with the passes [param said] of a world of forms [param forms] (their names) beside their shape: a line each.
static func problems(said: Variant, forms: PackedStringArray, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not said is Dictionary:
		return out
	var ways: Array = (said as Dictionary).get("ways", [])
	if ways.is_empty():
		out.append("%s.ways: none written" % at)
	if ways.size() > MOST:
		out.append("%s.ways: at most %d" % [at, MOST])
	for w: Dictionary in ways:
		var name := "%s.%s" % [at, w["key"]]
		var path: Array = w.get("path", [])
		if w.has("spiral"):
			if (DataPath.at(w, ["spiral", "at"], []) as Array).size() != 3:
				out.append("%s.spiral.at: one place, [x, y, z]" % name)
			if DataPath.at(w, ["spiral", "up"], [35.0]) == [] or (DataPath.at(w, ["spiral", "up"], [35.0]) as Array).any(
					func(a: Variant) -> bool: return not Schema.is_number(a) or absf(float(a)) > 88.0):
				out.append("%s.spiral.up: one steepness or several, each at most 88 degrees" % name)
		elif path.is_empty() and (w.get("street", []) as Array).size() != 0:
			if (w["street"] as Array).size() != 2:
				out.append("%s.street: [x, z], near what place it is" % name)
		elif path.is_empty() and not forms.has(String(w.get("form", ""))):
			out.append("%s: it has no `path` and no `street`, and its `form` \"%s\" is none of world.forms"
				% [name, w.get("form", "")])
		elif path.size() == 1:
			out.append("%s.path: two places or more" % name)
		for p: Variant in path:
			if not p is Array or (p as Array).size() != 3:
				out.append("%s.path: each place is [x, y, z]" % name)
				break
		if not (w.get("look", []) as Array).size() in [0, 3]:
			out.append("%s.look: one place, [x, y, z]" % name)
		if not (w.get("reveals", []) as Array).size() in [0, 3]:
			out.append("%s.reveals: one place, [x, y, z]" % name)
		var looks: Array = w.get("looks", [])
		if looks.size() == 1 or looks.any(func(p: Variant) -> bool: return not p is Array or (p as Array).size() != 3):
			out.append("%s.looks: two places or more, each [x, y, z]" % name)
		out.append_array(LedWay.problems(w.get("led"), path, "%s.led" % name))
		for c: Dictionary in w.get("with", []):
			var goes: Array = c.get("path", [])
			if goes.size() < 2 or goes.any(func(p: Variant) -> bool: return not p is Array or (p as Array).size() != 3):
				out.append("%s.with.%s.path: two places or more, each [x, y, z]" % [name, c.get("by", "")])
		if w.has("flown") and (DataPath.at(w, ["flown", "to"], []) as Array).size() != 3:
			out.append("%s.flown.to: one place, [x, y, z]" % name)
	return out


## The passes [param said] of a world of forms [param forms] on the land [param land] (null for none), its streets [param streets]
## (each a line, m): `{only, list}`, each a camera entry of sort `pass` with its line (m); {} for none.
static func of(said: Variant, forms: Array[RoundForm], land: Landform = null, streets: Array = [], lifts := {},
		ebb: Ebb = null) -> Dictionary:
	if not said is Dictionary:
		return {}
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var list: Array = []
	for w: Dictionary in d["ways"]:
		var ground := land if String(w["over"]) == "ground" else null
		var wound := (said["ways"] as Array).any(func(r: Dictionary) -> bool: return r.get("key") == w["key"] and r.has("spiral"))
		var up: PackedFloat32Array = lifts.get(w["key"], PackedFloat32Array())
		var line := _wound_line(w["spiral"], ground, up) if wound else _line(w, forms, ground, streets)
		if line.size() < 2:
			continue
		var e := {"sort": "pass", "key": String(w["key"]), "line": line, "unbroken": bool(d["unbroken"])}
		for k: String in ["from", "transition", "glide", "ahead", "lens", "miniature", "bokeh", "follows", "sets_off"]:
			e[k] = w[k]
		e["sharp"] = float(w["sharp"]) * 0.01
		if not (w["rolls"] as Array).is_empty():
			var rolls := PackedFloat32Array()
			for r: Variant in w["rolls"]:
				rolls.append(deg_to_rad(float(r)))
			e["rolls"] = rolls
		if (w["look"] as Array).size() == 3:
			e["look"] = _place(w["look"], ground)
		if wound:
			e["spiral"] = w["spiral"]
			e["lifts"] = up
			var own: Array = (said["ways"] as Array).filter(func(r: Dictionary) -> bool: return r.get("key") == w["key"])
			if ((own[0] as Dictionary)["spiral"] as Dictionary).has("lamp"):
				e["lamp"] = w["spiral"]["lamp"]
			e["look"] = _place(w["spiral"]["at"], ground)
		if (w["looks"] as Array).size() > 1:
			var turned := PackedVector3Array()
			for p: Array in w["looks"]:
				turned.append(_place(p, ground))
			e["looks"] = turned
		if (w["reveals"] as Array).size() == 3:
			e["reveals"] = _place(w["reveals"], ground)
		if (said["ways"] as Array).any(func(r: Dictionary) -> bool: return r.get("key") == w["key"] and r.has("flown")):
			var f: Dictionary = w["flown"]
			e["flown"] = {"side": -1.0 if String(f["from"]) == "left" else 1.0, "to": _place(f["to"], ground),
				"size": float(f["size"])}
		if (said["ways"] as Array).any(func(r: Dictionary) -> bool: return r.get("key") == w["key"] and r.has("led")):
			e["led"] = LedWay.read(w["led"], _place.bind(ground)).merged({"ebb": ebb})
			e["salt"] = hash([w["key"], "led"])
		var cast: Array = []
		for c: Dictionary in w["with"]:
			cast.append({"led": LedWay.read_cast(c).merged({"ebb": ebb}),
				"line": _line({"path": c["path"], "street": []}, [], ground, []),
				"salt": hash([w["key"], "with", c["by"]])})
		if not cast.is_empty():
			e["with"] = cast
		list.append(e)
	return {"only": bool(d["only"]), "list": list} if not list.is_empty() else {}


## The way named [param key] through the world [param world] (a `world` as written), {} where it has none with a path of its own.
static func way_of(world: Variant, key: String) -> Dictionary:
	var said: Variant = (world as Dictionary).get("passes") if world is Dictionary else null
	for w: Variant in (said as Dictionary).get("ways", []) if said is Dictionary else []:
		if w is Dictionary and (w as Dictionary).get("key") == key \
			and not ((w as Dictionary).get("path", []) as Array).is_empty():
			return w
	return {}


## The way a row's `faces` [param said] is turned to in the world [param world]: the one it brings (`path`), else the one it
## names.
static func faced_way(said: Dictionary, world: Variant) -> Dictionary:
	if said.get("path") is Array and not (said["path"] as Array).is_empty():
		return said
	return way_of(world, String(said.get("camera", "")))


## Rows [param rows] of a place whose `world` is [param world], each that `faces` one of its cameras told where that is (`faced`:
## x and z, cm).
static func faced(rows: Array, world: Variant) -> Array:
	return rows.map(func(r: Dictionary) -> Dictionary:
		if not r.get("faces") is Dictionary:
			return r
		var said: Dictionary = r["faces"]
		var way := faced_way(said, world)
		if way.is_empty():
			return r
		var line := _line({"path": way["path"], "street": []}, [], null, [])
		var eye := _on(line, float(said.get("at", 0.5))) * 100.0
		return r.merged({"faced": [eye.x, eye.z],
			"faces": {"camera": said.get("camera", ""), "at": said.get("at", 0.5)}}, true))


static func _place(a: Variant, ground: Landform) -> Vector3:
	var p: Array = a
	var low := ground.height_at(float(p[0]), float(p[2])) if ground != null else 0.0
	return Vector3(float(p[0]), float(p[1]) + low, float(p[2])) * 0.01


# The stretch of the street nearest the place way `w` names that it goes down, none where no street was laid.
static func _street(w: Dictionary, streets: Array) -> PackedVector3Array:
	var near := Vector2(float(w["street"][0]), float(w["street"][1])) * 0.01
	var far := float(w["far"]) * 0.01
	var best := PackedVector3Array()
	var best_at := 0.0
	var least := INF
	for line: PackedVector3Array in streets:
		var long := 0.0
		var off := INF
		var at := 0.0
		for i in line.size() - 1:
			var a := Vector2(line[i].x, line[i].z)
			var b := Vector2(line[i + 1].x, line[i + 1].z)
			var q := Geometry2D.get_closest_point_to_segment(near, a, b)
			if q.distance_to(near) < off:
				off = q.distance_to(near)
				at = long + a.distance_to(q)
			long += a.distance_to(b)
		# (a lane shorter than it goes is worth going further for a longer one)
		off += maxf(far - long, 0.0)
		if off < least:
			least = off
			best = line
			best_at = clampf(at - far * 0.5, 0.0, maxf(long - far, 0.0))
	var out := PackedVector3Array()
	var gone := 0.0
	var up := Vector3.UP * float(w["above"]) * 0.01
	var step := maxf(far / 24.0, 0.002)
	var next := best_at
	for i in best.size() - 1:
		var long := Vector2(best[i].x, best[i].z).distance_to(Vector2(best[i + 1].x, best[i + 1].z))
		while long > 0.0 and next <= gone + long and next <= best_at + far + 1e-5:
			out.append(best[i].lerp(best[i + 1], (next - gone) / long) + up)
			next += step
		gone += long
	# (rounded off at its corners)
	for k in 3:
		for i in range(1, out.size() - 1):
			out[i] = out[i] * 0.5 + (out[i - 1] + out[i + 1]) * 0.25
	return out


## Numbers [param list] gone through in order, evenly, as [param x] goes from 0 to 1: a natural spline, so neither how fast it
## goes nor how fast that changes has a corner anywhere (an eye drawing out feels one as a jolt).
static func through(list: PackedFloat32Array, x: float) -> float:
	var last := list.size() - 1
	if last < 1:
		return list[0]
	var u := clampf(x, 0.0, 1.0) * last
	var i := mini(int(u), last - 1)
	var bends := _bends(list)
	var b := u - i
	var a := 1.0 - b
	return a * list[i] + b * list[i + 1] + ((a * a * a - a) * bends[i] + (b * b * b - b) * bends[i + 1]) / 6.0


# How sharply the spline through `list` bends at each of them, kept for the lists asked for last: a way asks for the same few
# thousands of times. (Asked from workers as well.)
static var _bent := {}
static var _bent_lock := Mutex.new()


static func _bends(list: PackedFloat32Array) -> PackedFloat32Array:
	_bent_lock.lock()
	var had: Variant = _bent.get(list)
	_bent_lock.unlock()
	if had != null:
		return had
	var n := list.size()
	var out := PackedFloat32Array()
	out.resize(n)
	var c := PackedFloat32Array()
	var d := PackedFloat32Array()
	c.resize(n)
	d.resize(n)
	for i in range(1, n - 1):
		var m := 4.0 - c[i - 1]
		c[i] = 1.0 / m
		d[i] = (6.0 * (list[i + 1] - 2.0 * list[i] + list[i - 1]) - d[i - 1]) / m
	for i in range(n - 2, 0, -1):
		out[i] = d[i] - c[i] * out[i + 1]
	_bent_lock.lock()
	if _bent.size() > 16:
		_bent.clear()
	_bent[list] = out
	_bent_lock.unlock()
	return out


# Where spiral `s` is `x` (0 to 1, and on past either end) of the way along it: [how far off (m), its bearing (radians), how
# steeply it looks down (degrees)].
static func _wound_at(s: Dictionary, x: float) -> Array:
	var near := float(s["near"]) * 0.01
	var off := near * pow(float(s["far"]) * 0.01 / near, x)
	var out: Array = s.get("out", [])
	if out.size() > 1:
		# (as many times farther each second, between one and the next)
		var logs := PackedFloat32Array()
		for o: Variant in out:
			logs.append(log(maxf(float(o) * 0.01, 1e-8)))
		off = exp(through(logs, x))
	return [off, deg_to_rad(float(s["begins"]) + 360.0 * float(s["turns"]) * x), through(PackedFloat32Array(s["up"]), x)]


# ...as a place, round `mid` (m), `lifts` steeper ([method lifts_of]; none: as it says).
static func _wound(s: Dictionary, mid: Vector3, x: float, lifts := PackedFloat32Array()) -> Vector3:
	var here := _wound_at(s, x)
	var off: float = here[0]
	var round: float = here[1]
	var a := deg_to_rad(float(here[2]) + (through(lifts, x) if not lifts.is_empty() else 0.0))
	return mid + Vector3(sin(round) * cos(a), sin(a), cos(round) * cos(a)) * off


# A spiral as places along it, for what reads a way as its line: as far apart in time, not in length.
static func _wound_line(s: Dictionary, ground: Landform, lifts := PackedFloat32Array()) -> PackedVector3Array:
	var out := PackedVector3Array()
	var mid := _place(s["at"], ground)
	for k in PLACES + 1:
		out.append(_wound(s, mid, float(k) / PLACES, lifts))
	return out


## How much steeper each spiral of world [param world] goes, by its way's key, for none of what stands from [param lows] to [param
## highs] (m) on [param land] to be in its way ([method ClearWay.lifts]); {} for a world with none.
static func lifts_of(world: Variant, lows: PackedVector3Array, highs: PackedVector3Array, land: Landform) -> Dictionary:
	var out := {}
	var said: Variant = (world as Dictionary).get("passes") if world is Dictionary else null
	if not has_spiral(world):
		return out
	var d: Dictionary = Schema.filled(said, SCHEMA)
	for i in (d["ways"] as Array).size():
		var w: Dictionary = d["ways"][i]
		if not (said["ways"][i] as Dictionary).has("spiral"):
			continue
		var s: Dictionary = w["spiral"]
		var mid := _place(s["at"], land if String(w["over"]) == "ground" else null)
		var least := INF
		var near := INF
		var far := 0.0
		for k in PLACES + 1:
			var here := _wound_at(s, float(k) / PLACES)
			near = minf(near, here[0])
			far = maxf(far, here[0])
			least = minf(least, here[2])
		var clear := ClearWay.new(mid, near, far, least)
		for j in lows.size():
			clear.add(lows[j], highs[j])
		if land != null:
			clear.ground(func(x: float, z: float) -> float: return land.height_at(x * 100.0, z * 100.0) * 0.01)
		out[w["key"]] = clear.lifts(PLACES + 1, func(x: float) -> Array: return _wound_at(s, x))
	return out


## Whether any way through world [param world] is a spiral.
static func has_spiral(world: Variant) -> bool:
	return (DataPath.at(world, ["passes", "ways"], []) as Array).any(func(w: Variant) -> bool:
		return w is Dictionary and (w as Dictionary).has("spiral"))


# Its way, PLACES + 1 places as far from one to the next all along (m).
static func _line(w: Dictionary, forms: Array[RoundForm], ground: Landform, streets: Array) -> PackedVector3Array:
	var pts := PackedVector3Array()
	for p: Variant in w["path"]:
		pts.append(_place(p, ground))
	if pts.is_empty() and (w["street"] as Array).size() == 2:
		pts = _street(w, streets)
		if pts.is_empty():
			return pts
	if pts.is_empty():
		var form := RoundForm.named(forms, String(w["form"]))
		if form == null:
			return pts
		var along := Layouts._v2(w, "along", Vector2(0.0, 1.0))
		for i in 41:
			var u := lerpf(along.x, along.y, i / 40.0)
			pts.append((form.middle(u) + Vector3.UP * form.radius(u) * float(w["high"])) * 0.01)
	var fine := PackedVector3Array()
	var n := pts.size()
	for i in n - 1:
		for k in 24:
			fine.append(pts[i].cubic_interpolate(pts[i + 1], pts[i - 1] if i > 0 else pts[i] * 2.0 - pts[i + 1],
				pts[i + 2] if i + 2 < n else pts[i + 1] * 2.0 - pts[i], k / 24.0))
	fine.append(pts[n - 1])
	var gone := PackedFloat32Array([0.0])
	for i in range(1, fine.size()):
		gone.append(gone[i - 1] + fine[i].distance_to(fine[i - 1]))
	var out := PackedVector3Array()
	var at := 0
	for k in PLACES + 1:
		var want := gone[-1] * k / PLACES
		while at < fine.size() - 2 and gone[at + 1] < want:
			at += 1
		out.append(fine[at].lerp(fine[at + 1], clampf((want - gone[at]) / maxf(gone[at + 1] - gone[at], 1e-6), 0.0, 1.0)))
	return out


## How far along its line a pass is (0 to 1), [param gone] (0 to 1) of the way through its turn: gently away and gently there,
## or, setting off over [param sets_off] of its turn, gathering speed from [const SETS_OFF_AT] of it and then steady to its end.
## The share of its steady speed a way that `sets_off` begins at: moving on from the one before, never standing.
const SETS_OFF_AT := 0.15


static func eased(gone: float, sets_off := 0.0) -> float:
	var x := clampf(gone, 0.0, 1.0)
	if sets_off > 0.0:
		var r := SETS_OFF_AT
		var v := 1.0 / (1.0 - sets_off * (1.0 - r) * 0.5)
		return v * (r * x + (1.0 - r) * x * x / (2.0 * sets_off)) if x < sets_off else v * (x - sets_off * (1.0 - r) * 0.5)
	return lerpf(x, x * x * (3.0 - 2.0 * x), 0.6)


## [method shot] at [param gone] of a pass [param lasts] seconds long, and past its end (a show played on past its own length):
## the eye goes on drawing away from what it looks at as fast as it was at the end, round the same look, never back.
static func on_past(gone: float, lasts: float, entry: Dictionary) -> EyeShot:
	if gone <= 1.0:
		return shot(gone, entry)
	var end := shot(1.0, entry)
	if entry.has("spiral"):
		# (a spiral winds on as it was going at its end: round at the same pace, out by as many times a second)
		var s: Dictionary = entry["spiral"]
		var h := 0.02
		var pace := (eased(1.0, float(entry.get("sets_off", 0.0))) - eased(1.0 - h, float(entry.get("sets_off", 0.0)))) / h
		var x := 1.0 + (gone - 1.0) * maxf(pace, 0.2)
		var last: Array = _wound_at(s, 1.0)
		var before: Array = _wound_at(s, 1.0 - h)
		var off := float(last[0]) \
			* exp(minf((log(maxf(float(last[0]), 1e-8)) - log(maxf(float(before[0]), 1e-8))) / h * (x - 1.0), ON_PAST_MOST))
		var round := deg_to_rad(float(s["begins"]) + 360.0 * float(s["turns"]) * x)
		var lifts: PackedFloat32Array = entry["lifts"]
		var a := deg_to_rad(float(last[2]) + (through(lifts, 1.0) if not lifts.is_empty() else 0.0))
		end.eye = end.at + Vector3(sin(round) * cos(a), sin(a), cos(round) * cos(a)) * off
		return end
	var before := shot(1.0 - minf(ON_PAST_S / lasts, 0.5), entry)
	var reach := end.eye.distance_to(end.at)
	var was := before.eye.distance_to(before.at)
	# (how much farther a second it was going as it ended, as a share)
	var rate := maxf(log(reach / maxf(was, 1e-6)) / minf(ON_PAST_S, lasts * 0.5), 0.0) if reach > 0.0 else 0.0
	var over := (gone - 1.0) * lasts
	end.eye = end.at + (end.eye - end.at) * exp(minf(rate * over, ON_PAST_MOST))
	return end


## Seconds before a pass's end its last speed is measured over ([method on_past]).
const ON_PAST_S := 1.5
## ...and the most it draws on past its end, as a power of e: it may be asked for long after, where a growth with no end is no
## number.
const ON_PAST_MOST := 6.0


## The shot of pass [param entry] ([method of]) [param gone] (0 to 1) of the way through its turn: at its place, gently away and
## gently there.
static func shot(gone: float, entry: Dictionary) -> EyeShot:
	var line: PackedVector3Array = entry["line"]
	var x := eased(gone, float(entry.get("sets_off", 0.0)))
	var eye := _wound(entry["spiral"], entry["look"], x, entry["lifts"]) if entry.has("spiral") else _on(line, x)
	var at: Vector3
	if entry.has("looks"):
		at = turned_through(entry["looks"], clampf(gone, 0.0, 1.0))
	elif entry.has("look"):
		at = entry["look"]
	else:
		var step := line[0].distance_to(line[1]) * PLACES
		var ahead := float(entry["ahead"]) * 0.01
		# (the mean of what lies ahead, so a bend is turned into and never snapped to)
		at = (_on(line, x + ahead * 0.6 / step) + _on(line, x + ahead / step) + _on(line, x + ahead * 1.4 / step)) / 3.0
	if entry.has("reveals"):
		at = _revealing(eye, at, entry["reveals"], float(entry["lens"]), gone)
	if at.distance_to(eye) < 1e-7:
		at = eye + Vector3.FORWARD
	var s := EyeShot.of(eye, at, float(entry["lens"]), float(entry["miniature"]))
	if entry.has("lamp"):
		var lamp: Dictionary = entry["lamp"]
		var until := float(lamp["until"]) * 0.01
		s.lamp = Color(String(lamp["color"])).srgb_to_linear() * float(lamp["bright"]) \
			* (1.0 - smoothstep(until * 0.12, until, at.distance_to(eye)))
	s.bokeh = float(entry.get("bokeh", 1.0))
	s.sharp = float(entry.get("sharp", 0.0))
	s.roll = rolled(entry.get("rolls", PackedFloat32Array()), gone)
	s.cleared = entry.has("spiral")
	return s


## How far a way of rolls [param rolls] (radians) has its frame turned [param gone] (0 to 1) of the way along it: one held,
## several turned through in order, each stretch eased.
static func rolled(rolls: PackedFloat32Array, gone: float) -> float:
	if rolls.is_empty():
		return 0.0
	if rolls.size() == 1:
		return rolls[0]
	var x := clampf(gone, 0.0, 1.0) * float(rolls.size() - 1)
	var i := mini(int(x), rolls.size() - 2)
	var u := x - float(i)
	return lerpf(rolls[i], rolls[i + 1], u * u * (3.0 - 2.0 * u))


# What the eye at `eye` looks at `gone` into its turn, turning from `at` toward `place` from REVEAL before its end till HELD
# before it ([constant REVEAL_SLOWS]: quick at first, slowing), then held, about the vertical, till `at` sits EDGE of the
# half-lens off the middle or `place` is in the middle, whichever comes first.
static func _revealing(eye: Vector3, at: Vector3, place: Vector3, lens: float, gone: float) -> Vector3:
	var s := clampf((gone - (1.0 - REVEAL)) / (REVEAL - HELD), 0.0, 1.0)
	var from := Vector2(at.x - eye.x, at.z - eye.z)
	var to := Vector2(place.x - eye.x, place.z - eye.z)
	if s <= 0.0 or from.length() < 1e-5 or to.length() < 1e-5:
		return at
	var apart := from.angle_to(to)
	var most := minf(absf(apart), deg_to_rad(lens) * 0.5 * EDGE)
	var turn := signf(apart) * most * log(1.0 + REVEAL_SLOWS * s) / log(1.0 + REVEAL_SLOWS)
	var flat := from.rotated(turn)
	return Vector3(eye.x + flat.x, at.y, eye.z + flat.y)


## What is looked at [param x] (0 to 1) of the way from the first of [param places] to the last, curving through those between.
static func turned_through(places: PackedVector3Array, x: float) -> Vector3:
	var last := places.size() - 1
	var i := mini(int(x * last), last - 1)
	return places[i].cubic_interpolate(places[i + 1], places[maxi(i - 1, 0)], places[mini(i + 2, last)], x * last - i)


# The place `x` of the way along `line`; past its end, straight on.
static func _on(line: PackedVector3Array, x: float) -> Vector3:
	var k := maxf(x, 0.0) * PLACES
	if k >= PLACES:
		return line[PLACES] + (line[PLACES] - line[PLACES - 4]) * (k - PLACES) / 4.0
	var i := int(k)
	return line[i].lerp(line[i + 1], k - i)
