extends "res://tests/unit_ok_case.gd"

## stick_poses_unit - a stick taken up, tapped and held up ([StickPoses]): a conductor's baton, half a meter long.
##
## - Taken up it begins where it lies and ends at its work, its grip over the line between them on the way and never under either
##   (control: with no arc it keeps to the line); put down, the same way back.
## - It taps as often as the row says, its far end on the spot, never under it and never leaping there, its point over it.
## - Held up, its point is toward the eye and its body behind it, off the eye's line by as much as the row says (control: none, on
##   the line).
## - A pose is eased into and out of inside its time.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=stick_poses_unit`)

const BATON := {"take": {"secs": 1.0}, "tap": {"flip": 0.5, "times": 4, "rise": 0.05},
	"show": {"rise": 0.0, "off": 0.5}}
const LONG := 0.5
const TAKEN := {"label": "A baton", "blurb": "Taken up by its grip.", "grip": [0.0, 0.1, 0.0],
	"keys": [{"at": 1.0, "ease": "linear", "goes": [0.25, 1.0], "turns": [0.05, 0.5], "arc": 0.3, "high": [0.4, 0.55]}]}


func _init() -> void:
	var baton := StickPoses.new(BATON)
	baton.long = LONG
	_ok(baton.take_secs == 1.0 and baton.put_after == StickPoses.new().put_after and baton.times == 4,
		"what a row leaves out is the schema's")
	var lying := Pen.frame(Vector3(0.4, 0.01, 0.2), Vector3(1.0, 0.0, 0.2))
	var held := Pen.frame(Vector3(0.0, 0.3, 0.0), Vector3(0.1, 1.0, 0.3))
	var low := TAKEN.duplicate(true)
	low["keys"][0]["arc"] = 0.0
	var arced := CarryWays.Way.new(TAKEN)
	var flat := CarryWays.Way.new(low)
	var top := 0.0
	var line := 0.0
	var lowest := INF
	for i in 101:
		var u := float(i) / 100.0
		var grip := CarryWays.between(arced, u, lying, held) * Vector3(0.0, 0.1, 0.0)
		top = maxf(top, grip.y)
		lowest = minf(lowest, grip.y)
		line = maxf(line, (CarryWays.between(flat, u, lying, held) * Vector3(0.0, 0.1, 0.0)).y)
	_ok(CarryWays.between(arced, 0.0, lying, held).is_equal_approx(lying)
		and CarryWays.between(arced, 1.0, lying, held).origin.distance_to(held.origin)
		< 1e-4
		and CarryWays.between(arced, 1.0, lying, held).basis.y.distance_to(held.basis.y) < 1e-3, "from where it lies to its work")
	_ok(top > line + 0.02 and lowest >= 0.0099, "carried in an arc, never under where it lay (%.2f m; control: no arc, %.2f)"
		% [top, line])
	var spot := Vector3(0.2, 0.1, -0.1)
	var touches := 0
	var under := INF
	var was := 0.0
	var leap := 0.0
	var over := true
	for i in 3001:
		var xf := baton.tapping(spot, 4.0 * float(i) / 3000.0, 4.0)
		var end := xf * Vector3(0.0, LONG, 0.0)
		under = minf(under, end.y - spot.y)
		over = over and xf.origin.y > end.y
		var on := end.y - spot.y
		if on < 0.012 and was >= 0.012:
			touches += 1
		leap = maxf(leap, absf(on - was) if i > 0 else 0.0)
		was = on
	_ok(leap < 0.01, "and never leaps there (%.4f m in a frame at the most)" % leap)
	_ok(touches == 4 and under >= -1e-5 and over,
		"its far end comes down on the spot, its point over it (%d times, %.4f m at the lowest)" % [touches, under])
	var eye := Vector3(0.0, 1.0, 2.0)
	var line_off := func(row: Dictionary) -> float:
		var xf := StickPoses.new({"show": row}).shown(Vector3.ZERO, eye)
		return rad_to_deg(xf.basis.y.angle_to((xf.origin - eye).normalized()))
	var off: float = line_off.call(BATON["show"])
	var on_line: float = line_off.call({"rise": 0.0, "off": 0.0})
	_ok(off > 10.0 and off < 45.0 and on_line < 0.1, "held up, its body is behind its point (%.0f degrees off; control %.1f)"
		% [off, on_line])
	_ok(StickPoses.into(1.0, 1.0, 4.0, 0.5) == 0.0 and StickPoses.into(2.0, 1.0, 4.0, 0.5) == 1.0
		and StickPoses.into(4.0, 1.0, 4.0, 0.5) == 0.0
		and absf(StickPoses.into(1.25, 1.0, 4.0, 0.5) - 0.5) < 1e-6, "eased in and out inside its time")
	quit(0 if _fails == 0 else 1)
