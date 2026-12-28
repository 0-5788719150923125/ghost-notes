extends RefCounted
class_name WaysDrawn

## WaysDrawn - what is drawn of a place's ways, its streets and its great roads as one: each where it can be gone along, whole,
## and the squares where they meet ([Squares]).
##
## A street is not drawn under water no bridge goes over, up what no street climbs, nor on mountains of a mesh of their own; what
## is left of it goes back to the last way it met. A road under a hill ([Grades]) is not drawn over it.
##
## Pure, for a worker. Test: tests/world/ways_drawn_unit.gd.

## How far apart a way is looked at (cm), and the steepest ground it is drawn on (its rise over its run).
const PACE := 4.0
const STEEP := 0.6

var ways: Array[PackedVector2Array] = []
var wide := PackedFloat32Array()
var places: Array[Squares.Place] = []
## Whether a straight street or a course is among them: those go on past the middle of the world.
var past := false


## What is drawn of the streets [param placed] cut and of the roads along [param courses], within [param most] cm of the middle:
## each lane [param width] wide (0: as it was cut), the straight streets of a grid [param streets] times as wide as they were cut
## (0: none of them).
static func of(placed: Array[Distribution.Placed], courses: Array[Courses.Line], land: Landform, width: float, streets: float,
		bores: Array[PackedVector3Array], most: float) -> WaysDrawn:
	var out := WaysDrawn.new()
	var bridges := Grades.Carried.new(Distribution.spans_of(placed))
	var under := Grades.Carried.new(PackedVector3Array(), bores)
	var bounds := Rect2(-most, -most, most * 2.0, most * 2.0)
	var cut := {}                # each end made here
	var larger := -1.0
	for p in placed:
		if p.streets.is_empty() or not p.winding and streets <= 0.0:
			continue
		larger = maxf(larger, p.squares)
		out.past = out.past or not p.winding
		var k := 0
		for way in Layouts.chains(p.streets):
			var cut_wide := maxf(p.street_wide[k] if k < p.street_wide.size() else p.street_width, 0.5)
			var w := cut_wide * streets if not p.winding else (width if width > 0.0 else cut_wide)
			k += way.size() - 1
			out._take(_fine(way), w, land, bridges, under, bounds, cut)
	var laid := Squares.Net.new(out.ways, out.wide)
	for c in courses:
		if float(c.spec.get("road", 0.0)) <= 0.0:
			continue
		out.past = true
		for way in c.within(-1.0, most, PACE):
			for part in _not_laid(way, laid):
				out._take(part, float(c.spec["road"]), land, bridges, under, bounds, {})
	if out.ways.is_empty():
		return out
	var net := Squares.Net.new(out.ways, out.wide)
	if not cut.is_empty():
		var never := func(_p: Vector2) -> bool: return false
		var left := Squares.mended(net, 0.0, never, func(end: Vector2, _dir: Vector2) -> bool: return not cut.has(end))
		out.ways = left["ways"]
		out.wide = left["wide"]
		net = Squares.Net.new(out.ways, out.wide)
	out.places = Squares.of(net, larger if larger >= 0.0 else 1.0)
	return out


## How far a road runs on a street before they are one (points of it).
const SAME := 5

# The stretches of road [param way] that are none of the streets of [param laid]: a city grown on a road has it among its own.
static func _not_laid(way: PackedVector2Array, laid: Squares.Net) -> Array[PackedVector2Array]:
	var on := PackedByteArray()
	for p in way:
		var got := laid.nearest(p, -1, 0.0)
		on.append(1 if not got.is_empty() and (got[2] as Vector2).distance_to(p) < 1.0 else 0)
	var out: Array[PackedVector2Array] = []
	var cur := PackedVector2Array()
	var i := 0
	while i < way.size():
		var j := i
		while j < way.size() and on[j] == 1:
			j += 1
		if j - i >= SAME:
			if cur.size() >= 2:
				out.append(cur)
			cur = PackedVector2Array()
			i = j
			continue
		for k in range(i, mini(maxi(j, i + 1), way.size())):
			cur.append(way[k])
		i = maxi(j, i + 1)
	if cur.size() >= 2:
		out.append(cur)
	return out


## [param way] with the points it is straight without left out, none farther than [param most] cm from the next.
static func plain(way: PackedVector2Array, most := 12.0) -> PackedVector2Array:
	var out := PackedVector2Array([way[0]])
	var from := 0
	for k in range(2, way.size()):
		var bent := way[from].distance_to(way[k]) > most
		for m in range(from + 1, k):
			bent = bent or Geometry2D.get_closest_point_to_segment(way[m], way[from], way[k]).distance_to(way[m]) > 0.06
		if bent:
			out.append(way[k - 1])
			from = k - 1
	out.append(way[way.size() - 1])
	return out


static func _fine(way: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array([way[0]])
	for k in way.size() - 1:
		var n := maxi(1, roundi(way[k].distance_to(way[k + 1]) / PACE))
		for i in n:
			out.append(way[k].lerp(way[k + 1], float(i + 1) / float(n)))
	return out


func _take(way: PackedVector2Array, w: float, land: Landform, bridges: Grades.Carried, under: Grades.Carried, bounds: Rect2,
		cut: Dictionary) -> void:
	var cur := PackedVector2Array()
	for k in way.size():
		var p := way[k]
		var dir := (way[mini(k + 1, way.size() - 1)] - way[maxi(k - 1, 0)]).normalized()
		if bounds.has_point(p) and _goes(p, dir, land, bridges, under):
			if cur.is_empty() and k > 0 and bounds.has_point(way[k - 1]):
				cut[p] = true
			cur.append(p)
			continue
		if not cur.is_empty() and bounds.has_point(p):
			cut[cur[cur.size() - 1]] = true
		_keep(cur, w)
		cur = PackedVector2Array()
	_keep(cur, w)


func _keep(way: PackedVector2Array, w: float) -> void:
	if way.size() >= 2:
		ways.append(way)
		wide.append(w)


static func _goes(p: Vector2, dir: Vector2, land: Landform, bridges: Grades.Carried, under: Grades.Carried) -> bool:
	if not is_nan(under.level(p, dir)):
		return under.mouth(p, PACE)
	if land == null:
		return true
	# (over a bridge whole, up the banks it goes over too)
	if not is_nan(bridges.level(p, dir)):
		return true
	if land.wet_at(p.x, p.y) > -Bridging.DRY:
		return false
	if land.ranges != null and land.ranges.at(p.x, p.y) * land.own_at(p.x, p.y) > 1.0:
		return false
	return land.slope_at(p.x, p.y) < STEEP
