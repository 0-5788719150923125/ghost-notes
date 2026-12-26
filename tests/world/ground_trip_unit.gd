extends "res://tests/unit_ok_case.gd"

## When and over what the ground's creatures are walked ([method GroundLife.trip]): a unit of
## tests/world/cities_units_check.gd (`-- --only=ground_trip_unit`)
## Group: cities
##
## - A kind is walked while the nearest ground a shot shows is within sight of it, and no longer: a camera drawing out from it
##   leaves it behind (control: a kind seen from as far as the camera ever goes is walked to the end).
## - It is walked over what stands there and through none of it, and what it seeks is its food.
## - A kind there would be thousands of is left to its shader.


func _init() -> void:
	# a camera drawing straight out, steeply down, from 10 cm off to 10 m in a hundred seconds
	var shots := ShownShots.new(PackedVector2Array([Vector2(0.0, 100.0)]), func(t: float) -> EyeShot:
		var off := 0.1 * pow(100.0, t / 100.0)
		var e := EyeShot.new()
		e.eye = Vector3(0.0, sin(1.05), cos(1.05)) * off
		e.fov = 36.0
		return e, 9.0 / 16.0)
	var at := PackedVector2Array()
	var bottom := PackedFloat32Array()
	var size := PackedVector3Array()
	var yaw := PackedFloat32Array()
	for i in 40:
		at.append(Vector2.from_angle(i * 2.4) * (4.0 + i * 1.5))
		bottom.append(0.0)
		size.append(Vector3(4.0, 3.0, 3.0))
		yaw.append(i * 31.0)
	var solid := {"at": at, "bottom": bottom, "size": size, "yaw": yaw}
	var stood := {"slab": {"top": 0.0}, "lanes": [], "placed": {"crumbs": solid}}
	var near := _trip(stood, shots, {"seen_to": 100.0})
	_ok(near.ask.from == 0.0 and near.ask.to > 40.0 and near.ask.to < 75.0, "walked while it is in sight (%.0f to %.0f s)"
		% [near.ask.from, near.ask.to])
	var far := _trip(stood, shots, {"seen_to": 5000.0, "many": 1.0})
	_ok(far.ask.to >= 100.0, "CONTROL: one seen from anywhere, to the end (%.0f s)" % far.ask.to)
	_ok(_trip(stood, shots, {"seen_to": 5000.0, "many": 100000.0}) == null, "thousands are left to the shader")
	var ways := near.walked()
	_ok(ways != null and ways.many > 5 and near.ask.solid.at.size() == 40 and near.ask.food.size() == 40,
		"over what stands, to what it seeks (%d walked among %d, %d of them food)"
		% [ways.many if ways != null else 0, near.ask.solid.at.size(), near.ask.food.size()])
	var through := 0
	for k in ways.many:
		for i in range(0, ways.image.get_width(), 7):
			var here := ways.image.get_pixel(i, k * Foraging.ROWS)
			through += int(near.ask.solid.near(Vector2(here.r, here.g)).y < 0.0)
	_ok(through == 0, "and through none of it (%d)" % through)
	quit(1 if _fails > 0 else 0)


static func _trip(stood: Dictionary, shots: ShownShots, said: Dictionary) -> GroundLife.Trip:
	var values := {"length": 1.0, "speed": 2.0, "rest": 1.0, "seed": 3, "many": 40.0, "out": 1.0, "keeps": GroundLife.KEEPS[2],
		"shy": 0.0, "seeks": "crumbs"}
	values.merge(said, true)
	return GroundLife.trip(stood, CritterBody, values, shots, 100.0)
