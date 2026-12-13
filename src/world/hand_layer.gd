extends WorkMember
class_name HandLayer

## HandLayer - the layer of a kind of thing hands nobody sees work, or of the tool they bring: what lays a verb's law ([VerbLaws])
## on it as an act is made ([method Work.motion]: static, pure on the act and the set's `geo`, a worker's) and, joined to the
## work as a member ([method HandsWork.layers]), what it draws on its thing each frame in the work's own frame ([method
## WorkMember.work_tick], from the hands' holds, [method HandsWork.hold_at]).
##
## WHAT THE HANDS WORK IS THE SET'S ([method hands_of]: the things, which of them each verb takes and the tools a hand brings, its
## definition's [HandsPart], handed in with the set's `geo`), and a thing's layer goes by its KIND ([constant SURFACES]) - a
## `ball`, a `body`, a `pair` or a `held` - never by its name. A verb a hand brings a tool for (`tools`) is laid by the tool's
## layer ([constant TOOL]) on a kind a tool sweeps; else by the verb's own way where its row names one (`lays`), else by the
## kind's `on` ([method laid_by]).
##
## WHAT IS MEASURED IS READ HERE, by kind ([method HandsPart.measure] makes it): the ball ([method ball_of]), the pair ([method
## pair_at]), each tool ([method tool_at]), each thing held up (`held`).
##
## Test: tests/studio/studio_script_check.gd; on another set, tests/world/hands_set_unit.gd.

## How long a thing a hand brings takes to come and to go back (s: unhurried, as ASMR is), and a pair in both hands, one after
## the other.
const COME := 2.2
const GO := 2.2
const PAIR_COME := 3.0
const PAIR_GO := 3.0
## What a verb is laid on, by the kind of thing it is done to (its row's `kind`, [method kind_of]): each its own layer
## (`script`), how long it takes to be brought and taken back where a hand must bring it first (`come`, `go`, s), and whether a
## tool a hand brings sweeps it (`swept`).
const SURFACES := {
	"ball": {"label": "A ball", "script": "res://src/world/ball_surface.gd", "come": 0.0, "go": 0.0, "swept": true,
		"blurb": "A soft round thing in its place: the motion laid over its fur, the strands parted where a hand presses."},
	"pair": {"label": "A pair", "script": "res://src/world/pair_surface.gd", "come": PAIR_COME, "go": PAIR_GO,
		"blurb": "Two things held up together: one carried on the other, the motion between them."},
	"body": {"label": "A body", "script": "res://src/world/body_surface.gd", "come": 0.0, "go": 0.0, "swept": true,
		"blurb": "Any hard thing in its place: the motion laid on its surface where the hand reaches it."},
	"held": {"label": "A piece", "script": "res://src/world/held_piece.gd", "come": COME, "go": GO,
		"blurb": "A thing a hand brings out, holds up in view and puts back: what is in it sloshes as it moves."},
}
## The layer of a tool a hand brings, swept over what it works.
const TOOL := "res://src/world/swept_tool.gd"
## The least an act's own work lasts (s).
const WORK_LEAST := 1.2
## How a carry eases ([method carry]: brought, most of the way covered early and the last of it drifted in).
const CARRY_EASE := 1.8

## The hands whose holds the layer draws (weak: the hands hold their layers).
var hands_work: HandsWork:
	get:
		return null if _hands_ref == null else _hands_ref.get_ref() as HandsWork
	set(v):
		_hands_ref = null if v == null else weakref(v)
var _hands_ref: WeakRef = null


## Kind [param kind]'s row ([constant SURFACES]): a body's for any other.
static func surface_row(kind: String) -> Dictionary:
	return SURFACES[kind] if SURFACES.has(kind) else SURFACES["body"]


## The layer of the kind of thing [param kind]: what lays a verb's law on it.
static func surface_of(kind: String) -> Script:
	return load(String(surface_row(kind)["script"])) as Script


