extends RefCounted
class_name Ribbon

## Ribbon - a long band of ground laid through space: as wide as it says, bending up in front of whoever stands on it, moving
## aside and rolling over, piece after piece, both ways from its middle. What is worked flat - a land, a city's copies, its lanes
## - is bent onto it ([method bent], [method wrapped]): across it is x, along it z, and up is off its inner face, so a loop holds
## its world on the inside and turns its bare back outward.
##
## Its PIECES (`ahead`, `behind`: [constant PIECE]) are walked from the middle, where it lies level: each so long, turning up by
## so many degrees as it goes, set aside by so much (so a loop comes round beside where it began and never through it), rolled by
## so many. Where one gives way to the next the bend eases over ([constant EASE]).
##
## Its SUNS (`suns`, [member hung_suns]) hang on the line its coil goes round ([method hollows]) and never move: few, as far
## apart as chance has them whatever the loops do, each lighting the ground that goes round it ([AxisSuns] draws them).
##
## Its HULL ([method hull]) is what it is made of: its edges and the walls up them, and its outer face apart, which [RibbonBack]
## draws.
##
## Pure, and safe on a worker. Test: tests/geometry/ribbon_unit.gd.

## The most pieces each way, how far apart its frames are worked, over how far a bend eases into the next, and how far apart the
## points of what is drawn of it are (cm).
const PIECES_MOST := 24
const STEP := 5.0
const EASE := 90.0
const DRAWN := 10.0
const PIECE := {"type": "record", "fields": {
	"length": {"type": "centimeters", "min": 20.0, "max": 12000.0, "required": true, "blurb": "How long the piece is (cm)."},
	"bend": {"type": "number", "min": -1080.0, "max": 1080.0, "default": 0.0,
		"blurb": "How far it turns up over its length (degrees): 360 one whole loop, its world on the inside; below 0 it falls away, its back inside the curve."},
	"aside": {"type": "centimeters", "min": -3000.0, "max": 3000.0, "default": 0.0,
		"blurb": "How far to its right it moves by its end (cm; left below 0): more than the ribbon's width for each loop, or the loop runs into itself."},
	"roll": {"type": "number", "min": -720.0, "max": 720.0, "default": 0.0,
		"blurb": "How far it rolls about its own length (degrees): 180 turns its inside where its outside was."}}}
## A piece that turns up at least so far (degrees) goes round a hollow a sun can hang in.
const LOOP_LEAST := 270.0
const SUNS := {"type": "record",
	"blurb": "Suns hung here and there down the middle of its coil, quite still, their places drawn with no regard to its loops; none: none.", "fields": {
	"size": {"type": "number", "min": 0.02, "max": 0.45, "default": 0.16,
		"blurb": "How wide each is, a share of the loop round it."},
	"apart": {"type": "centimeters", "min": 300.0, "max": 12000.0, "default": 2600.0,
		"blurb": "How far from one to the next, on the whole (cm): some stand near each other and some far off."},
	"draw": {"type": "whole", "min": 0, "max": 9999, "default": 1, "blurb": "Which places they take: another number, others."},
	"light": {"type": "number", "min": 0.0, "max": 3.0, "default": 0.8,
		"blurb": "How brightly each lights the ground that goes round it (1 a full day; give the sky's own sun less the more these have)."},
	"reach": {"type": "number", "min": 1.1, "max": 4.0, "default": 2.0,
		"blurb": "How far its light goes, in how far off its own ground is."},
	"color": {"type": "color", "default": "#ffd9a0", "blurb": "The color of its light and its face."},
	"edge": {"type": "color", "default": "#ff8a3c", "blurb": "The color toward its rim and in the glow round it."},
	"glow": {"type": "number", "min": 0.0, "max": 3.0, "default": 1.0, "blurb": "How strong the glow round it is."}}}
