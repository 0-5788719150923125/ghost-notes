extends RefCounted
class_name Conveyed

## Conveyed - an assembly line (`world.line`, [constant SCHEMA]): carriers in a row on a belt that steps them along one at a time,
## and a station where each in turn is given its load - dropped onto it from above, tumbling as it falls and slowing into the
## place the carrier holds it, then going on with it. Downstream of the station every carrier is loaded already; upstream none is.
## The world itself may be the first load ([WorldMoves]: its last key sets it on the station's carrier, and it rides on with it).
##
## The station's first load is seated at `first` of the show; each after it `every` seconds later, the belt stepping a carrier on
## `hold` seconds after each is seated, over `takes`. A line with an `arm` has it seat each load instead of dropping it: the arm
## lifts the top load off its feeder's stack, swings it over the station and sets it down ([method arm_at], two links bent at the
## elbow to reach where the hand is; its base stands still).
##
## A CARRIER MAY BE GIVEN SEVERAL LOADS IN STEPS (`then`): each step a load of its own, laid by an arm of its own `after` seconds
## after the line's own, on top of what is laid before it; the belt steps on once the last is seated. Every call that names a
## load or an arm takes the step's number (0 the line's own `load` and `arm`).
##
## Where the world is the first load it is the last step's load on the first carrier, the steps before it laid there from the
## start: its moves end on its seat and it rides on with the carrier ([WorldMoves]), or the last step's arm catches it where its
## moves end (`catch`, at `caught`) and sets it there ([method world_at]).
##
## A line may come to stand on ground (`ground`): a thing laid under it, its foot where it says from the station, seen from a
## moment on and coming in over a few seconds ([method ground_seen]), so what stood in the air stands on it at the end.
##
## Use: [method of] once the file is read (its lengths the model's, [TrueLengths]); [method carrier_at], [method load_at], [method
## arm_at] and [method feeder_at] at any moment, [method carriers] and [method loads] for which there are. Drawn by
## [ConveyedDrawn] from the set's things it names. Pure.
##
## Test: tests/world/world_moves_unit.gd.

const THING := {"type": "record", "fields": {
	"thing": {"type": "key", "default": "", "blurb": "The thing of the set it is (`member_27`...); none: not drawn."},
	"size": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How large it is drawn, [width, height, depth] (m): the thing stretched to it. None: as it was made."},
	"seat": {"type": "list", "length": true, "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "A load's: where on its carrier it sits, [x, y, z] from the middle of the carrier's foot (m), the load's own foot there."},
	"turn": {"type": "number", "min": -360.0, "max": 360.0, "default": 0.0,
		"blurb": "How far it is turned about the vertical (degrees)."}}}
## An arm that seats each load ([method arm_at]): its base, two links (each drawn along its own x from joint to joint, stretched
## to its length) and its hand, hung under the wrist; and the feeder its loads are stacked on.
const ARM := {"type": "record", "fields": {
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "Where the middle of the arm's foot stands, [x, y, z] (m). None: no arm, each load dropped."},
	"shoulder": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How high over its foot the arm's first joint is (m)."},
	"reach": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How long its two links are, [first, second] (m)."},
	"pick": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "Where the next load waits, the middle of its foot on top of its feeder's stack, [x, y, z] (m)."},
	"lift": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
		"blurb": "How high it raises a load over the stack and over its seat as it carries it (m)."},
	"seconds": {"type": "seconds", "min": 0.5, "max": 60.0, "default": 3.5,
		"blurb": "How long one pick and place takes, from over the stack to the load set down (s)."},
	"catch": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "Where the world is caught, a line whose world is its first load: where the world's own middle is, [x, y, z] (m) - its moves' last key ends there."},
	"caught": {"type": "fraction", "default": 0.0, "blurb": "How far into the show the arm catches the world, 0 to 1."},
	"grip": {"type": "number", "length": true, "min": -1.0e9, "max": 1.0e9, "default": 0.0,
		"blurb": "How far above the world's own middle the hand holds it (m)."},
	"base": THING, "upper": THING, "fore": THING, "hand": THING, "feeder": THING}}
## A step after the line's own load: another load laid on each carrier by an arm of its own.
## Where a step's arm works: its own station along the belt.
const STATION := {"type": "whole", "min": -12, "max": 12, "default": 0,
	"blurb": "How many carriers downstream of the line's station its arm works (negative: upstream): each carrier is given this step as the belt brings it there, so each arm works on a carrier of its own. The world, where it is a load, is set at the line's own station."}
