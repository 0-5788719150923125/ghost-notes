extends "res://tests/unit_ok_case.gd"

## Level ways from one tall thing to the next (src/geometry/spans.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=spans_unit`)
##
## - Things near one another are joined, each way from one to the other, level, no higher than the lower of the two (control: none
##   near enough, none joined).
## - No way goes through a third thing, and two that cross are clear of one another in height.
## - The same numbers are the same ways, another seed others.

const SPEC := {"reach": [10.0, 90.0], "count": [1.0, 3.0], "up": [0.3, 0.7], "bow": [10.0, 40.0], "clear": 6.0, "side": 2.0}


func _init() -> void:
	var at := PackedVector2Array()
	var foot := PackedFloat32Array()
	var size := PackedVector3Array()
	var dice := RandomNumberGenerator.new()
	dice.seed = 3
	for j in 5:
		for i in 5:
			at.append(Vector2(i, j) * 55.0 + Vector2(dice.randf(), dice.randf()) * 20.0)
			foot.append(0.0)
			size.append(Vector3(14.0, dice.randf_range(60.0, 130.0), 14.0))
	var ways := Spans.ways(SPEC, at, foot, size, 9)
	_ok(ways.size() > 8, "things near one another are joined (%d ways)" % ways.size())
	var loose := 0
	var high := 0
	var through := 0
	for w in ways:
		var ends := [_near(at, w.line[0]), _near(at, w.line[-1])]
		loose += 1 if ends[0] == ends[1] or at[ends[0]].distance_to(w.line[0]) > 12.0 or at[ends[1]].distance_to(w.line[-1]) \
			> 12.0 else 0
		high += 1 if w.level <= 0.0 or w.level > minf(size[ends[0]].y, size[ends[1]].y) else 0
		for p in w.line:
			var k := _near(at, p)
			through += 1 if not k in ends and at[k].distance_to(p) < 7.0 else 0
	_ok(loose == 0, "each from one thing to another (%d loose)" % loose)
	_ok(high == 0, "each no higher than the lower of them (%d)" % high)
	_ok(through == 0, "none through a third (%d points)" % through)
	var met := 0
	for a in ways.size():
		for b in a:
			if absf(ways[a].level - ways[b].level) < 6.0 and _cross(ways[a].line, ways[b].line):
				met += 1
	_ok(met == 0, "two that cross are clear of one another (%d not)" % met)
	var again := Spans.ways(SPEC, at, foot, size, 9)
	var other := Spans.ways(SPEC, at, foot, size, 10)
	_ok(again.size() == ways.size() and again[0].line == ways[0].line and other[0].line != ways[0].line,
		"one seed, one set of ways")
	var far := SPEC.duplicate()
	far["reach"] = [2.0, 8.0]
	_ok(Spans.ways(far, at, foot, size, 9).is_empty(), "control: none near enough, none joined")
	quit(0 if _fails == 0 else 1)


func _near(at: PackedVector2Array, p: Vector2) -> int:
	var best := 0
	for i in at.size():
		if at[i].distance_squared_to(p) < at[best].distance_squared_to(p):
			best = i
	return best


func _cross(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	for i in a.size() - 1:
		for j in b.size() - 1:
			if Geometry2D.segment_intersects_segment(a[i], a[i + 1], b[j], b[j + 1]) != null:
				return true
	return false
