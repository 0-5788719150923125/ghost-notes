extends SceneTree
class_name PouredBake

## PouredBake - loose things poured into a heap, as real bodies: a second Godot, no window, stepping Jolt as fast as the machine
## goes, as [ThrownBake] does. Each square of the request is laid with its large things, half sunk and leaning, the small ones
## are let fall over them until they lie still, and what can be seen of it is written down: a heap's surface, for [Poured] to lay
## over ground of any shape.
##
##     godot --headless --fixed-fps 120 --script res://src/world/poured_bake.gd -- <request file>
##
## Lengths are in pieces of what it is mostly made of; the bodies are [constant SIM] times that, a size Jolt's margins are made
## for. A square is poured wider than it is asked, so what is kept of it lies among others on every side.
##
## Written: `{squares: [{of, xf, shade, top, ids, tones, slots, faces, high}]}` - for each thing kept what it is, how it lies
## (twelve numbers), how far down in the shade of the rest it is (1 on top) and whether it is on top; and the square looked down
## on, [constant PX] across: which thing is seen there, its color, whose tint it takes, the way it faces and how high it is.
##
## Test: tests/world/poured_check.gd.

const SIM := 2.6
const TICKS := 120
const GRAVITY := 62.0
## How long it is watched at most, and how still it is when it is done: the share of its things that may still be going faster
## than [constant GOING].
const WATCH_MOST := 5.0
const STILL := 0.01
const GOING := 0.35
## When what has fallen is held back more and more, so a deep heap's trembling dies (s), and how much at the end of it.
const CALMED := Vector2(1.8, 4.0)
const CALM := 9.0
## How far past the square it is poured on every side (pieces), and how deep the large things are let into the floor.
const ROUND := 2.5
## The floor's own unevenness (pieces), so what lies on it lies every way from the first.
const FLOOR_UP := 0.7
const FLOOR_EVERY := 1.4
## The square looked down on (pixels a side), and how fast what is under others darkens (a share a piece).
const PX := 352
const DARKENS := 1.05
const DARKEST := 0.2

const THING := {"type": "record", "fields": {
	"points": {"type": "data", "required": true,
		"blurb": "The corners of what it is as a body, about its middle (PackedVector3Array)."},
	"verts": {"type": "data", "required": true, "blurb": "Its faces, three points each, about its middle."},
	"tones": {"type": "data", "required": true, "blurb": "Each face's color (PackedColorArray)."},
	"slots": {"type": "data", "required": true, "blurb": "Whose tint each face takes (PackedByteArray)."}}}
const REQUEST := {"type": "record", "fields": {
	"out": {"type": "text", "required": true, "blurb": "The file it writes."},
	"side": {"type": "number", "required": true, "blurb": "How wide a square is (pieces)."},
	"deep": {"type": "whole", "default": 3, "blurb": "How many things down from the top are kept."},
	"things": {"type": "list", "required": true, "of": THING, "blurb": "What is poured."},
	"squares": {"type": "list", "required": true, "blurb": "Each square.", "of": {"type": "record", "fields": {
		"set": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "What is laid first: `[thing, size, Transform3D]`."},
		"poured": {"type": "list", "default": [], "of": {"type": "data"},
			"blurb": "What falls: `[thing, size]`, the first the lowest."},
		"seed": {"type": "number", "default": 0, "blurb": "What it is drawn from."}}}}}}

var _space: RID
var _shapes := {}
var _held: Array[RID] = []
var _req := {}


func _initialize() -> void:
	Engine.physics_ticks_per_second = TICKS
	Engine.max_physics_steps_per_frame = 1
	var args := OS.get_cmdline_user_args()
	var f := FileAccess.open(args[0], FileAccess.READ) if not args.is_empty() else null
	if f == null:
		push_error("poured_bake: no request")
		quit(2)
		return
	_req = Schema.filled(bytes_to_var(f.get_buffer(f.get_length())), REQUEST)
	f.close()
	_run.call_deferred()


func _run() -> void:
	await physics_frame
	var out: Array = []
	for sq: Dictionary in _req["squares"]:
		out.append(await _square(sq))
	var err := Files.write_bytes(String(_req["out"]), var_to_bytes({"squares": out}))
	if not err.is_empty():
		push_error("poured_bake: " + err)
	quit(0 if err.is_empty() else 2)


