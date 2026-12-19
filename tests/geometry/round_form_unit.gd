extends "res://tests/unit_ok_case.gd"

## round_form_unit - a round thing a world is built on or in ([RoundForm]):
##
## - a place on its face is as far from its middle as it is thick there, on the side asked: straight down for 0 on one that lies,
##   the viewer's side on one that stands;
## - its face is the outside of a solid one and the inside of a hollow one (control: the other way);
## - a hollow's floor is level as far as it is filled, and round without one (control);
## - a hollow let into a solid one opens its skin where it comes out, and nowhere else;
## - a root round a ball lies on it and never in it (control: not wrapped, it goes through);
## - a ledge winds round it at one width, its things standing upright with their backs to the wall; a ledge of rings is level;
## - what is laid on it is inside its Along and Around, none nearer than its spacing, none in an opening, the same for a seed;
## - what is wrong with one as written is said.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=round_form_unit`)


func _init() -> void:
	var cave := _one({"key": "cave", "through": [[0, 0, 0], [300, 0, 0]], "radius": 50, "hollow": true, "rough": 0.0,
		"floor": 0.5})
	_ok(cave.on(0.5, 180.0).is_equal_approx(Vector3(150, 50, 0)) and absf(cave.on(0.5, 0.0).y + 25.0) < 0.1,
		"one that lies counts from straight down: its ceiling over the middle, its floor filled (%s)" % cave.on(0.5, 0.0))
	_ok(absf(cave.on(0.5, 30.0).y - cave.on(0.5, 0.0).y) < 0.1, "its floor is level")
	var bare := _one({"key": "cave", "through": [[0, 0, 0], [300, 0, 0]], "radius": 50, "hollow": true, "rough": 0.0})
	_ok(absf(bare.on(0.5, 30.0).y - bare.on(0.5, 0.0).y) > 5.0, "CONTROL: with none filled it is round")
	_ok(cave.faces(0.5, 0.0).y > 0.95 and cave.faces(0.5, 180.0).y < -0.95, "it is seen from inside")
	var post := _one({"key": "post", "through": [[0, 0, 0], [0, 300, 0]], "radius": 40, "rough": 0.0})
	_ok(post.on(0.5, 0.0).distance_to(Vector3(0, 150, 40)) < 0.1 and post.on(0.5, 90.0).x > 39.0,
		"one that stands counts from the viewer")
	_ok(post.faces(0.5, 0.0).z > 0.95, "CONTROL: a solid one is seen from outside")
	var both := RoundForm.of([{"key": "trunk", "through": [[0, 0, 0], [0, 400, 0]], "radius": 60, "rough": 0.0},
		{"key": "hall", "through": [[0, 200, 0], [0, 200, 120]], "radius": 15, "hollow": true, "within": "trunk", "rough": 0.0}],
			3)
	_ok(both[0].opened(both[0].on(0.5, 0.0)) < 0.0 and both[0].opened(both[0].on(0.5, 180.0)) > 20.0,
		"a hollow opens the skin where it comes out, and only there")
	_ok(both[1].opened(Vector3(0, 185, 110)) < 0.0 and both[1].opened(Vector3(0, 185, 20)) > 0.0, "...and ends at the skin")
	var world := [{"key": "ball", "through": [[0, 0, 0, 100]], "rough": 0.0},
		{"key": "root", "through": [[0, 130, 0], [60, 60, 0], [0, -130, 0]], "radius": 8, "rough": 0.0, "wraps": "ball"}]
	_ok(_nearest(RoundForm.of(world, 3)[1]) > 99.0, "a root lies round the ball (%.1f)" % _nearest(RoundForm.of(world, 3)[1]))
	(world[1] as Dictionary).erase("wraps")
	_ok(_nearest(RoundForm.of(world, 3)[1]) < 90.0, "CONTROL: one that does not goes through it")
	var limb := _one({"key": "limb", "through": [[0, 0, 0], [0, 400, 0]], "radius": 50, "rough": 0.0,
		"ledges": [{"key": "street", "turns": 3, "wide": 10},
			{"key": "floors", "goes": "rings", "count": 4, "wide": 8, "along": [0.1, 0.9]}]})
	var runs := limb.runs()
	_ok(runs.size() == 5, "a ledge for each ring and one that winds (%d)" % runs.size())
	var wide := 0.0
	for i in runs[0].inner.size():
		wide = maxf(wide, absf(Vector2(runs[0].outer[i].x, runs[0].outer[i].z).length() - 60.0))
	_ok(wide < 0.5 and runs[0].outer[-1].y - runs[0].outer[0].y > 380.0,
		"the street stands out as wide as it says, all the way up")
	_ok(absf(runs[1].outer[0].y - runs[1].outer[20].y) < 0.01, "a ring is level")
	var on := _laid(limb, {"ledge": "street", "spacing": 12.0})
	_ok(on.count() > 60 and on.frames.size() == on.count() and on.backed, "things stand along it, backs to the wall (%d)"
		% on.count())
	var right := true
	for f in on.frames:
		right = right and f.basis.y.y > 0.999 and f.basis.z.dot(Vector3(f.origin.x, 0, f.origin.z).normalized()) > 0.95
	_ok(right, "...upright and facing out")
	var grown := _laid(cave, {"spacing": 9.0, "along": [0.25, 0.75], "around": [120.0, 240.0]})
	var held := grown.count() > 40
	for i in grown.count():
		held = held and grown.named("up")[i] < 0.0 and grown.frames[i].origin.x > 70.0 and grown.frames[i].origin.x < 230.0
		for j in i:
			held = held and grown.frames[i].origin.distance_to(grown.frames[j].origin) >= 8.99
	_ok(held, "what is laid over a ceiling is on the ceiling, apart (%d)" % grown.count())
	_ok(_laid(cave, {"spacing": 9.0}).at == _laid(cave, {"spacing": 9.0}).at, "a seed lays the same")
	var skin := _laid(both[0], {"spacing": 6.0})
	var clear := skin.count() > 100
	for i in skin.count():
		clear = clear and skin.named("open")[i] >= 0.0
	_ok(clear, "nothing is laid in an opening")
	_ok(not RoundForm.problems([{"key": "a", "through": [[0, 0]]}], "forms").is_empty()
		and not RoundForm.problems([{"key": "a", "through": [[0, 0, 0]], "within": "b"}], "forms").is_empty()
		and RoundForm.problems([{"key": "a", "through": [[0, 0, 0]]}], "forms").is_empty(),
			"what is wrong is said, and only that")
	var m := cave.mesh()
	_ok(m.get_surface_count() == 1 and m.get_aabb().size.x > 2.9 and limb.ledge_meshes().size() == 1, "it is a mesh, in meters")
	quit(0 if _fails == 0 else 1)


func _one(row: Dictionary) -> RoundForm:
	return RoundForm.of([row], 3)[0]


func _laid(form: RoundForm, lay: Dictionary) -> Layouts.Points:
	return RoundForm.points(Schema.filled(lay.merged({"use": "form", "of": form.key}),
		(Layouts.SHAPES["shapes"] as Dictionary)["form"] as Dictionary) as Dictionary, form, 5)


func _nearest(form: RoundForm) -> float:
	var out := INF
	for i in 101:
		out = minf(out, form.middle(i / 100.0).length())
	return out
