extends "res://tests/unit_case.gd"

## Does a thing go its way over a set ([CarryWays]; next/formats_as_data.md)? Each item names its control, which must fail the
## assertion.
##
## - A carry ([method CarryWays.carry]) starts and ends where its ends are, and rises straight up out of where it stood before it
##   goes across, never lower than it is carried over (control: carried over nothing higher, it does not rise first).
## - The lowest way that clears ([method CarryWays.route]) takes the straightest bend as low as clears (control: where nothing
##   clears, it goes straight at its most).
## - A thing held before the eye ([method CarryWays.held_before]) is as it is held where that clears, else drawn in along its line
##   from the eye no nearer than it may be (control: where nothing clears, as it is held).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=carry_ways_unit`)

var _fails := 0


func _init() -> void:
	_carried()
	_routed()
	_held()
	print("carry_ways_unit: %s (%d failures)" % ["ALL OK" if _fails == 0 else "FAILED", _fails])
	quit(1 if _fails > 0 else 0)


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails += 1
		print("  FAIL: " + what)


func _carried() -> void:
	var a := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0))
	var b := Transform3D(Basis.IDENTITY, Vector3(1.0, 0.0, 0.0))
	var over := Vector3(0.5, 0.2, 0.0)
	var start := CarryWays.carry(a, b, 0.0, over).origin
	var end := CarryWays.carry(a, b, 1.0, over).origin
	var early := CarryWays.carry(a, b, CarryWays.RISE * 0.9, over).origin
	_ok(start.is_equal_approx(a.origin) and end.is_equal_approx(b.origin) and early.y > 0.05 and absf(early.x) < 0.02,
		"a carry rises straight up out of where it stood, and ends where it goes (%s %s %s)" % [start, end, early])
	var flat := CarryWays.carry(a, b, CarryWays.RISE * 0.9, Vector3(0.5, -0.1, 0.0)).origin
	_ok(flat.x > 0.05, "control: carried over nothing higher, it goes across at once (%s)" % flat)


func _routed() -> void:
	var home := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var held := Transform3D(Basis.IDENTITY, Vector3(0.4, 0.3, 0.2))
	var ways := CarryWays.vias(home.origin, held.origin, 0.25)
	var low := CarryWays.route(home, held, ways, Vector2(0.05, 0.45), func(_via: Vector3, over: float) -> bool: return over >= 0.12)
	_ok(is_equal_approx(low.x, ways[0].x) and absf(low.y - 0.12) < 0.011,
		"the straightest way, as low as clears (%s)" % low)
	var none := CarryWays.route(home, held, ways, Vector2(0.05, 0.45), func(_via: Vector3, _over: float) -> bool: return false)
	_ok(is_equal_approx(none.y, 0.45), "control: nothing clears, straight at its most (%s)" % none)


func _held() -> void:
	var eye := Transform3D(Basis.IDENTITY, Vector3.ZERO)
	var local := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.4))
	var free := CarryWays.held_before(eye, local, func(_xf: Transform3D) -> bool: return true, 0.45)
	var near := CarryWays.held_before(eye, local, func(xf: Transform3D) -> bool: return xf.origin.z > -0.3, 0.45)
	_ok(free.origin.is_equal_approx(local.origin) and near.origin.z > -0.3 and near.origin.z <= -0.4 * 0.45 + 0.001,
		"held as it is where that clears, else drawn in along its line (%s %s)" % [free.origin, near.origin])
	var blocked := CarryWays.held_before(eye, local, func(_xf: Transform3D) -> bool: return false, 0.45)
	_ok(blocked.origin.is_equal_approx(local.origin), "control: nothing clears, as it is held (%s)" % blocked.origin)
