extends RefCounted
class_name RaptorBody

## RaptorBody - a great bird of prey's body, a small agent's maker ([constant SmallAgent.MAKERS]): a smooth body with a hooked
## beak, feet drawn up and the bones of two broad wings, its feathers laid over all of it apart ([RaptorCoat]) - in the
## proportions its kind's file gives ([constant PROPORTIONS], data/small_agents/) and as large as the agent's numbers say
## ([constant NUMBERS]). A mesh is built once for each set of them and shared.
##
## Its vertices are as [WyvernBody]'s: a place down the body (UV.x), where it sits off the spine there, a wing's marked by the
## color's blue and all at its shoulder; UV2 is where a point is on its feather (across -1 to 1, along 0 to 1). The shader is
## shaders/raptor.gdshader.
##
## Test: tests/world/wyvern_body_unit.gd.

## Which of an agent's colors a face takes: its back, its breast, its long feathers, its beak and feet, its eyes, its head.
enum Slot { BODY, BELLY, FLIGHT, HORN, EYE, CROWN }
const SLOT_SCALE := 8.0
const RINGS := {"type": "list", "of": {"type": "number"}}
const PROPORTIONS := {"type": "record", "required": true, "blurb": "The bird's proportions, in lengths of the agent.", "fields": {
	"sides": {"type": "count", "required": true, "blurb": "How many sides its body has round."},
	"body": {"type": "list", "required": true, "of": RINGS,
		"blurb": "Its body from crown to rump: how far down it is (0 the head, 1 the tail's end), half its width, half its height, how high its middle sits."},
	"crown": {"type": "fraction", "required": true, "blurb": "How far down the body its head's color goes."},
	"wing_at": {"type": "fraction", "required": true, "blurb": "Where down the body its shoulders are."},
	"wing": {"type": "list", "required": true, "of": RINGS,
		"blurb": "The right wing's bones spread, out from the spine and forward of the shoulder: shoulder, elbow, wrist, the hand's end."},
	"primaries": {"type": "list", "required": true, "of": {"type": "number"},
		"blurb": "The hand's feathers: how many, how long the longest, how wide, how far round they fan (degrees)."},
	"secondaries": {"type": "list", "required": true, "of": {"type": "number"},
		"blurb": "The arm's: how many, how long, how wide."},
	"tail": {"type": "list", "required": true, "of": {"type": "number"},
		"blurb": "The tail's: how many, how long, how wide, how far round they fan (degrees), and where down the body they grow from."},
	"belly_color": {"type": "color", "required": true, "blurb": "The color its breast is drawn toward..."},
	"belly_mix": {"type": "fraction", "required": true, "blurb": "...and how far from its back's."},
	"horn_color": {"type": "color", "required": true, "blurb": "Its beak's and feet's color."}}}
const SHADER := preload("res://shaders/raptor.gdshader")
const NUMBERS := ["girth", "wings", "tail"]
const RINGS_DOWN := 36
## How its picture turns it, and looks down on it (radians).
const SEEN := Vector2(0.6, 0.75)

var _p := {}
var _girth := 1.0
var _wing := 1.0
var _tail_size := 1.0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()


static func mesh(values: Dictionary, proportions: Dictionary) -> ArrayMesh:
	return BodyMesh.once("raptor", NUMBERS, values, proportions, func() -> ArrayMesh:
		return sized(values, proportions).built())


## A body of [param values] and [param proportions], nothing of it built.
static func sized(values: Dictionary, proportions: Dictionary) -> RaptorBody:
	var b := RaptorBody.new()
	b._p = proportions
	b._girth = snappedf(float(values.get("girth", 1.0)), 0.01)
	b._wing = snappedf(float(values.get("wings", 1.0)), 0.01)
	b._tail_size = snappedf(float(values.get("tail", 1.0)), 0.01)
	return b


## What is drawn over it as it flies ([RaptorCoat]), in the one material every piece of it shares.
static func coat(values: Dictionary, proportions: Dictionary, length: float) -> Array[GeometryInstance3D]:
	return RaptorCoat.drawn(values, proportions, RaptorCoat.material(values, proportions), length)


