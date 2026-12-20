extends RefCounted
class_name SerpentBody

## SerpentBody - the serpent dragon's body, a small agent's maker ([constant SmallAgent.MAKERS]): a tube from head to tail with
## a snout, an open jaw, eyes, antler-like horns, long whiskers, a mane, a ridge down its back, four small clawed legs and a tail
## fin, each as large as the agent's numbers say ([constant NUMBERS]: girth, head, horns, whiskers, mane, legs; a part at 0 is
## not built), in the proportions its kind's file gives ([constant PROPORTIONS], data/small_agents/): the tube's sides and rings,
## how thick it is down its length, its head's rings, where its legs are and its belly's and horns' colors. How each part is
## made is here. A mesh is built once for each set of proportions and numbers and shared by every agent that has them.
##
## Each vertex carries its place along the body (UV.x, 0 the head and 1 the tail's end) and where it sits off the spine there (its
## position: x to the right, y up, z forward, in lengths of the agent), so the shader (shaders/small_agent.gdshader) bends it
## along a spine handed each frame ([method Flights.spine]) and nothing is built again. A whisker's vertices sit further down the
## body the further out they are, so whiskers stream back along it as it turns. Its color says which of an agent's colors a face
## takes ([enum Slot], red over [constant SLOT_SCALE]) and how dark (green); UV.y how much it sways. Triangles share no vertex:
## every face is one color, flat.
##
## Test: tests/world/small_agent_unit.gd.

## Which of an agent's colors a face takes: its body, its belly, its mane and fins, its horns and claws, its eyes.
enum Slot { BODY, BELLY, MANE, HORN, EYE }
const SLOT_SCALE := 8.0
## A serpent's proportions, in lengths of the agent at numbers of 1 (a kind's `proportions`, [constant SmallAgent.SCHEMA]).
const PROPORTIONS := {"type": "record", "required": true, "blurb": "The serpent's proportions, in lengths of the agent.",
	"fields": {
	"sides": {"type": "count", "required": true, "blurb": "The tube's sides, its top a corner."},
	"rings": {"type": "count", "required": true, "blurb": "Its rings from the head to the tail's end."},
	"thin": {"type": "number", "required": true, "blurb": "How thick it is behind the head (a radius)..."},
	"thick": {"type": "number", "required": true, "blurb": "...and where it has swollen."},
	"swell": {"type": "vec2", "required": true,
		"blurb": "Where down the body it swells from the one to the other (0 the head, 1 the tail's end)."},
	"taper": {"type": "vec2", "required": true, "blurb": "Where it tapers toward the tail..."},
	"tip": {"type": "fraction", "required": true, "blurb": "...and how much of its thickness it has lost by the tail's end."},
	"belly": {"type": "fraction", "required": true, "blurb": "How far up its sides its belly comes, a share of its height."},
	"bands": {"type": "fraction", "required": true, "blurb": "How bright every other ring of the body is beside the rest."},
	"head": {"type": "list", "required": true, "of": {"type": "list", "of": {"type": "number"}},
		"blurb": "The head's rings back to front: each how far forward of the head's point it is, half its width, half its height and how high its middle sits."},
	"legs": {"type": "list", "required": true, "of": {"type": "fraction"},
		"blurb": "Where down the body its legs are, front and hind."},
	"belly_color": {"type": "color", "required": true, "blurb": "The color its belly is drawn toward..."},
	"belly_mix": {"type": "fraction", "required": true, "blurb": "...and how far from its body's."},
	"horn_color": {"type": "color", "required": true, "blurb": "Its horns' and claws' color."}}}
const SHADER := preload("res://shaders/small_agent.gdshader")

## The numbers a body is built from, each a share of how it is made.
const NUMBERS := ["girth", "head", "horns", "whiskers", "mane", "legs"]
## How its picture turns it, and looks down on it (radians).
const SEEN := Vector2(1.15, 0.25)

var _p := {}                        # its proportions ([constant PROPORTIONS])
var _sides := 6
var _v := PackedVector3Array()
var _uv := PackedVector2Array()
var _c := PackedColorArray()
var _girth := 1.0
var _head_size := 1.0
var _horn := 1.0
var _whisker_len := 1.0
var _mane_size := 1.0
var _leg := 1.0