const SCHEMA := {"type": "record",
	"blurb": "The world bent onto a long band of ground through space ([Ribbon]); none: level ground.",
	"fields": {
		"width": {"type": "centimeters", "min": 40.0, "max": 2000.0, "default": 260.0, "blurb": "How wide it is (cm)."},
		"thick": {"type": "centimeters", "min": 1.0, "max": 100.0, "default": 10.0,
			"blurb": "How deep its edge is, from the ground to its outer face (cm)."},
		"wall": {"type": "centimeters", "max": 200.0, "default": 0.0,
			"blurb": "How high a plain metal wall stands up both its edges (cm; 0 none)."},
		"metal": {"type": "color", "default": "#4a4e57", "blurb": "The metal of its edges and its grate."},
		"ahead": {"type": "list", "required": true, "of": PIECE, "blurb": "Its pieces one way from the middle."},
		"behind": {"type": "list", "default": [], "of": PIECE, "blurb": "...and the other way."},
		"suns": SUNS,
		"grate": {"type": "record", "blurb": "The grate over its outer face, which another world is seen through.", "fields": {
			"cell": {"type": "centimeters", "min": 1.0, "max": 200.0, "default": 16.0,
				"blurb": "How far apart its bars are (cm)."},
			"bar": {"type": "centimeters", "max": 50.0, "default": 1.4,
				"blurb": "How wide a bar is (cm; 0 no grate)."},
			"deep": {"type": "centimeters", "max": 200.0, "default": 9.0,
				"blurb": "How far behind the first bars a second layer of them lies (cm)."}}}}}

var spec := {}
var width := 260.0
## Where it begins and ends along its length (cm, the middle 0).
var from := 0.0
var to := 0.0
## The suns hung in it, each `[its middle (m), how wide (its radius, m), how far off its ground is (m)]`; none where it says none.
var hung_suns: Array = []
var _at := PackedVector3Array()        # (m)
var _basis: Array[Basis] = []


## The ribbon [param raw] says ([constant SCHEMA]), null where it says none.
static func of(raw: Variant) -> Ribbon:
	if not raw is Dictionary or not ((raw as Dictionary).get("ahead") is Array):
		return null
	var r := Ribbon.new()
	r.spec = Schema.filled(raw as Dictionary, SCHEMA)
	r.width = float(r.spec["width"])
	var on := _walked(r.spec["ahead"] as Array, 1.0)
	var back := _walked(r.spec.get("behind", []) as Array, -1.0)
	var backs: Array[Basis] = back[1]
	var ons: Array[Basis] = on[1]
	var ats: PackedVector3Array = back[0]
	for i in range(ats.size() - 1, 0, -1):
		r._at.append(ats[i])
		r._basis.append(backs[i])
	r.from = -float(ats.size() - 1) * STEP
	r._at.append_array(on[0] as PackedVector3Array)
	r._basis.append_array(ons)
	r.to = float((on[0] as PackedVector3Array).size() - 1) * STEP
	r._trued()
	if r.spec.get("suns") is Dictionary:
		r._hang()
	return r


## The most suns hung, and how near to each other and how far off they stand, in how far they are apart on the whole.
const SUNS_MOST := 16
const APART := Vector2(0.3, 2.1)
## How much clear space there is between one and the band, in its radii.
const SUN_CLEAR := 1.5


## Its suns hung along the line through its hollows, each so far past the one before as is drawn for it; one that would be against
## the band is left out.
func _hang() -> void:
	var said: Dictionary = spec["suns"]
	var line := hollows()
	if line.size() < 2:
		for h: Array in line:
			hung_suns.append([h[0], float(h[1]) * float(said["size"]), h[1]])
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(said["draw"]), "suns"])
	var apart := float(said["apart"]) * 0.01
	# (the nearest of them about its middle, where the place's heart is, and no two sides alike)
	var gone := 0.0
	var next := apart * rng.randf()
	for i in line.size() - 1:
		var a: Vector3 = line[i][0]
		var b: Vector3 = line[i + 1][0]
		var long := a.distance_to(b)
		while next <= gone + long and hung_suns.size() < SUNS_MOST:
			var u := (next - gone) / maxf(long, 0.001)
			var at := a.lerp(b, u)
			var off := lerpf(float(line[i][1]), float(line[i + 1][1]), u)
			var wide := off * float(said["size"]) * rng.randf_range(0.75, 1.25)
			if _clear_at(at) > wide * SUN_CLEAR:
				hung_suns.append([at, wide, off])
			# (more often near than far, so what is far apart is felt)
			next += apart * lerpf(APART.x, APART.y, pow(rng.randf(), 1.4))
		gone += long


