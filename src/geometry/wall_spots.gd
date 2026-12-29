extends RefCounted
class_name WallSpots

## WallSpots - places on the walls of what another row of a distribution stood ([Layouts] `walls` and `across`): at a wall's foot
## or hung up it, facing out of it, and from a wall across to the one over the street. Centimeters, as [Layouts] has them.
##
## A wall is where the thing's own faces are, never the side of the box it fills: each variant built is told once how far in from
## each side of its box its faces stand ([method fronts]), so what hangs on a house set back as it rises touches it, and nothing
## hangs on the air under an eave or over a gable. A thing with nothing told of it is its box.
##
## Its roofs are told beside them ([method tops]): how high the thing reaches over each square of its ground, so what is set on
## top stands on the roof there, a terrace or within a parapet, and never half over an edge ([method roof_at]), and what lies on a
## heap lies on its slope ([method over]).
##
## What stands ahead of a wall is found among the same row's things ([method ahead]): a wall with a street before it is told from
## one against its neighbor (`open`), and a line across reaches what it meets.
##
## Test: tests/geometry/wall_spots_unit.gd.

## How finely a side is told: so many places along it, so many up it, four sides.
const ALONG := 9
const UP := 14
const SIDES := 4
## What [method fronts] says where a side has no wall.
const NONE := -1.0
## The key of a variant's fronts among the boxes a row is worked from ([method Distribution.placed_of]).
const TOLD := "fronts:"
## How finely a thing's roofs are told: so many squares each way, after its four sides.
const TOPS := 20
## How uneven a roof may be under what stands on it (cm).
const LEVEL := 0.08
## How uneven a wall may be behind what hangs there, a share of how wide that is (and never less than so many cm).
const EVEN := 0.12
const EVEN_LEAST := 0.04
## How far a wall may lean (its facing's height over level).
const UPRIGHT := 0.35
## How many places are tried for each thing hung before it is left out.
const TRIES := 6
## How far ahead of a wall anything is looked for at the most (cm).
const AHEAD_MOST := 200.0


## What a row stood, as this reads it: where each thing is and its foot (cm), its size (width, height, depth) and its turn
## (degrees), the fronts of each thing built ([method fronts]) and which are each copy's (none: its box).
class Stood:
	extends RefCounted
	var at := PackedVector2Array()
	var bottom := PackedFloat32Array()
	var size := PackedVector3Array()
	var yaw := PackedFloat32Array()
	var fronts: Array[PackedFloat32Array] = []
	var front := PackedInt32Array()
	var _cell := 4.0
	var _in := {}

	## Its things put by the squares their ground covers, for [method WallSpots.ahead].
	func lay() -> void:
		if not _in.is_empty():
			return
		for j in at.size():
			var half := Vector2(size[j].x, size[j].z) * 0.5
			var r := half.length()
			var lo := ((at[j] - Vector2(r, r)) / _cell).floor()
			var hi := ((at[j] + Vector2(r, r)) / _cell).floor()
			if (hi - lo).length() > 60.0:
				continue
			for x in range(int(lo.x), int(hi.x) + 1):
				for y in range(int(lo.y), int(hi.y) + 1):
					var c := Vector2i(x, y)
					if not _in.has(c):
						_in[c] = PackedInt32Array()
					var list: PackedInt32Array = _in[c]
					list.append(j)
					_in[c] = list

	func near(p: Vector2) -> PackedInt32Array:
		return _in.get(Vector2i((p / _cell).floor()), PackedInt32Array())


## How far in from each side of its box [param box] a thing's faces stand, [param verts] its triangles and [param normals] their
## facings (meters): for its front (+z), its right, its back and its left, [constant UP] rows of [constant ALONG] places each from
## the foot up, left to right as it is faced - a share of the box's depth that way, [constant NONE] where it has no wall.
static func fronts(verts: PackedVector3Array, normals: PackedVector3Array, box: AABB) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(SIDES * UP * ALONG)
	out.fill(NONE)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return out
	for t in verts.size() / 3:
		var n := normals[t * 3]
		for s in SIDES:
			var way := _way(s)
			if n.x * way.x + n.z * way.y < 0.6:
				continue
			var p := PackedVector3Array()
			for k in 3:
				p.append(_told((verts[t * 3 + k] - box.position) / box.size, s))
			var a := Vector2(p[0].x, p[0].y)
			var b := Vector2(p[1].x, p[1].y)
			var c := Vector2(p[2].x, p[2].y)
			var area := (b - a).cross(c - a)
			if absf(area) < 1e-9:
				continue
			var lo := a.min(b).min(c)
			var hi := a.max(b).max(c)
			for j in range(maxi(ceili(lo.y * UP - 0.5), 0), mini(floori(hi.y * UP - 0.5), UP - 1) + 1):
				for i in range(maxi(ceili(lo.x * ALONG - 0.5), 0), mini(floori(hi.x * ALONG - 0.5), ALONG - 1) + 1):
					var q := Vector2((i + 0.5) / ALONG, (j + 0.5) / UP)
					var w1 := (q - a).cross(c - a) / area
					var w2 := (b - a).cross(q - a) / area
					if w1 < -1e-5 or w2 < -1e-5 or w1 + w2 > 1.00001:
						continue
					var deep := clampf(p[0].z + (p[1].z - p[0].z) * w1 + (p[2].z - p[0].z) * w2, 0.0, 1.0)
					var at := (s * UP + j) * ALONG + i
					if out[at] == NONE or deep < out[at]:
						out[at] = deep
	return out


