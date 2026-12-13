extends RefCounted
class_name Resting

## Resting - where a thing rests: on the highest surface under its foot, found, never written - the set's ground (a floor, a
## table's top) or the top of a thing already standing there ([method faces_of], [method rest_height]). One rest for every
## placement: the set dresser's ([LayoutPlacer]) and a set's own ([method rest_set], [SetPart]): what a note moves, what a hand
## set down, and what stood on either.
##
## A GROUND is surfaces as plain data, each `{name, y, outline, thick}`: what it is called where it is found sunk in, its top's
## height (m), the outline it holds (x by z; empty: everywhere, a floor) and how deep it is below its top (INF: a floor) - what a
## set stands its things on ([method ground_at]), what an act's path keeps a thing above ([ThingTrack]) and what the show audit
## finds a thing sunk in ([ShowAudit]).
##
## THE REST ([method rest_set]): a thing moved stands at the highest surface under its foot - its foot looked under at its middle
## and its corners drawn in ([method rest_points]) - within [constant CLIMB_MOST] over the ground under it or what it stood on.
## Where that surface is a top that HOLDS its foot (its middle on it, and half its corners or the very thing it stood on) it
## climbs onto it (a candle onto a book, a pen onto a journal: of things as low, the wider rests first); where the top does not,
## or a thing it overlaps rises into it - any of that thing in the height it would stand over its outline, however thin either is
## ([method _solid_in]) - it slides to the nearest spot where it rests (a book onto a candle), and where none is near, stands
## where it was moved - never lifted onto what it is in. One whose place says `stays` is never slid aside: it rests where it was
## moved, through what is there if it must. How far each was slid is handed back on its entry (`slid`: meters across and toward
## the viewer, none where it stands where it was moved). A thing still to rest is in nobody's way: it goes where its own place
## moves it after. A thing that rested where its set stood it follows the surface under it, its Up lift over it (never below it);
## one stood in the air keeps its height, lowered by an Up below 0 no further than onto what is under it (just over a top that
## cannot hold it), and slides aside from what rises through it. How far over what its Up asked each stands, and how far lower it
## may go, is handed back on its entry (`raised`, `low`, cm). What stood on a thing moved goes where it went, turned with it, and
## rests on whatever is under it there. Built off the tree (a worker stands the set): no node it touches is in a tree.
##
## Test: tests/world/resting_unit.gd, tests/legacy/bespoke/rest_on_check.gd.

## What a thing set on another rests on ([method faces_of]): its faces that lie flatter than this (the share of their normal that
## is up or down - 0.5 is a 60 degree slope), and how far in toward its middle a foot is looked under ([method rest_points]), so
## the rim of an open thing beside the foot is not taken for what is under it.
const FLAT := 0.5
const IN := 0.85
## How far under the top a point of a foot may be and still bear on it (m).
const HOLD := 0.012
## Things whose feet are within this of each other's height stand as low as each other (m): of those the wider rests first, so
## a pen moved over a journal climbs onto it, never the journal onto the pen. And the share of a thing thinner than two
## [constant HOLD]s that is left out at its foot and its top where what rises into it is looked for.
const LEVEL := 0.002
const THIN := 0.25
## How high over the ground under it, or what it stood on, a thing moved onto another's top climbs (m): a pile on a table, never
## a shelf over its head or a room's ceiling.
const CLIMB_MOST := 0.5
## How far a thing that may not rest where it was moved steps aside looking for where it may, and the furthest (m); farther out,
## its rings and the points round each are this share of the distance apart, so the spot found is within that share of the
## nearest.
const STEP := 0.01
const SLIDE_MOST := 0.6
const SLIDE_GROW := 0.15
## How much two outlines must overlap before one is in the other's way (m): things set touching are not.
const TOUCH := 0.001
## A shape's flat faces are binned by cells this wide (m) as it is first looked under ([method _heights_of]): a point of a foot
## tests only the faces over its own cell.
const BIN := 0.02
## A foot is the thing's outline up to this far over its lowest point (m), as [method Props.build] takes it.
const FOOT_H := 0.02
## A top holds a foot ([method top_of]) where its highest flat faces fill this much of the box they take, and are this wide (m).
const TOP_FULL := 0.6
const TOP_LEAST := 0.02


# --- a ground ----------------------------------------------------------------------------------------------------------------

## A floor at height [param y]: a surface under everything, as deep as it needs.
static func floor_at(y: float) -> Dictionary:
	return {"name": "the floor", "y": y, "outline": PackedVector2Array(), "thick": INF}