## How far the band is from [param at] (m).
func _clear_at(at: Vector3) -> float:
	var out := INF
	for i in range(0, _at.size(), 4):
		var to := at - _at[i]
		var x := clampf(to.dot(_basis[i].x), -width * 0.005, width * 0.005)
		out = minf(out, (to - _basis[i].x * x).length())
	return out


## The hollows of its loops, from its far end behind to its far end ahead: each `[its middle (m), how far off the ground round it
## is (m)]`. A piece turning up more than one whole loop has a hollow for each.
func hollows() -> Array:
	var out: Array = []
	for way: float in [-1.0, 1.0]:
		var s := 0.0
		var found: Array = []
		for raw: Variant in (spec.get("behind" if way < 0.0 else "ahead", []) as Array).slice(0, PIECES_MOST):
			var p: Dictionary = raw
			var long := maxf(float(roundi(float(p["length"]) / STEP)), 1.0) * STEP
			var bend := float(p.get("bend", 0.0))
			var times := maxi(int(bend / 350.0), 1) if bend >= LOOP_LEAST else 0
			for k in times:
				var off := long / deg_to_rad(bend) * 0.01
				var sum := Vector3.ZERO
				# (how the band bends is eased at a piece's ends: the middle of it is round)
				for i in HOLLOW_LOOKS:
					var f := frame(s + way * long * (float(k) + lerpf(0.15, 0.85, float(i) / (HOLLOW_LOOKS - 1))) / times)
					sum += f.origin + f.basis.y * off
				found.append([sum / HOLLOW_LOOKS, off])
			s += long * way
		if way < 0.0:
			found.reverse()
		out.append_array(found)
	return out


const HOLLOW_LOOKS := 15


## Pieces [param pieces] walked from the middle, [param way] 1 ahead, -1 behind: `[where (m), how it is turned]` every [constant
## STEP].
static func _walked(pieces: Array, way: float) -> Array:
	var bend := PackedFloat32Array()
	var aside := PackedFloat32Array()
	var roll := PackedFloat32Array()
	for raw: Variant in pieces.slice(0, PIECES_MOST):
		var p: Dictionary = Schema.filled(raw as Dictionary, PIECE) if raw is Dictionary else {}
		if p.is_empty():
			continue
		var n := maxi(roundi(float(p["length"]) / STEP), 1)
		for i in n:
			var u := (float(i) + 0.5) / float(n)
			bend.append(deg_to_rad(float(p["bend"])) / float(n))
			# (gone aside gently: not at either end, the most in the middle)
			aside.append(float(p["aside"]) / float(n) * 2.0 * pow(sin(PI * u), 2.0))
			roll.append(deg_to_rad(float(p["roll"])) / float(n))
	bend = _eased(bend)
	roll = _eased(roll)
	var ats := PackedVector3Array([Vector3.ZERO])
	var turned: Array[Basis] = [Basis.IDENTITY]
	var b := Basis.IDENTITY
	var o := Vector3.ZERO
	for i in bend.size():
		b = b.rotated(b.x, -bend[i] * way * 0.5).orthonormalized()
		o += b.z * STEP * 0.01 * way + b.x * aside[i] * 0.01
		b = b.rotated(b.x, -bend[i] * way * 0.5)
		b = b.rotated(b.z, roll[i] * way).orthonormalized()
		ats.append(o)
		turned.append(b)
	return [ats, turned]


## [param a] averaged over [constant EASE], its sum kept.
static func _eased(a: PackedFloat32Array) -> PackedFloat32Array:
	var r := int(EASE / STEP * 0.5)
	if a.size() < r * 4:
		return a
	var sums := PackedFloat64Array([0.0])
	for v in a:
		sums.append(sums[sums.size() - 1] + v)
	var out := PackedFloat32Array()
	for i in a.size():
		# (no farther than it has room either side, so nothing is lost off its ends)
		var k := mini(r, mini(i, a.size() - 1 - i))
		out.append((sums[i + k + 1] - sums[i - k]) / float(k * 2 + 1))
	return out


