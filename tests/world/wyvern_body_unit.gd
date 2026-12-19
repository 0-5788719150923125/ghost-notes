extends "res://tests/unit_ok_case.gd"
## The winged dragon (src/world/wyvern_body.gd, data/small_agents/wyvern.json), a unit of tests/world/world_units_check.gd: its
## wings even either side, wider than it is long and marked for its shader, its numbers changing it; and how hard it beats
## ([method Flights.effort]): climbing hard, coming down hardly. Controls: a wingless part is unmarked, a smaller number is
## smaller.


func _init() -> void:
	var v := SmallAgent.values_of({"name": "Dragon", "seed": 3, "maker": "wyvern"})
	var p: Dictionary = SmallAgent.kind_of(v)["proportions"]
	v["wings"] = 1.0
	var m := WyvernBody.mesh(v, p)
	var arrays := m.surface_get_arrays(0)
	var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var c: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
	var left := 0.0
	var right := 0.0
	var body := 0.0
	for i in at.size():
		if c[i].b > 0.5:
			left = minf(left, at[i].x)
			right = maxf(right, at[i].x)
		else:
			body = maxf(body, absf(at[i].x))
	_ok(right - left > 1.2 and absf(right + left) < 0.001, "its wings spread past its length, even either side (%.2f)"
		% (right - left))
	_ok(body < 0.12, "control: nothing else is marked a wing's (%.3f out at the most)" % body)
	_ok(WyvernBody.mesh(v, p) == m, "built once for its numbers")
	_ok(WyvernBody.mesh(v.merged({"wings": 0.5}, true), p).get_aabb().size.x < m.get_aabb().size.x * 0.7,
		"a smaller number, smaller wings")
	var up := _flight(1.0)
	var down := _flight(-1.0)
	_ok(Flights.effort(up, 2.0, 0.4, 0.0) > 0.95 and Flights.effort(down, 2.0, 0.4, 0.0) < 0.3,
		"it beats hard as it climbs and glides as it comes down (%.2f, %.2f)"
			% [Flights.effort(up, 2.0, 0.4, 0.0), Flights.effort(down, 2.0, 0.4, 0.0)])
	quit(0 if _fails == 0 else 1)


## Straight along for four seconds, climbing [param up] as much as it goes.
func _flight(up: float) -> Flights.Flight:
	var w := Flights.Way.new()
	for k in 5:
		w.pts.append(Vector3(0.4 * float(k), 0.4 * up * float(k), 0.0))
		w.paces.append(1.0)
	return Flights.flown(w, 0.0, 0.5)
