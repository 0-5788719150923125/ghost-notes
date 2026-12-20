extends "res://tests/unit_ok_case.gd"
## Great mountains: few of the land's places stand high, what is high climbs out of a long foot, the one placed is the greatest
## and stands where it is said, and the same seed draws the same ones. Control: a share of none leaves only the swells.

const MANY := 90


func _init() -> void:
	var m := Massifs.of(7, 0.6, 0.45, Vector2(1.5, -0.5))
	var high := 0
	var low := 0
	var top := 0.0
	var top_at := Vector2.ZERO
	for j in MANY:
		for i in MANY:
			var p := Vector2(i, j) / 15.0 - Vector2(3.0, 3.0)
			var h := m.at(p)
			high += int(h > 0.5)
			low += int(h < 0.12)
			if h > top:
				top = h
				top_at = p
	var all := float(MANY * MANY)
	_ok(high / all < 0.06 and high > 0, "little of the land stands high: %.3f of it" % (high / all))
	_ok(low / all > 0.4, "...and much of it sweeps low: %.2f" % (low / all))
	_ok(top_at.distance_to(Vector2(1.5, -0.5)) < 0.15 and top > 0.8, "the greatest stands where it is placed: %s, %.2f"
		% [top_at, top])
	# half as high a fraction of the way down, its foot far past that
	var near := 0.0
	var foot := 0.0
	for k in 24:
		var way := Vector2.from_angle(TAU * k / 24.0)
		near += m.at(Vector2(1.5, -0.5) + way * 0.12) / 24.0
		foot += m.at(Vector2(1.5, -0.5) + way * 0.5) / 24.0
	_ok(near > foot * 3.0 and foot > 0.02, "it climbs out of a long foot: %.2f near its peak, %.2f on its foot" % [near, foot])
	_ok(is_equal_approx(m.at(Vector2(0.3, 0.9)), Massifs.of(7, 0.6, 0.45, Vector2(1.5, -0.5)).at(Vector2(0.3, 0.9))),
		"one seed, one range")
	var none := Massifs.of(7, 0.6, 0.0)
	var most := 0.0
	for k in 400:
		most = maxf(most, none.at(Vector2(k % 20, k / 20) * 0.3))
	_ok(most <= Massifs.SWELL, "control: none drawn, only the swells: %.3f" % most)
	quit(1 if _fails > 0 else 0)
