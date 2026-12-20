extends RefCounted
class_name RaptorCoat

## RaptorCoat - the feathers of a great bird ([RaptorBody]), each a copy of one feather: thousands lying over one another down its
## body, finer at the head, long hackles loose at its nape, plumes at its thighs and tail, and over each wing the hand's long
## slotted ones, the arm's, and rows of coverts on both faces. Each flows on its own in the air it flies through
## (shaders/raptor_feather.gdshader), and a coat is three draws at the most however many it has.
##
## A COPY'S TRANSFORM HOLDS ITS NUMBERS, NOT WHERE IT STANDS: its columns are where it grows (off the spine), the way it lies and
## the way it faces, its origin how long it is, how wide, and how far down the body it grows. Its color is which of the bird's
## colors it takes ([enum RaptorBody.Slot] over 8), its shade, 1 on a wing, and how loosely it flows; its own numbers are how far
## its tip is lifted, its own draw, and how pointed it is.
##
## It is drawn by one of [constant TIERS]: a finely cut feather near, a plain one far off.
##
## Use: [method drawn], a node under the body. Test: tests/world/wyvern_body_unit.gd.

const SHADER := preload("res://shaders/raptor_feather.gdshader")
## Each way of drawing it: pieces along a feather, pieces across, and how far off it is drawn so (the bird's lengths; 0: on).
const TIERS := [[12, 4, 9.0], [5, 2, 26.0], [2, 2, 0.0]]

static var _made := {}
static var _cut: Array[ArrayMesh] = []

var _b: RaptorBody
var _p := {}
var _x: Array[Transform3D] = []
var _c := PackedColorArray()
var _own := PackedColorArray()


## The coat of a bird of [param values] and [param proportions], [param length] m long, drawn in [param mat]: a node of its tiers.
static func drawn(values: Dictionary, proportions: Dictionary, mat: ShaderMaterial, length: float) -> Array[GeometryInstance3D]:
	var key: Array = [proportions]
	for k: String in RaptorBody.NUMBERS:
		key.append(snappedf(float(values.get(k, 1.0)), 0.01))
	var sown: RaptorCoat = _made.get(key)
	if sown == null:
		sown = RaptorCoat.new()
		sown._b = RaptorBody.sized(values, proportions)
		sown._p = proportions
		sown._sow()
		_made[key] = sown
	if _cut.is_empty():
		for tier: Array in TIERS:
			_cut.append(_feather(int(tier[0]), int(tier[1])))
	var out: Array[GeometryInstance3D] = []
	var from := 0.0
	for i in TIERS.size():
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _cut[i]
		mm.instance_count = sown._x.size()
		for k in sown._x.size():
			mm.set_instance_transform(k, sown._x[k])
			mm.set_instance_color(k, sown._c[k])
			mm.set_instance_custom_data(k, sown._own[k])
		var shown := MultiMeshInstance3D.new()
		shown.multimesh = mm
		shown.material_override = mat
		var to := float((TIERS[i] as Array)[2]) * length
		shown.visibility_range_begin = from
		shown.visibility_range_end = to
		from = to
		out.append(shown)
	return out


## The coat put into [param pic], a face a feather: its colors [param paints] by [enum RaptorBody.Slot], each point where
## [param at] (its place off the spine, how far down the body) says.
static func pictured(values: Dictionary, proportions: Dictionary, pic: BodyPicture, paints: Array, at: Callable) -> void:
	var sown := RaptorCoat.new()
	sown._b = RaptorBody.sized(values, proportions)
	sown._p = proportions
	sown._sow()
	for k in sown._x.size():
		var x := sown._x[k]
		var root := x.basis.x
		var way := x.basis.y * x.origin.x
		var side := x.basis.y.cross(x.basis.z).normalized() * x.origin.y * 0.5
		var c := (paints[clampi(roundi(sown._c[k].r * RaptorBody.SLOT_SCALE), 0, paints.size() - 1)] as Color) * sown._c[k].g
		var u := x.origin.z
		var mid := root + way * 0.6
		var a: Vector3 = at.call(mid - side, u)
		var b: Vector3 = at.call(mid + side, u)
		pic.add(at.call(root, u), a, b, c)
		pic.add(a, b, at.call(root + way, u), c * 0.92)