func _square(sq: Dictionary) -> Dictionary:
	var began := Time.get_ticks_msec()
	_space = PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(_space, true)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY, GRAVITY)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_GRAVITY_VECTOR, Vector3.DOWN)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_LINEAR_DAMP, 0.25)
	PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_ANGULAR_DAMP, 0.6)
	var r := RandomNumberGenerator.new()
	r.seed = int(sq["seed"])
	var wide := float(_req["side"]) + ROUND * 2.0
	_floor(wide, r)
	var of := PackedInt32Array()
	var scales := PackedFloat32Array()
	var lies: Array[Transform3D] = []
	for s: Array in sq["set"]:
		var xf: Transform3D = s[2]
		_stand(_faces_shape(int(s[0]), float(s[1])), Transform3D(xf.basis, xf.origin * SIM))
		of.append(int(s[0]))
		scales.append(float(s[1]))
		lies.append(xf)
	var bodies: Array[RID] = []
	var across := maxi(int(wide / 1.12), 1)
	var gap := wide / across
	var falls: Array = sq["poured"]
	for i in falls.size():
		var kind := int(falls[i][0])
		var size := float(falls[i][1])
		var k := i % (across * across)
		var up := float(i / (across * across))
		var start := Vector3((k % across + 0.5) * gap - wide * 0.5, 1.6 + up * 0.62, (k / across + 0.5) * gap - wide * 0.5)
		start += Vector3(r.randf_range(-0.3, 0.3), r.randf_range(0.0, 0.25), r.randf_range(-0.3, 0.3)) * gap
		var turn := Basis(Vector3(r.randfn(), r.randfn(), r.randfn()).normalized(), r.randf() * TAU)
		# (most fall nearly flat, as a poured coin does)
		if r.randf() < 0.6:
			turn = Basis(Vector3(r.randfn(), 0.0, r.randfn()).normalized(), r.randfn() * 0.35) \
				* Basis(Vector3.UP, r.randf() * TAU)
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_RIGID)
		PhysicsServer3D.body_add_shape(b, _hull_shape(kind, size))
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_MASS, 1.0)
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.36)
		PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.12)
		PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(turn, start * SIM))
		PhysicsServer3D.body_set_space(b, _space)
		bodies.append(b)
		of.append(kind)
		scales.append(size)
		lies.append(Transform3D.IDENTITY)
	var ticks := 0
	while ticks < WATCH_MOST * TICKS:
		await physics_frame
		ticks += 1
		if ticks % 30 == 0 and ticks > TICKS:
			var calm := CALM * smoothstep(CALMED.x, CALMED.y, float(ticks) / TICKS)
			PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_LINEAR_DAMP, 0.25 + calm)
			PhysicsServer3D.area_set_param(_space, PhysicsServer3D.AREA_PARAM_ANGULAR_DAMP, 0.6 + calm)
			var going := 0
			for b in bodies:
				if (PhysicsServer3D.body_get_state(b, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY) as Vector3).length() > GOING:
					going += 1
			if going < bodies.size() * STILL:
				break
	for i in bodies.size():
		var xf: Transform3D = PhysicsServer3D.body_get_state(bodies[i], PhysicsServer3D.BODY_STATE_TRANSFORM)
		lies[lies.size() - bodies.size() + i] = Transform3D(xf.basis.orthonormalized(), xf.origin / SIM)
		PhysicsServer3D.free_rid(bodies[i])
	for x in _held:
		PhysicsServer3D.free_rid(x)
	_held.clear()
	for s: RID in _shapes.values():
		PhysicsServer3D.free_rid(s)
	_shapes.clear()
	PhysicsServer3D.free_rid(_space)
	var settled := Time.get_ticks_msec()
	var out := seen(of, scales, lies, _req["things"], float(_req["side"]), int(_req["deep"]))
	print("poured_bake: %d things, still after %.1f s (%d ms), %d kept (%d ms)" % [of.size(), float(ticks) / TICKS,
		settled - began, (out["of"] as PackedInt32Array).size(), Time.get_ticks_msec() - settled])
	return out


# --- what it falls on --------------------------------------------------------------------------------------------------

