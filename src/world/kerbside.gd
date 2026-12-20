extends RefCounted
class_name Kerbside

## Kerbside - how high the paved roads of a world ([RoadStrips]) lie where things stand on them and beside them: a road is level
## across and as high as the highest land under it, so what stands by the land alone is sunk in its paving.
##
## A DOOR OPENS ON ITS PAVEMENT ([method before]): what has one ([method door_of]) and faces a road no farther than [constant
## REACH] past its pavement stands with its sill at the paving's height there, whatever the land under it does and however deep
## its law lets it into the ground; a paved way leads to one set back ([member Distribution.Placed.doorways], laid by
## [RoadStrips]). What has no door and stands on the paving stands on top of it ([method over]).
##
## The roads are those along the courses, along the streets grown before the land was cut to them, and along the row's own: what
## every stage of a city can read alike ([CityStages]).
##
## Pure, for a worker. Test: tests/world/kerbside_unit.gd.

## The key of a variant's door among the boxes a row is worked from ([method Distribution.placed_of]).
const DOOR := "door:"
## How far past its pavement a road is a door's own (cm), and how squarely the door must face it.
const REACH := 3.0
const FACING := 0.3
## How far a sill stands over what it opens on (cm).
const SILL := 0.02
## A door set back less than this needs no way of its own (cm): its footing covers that.
const SET_BACK := 0.12
## How near the front of its thing a door is to be its front door, a share of the thing's depth.
const FRONT := 0.35
## The squares roads are found by (cm): a road's points stand closer than this.
const CELL := 6.0

var _land: Landform = null
var _roads: Array[RoadStrips.Road] = []
var _pave := 0.0
var _kerb := 0.0
var _near := Layouts.Buckets.new(CELL)
var _piece := PackedVector2Array()         # each piece of road: its road, which of its line's
var _bores: Grades.Carried = null
var _wide := 0.0


## What a door opens on: how high the paving is there (cm), the place on its edge nearest the door and how far off that is (0 or
## less, the door is on it).
class Met:
	var level := 0.0
	var edge := Vector2.ZERO
	var gap := 0.0


## The roads [param paved] (a file's `roads`) lays on [param land] along [param courses], the streets [param grown] holds
## ([method RoadStrips.graded]) and those of [param own]. Null where there are none.
static func of(paved: Variant, grown: Dictionary, own: Distribution.Placed, courses: Array[Courses.Line], land: Landform,
		bores: Array[PackedVector3Array]) -> Kerbside:
	if not paved is Dictionary or land == null or land.strip or not Schema.problems(paved, RoadStrips.SCHEMA, "roads").is_empty():
		return null
	var spec: Dictionary = Schema.filled(paved, RoadStrips.SCHEMA)
	var cut: Array[Distribution.Placed] = []
	for key: String in grown:
		cut.append(RoadStrips.streets_of(key, grown[key]))
	if not grown.has(own.key) and not own.streets.is_empty():
		cut.append(own)
	var out := Kerbside.new()
	out._land = land
	out._pave = float(spec["pavement"])
	out._kerb = float(spec["kerb"]) if out._pave > 0.0 else 0.0
	out._roads = RoadStrips.roads_of(spec, cut, courses)
	out._bores = Grades.Carried.new(PackedVector3Array(), bores)
	for i in out._roads.size():
		var line := out._roads[i].line
		out._wide = maxf(out._wide, out._roads[i].wide)
		for k in line.size() - 1:
			# (put by places no farther apart than a square, so that the ring about a place never misses it)
			var n := ceili(line[k].distance_to(line[k + 1]) / CELL)
			for m in maxi(n, 1):
				out._near.put(line[k].lerp(line[k + 1], (m + 0.5) / float(maxi(n, 1))), out._piece.size())
			out._piece.append(Vector2(i, k))
	return out if not out._roads.is_empty() else null


