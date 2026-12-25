extends SceneTree
class_name ThrownBake

## ThrownBake - solids thrown, as real bodies: a second Godot, no window, stepping Jolt as fast as the machine goes, as
## [AssemblyBake] does. Handed every throw and what stands in its way ([constant REQUEST]), it throws, watches each thing come to
## rest, and writes down what each did and every time it hit something, to be played back by lookup.
##
##     godot --headless --fixed-fps 240 --script res://src/world/thrown_bake.gd -- <request file>
##
## A throw never depends on the last: each stands alone, in a world holding only what stands there for it.
##
## What does not count is thrown again, at the next place the request aims: a thing that leans on something where it should lie
## flat on a face, lands outside where it may, or takes too long to stop. Which face is up is nobody's here: it comes to rest on
## one, and its printing is turned onto that ([method CutSolid.turn_for]).
##
## At ten times its size, as [AssemblyWorld] and for its reason: Jolt's margins are made for things a meter across, so everything
## is scaled going in and coming out, gravity with it.
##
## Written: `{throws: {id: {dur, hand, things: [{keys, face}], hits, against}}}` - keys eight numbers each (time, place, turn),
## hits six (time, place, how hard, the thing's reach), `against` beside them: `thing` another thrown, `rest` what stands there.
##
## Test: tests/world/thrown_bake_check.gd.

## The request, as rows: a throw's things by the prop their solid is, what stands there as boxes or triangles.
const BOX := {"type": "record", "fields": {
	"at": {"type": "data", "required": true, "blurb": "Its middle (Vector3, meters)."},
	"half": {"type": "data", "required": true, "blurb": "Half its size (Vector3, meters)."},
	"friction": {"type": "number", "default": 0.4, "blurb": "How it holds what slides on it."},
	"bounce": {"type": "number", "default": 0.3, "blurb": "How it throws back what hits it."}}}
const REQUEST := {"type": "record", "fields": {
	"out": {"type": "text", "required": true, "blurb": "The file it writes."},
	"seed": {"type": "number", "default": 0, "blurb": "The number every throw is drawn from."},
	"within": {"type": "data", "required": true, "blurb": "Where a thing may come to rest (Rect2, x by z)."},
	"boxes": {"type": "list", "of": BOX, "default": [], "blurb": "What stands there for every throw: the ground first."},
	"solids": {"type": "list", "default": [], "blurb": "...and what does as triangles, each `{faces}`.", "of": {"type": "data"}},
	"throws": {"type": "list", "default": [], "blurb": "Every throw.", "of": {"type": "record", "fields": {
		"id": {"type": "number", "required": true, "blurb": "What it is written under."},
		"hand": {"type": "data", "required": true, "blurb": "Where it leaves the hand (Vector3)."},
		"aims": {"type": "data", "required": true,
			"blurb": "Where each try is aimed (PackedVector3Array): as many tries as aims."},
		"boxes": {"type": "list", "of": BOX, "default": [], "blurb": "What stands in its way."},
		"things": {"type": "list", "default": [], "blurb": "What is thrown.", "of": {"type": "record", "fields": {
			"solid": {"type": "text", "required": true, "blurb": "The prop's file, a solid with flat faces ([CutSolid])."},
			"size": {"type": "number", "default": 1.0, "blurb": "How many times its own size."},
			"material": {"type": "text", "default": "", "blurb": "What it is made of ([Substances])."},
			"flat": {"type": "toggle", "default": true, "blurb": "Whether it must come to lie on a face."}}}}}}}}}

const SIM := AssemblyWorld.SIM
const TICKS := AssemblyWorld.TICKS
const G := AssemblyWorld.G
## How long a throw is watched at most, and how long it takes to reach the place it is aimed at (seconds).
const WATCH_MOST := 5.0
const FLIGHT := Vector2(0.3, 0.42)
## How fast a thing spins on leaving a hand (radians a second, at its real size: the world's own settings cap it at 30).
const SPIN := Vector2(14.0, 26.0)
## At rest: as slow as this (m/s and radians a second) for this long.
const REST_SPEED := 0.012
const REST_SPIN := 0.25
const REST_HOLD := 0.18
## Heard: the least sudden change in a thing's speed that is a hit at all (m/s), and how soon the same thing can be heard again
## (ticks).
const HIT_LEAST := 0.09
const HIT_AGAIN := 5
## Keys are looked at this many ticks apart (60 a second), and what lies still after is its last.
const KEY_EVERY := 4
## How far to leave between things leaving one hand (a share of their reach).
const HAND_GAP := 1.15


## One thing thrown, while it is watched.
class Body extends RefCounted:
	var rid: RID
	var solid: PropPart
	var flat := true
	var reach := 0.0
	var keys := PackedFloat32Array()
	var last_v := Vector3.ZERO
	var still := 0.0
	var again := 0
	var rest := -1.0

	func at() -> Transform3D:
		return PhysicsServer3D.body_get_state(rid, PhysicsServer3D.BODY_STATE_TRANSFORM)

	func keep(t: float, p: Vector3, b: Basis) -> void:
		var q := b.get_rotation_quaternion()
		keys.append_array(PackedFloat32Array([t, p.x, p.y, p.z, q.x, q.y, q.z, q.w]))


