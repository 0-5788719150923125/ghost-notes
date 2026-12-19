extends RefCounted
class_name FlockBody

## FlockBody - a flock: many small fliers that are one small agent ([constant SmallAgent.MAKERS]) - starlings, swallows, gnats,
## moths, by its numbers. One is a few faces built here in the proportions its kind's file gives ([constant PROPORTIONS],
## data/small_agents/); all of them are one MultiMesh, and the card places each from its number and the clock
## (shaders/flock.gdshader): a frame tells it the spine its track has, as it tells any agent's, however many there are.
##
## Its `apart` is how far from one another they keep, in their own lengths, so how much sky the flock fills follows from that and
## how many they are ([method reach]): the length the routines fly it by.
##
## A vertex is in lengths of one, its nose toward +z: COLOR.r its slot over 8, COLOR.g its shade, COLOR.b 1 on a wing, spread
## level.
##
## Test: tests/world/flock_unit.gd, tests/world/small_life_check.gd (drawn).

enum Slot { BACK, BREAST, WING, BEAK }
const SLOT_SCALE := 8.0
const SHADER := preload("res://shaders/flock.gdshader")
const PROPORTIONS := {"type": "record", "required": true, "blurb": "One of the flock, in its own lengths.", "fields": {
	"sides": {"type": "count", "required": true, "blurb": "How many sides its body has round."},
	"body": {"type": "list", "required": true, "of": {"type": "list", "of": {"type": "number"}},
		"blurb": "Its body from beak to rump: how far forward, half its width, half its height, how high its middle sits."},
	"wing": {"type": "list", "required": true, "of": {"type": "list", "of": {"type": "number"}},
		"blurb": "The right wing spread, out from its root to its tip: how far out, its front edge, its back edge (forward of the middle)."},
	"wrist": {"type": "number", "required": true, "blurb": "How far out the wing bends as it beats."},
	"tail": {"type": "list", "required": true, "of": {"type": "number"},
		"blurb": "Its tail: where it grows from, how long, half its width at the end."}}}
## The flock's length is never more than this (m): past it they keep closer.
const LONGEST := 2.5
## The flock's length over what one takes up, by the ball it fills (shaders/flock.gdshader, HALF).
const FILLS := 2.28

static var _meshes := {}
static var _lock := Mutex.new()

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()


## How many of them [param values] says.
static func many(values: Dictionary) -> int:
	return clampi(int(values.get("many", 200)), 1, 1000)


## How long the flock of [param values] is, first to last (m).
static func reach(values: Dictionary) -> float:
	return clampf(float(values["length"]) * 0.01 * float(values["apart"]) * FILLS * pow(float(many(values)), 1.0 / 3.0),
		0.05, LONGEST)


## An agent's body is nothing of itself: all that is seen of a flock is its [method coat].
static func mesh(_values: Dictionary, _proportions: Dictionary) -> ArrayMesh:
	return ArrayMesh.new()


## The flock of [param values], [param length] (m) first to last ([method reach]).
static func coat(values: Dictionary, proportions: Dictionary, length: float) -> Array[GeometryInstance3D]:
	var n := many(values)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one(values, proportions)
	mm.instance_count = n
	for i in n:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	var mat := material(values, proportions)
	mat.set_shader_parameter("gap", length / (FILLS * pow(float(n), 1.0 / 3.0)))
	var shown := MultiMeshInstance3D.new()
	shown.name = "Flock"
	shown.multimesh = mm
	shown.material_override = mat
	return [shown]


