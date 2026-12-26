extends "res://tests/unit_ok_case.gd"

## clear_way_unit - an eye going round a place kept clear of what stands about it ([ClearWay]).
##
## - With nothing standing it goes as steeply as it says.
## - A tower in its way lifts it over: at every place along the way the eye is over what stands there and near there (CONTROL:
##   as it says, it would be inside).
## - It has risen well before it is there and comes down well after, and never by much from one place to the next (CONTROL: asked
##   for each place alone, it would jump).
## - What stands behind the place, and what the place itself stands in, lifts nothing.
## - One drawing out fast is not lifted for what stands at another size than it is at yet (control: drawing out slowly, it is by
##   then), and is over it when it comes to it.
## - A long thing is in the way where it stands, not beside its end (control: across it, it is).
## - A speck hung in the air lifts nothing (control: a thing of some size hung there does).
## - It never goes steeper than [constant ClearWay.STEEPEST].

const N := 241


func _init() -> void:
	# (once round, 1 m off, 40 degrees up)
	var way := func(x: float) -> Array: return [1.0, x * TAU, 40.0]
	var bare := ClearWay.new(Vector3.ZERO, 1.0, 1.0, 40.0)
	_ok(_most(bare.lifts(N, way)) == 0.0, "nothing standing, nothing lifted")
	# (a tower where the eye goes a third of the way round)
	var at := Vector3(sin(TAU / 3.0), 0.0, cos(TAU / 3.0)) * cos(deg_to_rad(40.0))
	var half := Vector3(0.05, 0.0, 0.05)
	var clear := ClearWay.new(Vector3.ZERO, 1.0, 1.0, 40.0)
	clear.add(at - half, at + half + Vector3.UP * 0.8)
	var lifts := clear.lifts(N, way)
	var inside := 0
	var inside_bare := 0
	for k in N:
		var a := float(k) / (N - 1) * TAU
		for lift: float in [lifts[k], 0.0]:
			var up := deg_to_rad(40.0 + lift)
			var eye := Vector3(sin(a) * cos(up), sin(up), cos(a) * cos(up))
			var hit := absf(eye.x - at.x) < 0.1 and absf(eye.z - at.z) < 0.1 and eye.y < 0.85
			inside += int(hit and lift == lifts[k])
			inside_bare += int(hit and lift == 0.0)
	_ok(inside == 0 and inside_bare > 0, "over the tower (%d inside), CONTROL: as it says it is in it (%d)"
		% [inside, inside_bare])
	var jump := 0.0
	for k in N - 1:
		jump = maxf(jump, absf(lifts[k + 1] - lifts[k]))
	var alone := 0.0
	var was := 40.0
	for k in N:
		var now := clear.steep_at(1.0, float(k) / (N - 1) * TAU, 40.0)
		alone = maxf(alone, absf(now - was))
		was = now
	_ok(jump < 2.0 and alone > jump * 4.0, "eased (%.2f degrees at most from one place to the next), CONTROL: %.1f"
		% [jump, alone])
	_ok(lifts[N / 3 - 8] > 1.0 and lifts[N * 2 / 3] == 0.0, "risen before it is there, level again across from it")
	# (a ring of towers a meter off: from a thousandth of that to ten times it, and from half of it to twice)
	var ring := ClearWay.new(Vector3.ZERO, 0.001, 10.0, 40.0)
	for k in 24:
		var p := Vector3(sin(TAU * k / 24.0), 0.0, cos(TAU * k / 24.0)) * 0.75
		ring.add(p - half, p + half + Vector3.UP * 0.9)
	var fast := ring.lifts(N, func(x: float) -> Array: return [0.001 * pow(10000.0, x), 0.0, 40.0])
	var slow := ring.lifts(N, func(x: float) -> Array: return [0.5 * pow(4.0, x), 0.0, 40.0])
	var there := func(from: float, by: float, off: float) -> int: return roundi(log(off / from) / log(by) * (N - 1))
	_ok(fast[there.call(0.001, 10000.0, 0.15)] < 0.5 and fast[there.call(0.001, 10000.0, 1.0)] > 8.0,
		"past small things fast it is lifted for them alone (%.1f), and over the towers at them (%.1f)"
			% [fast[there.call(0.001, 10000.0, 0.15)], fast[there.call(0.001, 10000.0, 1.0)]])
	_ok(slow[there.call(0.5, 4.0, 0.75)] > 8.0, "CONTROL: slowly, it is risen before it is there (%.1f)"
		% slow[there.call(0.5, 4.0, 0.75)])
	# (a house four meters long and a tenth deep, its near side half a meter behind the place)
	var house := ClearWay.new(Vector3.ZERO, 0.1, 10.0, 40.0)
	house.add(Vector3(-2.0, 0.0, -0.6), Vector3(2.0, 1.0, -0.5))
	_ok(house.steep_at(0.6, 0.0, 40.0) == 40.0 and house.steep_at(0.6, PI, 40.0) > 50.0,
		"a long house is not in the way before it, CONTROL: on its own side it is")
	var hung := ClearWay.new(Vector3.ZERO, 1.0, 1.0, 40.0)
	hung.add(at + Vector3.UP * 0.9 - Vector3.ONE * 0.01, at + Vector3.UP * 0.9 + Vector3.ONE * 0.01)
	var speck := _most(hung.lifts(N, way))
	hung.add(at + Vector3.UP * 0.9 - Vector3.ONE * 0.1, at + Vector3.UP * 0.9 + Vector3.ONE * 0.1)
	_ok(speck == 0.0 and _most(hung.lifts(N, way)) > 5.0, "a speck in the air lifts nothing, CONTROL: a thing of some size does")
	var held := ClearWay.new(Vector3.ZERO, 1.0, 1.0, 40.0)
	held.add(Vector3(-0.3, 0.0, -0.3), Vector3(0.3, 2.0, 0.3))
	_ok(_most(held.lifts(N, way)) == 0.0, "what the place stands in is what is looked at")
	var wall := ClearWay.new(Vector3.ZERO, 1.0, 1.0, 40.0)
	wall.ground(func(_x: float, z: float) -> float: return 50.0 if z > 0.4 else 0.0)
	_ok(_most(wall.lifts(N, way)) <= ClearWay.STEEPEST - 40.0 + 0.01 and _most(wall.lifts(N, way)) > 20.0,
		"a cliff lifts it, never past the steepest")
	print("clear_way_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _most(of: PackedFloat32Array) -> float:
	var out := 0.0
	for v in of:
		out = maxf(out, v)
	return out
