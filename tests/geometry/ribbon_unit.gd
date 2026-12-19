extends "res://tests/unit_ok_case.gd"

## A [Ribbon]: it lies level in its middle, a whole loop comes round to where it began set aside by as much as it says with its
## world on the inside, what stands on it stands off its ground and what is hung from its back points out, and a level mesh bent
## onto it keeps where each point was.

const LOOP := {"width": 200, "thick": 10, "ahead": [{"length": 3000, "bend": 360, "aside": 400}],
	"behind": [{"length": 1000, "bend": 90, "roll": 180}]}


func _init() -> void:
	var r := Ribbon.of(LOOP)
	var mid := r.frame(0.0)
	_ok(mid.origin.length() < 0.001 and mid.basis.y.dot(Vector3.UP) > 0.999, "it lies level in its middle")
	_ok(is_equal_approx(r.from, -1000.0) and is_equal_approx(r.to, 3000.0), "it is as long as its pieces")
	var top := r.frame(1500.0)
	_ok(top.origin.y > 8.0 and top.basis.y.y < -0.95, "halfway round a loop it is overhead, its ground facing down: the inside")
	var end := r.frame(3000.0)
	_ok(absf(end.origin.y) < 0.2 and absf(absf(end.origin.x) - 4.0) < 0.2, "a whole loop comes round beside where it began (%s)"
		% end.origin)
	var down := Ribbon.of({"ahead": [{"length": 3000, "bend": -360, "aside": 400}]})
	_ok(down.frame(1500.0).origin.y < -8.0, "THE CONTROL: bent the other way it falls away")
	for s: float in [-900.0, 400.0, 2100.0]:
		var f := r.frame(s)
		_ok(f.basis.is_equal_approx(f.basis.orthonormalized()) and f.basis.determinant() > 0.99, "its frame is square at %d"
			% int(s))
		var stood := r.bent(Transform3D(Basis.IDENTITY, Vector3(0.3, 0.1, s * 0.01)))
		_ok(absf((stood.origin - f.origin).dot(f.basis.y) - 0.1) < 0.001, "what stands on it is off its ground")
		var hung := r.hung(Transform3D(Basis.IDENTITY, Vector3(0.3, 0.1, s * 0.01)))
		_ok(absf((hung.origin - f.origin).dot(f.basis.y) + 0.2) < 0.001 and hung.basis.y.dot(f.basis.y) < -0.99,
			"what hangs from its back is out past it, its top pointing out")
	var flat := r.sheet(5.0, 50.0)
	var bent := r.wrapped(flat).surface_get_arrays(0)
	var was: PackedVector3Array = flat.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var kept: PackedFloat32Array = bent[Mesh.ARRAY_CUSTOM0]
	var at: PackedVector3Array = bent[Mesh.ARRAY_VERTEX]
	var k := was.size() - 3
	_ok(absf(kept[k * 3 + 2] - was[k].z * 100.0) < 0.01 and at[k].distance_to(r.point(was[k])) < 0.001,
		"a level mesh bent onto it is on it, and knows where each point was")
	_ok(Ribbon.of({}) == null, "nothing written, no ribbon")
	var land := Landform.of({"shape": "hills", "height": 20, "size": 200, "rims": {"height": 60, "wide": 40}}, 3, 100.0, 0.0, [],
		r.strip())
	var inner := 0.0
	var outer := 0.0
	for i in 40:
		var z := r.from + (float(i) + 0.5) * 100.0
		inner += land.height_at(0.0, z)
		outer += land.height_at(98.0, z)
	_ok(outer > inner + 400.0, "its land rises to its rims (%.0f against %.0f)" % [outer, inner])
	var pit := {"shape": "plain", "height": 0, "mounds": [{"at": [0, 0], "size": 150, "height": -60, "top": 0.5}],
		"water": {"level": -2}}
	var held := Landform.of(pit, 3, 100.0, 0.0, [], r.strip(), r.least())
	_ok(r.least() == -9.0 and held.low >= -9.0 and Landform.of(pit, 3, 100.0, 0.0, [], r.strip()).low < -40.0,
		"a hollow in its land never comes out of its back (%.0f cm; CONTROL: unheld it would)" % held.low)
	var over := held.span_at(Vector2.ZERO, Vector2.RIGHT)
	_ok(over > 70.0 and over <= 154.0 and held.span_at(Vector2(95, 0), Vector2.RIGHT) == 0.0,
		"how long a bridge over its water must be is told, none where it is dry (%.0f cm)" % over)
	_ok(Landform.of({"shape": "plain", "height": 0, "water": {"level": 5}}, 3, 100.0, 0.0, [], r.strip()).span_at(
		Vector2.ZERO, Vector2.DOWN) == Landform.NO_SHORE, "...and water with no shore that near says so")
	var near := r.frame(400.0)
	var by := near * Vector3(0.95, 0.5, 0.0)
	_ok(not r.in_way(r.boards(by, 40.0), by, by + near.basis.y * 3.0, 0.05), "over its edge, nothing is in the way")
	r.sides.resize(ceili((r.to - r.from) / Ribbon.SIDES))
	r.sides.fill(90.0)
	_ok(r.in_way(r.boards(by, 40.0), by, by + near.basis.y * 3.0, 0.05), "...until mountains stand there")
	r.sides.clear()
	var lie := r.boards(Vector3.ZERO, 40.0)
	_ok(r.in_way(lie, top.origin + Vector3.UP * 3.0, Vector3.ZERO, 0.2) and r.in_way(lie, top.origin, Vector3.ZERO, 0.2)
		and not r.in_way(lie, Vector3(0.0, 3.0, 3.0), Vector3.ZERO, 0.2),
		"a loop overhead is in the way of an eye above it or in it, and of none inside it")
	quit(0 if _fails == 0 else 1)
