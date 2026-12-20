extends RefCounted
class_name WyvernBody

## WyvernBody - a winged dragon's body, a small agent's maker ([constant SmallAgent.MAKERS]): a heavy chest between a long neck
## and a longer tail, a wedge of a head with a crown of horns, spines down its back, two hind legs trailing, and two wings of skin
## stretched on an arm and four finger bones, in the proportions its kind's file gives ([constant PROPORTIONS],
## data/small_agents/) and each as large as the agent's numbers say ([constant NUMBERS]). A mesh is built once for each set of
## them and shared.
##
## Each vertex carries its place down the body (UV.x) and where it sits off the spine there (its position: x to the right, y up, z
## forward, in lengths of the agent), so the shader (shaders/wyvern.gdshader) bends it along the spine handed each frame. A wing's
## all sit at its shoulder, spread level: the shader beats, folds and bends it (its color's blue). Its color says which of the
## agent's colors a face takes (red: [enum Slot] over [constant SLOT_SCALE]) and how dark (green); UV2 where it is on its skin.
##
## Test: tests/world/wyvern_body_unit.gd.

## Which of an agent's colors a face takes: its hide, its belly, the skin of its wings, its horns and claws, its eyes.
enum Slot { BODY, BELLY, SKIN, HORN, EYE }
const SLOT_SCALE := 8.0
const RINGS := {"type": "list", "of": {"type": "number"}}
const PROPORTIONS := {"type": "record", "required": true, "blurb": "The wyvern's proportions, in lengths of the agent.",
	"fields": {
	"sides": {"type": "count", "required": true, "blurb": "How many sides its body has round."},
	"body": {"type": "list", "required": true, "of": RINGS,
		"blurb": "Its body from neck to tail: how far down it is (0 the head, 1 the tail's end), half its width and half its height there."},
	"head": {"type": "list", "required": true, "of": RINGS,
		"blurb": "The head's rings back to front: how far forward of the head's point, half its width, half its height, how high its middle sits."},
	"jaw": {"type": "list", "required": true, "of": RINGS, "blurb": "The lower jaw's, the same."},
	"wing_at": {"type": "fraction", "required": true, "blurb": "Where down the body its shoulders are."},
	"wing": {"type": "list", "required": true, "of": RINGS,
		"blurb": "The right wing spread, out from the spine and forward of the shoulder: shoulder, elbow, wrist, its fingers' tips from the first, and where its skin meets the body behind."},
	"legs": {"type": "fraction", "required": true, "blurb": "Where down the body its legs are."},
	"belly_color": {"type": "color", "required": true, "blurb": "The color its belly is drawn toward..."},
	"belly_mix": {"type": "fraction", "required": true, "blurb": "...and how far from its body's."},
	"horn_color": {"type": "color", "required": true, "blurb": "Its horns' and claws' color."}}}
const SHADER := preload("res://shaders/wyvern.gdshader")
## The numbers a body is built from, each a share of how it is made.
const NUMBERS := ["girth", "head", "horns", "wings", "legs"]
## Its rings down the body, the points across a stretch of wing skin, and how far in the skin's edge is drawn between two fingers.
const RINGS_DOWN := 64
const SKIN := 9
const SCALLOP := 0.17
## How its picture turns it, and looks down on it (radians).
const SEEN := Vector2(0.6, 0.75)

var _p := {}
var _girth := 1.0
var _head_size := 1.0
var _horn := 1.0
var _wing := 1.0
var _leg := 1.0
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _c := PackedColorArray()


## The mesh of an agent with [param values] ([method SmallAgent.values_of]) in [param proportions], built once and shared.
static func mesh(values: Dictionary, proportions: Dictionary) -> ArrayMesh:
	return BodyMesh.once("wyvern", NUMBERS, values, proportions, func() -> ArrayMesh:
		return sized(values, proportions).built())