func _floor(wide: float, r: RandomNumberGenerator) -> void:
	var n := int(wide / FLOOR_EVERY) + 2
	var ups := PackedFloat32Array()
	for i in (n + 1) * (n + 1):
		ups.append(r.randf() * FLOOR_UP)
	var faces := PackedVector3Array()
	for j in n:
		for i in n:
			var c: Array[Vector3] = []
			for k in 4:
				var x := i + (k & 1)
				var z := j + (k >> 1)
				c.append(Vector3(x * FLOOR_EVERY - n * FLOOR_EVERY * 0.5, ups[z * (n + 1) + x], z * FLOOR_EVERY - n * FLOOR_EVERY
					* 0.5)
					* SIM)
			faces.append_array([c[0], c[1], c[2], c[1], c[3], c[2]])
	var s := PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(s, {"faces": faces, "backface_collision": true})
	_stand(s, Transform3D.IDENTITY)
	_held.append(s)
	_wall(Vector3(0.0, -2.0, 0.0), Vector3(wide, 2.0, wide))
	for k in 4:
		var out := Vector3(1 if k == 0 else (-1 if k == 1 else 0), 0.0, 1 if k == 2 else (-1 if k == 3 else 0))
		_wall(out * (wide * 0.5 + 2.0) + Vector3.UP * 20.0,
			Vector3(wide if out.x == 0.0 else 2.0, 40.0, wide if out.z == 0.0 else 2.0))


func _wall(at: Vector3, half: Vector3) -> void:
	var s := PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(s, half * SIM)
	_stand(s, Transform3D(Basis.IDENTITY, at * SIM))
	_held.append(s)


func _stand(shape: RID, xf: Transform3D) -> void:
	var b := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(b, shape)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.5)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, xf)
	PhysicsServer3D.body_set_space(b, _space)
	_held.append(b)


func _hull_shape(kind: int, size: float) -> RID:
	var key := "hull %d %.3f" % [kind, size]
	if not _shapes.has(key):
		var pts: PackedVector3Array = (_req["things"][kind]["points"] as PackedVector3Array).duplicate()
		for i in pts.size():
			pts[i] = pts[i] * size * SIM
		var s := PhysicsServer3D.convex_polygon_shape_create()
		PhysicsServer3D.shape_set_data(s, pts)
		_shapes[key] = s
	return _shapes[key]


func _faces_shape(kind: int, size: float) -> RID:
	var key := "faces %d %.3f" % [kind, size]
	if not _shapes.has(key):
		var pts: PackedVector3Array = (_req["things"][kind]["verts"] as PackedVector3Array).duplicate()
		for i in pts.size():
			pts[i] = pts[i] * size * SIM
		var s := PhysicsServer3D.concave_polygon_shape_create()
		PhysicsServer3D.shape_set_data(s, {"faces": pts, "backface_collision": true})
		_shapes[key] = s
	return _shapes[key]


# --- what is seen of it -----------------------------------------------------------------------------------------------