## Every frame turned to run the way the band does, as it moves aside too.
func _trued() -> void:
	for i in _at.size():
		var along := _at[mini(i + 1, _at.size() - 1)] - _at[maxi(i - 1, 0)]
		if along.length() < 1e-6:
			continue
		along = along.normalized()
		var up := _basis[i].y
		up = (up - along * up.dot(along)).normalized()
		_basis[i] = Basis(up.cross(along), up, along)


## The band at [param along] (cm from its middle): where its ground's middle is (m), and how it is turned - x to its right, y off
## its inner face, z on along it.
func frame(along: float) -> Transform3D:
	var f := clampf((along - from) / STEP, 0.0, float(_at.size() - 1))
	var i := mini(int(f), _at.size() - 2)
	var u := f - float(i)
	var a := _basis[i]
	var b := _basis[i + 1]
	var z := a.z.lerp(b.z, u).normalized()
	var y := a.y.lerp(b.y, u)
	y = (y - z * y.dot(z)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), _at[i].lerp(_at[i + 1], u))


## What stands at [param flat] on level ground (m), standing on it.
func bent(flat: Transform3D) -> Transform3D:
	var f := frame(flat.origin.z * 100.0)
	return Transform3D(f.basis * flat.basis, f.origin + f.basis * Vector3(flat.origin.x, flat.origin.y, 0.0))


## ...hung from its outer face, its foot against it and its top pointing out.
func hung(flat: Transform3D) -> Transform3D:
	var over := Transform3D(Basis(Vector3.BACK, PI), Vector3(0.0, -float(spec["thick"]) * 0.01, 0.0))
	var here := Transform3D(flat.basis, Vector3(flat.origin.x, flat.origin.y, 0.0))
	var f := frame(flat.origin.z * 100.0)
	return f * (over * here)


## The place [param p] (m) over level ground, over it.
func point(p: Vector3) -> Vector3:
	var f := frame(p.z * 100.0)
	return f.origin + f.basis * Vector3(p.x, p.y, 0.0)


## The band as boards, one after another about as long as a third of its width, those of them within [param reach] (m) of [param
## at]: each `[how it lies, its half length, how high its sides reach]` (m), for what asks often whether it is in the way ([method
## in_way]).
func boards(at: Vector3, reach: float) -> Array:
	var out: Array = []
	var long := width / 3.0
	var s := from + long * 0.5
	while s < to:
		var f := frame(s)
		if f.origin.distance_to(at) < reach:
			out.append([f, long * 0.005, side_at(s)])
		s += long
	return out


## How far from the eye toward what it looks at a board is in front of it, a share of the way.
const IN_FRONT := 0.62


## Whether any of [param lie] ([method boards]) is in the way of an eye at [param eye] looking at [param at] on the band: nearer
## the eye than [param room] (m), or across what it sees, [param room] either side of the line it looks along - or, however it
## lies, in the frame in front of what is looked at, a frame [param wide] of how far off it is each way (0: not asked).
func in_way(lie: Array, eye: Vector3, at: Vector3, room: float, wide := 0.0) -> bool:
	var half := width * 0.005
	var ahead := (at - eye).normalized()
	var far := eye.distance_to(at) * IN_FRONT
	for sun: Array in hung_suns:
		var clear := float(sun[1]) * 1.3 + room
		if Geometry3D.get_closest_point_to_segment(sun[0] as Vector3, eye, at).distance_to(sun[0] as Vector3) < clear:
			return true
	for b: Array in lie:
		var f: Transform3D = b[0]
		var long: float = b[1]
		var e := (eye - f.origin) * f.basis
		var tall := float(b[2]) if b.size() > 2 else 0.0
		if absf(e.x) < half + room and absf(e.z) < long + room and (absf(e.y) < room
				or e.y > 0.0 and e.y < tall + room * 0.5 and absf(e.x) > half * (1.0 - SIDES_IN * 2.0)):
			return true
		if wide > 0.0:
			for p: Vector2 in [Vector2(-half, 0.0), Vector2.ZERO, Vector2(half, 0.0), Vector2(-half, tall), Vector2(half, tall)]:
				var v := f.origin + f.basis.x * p.x + f.basis.y * p.y - eye
				var d := v.dot(ahead)
				if d > 0.0 and d < far and (v - ahead * d).length() < d * wide:
					return true
		var a := (at - f.origin) * f.basis
		if (e.y < 0.0) == (a.y < 0.0):
			continue
		var u := e.y / (e.y - a.y)
		# (what is looked at lies on the band itself: the ground it stands on is in nobody's way)
		if u > 0.85:
			continue
		var c := e.lerp(a, u)
		if absf(c.x) < half + room and absf(c.z) < long + room:
			return true
	return false


