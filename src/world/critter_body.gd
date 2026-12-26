extends RefCounted
class_name CritterBody

## CritterBody - a small creature of the ground, a small agent's maker ([constant SmallAgent.MAKERS]): a body, a head with its
## ears or feelers and its eyes, legs (none, four, six, eight), hairs to swim by, wings, and a tail or a shell where its kind's
## file has one ([constant PROPORTIONS], data/small_agents/). Built once for each set of numbers and shared. [GroundLife] places
## many of it about the land, and its shader (shaders/ground_life.gdshaderinc, which says what a vertex carries) moves it.
##
## Its feet are at 0, its nose toward +z, in its own lengths.
##
## Test: tests/world/flock_unit.gd, tests/world/small_life_check.gd (drawn).

enum Slot { BACK, OTHER, EYE, LIMB, WING }
enum Part { BODY, HEAD, FORE, HIND, TAIL, HAIR, WING }
const SCALE := 8.0
const SHADER := preload("res://shaders/ground_life.gdshader")
## One at least this glassy is seen through, drawn over a world's ink and under its fog ([InkSheet]).
const CLEAR := preload("res://shaders/ground_life_clear.gdshader")
const CLEAR_FROM := 0.5
const CLEAR_PRIORITY := InkSheet.PRIORITY + 2
## The cells round the camera it is put in: how many to a side, and how wide one is (cm).
const CELLS := [16, 6.0]
const RINGS := {"type": "list", "of": {"type": "number"}}
const PROPORTIONS := {"type": "record", "required": true, "blurb": "The creature's proportions, in its own lengths.", "fields": {
	"sides": {"type": "count", "required": true, "blurb": "How many sides its body has round."},
	"body": {"type": "list", "required": true, "of": RINGS,
		"blurb": "Its body from rump to neck: how far forward, half its width, half its height, how high its middle sits."},
	"head": {"type": "list", "required": true, "of": RINGS, "blurb": "Its head from neck to nose, as its body."},
	"eye": {"type": "list", "required": true, "of": {"type": "number"},
		"blurb": "An eye: how far forward, how far aside, how high, how large."},
	"horns": {"type": "list", "default": [], "of": RINGS,
		"blurb": "Its ears or feelers, the right ones: from forward, aside, up, to forward, aside, up, how thick at the root."},
	"legs": {"type": "list", "required": true, "of": RINGS,
		"blurb": "Its right legs, front first: the hip forward, aside, up, the knee the same, the foot's forward and aside, how thick, where in a step it is (turns), and 1 for a leg it sits up on."},
	"tail": {"type": "list", "default": [], "of": RINGS,
		"blurb": "Its tail from root to tip: how far forward, half its width, half its height, how high."},
	"shell": {"type": "list", "default": [], "of": RINGS, "blurb": "Its wing cases over its back, as its body."},
	"hips": {"type": "vec2", "required": true, "blurb": "Where it bends to sit up: forward and up."},
	"bounds": {"type": "fraction", "required": true, "blurb": "1 goes by bounds, 0 walks."},
	"sits": {"type": "fraction", "required": true, "blurb": "How many of its stops it sits up in."},
	"stride": {"type": "number", "required": true, "blurb": "How far a step takes it."},
	"cells": {"type": "count", "default": 16, "blurb": "How many places to a side round the camera one may live in, as far as it is seen: more, and more of them are in sight at once."},
	"wings": {"type": "list", "default": [], "of": RINGS,
		"blurb": "Its right wings: the root forward, aside and up, how long and how wide; folded back at rest, a blur as it flies."},
	"tufts": {"type": "count", "default": 150, "blurb": "How many tufts stand off its tail."},
	"lash": {"type": "number", "default": 0.0, "blurb": "How far its tail whips from side to side: a swimmer's."},
	"glassy": {"type": "fraction", "default": 0.0,
		"blurb": "How much of a drop of jelly it is, the light through it, as under a microscope: from a half, what is behind it shows through."},
	"hairs": {"type": "list", "default": [], "of": {"type": "number"},
		"blurb": "The hairs it swims by, beating in waves: how many round it, how many along it, how long."}}}

static var _meshes := {}
static var _lock := Mutex.new()

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()
var _r := RandomNumberGenerator.new()


