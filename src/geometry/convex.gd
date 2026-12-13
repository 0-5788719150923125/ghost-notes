extends RefCounted
class_name Convex

## Convex - a convex solid from nothing but its corners ([method of]): its flat faces, found; the solid with its edges taken back
## ([method body]); which face looks a way ([method facing]); which faces are opposite ([method paired]); and the solid's own turns
## onto itself ([method turn]). A die, a cut gem, a cobble, a crystal: anything whose corners can be written down.
##
## A solid of matching faces thrown by physics can be shown to have landed on any face asked for: what is printed on it is turned by
## [method turn], the body left as it fell.
##
## Kept by its corners, and read-only once made: any thread. Finding the faces tries every three corners: a few dozen corners, not
## hundreds ([constant MOST]).
##
## Test: tests/geometry/convex_unit.gd.

## The most corners a solid is made of.
const MOST := 40
## How far off a face's plane a corner may stand and still be on it (a share of the solid's reach).
const FLAT := 1e-4
## How far the little fan over a corner rises, as a share of how much its edges are taken back.
const TIP := 0.12


## One flat face: its normal (out), its middle, its corners in order round it (counterclockwise from outside), and how far the
## farthest of them is from its middle.
class Face:
	var normal := Vector3.UP
	var center := Vector3.ZERO
	var ring := PackedInt32Array()
	var reach := 0.0


var verts := PackedVector3Array()
var faces: Array[Face] = []
## Its middle (its corners' mean), and how far the farthest of them stands from it.
var mid := Vector3.ZERO
var reach := 0.0

static var _made := {}            # corners -> Convex
static var _lock := Mutex.new()


## The solid of corners [param points], no more than [constant MOST]: no faces where they all lie in one plane.
static func of(points: PackedVector3Array) -> Convex:
	_lock.lock()
	var had: Convex = _made.get(points)
	_lock.unlock()
	if had != null:
		return had
	var c := Convex.new()
	c.verts = points.slice(0, MOST)
	for p in c.verts:
		c.mid += p / float(c.verts.size())
	for p in c.verts:
		c.reach = maxf(c.reach, p.distance_to(c.mid))
	if c.reach > 0.0:
		c._find()
	_lock.lock()
	_made[points] = c
	_lock.unlock()
	return c


## Every plane through three corners with all the rest on one side, the corners of each found once.
func _find() -> void:
	var seen := {}
	var off_most := FLAT * reach
	for i in verts.size():
		for j in range(i + 1, verts.size()):
			for k in range(j + 1, verts.size()):
				var n := (verts[j] - verts[i]).cross(verts[k] - verts[i])
				if n.length() < 1e-6 * reach * reach:
					continue
				n = n.normalized()
				if n.dot(verts[i] - mid) < 0.0:
					n = -n
				var d := n.dot(verts[i])
				if d - n.dot(mid) < off_most:
					continue
				var on := PackedInt32Array()
				var outside := false
				for m in verts.size():
					var off := n.dot(verts[m]) - d
					if off > off_most:
						outside = true
						break
					if off > -off_most:
						on.append(m)
				if outside or seen.has(on):
					continue
				seen[on] = true
				faces.append(_face(on, n))


func _face(on: PackedInt32Array, n: Vector3) -> Face:
	var f := Face.new()
	f.normal = n
	for m in on:
		f.center += verts[m]
	f.center /= float(on.size())
	var x := (verts[on[0]] - f.center).normalized()
	var y := n.cross(x)
	var ring: Array[int] = []
	ring.assign(Array(on))
	ring.sort_custom(func(a: int, b: int) -> bool:
		var pa := verts[a] - f.center
		var pb := verts[b] - f.center
		return atan2(pa.dot(y), pa.dot(x)) < atan2(pb.dot(y), pb.dot(x)))
	f.ring = PackedInt32Array(ring)
	for m in on:
		f.reach = maxf(f.reach, verts[m].distance_to(f.center))
	return f


## Its faces in pairs: each in turn and the one opposite it as far from the end as it is from the start, so what is counted along
## them comes to the same on any two opposite. A face with none opposite takes the next place.
func paired() -> PackedInt32Array:
	var n := faces.size()
	var out := PackedInt32Array()
	out.resize(n)
	out.fill(-1)
	var used := {}
	var low := 0
	for i in n:
		if used.has(i):
			continue
		while out[low] != -1:
			low += 1
		out[low] = i
		used[i] = true
		for j in n:
			if not used.has(j) and faces[i].normal.dot(faces[j].normal) < -0.999 and out[n - 1 - low] == -1:
				out[n - 1 - low] = j
				used[j] = true
				break
	return out