## What lays verb [param verb] on a thing of kind [param kind] on set [param geo]: `[layer, way]` - a brought tool's sweep, else
## the verb's own way on the kind's layer, else its `on`.
static func laid_by(geo: Dictionary, verb: String, kind: String) -> Array:
	if brings(geo, verb) and bool(surface_row(kind).get("swept", false)):
		return [load(TOOL) as Script, "sweep"]
	var lays := String((VerbLaws.VERBS[verb] as Dictionary).get("lays", ""))
	return [surface_of(kind), lays if not lays.is_empty() else "on"]


# --- what the hands work: the set's ----------------------------------------------------------------------------------------

## What the hands work in the set [param geo] ([HandsPart]: `things`, `takes`, `tools`), {} where it says none.
static func hands_of(geo: Dictionary) -> Dictionary:
	return geo["hands"] if geo.get("hands") is Dictionary else {}


## Thing [param thing]'s row ({} where the set has no such thing).
static func row_of(geo: Dictionary, thing: String) -> Dictionary:
	var things: Dictionary = hands_of(geo).get("things", {})
	return things[thing] if things.get(thing) is Dictionary else {}


## Thing [param thing]'s surface's kind: `ball`, `body`, `pair` or `held`.
static func kind_of(geo: Dictionary, thing: String) -> String:
	return String(row_of(geo, thing).get("kind", "body"))


## Whether thing [param thing] is the ball or sits in its reach (`in_ball`): what is struck there is carried to the listener, and
## a tool's hard parts kept out of the fur round it.
static func in_ball(geo: Dictionary, thing: String) -> bool:
	return kind_of(geo, thing) == "ball" or bool(row_of(geo, thing).get("in_ball", false))


## The thing verb [param verb] works where its mark names none: the first it takes ("" where it takes none).
static func own_thing(geo: Dictionary, verb: String) -> String:
	var takes: Array = (hands_of(geo).get("takes", {}) as Dictionary).get(verb, [])
	return String(takes[0]) if not takes.is_empty() else ""


## The two roles the set's pair is (`holds`: the one carried on top, then the one under it), ["", ""] where it has none.
static func pair_of(geo: Dictionary) -> Array:
	var things: Dictionary = hands_of(geo).get("things", {})
	for k: Variant in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return (things[k] as Dictionary).get("holds", ["", ""])
	return ["", ""]


## The pair's own name in the set ("" where it has none).
static func pair_thing(geo: Dictionary) -> String:
	var things: Dictionary = hands_of(geo).get("things", {})
	for k: Variant in things:
		if String((things[k] as Dictionary).get("kind", "")) == "pair":
			return String(k)
	return ""


## Whether a hand brings a tool to do verb [param verb] (`tools`).
static func brings(geo: Dictionary, verb: String) -> bool:
	return (hands_of(geo).get("tools", {}) as Dictionary).has(verb)


## The role of the thing verb [param verb] is done with where a hand brings one (`tools`), else the verb's own name.
static func tool_role(geo: Dictionary, verb: String) -> String:
	return String((hands_of(geo).get("tools", {}) as Dictionary).get(verb, verb))


## The tool verb [param verb] is done with as the set measures it ([method HandsPart.measure]): `{length, tip, hard, box, hair}` -
## how far out its working end is (m) and where in its own space (`tip`, none where its make says none), its hard parts as
## capsules, their box, and how long its hairs are (0 for a tool with none).
static func tool_at(geo: Dictionary, verb: String) -> Dictionary:
	var tools: Dictionary = geo.get("tools", {})
	return tools[verb] if tools.get(verb) is Dictionary else {}


## Where the working end of the tool verb [param verb] is done with is in its own space, as a hand holds it.
static func tip_at(geo: Dictionary, verb: String) -> Vector3:
	var tool := tool_at(geo, verb)
	return tool.get("tip", Vector3(0.0, float(tool.get("length", 0.0)), 0.0))


## The verb a hand brings role [param role] for ("" where none): the first that names it.
static func verb_of_tool(geo: Dictionary, role: String) -> String:
	var tools: Dictionary = hands_of(geo).get("tools", {})
	for v: Variant in tools:
		if String(tools[v]) == role:
			return String(v)
	return ""


## The ball as the set measures it: `{r, fur, out, at}` - its radius, how long its fur is and how far out it reaches (m), and its
## middle (none where no make stands: it is round the listener then). {} where it has none.
static func ball_of(geo: Dictionary) -> Dictionary:
	return geo["ball"] if geo.get("ball") is Dictionary else {}


