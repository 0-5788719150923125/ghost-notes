extends "res://tests/unit_ok_case.gd"

## Where a distribution's things go (src/geometry/layouts.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=layouts_unit`)
##
## - blocks: lots fill the city between its streets, no lot on an avenue, every lot's edge as far as its nearest street, the
##   streets handed for `along`. Control: a lot moved onto an avenue is seen there.
## - scatter: no two points nearer than the spacing, and the region filled.
## - a hole has no point in it. Control: the same layout without the hole has points there.
## - spiral: no point in the open ground between arms; rings: every point in a ring, clear of the roads.
## - along: points at the step along a line, facing along it.
## - the same numbers and seed make the same points, another seed others.


func _init() -> void:
	_blocks()
	_scatter()
	_holes()
	_spiral_rings()
	_along()
	_same()
	print("layouts_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


const CITY := {"use": "blocks", "size": [200.0, 150.0], "block": [12.0, 20.0], "street": 1.6, "lots": [2.0, 4.0],
	"avenues": 2}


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


func _same() -> void:
	var a := Layouts.points(CITY, 11)
	var b := Layouts.points(CITY, 11)
	var c := Layouts.points(CITY, 12)
	_ok(a.at == b.at and a.lot == b.lot, "the same seed makes the same lots")
	_ok(a.at != c.at, "another seed, other lots")