## What of things [param of] (each [param scales] times its size, lying as [param lies]) can be seen from over a square [param
## side] across, [param deep] things down: as the file is written.
static func seen(of: PackedInt32Array, scales: PackedFloat32Array, lies: Array[Transform3D], things: Array, side: float,
		deep: int) -> Dictionary:
	var px := side / PX
	var high := PackedFloat32Array()
	high.resize(PX * PX * deep)
	high.fill(-INF)
	var who := PackedInt32Array()
	who.resize(PX * PX * deep)
	who.fill(-1)
	var tri := PackedInt32Array()          # the top one's face there
	tri.resize(PX * PX)
	for i in of.size():
		var o := lies[i].origin
		if absf(o.x) > side * 0.5 + 6.0 or absf(o.z) > side * 0.5 + 6.0:
			continue
		var v: PackedVector3Array = things[of[i]]["verts"]
		var xf := lies[i] * Transform3D(Basis.from_scale(Vector3.ONE * scales[i]), Vector3.ZERO)
		var w := xf * v
		for f in v.size() / 3:
			var a := w[f * 3]
			var b := w[f * 3 + 1]
			var c := w[f * 3 + 2]
			var det := (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
			if absf(det) < 1e-9:
				continue
			var x0 := maxi(int(floorf((minf(a.x, minf(b.x, c.x)) + side * 0.5) / px)), 0)
			var x1 := mini(int(floorf((maxf(a.x, maxf(b.x, c.x)) + side * 0.5) / px)), PX - 1)
			var z0 := maxi(int(floorf((minf(a.z, minf(b.z, c.z)) + side * 0.5) / px)), 0)
			var z1 := mini(int(floorf((maxf(a.z, maxf(b.z, c.z)) + side * 0.5) / px)), PX - 1)
			for zi in range(z0, z1 + 1):
				var pz := (zi + 0.5) * px - side * 0.5
				for xi in range(x0, x1 + 1):
					var pxx := (xi + 0.5) * px - side * 0.5
					var u := ((pxx - a.x) * (c.z - a.z) - (c.x - a.x) * (pz - a.z)) / det
					var t := ((b.x - a.x) * (pz - a.z) - (pxx - a.x) * (b.z - a.z)) / det
					if u < 0.0 or t < 0.0 or u + t > 1.0:
						continue
					var y := a.y + (b.y - a.y) * u + (c.y - a.y) * t
					var at := (zi * PX + xi) * deep
					_let_in(high, who, tri, at, deep, y, i, f)
	var kept := {}                         # a thing -> [how far under the top it is, summed, how often it is seen, and on top]
	for zi in PX:
		for xi in PX:
			var at := (zi * PX + xi) * deep
			for d in deep:
				var i := who[at + d]
				if i < 0:
					break
				var t: Array = kept.get_or_add(i, [0.0, 0, 0])
				t[0] += high[at] - high[at + d]
				t[1] += 1
				t[2] += int(d == 0)
	var out_of := PackedInt32Array()
	var out_xf := PackedFloat32Array()
	var shade := PackedFloat32Array()
	var top := PackedByteArray()
	var size := PackedFloat32Array()
	var mean := 0.0
	var many := 0
	for k in range(0, high.size(), deep):
		if high[k] > -INF:
			mean += high[k]
			many += 1
	mean /= maxi(many, 1)
	var number := {}
	for i: int in kept:
		var o := lies[i].origin
		number[i] = -1
		if absf(o.x) > side * 0.5 or absf(o.z) > side * 0.5:
			continue                       # (its own square has it)
		var t: Array = kept[i]
		number[i] = out_of.size()
		out_of.append(of[i])
		size.append(scales[i])
		var b := lies[i].basis
		out_xf.append_array(PackedFloat32Array([b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z, o.x, o.y - mean,
			o.z]))
		shade.append(clampf(exp(-float(t[0]) / float(t[1]) * DARKENS), DARKEST, 1.0))
		top.append(int(int(t[2]) > 0))
	var ids := PackedInt32Array()
	var tones := PackedByteArray()
	var slots := PackedByteArray()
	var faces := PackedByteArray()
	var ups := PackedFloat32Array()
	for k in PX * PX:
		var i := who[k * deep]
		if i < 0:
			ids.append(-1)
			tones.append_array([0, 0, 0])
			slots.append(0)
			faces.append_array([128, 255, 128])
			ups.append(-1.0)
			continue
		var th: Dictionary = things[of[i]]
		var f := tri[k]
		var v: PackedVector3Array = th["verts"]
		var n := lies[i].basis * (v[f * 3 + 2] - v[f * 3]).cross(v[f * 3 + 1] - v[f * 3]).normalized()
		n = n if n.y >= 0.0 else -n
		var c: Color = (th["tones"] as PackedColorArray)[f]
		ids.append(int(number.get(i, -1)))
		tones.append_array([c.r8, c.g8, c.b8])
		slots.append((th["slots"] as PackedByteArray)[f])
		faces.append_array([int(n.x * 127.0 + 128.0), int(n.y * 127.0 + 128.0), int(n.z * 127.0 + 128.0)])
		ups.append(high[k * deep] - mean)
	return {"of": out_of, "size": size, "xf": out_xf, "shade": shade, "top": top, "ids": ids, "tones": tones, "slots": slots,
		"faces": faces, "high": ups}


# Thing `i` there at height `y`, let in among those already there, each once, the highest first.
static func _let_in(high: PackedFloat32Array, who: PackedInt32Array, tri: PackedInt32Array, at: int, deep: int, y: float,
		i: int, f: int) -> void:
	for d in deep:
		if who[at + d] == i:
			if y <= high[at + d]:
				return
			high[at + d] = y
			if d == 0:
				tri[at / deep] = f
			return
		if y > high[at + d]:
			# (what is under it moves down one, as far as where it was itself)
			var to := deep - 1
			for e in range(d, deep):
				if who[at + e] == i:
					to = e
					break
			for e in range(to, d, -1):
				high[at + e] = high[at + e - 1]
				who[at + e] = who[at + e - 1]
			high[at + d] = y
			who[at + d] = i
			if d == 0:
				tri[at / deep] = f
			return