## The mesh of an agent with [param values] ([method SmallAgent.values_of]) in [param proportions] ([constant PROPORTIONS]), built
## the first time they are asked for and shared after.
static func mesh(values: Dictionary, proportions: Dictionary) -> ArrayMesh:
	return BodyMesh.once("serpent", NUMBERS, values, proportions, func() -> ArrayMesh:
		return sized(values, proportions).built())


## A body of [param values] and [param proportions], nothing of it built.
static func sized(values: Dictionary, proportions: Dictionary) -> SerpentBody:
	var b := SerpentBody.new()
	b._p = proportions
	b._sides = int(proportions["sides"])
	b._girth = snappedf(float(values.get("girth", 1.0)), 0.01)
	b._head_size = snappedf(float(values.get("head", 1.0)), 0.01)
	b._horn = snappedf(float(values.get("horns", 1.0)), 0.01)
	b._whisker_len = snappedf(float(values.get("whiskers", 1.0)), 0.01)
	b._mane_size = snappedf(float(values.get("mane", 1.0)), 0.01)
	b._leg = snappedf(float(values.get("legs", 1.0)), 0.01)
	return b


## The serpent with [param values] winding through the air, seen from its side, drawn into [param img]: each winds by its own
## [param seed].
static func picture(values: Dictionary, proportions: Dictionary, seed: int, img: Image) -> void:
	var b := sized(values, proportions)
	b._lay()
	var body := _color(values.get("color"), Color("#f2b631"))
	var paints := [body, body.lerp(Color(String(proportions["belly_color"])), float(proportions["belly_mix"])),
		_color(values.get("mane_color"), Color("#d8322b")), Color(String(proportions["horn_color"])), Color.BLACK]
	# (its colors as bright as they are by day, where they shade themselves)
	var wind := absf(fposmod(float(seed) * 0.618034, 1.0)) * 0.9
	var pic := BodyPicture.new()
	for i in range(0, b._v.size(), 3):
		pic.add(_wound(b._v[i], b._uv[i].x, wind), _wound(b._v[i + 1], b._uv[i + 1].x, wind),
			_wound(b._v[i + 2], b._uv[i + 2].x, wind), paints[clampi(roundi(b._c[i].r * SLOT_SCALE), 0, 4)])
	pic.draw(img, SEEN.x, SEEN.y)


## Where a point off the spine [param u] down the body is, the body wound in two coils begun [param wind] round.
static func _wound(p: Vector3, u: float, wind: float) -> Vector3:
	var a := (u * 1.35 + wind) * TAU
	var on := Vector3(0.1 * cos(a), 0.13 * sin(a), -u * 0.62)
	var fw := -Vector3(-0.1 * sin(a), 0.13 * cos(a), -0.62 / (1.35 * TAU)).normalized()
	var side := Vector3.UP.cross(fw).normalized()
	var out := side * p.x + fw.cross(side) * p.y + fw * p.z
	return on + out * 1.25