## The highest of [param ground]'s surfaces over point [param p] (x, z), -INF where none is.
static func ground_at(ground: Array, p: Vector2) -> float:
	var top := -INF
	for s: Variant in ground:
		var o: PackedVector2Array = (s as Dictionary).get("outline", PackedVector2Array())
		if o.size() < 3 or Geo.has_point(o, p):
			top = maxf(top, float((s as Dictionary)["y"]))
	return top


# --- what a foot rests on ----------------------------------------------------------------------------------------------------

## The faces of [param meshes] (each a MeshInstance3D at or under [param root], which stands at [param xf] in the surface's space)
## that something set on it can rest on: those flatter than [constant FLAT], either way up (a mesh may be built either way round,
## and the highest face over a point is always what is on top), as triangles in the surface's space. A liquid's surface is never
## one.
static func faces_of(root: Node3D, xf: Transform3D, meshes: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for m: Variant in meshes:
		var mi := m as MeshInstance3D
		if mi == null or mi.mesh == null or _liquid(mi):
			continue
		var tri := MeshFaces.held(mi.mesh)
		var to := xf * InSpace.of(mi, root)
		for i in range(0, tri.size() - 2, 3):
			_flat_into(out, to * tri[i], to * tri[i + 1], to * tri[i + 2])
	return out


## Where a foot [param foot] (convex, x by z) is looked under: its middle first, then its corners drawn in toward it by [constant
## IN].
static func rest_points(foot: PackedVector2Array) -> PackedVector2Array:
	var c := Geo.centroid(foot) if foot.size() >= 3 else Vector2.ZERO
	var out := PackedVector2Array([c])
	for q in foot:
		out.append(c + (q - c) * IN)
	return out


## The height of the highest of [param faces] (triangles in the surface's space, [method faces_of]) over any of [param points] (x,
## z in the surface's space): what a foot over those points rests on. -INF where none is over any of them.
static func rest_height(faces: PackedVector3Array, points: PackedVector2Array) -> float:
	var top := -INF
	for h in heights(faces, points):
		top = maxf(top, h)
	return top


## The height of the highest of [param faces] over each of [param points], no higher than [param most] (-INF where none is).
static func heights(faces: PackedVector3Array, points: PackedVector2Array, most := INF) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(points.size())
	out.fill(-INF)
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for q in points:
		lo = lo.min(q)
		hi = hi.max(q)
	for i in range(0, faces.size() - 2, 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if minf(a.x, minf(b.x, c.x)) > hi.x or maxf(a.x, maxf(b.x, c.x)) < lo.x \
				or minf(a.z, minf(b.z, c.z)) > hi.y or maxf(a.z, maxf(b.z, c.z)) < lo.y \
				or minf(a.y, minf(b.y, c.y)) > most:
			continue
		var a2 := Vector2(a.x, a.z)
		var e1 := Vector2(b.x, b.z) - a2
		var e2 := Vector2(c.x, c.z) - a2
		var den := e1.cross(e2)
		if absf(den) < 1e-14:
			continue
		for k in points.size():
			var d := points[k] - a2
			var u := d.cross(e2) / den
			var v := e1.cross(d) / den
			if u < -1e-6 or v < -1e-6 or u + v > 1.0 + 1e-6:
				continue
			var y := a.y + (b.y - a.y) * u + (c.y - a.y) * v
			if y <= most + 1e-6 and y > out[k]:
				out[k] = y
	return out


## What [param node] is where it stands at [param xf] (in the set's space): `{faces, tris, outline, foot, low, high, bb}` - the
## faces a thing set on it rests on ([constant FLAT]), every triangle of it, its whole outline and its foot's ([constant FOOT_H])
## seen from above (convex, x by z), how low and how high it reaches and the box its outline takes. Each shown mesh under it,
## read off its arrays - once for each way it is turned and sized ([member _known]), moved to where it stands: a set stood again
## with one thing moved reads that one.
static func shape_of(node: Node3D, xf: Transform3D) -> Dictionary:
	var of: Array = []
	var key: Array = [xf.basis]
	for m in node.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null or not _shown_under(mi, node):
			continue
		var at := InSpace.of(mi, node)
		var wet := _liquid(mi)
		of.append([mi.mesh, at, wet])
		key.append_array([mi.mesh.get_instance_id(), MeshFaces.stamp_of(mi.mesh), at, wet])
	_known_lock.lock()
	var s: Dictionary = _known.get(key, {})
	if not s.is_empty():
		_known.erase(key)
		_known[key] = s
	_known_lock.unlock()
	if s.is_empty():
		s = _shape_at(of, Transform3D(xf.basis, Vector3.ZERO))
		_known_lock.lock()
		if not _known.has(key):
			_known[key] = s
			_known_points += (s["tris"] as PackedVector3Array).size()
		while _known_points > KNOWN_MOST and _known.size() > 1:
			var first: Variant = _known.keys()[0]
			_known_points -= (_known[first]["tris"] as PackedVector3Array).size()
			_known.erase(first)
		_known_lock.unlock()
	# (the caller's own record: what it works out from where it stands is kept on it, [method _heights_of])
	return _shape_moved(s, xf.origin)


static var _known := {}            # what a shape is read from -> it, standing at the middle; the least recently asked for first
static var _known_points := 0
static var _known_lock := Mutex.new()
## The most points the shapes known hold ([method shape_of]).
const KNOWN_MOST := 8000000


## The shape of meshes [param of] (each `[mesh, where it stands in the thing, whether it is a liquid's surface]`), the thing at
## [param xf].
static func _shape_at(of: Array, xf: Transform3D) -> Dictionary:
	var faces := PackedVector3Array()
	var pts := PackedVector3Array()
	for m: Array in of:
		var tri := (xf * (m[1] as Transform3D)) * MeshFaces.held(m[0] as Mesh)
		pts.append_array(tri)
		if bool(m[2]):
			continue
		for i in range(0, tri.size() - 2, 3):
			_flat_into(faces, tri[i], tri[i + 1], tri[i + 2])
	var low := INF
	var high := -INF
	for p in pts:
		low = minf(low, p.y)
		high = maxf(high, p.y)
	var all := PackedVector2Array()
	var under := PackedVector2Array()
	for p in pts:
		all.append(Vector2(p.x, p.z))
		if p.y <= low + FOOT_H:
			under.append(Vector2(p.x, p.z))
	var outline := _hull(all)
	var foot := _hull(under)
	if foot.size() < 3:
		foot = outline
	if pts.is_empty():
		var at := Vector2(xf.origin.x, xf.origin.z)
		return {"faces": faces, "tris": pts, "outline": PackedVector2Array(), "foot": PackedVector2Array(), "low": xf.origin.y,
			"high": xf.origin.y, "bb": Rect2(at, Vector2.ZERO)}
	return {"faces": faces, "tris": pts, "outline": outline, "foot": foot, "low": low, "high": high, "bb": Geo.bounds(outline)}


## Shape [param s] ([method shape_of]) moved by [param by].
static func shape_moved(s: Dictionary, by: Vector3) -> Dictionary:
	if by.is_zero_approx():
		return s
	return _shape_moved(s, by)


static func _shape_moved(s: Dictionary, by: Vector3) -> Dictionary:
	var flat := Vector2(by.x, by.z)
	return {"faces": _moved3(s["faces"], by), "tris": _moved3(s["tris"], by), "outline": Geo.moved(s["outline"], flat),
		"foot": Geo.moved(s["foot"], flat),
		"low": float(s["low"]) + by.y, "high": float(s["high"]) + by.y, "bb": Rect2((s["bb"] as Rect2).position + flat,
			(s["bb"] as Rect2).size)}


## Whether [param node]'s top holds a foot set on it, in its own space: `{holds, size, up}` - its highest flat faces at the top of
## it, filling at least [constant TOP_FULL] of the box they take, [constant TOP_LEAST] across or more (a lid, a cover, a plank,
## never a rim or a point), how wide and deep that box is (m) and how high over its foot.
static func top_of(node: Node3D) -> Dictionary:
	var s := shape_of(node, Transform3D.IDENTITY)
	var faces: PackedVector3Array = s["faces"]
	var top := -INF
	for f in faces:
		top = maxf(top, f.y)
	var area := 0.0
	var pts := PackedVector2Array()
	for i in range(0, faces.size() - 2, 3):
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		if minf(a.y, minf(b.y, c.y)) < top - HOLD:
			continue
		area += absf(Vector2(b.x - a.x, b.z - a.z).cross(Vector2(c.x - a.x, c.z - a.z))) * 0.5
		pts.append_array([Vector2(a.x, a.z), Vector2(b.x, b.z), Vector2(c.x, c.z)])
	if pts.is_empty():
		return {"holds": false, "size": Vector2.ZERO, "up": 0.0}
	var bb := Geo.bounds(pts)
	var full := bb.size.x * bb.size.y
	return {"holds": top >= float(s["high"]) - HOLD and minf(bb.size.x, bb.size.y) >= TOP_LEAST and area >= full * TOP_FULL,
		"size": bb.size, "up": top - float(s["low"])}


## [param pts] each moved by [param by].
static func _moved3(pts: PackedVector3Array, by: Vector3) -> PackedVector3Array:
	return Transform3D(Basis.IDENTITY, by) * pts


# --- a set's things rested ---------------------------------------------------------------------------------------------------

## The things of a set rested where they stand: each of [param things] `{node, place, ground, settle}` - its node (under [param
## root], the set's own; its place in the set's space is what it is under that), the place a note gives it ([method
## SetPlaces.place_of]: turned, tipped, leaned and sized about its own place, moved across and toward the viewer, lifted by its
## Up), `ground` where it is the ground itself (a room: never rested, never rested on), `settle` where it was set down by a hand
## wherever it was put (it rests on what is under it there); a thing its place hangs
## (`hung`: on a wall, round a window) is moved, turned and sized as its place says and never rested, nor rested on. [param
## ground] is the set's ground (above). [param sunk]: every thing that stands in the ground under it is lifted out too (a set
## written by hand; a set a placer stood has rested its own). Each thing moved, set down or standing on one that was is rested
## (the header), lowest first, of those as low ([constant LEVEL]) the wider first, then in the order handed; nothing else moves.
static func rest_set(things: Array, root: Node3D, ground: Array, sunk := false) -> void:
	if not sunk and not things.any(func(t: Dictionary) -> bool:
			return bool(t.get("settle", false)) or not SetPlaces.place_of(t.get("place", {})).is_empty()):
		return
	var r := Resting.new()
	r._begin(things, root, ground)
	r._rest_all(sunk)
	for i: Variant in r._slid:
		(things[int(i)] as Dictionary)["slid"] = r._slid[i]
	for i: Variant in r._drop:
		(things[int(i)] as Dictionary).merge(r._drop[i], true)


var _ground: Array = []
var _root: Node3D = null
var _nodes: Array[Node3D] = []
var _places: Array = []
var _skip := PackedByteArray()       # the ground itself: never rested, never rested on
var _settle := PackedByteArray()     # set down by a hand: rests on what is under it where it was put
var _shapes: Array = []              # each thing's shape as it stands now ([method shape_of]), {} until asked
var _stood: Array = []               # ...and as its set stood it
var _boxes: Array = []               # each thing's drawn box in the set's space as it stands now (what is looked at first)
var _boxes0: Array = []              # ...and as its set stood it
var _support := PackedInt32Array()   # what each rested on as stood: a thing's index, -1 the ground, -2 not yet asked
var _top0 := PackedFloat32Array()    # ...and how high that was
var _was: Array = []                 # where each thing rested stood in the set's space before it was (null: not rested)
var _solids: Array = []              # each thing's cut to a height ([method _solid_in]), by the heights, until it moves
var _slid := {}                      # each thing slid aside -> how far from where it was moved (m, across and toward)
var _drop := {}                      # each thing rested -> `{raised, low}`: how far over what its Up asked it stands, and how
                                     # far lower it may still go (cm)


func _begin(things: Array, root: Node3D, ground: Array) -> void:
	_ground = ground
	_root = root
	for d: Dictionary in things:
		_nodes.append(d["node"])
		_places.append(SetPlaces.place_of(d.get("place", {})))
		_skip.append(1 if bool(d.get("ground", false)) or bool((_places[-1] as Dictionary).get("hung", false)) else 0)
		_settle.append(1 if bool(d.get("settle", false)) else 0)
	_shapes.resize(_nodes.size())
	_shapes.fill({})
	_stood.resize(_nodes.size())
	_stood.fill({})
	for n in _nodes:
		_boxes.append(_up_to(n.get_parent()) * SetPlaces.box_of(n))
	_boxes0 = _boxes.duplicate()
	_support.resize(_nodes.size())
	_support.fill(-2)
	_top0.resize(_nodes.size())
	_was.resize(_nodes.size())
	for _i in _nodes.size():
		_solids.append({})


## Each thing to rest (moved, set down, sunk where [param sunk] asks, then what stood on any of them), lowest first.
func _rest_all(sunk: bool) -> void:
	var todo := {}
	for i in _nodes.size():
		if bool((_places[i] as Dictionary).get("hung", false)):
			_hang(i)
		if _skip[i] == 1:
			continue
		if not (_places[i] as Dictionary).is_empty() or _settle[i] == 1:
			todo[i] = true
		elif sunk:
			var b: AABB = _boxes[i]
			if b.position.y < ground_at(_ground, Vector2(b.get_center().x, b.get_center().z)) - HOLD:
				todo[i] = true
	if todo.is_empty():
		return
	# ...and what stood on any of them, and on those
	var grew := true
	while grew:
		grew = false
		for i in _nodes.size():
			if todo.has(i) or _skip[i] == 1:
				continue
			for j: Variant in todo.keys():
				if _over(i, int(j)) and _support_of(i) == int(j):
					todo[i] = true
					grew = true
					break
	var order: Array = todo.keys()
	order.sort_custom(func(a: int, b: int) -> bool:
		var la := float(_stood_of(a)["low"])
		var lb := float(_stood_of(b)["low"])
		if absf(la - lb) > LEVEL:
			return la < lb
		var wa := (_stood_of(a)["bb"] as Rect2).get_area()
		var wb := (_stood_of(b)["bb"] as Rect2).get_area()
		return wa > wb if not is_equal_approx(wa, wb) else a < b)
	for i: Variant in order:
		_rest_one(int(i), todo)


## Thing [param i], hung: turned, tipped, leaned and sized about its own place, then moved across, up and toward the viewer as
## its place says - resting on nothing.
func _hang(i: int) -> void:
	var node := _nodes[i]
	var p: Dictionary = _places[i]
	var k := float(p.get("scale", 1.0))
	node.basis = Basis.from_euler(Vector3(deg_to_rad(float(p.get("tilt", 0.0))), deg_to_rad(float(p.get("turn", 0.0))),
		deg_to_rad(float(p.get("roll", 0.0))))) * node.basis.scaled(Vector3(k, k, k))
	_move(node, Vector3(float(p.get("x", 0.0)), float(p.get("y", 0.0)), float(p.get("z", 0.0))) * 0.01)
	_boxes[i] = _up_to(node.get_parent()) * SetPlaces.box_of(node)


## Whether thing [param i] stood over thing [param j] as its set stood them: their outlines meet, its foot higher.
func _over(i: int, j: int) -> bool:
	if not _flat(_boxes0[i]).grow(TOUCH).intersects(_flat(_boxes0[j])):
		return false
	var a := _stood_of(i)
	var b := _stood_of(j)
	return float(a["low"]) > float(b["low"]) + HOLD * 0.5 and (a["bb"] as Rect2).intersects(b["bb"]) \
		and Geo.within(a["outline"], b["outline"], -TOUCH)


## Thing [param i]: turned, tipped, leaned and sized as its place says, then stood where it rests nearest where it is moved to.
func _rest_one(i: int, todo: Dictionary) -> void:
	var node := _nodes[i]
	var p: Dictionary = _places[i]
	var stood := _stood_of(i)
	var f0 := float(stood["low"])
	# what it rested on as its set stood it, and how far over it: a thing that rested follows the surface under it
	var sup0 := _support_of(i)
	var a0 := f0 - _top_as_stood(i)
	_was[i] = _frame(node)
	if sup0 >= 0:
		_carry(i, sup0)
	var resting := _settle[i] == 1 or absf(a0) <= HOLD
	if _settle[i] == 1:
		a0 = 0.0
		sup0 = -1
	# (below 0 lowers a thing standing over what is under it as far as that, never one resting on it)
	var up := float(p.get("y", 0.0)) * 0.01
	if not p.is_empty():
		var k := float(p.get("scale", 1.0))
		var turn := Basis.from_euler(Vector3(deg_to_rad(float(p.get("tilt", 0.0))), deg_to_rad(float(p.get("turn", 0.0))),
			deg_to_rad(float(p.get("roll", 0.0)))))
		node.basis = turn * node.basis.scaled(Vector3(k, k, k))
	var me := shape_of(node, _frame(node))
	var want := Vector2(float(p.get("x", 0.0)), float(p.get("z", 0.0))) * 0.01
	# what stood on it rests after it, wherever it went, and what is still to rest goes where it is moved to after: never in its
	# way
	var riders := {}
	for j: Variant in todo:
		if int(j) != i and (_rides_on(int(j), i) or _was[int(j)] == null):
			riders[int(j)] = true
	var info := {"f0": f0, "a0": a0, "resting": resting, "up": up, "sup0": sup0, "tall": float(me["high"]) - float(me["low"]),
		"top0": f0 - a0}
	var got := _rest_at(i, me, want, riders, info)
	var at := want
	if not bool(got["ok"]):
		var found := false
		var r := STEP
		while not bool(p.get("stays", false)) and r <= SLIDE_MOST + 1e-6 and not found:
			var gap := maxf(STEP, r * SLIDE_GROW)
			var n := maxi(8, ceili(TAU * r / gap))
			for s in n:
				var off := want + Vector2(cos(TAU * s / n), sin(TAU * s / n)) * r
				var g := _rest_at(i, me, off, riders, info)
				if bool(g["ok"]):
					got = g
					at = off
					found = true
					break
			r += gap
		# nowhere near: where it was moved, on what holds it there, else on the ground - never lifted onto what it is in
		if not found and not bool(got.get("held", true)):
			got["foot"] = float(got.get("bare", got["foot"]))
	var by := Vector3(at.x, float(got["foot"]) - float(me["low"]), at.y)
	if got.has("asked"):
		_drop[i] = {"raised": (float(got["foot"]) - float(got["asked"])) * 100.0,
			"low": (float(got["foot"]) - float(got["lowest"])) * 100.0}
	if not at.is_equal_approx(want):
		_slid[i] = at - want
	_move(node, by)
	_shapes[i] = shape_moved(me, by)
	_boxes[i] = _up_to(node.get_parent()) * SetPlaces.box_of(node)
	_solids[i] = {}


## Thing [param j] carried where thing [param s] it stood on went: as far across, turned with it about its place and as far out
## from it as its size grew - upright as it stood, the height left to its rest.
func _carry(j: int, s: int) -> void:
	if _was[s] == null:
		return
	var f0: Transform3D = _was[s]
	var f1 := _frame(_nodes[s])
	if f1.is_equal_approx(f0):
		return
	var turn := f1.basis.orthonormalized() * f0.basis.orthonormalized().inverse()
	var k := f1.basis.get_scale().x / maxf(f0.basis.get_scale().x, 1e-6)
	var me := _frame(_nodes[j])
	_move(_nodes[j], f1.origin + turn * ((me.origin - f0.origin) * k) - me.origin)
	var pb := _up_to(_nodes[j].get_parent()).basis.orthonormalized()
	_nodes[j].basis = pb.inverse() * turn * pb * _nodes[j].basis


## Whether thing [param j] stood on thing [param i], or on what stood on it.
func _rides_on(j: int, i: int) -> bool:
	var cur := j
	var seen := {}
	while cur >= 0 and not seen.has(cur):
		seen[cur] = true
		var s := _support_of(cur)
		if s == i:
			return true
		cur = s
	return false


## Thing [param i] (its shape [param me] where it stands now) moved across by [param off]: where it would rest - `{ok, foot,
## support, over, held, bare}`, `ok` where it may rest there (on a top that holds it, on the ground, or over both in the air, with
## nothing it overlaps rising into it), `foot` the height its lowest point stands at, `over` the top of the highest thing it
## overlaps, `held` whether the top under it holds its foot and `bare` where it would stand on the ground alone.
## [param skip] the things that stood on it; [param info] what it was as stood (`f0`, `a0`, `resting`, `up`, `sup0`, `tall`,
## `top0`).
func _rest_at(i: int, me: Dictionary, off: Vector2, skip: Dictionary, info: Dictionary) -> Dictionary:
	var outline := Geo.moved(me["outline"], off)
	var pts := rest_points(Geo.moved(me["foot"], off))
	var bb := Geo.bounds(outline)
	var top := PackedFloat32Array()
	var by := PackedInt32Array()
	var base := -INF
	for q in pts:
		var g := ground_at(_ground, q)
		top.append(g)
		by.append(-1)
		base = maxf(base, g)
	var resting := bool(info["resting"])
	var up := float(info["up"])
	var reach := (maxf(base, float(info["top0"])) + CLIMB_MOST) if resting \
		else float(info["f0"]) + maxf(up, 0.0) + float(info["tall"])
	var touched: Array[int] = []
	var over := -INF
	for j in _nodes.size():
		if j == i or _skip[j] == 1 or skip.has(j) or not _near(j, bb, 0.0):
			continue
		var sj := _shape(j)
		if not (sj["bb"] as Rect2).intersects(bb) or not Geo.within(outline, sj["outline"], -TOUCH):
			continue
		touched.append(j)
		over = maxf(over, float(sj["high"]))
		var hs := _heights_of(j, pts, reach)
		# (one rising past the reach is no top where its underside is all that is in reach)
		var under := float(sj["low"]) + HOLD if float(sj["high"]) > reach else -INF
		for k in pts.size():
			if hs[k] > top[k] and hs[k] > under:
				top[k] = hs[k]
				by[k] = j
	var y := -INF
	var at := 0
	for k in pts.size():
		if top[k] > y:
			y = top[k]
			at = k
	if is_inf(y):
		# nothing under it at all: it stays as high as it is
		return {"ok": true, "foot": float(info["f0"]) + maxf(up, 0.0), "support": -1, "over": over}
	var sup := by[0] if top[0] >= y - HOLD else by[at]
	var bearing := 0
	for k in pts.size():
		if top[k] >= y - HOLD:
			bearing += 1
	var held := top[0] >= y - HOLD and (bearing * 2 >= pts.size() or sup == int(info["sup0"]))
	# (one over what is under it is lowered no further than onto it, and stops just over a top that cannot hold it)
	var asked := y + float(info["a0"]) + up if resting else float(info["f0"]) + up
	var lowest := y + float(info["a0"]) if resting else (y if held else y + 2.0 * HOLD)
	var foot := maxf(asked, lowest)
	# (where it would stand on the ground alone: what it stands on where it may rest nowhere near and no top holds it)
	var bare := base + float(info["a0"]) + maxf(up, 0.0) if resting else maxf(float(info["f0"]) + up, base)
	var out := {"ok": true, "foot": foot, "support": sup, "over": over, "held": held, "bare": bare, "asked": asked,
		"lowest": lowest}
	if foot <= y + HOLD and not held:
		out["ok"] = false
		return out
	# (the heights it is looked at between: its own, less what bears at its foot and its top - of a thin thing, a share of it)
	var skin := minf(HOLD, float(info["tall"]) * THIN)
	var hi := foot + float(info["tall"]) - skin
	for j in touched:
		if j == sup:
			continue
		var sj := _shape(j)
		if float(sj["high"]) <= foot + skin or float(sj["low"]) >= hi:
			continue
		var solid := _solid_in(j, foot + skin, hi)
		var hit := false
		if solid.size() >= 3:
			hit = Geo.within(outline, solid, -TOUCH)
		else:
			for q in solid:
				hit = hit or Geo.has_point(outline, q)
		if hit:
			out["ok"] = false
			return out
	return out


## What of thing [param j] as it stands now is between heights [param lo] and [param hi], seen from above (convex, x by z; fewer
## than three points where it is a line or a point there): its triangles cut to that height. Kept until it moves.
func _solid_in(j: int, lo: float, hi: float) -> PackedVector2Array:
	var key := Vector2i(roundi(lo * 1000.0), roundi(hi * 1000.0))
	var held: Dictionary = _solids[j]
	if held.has(key):
		return held[key]
	var tris: PackedVector3Array = _shape(j)["tris"]
	var pts := PackedVector2Array()
	for t in range(0, tris.size() - 2, 3):
		var a := tris[t]
		var b := tris[t + 1]
		var c := tris[t + 2]
		if maxf(a.y, maxf(b.y, c.y)) < lo or minf(a.y, minf(b.y, c.y)) > hi:
			continue
		var poly: Array[Vector3] = [a, b, c]
		poly = _cut(_cut(poly, lo, 1.0), hi, -1.0)
		for q in poly:
			pts.append(Vector2(q.x, q.z))
	var out := _hull(pts) if pts.size() >= 3 else pts
	if out.is_empty() and pts.size() >= 3:
		out = pts
	held[key] = out
	return out


## Polygon [param poly] cut to the side of height [param y] that [param way] faces (1: above it, -1: below it).
static func _cut(poly: Array[Vector3], y: float, way: float) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var n := poly.size()
	for k in n:
		var p := poly[k]
		var q := poly[(k + 1) % n]
		var pin := (p.y - y) * way >= 0.0
		var qin := (q.y - y) * way >= 0.0
		if pin:
			out.append(p)
		if pin != qin:
			out.append(p.lerp(q, (y - p.y) / (q.y - p.y)))
	return out


## What thing [param i] rested on as its set stood it: the thing (its index) whose top is under its middle, -1 the ground.
func _support_of(i: int) -> int:
	if _support[i] == -2:
		_stood_under(i)
	return _support[i]


## How high the surface under thing [param i] was as its set stood it ([method _support_of]).
func _top_as_stood(i: int) -> float:
	if _support[i] == -2:
		_stood_under(i)
	return _top0[i]


## What was under thing [param i] as its set stood it - the ground, or the top of a thing whose foot is lower than its own, no
## higher than its own foot: what (its index, -1 the ground) and how high, kept.
func _stood_under(i: int) -> void:
	var s := _stood_of(i)
	var low := float(s["low"])
	var pts := rest_points(s["foot"])
	var top := PackedFloat32Array()
	var by := PackedInt32Array()
	for q in pts:
		top.append(ground_at(_ground, q))
		by.append(-1)
	for j in _nodes.size():
		if j == i or _skip[j] == 1 or not _flat(_boxes0[j]).grow(TOUCH).intersects(s["bb"]):
			continue
		var sj := _stood_of(j)
		if float(sj["low"]) >= low - HOLD * 0.5 or not (sj["bb"] as Rect2).intersects(s["bb"]) \
				or not Geo.within(s["outline"], sj["outline"], -TOUCH):
			continue
		var hs := heights(sj["faces"], pts, low + HOLD)
		for k in pts.size():
			if hs[k] > top[k]:
				top[k] = hs[k]
				by[k] = j
	var y := -INF
	var at := 0
	for k in pts.size():
		if top[k] > y:
			y = top[k]
			at = k
	_support[i] = by[0] if top[0] >= y - HOLD else by[at]
	_top0[i] = y if not is_inf(y) else low


## Whether thing [param i]'s box as it stands now comes within [param by] of [param r] (x by z): what is far is never read.
func _near(i: int, r: Rect2, by: float) -> bool:
	return _flat(_boxes[i]).grow(by + TOUCH).intersects(r)


## Box [param b] seen from above (x by z).
static func _flat(b: AABB) -> Rect2:
	return Rect2(b.position.x, b.position.z, b.size.x, b.size.z)


## [method heights] of thing [param j]'s shape as it stands now over [param pts], no higher than [param most]: only the faces
## over the points' own cells tested ([constant BIN]), binned once while the shape holds.
func _heights_of(j: int, pts: PackedVector2Array, most: float) -> PackedFloat32Array:
	var s := _shape(j)
	if not s.has("bins"):
		s["bins"] = _bins(s["faces"])
	var bins: Dictionary = s["bins"]
	var faces: PackedVector3Array = s["faces"]
	var near := PackedVector3Array()
	var seen := {}
	for q in pts:
		var list: Variant = bins.get(Vector2i(floori(q.x / BIN), floori(q.y / BIN)))
		if list == null:
			continue
		for t: int in list as Array:
			if not seen.has(t):
				seen[t] = true
				near.append(faces[t])
				near.append(faces[t + 1])
				near.append(faces[t + 2])
	return heights(near, pts, most)


## [param faces] (triangles) by the cells ([constant BIN], x by z) each one's box covers: `{Vector2i: [first vertex, ...]}`.
static func _bins(faces: PackedVector3Array) -> Dictionary:
	var out := {}
	for t in range(0, faces.size() - 2, 3):
		var a := faces[t]
		var b := faces[t + 1]
		var c := faces[t + 2]
		var x1 := floori(maxf(a.x, maxf(b.x, c.x)) / BIN)
		var z0 := floori(minf(a.z, minf(b.z, c.z)) / BIN)
		var z1 := floori(maxf(a.z, maxf(b.z, c.z)) / BIN)
		for x in range(floori(minf(a.x, minf(b.x, c.x)) / BIN), x1 + 1):
			for z in range(z0, z1 + 1):
				var k := Vector2i(x, z)
				if not out.has(k):
					out[k] = []
				(out[k] as Array).append(t)
	return out


## Thing [param i]'s shape as it stands now.
func _shape(i: int) -> Dictionary:
	if (_shapes[i] as Dictionary).is_empty():
		_shapes[i] = _stood_of(i)
	return _shapes[i]


## Thing [param i]'s shape as its set stood it.
func _stood_of(i: int) -> Dictionary:
	if (_stood[i] as Dictionary).is_empty():
		_stood[i] = shape_of(_nodes[i], _frame(_nodes[i]))
	return _stood[i]


## Where [param node] stands in the set's space: its own place through every node between it and the set's root.
func _frame(node: Node3D) -> Transform3D:
	return _up_to(node.get_parent()) * node.transform


## [param node] moved by [param by] in the set's space.
func _move(node: Node3D, by: Vector3) -> void:
	node.position += _up_to(node.get_parent()).basis.inverse() * by


## Where [param n] stands in the set's space ([member _root] none).
func _up_to(n: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	while n != null and n != _root and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


# --- helpers ---------------------------------------------------------------------------------------------------------------

## Triangle [param a] [param b] [param c] added to [param out] where it lies flatter than [constant FLAT].
static func _flat_into(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3) -> void:
	var nrm := (b - a).cross(c - a)
	var len := nrm.length()
	if len < 1e-12 or absf(nrm.y) / len < FLAT:
		return
	out.append(a)
	out.append(b)
	out.append(c)


## Whether [param mi] is a liquid's surface ([Props]' kind 13): never one a thing rests on.
static func _liquid(mi: MeshInstance3D) -> bool:
	var mat := mi.material_override as ShaderMaterial
	var kd: Variant = mat.get_shader_parameter("kind") if mat != null else null
	return kd != null and int(kd) == 13


## Whether [param n] is shown as far up as [param top].
static func _shown_under(n: Node, top: Node) -> bool:
	var at: Node = n
	while at != null and at != top:
		if at is Node3D and not (at as Node3D).visible:
			return false
		at = at.get_parent()
	return true


## The convex outline of [param pts] (none for fewer than three).
static func _hull(pts: PackedVector2Array) -> PackedVector2Array:
	if pts.size() < 3:
		return PackedVector2Array()
	var h := Geometry2D.convex_hull(pts)
	if h.size() > 1 and h[0].is_equal_approx(h[h.size() - 1]):
		h.remove_at(h.size() - 1)
	return h