## The door of a thing built in box [param box] of meshes [param meshes] ([method InstancedProps.meshes_of]): `(middle, sill,
## wide, deep)`, its middle's place across, its sill's height, how wide it is and how far in from the front, shares of the box.
## [code]Vector4.ZERO[/code] for one with none at its front.
static func door_of(box: AABB, meshes: Array[Dictionary]) -> Vector4:
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return Vector4.ZERO
	var found := false
	var all := AABB()
	for m in meshes:
		if ColorSets.part_for(String(m["name"]), {"door": ""}).is_empty():
			continue
		var one := (m["xform"] as Transform3D) * (m["mesh"] as Mesh).get_aabb()
		if (box.end.z - one.end.z) / box.size.z > FRONT or (one.position.y - box.position.y) / box.size.y > 0.25:
			continue
		# (of several, the lowest; two leaves of one door are one)
		if found and one.position.y > all.position.y + 0.1 * one.size.y:
			continue
		all = all.merge(one) if found and one.position.y > all.position.y - 0.1 * one.size.y else one
		found = true
	if not found:
		return Vector4.ZERO
	return Vector4((all.get_center().x - box.get_center().x) / box.size.x,
		maxf((all.position.y - box.position.y) / box.size.y, 0.0),
		all.size.x / box.size.x, maxf((box.end.z - all.end.z) / box.size.z, 0.0))


## Where the middle of door [param door] is of a thing [param size] (cm) at [param at], turned [param yaw] degrees, [param
## along] doors to its right.
static func place(door: Vector4, at: Vector2, size: Vector3, yaw: float, along := 0.0) -> Vector2:
	return at + Vector2((door.x + door.z * along) * size.x, (0.5 - door.w) * size.z).rotated(deg_to_rad(-yaw))


## The road a door at [param p], [param wide] cm wide and facing [param yaw] degrees, opens on: null for none.
func before(p: Vector2, wide: float, yaw: float) -> Met:
	var out := Vector2(0.0, 1.0).rotated(deg_to_rad(-yaw))
	var best := _nearest(p, _pave + REACH, out)
	if best.is_empty():
		return null
	var met := Met.new()
	met.gap = best["off"] - _pave
	met.edge = p + (best["at"] as Vector2 - p).normalized() * maxf(met.gap, 0.0)
	# (the road climbs along the door: clear of it at its higher side)
	var across := Vector2(out.y, -out.x) * wide * 0.5
	met.level = -INF
	for q: Vector2 in [p - across, p, p + across]:
		var here := _nearest(q, _pave + REACH + wide, out)
		if not here.is_empty():
			met.level = maxf(met.level, _level(here) + _kerb)
	return met


## How high the paving is at [param p] (cm), the road's or its pavement's; NAN where there is none. [param room] is how wide what
## stands there is: what is as wide as the road stands over it, not on it.
func over(p: Vector2, room: float) -> float:
	var best := _nearest(p, _pave, Vector2.ZERO)
	if best.is_empty() or room >= float(best["wide"]):
		return NAN
	return _level(best) + (_kerb if float(best["off"]) > 0.0 else 0.0)


## How high its pavements stand over its roads (cm).
func kerb() -> float:
	return _kerb


# The road whose edge is nearest [param p], within [param most] cm of it and (where [param facing] is a way) the way that faces:
# `{off, at, road, k, f, wide}`, how far past its edge, the place on its middle and where along it that is. {} for none.
func _nearest(p: Vector2, most: float, facing: Vector2) -> Dictionary:
	var out := {}
	var best := most
	for r in ceili((_wide * 0.5 + most) / CELL) + 1:
		for cell in _near.ring(p, r):
			for e: Array in cell:
				var piece := _piece[int(e[1])]
				var road := _roads[int(piece.x)]
				var a := road.line[int(piece.y)]
				var b := road.line[int(piece.y) + 1]
				var q := Geometry2D.get_closest_point_to_segment(p, a, b)
				var far := q.distance_to(p)
				if far - road.wide * 0.5 >= best or facing != Vector2.ZERO and (q - p).dot(facing) < far * FACING:
					continue
				var dir := (b - a).normalized()
				if _land.wet_at(q.x, q.y) > -0.4 or not is_nan(_bores.level(q, dir)):
					continue
				best = far - road.wide * 0.5
				out = {"off": best, "at": q, "road": road, "k": int(piece.y), "f": a.distance_to(q)
					/ maxf(a.distance_to(b), 0.001),
					"wide": road.wide}
	return out


# The carriageway's height at a place [method _nearest] found: between the two ends of its piece, as it is drawn.
func _level(on: Dictionary) -> float:
	var road: RoadStrips.Road = on["road"]
	var half := road.wide * 0.5 + _pave
	var k: int = on["k"]
	return lerpf(Grades.bench(_land, road.line[k], half), Grades.bench(_land, road.line[k + 1], half), float(on["f"])) \
		+ RoadStrips.OVER