const STEP := {"type": "record", "fields": {
	"load": THING,
	"arm": ARM,
	"after": {"type": "seconds", "min": 0.0, "max": 60.0, "default": 2.0,
		"blurb": "How long after the line's own load this one is seated on the same carrier (s)."},
	"station": STATION}}
## The ground a line comes to stand on ([method ground_at], [method ground_seen]).
const GROUND := {"type": "record", "fields": {
	"thing": {"type": "key", "default": "", "blurb": "The thing of the set it is; none: no ground."},
	"size": {"type": "list", "length": true, "of": {"type": "number"}, "default": [],
		"blurb": "How large it is drawn, [width, height, depth] (m). None: as it was made."},
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
		"blurb": "Where the middle of its foot stands from the station, [x, y, z] (m): its top where the belt and the arms stand."},
	"from": {"type": "fraction", "default": 1.0, "blurb": "How far into the show it is wholly there, 0 to 1."},
	"fade": {"type": "seconds", "min": 0.0, "max": 60.0, "default": 3.0,
		"blurb": "How long it takes to come before `from` (s)."}}}
const SCHEMA := {"type": "record",
	"blurb": "An assembly line ([Conveyed]): carriers stepped along a belt, each given a load dropped onto it at a station.",
	"fields": {
	"at": {"type": "list", "length": true, "of": {"type": "number"}, "required": true,
		"blurb": "The station: where the middle of a carrier's foot stands while it is given its load, [x, y, z] (m)."},
	"along": {"type": "vec2", "default": [1.0, 0.0], "blurb": "Which way the belt runs, [x, z]."},
	"pitch": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "required": true,
		"blurb": "How far apart the carriers stand along the belt (m)."},
	"first": {"type": "fraction", "required": true,
		"blurb": "How far into the show the first load is seated at the station, 0 to 1."},
	"shows": {"type": "fraction", "default": 0.0,
		"blurb": "How far into the show the line is first seen, 0 to 1: before it, nothing of it is drawn."},
	"every": {"type": "seconds", "min": 1.0, "max": 120.0, "default": 6.0,
		"blurb": "How long after one load is seated the next is (s)."},
	"hold": {"type": "seconds", "min": 0.0, "max": 60.0, "default": 1.5,
		"blurb": "How long a load sits at the station before the belt steps it on (s)."},
	"takes": {"type": "seconds", "min": 0.2, "max": 60.0, "default": 2.0,
		"blurb": "How long a step of the belt takes (s): it never takes longer than leaves the next load a second."},
	"loads": {"type": "whole", "min": 0, "max": 12, "default": 3,
		"blurb": "How many loads come after the first, each dropped onto the next carrier."},
	"world": {"type": "toggle", "default": false,
		"blurb": "Whether the world itself is the first load: its moves end on the station's carrier, and it goes on with it."},
	"before": {"type": "whole", "min": 0, "max": 12, "default": 3,
		"blurb": "How many carriers stand downstream of the station from the start, each loaded already."},
	"after": {"type": "whole", "min": 0, "max": 12, "default": 3,
		"blurb": "How many empty carriers wait upstream past those that will be loaded."},
	"rest": {"type": "number", "length": true, "min": -1.0e9, "max": 1.0e9, "default": 0.0,
		"blurb": "Where the world is the first load: how far above its seat the world's own middle stands once it is set there (m)."},
	"carrier": THING,
	"load": THING,
	"belt": THING,
	"arm": ARM,
	"ground": GROUND,
	"station": STATION,
	"then": {"type": "list", "of": STEP, "default": [],
		"blurb": "Loads laid on each carrier after its own, in order, each by an arm of its own (a frame, then the chip it holds)."},
	"drop": {"type": "record", "fields": {
		"height": {"type": "number", "length": true, "min": 0.0, "max": 1.0e9, "default": 0.0,
			"blurb": "How far above its seat a load is let go (m)."},
		"seconds": {"type": "seconds", "min": 0.2, "max": 60.0, "default": 3.0, "blurb": "How long it falls (s)."},
		"turns": {"type": "list", "of": {"type": "number"}, "default": [0.0, 0.0, 0.0],
			"blurb": "How far it tumbles as it falls, [x, y, z] (degrees), slowing into its seat: 360 about x a whole flip."}}}}}


