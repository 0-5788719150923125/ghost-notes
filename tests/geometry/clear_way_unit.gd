extends "res://tests/unit_ok_case.gd"

## clear_way_unit - an eye going round a place kept clear of what stands about it ([ClearWay]).
##
## - With nothing standing it goes as steeply as it says.
## - A tower in its way lifts it over: at every place along the way the eye is over what stands there and near there (CONTROL:
##   as it says, it would be inside).
## - It has risen well before it is there and comes down well after, and never by much from one place to the next (CONTROL: asked
##   for each place alone, it would jump).
## - What stands behind the place, and what the place itself stands in, lifts nothing.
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
