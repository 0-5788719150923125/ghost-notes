extends "res://tests/unit_ok_case.gd"

## hull_unit - an outline made ready ([Hull]) answers as separating axes reckoned plainly do:
##
## - THE SAME MOVE, TO THE BIT: 40 seeded convex outlines of 5 to 30 points (some with a closing point repeating the first), each
##   met by 200 cards in turn - near it, over it, turned any way, pushed a way or none - give the move the plain reckoning gives,
##   every time, some clear of it and some over it (CONTROL: the plain move without its 0.4 mm of clearance differs for every
##   card over an outline).
## - WHAT IT REMEMBERS CHANGES NO ANSWER: a card over an outline asked straight after one clear of it (the axis that parted that
##   one tried first) is moved as it is when asked of an outline just made.
##
##   a unit of tests/geometry/geometry_units_check.gd (`-- --only=hull_unit`)


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261
	var off := 0
	var clear := 0
	var over := 0
	var bare_same := 0
	var fresh_off := 0
	var after_clear := 0
	for o in 40:
		var outline := _outline(rng, o % 3 == 0)
		var hull := Hull.of(outline)
		var was_clear := false
		for k in 200:
			var card := _card(Vector2(rng.randf_range(-0.2, 0.2), rng.randf_range(-0.2, 0.2)), rng.randf_range(0.0, TAU))
			var dir := Vector2.ZERO if k % 4 == 0 else Vector2.from_angle(rng.randf_range(0.0, TAU)) * rng.randf_range(0.001, 0.3)
			var plain := _plain(card, outline, dir, 0.0004)
			var got := hull.push_out(card, dir)
			off += 1 if got != plain else 0
			if plain == Vector2.ZERO:
				clear += 1
			else:
				over += 1
				bare_same += 1 if _plain(card, outline, dir, 0.0) == got else 0
				if was_clear:
					after_clear += 1
					fresh_off += 1 if Hull.of(outline).push_out(card, dir) != got else 0
			was_clear = plain == Vector2.ZERO
	_ok(off == 0 and clear > 1000 and over > 1000,
		"8000 cards met by 40 outlines are moved as the plain reckoning moves them: %d differ (%d clear, %d over)" % [off, clear,
		over])
	_ok(bare_same == 0, "CONTROL: without its clearance the plain move differs for every card over an outline (%d the same)"
		% bare_same)
	_ok(fresh_off == 0 and after_clear > 100,
		"a card over an outline, asked after one clear of it, is moved as an outline just made moves it (%d asked, %d differ)"
		% [after_clear, fresh_off])
	quit(1 if _fails > 0 else 0)


## A convex outline of 5 to 30 points round the middle, 4 to 18 cm across; [param closed], its first point again at its end.
static func _outline(rng: RandomNumberGenerator, closed: bool) -> PackedVector2Array:
	var n := rng.randi_range(5, 30)
	var angles := PackedFloat32Array()
	for i in n:
		angles.append(rng.randf_range(0.0, TAU))
	angles.sort()
	var r := Vector2(rng.randf_range(0.02, 0.09), rng.randf_range(0.02, 0.09))
	var mid := Vector2(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.05, 0.05))
	var out := PackedVector2Array()
	for a in angles:
		out.append(mid + Vector2(cos(a), sin(a)) * r)
	if closed:
		out.append(out[0])
	return out


## A card's corners, 6.3 by 8.8 cm, its middle at [param mid], turned [param yaw].
static func _card(mid: Vector2, yaw: float) -> PackedVector2Array:
	var ax := Vector2(cos(yaw), -sin(yaw)) * 0.0315
	var az := Vector2(sin(yaw), cos(yaw)) * 0.044
	return PackedVector2Array([mid - ax - az, mid + ax - az, mid + ax + az, mid - ax + az])


## The move by separating axes reckoned plainly: every edge of both, each outline's extent along it, [param room] of clearance.
static func _plain(a: PackedVector2Array, b: PackedVector2Array, dir: Vector2, room: float) -> Vector2:
	var d := dir.normalized() if dir.length() > 1e-6 else Vector2.ZERO
	var need := INF
	var least := INF
	var least_ax := Vector2.ZERO
	for p: PackedVector2Array in [a, b]:
		for i in p.size():
			var e := p[(i + 1) % p.size()] - p[i]
			if e.length_squared() < 1e-12:
				continue
			var ax := Vector2(-e.y, e.x).normalized()
			var ra := Geo.span(a, ax)
			var rb := Geo.span(b, ax)
			var o := minf(ra.y, rb.y) - maxf(ra.x, rb.x)
			if o <= 0.0:
				return Vector2.ZERO
			if o < least:
				least = o
				least_ax = ax * (1.0 if ra.x + ra.y > rb.x + rb.y else -1.0)
			var k := d.dot(ax)
			if absf(k) > 1e-4:
				var sep := (rb.y - ra.x) / k if k > 0.0 else (rb.x - ra.y) / k
				if sep >= 0.0:
					need = minf(need, sep)
	if need < INF:
		return d * (need + room)
	return least_ax * (least + room)