## A line, read: where its station is, which way its belt runs, and when everything on it happens.
class Plan:
	extends RefCounted
	var at := Vector3.ZERO
	var along := Vector3.RIGHT
	var pitch := 1.0
	var first := 0.0
	var shows := 0.0
	var every := 6.0
	var hold := 1.5
	var takes := 2.0
	var loads := 3
	var world := false
	var before := 3
	var after := 3
	var carrier := {}
	var belt := {}
	var height := 0.0
	var falls := 3.0
	var turns := Vector3.ZERO
	var rest := 0.0
	## The line's own step's load and arm ([member steps] 0): the arm, where there is one, `{at, shoulder, reach: Vector2, pick,
	## lift, seconds, catch, caught, grip}` and its things (`{thing, size, turn}` each), as [method of] reads them; empty for
	## none.
	var load := {}
	var arm := {}
	## Every step, the line's own first: `{load, arm, after, station}`.
	var steps: Array[Dictionary] = []
	## The ground it comes to stand on, `{thing, size, at, from, fade}` with its lengths the model's; empty for none.
	var ground := {}

	## The last step's number.
	func last() -> int:
		return steps.size() - 1

	## The first carrier an arm lays a load on: the world's carrier has its loads already.
	func first_laid() -> int:
		return 1 if world else 0

	## How many carriers downstream of the line's station step [param s]'s arm works.
	func station(s: int) -> int:
		return int(steps[s].get("station", 0))

	## Whether step [param s]'s load is on carrier [param j] from the start: past its station before the first is seated, or
	## under the world.
	func laid_before(j: int, s: int) -> bool:
		return j + station(s) < 0 or (world and j == 0 and s < last())

	## The carriers step [param s]'s arm lays a load on, first and last: those brought to its station from the first seating on.
	func laid_by(s: int) -> Vector2i:
		return Vector2i(maxi(first_laid(), -station(s)), loads - station(s))

	## When step [param s]'s arm reaches load [param k] over the stack, has it in hand, and sets it down (show time, s).
	func picked(k: int, length: float, s := 0) -> Vector3:
		var at := seated(k, length, s)
		var c := float(steps[s]["arm"]["seconds"])
		return Vector3(at - c, at - c * 0.78, at)

	## Whether the last step's arm catches the world and seats it.
	func catches() -> bool:
		var a: Dictionary = steps[last()]["arm"]
		return world and not a.is_empty() and a.get("catch") is Vector3

	## Show time step [param s]'s load on carrier [param k] is seated, at its own station (s).
	func seated(k: int, length: float, s := 0) -> float:
		return first * length + float(k + station(s)) * every + float(steps[s]["after"])

	## How far the belt has gone at show time [param t] (m): a pitch once each carrier's last load is seated and held.
	func gone(t: float, length: float) -> float:
		var d := 0.0
		for k in loads + 1:
			var laid := first * length + float(k) * every + float(steps[last()]["after"])
			d += pitch * WorldMoves.eased((t - laid - hold) / takes, "smooth")
		return d

	## How far the station's first carrier has gone on from the station at show time [param t] (m).
	func carried(t: float, length: float) -> Vector3:
		return along * gone(t, length)