## Where on the ball a hand is (world): [param v] from its middle (the listener's frame, m) - the ball's own middle, which may
## stand off the listener.
static func on_ball(geo: Dictionary, v: Vector3) -> Vector3:
	var lis: Transform3D = geo["listener"]
	var at: Variant = ball_of(geo).get("at")
	return (at as Vector3) + lis.basis * v if at is Vector3 else lis * v


## The pair as the set measures it: `{box, face}` - one's box in its own space, and the middle of the face worked and struck.
static func pair_at(geo: Dictionary) -> Dictionary:
	return geo["pair"] if geo.get("pair") is Dictionary else {}


## What does [param act]: the tool its mark names, else [param own].
static func tool_of(act: Dictionary, own: String) -> String:
	var t := String(act.get("tool", ""))
	return t if not t.is_empty() else own


# --- taps ----------------------------------------------------------------------------------------------------------------

## Act [param act] tapped on [param thing] in rolls of verb [param verb]'s taps ([constant VerbLaws.VERBS]: [method
## VerbLaws.taps], quicker by its pace, harder by its press), landing where the layer [param surface] of what it is done to says
## (its `tap_spot`: `{at, body, on}`, or `each` where a tap at a time lands; `on` what it is made of, where not its row's
## `material`) - each heard there, by the verb's own tool or what the thing's row says taps it (`tapped_by`), a strike on the ball
## or what is in its reach carried through it to the listener.
static func taps_on(act: Dictionary, verb: String, thing: String, secs: float, geo: Dictionary, out: Dictionary,
	surface: Script) -> void:
	var seed := int(act.get("seed", 1))
	var lis: Transform3D = geo["listener"]
	var tool := tool_of(act, String(row_of(geo, thing).get("tapped_by", VerbLaws.VERBS[verb]["tool"])))
	var kind := kind_of(geo, thing)
	var o: Dictionary = (VerbLaws.VERBS[verb]["taps"] as Dictionary).duplicate()
	for p: Variant in act.get("paces", []):
		o["rate"] = float(o["rate"]) * float((VerbLaws.PACES.get(String(p), {}) as Dictionary).get("pace", 1.0))
	o["speed"] = float(o["speed"]) * float((VerbLaws.PRESSES.get(String(act.get("press", "")), {}) as Dictionary).get("press",
		1.0))
	# (what is brought first - the pair, a piece - is tapped once it is held)
	var kept := surface_row(kind)
	var come := float(kept["come"])
	var go := float(kept["go"])
	var start := come
	var work := maxf(secs - come - (0.0 if bool(act["_open"]) else go), WORK_LEAST)
	var tp := VerbLaws.taps(seed, work, o)
	var hits: Array = tp["hits"]
	var spot: Dictionary = surface.call("tap_spot", act, thing, geo, out, tp, work, seed)
	var material := String(spot.get("on", row_of(geo, thing)["material"]))
	for h: Variant in hits:
		var at_w: Vector3 = (spot["each"] as Callable).call(float(h["t"])) if spot.has("each") else spot["at"]
		var at_l: Vector3 = lis.affine_inverse() * at_w
		var hit := {"t": float(h["t"]) + start, "speed": float(h["speed"]), "on": material, "by": tool,
			"at": [at_l.x, at_l.y, at_l.z]}
		# a strike in the ball's reach is carried through it to the listener
		if in_ball(geo, thing):
			hit["handling"] = true
		if spot.get("body") != null:
			hit["body"] = spot["body"]
		(out["sound"]["hits"] as Array).append(hit)


# --- where a body is worked ----------------------------------------------------------------------------------------------

## A hard thing's surface where it is worked: its point, which way is out of it, and which way the strokes run along it.
static func spot_of(thing: String, geo: Dictionary) -> Dictionary:
	var row := row_of(geo, thing)
	var lis: Transform3D = geo["listener"]
	return {"at": geo.get(String(row.get("at", "")), lis.origin), "normal": way(geo, row.get("normal", "y")),
		"along": way(geo, row.get("along", "x"))}


