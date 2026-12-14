extends "res://tests/unit_ok_case.gd"

## Moving air over a patch (src/motion/breeze.gd): a unit of tests/motion/motion_units_check.gd (`-- --only=breeze_unit`)
##
## - it goes the way it is told, as hard as it blows; its eddies are no one way. Control: where nothing blows there is no push.
## - it rises faster than it dies.
## - a gust gets to the far side later than to the near one, from the side it is sent from, and is then gone.
## - read between its probes it has no steps.
## - the same seed is the same air.
## - another kind of thing in it, beside a sheet of cloth: sparks from a fire, that rise and are carried off.

const DT := 1.0 / 60.0
const PATCH := Rect2(-0.8, -0.5, 1.6, 1.0)


func _init() -> void:
	_blows()
	_gusts()
	_smooth()
	_sparks()
	print("breeze_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _air(sv := 3) -> Breeze:
	var air := Breeze.new(sv, 2.3, 0.08)
	air.over(PATCH, Vector2i(8, 6))
	return air


func _run(air: Breeze, seconds: float) -> void:
	for i in roundi(seconds / DT):
		air.step(DT)


func _mean(air: Breeze) -> Vector3:
	var sum := Vector3.ZERO
	for i in 100:
		sum += air.at(Vector3(-0.8 + 0.16 * float(i % 10), -0.5 + 0.1 * float(i / 10), 0.0)) / 100.0
	return sum


func _blows() -> void:
	var air := _air()
	_run(air, 1.0)
	_ok(air.at(Vector3(0.1, 0.1, 0.0)) == Vector3.ZERO, "control: where nothing blows there is no push")
	air.way = Vector2(-1.0, 0.0)
	air.to_blow = 1.0
	_run(air, 1.0)
	var risen := air.blows
	_ok(_mean(air).x < -0.4 and absf(_mean(air).z) < 0.6, "it goes the way it is told (%s)" % _mean(air))
	_run(air, 8.0)
	var most := air.blows
	air.to_blow = 0.0
	_run(air, 1.0)
	_ok(risen > 0.7 and air.blows > most * 0.5, "it rises faster than it dies (%.2f up in a second, %.2f left after one)"
		% [risen, air.blows])
	var other := _air()
	other.to_blow = 0.5
	var same := _air()
	same.to_blow = 0.5
	var third := _air(4)
	third.to_blow = 0.5
	_run(other, 0.5)
	_run(same, 0.5)
	_run(third, 0.5)
	var p := Vector3(0.2, 0.1, 0.0)
	_ok(other.at(p) == same.at(p) and other.at(p) != third.at(p), "the same seed is the same air, another is another")


func _gusts() -> void:
	var air := _air()
	var like := Breeze.Gust.new()
	like.way = -1.0
	like.pace = 2.0
	air.send(like, 0.5)
	var came := {}
	var hardest := 0.0
	for i in 600:
		air.step(DT)
		for x: float in [-0.6, 0.6]:
			var push := air.at(Vector3(x, 0.0, 0.0))
			hardest = maxf(hardest, push.z)
			if push.z > 0.3 and not came.has(x):
				came[x] = float(i) * DT
	_ok(came.size() == 2 and float(came[-0.6]) > float(came[0.6]) + 1.0, "a gust from the right gets to the left side later (%s)"
		% came)
	_ok(absf(hardest - 0.5) < 0.02 and air.gusts.is_empty(), "it pushes as hard as it was sent, and is then gone (%.2f)"
		% hardest)
	for i in 9:
		air.send(like)
	_ok(air.gusts.size() == Breeze.GUSTS_MOST, "no more are on their way at once than may be")


func _smooth() -> void:
	var air := _air()
	air.to_blow = 1.0
	_run(air, 3.0)
	var coarse := _largest(air, 2000)
	var fine := _largest(air, 8000)
	_ok(coarse > 0.01 and fine < coarse * 0.3,
		"between its probes, and past its edges, it has no steps (%.4f, and %.4f four times as close)" % [coarse, fine])


## The greatest change from one to the next of [param many] points across the patch.
func _largest(air: Breeze, many: int) -> float:
	var most := 0.0
	var was := air.at(Vector3(-1.0, -0.6, 0.0))
	for i in range(1, many + 1):
		var now := air.at(Vector3(-1.0, -0.6, 0.0).lerp(Vector3(1.0, 0.7, 0.0), float(i) / float(many)))
		most = maxf(most, now.distance_to(was))
		was = now
	return most


## Sparks rise by their own heat; the wind carries them off, and a gust scatters the ones it meets.
func _sparks() -> void:
	var off := PackedFloat32Array()
	for hard: float in [0.0, 0.8]:
		var air := _air()
		air.to_blow = hard
		air.way = Vector2(3.0, 0.0)
		_run(air, 4.0)
		var sparks := PackedVector3Array()
		for i in 20:
			sparks.append(Vector3(0.01 * float(i) - 0.1, 0.4, 0.0))
		for k in 60:
			air.step(DT)
			for i in sparks.size():
				sparks[i] += (air.at(sparks[i]) * 0.3 + Vector3(0.0, -0.5, 0.0)) * DT
		var mean := Vector3.ZERO
		for p in sparks:
			mean += p / 20.0
		_ok(mean.y < 0.2, "sparks from a fire rise")
		off.append(mean.x)
	_ok(absf(off[0] + 0.005) < 0.001 and off[1] > 0.1, "...straight up in still air, and off downwind in a wind (%s)" % off)