## A body of [param values] and [param proportions], nothing of it built.
static func sized(values: Dictionary, proportions: Dictionary) -> WyvernBody:
	var b := WyvernBody.new()
	b._p = proportions
	b._girth = snappedf(float(values.get("girth", 1.0)), 0.01)
	b._head_size = snappedf(float(values.get("head", 1.0)), 0.01)
	b._horn = snappedf(float(values.get("horns", 1.0)), 0.01)
	b._wing = snappedf(float(values.get("wings", 1.0)), 0.01)
	b._leg = snappedf(float(values.get("legs", 1.0)), 0.01)
	return b


static func material(values: Dictionary, proportions: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	paint(mat, values, proportions)
	return mat


## [param mat] given the colors of an agent with [param values]: its hide, its belly, its wings' skin (its mane's color), its
## horns.
static func paint(mat: ShaderMaterial, values: Dictionary, proportions: Dictionary) -> void:
	var body := Color.from_string(String(values.get("color", "")), Color("#2a2624"))
	mat.set_shader_parameter("body_color", body)
	mat.set_shader_parameter("belly_color", body.lerp(Color(String(proportions["belly_color"])), float(proportions["belly_mix"])))
	mat.set_shader_parameter("skin_color", Color.from_string(String(values.get("mane_color", "")), Color("#5a1f18")))
	mat.set_shader_parameter("horn_color", Color(String(proportions["horn_color"])))
	mat.set_shader_parameter("glow", float(values.get("glow", 0.0)))
	var bones: Array = proportions["wing"]
	var out := float((bones[0] as Array)[0])
	mat.set_shader_parameter("shoulder", out)
	mat.set_shader_parameter("wrist", out + (float((bones[2] as Array)[0]) - out) * float(values.get("wings", 1.0)))


## The wyvern with [param values] in flight, seen from over its shoulder, drawn into [param img].
static func picture(values: Dictionary, proportions: Dictionary, _seed: int, img: Image) -> void:
	var b := sized(values, proportions)
	b._lay()
	# (lifted off the dark behind it: a black hide is seen by its light)
	var body := Color.from_string(String(values.get("color", "")), Color("#2a2624")).lightened(0.2)
	var paints := [body, body.lerp(Color(String(proportions["belly_color"])), float(proportions["belly_mix"])),
		Color.from_string(String(values.get("mane_color", "")), Color("#5a1f18")).lightened(0.12),
		Color(String(proportions["horn_color"])), Color.ORANGE]
	var pic := BodyPicture.new()
	for i in range(0, b._v.size(), 3):
		pic.add(_flown(b._v[i], b._uv[i].x), _flown(b._v[i + 1], b._uv[i + 1].x), _flown(b._v[i + 2], b._uv[i + 2].x),
			(paints[clampi(roundi(b._c[i].r * SLOT_SCALE), 0, 4)] as Color) * b._c[i].g)
	pic.draw(img, SEEN.x, SEEN.y)


## Where a point off the spine [param u] down the body is as it glides: the tail swung aside, the wings a little raised.
static func _flown(p: Vector3, u: float) -> Vector3:
	return Vector3(p.x + 0.12 * sin(u * 5.0), p.y + absf(p.x) * 0.2, p.z - u)


func _lay() -> void:
	_body()
	_head()
	if _horn > 0.0:
		_horns()
	_spines()
	if _leg > 0.0:
		_legs()
	for s: float in [-1.0, 1.0]:
		_winged(s)


func built() -> ArrayMesh:
	_lay()
	return BodyMesh.of(_v, _n, _uv, _uv2, _c)


## One corner: at [param p] facing [param n], [param u] down the body, [param skin] on its skin.
func _point(p: Vector3, n: Vector3, u: float, skin: Vector2, slot: int, shade: float, wing: float) -> void:
	_v.append(p)
	_n.append(n)
	_uv.append(Vector2(u, 0.0))
	_uv2.append(skin)
	_c.append(Color(float(slot) / SLOT_SCALE, shade, wing, 1.0))


## Half its width and height [param u] down the body.
func _half(u: float) -> Vector2:
	var rows: Array = _p["body"]
	for i in range(1, rows.size()):
		var b: Array = rows[i]
		if u <= float(b[0]) or i == rows.size() - 1:
			var a: Array = rows[i - 1]
			var k := smoothstep(0.0, 1.0, clampf((u - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001), 0.0, 1.0))
			return Vector2(lerpf(float(a[1]), float(b[1]), k), lerpf(float(a[2]), float(b[2]), k)) * _girth
	return Vector2.ZERO


## Rings joined: each `[u, middle, half width, half height]`, its underside the belly's.
func _tube(rings: Array, sides: int) -> void:
	var long := 0.0
	for j in rings.size() - 1:
		var a: Array = rings[j]
		var b: Array = rings[j + 1]
		var ma: Vector3 = a[1]
		var mb: Vector3 = b[1]
		var step := absf(float(b[0]) - float(a[0])) + absf(mb.z - ma.z)
		for k in sides:
			var corner: Array = []
			for at: Array in [[a, k, 0.0], [b, k, 1.0], [b, k + 1, 1.0], [a, k, 0.0], [b, k + 1, 1.0], [a, k + 1, 0.0]]:
				var ring: Array = at[0]
				var th := PI * 0.5 + TAU * float(at[1]) / float(sides)
				var mid: Vector3 = ring[1]
				var w := maxf(float(ring[2]), 0.00001)
				var h := maxf(float(ring[3]), 0.00001)
				corner.append([mid + Vector3(cos(th) * w, sin(th) * h, 0.0), Vector3(cos(th) / w, sin(th) / h, 0.0).normalized(),
					float(ring[0]), Vector2(float(at[1]) / float(sides), long + step * float(at[2]))])
			var under := sin(PI * 0.5 + TAU * (float(k) + 0.5) / float(sides)) < -0.55
			for c: Array in corner:
				_point(c[0], c[1], c[2], c[3], Slot.BELLY if under else Slot.BODY, 1.0, 0.0)
		long += step


func _body() -> void:
	var rings: Array = []
	for j in RINGS_DOWN + 1:
		var u := float(j) / float(RINGS_DOWN)
		var h := _half(u)
		rings.append([u, Vector3.ZERO, h.x, h.y])
	_tube(rings, int(_p["sides"]))


func _head() -> void:
	var g := _head_size
	for part: String in ["head", "jaw"]:
		var rings: Array = []
		for h: Array in _p[part]:
			rings.append([0.0, Vector3(0.0, float(h[3]), float(h[0])) * g, float(h[1]) * g, float(h[2]) * g])
		var last: Array = rings[rings.size() - 1]
		rings.append([0.0, (last[1] as Vector3) + Vector3(0.0, -0.001, 0.005) * g, 0.0, 0.0])
		var first: Array = rings[0]
		rings.push_front([0.0, first[1], 0.0, 0.0])
		_tube(rings, int(_p["sides"]))
	for s: float in [-1.0, 1.0]:
		# the brow over the eye, the eye, and teeth along the upper jaw
		_spike(Vector3(s * 0.017, 0.022, 0.052) * g, Vector3(s * 0.031, 0.03, 0.008) * g, 0.006 * g, 0.0, Slot.BODY)
		_spike(Vector3(s * 0.019, 0.013, 0.036) * g, Vector3(s * 0.0285, 0.013, 0.038) * g, 0.0045 * g, 0.0, Slot.EYE)
		for k in 5:
			var z := 0.048 + 0.012 * float(k)
			var x := lerpf(0.018, 0.0095, float(k) / 4.0)
			_spike(Vector3(s * x, -0.009, z) * g, Vector3(s * x * 0.95, -0.0175, z + 0.001) * g, 0.0022 * g, 0.0, Slot.HORN)


## A cone from [param a], [param r] thick, to a point at [param b], [param u] down the body.
func _spike(a: Vector3, b: Vector3, r: float, u: float, slot: int, wing := 0.0) -> void:
	_bone(a, b, r, 0.0, u, slot, wing)


## A round limb from [param a] to [param b], [param ra] thick to [param rb].
func _bone(a: Vector3, b: Vector3, ra: float, rb: float, u: float, slot: int, wing := 0.0, sides := 6) -> void:
	var axis := (b - a).normalized()
	var p1 := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var p2 := axis.cross(p1)
	for k in sides:
		var d0 := p1 * cos(TAU * float(k) / float(sides)) + p2 * sin(TAU * float(k) / float(sides))
		var d1 := p1 * cos(TAU * float(k + 1) / float(sides)) + p2 * sin(TAU * float(k + 1) / float(sides))
		for c: Array in [[a + d0 * ra, d0], [b + d0 * rb, d0], [b + d1 * rb, d1], [a + d0 * ra, d0], [b + d1 * rb, d1],
				[a + d1 * ra, d1]]:
			_point(c[0], c[1], u, Vector2(float(k) / float(sides), 0.5), slot, 0.9, wing)


## A crown of horns swept back from the skull, the upper pair the longest, each in two lengths so it curves.
func _horns() -> void:
	var g := _head_size
	for s: float in [-1.0, 1.0]:
		for row: Array in [[Vector3(0.014, 0.022, 0.0), Vector3(0.03, 0.046, -0.05), Vector3(0.034, 0.048, -0.098), 0.0075],
				[Vector3(0.024, 0.012, -0.004), Vector3(0.042, 0.024, -0.036), Vector3(0.048, 0.024, -0.066), 0.0055],
				[Vector3(0.027, 0.0, 0.0), Vector3(0.042, 0.002, -0.022), Vector3(0.047, -0.001, -0.042), 0.0042],
				[Vector3(0.02, -0.018, 0.012), Vector3(0.029, -0.027, -0.006), Vector3(0.031, -0.03, -0.024), 0.0034]]:
			var side := Vector3(s, 1.0, 1.0) * g
			var a := (row[0] as Vector3) * side
			var m := a + ((row[1] as Vector3) * side - a) * _horn
			var e := a + ((row[2] as Vector3) * side - a) * _horn
			_bone(a, m, float(row[3]) * g, float(row[3]) * 0.62 * g, 0.0, Slot.HORN)
			_bone(m, e, float(row[3]) * 0.62 * g, 0.0, 0.0, Slot.HORN)


## Spines down its back, tallest on the neck and over the hips, gone at the tail's end.
func _spines() -> void:
	var u := 0.015
	while u < 0.95:
		var h := _half(u)
		var tall := (0.02 * exp(-pow((u - 0.1) / 0.14, 2.0)) + 0.011 * (1.0 - u) + 0.003) * maxf(_horn, 0.3)
		_spike(Vector3(0.0, h.y * 0.9, 0.0), Vector3(0.0, h.y + tall, -tall * 1.25), tall * 0.3, u, Slot.HORN if u < 0.2
			else Slot.BODY)
		u += 0.016 + 0.006 * u


## Two hind legs trailing under the tail as it flies, each foot's claws hanging half closed.
func _legs() -> void:
	var at := float(_p["legs"])
	var r := _half(at)
	for s: float in [-1.0, 1.0]:
		var hip := Vector3(s * r.x * 0.75, -r.y * 0.35, 0.02)
		var knee := hip + Vector3(s * 0.026, -0.035, 0.026) * _leg
		var heel := knee + Vector3(s * 0.002, -0.024, -0.072) * _leg
		var foot := heel + Vector3(0.0, -0.012, -0.034) * _leg
		_bone(hip, knee, 0.023 * _leg, 0.0135 * _leg, at, Slot.BODY, 0.0, 8)
		_bone(knee, heel, 0.0135 * _leg, 0.0065 * _leg, at, Slot.BODY, 0.0, 8)
		_bone(heel, foot, 0.0065 * _leg, 0.006 * _leg, at, Slot.BODY)
		for c in 4:
			var a := (float(c) - 1.5) * 0.55
			var toe := foot + Vector3(sin(a) * 0.014, -0.008, -0.017 * cos(a)) * _leg
			_bone(foot, toe, 0.0042 * _leg, 0.003 * _leg, at, Slot.BODY)
			_spike(toe, toe + Vector3(sin(a) * 0.003, -0.012, -0.004) * _leg, 0.003 * _leg, at, Slot.HORN)


## A place on the wing on side [param s], as [constant PROPORTIONS]' `wing` lists it.
func _on_wing(i: int, s: float) -> Vector3:
	var all: Array = _p["wing"]
	var q: Array = all[i]
	var root: Array = all[0]
	return Vector3(s * (float(root[0]) + (float(q[0]) - float(root[0])) * _wing), _half(float(_p["wing_at"])).y * 0.45,
		float(q[1]) * _wing)


## The wing on side [param s]: an arm, its fingers, and the skin between them and back to the body.
func _winged(s: float) -> void:
	var u := float(_p["wing_at"])
	var count := (_p["wing"] as Array).size()
	var shoulder := _on_wing(0, s)
	var elbow := _on_wing(1, s)
	var wrist := _on_wing(2, s)
	var back := _on_wing(count - 1, s)
	_bone(shoulder - Vector3(s * 0.02, 0.0, 0.0), elbow, 0.021, 0.0115, u, Slot.BODY, 1.0, 8)
	_bone(elbow, wrist, 0.0115, 0.0075, u, Slot.BODY, 1.0, 8)
	_spike(wrist, wrist + Vector3(s * 0.012, 0.004, 0.034), 0.005, u, Slot.HORN, 1.0)
	var fingers: Array = []
	for i in range(3, count - 1):
		var tip := _on_wing(i, s)
		# (a finger bows a little forward on its way out)
		var mid := wrist.lerp(tip, 0.5) + Vector3(s * 0.01, 0.0, 0.016) * _wing
		fingers.append([wrist, mid, tip])
		var last := wrist
		for j in range(1, 7):
			var p := _bowed(fingers.back(), float(j) / 6.0)
			_bone(last, p, lerpf(0.0062, 0.0012, float(j - 1) / 6.0), lerpf(0.0062, 0.0012, float(j) / 6.0), u, Slot.BODY, 1.0, 5)
			last = p
	for i in fingers.size() - 1:
		var a: Array = fingers[i]
		var b: Array = fingers[i + 1]
		_skin(func(t: float, v: float) -> Vector3: return _bowed(a, t).lerp(_bowed(b, t), v), u)
	# from the arm back to the body, and the fold before the elbow
	var inner: Array = fingers.back()
	var arm := func(v: float) -> Vector3:
		return wrist.lerp(elbow, v * 2.0) if v < 0.5 else elbow.lerp(shoulder, v * 2.0 - 1.0)
	_skin(func(t: float, v: float) -> Vector3:
		var top: Vector3 = arm.call(v)
		var foot := (inner[2] as Vector3).lerp(back, v)
		return _bowed(inner, t).lerp(top.lerp(foot, t), smoothstep(0.0, 0.35, v)), u)
	_skin(func(t: float, v: float) -> Vector3:
		return (arm.call(1.0 - v) as Vector3).lerp(shoulder.lerp(wrist, v) + Vector3(0.0, 0.0, 0.012 * sin(v * PI)), t), u, false)


static func _bowed(f: Array, t: float) -> Vector3:
	return (f[0] as Vector3).lerp(f[1], t).lerp((f[1] as Vector3).lerp(f[2], t), t)


## Skin over [param at] (t 0 to 1 out to its free edge, v 0 to 1 across), bellied, its free edge drawn in between its bones where
## [param cut].
func _skin(at: Callable, u: float, cut := true) -> void:
	var pts: Array[PackedVector3Array] = []
	for j in SKIN + 1:
		var row := PackedVector3Array()
		for i in SKIN + 1:
			var v := float(i) / float(SKIN)
			var t := float(j) / float(SKIN)
			var bow := 4.0 * v * (1.0 - v)
			var p: Vector3 = at.call(t * (1.0 - (SCALLOP * bow if cut else 0.0)), v)
			p.y += 0.016 * bow * t * _wing
			row.append(p)
		pts.append(row)
	for j in SKIN:
		for i in SKIN:
			for c: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j),
				Vector2i(i + 1, j + 1),
					Vector2i(i + 1, j)]:
				_point(pts[c.y][c.x], Vector3.UP, u, Vector2(float(c.x), float(c.y)) / float(SKIN), Slot.SKIN, 1.0, 1.0)