## How high a thing reaches over each square of its ground, [param verts] its triangles that face up (meters): [constant TOPS]
## rows from its back to its front of so many from its left, a share of its box's height, [constant NONE] where nothing is.
static func tops(verts: PackedVector3Array, box: AABB) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(TOPS * TOPS)
	out.fill(NONE)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return out
	for t in verts.size() / 3:
		var p := (verts[t * 3] - box.position) / box.size
		var q := (verts[t * 3 + 1] - box.position) / box.size
		var r := (verts[t * 3 + 2] - box.position) / box.size
		var a := Vector2(p.x, p.z)
		var b := Vector2(q.x, q.z)
		var c := Vector2(r.x, r.z)
		var area := (b - a).cross(c - a)
		if absf(area) < 1e-9:
			continue
		var lo := a.min(b).min(c)
		var hi := a.max(b).max(c)
		for j in range(maxi(ceili(lo.y * TOPS - 0.5), 0), mini(floori(hi.y * TOPS - 0.5), TOPS - 1) + 1):
			for i in range(maxi(ceili(lo.x * TOPS - 0.5), 0), mini(floori(hi.x * TOPS - 0.5), TOPS - 1) + 1):
				var at := Vector2((i + 0.5) / TOPS, (j + 0.5) / TOPS)
				var w1 := (at - a).cross(c - a) / area
				var w2 := (b - a).cross(at - a) / area
				if w1 < -1e-5 or w2 < -1e-5 or w1 + w2 > 1.00001:
					continue
				out[j * TOPS + i] = maxf(out[j * TOPS + i], clampf(p.y + (q.y - p.y) * w1 + (r.y - p.y) * w2, 0.0, 1.0))
	return out


## How high over the foot of thing [param j] its roof lies at [param local] (cm from its middle, its own x and z), level over a
## stretch [param room] across every way: NAN where it is not, or where that reaches past its edge.
static func roof_at(of: Stood, j: int, local: Vector2, room: float) -> float:
	var size := Vector2(of.size[j].x, of.size[j].z)
	var far := local.abs() + Vector2.ONE * room * 0.5
	if far.x > size.x * 0.5 or far.y > size.y * 0.5:
		return NAN
	var told := of.fronts[of.front[j]] if j < of.front.size() else PackedFloat32Array()
	if told.size() < (SIDES * UP) * ALONG + TOPS * TOPS:
		return of.size[j].y
	# (half a square more all round: one is told by its middle, and an edge may cross it)
	var grown := Vector2.ONE * room * 0.5 + size * 0.5 / TOPS
	var lo := (local - grown) / size + Vector2.ONE * 0.5
	var hi := (local + grown) / size + Vector2.ONE * 0.5
	var least := INF
	var most := -INF
	for v in range(_cell(lo.y, TOPS), _cell(hi.y, TOPS) + 1):
		for u in range(_cell(lo.x, TOPS), _cell(hi.x, TOPS) + 1):
			var h := told[(SIDES * UP) * ALONG + v * TOPS + u]
			if h == NONE:
				return NAN
			least = minf(least, h * of.size[j].y)
			most = maxf(most, h * of.size[j].y)
	return most if most - least <= LEVEL else NAN


