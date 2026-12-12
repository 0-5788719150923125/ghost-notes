extends "res://tests/unit_ok_case.gd"

## reach_unit - a chain of hinges and slides solved for where its tip should be ([Reach]), a desk lamp's (a base that swivels, two
## arms of 22 and 18 cm, a shade) and a crane's with a slide in it:
##
## - THE TIP ENDS WHERE IT SHOULD, every joint inside its range, at each of twelve points over a page (control: the elbow held to
##   its last five degrees, the same points are not reached).
## - OUT OF REACH SAYS SO: a point 60 cm off gives no values (control: 30 cm off does).
## - THE START DECIDES THE BEND: from a pose folded the one way and from one folded the other, the elbow stands on either side of
##   the line from base to tip (control: from the same start twice, the same side).
## - A SLIDE MOVES BY ITS AXIS: its value is the axis taken that many times.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=reach_unit`)

const TIP := Vector3(0.0, 0.02, 0.45)


static func _lamp(elbow := Vector2(-150.0, 150.0)) -> Array:
	return [{"slide": false, "at": Vector3(0, 0.03, 0), "axis": Vector3.UP, "range": Vector2(-170, 170)},
		{"slide": false, "at": Vector3(0, 0.03, 0), "axis": Vector3.LEFT, "range": Vector2(0, 120)},
		{"slide": false, "at": Vector3(0, 0.03, 0.22), "axis": Vector3.LEFT, "range": elbow},
		{"slide": false, "at": Vector3(0, 0.03, 0.40), "axis": Vector3.LEFT, "range": Vector2(-120, 120)}]


func _init() -> void:
	var start := PackedFloat32Array([0, 60, -80, -20])
	var lamp := _lamp()
	var near := 0
	var ranged := 0
	var stiff := 0
	var n := 0
	for x: float in [-0.2, 0.0, 0.2]:
		for z: float in [0.12, 0.24]:
			for y: float in [0.16, 0.26]:
				n += 1
				var to := Vector3(x, y, z)
				var got := Reach.solved(lamp, TIP, to, start)
				if not got.is_empty():
					near += int(Reach.points(lamp, TIP, got)[4].distance_to(to) <= Reach.NEAR)
					ranged += int(range(4).all(func(i: int) -> bool:
						var span: Vector2 = lamp[i]["range"]
						return got[i] >= span.x and got[i] <= span.y))
				stiff += int(not Reach.solved(_lamp(Vector2(-5, 0)), TIP, to, start).is_empty())
	_ok(near == n and ranged == n, "the tip ends at each point over the page, every joint in its range (%d, %d of %d)" % [near, ranged, n])
	_ok(stiff < n, "control: an elbow held to its last five degrees does not reach them all (%d of %d)" % [stiff, n])
	_ok(Reach.solved(lamp, TIP, Vector3(0.6, 0.1, 0.0), start).is_empty()
		and not Reach.solved(lamp, TIP, Vector3(0.3, 0.1, 0.0), start).is_empty(),
		"a point 60 cm off is out of reach (control: one 30 cm off is not)")

	var to := Vector3(0.0, 0.1, 0.3)
	var up := Reach.solved(lamp, TIP, to, start)
	var down := Reach.solved(lamp, TIP, to, PackedFloat32Array([0, 5, 80, -20]))
	var again := Reach.solved(lamp, TIP, to, start)
	_ok(up.size() == 4 and down.size() == 4 and up[2] < 0.0 and down[2] > 0.0 and again == up,
		"the pose it starts from decides which way the elbow bends (%s, %s; the same start, the same bend)" % [up, down])

	var crane := [{"slide": true, "at": Vector3.ZERO, "axis": Vector3(0, 0.01, 0), "range": Vector2(0, 50)},
		{"slide": false, "at": Vector3.ZERO, "axis": Vector3.UP, "range": Vector2(-180, 180)},
		{"slide": true, "at": Vector3.ZERO, "axis": Vector3(0, 0, 0.01), "range": Vector2(0, 30)}]
	var lifted := Reach.solved(crane, Vector3(0, 0, 0.1), Vector3(0.2, 0.35, 0.0), PackedFloat32Array([0, 0, 0]))
	_ok(lifted.size() == 3 and absf(lifted[0] - 35.0) < 0.3 and absf(lifted[2] - 10.0) < 0.3,
		"a slide moves by its axis for each one of its value (%s)" % lifted)
	print("reach_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)