var _space: RID
var _shapes := {}                  # a solid and its size -> its shape
var _stands: Array[RID] = []       # what stands there for every throw, and its shapes
var _in_way: Array[RID] = []       # ...and for this one
var _req := {}


func _initialize() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.max_physics_steps_per_frame = 1
	var args := OS.get_cmdline_user_args()
	var f := FileAccess.open(args[0], FileAccess.READ) if not args.is_empty() else null
	if f == null:
		push_error("thrown_bake: no request" if args.is_empty() else "thrown_bake: cannot read %s" % args[0])
		quit(2)
		return
	_req = Schema.filled(bytes_to_var(f.get_buffer(f.get_length())), REQUEST)
	f.close()
	_run.call_deferred()


func _run() -> void:
	await physics_frame
	_space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_space, true)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, G * SIM)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, Vector3.DOWN)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_LINEAR_DAMP, 0.0)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_ANGULAR_DAMP, 0.0)
	for b: Dictionary in _req["boxes"]:
		_stand_box(b, _stands)
	for s: Dictionary in _req["solids"]:
		_stand_faces(s["faces"])
	var throws := {}
	for r: Dictionary in _req["throws"]:
		throws[int(r["id"])] = await _throw(r)
	var err := Files.write_bytes(String(_req["out"]), var_to_bytes({"throws": throws}))
	if not err.is_empty():
		push_error("thrown_bake: " + err)
		quit(2)
		return
	print("thrown_bake: %d throws" % throws.size())
	_free(_stands)
	for s: RID in _shapes.values():
		PhysicsServer3D.free_rid(s)
	PhysicsServer3D.free_rid(_space)
	quit(0)


static func _free(list: Array[RID]) -> void:
	for r in list:
		PhysicsServer3D.free_rid(r)
	list.clear()


func _stand(shape: RID, at: Vector3, friction: float, bounce: float, into: Array[RID]) -> void:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(b, shape)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, friction)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, bounce)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, at * SIM))
	PhysicsServer3D.body_set_space(b, _space)
	into.append(b)
	into.append(shape)


func _stand_box(box: Dictionary, into: Array[RID]) -> void:
	var s := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(s, (box["half"] as Vector3) * SIM)
	_stand(s, box["at"], float(box["friction"]), float(box["bounce"]), into)


func _stand_faces(faces: PackedVector3Array) -> void:
	var big := PackedVector3Array()
	big.resize(faces.size())
	for i in faces.size():
		big[i] = faces[i] * SIM
	var s := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(s, {"faces": big, "backface_collision": true})
	_stand(s, Vector3.ZERO, 0.42, 0.25, _stands)


func _shape_of(path: String, times: float) -> RID:
	var key := "%s:%.3f" % [path, times]
	if not _shapes.has(key):
		var s := PhysicsServer3D.convex_polygon_shape_create()
		var pts := CutSolid.corners(PropMakes.solid_of(path), times)
		for i in pts.size():
			pts[i] = pts[i] * SIM
		PhysicsServer3D.shape_set_data(s, pts)
		_shapes[key] = s
	return _shapes[key]


## One throw, as many times as it takes to come out readable.
func _throw(r: Dictionary) -> Dictionary:
	for b: Dictionary in r["boxes"]:
		_stand_box(b, _in_way)
	var best := {}
	var aims: PackedVector3Array = r["aims"]
	for attempt in aims.size():
		best = await _try(r, aims[attempt], hash([int(_req["seed"]), int(r["id"]), attempt]))
		if bool(best["good"]):
			break
	_free(_in_way)
	best.erase("good")
	return best