## The line [param said] (`world.line` as read, its lengths the model's centimeters), null where there is none.
static func of(said: Variant) -> Plan:
	if not said is Dictionary or (said as Dictionary).is_empty():
		return null
	var d: Dictionary = Schema.filled(said, SCHEMA)
	var p := Plan.new()
	p.at = _vec3(d["at"]) * 0.01
	var dir := Vector2(float(d["along"][0]), float(d["along"][1]))
	p.along = Vector3(dir.x, 0.0, dir.y).normalized() if dir.length() > 1e-6 else Vector3.RIGHT
	p.pitch = maxf(float(d["pitch"]) * 0.01, 1e-3)
	p.first = float(d["first"])
	p.shows = float(d["shows"])
	p.every = float(d["every"])
	p.rest = float(d["rest"]) * 0.01
	p.loads = int(d["loads"])
	p.world = bool(d["world"])
	p.before = int(d["before"])
	p.after = int(d["after"])
	for k: String in ["carrier", "belt"]:
		p.set(k, _thing(d.get(k, {})))
	var drop: Dictionary = Schema.filled(d.get("drop", {}), (SCHEMA["fields"] as Dictionary)["drop"])
	p.height = float(drop["height"]) * 0.01
	p.falls = float(drop["seconds"])
	p.turns = _vec3(drop["turns"])
	p.steps.append({"load": _thing(d.get("load", {})), "arm": _arm(d.get("arm", {}), p.every), "after": 0.0,
		"station": int(d["station"])})
	var g: Dictionary = Schema.filled(d.get("ground") if d.get("ground") is Dictionary else {}, GROUND)
	if not String(g["thing"]).is_empty():
		p.ground = {"thing": String(g["thing"]), "size": _vec3(g["size"]) * 0.01, "at": _vec3(g["at"]) * 0.01,
			"from": float(g["from"]), "fade": float(g["fade"]), "turn": 0.0}
	for said_step: Variant in d["then"]:
		var st: Dictionary = Schema.filled(said_step, STEP)
		p.steps.append({"load": _thing(st.get("load", {})), "arm": _arm(st.get("arm", {}), p.every),
			"after": clampf(float(st["after"]), 0.0, p.every - 1.2), "station": int(st["station"])})
	p.load = p.steps[0]["load"]
	p.arm = p.steps[0]["arm"]
	# (the belt steps on once the last load is seated and held, and is still again before the next carrier's first)
	var laid := float(p.steps[p.last()]["after"])
	p.hold = clampf(float(d["hold"]), 0.0, maxf(p.every - laid - 1.0, 0.0))
	p.takes = clampf(float(d["takes"]), 0.2, maxf(p.every - laid - p.hold - 1.0, 0.2))
	return p


# A thing as written, its lengths the model's.
static func _thing(said: Variant) -> Dictionary:
	var t: Dictionary = Schema.filled(said if said is Dictionary else {}, THING)
	return {"thing": String(t["thing"]), "size": _vec3(t["size"]) * 0.01, "seat": _vec3(t["seat"]) * 0.01,
		"turn": float(t["turn"])}


# An arm as written, its lengths the model's, on a line that seats a carrier's loads every `every` seconds: {} for none.
static func _arm(said: Variant, every: float) -> Dictionary:
	var arm: Dictionary = Schema.filled(said if said is Dictionary else {}, ARM)
	var reach: Array = arm["reach"]
	if not ((arm["at"] as Array).size() == 3 and reach.size() == 2 and (arm["pick"] as Array).size() == 3):
		return {}
	var out := {"at": _vec3(arm["at"]) * 0.01, "shoulder": float(arm["shoulder"]) * 0.01,
		"reach": Vector2(float(reach[0]), float(reach[1])) * 0.01, "pick": _vec3(arm["pick"]) * 0.01,
		"lift": float(arm["lift"]) * 0.01, "seconds": minf(float(arm["seconds"]), every - 0.2),
		"caught": float(arm["caught"]), "grip": float(arm["grip"]) * 0.01}
	if (arm["catch"] as Array).size() == 3:
		out["catch"] = _vec3(arm["catch"]) * 0.01
	for k: String in ["base", "upper", "fore", "hand", "feeder"]:
		var t: Dictionary = Schema.filled(arm.get(k, {}), THING)
		out[k] = {"thing": String(t["thing"]), "size": _vec3(t["size"]) * 0.01, "turn": float(t["turn"])}
	return out


## What is wrong with the line [param said] beside its shape: a line each.
static func problems(said: Variant, at: String) -> PackedStringArray:
	var out := PackedStringArray()
	if not said is Dictionary:
		return out
	var d: Dictionary = said
	if not (d.get("at") is Array and (d["at"] as Array).size() == 3):
		out.append("%s.at: one place, [x, y, z]" % at)
	for k: String in ["carrier", "load"]:
		if String(DataPath.at(d, [k, "thing"], "")).is_empty():
			out.append("%s.%s.thing: none named, so none is drawn" % [at, k])
	var then: Variant = d.get("then", [])
	if then is Array:
		var before := 0.0
		for i in (then as Array).size():
			var st: Variant = (then as Array)[i]
			if not st is Dictionary:
				continue
			if String(DataPath.at(st, ["load", "thing"], "")).is_empty():
				out.append("%s.then[%d].load.thing: none named, so none is drawn" % [at, i])
			var after := float((st as Dictionary).get("after", 2.0))
			if after < before:
				out.append("%s.then[%d].after: %.1f s, before the step ahead of it (%.1f s): steps are laid in order"
					% [at, i, after,
					before])
			before = after
	return out


