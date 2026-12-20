extends "res://tests/unit_ok_case.gd"

## Where what grows is gathered (src/geometry/gathered.gd): a unit of tests/geometry/geometry_units_check.gd
## (`-- --only=gathered_unit`)
##
## - A good share of a land is open and a good share thick, and near places agree (control: places a heart's width apart do not).
## - All round one heart share its number.


func _init() -> void:
	var open := 0
	var thick := 0
	var near := 0.0
	var far := 0.0
	var agree := 0
	var asked := 0
	const N := 60
	for j in N:
		for i in N:
			var p := Vector2(i, j) * 23.0 - Vector2.ONE * 690.0
			var g := Gathered.at(p, 90.0)
			open += int(g.x <= 0.02)
			thick += int(g.x >= 0.5)
			var by := Gathered.at(p + Vector2(1.0, 0.0), 90.0)
			near += absf(by.x - g.x)
			far += absf(Gathered.at(p + Vector2(95.0, 40.0), 90.0).x - g.x)
			if g.x > 0.5:
				asked += 1
				agree += int(by.y == g.y)
	_ok(open > N * N / 5 and thick > N * N / 12, "open ground and thick of it: %d and %d of %d" % [open, thick, N * N])
	_ok(near < far * 0.25, "near places agree, CONTROL: places apart do not: %.0f, %.0f" % [near, far])
	_ok(agree > asked * 0.9, "what stands together is of one kind: %d of %d" % [agree, asked])
	quit(1 if _fails > 0 else 0)