static func material(values: Dictionary, proportions: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	RaptorBody.paint(mat, values, proportions)
	return mat


## One feather [param along] pieces long and [param across] wide: across -1 to 1 and along 0 to 1 in its UV, bent by its shader.
static func _feather(along: int, across: int) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for j in along + 1:
		for i in across + 1:
			v.append(Vector3(float(i), 0.0, float(j)))
			uv.append(Vector2(float(i) / float(across) * 2.0 - 1.0, float(j) / float(along)))
	for j in along:
		for i in across:
			var a := j * (across + 1) + i
			for k: int in [a, a + across + 1, a + 1, a + 1, a + across + 1, a + across + 2]:
				idx.append(k)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = v
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m


func count() -> int:
	return _x.size()


## One feather growing at [param root] (off the spine) [param u] down the body, lying [param way], facing [param up].
func _one(root: Vector3, way: Vector3, up: Vector3, u: float, size: Vector2, curl: float, slot: int, flow: float, wing: float,
		point := 0.0) -> void:
	var n := _x.size()
	var own := RaptorBody._jitter(n + 1)
	_x.append(Transform3D(Basis(root, way.normalized(), up.normalized()), Vector3(size.x, size.y, u)))
	_c.append(Color(float(slot) / RaptorBody.SLOT_SCALE, 0.8 + 0.4 * RaptorBody._jitter(n * 3 + 7), wing, flow))
	_own.append(Color(curl, own, point, 0.0))


func _sow() -> void:
	_down()
	_hackles()
	_plumes()
	_tail()
	for s: float in [-1.0, 1.0]:
		_wing(s)


## Where the body's side is [param u] down it, [param th] round it (a quarter turn: its back).
func _side(u: float, th: float) -> Vector3:
	var r := _b._at(u)
	return Vector3(cos(th) * r.x, r.z + sin(th) * r.y, 0.0)


## A feather [param size] on the body's side, lying back along it and held off it by [param off] of its length.
func _laid(u: float, th: float, size: Vector2, off: float, slot: int, flow: float, point := 0.0) -> void:
	var r := _b._at(u)
	var out := Vector3(cos(th) / maxf(r.x, 0.001), sin(th) / maxf(r.y, 0.001), 0.0).normalized()
	var root := _side(u, th)
	var end := _side(minf(u + size.x, 0.76), th)
	_one(root, end - root + Vector3(0.0, 0.0, -size.x) + out * size.x * off, out, u, size, size.x * 0.06, slot, flow, 0.0, point)


## The close feathers of the body, row behind row, each over the gaps of the one behind it.
func _down() -> void:
	var crown := float(_p["crown"])
	var u := 0.024
	var row := 0
	while u < 0.7:
		var big := smoothstep(0.05, 0.4, u)
		var long := lerpf(0.02, 0.07, big)
		var wide := lerpf(0.0095, 0.03, big)
		var r := _b._at(u)
		var n := maxi(8, ceili(TAU * sqrt((r.x * r.x + r.y * r.y) * 0.5) / (wide * 0.58)))
		for k in n:
			var f := (float(k) + 0.5 * float(row % 2) + 0.35 * (RaptorBody._jitter(row * 97 + k) - 0.5)) / float(n)
			var th := TAU * f
			var slot := RaptorBody.Slot.CROWN if u < crown + 0.03 * sin(th) \
				else (RaptorBody.Slot.BELLY if sin(th) < -0.25 else RaptorBody.Slot.BODY)
			var j := 0.85 + 0.3 * RaptorBody._jitter(row * 31 + k * 7)
			_laid(u, th, Vector2(long * j, wide), 0.1, slot, 0.1 + 0.1 * big, 0.25)
		u += long * 0.3
		row += 1


## The nape's: long, narrow, pointed and loose, streaming back over the shoulders.
func _hackles() -> void:
	for k in 260:
		var a := RaptorBody._jitter(k * 5 + 2)
		var u := lerpf(0.07, 0.23, a)
		var th := PI * 0.5 + (RaptorBody._jitter(k * 5 + 3) - 0.5) * lerpf(4.0, 3.2, a)
		_laid(u, th, Vector2(lerpf(0.06, 0.115, RaptorBody._jitter(k * 5 + 4)), 0.0125), 0.12, RaptorBody.Slot.CROWN, 0.42, 1.0)


## The thighs' and the vent's: soft, long and hanging back under the tail.
func _plumes() -> void:
	for k in 220:
		var s := -1.0 if k % 2 == 0 else 1.0
		var th := -PI * 0.5 + s * lerpf(0.1, 1.15, RaptorBody._jitter(k * 7 + 1))
		_laid(lerpf(0.44, 0.66, RaptorBody._jitter(k * 7 + 2)), th,
			Vector2(lerpf(0.09, 0.16, RaptorBody._jitter(k * 7 + 3)), 0.026),
			0.16, RaptorBody.Slot.BELLY, 0.5, 0.6)


func _tail() -> void:
	var t: Array = _p["tail"]
	var u := float(t[4])
	var r := _b._at(u)
	var size := _b._tail_size
	# the fan; plumes trailing past it; and coverts over its root, above and below
	for row: Array in [[int(t[0]) + 4, 1.0, 1.0, 1.0, 0.0, 0.1, 0.0], [11, 1.4, 0.72, 0.75, -0.004, 0.42, 0.8],
			[15, 0.62, 0.9, 0.85, 0.007, 0.16, 0.2], [17, 0.4, 0.8, 0.8, 0.012, 0.2, 0.2], [15, 0.5, 0.9, 0.8, -0.008, 0.35, 0.4],
			[19, 0.26, 0.7, 0.8, 0.016, 0.25, 0.3]]:
		var n := int(row[0])
		for k in n:
			var f := (float(k) / float(n - 1) - 0.5) * 2.0
			var a := deg_to_rad(float(t[3])) * f * float(row[3])
			var high := float(row[4])
			var slot := RaptorBody.Slot.FLIGHT if float(row[1]) >= 1.0 else (RaptorBody.Slot.BODY if high > 0.0
				else RaptorBody.Slot.BELLY)
			_one(Vector3(f * r.x * 0.6, r.z + high - 0.004 * absf(f) + 0.0006 * float(k % 2), 0.0), Vector3(sin(a), 0.0, -cos(a)),
				Vector3.UP * (1.0 if high >= -0.005 else -1.0), u,
				Vector2(float(t[1]) * float(row[1]) * (1.0 - 0.1 * f * f), float(t[2]) * float(row[2])) * size, 0.0, slot,
				float(row[5]), 0.0, float(row[6]))


func _wing(s: float) -> void:
	var u := float(_p["wing_at"])
	var big := _b._wing
	var shoulder := _b._on_wing(0, s)
	var elbow := _b._on_wing(1, s)
	var wrist := _b._on_wing(2, s)
	var hand := _b._on_wing(3, s)
	var pr: Array = _p["primaries"]
	var se: Array = _p["secondaries"]
	# the hand's, fanned from straight out to straight back, the longest near the front, their tips curled up by the air
	var n := int(pr[0])
	for k in n:
		var t := float(k) / float(n - 1)
		var a := deg_to_rad(lerpf(6.0, float(pr[3]), pow(t, 0.9)))
		var long := float(pr[1]) * big * (0.8 + 0.2 * sin(PI * clampf(t * 1.25 + 0.2, 0.0, 1.0))) * lerpf(1.0, 0.72, t)
		_one(hand.lerp(wrist, t) + Vector3.UP * (0.002 + 0.0012 * float(k)), Vector3(s * cos(a), 0.0, -sin(a)), Vector3.UP, u,
			Vector2(long, float(pr[2]) * big), 0.085 * big * (1.0 - t * 0.8), RaptorBody.Slot.FLIGHT, 0.09, 1.0, 0.15)
	# the arm's, all but straight back
	n = int(se[0]) + 6
	for k in n:
		var t := 1.0 - float(k) / float(n - 1)
		var a := deg_to_rad(lerpf(96.0, float(pr[3]) + 4.0, t))
		_one((shoulder.lerp(elbow, t * 2.0) if t < 0.5 else elbow.lerp(wrist, t * 2.0 - 1.0)) + Vector3.UP
			* (0.014 + 0.0004 * float(k)),
			Vector3(s * cos(a), 0.0, -sin(a)), Vector3.UP, u,
				Vector2(float(se[1]) * big * lerpf(0.92, 1.0, t), float(se[2]) * big),
			0.0, RaptorBody.Slot.FLIGHT, 0.14, 1.0, 0.1)
	# the coverts, row over row from the longest to the close ones at the leading edge: how many, how long and wide (shares of the
	# arm's), how high they lie, how far forward they grow
	for row: Array in [[30, 0.72, 0.8, 0.02, 0.0], [36, 0.54, 0.7, 0.0245, 0.004], [44, 0.4, 0.58, 0.028, 0.008],
			[52, 0.3, 0.5, 0.031, 0.012], [60, 0.22, 0.42, 0.033, 0.017], [68, 0.16, 0.36, 0.0335, 0.022]]:
		n = int(row[0])
		for k in n:
			var t := (float(k) + 0.6 * (RaptorBody._jitter(k * 11 + n) - 0.5)) / float(n - 1)
			var on_arm := clampf(t / 0.68, 0.0, 1.0)
			var on_hand := clampf((t - 0.68) / 0.32, 0.0, 1.0)
			var root := (shoulder.lerp(elbow, on_arm * 2.0) if on_arm < 0.5 else elbow.lerp(wrist, on_arm * 2.0 - 1.0)) \
				if t < 0.68 else wrist.lerp(hand, on_hand)
			var a := deg_to_rad(lerpf(lerpf(94.0, 80.0, on_arm), 24.0, on_hand) + 8.0 * (RaptorBody._jitter(k * 13 + n) - 0.5))
			for face: float in [1.0, -1.0]:
				_one(root + Vector3(0.0, float(row[3]) * (1.0 - 0.5 * on_hand) * (1.0 if face > 0.0 else -0.45), float(row[4])),
					Vector3(s * cos(a), 0.0, -sin(a)), Vector3.UP * face, u,
					Vector2(float(se[1]) * float(row[1]) * (1.0 + 0.25 * on_hand), float(se[2]) * float(row[2])) * big, 0.0,
					RaptorBody.Slot.BODY if face > 0.0 else RaptorBody.Slot.BELLY, 0.14 + 0.1 * float(row[1]), 1.0, 0.2)
	# the close ones wrapped round its leading edge, each lying out along the bone and back over it
	for at: Array in [[shoulder - Vector3(s * 0.03, 0.0, 0.0), elbow, 0.033, 0.021, 34], [elbow, wrist, 0.021, 0.0145, 34],
			[wrist, hand, 0.0145, 0.006, 22]]:
		var a: Vector3 = at[0]
		var b: Vector3 = at[1]
		for round in 7:
			var th := lerpf(-1.1, 2.0, float(round) / 6.0)
			for k in int(at[4]):
				var f := (float(k) + 0.5 * float(round % 2)) / float(int(at[4]))
				var up := Vector3(0.0, sin(th), cos(th))
				var back := Vector3(0.0, cos(th), -sin(th)) * (1.0 if th > 0.35 else -1.0)
				_one(a.lerp(b, f) + up * lerpf(float(at[2]), float(at[3]), f), (b - a).normalized() * 0.75 + back * 0.65 + up
					* 0.12, up, u,
					Vector2(0.042, 0.02), 0.0, RaptorBody.Slot.BODY if th > 0.35 else RaptorBody.Slot.BELLY, 0.14, 1.0, 0.25)
	# the shoulder's own, over where the wing meets the body
	for k in 60:
		var f := RaptorBody._jitter(k * 17 + 5)
		var a := deg_to_rad(lerpf(100.0, 82.0, f))
		_one(shoulder
			+ Vector3(s * lerpf(-0.025, 0.06, f), 0.034 - 0.0002 * float(k % 9), 0.03 - 0.07 * RaptorBody._jitter(k * 17 + 6)),
			Vector3(s * cos(a), -0.05, -sin(a)), Vector3.UP, u, Vector2(0.11, 0.036), 0.0, RaptorBody.Slot.BODY, 0.22, 1.0, 0.3)