func _try(r: Dictionary, aim: Vector3, salt: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	var hand: Vector3 = r["hand"]
	var bodies := _let_go(r["things"], hand, aim, rng)
	var hits := PackedFloat32Array()
	var against := PackedStringArray()
	var tick := 0
	# its first key, where it leaves the hand: whoever carries it there ends exactly here
	for bd in bodies:
		var at := bd.at()
		bd.keep(0.0, at.origin / SIM, at.basis)
	var settled := false
	while float(tick) / float(TICKS) < WATCH_MOST and not settled:
		await physics_frame
		tick += 1
		var t := float(tick) / float(TICKS)
		settled = true
		for bd in bodies:
			if bd.rest >= 0.0:
				continue
			var xf := bd.at()
			var v: Vector3 = PhysicsServer3D.body_get_state(bd.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
			var w: Vector3 = PhysicsServer3D.body_get_state(bd.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY)
			v /= SIM
			# heard: a sudden change past what gravity takes in a tick
			var change := (v - bd.last_v + Vector3.UP * G / float(TICKS)).length()
			bd.last_v = v
			bd.again -= 1
			var p := xf.origin / SIM
			if change > HIT_LEAST and bd.again <= 0:
				bd.again = HIT_AGAIN
				hits.append_array(PackedFloat32Array([t, p.x, p.y, p.z, change, bd.reach]))
				against.append(_what_was_hit(p, bodies, bd))
			if tick % KEY_EVERY == 0:
				bd.keep(t, p, xf.basis)
			bd.still = bd.still + 1.0 / float(TICKS) if v.length() < REST_SPEED and w.length() < REST_SPIN else 0.0
			if bd.still >= REST_HOLD or p.y < -0.05:
				bd.rest = t
				bd.keep(t, p, xf.basis)
				continue
			settled = false
	var good := settled
	var things: Array = []
	var dur := 0.0
	for bd in bodies:
		var xf := bd.at()
		var p := xf.origin / SIM
		var read := CutSolid.lies(bd.solid, xf.basis.orthonormalized())
		good = good and (not bd.flat or read.y >= flat_enough(bd.solid)) \
			and (_req["within"] as Rect2).has_point(Vector2(p.x, p.z)) \
			and p.y > 0.0
		dur = maxf(dur, bd.rest if bd.rest >= 0.0 else WATCH_MOST)
		things.append({"keys": bd.keys, "face": int(read.x)})
		PhysicsServer3D.free_rid(bd.rid)
	return {"good": good, "dur": dur, "things": things, "hits": hits, "against": against, "hand": hand}


## Everything in the hand let go at once: in rows across its way, a little apart, each aimed at the same place and spinning its
## own way.
func _let_go(things: Array, hand: Vector3, aim: Vector3, rng: RandomNumberGenerator) -> Array[Body]:
	var out: Array[Body] = []
	var flight := rng.randf_range(FLIGHT.x, FLIGHT.y)
	var reach := 0.0
	for d: Dictionary in things:
		reach = maxf(reach, CutSolid.reach(PropMakes.solid_of(String(d["solid"]))) * float(d["size"]))
	var cols := ceili(sqrt(float(things.size())))
	var ahead := Vector3(aim.x - hand.x, 0.0, aim.z - hand.z).normalized()
	var side := ahead.cross(Vector3.UP)
	var gap := reach * 2.0 * HAND_GAP
	for k in things.size():
		var d: Dictionary = things[k]
		var made := Substances.of(String(d["material"]))
		var bd := Body.new()
		bd.solid = PropMakes.solid_of(String(d["solid"]))
		bd.flat = bool(d["flat"])
		bd.reach = reach
		bd.rid = PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(bd.rid, PhysicsServer3D.BODY_MODE_RIGID)
		PhysicsServer3D.body_add_shape(bd.rid, _shape_of(String(d["solid"]), float(d["size"])))
		PhysicsServer3D.body_set_param(bd.rid, PhysicsServer3D.BODY_PARAM_MASS, float(made["mass"]))
		PhysicsServer3D.body_set_param(bd.rid, PhysicsServer3D.BODY_PARAM_FRICTION, float(made["friction"]))
		PhysicsServer3D.body_set_param(bd.rid, PhysicsServer3D.BODY_PARAM_BOUNCE, float(made["bounce"]))
		PhysicsServer3D.body_set_enable_continuous_collision_detection(bd.rid, true)
		var line := k / cols
		var start := hand + side * (float(k % cols) - float(cols - 1) * 0.5) * gap - ahead * float(line) * gap \
			+ Vector3.UP * float(line % 2) * gap * 0.5
		var turn := Basis(Vector3(rng.randf(), rng.randf(), rng.randf()).normalized(), rng.randf() * TAU)
		PhysicsServer3D.body_set_state(bd.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(turn, start * SIM))
		# in the world, then going: a velocity set on a body not yet in a space is lost
		PhysicsServer3D.body_set_space(bd.rid, _space)
		PhysicsServer3D.body_set_state(bd.rid, PhysicsServer3D.BODY_STATE_SLEEPING, false)
		bd.last_v = (aim - start) / flight + Vector3.UP * G * flight * 0.5 \
			+ Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.05, 0.05), rng.randf_range(-0.1, 0.1))
		PhysicsServer3D.body_set_state(bd.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, bd.last_v * SIM)
		PhysicsServer3D.body_set_state(bd.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY,
			Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
			* rng.randf_range(SPIN.x, SPIN.y))
		out.append(bd)
	return out


## How squarely [param solid] lies when it is truly flat, a face down (1 quite): a cocked one fails this and is thrown again. One
## of many faces has its next only a few degrees off, and lies flat or not at all.
static func flat_enough(solid: PropPart) -> float:
	return 0.997 if CutSolid.convex(solid).faces.size() >= 12 else 0.995


## What [param bd] has hit at [param p]: another thrown near enough, else what stands there.
static func _what_was_hit(p: Vector3, bodies: Array[Body], bd: Body) -> String:
	for other in bodies:
		if other != bd and (other.at().origin / SIM).distance_to(p) < bd.reach * 2.2:
			return "thing"
	return "rest"