## Which of its faces looks most nearly [param way] (a unit) with the solid turned by [param basis], and how squarely (x: the face;
## y: 1 flat on).
func facing(basis: Basis, way: Vector3) -> Vector2:
	var out := Vector2(-1.0, -2.0)
	for i in faces.size():
		var d := (basis * faces[i].normal).dot(way)
		if d > out.y:
			out = Vector2(float(i), d)
	return out


## A turn of the solid onto itself taking its face [param from] onto its face [param to]: found by trying each corner of the one
## for the first corner of the other, and kept where every corner lands on a corner. None (a solid whose faces do not match): no
## turn, and said.
func turn(from: int, to: int) -> Basis:
	if from == to:
		return Basis.IDENTITY
	var a := faces[from]
	var b := faces[to]
	var stood := _frame(a.normal, (verts[a.ring[0]] - a.center).normalized())
	for corner in b.ring:
		var r := _frame(b.normal, (verts[corner] - b.center).normalized()) * stood.inverse()
		if onto_itself(r):
			return r
	push_error("Convex: no turn of this solid takes its face %d to its face %d" % [from, to])
	return Basis.IDENTITY


static func _frame(n: Vector3, x: Vector3) -> Basis:
	return Basis(x, n.cross(x).normalized(), n)


## Whether turn [param r] lays the solid onto itself: every corner on a corner.
func onto_itself(r: Basis) -> bool:
	for p in verts:
		var q := mid + r * (p - mid)
		var found := false
		for s in verts:
			if q.distance_to(s) < 1e-3 * reach:
				found = true
				break
		if not found:
			return false
	return true


## The solid with its edges taken back by [param round] (a share of each face, 0 sharp): each face drawn in from its corners, a
## strip across every edge, a little fan over every corner, normals running between them. [param tri] is called once a triangle, with
## its three corners and then their three normals.
func body(round: float, tri: Callable) -> void:
	var inset: Array[Dictionary] = []
	for f in faces:
		var pts := {}
		for corner in f.ring:
			pts[corner] = verts[corner].lerp(f.center, round)
		inset.append(pts)
	for i in faces.size():
		var f := faces[i]
		for k in range(1, f.ring.size() - 1):
			tri.call(inset[i][f.ring[0]], inset[i][f.ring[k]], inset[i][f.ring[k + 1]], f.normal, f.normal, f.normal)
	if round <= 0.0:
		return
	for i in faces.size():
		var a := faces[i]
		for k in a.ring.size():
			var p := a.ring[k]
			var q := a.ring[(k + 1) % a.ring.size()]
			for j in range(i + 1, faces.size()):
				var b := faces[j]
				if b.ring.has(p) and b.ring.has(q):
					tri.call(inset[i][p], inset[j][p], inset[j][q], a.normal, b.normal, b.normal)
					tri.call(inset[i][p], inset[j][q], inset[i][q], a.normal, b.normal, a.normal)
	for v in verts.size():
		_corner(v, inset, round, tri)


func _corner(v: int, inset: Array[Dictionary], round: float, tri: Callable) -> void:
	var about: Array[int] = []
	var at := Vector3.ZERO
	for i in faces.size():
		if faces[i].ring.has(v):
			about.append(i)
			at += inset[i][v] as Vector3
	if about.size() < 3:
		return
	at /= float(about.size())
	var out := (verts[v] - mid).normalized()
	var x := ((inset[about[0]][v] as Vector3) - at).normalized()
	var y := out.cross(x)
	about.sort_custom(func(a: int, b: int) -> bool:
		var pa := (inset[a][v] as Vector3) - at
		var pb := (inset[b][v] as Vector3) - at
		return atan2(pa.dot(y), pa.dot(x)) < atan2(pb.dot(y), pb.dot(x)))
	var tip := at + out * reach * round * TIP
	for k in about.size():
		var a := about[k]
		var b := about[(k + 1) % about.size()]
		tri.call(tip, inset[a][v], inset[b][v], out, faces[a].normal, faces[b].normal)
