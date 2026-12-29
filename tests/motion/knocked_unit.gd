extends "res://tests/unit_ok_case.gd"

## A camera's snap played as a knock (src/motion/knocked.gd): a unit of tests/motion/motion_units_check.gd
## (`-- --only=knocked_unit`)
##
## - a run of shots whose aim jumps once is found to snap there, and only there; a steady turn is no snap. Control: the jump
##   unknocked moves its aim more in one frame than a camera turns.
## - told that jump is a cut, there is no snap in it, and what follows a cut is as it was drawn from its first frame; a snap just
##   before a cut is not felt past it. Control: told of no cut, it is knocked there.
## - knocked, no frame turns its aim as far as the snap did; it dips at the knock, swings past where it goes, and settles there.


func _init() -> void:
	_found()
	_knocked()
	_cut()
	print("knocked_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


# Shots from the origin turning 0.1 radians a second, jumping 0.8 to the left at 5 s.
static func _shot(t: float) -> EyeShot:
	var yaw := 0.1 * t - (0.8 if t >= 5.0 else 0.0)
	return EyeShot.of(Vector3.ZERO, Vector3(sin(yaw), -0.1, cos(yaw)) * 10.0, 50.0)


static func _yaw(s: EyeShot) -> float:
	var d := s.at - s.eye
	return atan2(d.x, d.z)


func _found() -> void:
	var snaps := Knocked.found(_shot, 0.0, 10.0)
	_ok(snaps.size() == 2 and absf(snaps[0].x - 5.0) < 0.05 and absf(snaps[0].z + 0.8) < 0.01, "the one jump is found: %s"
		% snaps)
	var steady := Knocked.found(func(t: float) -> EyeShot: return _shot(minf(t, 4.9)), 0.0, 10.0)
	_ok(steady.is_empty(), "a steady turn is no snap")


func _knocked() -> void:
	var snaps := Knocked.found(_shot, 0.0, 10.0)
	var raw_most := 0.0
	var most := 0.0
	var lowest := 0.0
	var furthest := 0.0
	var was := Knocked.over(_shot(4.0), 4.0, snaps)
	var raw_was := _shot(4.0)
	for i in range(1, 300):
		var t := 4.0 + i / 60.0
		var now := Knocked.over(_shot(t), t, snaps)
		most = maxf(most, absf(wrapf(_yaw(now) - _yaw(was), -PI, PI)))
		raw_most = maxf(raw_most, absf(wrapf(_yaw(_shot(t)) - _yaw(raw_was), -PI, PI)))
		lowest = minf(lowest, (now.at - now.eye).normalized().y - (_shot(t).at - _shot(t).eye).normalized().y)
		furthest = minf(furthest, _yaw(now) - _yaw(_shot(t)))
		was = now
		raw_was = _shot(t)
	_ok(raw_most > 0.5, "control: unknocked it snaps %.2f in a frame" % raw_most)
	_ok(most < 0.1, "knocked, the most a frame turns is %.3f" % most)
	_ok(lowest < -0.02, "it dips at the knock (%.3f)" % lowest)
	_ok(furthest < -0.05, "it swings past where it goes (%.3f)" % furthest)
	var settled := Knocked.over(_shot(9.0), 9.0, snaps)
	_ok(settled.at.distance_to(_shot(9.0).at) < 1e-4, "it settles where it goes")


func _cut() -> void:
	_ok(Knocked.found(_shot, 0.0, 10.0, PackedFloat32Array([5.0])).is_empty(), "a jump told for a cut is no snap")
	_ok(Knocked.found(_shot, 0.0, 10.0, PackedFloat32Array([3.0])).size() == 2, "...another place's cut hides none")
	var snaps := Knocked.found(_shot, 0.0, 10.0, PackedFloat32Array([5.6]))
	var just := _shot(5.61)
	_ok(snaps.size() == 2 and Knocked.over(just, 5.61, snaps).at.distance_to(just.at) < 1e-5,
		"one before a cut is not felt past it")
	_ok(Knocked.over(just, 5.61, Knocked.found(_shot, 0.0, 10.0)).at.distance_to(just.at) > 0.01,
		"CONTROL: with no cut it is still ringing there")
