extends "res://tests/unit_ok_case.gd"

## How high what stands reaches, smoothed, and a flight kept clear of it ([Skyline], [method Flights.kept_clear]): a unit of
## tests/world/world_units_check.gd (`-- --only=skyline_unit`)
##
## - over a tower the skyline is as high as its roof; far from it, the ground (control: a point well over the roof is left be).
## - a point that would go through the tower is lifted clear of its roof; one on its flank is swerved away from it too.
## - a flight met head on by a tower senses it a body's length off, climbing and banking round one side, and keeps clear all
##   along, its height changing smoothly (control: unkept, it goes through).

const TOWER_LO := Vector3(-0.05, 0.0, -0.05)
const TOWER_HI := Vector3(0.05, 0.3, 0.05)


func _init() -> void:
	var lows := PackedVector3Array([TOWER_LO, Vector3(0.6, 0.0, 0.6)])
	var highs := PackedVector3Array([TOWER_HI, Vector3(0.7, 0.1, 0.7)])
	var framed := AABB(Vector3(-1.0, 0.0, -1.0), Vector3(2.0, 0.3, 2.0))
	var sky := Skyline.of(lows, highs, framed, 0.0)
	_ok(sky.top_at(0.0, 0.0) > 0.27 and sky.top_at(-0.7, -0.7) < 0.01,
		"as high as the roof over it, the ground far off (%.3f, %.3f)"
		% [sky.top_at(0.0, 0.0), sky.top_at(-0.7, -0.7)])
	# (the little box at 0.6..0.7, as a street sign: under the blur it is all but gone, and the eye is still kept out of it)
	var in_sign := Vector3(0.66, 0.05, 0.62)
	var out_of := sky.kept_out(in_sign, 0.01)
	_ok(sky.top_at(in_sign.x, in_sign.z) < 0.1 + 0.01, "control: the blurred skyline keeps no eye out of a sign (%.3f)"
		% sky.top_at(in_sign.x, in_sign.z))
	_ok(out_of.z <= 0.6 - 0.01 + 1e-4 and is_equal_approx(out_of.x, in_sign.x) and is_equal_approx(out_of.y, in_sign.y),
		"an eye in a sign goes out of it the least way, by its room (%s)" % out_of)
	_ok(sky.kept_out(Vector3(-0.7, 0.05, -0.7), 0.01) == Vector3(-0.7, 0.05, -0.7), "control: where nothing stands it is left be")
	var by_sign := Vector3(0.65, 0.115, 0.65)
	_ok(CirclingPart.kept_out(EyeShot.of(by_sign, Vector3(0.65, 0.1, 0.67), 50.0, 0.0), sky).eye == by_sign
		and CirclingPart.kept_out(EyeShot.of(by_sign, Vector3(0.65, 0.1, 1.67), 50.0, 0.0), sky).eye.y > 0.13,
		"an eye beside something small it looks at may be that near (control: one looking far off is moved away)")
	var walled := sky.kept_out(Vector3(0.0, 0.1, 0.0), 0.02)
	_ok(not (absf(walled.x) < TOWER_HI.x + 0.02 - 1e-4 and absf(walled.z) < TOWER_HI.z + 0.02 - 1e-4 and walled.y < TOWER_HI.y),
		"an eye inside the tower is put outside its walls or over its roof (%s)" % walled)
	var high := Vector3(0.0, 0.9, 0.0)
	_ok(sky.steer(high, 0.1).is_equal_approx(high), "control: well over the roof it is left be")
	var into := sky.steer(Vector3(0.03, 0.1, 0.0), 0.1)
	var flank := sky.steer(Vector3(0.12, 0.1, 0.0), 0.1)
	_ok(into.y >= 0.3 + 0.1 * 0.9 and flank.x > 0.12,
		"into the tower it is lifted clear of the roof (%s), and on its flank swerved away (%s)"
		% [into, flank])
	var f := Flights.Flight.new()
	f.times = PackedFloat32Array([0.0, 4.0])
	f.points = PackedVector3Array([Vector3(-1.0, 0.15, 0.01), Vector3(1.0, 0.15, 0.01)])
	f.vels = PackedVector3Array([Vector3(0.5, 0.0, 0.0), Vector3(0.5, 0.0, 0.0)])
	var through := false
	for i in 81:
		var p := f.at(float(i) * 0.05)
		through = through or (absf(p.x) < 0.05 and absf(p.z) < 0.05 and p.y < 0.3)
	_ok(through, "control: unkept, the flight goes through the tower")
	f.sky = sky
	f.clear = 0.08
	var clear := true
	var bent := 0.0
	var dt := 0.01
	for i in range(1, 400):
		var p := f.at(float(i) * dt)
		clear = clear and not (absf(p.x) < 0.05 and absf(p.z) < 0.05 and p.y < 0.3 + 0.05)
		# how hard it is turned (m/s^2): a wall met would be hundreds
		bent = maxf(bent, (f.at(float(i + 1) * dt) - 2.0 * p + f.at(float(i - 1) * dt)).length() / (dt * dt))
	_ok(clear, "kept, it goes over the roof all along")
	var raw := Vector3(-0.32, 0.15, 0.01)
	var sensed := sky.steer(raw, 0.08, Vector3(0.5, 0.0, 0.0))
	_ok(sensed.distance_to(raw) > 0.01, "met head on, it is already turning and climbing a body's length short of the tower (%s)"
		% sensed)
	var side := 0.0
	for i in range(150, 251):
		side = maxf(side, absf(f.at(float(i) * 0.01).z - 0.01))
	_ok(side > 0.03, "and banks round one side as it nears (%.3f m off its line)" % side)
	_ok(bent < 30.0, "and it climbs on a smooth curve, never a jolt (at most %.2f m/s^2)" % bent)
	quit(1 if _fails > 0 else 0)
