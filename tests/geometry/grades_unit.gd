extends "res://tests/unit_ok_case.gd"

## The level roads run at (src/geometry/grades.gd): a unit of tests/geometry/geometry_units_check.gd (`-- --only=grades_unit`)
##
## - over hills a road climbs no steeper than it may and the land under it is at its level from edge to edge; a hill too deep to
##   cut is bored, and left whole. Control: before, the same line is steeper and the land lies over it.
## - it keeps clear of water, which is never filled; two roads are at one level where they meet.
## - carried over a bridge or under a hill it is at that level, and what goes across it is not.

const LAND := {"shape": "hills", "height": 26, "size": 220, "rise": 0.0, "reach": 700, "flat": 10,
	"mounds": [{"at": [250, 0], "height": 70, "size": 260, "top": 0.2}]}


func _init() -> void:
	var courses := Courses.of([{"key": "road", "road": 5}, {"key": "cross", "at": [-150, 0], "turn": 90, "road": 4}], 3)
	var none: Array[Courses.Line] = []
	var was := Landform.of(LAND, 4, 100.0)
	var land := Landform.of(LAND, 4, 100.0)
	var g := Grades.cut(land, courses)
	var line := courses[0].line(-400.0, 400.0, 3.0)
	_ok(g.bores.size() >= 1, "a high hill is bored (%d)" % g.bores.size())
	var carried := Grades.Carried.new(PackedVector3Array(), g.bores)
	var steep := Vector2.ZERO
	var off := 0.0
	for i in range(1, line.size()):
		var p := line[i]
		var dir := (p - line[i - 1]).normalized()
		steep.x = maxf(steep.x, absf(was.height_at(p.x, p.y) - was.height_at(line[i - 1].x, line[i - 1].y)) / 3.0)
		if not is_nan(carried.level(p, dir)):
			continue
		if not is_nan(carried.level(p + dir * 14.0, dir)) or not is_nan(carried.level(p - dir * 14.0, dir)):
			continue       # (the hill's face, at a portal)
		steep.y = maxf(steep.y, absf(land.height_at(p.x, p.y) - land.height_at(line[i - 1].x, line[i - 1].y)) / 3.0)
		for s: float in [-2.5, 2.5]:
			off = maxf(off, absf(land.height_at(p.x - dir.y * s, p.y + dir.x * s) - land.height_at(p.x, p.y)))
	_ok(steep.y < Grades.CLIMB * 1.5, "it climbs %.2f at the most" % steep.y)
	_ok(steep.x > Grades.CLIMB * 2.0, "the control: the land there climbs %.2f" % steep.x)
	_ok(off < 0.5, "level from edge to edge (%.2f cm)" % off)
	var top := _mid(g.bores[0])
	_ok(is_equal_approx(land.height_at(top.x, top.y), was.height_at(top.x, top.y)), "the hill is whole over it")
	_ok(not is_nan(carried.level(_mid(g.bores[0]), Vector2.RIGHT)) and is_nan(carried.level(_mid(g.bores[0]), Vector2.DOWN)),
		"what goes across a bore is not in it")
	_ok(carried.mouth(Vector2(g.bores[0][0].x, g.bores[0][0].z), 4.0) and not carried.mouth(top, 4.0),
		"a road goes on into its mouth alone")
	_ok(Grades.cut(Landform.of(LAND, 4, 100.0), none).bores.is_empty() and land.heights != was.heights, "with no road, no change")

	var alone := Landform.of(LAND, 4, 100.0)
	var high := Grades.cut(alone, none)
	high.street(alone, courses[0].line(-400.0, 400.0, 9.0), 5.0)
	var climbs := Vector2.ZERO
	var deepest := 0.0
	for i in range(1, line.size()):
		var a := line[i - 1]
		var b := line[i]
		climbs.x += 3.0 if absf(was.height_at(b.x, b.y) - was.height_at(a.x, a.y)) > 0.48 else 0.0
		climbs.y += 3.0 if absf(alone.height_at(b.x, b.y) - alone.height_at(a.x, a.y)) > 0.48 else 0.0
		deepest = maxf(deepest, was.height_at(b.x, b.y) - alone.height_at(b.x, b.y))
	_ok(high.bores.is_empty() and deepest < Grades.CUT + 1.0, "a high street is never bored, nor cut deeper than a cutting (%.1f)"
		% deepest)
	_ok(climbs.y < climbs.x, "it is steep for less of its way (%d cm of %d)" % [climbs.y, climbs.x])

	var wet := LAND.duplicate(true)
	wet["mounds"] = [{"at": [0, 0], "height": -30, "size": 200, "top": 0.4}]
	wet["water"] = {"level": -5}
	var dry := Landform.of(wet, 4, 100.0)
	var lake := Landform.of(wet, 4, 100.0)
	Grades.cut(lake, courses)
	var filled := 0
	var low := INF
	for p in line:
		if dry.wet_at(p.x, p.y) > 4.0:
			filled += 1 if lake.wet_at(p.x, p.y) < 1.0 else 0
		elif lake.wet_at(p.x, p.y) < -0.4:
			low = minf(low, -lake.wet_at(p.x, p.y))
	_ok(filled == 0 and dry.wet_at(0, 0) > 4.0, "water is never filled (%d)" % filled)

	var level := Grades.levels(PackedVector2Array([Vector2(0, 0), Vector2(3, 0), Vector2(6, 0), Vector2(9, 0)]),
		PackedFloat32Array([0, 0, 0, 0]), PackedFloat32Array([NAN, NAN, 2.0, NAN]))
	_ok(is_equal_approx(level[2], 2.0) and level[1] > 1.5, "a road comes to the level of the one it meets (%s)" % level)
	var over := Grades.Carried.new(PackedVector3Array([Vector3(0, 4, 0), Vector3(20, 6, 0)]))
	_ok(is_equal_approx(over.level(Vector2(10, 0.5), Vector2.RIGHT), 5.0) and is_nan(over.level(Vector2(10, 0), Vector2.DOWN)),
		"on a bridge it is the bridge's, and under it nothing is lifted")
	_gorge()
	print("grades_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _mid(line: PackedVector3Array) -> Vector2:
	var p := line[line.size() / 2]
	return Vector2(p.x, p.z)


# A street over a gorge, and up to mountains on a strip.
func _gorge() -> void:
	var river := Courses.of([{"key": "river", "wide": 16, "cut": 24, "ease": 14}], 5)
	var spec := {"shape": "rolling", "height": 10, "size": 90, "flat": 1, "water": {"level": -6}}
	var was := Landform.of(spec, 5, 100.0, 0.0, river)
	var land := Landform.of(spec, 5, 100.0, 0.0, river)
	var none: Array[Courses.Line] = []
	var line := PackedVector2Array([Vector2(0, -80), Vector2(0, 80)])
	Grades.cut(land, none).street(land, line, 3.0)
	var before := Bridging.across(line, Vector2.ZERO, 3.0, was)
	var after := Bridging.across(line, Vector2.ZERO, 3.0, land)
	_ok(before != null and after != null and absf(after.from.y - before.from.y) < 3.0 and absf(after.to.y - before.to.y) < 3.0,
		"over a gorge a street keeps the level of its banks' tops")
	_ok(is_equal_approx(land.height_at(0, 0), was.height_at(0, 0)), "and its bed is left as it was")
	var strip := {"shape": "plain", "height": 0, "rims": {"height": 60, "wide": 60}}
	var on := Rect2(-120, -200, 240, 400)
	var raw := Landform.of(strip, 5, 100.0, 0.0, none, on)
	var cut := Landform.of(strip, 5, 100.0, 0.0, none, on)
	_ok(raw.ranges != null, "a strip has its mountains")
	Grades.cut(cut, none).street(cut, PackedVector2Array([Vector2(-68, -150), Vector2(-68, 150)]), 2.0)
	var moved := 0
	var far := 0
	for k in cut.heights.size():
		var x := cut.rect.position.x + cut.rect.size.x * float(k % cut.grid) / float(cut.grid - 1)
		if absf(cut.heights[k] - raw.heights[k]) > 0.01:
			moved += 1
			far += 1 if absf(x + 68.0) > 60.0 else 0
	_ok(moved > 0 and far == 0, "a street is cut at their foot, and they are as they were away from it (%d, %d)" % [moved, far])
	var deep := Vector2.ZERO
	var twice := Landform.of(strip, 5, 100.0, 0.0, none, on)
	var g := Grades.cut(twice, none)
	for x: float in [-80.0, -72.0, -66.0, -60.0]:
		g.street(twice, PackedVector2Array([Vector2(x, -150), Vector2(x, 150)]), 2.0)
	for k in twice.heights.size():
		var by := twice.heights[k] - raw.heights[k]
		deep = Vector2(minf(deep.x, by), maxf(deep.y, by))
	_ok(deep.x > -Grades.CUT - 0.01 and deep.y < Grades.BANK + 0.01, "streets side by side cut and bank it no more than one (%s)"
		% deep)
	var apart := 0.0
	for z in range(-100, 100, 7):
		for x in range(-110, -50, 5):
			var two := cut.beds_at(PackedFloat32Array([x]), z)[0]
			apart = maxf(apart, absf(two.x + cut.ranges.at(x, z) * two.y - cut.height_at(x, z)))
	var loose := 0.0
	for z in range(-100, 100, 7):
		for x in range(-110, -50, 5):
			var two := raw.beds_at(PackedFloat32Array([x]), z)[0]
			loose = maxf(loose, absf(two.x + raw.ranges.at(x, z) * two.y - raw.height_at(x, z)))
	_ok(apart < loose * 1.2 + 0.1, "their own mesh goes with it (%.2f, %.2f before)" % [apart, loose])