## How high the things of [param of] ([method Stood.lay] said of them) reach at [param p] (cm), the highest there, the slope
## between the squares they are told by followed: NAN where none does.
static func over(of: Stood, p: Vector2) -> float:
	var out := NAN
	for j in of.near(p):
		var told := of.fronts[of.front[j]] if j < of.front.size() else PackedFloat32Array()
		var at := (p - of.at[j]).rotated(deg_to_rad(of.yaw[j])) / Vector2(of.size[j].x, of.size[j].z) + Vector2.ONE * 0.5
		if at.x < 0.0 or at.y < 0.0 or at.x > 1.0 or at.y > 1.0:
			continue
		var h := 1.0
		if told.size() >= (SIDES * UP) * ALONG + TOPS * TOPS:
			var q := at * TOPS - Vector2.ONE * 0.5
			var u := clampi(floori(q.x), 0, TOPS - 2)
			var v := clampi(floori(q.y), 0, TOPS - 2)
			var from := (SIDES * UP) * ALONG + v * TOPS + u
			var four := [told[from], told[from + 1], told[from + TOPS], told[from + TOPS + 1]]
			if four.has(NONE):
				continue
			h = lerpf(lerpf(four[0], four[1], q.x - u), lerpf(four[2], four[3], q.x - u), q.y - v)
		h = of.bottom[j] + h * of.size[j].y
		out = h if is_nan(out) else maxf(out, h)
	return out


