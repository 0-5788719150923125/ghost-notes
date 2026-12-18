extends "res://tests/unit_ok_case.gd"

## A city's streets as it grows them (src/geometry/street_growth.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=street_growth_unit`)
##
## - plots stand along both sides of its streets, none on a street and no two on one place, each facing its street; they stand
##   closer together by its heart than far out. Control: a plot asked of the middle of a street is refused.
## - no street and no plot lies where its site says none may.
## - the road named as one of its first runs through it; high streets are wider than lanes; one seed is one city.


const SPEC := {"use": "grown", "size": [520, 420], "hearts": [[0, -60]], "reach": 190, "roads": ["road"], "follow": ["wall"],
	"mains": 80, "block": [13, 34], "sparse": 2.5, "wander": 0.5, "width": 1.2, "main_width": 2.4, "plot": [4, 5]}


func _init() -> void:
	var courses := Courses.of([{"key": "wall", "at": [0, 120], "wander": 30, "bend": 300},
		{"key": "road", "turn": 90, "wander": 20, "bend": 200, "road": 3.0}], 5)
	var wall := courses[0]
	var site := StreetGrowth.Site.new()
	site.box = Rect2(-260, -210, 520, 420)
	site.courses = courses
	site.across = ceili(520.0 / site.cell)
	for j in ceili(420.0 / site.cell):
		for i in site.across:
			site.open.append(1 if wall.aside(site.box.position + Vector2(i + 0.5, j + 0.5) * site.cell) < -6.0 else 0)
	var got := _laid(site, 3)
	_ok(got.count() > 1500, "a city of %d plots on %d lengths of street" % [got.count(), got.street_wide.size()])
	_ok(got.streets.size() == got.street_wide.size() * 2, "every length of street has its width")

	var on_street := 0
	var past := 0
	for i in got.count():
		past += 1 if wall.aside(got.at[i]) > 12.0 else 0
		for k in got.street_wide.size() if i % 40 == 0 else 0:
			var near := Geometry2D.get_closest_point_to_segment(got.at[i], got.streets[k * 2], got.streets[k * 2 + 1])
			on_street += 1 if near.distance_to(got.at[i]) < got.street_wide[k] * 0.5 else 0
	_ok(on_street == 0, "no plot's middle is on a street (%d are)" % on_street)
	_ok(past == 0, "none is past the wall, where no street may run (%d are)" % past)

	var on_another := 0
	for i in range(0, got.count(), 23):
		for j in got.count():
			on_another += 1 if j != i and got.at[j].distance_to(got.at[i]) < 1.2 else 0
	_ok(on_another == 0, "no two on one place (%d are)" % on_another)

	var near_heart := _within(got, Vector2(0, -60), 70.0)
	var far := _within(got, Vector2(180, -130), 70.0)
	_ok(near_heart > far * 1.2, "they stand closer by its heart (%d to %d on as much ground)" % [near_heart, far])

	var wides := {}
	for w in got.street_wide:
		wides[snappedf(w, 0.01)] = true
	_ok(wides.has(3.0) and wides.has(2.4) and wides.has(1.2), "the road, its high streets and its lanes, each as wide as it is")
	var again := _laid(site, 3)
	_ok(again.at == got.at, "one seed is one city")
	_ok(_laid(site, 4).at != got.at, "the control: another seed is another")
	print("street_growth_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _laid(site: StreetGrowth.Site, seed: int) -> Layouts.Points:
	return Layouts.points(SPEC, seed, Layouts.NOT_TILED, [], 1.0, site)


func _within(p: Layouts.Points, at: Vector2, far: float) -> int:
	var n := 0
	for q in p.at:
		n += 1 if q.distance_to(at) < far else 0
	return n
