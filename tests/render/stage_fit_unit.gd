extends "res://tests/unit_ok_case.gd"

## stage_fit_unit - when the stage's pixels follow the room it is shown in ([StageFit]): once it is still, never as it moves.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=stage_fit_unit`)
##
## - A room moving at every frame for ten seconds sizes the stage at none of them, and once after it stops. Control: one that
##   never moved sizes it never.
## - A pause shorter than [constant StageFit.STILL_S] is not the end of a drag.
## - Frames half a second long still wait [constant StageFit.STILL_FRAMES] of them: the time alone is over at the first.
## - Sized for another reason meanwhile, nothing is left to do.

const FRAME := 1.0 / 60.0


func _initialize() -> void:
	print("stage_fit_unit")
	var fit := StageFit.new()
	_ok(_played(fit, 60, FRAME) == 0, "the control: a room that never moved sizes nothing")
	var during := 0
	for i in 600:
		fit.moved()
		fit.moved()
		during += 1 if fit.step(FRAME) else 0
	_ok(during == 0, "ten seconds of a drag size nothing (%d)" % during)
	var after := _played(fit, 120, FRAME)
	_ok(after == 1, "stopped, the stage is sized once (%d)" % after)
	fit.moved()
	var paused := _played(fit, int(StageFit.STILL_S / FRAME) - 2, FRAME)
	fit.moved()
	_ok(paused == 0 and not fit.step(FRAME), "a pause shorter than the wait is not the end of a drag")
	_played(fit, 120, FRAME)
	fit.moved()
	var slow := _played(fit, StageFit.STILL_FRAMES - 1, 0.5)
	_ok(slow == 0 and fit.step(0.5), "slow frames are waited for by count, not by time alone")
	fit.moved()
	fit.fitted()
	_ok(_played(fit, 120, FRAME) == 0, "sized for another reason, nothing is left to do")
	print("stage_fit_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(1 if _fails > 0 else 0)


## How many of [param n] frames, [param delta] seconds each, size the stage.
func _played(fit: StageFit, n: int, delta: float) -> int:
	var out := 0
	for i in n:
		out += 1 if fit.step(delta) else 0
	return out