static func material(values: Dictionary, proportions: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	paint(mat, values, proportions)
	return mat


static func paint(mat: ShaderMaterial, values: Dictionary, proportions: Dictionary) -> void:
	mat.set_shader_parameter("back_color", Color.from_string(String(values.get("color", "")), Color("#1b1c24")))
	mat.set_shader_parameter("breast_color", Color.from_string(String(values.get("mane_color", "")), Color("#4a4238")))
	mat.set_shader_parameter("glow", float(values.get("glow", 0.0)))
	mat.set_shader_parameter("each_long", float(values["length"]) * 0.01)
	mat.set_shader_parameter("pace", float(values["speed"]) * 0.01)
	for k: String in ["beats", "restless", "splits"]:
		mat.set_shader_parameter(k, float(values[k]))
	mat.set_shader_parameter("salt", int(values.get("seed", 1)) % 1000000 + 1)
	var rows: Array = proportions["wing"]
	mat.set_shader_parameter("shoulder", float((rows[0] as Array)[0]))
	mat.set_shader_parameter("wrist", float(proportions["wrist"]) * float(values.get("wings", 1.0)))


## One of them, as [param values] and [param proportions] make it; built once for each set of them and shared.
static func one(values: Dictionary, proportions: Dictionary) -> ArrayMesh:
	var key: Array = [proportions]
	for k: String in ["wings", "tail", "fork"]:
		key.append(snappedf(float(values.get(k, 1.0)), 0.01))
	_lock.lock()
	var m: ArrayMesh = _meshes.get(key)
	_lock.unlock()
	if m != null:
		return m
	var b := FlockBody.new()
	b._body(proportions)
	b._wings(proportions, float(key[1]))
	b._tail(proportions, float(key[2]), float(key[3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b._v
	arrays[Mesh.ARRAY_NORMAL] = b._n
	arrays[Mesh.ARRAY_COLOR] = b._c
	m = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_lock.lock()
	_meshes[key] = m
	_lock.unlock()
	return m


## [param values] drawn small on the dark: specks, close together in the middle.
static func picture(values: Dictionary, _proportions: Dictionary, seed: int, img: Image) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var c := Color.from_string(String(values["color"]), Color.WHITE).lerp(Color(0.75, 0.78, 0.85), 0.55)
	var size := Vector2(img.get_size())
	for i in mini(many(values), 260):
		var at := Vector2(0.5 + r.randfn(0.0, 0.17), 0.5 + r.randfn(0.0, 0.12)) * size
		var w := r.randi_range(1, 2)
		img.fill_rect(Rect2i(Vector2i(at), Vector2i(w + 1, w)), c.darkened(r.randf() * 0.4))


func _point(p: Vector3, n: Vector3, slot: int, shade: float, wing: float) -> void:
	_v.append(p)
	_n.append(n)
	_c.append(Color(float(slot) / SLOT_SCALE, shade, wing, 1.0))


func _body(p: Dictionary) -> void:
	var rows: Array = p["body"]
	var sides := int(p["sides"])
	for j in rows.size() - 1:
		var ends: Array = [rows[j], rows[j + 1]]
		for k in sides:
			var slot := Slot.BEAK if j == 0 else (Slot.BREAST if sin(TAU * (float(k) + 0.5) / float(sides)) < -0.2 else Slot.BACK)
			for c: Vector2i in [Vector2i(0, k), Vector2i(1, k), Vector2i(1, k + 1), Vector2i(0, k), Vector2i(1, k + 1),
				Vector2i(0, k + 1)]:
				var r: Array = ends[c.x]
				var a := TAU * float(c.y) / float(sides)
				_point(Vector3(cos(a) * float(r[1]), float(r[3]) + sin(a) * float(r[2]), float(r[0])),
					Vector3(cos(a), sin(a), 0.0), slot, 1.0, 0.0)


func _wings(p: Dictionary, big: float) -> void:
	var rows: Array = p["wing"]
	var root := float((rows[0] as Array)[0])
	for s: float in [-1.0, 1.0]:
		for j in rows.size() - 1:
			var a: Array = rows[j]
			var b: Array = rows[j + 1]
			var xa := s * (root + (float(a[0]) - root) * big)
			var xb := s * (root + (float(b[0]) - root) * big)
			var q := [Vector3(xa, 0.02, float(a[1])), Vector3(xb, 0.02, float(b[1])), Vector3(xb, 0.02, float(b[2])),
				Vector3(xa, 0.02, float(a[2]))]
			for k: int in [0, 1, 2, 0, 2, 3]:
				_point(q[k], Vector3.UP, Slot.WING, 1.0 if k < 2 else 0.75, 1.0)


func _tail(p: Dictionary, big: float, fork: float) -> void:
	var t: Array = p["tail"]
	var from := float(t[0])
	var back := from - float(t[1]) * big
	var wide := float(t[2])
	# (forked, its middle is cut in toward where it grows from)
	var mid := Vector3(0.0, 0.01, lerpf(back, from, 0.75 * clampf(fork, 0.0, 1.0)))
	for s: float in [-1.0, 1.0]:
		for q: Vector3 in [Vector3(0.0, 0.01, from), Vector3(s * wide, 0.01, back), mid, Vector3(0.0, 0.01, from),
			Vector3(s * 0.04, 0.01, from), Vector3(s * wide, 0.01, back)]:
			_point(q, Vector3.UP, Slot.WING, 0.9, 0.0)