## What is drawn of them: `[mesh, how many cells to a side]`.
static func drawn(values: Dictionary, proportions: Dictionary) -> Array:
	return [[mesh(values, proportions), int(proportions.get("cells", CELLS[0]))]]


static func mesh(values: Dictionary, proportions: Dictionary) -> ArrayMesh:
	var key: Array = [proportions, snappedf(float(values.get("girth", 1.0)), 0.01),
		snappedf(float(values.get("tail", 1.0)), 0.01)]
	_lock.lock()
	var m: ArrayMesh = _meshes.get(key)
	_lock.unlock()
	if m != null:
		return m
	var b := CritterBody.new()
	b._r.seed = 7
	b._build(proportions, float(key[1]), float(key[2]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b._v
	arrays[Mesh.ARRAY_NORMAL] = b._n
	arrays[Mesh.ARRAY_TEX_UV] = b._uv
	arrays[Mesh.ARRAY_TEX_UV2] = b._uv2
	arrays[Mesh.ARRAY_COLOR] = b._c
	m = GroundLife.shared(arrays)
	_lock.lock()
	_meshes[key] = m
	_lock.unlock()
	return m


## What [param mat] (shaders/ground_life.gdshader) is told of a creature of [param values] and [param proportions].
static func paint(mat: ShaderMaterial, values: Dictionary, proportions: Dictionary) -> void:
	if float(proportions.get("glassy", 0.0)) >= CLEAR_FROM:
		mat.shader = CLEAR
		mat.render_priority = CLEAR_PRIORITY
	mat.set_shader_parameter("back_color", Color.from_string(String(values.get("color", "")), Color("#7a4a26")))
	mat.set_shader_parameter("other_color", Color.from_string(String(values.get("mane_color", "")), Color("#d9c6a0")))
	var hips: Array = proportions["hips"]
	mat.set_shader_parameter("hips", Vector2(float(hips[0]), float(hips[1])))
	var neck: Array = (proportions["head"] as Array)[0]
	mat.set_shader_parameter("neck", Vector2(float(neck[0]), float(neck[3])))
	var tail: Array = proportions["tail"]
	if not tail.is_empty():
		mat.set_shader_parameter("tail_at", Vector2(float((tail[0] as Array)[0]), float((tail[0] as Array)[3])))
	var wings: Array = proportions.get("wings", [])
	if not wings.is_empty():
		mat.set_shader_parameter("wing_at", Vector2(float((wings[0] as Array)[0]), float((wings[0] as Array)[1])))
	var legs: Array = proportions["legs"]
	if String(values.get("comes_in", "")) == "kicks" and legs.size() == 2:
		mat.set_shader_parameter("swims", 1.0)
		mat.set_shader_parameter("fore_leg", _joints(legs[0]))
		mat.set_shader_parameter("hind_leg", _joints(legs[1]))
	mat.set_shader_parameter("bounds_by", float(proportions["bounds"]))
	mat.set_shader_parameter("sits", float(proportions["sits"]))
	mat.set_shader_parameter("stride", float(proportions["stride"]))
	mat.set_shader_parameter("glassy", float(proportions.get("glassy", 0.0)))
	mat.set_shader_parameter("lash", float(proportions.get("lash", 0.0)))
	mat.set_shader_parameter("gloss", 0.0 if (proportions["shell"] as Array).is_empty() else 1.0)


# The hip, knee and foot of leg [param l] as [method _build] lays them, each with how thick the leg is.
static func _joints(l: Array) -> PackedVector4Array:
	var thick := float(l[8])
	return PackedVector4Array([Vector4(float(l[1]), float(l[2]), float(l[0]), thick),
		Vector4(float(l[4]), float(l[5]), float(l[3]), thick), Vector4(float(l[7]), thick * 0.35, float(l[6]), thick)])


## The creature seen from its side, drawn into [param img].
static func picture(values: Dictionary, proportions: Dictionary, _seed: int, img: Image) -> void:
	var arrays := mesh(values, proportions).surface_get_arrays(0)
	var at := PackedVector3Array()
	var c := PackedColorArray()
	for i: int in arrays[Mesh.ARRAY_INDEX]:
		at.append((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)[i])
		c.append((arrays[Mesh.ARRAY_COLOR] as PackedColorArray)[i])
	var back := Color.from_string(String(values["color"]), Color.BROWN)
	var other := Color.from_string(String(values["mane_color"]), Color.BEIGE)
	var paints := [back, other, Color.BLACK, other.darkened(0.25)]
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in at:
		lo = lo.min(Vector2(p.z, p.y))
		hi = hi.max(Vector2(p.z, p.y))
	var size := Vector2(img.get_size())
	var by := minf(size.x * 0.8 / (hi.x - lo.x), size.y * 0.8 / (hi.y - lo.y))
	var mid := (lo + hi) * 0.5
	for i in range(0, at.size(), 3):
		if at[i].x < -0.02:
			continue
		var paint := (paints[clampi(roundi(c[i].r * SCALE), 0, 3)] as Color).darkened(clampf(0.4 - at[i].y * 0.8, 0.0, 0.4))
		for k in 6:
			var a := float(k % 3) / 2.0
			var p := at[i].lerp(at[i + 1], a).lerp(at[i + 2], 0.0 if k < 3 else 0.5)
			var q := size * 0.5 + (Vector2(p.z, p.y) - mid) * Vector2(by, -by)
			img.fill_rect(Rect2i(Vector2i(q) - Vector2i.ONE, Vector2i(3, 3)), paint)


func _point(p: Vector3, n: Vector3, uv: Vector2, on: Vector2, slot: int, part: int, shade := 1.0, first := false) -> void:
	_v.append(p)
	_n.append(n)
	_uv.append(uv)
	_uv2.append(on)
	_c.append(Color(float(slot) / SCALE, shade, float(part) / SCALE, 0.0 if first else 1.0))


func _build(p: Dictionary, girth: float, tail_size: float) -> void:
	var sides := int(p["sides"])
	var shelled := not (p["shell"] as Array).is_empty()
	var body := Slot.LIMB if shelled else Slot.BACK
	_loft(p["body"], girth, sides, body, Slot.LIMB if shelled else Slot.OTHER, Part.BODY)
	# (a drop of jelly is one body: its front is as broad as the rest, with no step between)
	_loft(p["head"], girth if float(p.get("glassy", 0.0)) > 0.0 else 1.0, sides, body, Slot.LIMB if shelled else Slot.OTHER,
		Part.HEAD)
	if shelled:
		_loft(p["shell"], girth, sides * 2, Slot.BACK, Slot.LIMB, Part.BODY)
	var eye: Array = p["eye"]
	for s: float in [-1.0, 1.0]:
		var at := Vector3(s * float(eye[1]), float(eye[2]), float(eye[0]))
		var r := float(eye[3])
		_limb(at - Vector3(s * r, 0.0, 0.0), at, r * 0.6, r, Vector2.ZERO, Vector2.ZERO, Slot.EYE, Part.HEAD, 8)
		_limb(at, at + Vector3(s * r * 0.8, 0.0, 0.0), r, r * 0.2, Vector2.ZERO, Vector2.ZERO, Slot.EYE, Part.HEAD, 8)
		var root := Vector3.ZERO if (p["horns"] as Array).is_empty() else _place(p["horns"][0], 1.0)
		for h: Array in p["horns"]:
			# (how far out along its feelers it is; an ear does not feel)
			var feels := func(at: Vector3) -> Vector2:
				return Vector2(s, clampf((at - root).length() / 0.25, 0.0, 1.0) * (1.0 - float(p["bounds"])))
			_limb(Vector3(s * float(h[1]), float(h[2]), float(h[0])), Vector3(s * float(h[4]), float(h[5]), float(h[3])),
				float(h[6]), 0.004, feels.call(_place(h, 1.0)), feels.call(Vector3(float(h[4]), float(h[5]), float(h[3]))), body,
					Part.HEAD, 5)
		for w: Array in p.get("wings", []):
			_wing(w, s)
		var front := -INF
		for l: Array in p["legs"]:
			front = maxf(front, float(l[0]))
		for l: Array in p["legs"]:
			var first := float(l[0]) == front
			var hip := Vector3(s * float(l[1]), float(l[2]), float(l[0]))
			var knee := Vector3(s * float(l[4]), float(l[5]), float(l[3]))
			var thick := float(l[8])
			var foot := Vector3(s * float(l[7]), thick * 0.35, float(l[6]))
			# (walking, the legs across from one another take turns)
			var phase := TAU * (float(l[9]) + (0.5 if s > 0.0 and float(p["bounds"]) < 0.5 else 0.0))
			var part := Part.HIND if float(l[10]) > 0.5 else Part.FORE
			_limb(hip, knee, thick, thick * 0.6, Vector2(phase, 0.0), Vector2(phase, 0.45), body, part, 6, first)
			_limb(knee, foot, thick * 0.6, thick * 0.38, Vector2(phase, 0.45), Vector2(phase, 1.0), Slot.LIMB if shelled
				else body,
				part, 6, first)
			_limb(foot, foot + Vector3(0.0, -thick * 0.1, thick * 1.5), thick * 0.4, thick * 0.12, Vector2(phase, 1.0),
				Vector2(phase, 1.0), Slot.LIMB if shelled else body, part, 5, first)
	var tail: Array = p["tail"]
	if not tail.is_empty():
		_tail(tail, tail_size, sides, int(p.get("tufts", 150)))
	var hairs: Array = p.get("hairs", [])
	if hairs.size() == 3:
		_hairs(p["body"], girth, int(hairs[0]), int(hairs[1]), float(hairs[2]))


## Hairs standing off the body [param rows] ([method _loft]): [param round] of them round it at each of [param along] places.
func _hairs(rows: Array, girth: float, round: int, along: int, long: float) -> void:
	for j in along:
		var u := (float(j) + 0.5) / along
		var r := _row(rows, u * (rows.size() - 1))
		for k in round:
			var a := TAU * (float(k) + 0.5 * (j % 2)) / round
			var out := Vector3(cos(a), sin(a), 0.0)
			var foot := Vector3(out.x * r.y * girth, r.w + out.y * r.z * girth, r.x)
			var side := Vector3(-out.y, out.x, 0.0) * long * 0.06
			for q: Array in [[foot - side, 0.0], [foot + side, 0.0], [foot + out * long, 1.0]]:
				_point(q[0], out, Vector2(u, a / TAU), Vector2(u * 26.0, float(q[1])), Slot.BACK, Part.HAIR, 1.3)


## A round shape through [param rows] (forward, half width, half height, how high), its underside in [param under].
func _loft(rows: Array, girth: float, sides: int, slot: int, under: int, part: int) -> void:
	const CUT := 4
	var n := (rows.size() - 1) * CUT
	var rings: Array[Vector4] = []
	for j in n + 1:
		rings.append(_row(rows, float(j) / float(CUT)))
	for j in n:
		for k in sides:
			var low := sin(TAU * (float(k) + 0.5) / float(sides)) < -0.35
			for c: Vector2i in [Vector2i(0, k), Vector2i(1, k), Vector2i(1, k + 1), Vector2i(0, k), Vector2i(1, k + 1),
				Vector2i(0, k + 1)]:
				var r := rings[j + c.x]
				var before := rings[maxi(j + c.x - 1, 0)]
				var after := rings[mini(j + c.x + 1, n)]
				var a := TAU * float(c.y) / float(sides)
				var slope := -(after.z - before.z) / maxf(absf(after.x - before.x), 0.001) * signf(after.x - before.x)
				_point(Vector3(cos(a) * r.y * girth, r.w + sin(a) * r.z * girth, r.x),
					Vector3(cos(a) / maxf(r.y, 0.005), sin(a) / maxf(r.z, 0.005), 0.0).normalized()
						+ Vector3(0, 0, clampf(slope, -2, 2)),
					Vector2(float(j + c.x) / float(n), float(c.y) / float(sides)), Vector2.ZERO, under if low else slot, part)


# Where a row of [param of] begins: forward, aside, up.
static func _place(of: Array, side: float) -> Vector3:
	return Vector3(side * float(of[1]), float(of[2]), float(of[0]))


# A wing, `[root forward, aside, up, length, width]`, on side [param side]: a flat blade out to the side, broadest past its
# middle.
func _wing(w: Array, side: float) -> void:
	const CUT := 7
	var root := _place(w, side)
	var at := func(u: float, v: float) -> Vector3:
		var wide := float(w[4]) * sin(PI * pow(clampf(u, 0.02, 0.985), 1.35)) * 0.5 + float(w[4]) * 0.06
		return root + Vector3(side * u * float(w[3]), 0.0, (0.35 - v) * 2.0 * wide)
	for j in CUT:
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var u := (j + c.x) / CUT
			_point(at.call(u, c.y), Vector3.UP, Vector2(u, c.y), Vector2(side, u), Slot.WING, Part.WING)


## [param rows] read [param at] rows along, eased through them.
static func _row(rows: Array, at: float) -> Vector4:
	var i := clampi(int(at), 0, rows.size() - 2)
	var got: Array[Vector4] = []
	for k in 4:
		var r: Array = rows[clampi(i + k - 1, 0, rows.size() - 1)]
		got.append(Vector4(float(r[0]), float(r[1]), float(r[2]), float(r[3])))
	var out := got[1].cubic_interpolate(got[2], got[0], got[3], at - float(i))
	return Vector4(out.x, maxf(out.y, 0.0), maxf(out.z, 0.0), out.w)


func _limb(a: Vector3, b: Vector3, ra: float, rb: float, on_a: Vector2, on_b: Vector2, slot: int, part: int, sides: int,
		first := false) -> void:
	var axis := (b - a).normalized()
	var p1 := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var p2 := axis.cross(p1)
	for k in sides:
		var d: Array[Vector3] = []
		for e in 2:
			var t := TAU * float(k + e) / float(sides)
			d.append(p1 * cos(t) + p2 * sin(t))
		for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
			_point((b if c.x == 1 else a) + d[c.y] * (rb if c.x == 1 else ra), d[c.y],
				Vector2(float(c.x), float(k + c.y) / float(sides)), on_b if c.x == 1 else on_a, slot, part, 1.0, first)


## A tail bent up over its back, its hair standing off it.
func _tail(rows: Array, big: float, sides: int, tufts: int) -> void:
	const CUT := 4
	var n := (rows.size() - 1) * CUT
	var root := _row(rows, 0.0)
	var at: Array[Vector3] = []
	var wide: Array[Vector2] = []
	for j in n + 1:
		var r := _row(rows, float(j) / float(CUT))
		at.append(Vector3(0.0, root.w + (r.w - root.w) * big, root.x + (r.x - root.x) * big))
		wide.append(Vector2(r.y, r.z) * big)
	var faces: Array[Vector3] = []
	for j in n + 1:
		var fw := (at[mini(j + 1, n)] - at[maxi(j - 1, 0)]).normalized()
		faces.append(Vector3.RIGHT.cross(fw).normalized())
	for j in n:
		for k in sides:
			for c: Vector2i in [Vector2i(0, k), Vector2i(1, k), Vector2i(1, k + 1), Vector2i(0, k), Vector2i(1, k + 1),
				Vector2i(0, k + 1)]:
				var a := TAU * float(c.y) / float(sides)
				var i := j + c.x
				var d := Vector3.RIGHT * cos(a) * wide[i].x + faces[i] * sin(a) * wide[i].y
				_point(at[i] + d * 0.7, d.normalized(), Vector2(float(i) / float(n), float(c.y) / float(sides)),
					Vector2(float(i) / float(n), 0.0), Slot.BACK, Part.TAIL, 0.8)
	for h in tufts:
		var i := _r.randi_range(1, n - 1)
		var a := _r.randf() * TAU
		var d := Vector3.RIGHT * cos(a) * wide[i].x + faces[i] * sin(a) * wide[i].y
		var along := (at[i + 1] - at[i - 1]).normalized()
		var side := along.cross(d).normalized() * wide[i].y * 0.16
		var up := float(i) / float(n)
		var foot := at[i] + d * 0.55
		var tip := at[i] + d * _r.randf_range(1.0, 1.3) + along * wide[i].y * _r.randf_range(0.5, 1.1)
		for q: Array in [[foot - side, 0.8], [foot + side, 0.8], [tip, 1.25]]:
			_point(q[0], d.normalized(), Vector2(up, a / TAU), Vector2(up, 0.0), Slot.BACK, Part.TAIL, float(q[1]))