static func material(values: Dictionary, proportions: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	paint(mat, values, proportions)
	return mat


static func paint(mat: ShaderMaterial, values: Dictionary, proportions: Dictionary) -> void:
	var body := Color.from_string(String(values.get("color", "")), Color("#4a3322"))
	mat.set_shader_parameter("body_color", body)
	mat.set_shader_parameter("belly_color", body.lerp(Color(String(proportions["belly_color"])), float(proportions["belly_mix"])))
	mat.set_shader_parameter("flight_color", body.darkened(0.45))
	mat.set_shader_parameter("crown_color", Color.from_string(String(values.get("mane_color", "")), Color("#b07a3a")))
	mat.set_shader_parameter("horn_color", Color(String(proportions["horn_color"])))
	mat.set_shader_parameter("glow", float(values.get("glow", 0.0)))
	var bones: Array = proportions["wing"]
	var big := float(values.get("wings", 1.0))
	var out := float((bones[0] as Array)[0])
	mat.set_shader_parameter("shoulder", out)
	mat.set_shader_parameter("wrist", out + (float((bones[2] as Array)[0]) - out) * big)


## The bird with [param values] as it soars, seen from over its shoulder, drawn into [param img].
static func picture(values: Dictionary, proportions: Dictionary, _seed: int, img: Image) -> void:
	var b := sized(values, proportions)
	b._lay()
	var body := Color.from_string(String(values.get("color", "")), Color("#4a3322")).lightened(0.12)
	var paints := [body, body.lerp(Color(String(proportions["belly_color"])), float(proportions["belly_mix"])),
		body.darkened(0.3),
		Color(String(proportions["horn_color"])), Color.BLACK,
		Color.from_string(String(values.get("mane_color", "")), Color("#b07a3a"))]
	var pic := BodyPicture.new()
	for i in range(0, b._v.size(), 3):
		pic.add(_flown(b._v[i], b._uv[i].x), _flown(b._v[i + 1], b._uv[i + 1].x), _flown(b._v[i + 2], b._uv[i + 2].x),
			(paints[clampi(roundi(b._c[i].r * SLOT_SCALE), 0, 5)] as Color) * b._c[i].g)
	RaptorCoat.pictured(values, proportions, pic, paints, _flown)
	pic.draw(img, SEEN.x, SEEN.y)


## Where a point off the spine [param u] down the body is as it glides: the spine straight, the wings a little raised.
static func _flown(p: Vector3, u: float) -> Vector3:
	return Vector3(p.x, p.y + absf(p.x) * 0.16, p.z - u)


func _lay() -> void:
	_body()
	_face()
	_feet()
	for s: float in [-1.0, 1.0]:
		_winged(s)


func built() -> ArrayMesh:
	_lay()
	return BodyMesh.of(_v, _n, _uv, _uv2, _c)


func _point(p: Vector3, n: Vector3, u: float, on: Vector2, slot: int, shade: float, wing: float) -> void:
	_v.append(p)
	_n.append(n)
	_uv.append(Vector2(u, 0.0))
	_uv2.append(on)
	_c.append(Color(float(slot) / SLOT_SCALE, shade, wing, 1.0))


## Half its width, half its height and how high its middle sits [param u] down the body.
func _at(u: float) -> Vector3:
	var rows: Array = _p["body"]
	for i in range(1, rows.size()):
		var b: Array = rows[i]
		if u <= float(b[0]) or i == rows.size() - 1:
			var a: Array = rows[i - 1]
			var k := smoothstep(0.0, 1.0, clampf((u - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0))
			return Vector3(lerpf(float(a[1]), float(b[1]), k) * _girth, lerpf(float(a[2]), float(b[2]), k) * _girth,
				lerpf(float(a[3]), float(b[3]), k))
	return Vector3.ZERO


func _body() -> void:
	var rows: Array = _p["body"]
	var last := float((rows[rows.size() - 1] as Array)[0])
	var sides := int(_p["sides"])
	var crown := float(_p["crown"])
	for j in RINGS_DOWN:
		var u := [last * float(j) / float(RINGS_DOWN), last * float(j + 1) / float(RINGS_DOWN)]
		var r := [_at(u[0]), _at(u[1])]
		for k in sides:
			var mid := sin(PI * 0.5 + TAU * (float(k) + 0.5) / float(sides))
			var slot := Slot.CROWN if u[0] < crown + 0.03 * mid else (Slot.BELLY if mid < -0.25 else Slot.BODY)
			for c: Vector2i in [Vector2i(0, k), Vector2i(1, k), Vector2i(1, k + 1), Vector2i(0, k), Vector2i(1, k + 1),
				Vector2i(0, k + 1)]:
				var th := PI * 0.5 + TAU * float(c.y) / float(sides)
				var ring: Vector3 = r[c.x]
				_point(Vector3(cos(th) * ring.x, ring.z + sin(th) * ring.y, 0.0),
					Vector3(cos(th) / maxf(ring.x, 0.0001), sin(th) / maxf(ring.y, 0.0001), 0.0).normalized(), u[c.x],
					Vector2(float(c.y) / float(sides), u[c.x]), slot, 1.0, 0.0)


## A hooked beak, and an eye under a brow each side.
func _face() -> void:
	var r := _at(0.03)
	var front := Vector3(0.0, r.z * 0.6 - 0.002, 0.0)
	var line := [front + Vector3(0.0, 0.004, -0.012), front + Vector3(0.0, 0.004, 0.022), front + Vector3(0.0, -0.006, 0.04),
		front + Vector3(0.0, -0.021, 0.043)]
	var thick := [0.017, 0.0125, 0.0075, 0.0]
	for i in 3:
		_bone(line[i], line[i + 1], thick[i], thick[i + 1], 0.0, Slot.HORN)
	for s: float in [-1.0, 1.0]:
		_bone(Vector3(s * 0.017, r.z + 0.007, -0.016), Vector3(s * 0.027, r.z + 0.007, -0.014), 0.0062, 0.0, 0.0, Slot.EYE)
		_bone(Vector3(s * 0.013, r.z + 0.014, 0.002), Vector3(s * 0.027, r.z + 0.015, -0.032), 0.005, 0.0, 0.0, Slot.CROWN)


## A round limb from [param a] to [param b], [param ra] thick to [param rb].
func _bone(a: Vector3, b: Vector3, ra: float, rb: float, u: float, slot: int, wing := 0.0, sides := 8) -> void:
	var axis := (b - a).normalized()
	var p1 := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var p2 := axis.cross(p1)
	for k in sides:
		var d0 := p1 * cos(TAU * float(k) / float(sides)) + p2 * sin(TAU * float(k) / float(sides))
		var d1 := p1 * cos(TAU * float(k + 1) / float(sides)) + p2 * sin(TAU * float(k + 1) / float(sides))
		for c: Array in [[a + d0 * ra, d0], [b + d0 * rb, d0], [b + d1 * rb, d1], [a + d0 * ra, d0], [b + d1 * rb, d1],
				[a + d1 * ra, d1]]:
			_point(c[0], c[1], u, Vector2(0.0, 0.5), slot, 1.0, wing)


## Feet drawn up under the tail, closed.
func _feet() -> void:
	var u := 0.56
	var r := _at(u)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(s * r.x * 0.5, r.z - r.y * 0.75, 0.02)
		var foot := hip + Vector3(0.0, -0.016, -0.07)
		_bone(hip + Vector3(0.0, 0.01, 0.02), hip.lerp(foot, 0.5), 0.024, 0.011, u, Slot.BELLY)
		_bone(hip.lerp(foot, 0.45), foot, 0.0075, 0.0065, u, Slot.HORN)
		for c in 3:
			var a := (float(c) - 1.0) * 0.6
			_bone(foot, foot + Vector3(sin(a) * 0.014, -0.009, -0.018), 0.0048, 0.0, u, Slot.HORN)


## A small number from 0 to 1 for [param n], the same each time.
static func _jitter(n: int) -> float:
	return fposmod(sin(float(n) * 12.9898) * 43758.5453, 1.0)


## The bone at [param i] of the wing on side [param s], as `wing` lists it.
func _on_wing(i: int, s: float) -> Vector3:
	var all: Array = _p["wing"]
	var q: Array = all[i]
	var root: Array = all[0]
	var r := _at(float(_p["wing_at"]))
	return Vector3(s * (float(root[0]) + (float(q[0]) - float(root[0])) * _wing), r.z + r.y * 0.35, float(q[1]) * _wing)


func _winged(s: float) -> void:
	var u := float(_p["wing_at"])
	var shoulder := _on_wing(0, s)
	var elbow := _on_wing(1, s)
	var wrist := _on_wing(2, s)
	var hand := _on_wing(3, s)
	_bone(shoulder - Vector3(s * 0.03, 0.0, 0.0), elbow, 0.032, 0.02, u, Slot.BODY, 1.0)
	_bone(elbow, wrist, 0.02, 0.0135, u, Slot.BODY, 1.0)
	_bone(wrist, hand, 0.0135, 0.004, u, Slot.BODY, 1.0)
