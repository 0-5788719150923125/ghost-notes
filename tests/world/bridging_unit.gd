extends "res://tests/unit_ok_case.gd"

## A bridge where a road goes over water (src/geometry/bridging.gd, and the layout `crossing` of src/world/distribution.gd): a
## unit of tests/world/cities_units_check.gd (`-- --only=bridging_unit`)
##
## - its deck meets the road at both ends, its feet are on the bed, and it goes a short way past both banks; shallow water gets a
##   lower one than deep. Control: the same prop set by its law hangs over both banks.
## - where one bank is higher it slants to it, its uprights upright.
## - levelled, its deck lies flat at the higher bank and its steps meet the ground past the lower, its legs straight. Control: on
##   even banks, and where the road ends short of their foot, there are none.
## - none where the road ends in the water, and one over a water two courses share.
## - where its deck is, is measured off its meshes, and is what the prop says where it says it.
##
## Group: cities

const LAND := {"shape": "plain", "height": 0, "reach": 600, "water": {"level": -1.0}}
const BOX := AABB(Vector3(-0.04, 0.0, -0.15), Vector3(0.08, 0.07, 0.3))
const TOLD := Vector3(0.8, 0.7, 0.0)


func _init() -> void:
	var deep := _city(6.0, 0.0)
	var shallow := _city(1.5, 0.0)
	for c: Array in [["deep", deep], ["shallow", shallow]]:
		var land: Landform = c[1][0]
		var p: Distribution.Placed = c[1][1]
		_ok(p.count() == 1, "one bridge over %s water (%d)" % [c[0], p.count()])
		if p.count() != 1:
			return
		for e in _ends(p):
			_ok(absf(e.y - land.height_at(e.x, e.z) - Bridging.OVER) < 0.05, "its deck meets the road (%.2f cm over it)"
				% (e.y - land.height_at(e.x, e.z)))
			_ok(land.wet_at(e.x, e.z) < 0.0 and land.wet_at(e.x, e.z - signf(e.z) * (Bridging.PAST.y + 1.0)) > 0.0,
				"it ends a short way past the bank")
		_ok(p.bottom[0] <= land.height_at(p.at[0].x, p.at[0].y), "its feet are on the bed")
	_ok((shallow[1] as Distribution.Placed).size[0].y < (deep[1] as Distribution.Placed).size[0].y * 0.6,
		"shallow water gets a low one")
	var control := _city(6.0, 0.0, false)
	var worst := 0.0
	for e in _ends(control[1]):
		worst = maxf(worst, absf(e.y - (control[0] as Landform).height_at(e.x, e.z)))
	_ok(worst > 1.0, "the control: set by its law it is %.1f cm off the road" % worst)

	var span := Bridging.Span.new()
	span.from = Vector3(0, 2, -10)
	span.to = Vector3(4, 5, 12)
	span.wide = 4.0
	span.bed = -3.0
	for along_x: bool in [false, true]:
		var box := BOX if not along_x else AABB(Vector3(-0.15, 0.0, -0.04), Vector3(0.3, 0.07, 0.08))
		var xf := Bridging.stood(span, box, TOLD, along_x)
		var deck := box.position.y + box.size.y * TOLD.x
		var tip := Vector3(0.0, deck, 0.15) if not along_x else Vector3(0.15, deck, 0.0)
		var other := Vector3(-tip.x, tip.y, -tip.z)
		_ok((xf * tip * 100.0).distance_to(span.to) < 0.01 and (xf * other * 100.0).distance_to(span.from) < 0.01,
			"slanted, both its ends are the road's")
		_ok(xf.basis.y.normalized().is_equal_approx(Vector3.UP) and xf.basis.determinant() > 0.0, "its uprights stay upright")

	var land: Landform = deep[0]
	var ends_in := PackedVector2Array([Vector2(0, -60), Vector2(0, 2)])
	_ok(Bridging.across(ends_in, Vector2.ZERO, 3.0, land) == null, "none for a road that ends in the water")
	_ok(Bridging.across(PackedVector2Array([Vector2(0, -60), Vector2(0, 60)]), Vector2.ZERO, 3.0, land) != null,
		"the control: the road going on has one")
	_ok((_city(6.0, 0.0, true, true)[1] as Distribution.Placed).count() == 0, "a water two courses share is bridged once")

	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.08, 0.04, 0.3)
	var wall := BoxMesh.new()
	wall.size = Vector3(0.01, 0.07, 0.3)
	var meshes: Array[Dictionary] = [{"mesh": mesh, "xform": Transform3D(Basis(), Vector3(0, 0.02, 0))}]
	for x: float in [-0.035, 0.035]:
		meshes.append({"mesh": wall, "xform": Transform3D(Basis(), Vector3(x, 0.035, 0))})
	var told := Bridging.told_of(BOX, meshes)
	_ok(absf(told.x - 4.0 / 7.0) < 0.01 and told.y > 0.65 and told.y < 0.85 and told.z == 0.0, "its deck is measured (%s)" % told)
	var said := Bridging.told_of(BOX, meshes, {"deck": 3.5, "way": 5.0})
	_ok(said.is_equal_approx(Vector3(0.5, 0.625, 1.0)), "...and is where the prop says (%s)" % said)
	_ok(Props.describe().contains("`deck`"), "whoever designs a prop is told how to say it")
	_gorge()
	_level()
	print("bridging_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# A water whose one bank is higher.
func _level() -> void:
	var courses := Courses.of([{"key": "river", "wide": 10, "cut": 5, "ease": 4}], 5)
	var spec := LAND.duplicate(true)
	spec["mounds"] = [{"at": [0, 40], "height": 2.2, "size": 70, "top": 0.8}]
	var land := Landform.of(spec, 5, 100.0, 0.0, courses)
	var road := PackedVector2Array([Vector2(0, -60), Vector2(0, 60)])
	var span := Bridging.across(road, Vector2.ZERO, 3.0, land)
	_ok(span != null and span.to.y - span.from.y > 1.0, "its one bank is higher")
	if span == null:
		return
	var was := span.from
	var cut := PackedVector2Array([Vector2(0, was.z - 0.5), Vector2(0, 60)])
	Bridging.levelled(span, cut, land)
	_ok(span.steps == Vector2.ZERO and span.from == was, "the control: no steps where the road is none")
	Bridging.levelled(span, road, land)
	var ends := span.deck()
	_ok(span.steps.x > 1.0 and span.steps.y == 0.0 and is_equal_approx(ends[0].y, span.to.y) and ends[0].distance_to(
		Vector3(was.x, span.to.y, was.z)) < 0.01, "its deck lies level, its steps past the lower bank (%s)" % span.steps)
	_ok(absf(span.from.y - land.height_at(span.from.x, span.from.z) - Bridging.OVER) < 0.01, "their foot is on the ground")
	var flight := Bridging.flight(span)
	var down := span.to.y
	var worst := 0.0
	for top in flight:
		worst = maxf(worst, down - top.y)
		down = top.y
	worst = maxf(worst, down - span.from.y)
	_ok(flight.size() > 1 and worst <= Bridging.STEP + 0.01, "no step is higher than one (%d, %.2f cm)" % [flight.size(), worst])
	var xf := Bridging.stood(span, BOX, TOLD, false)
	_ok(absf(xf.basis.z.normalized().y) < 0.0001 and xf.basis.y.normalized().is_equal_approx(Vector3.UP),
		"it stands level and straight")
	_ok((xf * Vector3(0, BOX.size.y * TOLD.x, -0.15) * 100.0).distance_to(ends[0]) < 0.01, "from where its steps end")
	var even := Bridging.across(road, Vector2.ZERO, 3.0, Landform.of(LAND, 5, 100.0, 0.0, courses))
	Bridging.levelled(even, road, Landform.of(LAND, 5, 100.0, 0.0, courses))
	_ok(even.steps == Vector2.ZERO, "the control: none on even banks")


# A gorge: level ground with steep rock down to the water.
func _gorge() -> void:
	var courses := Courses.of([{"key": "river", "wide": 16, "cut": 24, "ease": 14}], 5)
	var land := Landform.of(LAND, 5, 100.0, 0.0, courses)
	var road := PackedVector2Array([Vector2(0, -60), Vector2(0, 60)])
	var span := Bridging.across(road, Vector2.ZERO, 3.0, land)
	_ok(span != null, "a gorge is bridged")
	if span == null:
		return
	var edge := 0.0
	while land.wet_at(0.0, edge) > -Bridging.DRY:
		edge += 0.25
	_ok(span.from.y > -2.5 and span.to.y > -2.5 and absf(span.to.z) > edge + 1.0,
		"from the top of one bank to the other's (%.1f and %.1f cm, the water's at -1; %.1f long)"
			% [span.from.y, span.to.y, span.long()])
	for e: Vector3 in [span.from, span.to]:
		_ok(absf(land.height_at(e.x, e.z + signf(e.z) * Bridging.LEVEL) - land.height_at(e.x, e.z)) < Bridging.GENTLE
			* Bridging.LEVEL + 0.01,
			"where the road goes on over gentle ground")
	var short := PackedVector2Array([Vector2(0, -60), Vector2(0, edge + 1.5)])
	_ok(Bridging.across(short, Vector2.ZERO, 3.0, land) == null, "none where the road stops on the bank")
	var mouth := Vector3(0, 9, edge - 2.0)
	var bores: Array[PackedVector3Array] = [PackedVector3Array([mouth, mouth + Vector3(0, 0, 3), mouth + Vector3(0, 0, 6)])]
	var into := Bridging.across(road, Vector2.ZERO, 3.0, land, Rect2(), bores)
	_ok(into != null and into.to == mouth, "it goes to a portal it meets")
	bores = [PackedVector3Array([mouth, mouth + Vector3(9, 0, -3)])]
	_ok(Bridging.across(road, Vector2.ZERO, 3.0, land, Rect2(), bores).to.is_equal_approx(span.to),
		"the control: not to one whose hill is behind it")


# `[the land, what its bridges placed]` of a road over a straight river cut [param cut] deep; not as a bridge unless [param
# as_one] (its prop a small one by its law), [param twice] with a row before it that bridged the same water.
func _city(cut: float, _rise: float, as_one := true, twice := false) -> Array:
	var courses := Courses.of([{"key": "river", "wide": 16, "cut": cut, "ease": 10}, {"key": "stream", "at": [0, 1], "wide": 16,
		"cut": cut, "ease": 10}, {"key": "road", "turn": 90, "road": 4}], 5)
	var land := Landform.of(LAND, 5, 100.0, 0.0, courses)
	var rows: Array = [_row("one", "stream"), _row("two", "river")]
	var boxes := {}
	for k: String in ["one", "two"]:
		boxes[Distribution.variant_key("bridge", 0, k)] = BOX
		if as_one:
			boxes[Bridging.TOLD + Distribution.variant_key("bridge", 0, k)] = TOLD
	if not as_one:
		(rows[1]["layout"] as Dictionary)["of"] = "river"
		for c in courses:
			if c.key == "river":
				c.spec["cut"] = 0.0
	var placed := Distribution.work(rows if twice else [rows[1]], boxes, 5, land, 0, [], {}, courses)
	return [land, placed[placed.size() - 1]]


func _row(key: String, of: String) -> Dictionary:
	return {"key": key, "members": [{"thing": "bridge"}], "layout": {"use": "crossing", "of": of, "with": ["road"]},
		"law": [{"name": "d", "formula": "over + 8"}, {"name": "h", "formula": "7"}, {"name": "lift", "formula": "wet - 1.5"}]}


func _ends(p: Distribution.Placed) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for k: String in p.copies:
		for xf in (p.copies[k] as InstancedProps.Copies).xforms:
			for s: float in [-1.0, 1.0]:
				out.append(xf * Vector3(0.0, BOX.position.y + BOX.size.y * TOLD.x, 0.15 * s) * 100.0)
	return out