## How far under its ground there is still band (cm, below 0): what lies lower would come out of its back.
func least() -> float:
	return minf(1.0 - float(spec["thick"]), 0.0)


## How high what stands along its sides reaches over its ground (cm), piece by piece [constant SIDES] long from [member from]: the
## mountains under its walls ([Ranges]), in the way of whoever flies by. None: nothing is known to stand there.
var sides := PackedFloat32Array()
const SIDES := 80.0
## ...and how far in from its edge they stand, a share of its width.
const SIDES_IN := 0.2


## What [member sides] says at [param along] (m).
func side_at(along: float) -> float:
	return sides[clampi(int((along - from) / SIDES), 0, sides.size() - 1)] * 0.01 if not sides.is_empty() else 0.0


## The level ground it is (cm, x then z).
func strip() -> Rect2:
	return Rect2(-width * 0.5, from, width, to - from)


## The box the stretch of it from [param a] to [param b] (cm) fills (m), its width and all.
func box(a: float, b: float) -> AABB:
	var out := AABB(point(Vector3(0.0, 0.0, clampf(a, from, to) * 0.01)), Vector3.ZERO)
	var s := clampf(a, from, to)
	while s <= minf(b, to):
		for x: float in [-0.5, 0.5]:
			out = out.expand(point(Vector3(x * width * 0.01, 0.0, s * 0.01)))
		s += DRAWN * 2.0
	return out


## Level mesh [param flat] (one surface, meters) bent onto it: its points and the way they face moved, where each was (cm) and
## faced kept as CUSTOM0 and CUSTOM1, for what is painted by where a place is, and its x axis as its tangent.
func wrapped(flat: ArrayMesh) -> ArrayMesh:
	var arrays := bent_arrays(MadeOf.arrays(flat, 0))
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, BENT_FLAGS)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, BENT_FLAGS])
	return out


## How a surface of [method bent_arrays] is made: its two custom channels three floats each.
const BENT_FLAGS := (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGB_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)


## A level surface's arrays [param flat] as [method wrapped] bends them; [param flat] is left as it is.
func bent_arrays(flat: Array) -> Array:
	var arrays := flat.duplicate()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var was := PackedFloat32Array()
	var faced := PackedFloat32Array()
	var tangents := PackedFloat32Array()
	was.resize(verts.size() * 3)
	faced.resize(verts.size() * 3)
	tangents.resize(verts.size() * 4)
	var last := INF
	var f := Transform3D.IDENTITY
	for i in verts.size():
		var v := verts[i]
		var n := normals[i]
		if v.z != last:
			last = v.z
			f = frame(v.z * 100.0)
		was[i * 3] = v.x * 100.0
		was[i * 3 + 1] = v.y * 100.0
		was[i * 3 + 2] = v.z * 100.0
		faced[i * 3] = n.x
		faced[i * 3 + 1] = n.y
		faced[i * 3 + 2] = n.z
		tangents[i * 4] = f.basis.x.x
		tangents[i * 4 + 1] = f.basis.x.y
		tangents[i * 4 + 2] = f.basis.x.z
		tangents[i * 4 + 3] = 1.0
		verts[i] = f.origin + f.basis * Vector3(v.x, v.y, 0.0)
		normals[i] = f.basis * n
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_CUSTOM0] = was
	arrays[Mesh.ARRAY_CUSTOM1] = faced
	return arrays


## How thick the metal up its edges is (cm).
func rim_thick() -> float:
	return maxf(float(spec["thick"]) * 0.22, 1.2)


