extends RefCounted
class_name SparkBody

## SparkBody - static: a small living spark of electricity, a small agent's maker ([constant SmallAgent.MAKERS]) for what lives on
## the ground ([GroundLife]). Its mesh holds no shape, only what each face is - two to a home, each a core, its arcs and its pool
## of light, and the arc between them - and shaders/static.gdshader, which says what a vertex carries, lays them out.
##
## Test: tests/world/flock_unit.gd, tests/world/small_life_check.gd (drawn).

enum What { CORE, ARC, BETWEEN, POOL }
const SCALE := 8.0
const SHADER := preload("res://shaders/static.gdshader")
## The cells round the camera it is put in, farther out than a creature's: how many to a side, and how wide one is (cm).
const CELLS := [44, 8.0]
## Drawn over the miniature's sheet ([MiniatureSheet]), which shows nothing of what is seen through.
const PRIORITY := 60
## How far off its arcs and its pool are seen, in its own lengths, and how much longer than its kind's the longest is (the
## shader's).
const CLOSE := 110.0
const LARGEST := 1.25
const PROPORTIONS := {"type": "record", "required": true, "blurb": "How a spark is made.", "fields": {
	"arcs": {"type": "count", "required": true, "max": 8, "blurb": "How many arcs feel about each."},
	"pieces": {"type": "count", "required": true, "blurb": "How many pieces an arc is bent in."}}}

static var _meshes := {}
static var _lock := Mutex.new()

var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()


## What is drawn of sparks of [param values], each `[mesh, how many cells to a side]`: the cores as far as any is seen, the rest
## of them no farther than it is.
static func drawn(values: Dictionary, proportions: Dictionary) -> Array:
	var step := float(CELLS[1])
	var near := ceili(2.0 * (float(values["length"]) * LARGEST * CLOSE + step) / step)
	return [[_mesh(proportions, true), int(CELLS[0])], [_mesh(proportions, false), mini(near, int(CELLS[0]))]]


static func _mesh(proportions: Dictionary, cores: bool) -> ArrayMesh:
	var key := [proportions, cores]
	_lock.lock()
	var m: ArrayMesh = _meshes.get(key)
	_lock.unlock()
	if m != null:
		return m
	var b := SparkBody.new()
	var pieces := int(proportions["pieces"])
	for who in 2:
		if cores:
			b._strip(What.CORE, who, 0, 1, true)
			continue
		b._strip(What.POOL, who, 0, 5, true)
		for arc in int(proportions["arcs"]):
			b._strip(What.ARC, who, arc, pieces, false)
	if not cores:
		b._strip(What.BETWEEN, 0, 0, pieces * 2, false)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = b._v
	arrays[Mesh.ARRAY_TEX_UV] = b._uv
	arrays[Mesh.ARRAY_COLOR] = b._c
	m = GroundLife.shared(arrays)
	_lock.lock()
	_meshes[key] = m
	_lock.unlock()
	return m


## What [param mat] (shaders/static.gdshader) is told of sparks of [param values].
static func paint(mat: ShaderMaterial, values: Dictionary, _proportions: Dictionary) -> void:
	mat.render_priority = PRIORITY
	mat.set_shader_parameter("core_color", Color.from_string(String(values.get("mane_color", "")), Color("#eaf4ff")))
	mat.set_shader_parameter("arc_color", Color.from_string(String(values.get("color", "")), Color("#5aa8ff")))
	for k: String in ["glow", "arcs", "flicker", "pooled"]:
		mat.set_shader_parameter(k, float(values[k]))


## One seen close, drawn into [param img]: its core and its arcs.
static func picture(values: Dictionary, _proportions: Dictionary, seed: int, img: Image) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed
	var arc := Color.from_string(String(values["color"]), Color.CYAN)
	var core := Color.from_string(String(values["mane_color"]), Color.WHITE)
	var mid := Vector2(img.get_size()) * 0.5
	for k in 6:
		var at := mid
		var way := Vector2.from_angle(TAU * (float(k) + r.randf() * 0.7) / 6.0)
		for i in 14:
			at += way * 1.7 + Vector2(r.randfn(), r.randfn()) * 0.9
			img.fill_rect(Rect2i(Vector2i(at), Vector2i(2, 1)), arc.darkened(float(i) / 18.0))
	for y in range(-7, 8):
		for x in range(-7, 8):
			var d := Vector2(x, y).length() / 7.0
			var p := Vector2i(mid) + Vector2i(x, y)
			if d < 1.0:
				img.set_pixelv(p, img.get_pixelv(p).lerp(core if d < 0.5 else arc, 1.0 - d * d))


## A strip of [param n] pieces: along it 0 to 1 and across -1 to 1, or from corner to corner of a square where [param square] (cut
## across too, to lie on the land).
func _strip(what: int, who: int, arc: int, n: int, square: bool) -> void:
	var m := n if square else 1
	for j in n:
		for i in m:
			for c: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var across := float(i + c.x) / float(m) * 2.0 - 1.0
				var along := float(j + c.y) / float(n)
				_v.append(Vector3.ZERO)
				_uv.append(Vector2(across, along * 2.0 - 1.0 if square else along))
				_c.append(Color(float(what) / SCALE, float(who), float(arc) / SCALE, 1.0))