## The carriers' numbers on [param p], downstream first: carrier 0 is the first seated at the station, those below 0 loaded from
## the start.
static func carriers(p: Plan) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j in range(-p.before, p.loads + 1 + p.after):
		out.append(j)
	return out


## The numbers of the carriers given step [param s]'s load on [param p]: each downstream of the station, then each seated there
## (the first left out of the last step where the world is that load).
static func loads(p: Plan, s := 0) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j in range(-p.before, p.loads - p.station(s) + 1):
		if j == 0 and p.world and s == p.last():
			continue
		out.append(j)
	return out


## Where the middle of carrier [param j]'s foot stands at show time [param t] (m), and how it is turned.
static func carrier_at(p: Plan, j: int, t: float, length: float) -> Transform3D:
	var at := p.at + p.along * (p.gone(t, length) - float(j) * p.pitch)
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(p.carrier["turn"]))), at)


## Where the middle of the foot of step [param s]'s load on carrier [param j] is at show time [param t] (m), and how it is turned:
## on its carrier once it is seated, falling onto it before, and nowhere (null) before it is let go.
static func load_at(p: Plan, j: int, t: float, length: float, s := 0) -> Variant:
	var ld: Dictionary = p.steps[s]["load"]
	var on := carrier_at(p, j, t, length)
	var seat := on * (ld["seat"] as Vector3)
	var own := Basis(Vector3.UP, deg_to_rad(float(ld["turn"]) + float(p.carrier["turn"])))
	if p.laid_before(j, s):
		return Transform3D(own, seat)
	if not (p.steps[s]["arm"] as Dictionary).is_empty():
		return _armed(p, j, t, length, seat, own, s)
	var gone := t - (p.seated(j, length, s) - p.falls)
	if gone < 0.0:
		return null
	var u := clampf(gone / p.falls, 0.0, 1.0)
	if u >= 1.0:
		return Transform3D(own, seat)
	# (it falls as a dropped thing does, gathering speed; its tumbling slows into the seat)
	var left := 1.0 - u
	var tumble := Basis.from_euler(p.turns * (PI / 180.0) * left * left, EULER_ORDER_YXZ)
	return Transform3D(tumble * own, seat + Vector3.UP * p.height * (1.0 - u * u))


## Where the world's own middle is at show time [param t] (m) while the arm has it or once it is seated, carried on with the line
## after; null before the arm catches it (its moves have it then), or where the arm catches none.
static func world_at(p: Plan, t: float, length: float) -> Variant:
	var w := p.last()
	if not p.catches() or t < float(p.steps[w]["arm"]["caught"]) * length:
		return null
	if t < p.seated(0, length, w):
		return (arm_at(p, t, length, w)["hand"] as Transform3D).origin - Vector3.UP * float(p.steps[w]["arm"]["grip"])
	return world_seat(p, length) + p.carried(t, length)


## Where the world's own middle stands once seated on the first carrier, before the belt steps it on (m): where its moves end.
static func world_seat(p: Plan, length: float) -> Vector3:
	var w := p.last()
	return carrier_at(p, 0, p.seated(0, length, w), length) * (p.steps[w]["load"]["seat"] as Vector3) + Vector3.UP * p.rest


# Step `s`'s load on carrier `j` of a line with an arm at `t`: on its feeder's stack, the top one at the pick, until the arm takes
# it; in the arm's hand while it carries it; on its seat (`seat`) once set down.
static func _armed(p: Plan, j: int, t: float, length: float, seat: Vector3, own: Basis, s: int) -> Variant:
	var when := p.picked(j, length, s)
	if t >= when.z:
		return Transform3D(own, seat)
	var high := (p.steps[s]["load"]["size"] as Vector3).y
	if t >= when.y:
		return Transform3D(own, (arm_at(p, t, length, s)["hand"] as Transform3D).origin - Vector3.UP * high)
	var taken := 0
	var by := p.laid_by(s)
	for k in range(by.x, by.y + 1):
		if t >= p.picked(k, length, s).y:
			taken += 1
	return Transform3D(own, (p.steps[s]["arm"]["pick"] as Vector3) - Vector3.UP * high * 1.15 * float(j - by.x - taken))


