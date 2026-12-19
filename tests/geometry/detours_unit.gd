extends "res://tests/unit_ok_case.gd"

## Detours: a street that runs into a thing is led round it and back to its line, one that misses it is left as it was, and what
## stands where a bend runs is told so.


func _init() -> void:
	var lines := PackedVector2Array([Vector2(0, -50), Vector2(0, 50), Vector2(30, -50), Vector2(30, 50)])
	var tower := Detours.Thing.of(Vector2(1.0, 4.0), Vector2(7.0, 7.0), 0.5)
	var d := Detours.of(lines, 2.0, [tower])
	_ok(_nearest(d.streets, tower) >= 1.0 and _nearest(lines, tower) == 0.0,
		"its edge clears the tower (%.2f cm; control: straight on it runs through)" % _nearest(d.streets, tower))
	var ways := Layouts.chains(d.streets)
	_ok(ways.size() == 2 and ways[0][0] == lines[0] and ways[0][ways[0].size() - 1] == lines[1],
		"it is one street still, from end to end")
	_ok(ways[1].size() == 2, "one that misses it is as it was")
	var most := 0.0
	for p in ways[0]:
		most = minf(most, p.x)
	_ok(most < -2.0, "it goes by on the nearer side (%.1f)" % most)
	_ok(d.meets(Vector2(-5.0, 4.0), Vector2(4, 4), 0.0) and not d.meets(Vector2(15.0, 4.0), Vector2(4, 4), 0.0),
		"a house on the bend is told, one clear of it is not")
	var two := Detours.of(lines, 2.0, [tower, Detours.Thing.of(Vector2(-6.5, 4.0), Vector2(5, 5), 0.0)])
	_ok(_nearest(two.streets, tower) >= 0.9, "another thing beside it does not send it back through")
	quit(1 if _fails > 0 else 0)


# How near the streets come to [param t]'s side (cm).
func _nearest(lines: PackedVector2Array, t: Detours.Thing) -> float:
	var best := INF
	for k in lines.size() / 2:
		for i in 101:
			var q := (lines[k * 2].lerp(lines[k * 2 + 1], i / 100.0) - t.at).rotated(t.turn).abs() - t.half
			best = minf(best, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())
	return best
