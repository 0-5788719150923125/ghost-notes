extends "res://tests/unit_ok_case.gd"

## Where a distribution's things go (src/geometry/layouts.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=layouts_unit`)
##
## - blocks: lots fill the city between its streets, no lot on an avenue, every lot's edge as far as its nearest street, the
##   streets handed for `along`. Control: a lot moved onto an avenue is seen there.
## - places: a thing at each place written, in order, and none where none is.
## - scatter: no two points nearer than the spacing, and the region filled.
## - a hole has no point in it. Control: the same layout without the hole has points there.
## - spiral: no point in the open ground between arms; rings: every point in a ring, clear of the roads.
## - along: points at the step along a line, facing along it; in bunches, the line lies bare between them, no two gaps alike, and
##   each point knows its bunch. Control: without them no gap is wider than the step.
## - lanes: a place's streets wind, its plots stand clear of them and of one another and face them, and it lies where `at` says.
## - fields: the points of one line share its number, and stand on the borders of the land's own parcels ([Tiles]).
## - the same numbers and seed make the same points, another seed others.


func _init() -> void:
	_blocks()
	_places()
	_scatter()
	_holes()
	_spiral_rings()
	_along()
	_lanes()
	_fields()
	_same()
	_junctions()
	print("layouts_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


const CITY := {"use": "blocks", "size": [200.0, 150.0], "block": [12.0, 20.0], "street": 1.6, "lots": [2.0, 4.0],
	"avenues": 2}


func _lanes() -> void:
	var spec := {"use": "lanes", "size": [160.0, 140.0], "lanes": 4, "branches": 2, "wander": 0.6, "width": 2.0,
		"plot": [7.0, 8.0],
		"green": 10.0}
	var p := Layouts.points(spec, 11)
	_ok(p.winding and p.count() > 40, "lanes wind, with plots along them (%d)" % p.count())
	var on := 0
	var close := 0
	var away := 0
	for i in p.count():
		var near := INF
		var toward := Vector2.ZERO
		for k in p.streets.size() / 2:
			var q := Geometry2D.get_closest_point_to_segment(p.at[i], p.streets[k * 2], p.streets[k * 2 + 1])
			if q.distance_to(p.at[i]) < near:
				near = q.distance_to(p.at[i])
				toward = (q - p.at[i]).normalized()
		on += 1 if near < 1.0 + 3.0 else 0
		var faces := Vector2(0.0, 1.0).rotated(-deg_to_rad(p.yaw[i]))
		away += 1 if absf(faces.dot(toward)) < 0.6 else 0
		for j in i:
			close += 1 if p.at[i].distance_to(p.at[j]) < 5.0 else 0
	_ok(on == 0 and close == 0, "no plot on a lane or on another (%d, %d)" % [on, close])
	_ok(away <= p.count() / 10, "...each square on to its lane (%d of %d not)" % [away, p.count()])
	var moved := spec.duplicate()
	moved["at"] = [300.0, -50.0]
	var q := Layouts.points(moved, 11)
	var strays := 0
	for i in q.count():
		strays += 0 if q.at[i].distance_to(Vector2(300.0, -50.0)) < 130.0 else 1
	_ok(q.count() > 40 and strays == 0, "a place lies where it is put (%d strays)" % strays)


func _fields() -> void:
	var p := Layouts.points({"use": "fields", "field": 60.0, "spacing": 3.0}, 11, Vector2i(0, 1))
	var lines := {}
	for v in p.named("line"):
		lines[v] = true
	_ok(p.count() > 1000 and lines.size() > 30 and lines.size() < p.count() / 5,
		"points along a patchwork's lines (%d points, %d lines)" % [p.count(), lines.size()])
	var again := Layouts.points({"use": "fields", "field": 60.0, "spacing": 3.0}, 11, Vector2i(0, 2))
	var held := {}
	for at in again.at:
		held[at.snapped(Vector2(0.01, 0.01))] = true
	var gone := 0
	for at in p.at:
		gone += 0 if held.has(at.snapped(Vector2(0.01, 0.01))) else 1
	_ok(gone <= p.count() / 50, "a wider land's patchwork goes on from the smaller one's (%d of %d moved)" % [gone, p.count()])


func _blocks() -> void:
	var p := Layouts.points(CITY, 7)
	_ok(p.count() > 300, "blocks make lots (%d)" % p.count())
	var inside := true
	var sized := true
	for i in p.count():
		inside = inside and absf(p.at[i].x) <= 100.0 and absf(p.at[i].y) <= 75.0
		sized = sized and p.lot[i].x > 0.0 and p.lot[i].y > 0.0
	_ok(inside, "every lot inside the city")
	_ok(sized, "every lot has its size")
	_ok(p.streets.size() >= 4 and p.streets.size() % 2 == 0, "streets handed as pairs (%d ends)" % p.streets.size())
	# the avenues are the last two lines of the streets: no lot's middle within half an avenue of them
	var n := p.streets.size()
	var a0 := p.streets[n - 2]
	var a1 := p.streets[n - 1]
	var nearest := INF
	for i in p.count():
		nearest = minf(nearest, Layouts._to_line(p.at[i], a0, a1))
	_ok(nearest > 1.6, "no lot stands on an avenue (nearest %.2f cm)" % nearest)
	var moved := p.at[0].lerp(a0.lerp(a1, 0.5), 1.0)
	_ok(Layouts._to_line(moved, a0, a1) < 0.01, "control: a lot moved onto an avenue is seen there")
	var edges := p.named("edge")
	var low := INF
	for e in edges:
		low = minf(low, e)
	_ok(low >= 0.0 and low < 10.0, "a lot's edge is its distance to a street (least %.2f cm)" % low)
	var corners := 0
	for c in p.named("corner"):
		corners += 1 if c > 0.5 else 0
	_ok(corners > 10 and corners < p.count(), "some lots are at corners (%d)" % corners)


func _places() -> void:
	var p := Layouts.points({"use": "places", "at": [[12.0, -4.0], [0.0, 30.0]]}, 3)
	_ok(p.count() == 2 and p.at[0] == Vector2(12.0, -4.0) and p.at[1] == Vector2(0.0, 30.0), "a thing at each place written")
	_ok(Layouts.points({"use": "places", "at": []}, 3).count() == 0, "CONTROL: none where none is")


func _scatter() -> void:
	var p := Layouts.points({"use": "scatter", "size": [60.0, 40.0], "spacing": 2.0}, 3)
	var nearest := INF
	for i in p.count():
		for j in range(i + 1, p.count()):
			nearest = minf(nearest, p.at[i].distance_to(p.at[j]))
	_ok(nearest >= 2.0 - 0.001, "no two scattered points nearer than the spacing (%.3f)" % nearest)
	# filled: a square of the spacing's size anywhere has few empty spots - here, about the right count
	var area := 60.0 * 40.0
	var expected := area / (2.0 * 2.0 * 1.6)
	_ok(p.count() > expected * 0.6 and p.count() < expected * 1.6, "the region filled (%d points, about %d)" % [p.count(),
		int(expected)])


func _holes() -> void:
	var hole := {"shape": "disc", "at": [10.0, 0.0], "size": [30.0, 30.0]}
	var with := Layouts.points({"use": "scatter", "size": [80.0, 60.0], "spacing": 1.5, "holes": [hole]}, 4)
	var without := Layouts.points({"use": "scatter", "size": [80.0, 60.0], "spacing": 1.5}, 4)
	var in_with := 0
	var in_without := 0
	for q in with.at:
		in_with += 1 if Layouts.in_region(q, hole) else 0
	for q in without.at:
		in_without += 1 if Layouts.in_region(q, hole) else 0
	_ok(in_with == 0, "a hole has no point in it")
	_ok(in_without > 50, "control: without the hole, points stand there (%d)" % in_without)


func _spiral_rings() -> void:
	var s := Layouts.points({"use": "spiral", "radius": 80.0, "inner": 10.0, "arms": 3, "turns": 0.6, "width": 0.4,
		"spacing": 1.5}, 5)
	_ok(s.count() > 200, "a spiral has points (%d)" % s.count())
	var open_hit := 0
	for q in s.at:
		var r := q.length()
		var out_f := (r - 10.0) / 70.0
		var ang := fposmod(atan2(q.y, q.x) / TAU - out_f * 0.6, 1.0) * 3.0
		open_hit += 1 if absf(ang - floorf(ang) - 0.5) > 0.2 + 0.001 else 0
	_ok(open_hit == 0, "no point in the open ground between arms")
	var arms := {}
	for a in s.named("arm"):
		arms[snappedf(a, 0.01)] = true
	_ok(arms.size() == 3, "every arm has points (%d)" % arms.size())
	var r := Layouts.points({"use": "rings", "radius": 60.0, "inner": 10.0, "rings": 4, "road": 2.0, "spacing": 3.0}, 5)
	var band := 50.0 / 4.0
	var off := 0.0
	for q in r.at:
		var k := (q.length() - 10.0) / band
		off = maxf(off, absf(k - floorf(k) - 0.5))
	_ok(off < 0.01, "every ring's lots stand at its middle (worst %.3f of a band)" % off)


func _along() -> void:
	var p := Layouts.points({"use": "along", "points": [[0.0, 0.0], [20.0, 0.0]], "spacing": 2.0}, 1)
	_ok(p.count() == 11, "a 20 cm line at 2 cm has 11 points (%d)" % p.count())
	_ok(p.count() > 0 and absf(p.yaw[0] - 90.0) < 0.01, "each faces along its line (%.1f°)" % (p.yaw[0] if p.count() > 0
		else -1.0))
	var both := Layouts.points({"use": "along", "points": [[0.0, 0.0], [20.0, 0.0]], "spacing": 2.0, "side": 1.0}, 1)
	_ok(both.count() == 22, "with a side, two rows")
	var line := {"use": "along", "points": [[0.0, 0.0], [400.0, 0.0]], "spacing": 2.0, "side": 1.0}
	var whole := Layouts.points(line, 1)
	line.merge({"gaps": 0.6, "stray": [0.5, 3.0]})
	var loose := Layouts.points(line, 1)
	var share := float(loose.count()) / float(whole.count())
	_ok(share > 0.28 and share < 0.52, "a line's gaps leave some of it out (%.2f left)" % share)
	var least := INF
	var most := 0.0
	for q in loose.at:
		least = minf(least, absf(q.y))
		most = maxf(most, absf(q.y))
	_ok(least > 0.99 and most > 2.5 and most < 4.01, "what strays stands away from the line, never on it (%.2f to %.2f)"
		% [least, most])
	_ok(whole.at.size() > 0 and absf(absf(whole.at[0].y) - 1.0) < 0.001, "CONTROL: without them each stands in its place")

	_bunches()


func _bunches() -> void:
	var line := {"use": "along", "points": [[0.0, 0.0], [1500.0, 0.0], [3000.0, 900.0]], "spacing": 4.0}
	var bare := func(p: Layouts.Points) -> PackedFloat32Array:
		var out := PackedFloat32Array()
		for i in range(1, p.count()):
			var far := p.at[i].distance_to(p.at[i - 1])
			if far > 20.0:
				out.append(far)
		return out
	var even := Layouts.points(line, 1)
	_ok((bare.call(even) as PackedFloat32Array).is_empty(), "CONTROL: without bunches nothing lies bare")
	line["bunches"] = [200.0, 60.0]
	var some := Layouts.points(line, 1)
	var gaps: PackedFloat32Array = bare.call(some)
	gaps.sort()
	var share := float(some.count()) / float(even.count())
	_ok(gaps.size() >= 6 and gaps[-1] > gaps[0] * 1.6 and share > 0.1 and share < 0.4,
		"bunches leave the line bare between them, unevenly (%d gaps of %.0f to %.0f, %.2f left)"
		% [gaps.size(), gaps[0] if gaps.size() > 0 else 0.0, gaps[-1] if gaps.size() > 0 else 0.0, share])
	var own := some.named("bunch")
	var split := 0
	for i in range(1, some.count()):
		split += 1 if (own[i] != own[i - 1]) != (some.at[i].distance_to(some.at[i - 1]) > 20.0) else 0
	_ok(split == 0, "all of one bunch have its number, and no other's (%d astray)" % split)
	_ok(Layouts.points(line, 1).at == some.at and Layouts.points(line, 2).at != some.at, "by the seed")
	line["side"] = 5.0
	var both := Layouts.points(line, 1)
	var left := {}
	var right := {}
	for i in both.count():
		(left if both.yaw[i] > 90.0 else right)[both.named("bunch")[i]] = true
	_ok(left.size() > 2 and right.size() > 2 and left.keys().all(func(k: float) -> bool: return not right.has(k)),
		"each side of a line has its own")


func _same() -> void:
	var a := Layouts.points(CITY, 11)
	var b := Layouts.points(CITY, 11)
	var c := Layouts.points(CITY, 12)
	_ok(a.at == b.at and a.lot == b.lot, "the same seed makes the same lots")
	_ok(a.at != c.at, "another seed, other lots")


# A grid's streets cut where they meet: every junction ends a stretch, and pieces laid `between` meet there. The control, laid
# on the streets uncut, has a piece across the junction.
func _junctions() -> void:
	var lines := PackedVector2Array([Vector2(0, 0), Vector2(100, 0), Vector2(30, -50), Vector2(30, 50), Vector2(70, 0),
		Vector2(70, 40)])
	var cut := Layouts.cut_at_crossings(lines)
	var ends := {}
	for e in cut:
		ends[e.snappedf(0.01)] = true
	_ok(cut.size() == 12 and ends.has(Vector2(30, 0)) and ends.has(Vector2(70, 0)),
		"streets cut at a crossing and a T (%d ends)" % cut.size())
	var lay := {"spacing": 7.0, "at": "between"}
	var whole := Layouts.Points.new()
	whole.tying = true
	Layouts.along_winding(cut, lay, whole)
	var plain := Layouts.Points.new()
	Layouts.along_winding(lines, lay, plain)
	_ok(not _straddles(whole, Vector2(30, 0)) and _straddles(plain, Vector2(30, 0)),
		"no piece runs across a junction, as one does on the streets uncut")
	_ok(whole.link.size() == whole.count() and whole.link[0] != whole.link[whole.count() - 1],
		"each point knows its stretch")


func _straddles(p: Layouts.Points, at: Vector2) -> bool:
	for i in p.count():
		var half := float(p.named("step")[i]) * 0.5
		var yaw := deg_to_rad(p.yaw[i])
		var dir := Vector2(sin(yaw), cos(yaw))
		var off := at - p.at[i]
		if absf(off.dot(dir)) < half - 0.01 and absf(off.cross(dir)) < 0.01:
			return true
	return false
