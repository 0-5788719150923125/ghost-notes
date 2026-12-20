extends "res://tests/unit_ok_case.gd"

## The sea's swell run in on a land (src/geometry/swell.gd): a unit of tests/geometry/geometry_units_check.gd (`--
## --only=swell_unit`)
##
## - A wave's length follows its period and its depth, as at sea (control: shallow is shorter than deep).
## - A line spread along itself keeps its strength, and one place's comes to its neighbors.
## - Past a wall with a gap the sea is quiet behind the wall and rises behind the gap, and far enough on it has bent round behind
##   the wall too (control: straight behind the wall, close to, it has not).
## - It rises and falls by its period, in sets; a cliff throws it back and a beach does not.


# A sea 40 deep, `what` (p -> the bed's height) laid over it.
func _land(what: Callable) -> Landform:
	var land := Landform.new()
	land.spec = {"water": {"level": 0.0, "swell": 2.4, "swell_seconds": 8.0, "swell_from": 0.0}}
	land.grid = 301
	land.rows = 301
	land.rect = Rect2(-1500, -1500, 3000, 3000)
	land.heights.resize(301 * 301)
	for j in 301:
		for i in 301:
			land.heights[j * 301 + i] = what.call(Vector2(i * 10.0 - 1500.0, j * 10.0 - 1500.0))
	land.set("_cell", 10.0)
	return land


func _high(s: Swell, p: Vector2) -> float:
	var top := 0.0
	for n in 400:
		top = maxf(top, s.at(p, n * 0.25))
	return top


func _init() -> void:
	var rate := TAU / 9.0
	_ok(absf(TAU / Swell.turns(rate, 500.0) - 9.81 * 81.0 / TAU) < 1.0, "nine seconds is %.0f m over the deep"
		% (TAU / Swell.turns(rate, 500.0)))
	_ok(TAU / Swell.turns(rate, 3.0) < 55.0, "CONTROL: and %.0f m over three" % (TAU / Swell.turns(rate, 3.0)))
	var s := Swell.new()
	var line := PackedVector2Array()
	line.resize(101)
	line[50] = Vector2(1.0, 0.0)
	for _n in 20:
		s._spread(line, 1.3)
	var all := 0.0
	for z in line:
		all += z.length_squared()
	_ok(absf(all - 1.0) < 0.01 and line[60].length() > 0.01, "spread, it keeps its strength: %.4f" % all)

	var gap := Swell.of(_land(func(p: Vector2) -> float:
		return 30.0 if absf(p.x) < 20.0 and absf(p.y) > 150.0 or p.x > 900.0 else -40.0))
	_ok(gap != null, "a swell runs in")
	var before := _high(gap, Vector2(-200, 0))
	_ok(_high(gap, Vector2(200, 0)) > before * 0.5, "it goes through a gap: %.2f of %.2f" % [_high(gap, Vector2(200, 0)), before])
	_ok(_high(gap, Vector2(60, 500)) < before * 0.15, "CONTROL: close behind the wall it is quiet: %.2f"
		% _high(gap, Vector2(60, 500)))
	_ok(_high(gap, Vector2(800, 500)) > _high(gap, Vector2(60, 500)) * 1.5,
		"and farther on it has bent round behind it: %.2f, %.2f" % [_high(gap, Vector2(800, 500)), _high(gap, Vector2(60, 500))])
	var low := INF
	var top := 0.0
	for n in 30:
		var crest := 0.0
		for m in 32:
			crest = maxf(crest, gap.at(Vector2(-200, 0), n * 8.0 + m * 0.25))
		low = minf(low, crest)
		top = maxf(top, crest)
	_ok(low < top * 0.5, "it comes in sets: %.2f to %.2f" % [low, top])

	var cliff := Swell.of(_land(func(p: Vector2) -> float: return 30.0 if p.x > 300.0 else -40.0))
	var beach := Swell.of(_land(func(p: Vector2) -> float: return clampf((p.x - 300.0) * 0.05, -40.0, 30.0)))
	var back := PackedFloat32Array()
	for of: Swell in [cliff, beach]:
		var much := 0.0
		for z in of.thrown[0]:
			much = maxf(much, z.length())
		back.append(much)
	_ok(back[0] > 0.3 and back[1] < back[0] * 0.2, "a cliff throws it back, a beach does not: %.2f, %.2f" % [back[0], back[1]])
	var spilt := 0.0
	for v in beach.spilt:
		spilt = maxf(spilt, v)
	_ok(spilt > 0.3 and not cliff.hits.is_empty(), "it spills on the beach, and strikes the cliff in %d places"
		% cliff.hits.size())
	quit(1 if _fails > 0 else 0)