## A material for an agent with [param values] in [param proportions]: its colors and glow ([method paint]).
static func material(values: Dictionary, proportions: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	paint(mat, values, proportions)
	return mat


## [param mat] given the colors of an agent with [param values] in [param proportions]: its body, its belly toward the belly's
## color, its mane and fins, its horns, and its glow.
static func paint(mat: ShaderMaterial, values: Dictionary, proportions: Dictionary) -> void:
	var body := _color(values.get("color"), Color("#f2b631"))
	mat.set_shader_parameter("body_color", body)
	mat.set_shader_parameter("belly_color", body.lerp(Color(String(proportions["belly_color"])),
		float(proportions["belly_mix"])))
	mat.set_shader_parameter("mane_color", _color(values.get("mane_color"), Color("#d8322b")))
	mat.set_shader_parameter("horn_color", Color(String(proportions["horn_color"])))
	mat.set_shader_parameter("glow", float(values.get("glow", 1.0)))


static func _color(v: Variant, otherwise: Color) -> Color:
	return Color.html(String(v)) if v is String and Color.html_is_valid(String(v)) else otherwise


## How thick this body is at [param u] (0 the head, 1 the tail's end): its radius, in lengths of the agent.
func _r(u: float) -> float:
	var swell: Array = _p["swell"]
	var taper: Array = _p["taper"]
	return lerpf(float(_p["thin"]), float(_p["thick"]), smoothstep(float(swell[0]), float(swell[1]), u)) \
		* (1.0 - float(_p["tip"]) * smoothstep(float(taper[0]), float(taper[1]), u)) * _girth


## Its parts laid in turn.
func _lay() -> void:
	_body()
	_head()
	if _horn > 0.0:
		_horns()
	if _whisker_len > 0.0:
		_whiskers()
	if _mane_size > 0.0:
		_mane()
		_ridge()
	if _leg > 0.0:
		_legs()
	_tail()


## The mesh of them.
func built() -> ArrayMesh:
	_lay()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _v
	arrays[Mesh.ARRAY_TEX_UV] = _uv
	arrays[Mesh.ARRAY_COLOR] = _c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func _tri(a: Vector3, b: Vector3, c: Vector3, u: Vector3, slot: int, shade := 1.0, sway := Vector3.ZERO) -> void:
	_v.append_array(PackedVector3Array([a, b, c]))
	_uv.append_array(PackedVector2Array([Vector2(u.x, sway.x), Vector2(u.y, sway.y), Vector2(u.z, sway.z)]))
	var col := Color(float(slot) / SLOT_SCALE, shade, 0.0, 1.0)
	_c.append_array(PackedColorArray([col, col, col]))


func _quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, u: Vector4, slot: int, shade := 1.0, sway := Vector4.ZERO) -> void:
	_tri(a, b, c, Vector3(u.x, u.y, u.z), slot, shade, Vector3(sway.x, sway.y, sway.z))
	_tri(a, c, d, Vector3(u.x, u.z, u.w), slot, shade, Vector3(sway.x, sway.z, sway.w))


