extends "res://tests/unit_ok_case.gd"

## Where ways meet, and ways that go somewhere (src/geometry/squares.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=squares_unit`)
##
## - three ways or more meeting are one place, larger the more and the wider they are, and the sharper they come together;
##   meetings close together are one. Control: one way going on where another ends is no place, and two that cross far apart are
##   two.
## - an end short of a way is drawn on to it, one with nothing ahead is taken back to the last way it met, one that meets nothing
##   is taken away, and one at the city's edge is left. Control: before, those ends are at nothing.
## - its outline is uneven, and the same each time.


func _init() -> void:
	var cross := _places([_way(-40, 0, 40, 0), _way(0, -40, 0, 40)], [2.0, 2.0])
	_ok(cross.size() == 1 and cross[0].ways == 4 and cross[0].at.length() < 0.1,
		"two ways across each other are one place of four")
	var star := _places([_way(-40, 0, 40, 0), _way(0, -40, 0, 40), _way(-30, -30, 30, 30), _way(-30, 31, 30, -29)],
		[2.0, 2.0, 2.0, 2.0])
	_ok(star.size() == 1 and star[0].ways == 8 and star[0].size > cross[0].size * 1.3,
		"a star of them is one, larger (%.1f, %.1f)"
		% [star[0].size, cross[0].size])
	_ok(_places([_way(-40, 0, 40, 0), _way(0, -40, 0, 40)], [5.0, 5.0])[0].size > cross[0].size * 2.0,
		"...and the wider, the larger")
	var tee := _places([_way(-40, 0, 40, 0), _way(0, 0.5, 0, 40)], [2.0, 2.0])
	_ok(tee.size() == 1 and tee[0].ways == 3 and tee[0].size < cross[0].size, "three ways are a smaller one")
	var slant := _places([_way(-40, 0, 40, 0), _way(0, 0, 40, 14)], [2.0, 2.0])
	_ok(slant.size() == 1 and slant[0].size > tee[0].size * 1.3, "ways that come in aslant are a larger one (%.1f)"
		% slant[0].size)
	_ok(_places([_way(-40, 0, 0, 0), _way(0, 0, 40, 0)], [2.0, 2.0]).is_empty(), "the control: a way going on is none")
	_ok(_places([_way(-40, 0, 40, 0), _way(0, -40, 0, 40), _way(3, -40, 3, 40)], [2.0, 2.0, 2.0]).size() == 1
		and _places([_way(-40, 0, 40, 0), _way(0, -40, 0, 40), _way(20, -40, 20, 40)], [2.0, 2.0, 2.0]).size() == 2,
		"two close together are one, two far apart are two")
	_ok(Squares.of(_net([_way(-40, 0, 40, 0), _way(0, -40, 0, 40)], [2.0, 2.0]), 0.0).is_empty(), "asked for none, none")
	var least := INF
	var most := 0.0
	for k in 36:
		var far := Squares.edge(star[0], Vector2.RIGHT.rotated(TAU * k / 36.0))
		least = minf(least, far)
		most = maxf(most, far)
	_ok(most > least * 1.05 and most < star[0].size * (1.0 + Squares.UNEVEN), "its outline is uneven (%.2f to %.2f)"
		% [least, most])

	var open := Squares.Open.new(cross)
	_ok(open.holds(cross[0].at) and not open.holds(cross[0].at + Vector2(cross[0].size * 1.3, 0)), "a point is on it or off it")
	_ok(not open.holds(cross[0].at + Vector2(cross[0].size * 0.8, 0), 0.7), "one near its edge is not in its middle")

	var ways: Array = [_way(-100, 0, 100, 0), _way(-100, 60, 100, 60),
		_way(0, 0, 0, 45),          # short of the one ahead
		_way(50, -40, 50, 12),      # nothing within reach ahead: back to the one it crossed
		_way(-50, 20, -50, 40)]     # meets nothing
	var net := _net(ways, [2.0, 2.0, 2.0, 2.0, 2.0])
	var edge := func(end: Vector2, _dir: Vector2) -> bool: return absf(end.x) > 95.0 or end.y < -35.0
	_ok(_short(net, edge) == 4, "the control: %d ends are at nothing" % _short(net, edge))
	var got := Squares.mended(net, 18.0, func(p: Vector2) -> bool: return p.x > -52.0 or p.y < 5.0 or p.y > 55.0, edge)
	var left: Array[PackedVector2Array] = got["ways"]
	var after := _net(left, Array(got["wide"] as PackedFloat32Array))
	_ok(_short(after, edge) == 0, "after, none is")
	_ok(int(got["drawn_on"]) >= 1 and left[2][left[2].size() - 1].distance_to(Vector2(0, 60)) < 1.5,
		"one is drawn on to the way ahead")
	_ok(int(got["taken_back"]) >= 1 and absf(left[3][left[3].size() - 1].y) < 3.0 and left[3][0] == Vector2(50, -40),
		"one is taken back, its other end at the edge left")
	_ok(left.size() == ways.size() - 1 and int(got["gone"]) == 1, "one that meets nothing is taken away")
	print("squares_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _way(x0: float, z0: float, x1: float, z1: float) -> PackedVector2Array:
	var a := Vector2(x0, z0)
	var b := Vector2(x1, z1)
	var out := PackedVector2Array()
	var n := ceili(a.distance_to(b) / 3.0)
	for k in n + 1:
		out.append(a.lerp(b, float(k) / n))
	return out


func _net(ways: Array, wide: Array) -> Squares.Net:
	var of: Array[PackedVector2Array] = []
	of.assign(ways)
	return Squares.Net.new(of, PackedFloat32Array(wide))


func _places(ways: Array, wide: Array) -> Array[Squares.Place]:
	return Squares.of(_net(ways, wide))


func _short(net: Squares.Net, edge: Callable) -> int:
	var out := 0
	for i in net.ways.size():
		var w := net.ways[i]
		for e: Array in [[w[0], w[1]], [w[w.size() - 1], w[w.size() - 2]]]:
			if net.nearest(e[0], i, Squares.MET).is_empty() and not bool(edge.call(e[0], Vector2.ZERO)):
				out += 1
	return out
