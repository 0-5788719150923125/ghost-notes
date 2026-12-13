extends "res://tests/unit_ok_case.gd"

## wires_unit - the cords that run where they always run ([Wires]), each way by its numbers.
##
## - A sagging wire ends where it is told, hangs in its middle and lies on the top (CONTROL: with no top under it, it goes lower).
## - A coil begins and ends on its points and goes round as often as it has turns.
## - A rising wire ends as high as it is told, behind its thing.
## - A wire from a thing that does not stand has no path.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=wires_unit`)


func _init() -> void:
	var a := Vector3(-0.3, 0.9, 0.0)
	var b := Vector3(0.3, 0.9, 0.1)
	var hung := Wires.sagging(a, b, 0.2, 0.8)
	var free := Wires.sagging(a, b, 0.2, -INF)
	_ok(hung[0].is_equal_approx(a) and hung[-1].is_equal_approx(b) and is_equal_approx(_low(hung), 0.8)
		and is_equal_approx(_low(free), 0.7),
		"a wire hangs and lies on the top (CONTROL: with none under it, it goes lower)")
	var coil := Wires.coiled(a, b, 6.0, 0.02, 0.0, 400)
	var over := 0
	for i in range(1, coil.size()):
		var was := coil[i - 1].x - lerpf(a.x, b.x, float(i - 1) / 399.0)
		var now := coil[i].x - lerpf(a.x, b.x, float(i) / 399.0)
		over += int(was > -1e-6 and now <= -1e-6)
	_ok(coil[0].is_equal_approx(a) and coil[-1].distance_to(b) < 1e-4 and over == 6,
		"a coil goes round as often as it has turns (%d)" % over)
	var up := Wires.rising(a, 2.5, Wires.row_of({"way": "rise", "from": "x/y", "lean": 0.4}), 20)
	_ok(is_equal_approx(up[-1].y, 2.5) and absf(up[-1].z + 0.4) < 1e-4, "a wire rises as high as it is told, behind its thing")
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, null, Vector3.ZERO)
	_ok(Wires.path(Wires.row_of({"way": "sag", "from": "a/b", "to": "c/d"}), on, {}, 2.5).is_empty(),
		"a wire from nothing has no path")
	print("wires_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _low(way: PackedVector3Array) -> float:
	var out := INF
	for p in way:
		out = minf(out, p.y)
	return out