## A ring of the tube's sides, its top a corner: half [param w] wide and [param h] high, its middle [param y] up, [param z]
## forward.
func _ring(w: float, h: float, y: float, z: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in _sides:
		var a := PI * 0.5 + TAU * float(k) / float(_sides)
		out.append(Vector3(cos(a) * w, y + sin(a) * h, z))
	return out


## A small number from 0 to 1 for [param n], the same each time: how a face's shade varies.
static func _jitter(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


## Rings [param rings] joined side to side, ring j at [param us][j] down the body; a face lower than [param belly] of its ring's
## height is the belly's.
func _tube(rings: Array[PackedVector3Array], us: PackedFloat32Array, belly: float, banded: bool) -> void:
	for j in rings.size() - 1:
		var lo := INF
		var hi := -INF
		for p: Vector3 in rings[j]:
			lo = minf(lo, p.y)
			hi = maxf(hi, p.y)
		for k in _sides:
			var k1 := (k + 1) % _sides
			var a := rings[j][k]
			var b := rings[j + 1][k]
			var c := rings[j + 1][k1]
			var d := rings[j][k1]
			var under := (a.y + d.y) * 0.5 < lerpf(lo, hi, belly)
			var shade := ((1.0 if j % 2 == 0 else float(_p["bands"])) if banded else 1.0) * (0.93 + 0.12 * _jitter(j * 7 + k))
			_quad(a, b, c, d, Vector4(us[j], us[j + 1], us[j + 1], us[j]), Slot.BELLY if under else Slot.BODY, shade)


## The body, a tube from the head to the tail's end, closed there.
func _body() -> void:
	var rings: Array[PackedVector3Array] = []
	var us := PackedFloat32Array()
	var count := int(_p["rings"])
	for j in count:
		var u := float(j) / float(count - 1)
		us.append(u)
		rings.append(_ring(_r(u), _r(u), 0.0, 0.0))
	_tube(rings, us, float(_p["belly"]), true)
	var end := rings[count - 1]
	for k in _sides:
		_tri(end[k], Vector3(0.0, 0.0, -0.01), end[(k + 1) % _sides], Vector3.ONE, Slot.BODY, 0.9)


## The head: rings of its own, all at the head's point, closed behind and at the nose; an open jaw under it and an eye each side.
func _head() -> void:
	var rings: Array[PackedVector3Array] = []
	var us := PackedFloat32Array()
	var g := _head_size
	for h: Array in _p["head"]:
		rings.append(_ring(float(h[1]) * g, float(h[2]) * g, float(h[3]) * g, float(h[0]) * g))
		us.append(0.0)
	_tube(rings, us, float(_p["belly"]), false)
	var back := rings[0]
	var front := rings[rings.size() - 1]
	for k in _sides:
		_tri(back[k], back[(k + 1) % _sides], Vector3(0.0, 0.01, -0.058) * g, Vector3.ZERO, Slot.BODY, 0.9)
		_tri(front[k], Vector3(0.0, -0.004, 0.115) * g, front[(k + 1) % _sides], Vector3.ZERO, Slot.BODY, 1.05)
	var j0 := PackedVector3Array([Vector3(-0.032, -0.021, 0.0) * g, Vector3(0.0, -0.04, -0.006) * g,
		Vector3(0.032, -0.021, 0.0) * g])
	var j1 := PackedVector3Array([Vector3(-0.017, -0.027, 0.1) * g, Vector3(0.0, -0.038, 0.094) * g,
		Vector3(0.017, -0.027, 0.1) * g])
	for k in 3:
		var k1 := (k + 1) % 3
		_quad(j0[k], j1[k], j1[k1], j0[k1], Vector4.ZERO, Slot.BELLY, 0.95)
	_tri(j1[0], j1[1], j1[2], Vector3.ZERO, Slot.BELLY)
	for s: float in [-1.0, 1.0]:
		var e := Vector3(s * 0.047, 0.025, 0.035) * g
		var base := PackedVector3Array([e + Vector3(0.0, 0.008, -0.006) * g, e + Vector3(0.0, -0.005, -0.007) * g,
			e + Vector3(0.0, 0.0, 0.009) * g])
		var tip := e + Vector3(s * 0.008, 0.0, 0.0) * g
		for k in 3:
			_tri(base[k], base[(k + 1) % 3], tip, Vector3.ZERO, Slot.EYE)


## A three-sided limb from [param a] to [param b], [param ra] thick at one end and [param rb] at the other, at [param u] down
## the body.
func _prism(a: Vector3, b: Vector3, ra: float, rb: float, u: float, slot: int) -> void:
	var axis := (b - a).normalized()
	var p1 := axis.cross(Vector3(0.0, 0.0, 1.0) if absf(axis.z) < 0.9 else Vector3(1.0, 0.0, 0.0)).normalized()
	var p2 := axis.cross(p1)
	var ra3 := PackedVector3Array()
	var rb3 := PackedVector3Array()
	for k in 3:
		var th := TAU * float(k) / 3.0
		ra3.append(a + (p1 * cos(th) + p2 * sin(th)) * ra)
		rb3.append(b + (p1 * cos(th) + p2 * sin(th)) * rb)
	for k in 3:
		var k1 := (k + 1) % 3
		_quad(ra3[k], rb3[k], rb3[k1], ra3[k1], Vector4(u, u, u, u), slot, 0.9 + 0.1 * float(k))
	_tri(rb3[0], rb3[1], rb3[2], Vector3(u, u, u), slot)


## Two horns branching up and back from behind the brow, each with a tine, as long as its horns' number says.
func _horns() -> void:
	var g := _head_size
	for s: float in [-1.0, 1.0]:
		var base := Vector3(s * 0.022, 0.038, -0.006) * g
		var tip := base + (Vector3(s * 0.045, 0.098, -0.11) * g - base) * _horn
		var fork := base.lerp(tip, 0.45)
		_prism(base, tip, 0.009 * g, 0.0018 * g, 0.0, Slot.HORN)
		_prism(fork, fork + (Vector3(s * 0.056, 0.11, -0.042) * g - base.lerp(Vector3(s * 0.045, 0.098, -0.11) * g, 0.45))
			* _horn, 0.006 * g, 0.0012 * g, 0.0, Slot.HORN)


## Where a whisker [param a] of the way out (0 its root by the nose, 1 its tip) sits, on side [param s]: further down the body
## the further out, so it streams back along it.
static func _whisker(s: float, a: float) -> Vector3:
	return Vector3(s * (0.029 + 0.08 * a), -0.007 - 0.03 * a + 0.02 * a * a, 0.1 * pow(1.0 - a, 1.4))


## Two long whiskers from the snout, ribbons that thin to their tips and sway, as long as its whiskers' number says.
func _whiskers() -> void:
	var n := 7
	for s: float in [-1.0, 1.0]:
		var root := _whisker(s, 0.0)
		for j in n - 1:
			var a0 := float(j) / float(n - 1)
			var a1 := float(j + 1) / float(n - 1)
			var p0 := root * _head_size + (_whisker(s, a0) - root) * _whisker_len
			var p1 := root * _head_size + (_whisker(s, a1) - root) * _whisker_len
			var w0 := Vector3.UP * 0.007 * (1.0 - 0.7 * a0)
			var w1 := Vector3.UP * 0.007 * (1.0 - 0.7 * a1)
			_quad(p0 + w0, p1 + w1, p1 - w1, p0 - w0, Vector4(0.2 * a0, 0.2 * a1, 0.2 * a1, 0.2 * a0), Slot.MANE, 1.0,
				Vector4(a0, a1, a1, a0))


## The mane: flames of it along the neck behind the head, up its middle and out each side, leaning back, as tall as its mane's
## number says.
func _mane() -> void:
	for m in 6:
		var u := 0.026 * float(m)
		var r := _r(u)
		var h := (0.055 - 0.005 * float(m)) * _mane_size
		_tri(Vector3(0.0, r * 0.85, 0.0), Vector3(0.0, r + h, 0.0), Vector3(0.0, r * 0.85, 0.0),
			Vector3(u, u + 0.055, u + 0.03), Slot.MANE, 1.0 - 0.04 * float(m))
		for s: float in [-1.0, 1.0]:
			var at := Vector3(s * r * 0.65, r * 0.6, 0.0)
			_tri(at, at + Vector3(s * 0.03, 0.022, 0.0) * _mane_size, at, Vector3(u, u + 0.06, u + 0.03), Slot.MANE, 0.9)


## A ridge of fins down the back, smaller toward the tail.
func _ridge() -> void:
	var u := 0.17
	while u < 0.95:
		var h := (0.02 * (1.0 - u) + 0.006) * _mane_size
		_tri(Vector3(0.0, _r(u) * 0.95, 0.0), Vector3(0.0, _r(u + 0.012) + h, 0.0),
			Vector3(0.0, _r(u + 0.026) * 0.95, 0.0), Vector3(u, u + 0.034, u + 0.026), Slot.MANE)
		u += 0.032


## Four small legs, the front reaching forward and the hind back, each with three claws, as long as its legs' number says.
func _legs() -> void:
	var l := _leg
	for at: float in _p["legs"]:
		var r := _r(at)
		var lean := 1.0 if at < 0.4 else -1.0
		for s: float in [-1.0, 1.0]:
			var hip := Vector3(s * r * 0.7, -r * 0.5, 0.0)
			var knee := Vector3(s * r, -r, 0.0) + Vector3(s * 0.026, -0.018, -0.012) * l
			var foot := Vector3(s * r, -r, 0.0) + Vector3(s * 0.03, -0.042, 0.012 * lean) * l
			_prism(hip, knee, 0.0085 * l, 0.0065 * l, at, Slot.BODY)
			_prism(knee, foot, 0.0065 * l, 0.0045 * l, at, Slot.BODY)
			for c in 3:
				var spread := float(c - 1) * 0.6
				var tip := foot + Vector3(s * 0.004 + sin(spread) * 0.009, -0.006, cos(spread) * 0.012) * l
				_tri(foot + Vector3(0.0, 0.003, 0.0) * l, tip, foot + Vector3(0.0, -0.003, 0.0) * l, Vector3(at, at, at),
					Slot.HORN)


## The tail's fin: a fin up and down at its end and a flame out each side, as large as its mane's number says (at least a stub).
func _tail() -> void:
	var f := maxf(_mane_size, 0.3)
	for s: float in [-1.0, 1.0]:
		_tri(Vector3(0.0, s * _r(0.88), 0.0), Vector3(0.0, s * 0.045, -0.02) * f, Vector3(0.0, s * 0.004, 0.0),
			Vector3(0.88, 1.0, 1.0), Slot.MANE)
		_tri(Vector3(0.0, 0.004, 0.0), Vector3(s * 0.03, 0.01, -0.05) * f, Vector3(0.0, -0.004, 0.0), Vector3.ONE, Slot.MANE,
			0.9)
	_tri(Vector3(-0.004, 0.0, 0.0), Vector3(0.0, 0.0, -0.065) * f, Vector3(0.004, 0.0, 0.0), Vector3.ONE, Slot.MANE)