## Where the hand of step [param s]'s arm is over the show: the keys it goes through, `[[time, place], ...]` in order, the place
## where the hand's foot is - for the world, waiting low over the stack, swung up and in over where it is caught, giving under it
## and carrying it to its seat; for each load after, over the stack, down to its top load, up, over the station, down to its seat
## and back up.
static func hand_keys(p: Plan, length: float, s := 0) -> Array:
	var a: Dictionary = p.steps[s]["arm"]
	var ld: Dictionary = p.steps[s]["load"]
	var pick: Vector3 = a["pick"]
	var up := Vector3.UP
	var lift := up * float(a["lift"])
	var high := (ld["size"] as Vector3).y
	var c := float(a["seconds"])
	var keys: Array = []
	if s == p.last() and p.catches():
		var held := up * float(a["grip"])
		var caught := float(a["caught"]) * length
		var at: Vector3 = (a["catch"] as Vector3) + held
		var seat := world_seat(p, length) + held
		var at0 := p.seated(0, length, s)
		var aside := (at - (a["at"] as Vector3)) * Vector3(1.0, 0.0, 1.0)
		aside = aside.normalized() * float(a["lift"]) if aside.length() > 1e-4 else Vector3.ZERO
		keys.append_array([[caught - 2.6, pick + up * high + lift], [caught - 0.7, at - aside + lift * 0.3], [caught, at],
			[caught + 0.3, at - up * float(a["lift"]) * 0.15], [caught + 0.9, at + lift * 0.2],
			[at0 - (at0 - caught) * 0.3, seat + lift], [at0, seat], [at0 + 0.6, seat + lift]])
	var by := p.laid_by(s)
	for k in range(by.x, by.y + 1):
		var when := p.picked(k, length, s)
		var seat := carrier_at(p, k, when.z, length) * (ld["seat"] as Vector3) + up * high
		keys.append_array([[when.x, pick + up * high + lift], [when.y, pick + up * high],
			[when.y + c * 0.18, pick + up * high + lift], [when.z - c * 0.22, seat + lift], [when.z, seat],
			[when.z + c * 0.15, seat + lift]])
	return keys


## Where step [param s]'s arm is at show time [param t] (m): `{base, upper, fore, hand}` - the middle of the foot of each, turned
## as it is (a link's x running from its joint to the next; the base as it stands, never turned with the arm) - and `long`, each
## link's length.
static func arm_at(p: Plan, t: float, length: float, s := 0) -> Dictionary:
	var a: Dictionary = p.steps[s]["arm"]
	var keys := hand_keys(p, length, s)
	var hand: Vector3 = (a["pick"] as Vector3) + Vector3.UP * ((p.steps[s]["load"]["size"] as Vector3).y + float(a["lift"]))
	if not keys.is_empty():
		hand = keys[0][1]
		for i in keys.size():
			if t >= float(keys[i][0]):
				hand = keys[i][1]
				if i + 1 < keys.size() and t < float(keys[i + 1][0]):
					var u := (t - float(keys[i][0])) / maxf(float(keys[i + 1][0]) - float(keys[i][0]), 1e-3)
					hand = (keys[i][1] as Vector3).lerp(keys[i + 1][1], WorldMoves.eased(u, "smooth"))
	var hand_high := (a["hand"]["size"] as Vector3).y
	var wrist := hand + Vector3.UP * hand_high
	var foot: Vector3 = a["at"]
	var shoulder := foot + Vector3.UP * float(a["shoulder"])
	var flat := Vector3(wrist.x - shoulder.x, 0.0, wrist.z - shoulder.z)
	var dir := flat.normalized() if flat.length() > 1e-4 else Vector3.RIGHT
	var yaw := Basis(Vector3.UP, atan2(-dir.z, dir.x))
	var reach: Vector2 = a["reach"]
	var dy := wrist.y - shoulder.y
	var far := clampf(Vector2(flat.length(), dy).length(), absf(reach.x - reach.y) + 1e-3, reach.x + reach.y - 1e-3)
	# (bent at the elbow, the elbow up, as two links reach a point no further than both)
	var rise := atan2(dy, flat.length()) \
		+ acos(clampf((reach.x * reach.x + far * far - reach.y * reach.y) / (2.0 * reach.x * far), -1.0, 1.0))
	var elbow := shoulder + (dir * cos(rise) + Vector3.UP * sin(rise)) * reach.x
	var reached := elbow + (wrist - elbow).normalized() * reach.y
	return {"base": Transform3D(Basis(Vector3.UP, deg_to_rad(float(a["base"]["turn"]))), foot),
		"upper": _link(shoulder, elbow, a["upper"]),
		"fore": _link(elbow, reached, a["fore"]), "hand": Transform3D(yaw, reached - Vector3.UP * hand_high),
		"long": Vector2(shoulder.distance_to(elbow), elbow.distance_to(reached))}