## A level sheet over all of it, [param high] (cm) up, its points [param every] cm apart: what [method wrapped] makes its water.
## It ends within the metal of its edges, so nothing of it is seen from outside them.
func sheet(high: float, every := 20.0) -> ArrayMesh:
	var wide := width - rim_thick()
	var nx := maxi(ceili(wide / every), 1)
	var nz := maxi(ceili((to - from) / every), 1)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var idx := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			verts.append(Vector3((float(i) / nx - 0.5) * wide, high, lerpf(from, to, float(j) / nz)) * 0.01)
			normals.append(Vector3.UP)
	for j in nz:
		for i in nx:
			var k := j * (nx + 1) + i
			idx.append_array(PackedInt32Array([k, k + 1, k + nx + 1, k + 1, k + nx + 2, k + nx + 1]))
	return _mesh(verts, normals, PackedVector2Array(), idx)


## What it is made of, bent (m): `{edges, back}` - the metal up both its edges and over its wall, and its outer face, whose UV is
## where each point is across and along it (cm).
func hull() -> Dictionary:
	var half := width * 0.5
	var deep := -float(spec["thick"])
	var wall := float(spec["wall"])
	var rim := rim_thick()
	# (an edge's outline round from under its outer face to the ground inside: x out from the edge, y)
	var outline: Array[Vector2] = [Vector2(-rim * 1.6, deep), Vector2(-rim * 1.6, deep - rim * 0.7),
		Vector2(rim * 0.5, deep - rim * 0.7),
		Vector2(rim * 0.5, deep + rim), Vector2(0.0, deep + rim * 1.6), Vector2(0.0, wall - rim * 0.4), Vector2(rim * 0.35, wall),
		Vector2(rim * 0.35, wall + rim * 0.6), Vector2(-rim, wall + rim * 0.6), Vector2(-rim, minf(wall, 0.0) - 30.0)]
	var edges := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
	var back := [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedInt32Array()]
	var rows := maxi(ceili((to - from) / DRAWN), 1)
	for j in rows + 1:
		var s := lerpf(from, to, float(j) / rows)
		var f := frame(s)
		for side: float in [-1.0, 1.0]:
			for k in outline.size() - 1:
				var a := Vector2(side * (half + outline[k].x), outline[k].y)
				var b := Vector2(side * (half + outline[k + 1].x), outline[k + 1].y)
				var d := b - a
				var n := Vector2(d.y, -d.x).normalized() * side
				_run(edges, f, a, b, n, s, j, rows, (outline.size() - 1) * 4, side > 0.0)
		_run(back, f, Vector2(-half, deep), Vector2(half, deep), Vector2.DOWN, s, j, rows, 2, true)
	return {"edges": _mesh(edges[0], edges[1], edges[2], edges[3]), "back": _mesh(back[0], back[1], back[2], back[3])}


## The [param j]th row's two points of a face from [param a] to [param b] across it, and the face on to the next row's, [param
## each] points a row.
static func _run(m: Array, f: Transform3D, a: Vector2, b: Vector2, n: Vector2, s: float, j: int, rows: int, each: int,
		flip: bool) -> void:
	var verts: PackedVector3Array = m[0]
	var normals: PackedVector3Array = m[1]
	var uvs: PackedVector2Array = m[2]
	var idx: PackedInt32Array = m[3]
	var k := verts.size()
	for p: Vector2 in [a, b]:
		verts.append(f.origin + f.basis * Vector3(p.x, p.y, 0.0) * 0.01)
		normals.append(f.basis * Vector3(n.x, n.y, 0.0))
		uvs.append(Vector2(p.x, s))
	if j < rows:
		idx.append_array(PackedInt32Array([k, k + each, k + 1, k + 1, k + each, k + each + 1]) if flip
			else PackedInt32Array([k, k + 1, k + each, k + 1, k + each + 1, k + each]))
	m[0] = verts
	m[1] = normals
	m[2] = uvs
	m[3] = idx


static func _mesh(verts: PackedVector3Array, normals: PackedVector3Array, uvs: PackedVector2Array,
	idx: PackedInt32Array) -> ArrayMesh:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	if not uvs.is_empty():
		arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = idx
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, 0])
	return out