## Places along the highest line of the roof of a thing whose fronts are [param told]: `(across, high, deep)` each, shares of its
## box from its middle, its height from its foot. A square higher than those on both sides of it, one way or the other, is on
## that line, and so is one that stands at the thing's whole height. None where nothing is told.
static func ridge(told: PackedFloat32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	var from := (SIDES * UP) * ALONG
	if told.size() < from + TOPS * TOPS:
		return out
	var high := func(u: int, v: int) -> float:
		return told[from + v * TOPS + u] if u >= 0 and v >= 0 and u < TOPS and v < TOPS else NONE
	for v in TOPS:
		for u in TOPS:
			var h: float = high.call(u, v)
			if h < 0.5:
				continue
			for way: Vector2i in [Vector2i(1, 0), Vector2i(0, 1)]:
				var a: float = high.call(u - way.x, v - way.y)
				var b: float = high.call(u + way.x, v + way.y)
				if a == NONE or b == NONE or h < a or h < b or is_equal_approx(a, h) and is_equal_approx(b, h) and h < 0.98:
					continue
				# (its line runs nearer the higher of the two)
				var off := clampf((b - a) / maxf(2.0 * (h - minf(a, b)), 1e-4), -0.5, 0.5)
				var at := (Vector2(u, v) + Vector2.ONE * 0.5 + Vector2(way) * off) / TOPS - Vector2.ONE * 0.5
				out.append(Vector3(at.x, h, at.y))
				break
	return out


# The way side [param s] faces in the thing's own x and z.
static func _way(s: int) -> Vector2:
	return [Vector2(0, 1), Vector2(1, 0), Vector2(0, -1), Vector2(-1, 0)][s]


## [method fronts] and then [method tops] of a prop built in box [param box] (m) of meshes [param meshes] ([method
## InstancedProps.meshes_of]).
static func fronts_of(box: AABB, meshes: Array[Dictionary]) -> PackedFloat32Array:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var up := PackedVector3Array()
	for m in meshes:
		var xf: Transform3D = m["xform"]
		var v := MeshFaces.held(m["mesh"])
		for t in v.size() / 3:
			var a := xf * v[t * 3]
			var b := xf * v[t * 3 + 1]
			var c := xf * v[t * 3 + 2]
			# (a face is seen from where its points go round clockwise)
			var n := (c - a).cross(b - a).normalized()
			# (a roof's slope is no wall)
			if absf(n.y) < UPRIGHT:
				verts.append_array([a, b, c])
				normals.append_array([n, n, n])
			elif n.y > 0.0:
				up.append_array([a, b, c])
	var out := fronts(verts, normals, box)
	out.append_array(tops(up, box))
	return out


# A place in the box (0 to 1 each way) as side [param s] has it: how far along it from its left, how far up, how far in from it.
static func _told(q: Vector3, s: int) -> Vector3:
	match s:
		0:
			return Vector3(q.x, q.y, 1.0 - q.z)
		1:
			return Vector3(1.0 - q.z, q.y, 1.0 - q.x)
		2:
			return Vector3(1.0 - q.x, q.y, q.z)
	return Vector3(q.z, q.y, q.x)


## How far in from side [param s] of thing [param j] its wall stands over a stretch [param room] wide and tall whose middle is
## [param along] cm right of the side's and whose foot is [param up] cm over the thing's (cm): the nearest of it, NAN where it has
## no wall there or one too uneven to hang a thing on.
static func wall_at(of: Stood, j: int, s: int, along: float, up: float, room := Vector2.ZERO) -> float:
	var wide := of.size[j].x if s % 2 == 0 else of.size[j].z
	var deep := of.size[j].z if s % 2 == 0 else of.size[j].x
	var tall := of.size[j].y
	if absf(along) + room.x * 0.5 > wide * 0.5 + 0.001 or up < 0.0 or up + room.y > tall:
		return NAN
	var told := of.fronts[of.front[j]] if j < of.front.size() else PackedFloat32Array()
	if told.is_empty():
		return 0.0
	var lo := INF
	var hi := -INF
	var from := Vector2i(_cell((along - room.x * 0.5) / wide + 0.5, ALONG), _cell(up / tall, UP))
	var to := Vector2i(_cell((along + room.x * 0.5) / wide + 0.5, ALONG), _cell((up + room.y) / tall, UP))
	for v in range(from.y, to.y + 1):
		for u in range(from.x, to.x + 1):
			var at := told[(s * UP + v) * ALONG + u]
			if at == NONE:
				return NAN
			lo = minf(lo, at * deep)
			hi = maxf(hi, at * deep)
	return lo if hi - lo <= maxf(room.x * EVEN, EVEN_LEAST) else NAN


static func _cell(f: float, n: int) -> int:
	return clampi(floori(f * n), 0, n - 1)


# The way side [param s] of thing [param j] faces (degrees), and the place on it [param along] cm right of its middle, [param
# in_by] cm in from its box.
static func _yaw(of: Stood, j: int, s: int) -> float:
	return of.yaw[j] + 90.0 * s


static func _place(of: Stood, j: int, s: int, along: float, in_by: float) -> Vector2:
	var half := (of.size[j].z if s % 2 == 0 else of.size[j].x) * 0.5
	var a := deg_to_rad(_yaw(of, j, s))
	var out := Vector2(sin(a), cos(a))
	return of.at[j] + out * (half - in_by) + Vector2(out.y, -out.x) * along


## The first thing of [param of] met going from [param p] the way [param dir] (a unit), not [param but], within [param most] cm:
## `(which, how far, which of its sides)`, which -1 for none.
static func ahead(of: Stood, p: Vector2, dir: Vector2, most: float, but: int) -> Vector3:
	of.lay()
	var best := Vector3(-1.0, most, 0.0)
	var seen := {}
	var step := of._cell * 0.5
	for k in ceili(most / step) + 1:
		if float(k) * step > best.y + of._cell:
			break
		for j in of.near(p + dir * step * k):
			if j == but or seen.has(j):
				continue
			seen[j] = true
			var a := deg_to_rad(of.yaw[j])
			var o := (p - of.at[j]).rotated(a)
			var d := dir.rotated(a)
			var half := Vector2(of.size[j].x, of.size[j].z) * 0.5
			var from := -INF
			var to := INF
			var side := 0
			for axis in 2:
				if absf(d[axis]) < 1e-6:
					if absf(o[axis]) > half[axis]:
						from = INF
					continue
				var t0 := (-half[axis] * signf(d[axis]) - o[axis]) / d[axis]
				var t1 := (half[axis] * signf(d[axis]) - o[axis]) / d[axis]
				if t0 > from:
					from = t0
					side = (3 if d.x > 0.0 else 1) if axis == 0 else (2 if d.y > 0.0 else 0)
				to = minf(to, t1)
			if from <= to and to > 0.0 and maxf(from, 0.0) < best.y:
				best = Vector3(j, maxf(from, 0.0), side)
	return best


static func _v2(spec: Dictionary, key: String, otherwise: Vector2) -> Vector2:
	var v: Variant = spec.get(key)
	return Vector2(float((v as Array)[0]), float((v as Array)[1])) if v is Array and (v as Array).size() == 2 else otherwise


# Whether something hangs on the same side as [param at] (along, up, the side), nearer than [param room].
static func _meets(taken: Array[Vector3], at: Vector3, room: Vector2) -> bool:
	for q in taken:
		if q.z == at.z and absf(q.x - at.x) < room.x and absf(q.y - at.y) < room.y:
			return true
	return false


static func _many(count: Vector2, dice: RandomNumberGenerator) -> int:
	var many := lerpf(count.x, count.y, dice.randf())
	return floori(many) + (1 if dice.randf() < many - floorf(many) else 0)


static func _took(out: Layouts.Points, p: Vector2) -> void:
	out.extent = (out.extent if out.extent.has_area() else Rect2(p - Vector2.ONE * 0.01, Vector2.ONE * 0.02)).expand(p)


## The places layout `walls` [param spec] (filled) makes on the walls of [param of]: each on the wall itself, facing out of it,
## its `base` the height it hangs at. What is hung is as deep as it is, so its back is set to the wall by who stands it.
static func on_walls(spec: Dictionary, of: Stood, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	var dice := Roll.rng(seed, "walls")
	var count := _v2(spec, "count", Vector2.ONE)
	var up := _v2(spec, "up", Vector2.ZERO)
	var along := _v2(spec, "along", Vector2(-0.8, 0.8))
	var room := _v2(spec, "room", Vector2.ZERO)
	var open := float(spec.get("open", 0.0))
	var which := String(spec.get("side", "front"))
	for j in of.at.size():
		var own := dice.randf()
		var taken: Array[Vector3] = []
		for _k in _many(count, dice):
			for _t in TRIES:
				if out.count() >= Layouts.MOST:
					return out
				var s := {"front": 0, "back": 2}.get(which, dice.randi_range(0, SIDES - 1)) as int
				var wide := of.size[j].x if s % 2 == 0 else of.size[j].z
				var x := lerpf(along.x, along.y, dice.randf()) * 0.5
				# (as near its end as what hangs there has room)
				x = clampf(x * wide, minf(-(wide - room.x) * 0.5, 0.0), maxf((wide - room.x) * 0.5, 0.0))
				var y := lerpf(up.x, up.y, dice.randf())
				var in_by := wall_at(of, j, s, x, y, room)
				if is_nan(in_by) or _meets(taken, Vector3(x, y, s), room):
					continue
				var p := _place(of, j, s, x, in_by)
				var yaw := _yaw(of, j, s)
				var a := deg_to_rad(yaw)
				if open > 0.0 and ahead(of, p, Vector2(sin(a), cos(a)), open, j).x >= 0.0:
					continue
				taken.append(Vector3(x, y, s))
				out.add(p, Vector2(wide, 0.0), yaw, {"on_h": of.size[j].y, "up": y / maxf(of.size[j].y, 0.001), "on_own": own},
					of.bottom[j] + y)
				_took(out, p)
				break
	return out


## The places layout `across` [param spec] (filled) makes between two walls of [param of] that face each other over a street: each
## the middle of a line from one to the other, its x along it, as long as its lot is wide, its `base` the height it hangs at.
static func across(spec: Dictionary, of: Stood, seed: int) -> Layouts.Points:
	var out := Layouts.Points.new()
	var dice := Roll.rng(seed, "across")
	var count := _v2(spec, "count", Vector2(0.0, 1.0))
	var up := _v2(spec, "up", Vector2(2.0, 3.0))
	var span := _v2(spec, "span", Vector2(1.0, 12.0))
	var along := _v2(spec, "along", Vector2(-0.8, 0.8))
	var apart := float(spec.get("apart", 0.0))
	var made := Layouts.Buckets.new(maxf(apart, 1.0))
	for j in of.at.size():
		var own := dice.randf()
		for _k in _many(count, dice):
			for _t in TRIES:
				if out.count() >= Layouts.MOST:
					return out
				var s := 0 if String(spec.get("side", "front")) == "front" else dice.randi_range(0, SIDES - 1)
				var wide := of.size[j].x if s % 2 == 0 else of.size[j].z
				var x := lerpf(along.x, along.y, dice.randf()) * 0.5 * wide
				var y := lerpf(up.x, up.y, dice.randf())
				var in_by := wall_at(of, j, s, x, y)
				if is_nan(in_by):
					continue
				var p := _place(of, j, s, x, in_by)
				var a := deg_to_rad(_yaw(of, j, s))
				var dir := Vector2(sin(a), cos(a))
				var met := ahead(of, p, dir, minf(span.y, AHEAD_MOST), j)
				if met.x < 0.0:
					continue
				# (the wall it comes to, at the same height over whatever ground that stands on)
				var b := int(met.x)
				var there := int(met.z)
				var q := p + dir * met.y - of.at[b]
				var turn := deg_to_rad(_yaw(of, b, there))
				var right := Vector2(cos(turn), -sin(turn))
				var facing := -dir.dot(Vector2(sin(turn), cos(turn)))
				var far := wall_at(of, b, there, q.dot(right), of.bottom[j] + y - of.bottom[b])
				if is_nan(far) or facing < 0.5:
					continue
				var long := met.y + far / facing
				var mid := p + dir * long * 0.5
				if long < span.x or long > span.y or apart > 0.0 and made.nearest(mid, apart) < apart:
					continue
				made.put(mid, out.count())
				out.add(mid, Vector2(long, 0.0), rad_to_deg(a) - 90.0, {"on_h": of.size[j].y, "up": y / maxf(of.size[j].y, 0.001),
					"on_own": own, "span": long}, of.bottom[j] + y)
				_took(out, mid)
				break
	return out