# A link from `from` to `to`: its x along it, the middle of its foot half its height under the line between them.
static func _link(from: Vector3, to: Vector3, thing: Dictionary) -> Transform3D:
	var x := (to - from).normalized()
	var z := x.cross(Vector3.UP)
	z = z.normalized() if z.length() > 1e-4 else Vector3.BACK
	var y := z.cross(x)
	return Transform3D(Basis(x, y, z), (from + to) * 0.5 - y * (thing["size"] as Vector3).y * 0.5)


## Where the middle of the foot of step [param s]'s feeder stands (m): under the stack its arm picks from, its top just under the
## bottom load.
## Where [param p]'s ground stands: the middle of its foot, turned with the belt.
static func ground_at(p: Plan) -> Transform3D:
	var across := p.along.cross(Vector3.UP)
	return Transform3D(Basis(p.along, Vector3.UP, across), p.at + (p.ground.get("at", Vector3.ZERO) as Vector3))


## How much of [param p]'s ground is there at [param t] of a show [param length] seconds long: 0 before it comes, 1 from `from`,
## eased between over `fade`; 0 with none.
static func ground_seen(p: Plan, t: float, length: float) -> float:
	if p.ground.is_empty():
		return 0.0
	var whole := float(p.ground["from"]) * length
	var fade := float(p.ground["fade"])
	if fade <= 0.0:
		return 1.0 if t >= whole else 0.0
	return smoothstep(whole - fade, whole, t)


static func feeder_at(p: Plan, s := 0) -> Transform3D:
	var a: Dictionary = p.steps[s]["arm"]
	var high := (p.steps[s]["load"]["size"] as Vector3).y
	var by := p.laid_by(s)
	var top := (a["pick"] as Vector3) - Vector3.UP * high * (1.15 * float(maxi(by.y - by.x, 0)) + 0.05)
	var feeder: Dictionary = a["feeder"]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(float(feeder["turn"]))), top - Vector3.UP * (feeder["size"] as Vector3).y)


## The belt under [param p]'s carriers, its own x along the belt: the middle of its foot, its top where the carriers stand, and
## how long it is (m) - from past the last carrier downstream to past the last upstream.
static func belt_at(p: Plan) -> Array:
	# (carrier j stands -j pitches along the belt from the station, downstream +, and is stepped on a pitch for every load)
	var ends := Vector2(-float(p.loads + p.after + 1) * p.pitch, float(p.before + p.loads + 2) * p.pitch)
	var middle := p.at + p.along * ((ends.x + ends.y) * 0.5) - Vector3.UP * (p.belt["size"] as Vector3).y
	var across := p.along.cross(Vector3.UP)
	return [Transform3D(Basis(p.along, Vector3.UP, across), middle), ends.y - ends.x]


## The transform that draws thing [param box] (as made, m) at [param size] (m; zero: as made) with the middle of its foot at
## [param foot].
static func fitted(box: AABB, size: Vector3, foot: Transform3D) -> Transform3D:
	var k := Vector3.ONE
	if size.x > 0.0 and size.y > 0.0 and size.z > 0.0:
		k = Vector3(size.x / maxf(box.size.x, 1e-6), size.y / maxf(box.size.y, 1e-6), size.z / maxf(box.size.z, 1e-6))
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	return foot * Transform3D(Basis.from_scale(k), -base * k)


static func _vec3(v: Variant) -> Vector3:
	var a: Array = v if v is Array else []
	return Vector3(float(a[0]), float(a[1]), float(a[2])) if a.size() == 3 else Vector3.ZERO