## A way named by a row: a vector (`[x, y, z]`), `x`, `y` or `z` (the listener's axes), else what the set measured by that name.
static func way(geo: Dictionary, v: Variant) -> Vector3:
	if v is Array:
		return FormatPart.as_vec3(v)
	var lis: Transform3D = geo["listener"]
	match String(v):
		"x":
			return lis.basis.x
		"y":
			return lis.basis.y
		"z":
			return lis.basis.z
	return geo[String(v)] if geo.get(String(v)) is Vector3 else lis.basis.y


# --- carried and drawn ---------------------------------------------------------------------------------------------------

## A thing carried from [param from] to [param to] over [param secs] as a hand carries it: minimum-jerk along a path bowed by
## [param bow], turned on the way. A list of transforms, [constant Gesture.RATE] a second.
static func carry(seed: int, from: Transform3D, to: Transform3D, secs: float, bow: Vector3, arriving := true) -> Array:
	var path := Gesture.reach(seed, from.origin, to.origin, maxf(secs, 0.1), bow, false)
	var q0 := from.basis.get_rotation_quaternion()
	var q1 := to.basis.get_rotation_quaternion()
	var out: Array = []
	var n := path.size()
	for i in n - 1:
		# (brought, it covers most of the way early - out of shot - and drifts the last of it in; taken back, it leaves slowly and
		# hurries once it is away)
		var u := float(i) / float(maxi(n - 1, 1))
		var w := 1.0 - pow(1.0 - u, CARRY_EASE) if arriving else pow(u, CARRY_EASE)
		var x := w * float(n - 1)
		var j := mini(int(x), n - 1)
		var at: Vector3 = path[j].lerp(path[mini(j + 1, n - 1)], x - float(j))
		out.append(Transform3D(Basis(q0.slerp(q1, Hands.smooth(w))).scaled(from.basis.get_scale()), at))
	return out


## A basis whose y is [param y], turned as little as it can be from [param up_hint] round it.
static func basis_y(y: Vector3, up_hint: Vector3) -> Basis:
	var yy := y.normalized()
	var x := up_hint.cross(yy)
	if x.length() < 0.1:
		x = Vector3.RIGHT.cross(yy)
	x = x.normalized()
	var z := x.cross(yy).normalized()
	return Basis(x, yy, z)


## A path's way of going, a sample each: its direction times [param size] while it touches ([param on]): which way the fur is
## laid over, and which way a handle trails.
static func sweeps(p: PackedVector3Array, on: PackedFloat32Array, size: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(p.size())
	for i in p.size():
		var a := maxi(i - 3, 0)
		var b := mini(i + 3, p.size() - 1)
		var v := p[b] - p[a]
		var k := on[i] if i < on.size() else 1.0
		out[i] = v.normalized() * size * k if v.length() > 1e-6 else Vector3.ZERO
	return out


## [param p] eased over about [param secs] seconds (an exponential follow, a sample each): what lags a hand's motion.
static func eased(p: PackedVector3Array, secs: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	out.resize(p.size())
	var k := 1.0 - exp(-1.0 / (Gesture.RATE * maxf(secs, 0.001)))
	var v := p[0] if not p.is_empty() else Vector3.ZERO
	for i in p.size():
		v = v.lerp(p[i], k)
		out[i] = v
	return out


## A table of points as contact.py's lanes, in the listener's frame already: x, y, z, speed and force, a sample each.
static func lanes(here: PackedVector3Array, speed: PackedFloat32Array, force: PackedFloat32Array) -> Dictionary:
	var x := PackedFloat32Array()
	var y := PackedFloat32Array()
	var z := PackedFloat32Array()
	for p in here:
		x.append(p.x)
		y.append(p.y)
		z.append(p.z)
	return {"x": x, "y": y, "z": z, "speed": speed, "force": force}


## [param p] begun [param k] samples late (its first held before it): a lane laid where its work begins in the act.
static func shift(p: PackedVector3Array, k: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	if p.is_empty():
		return out
	out.resize(k)
	out.fill(p[0])
	out.append_array(p)
	return out


static func shift_f(p: PackedFloat32Array, k: int) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(k)
	out.append_array(p)
	return out
