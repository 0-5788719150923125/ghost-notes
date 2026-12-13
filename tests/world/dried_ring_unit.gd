extends "res://tests/unit_ok_case.gd"

## dried_ring_unit - the ring a wet foot leaves ([DriedRing]): under a thing of two sizes.
##
## - It is as round as the foot that left it, a little off it, a hair over the top and no taller; opaque.
## - Where it never was wet there is a gap (CONTROL: a row with none has more of a rim).
## - The same number dries the same ring, another another.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=dried_ring_unit`)


func _init() -> void:
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, null, Vector3.ZERO)
	on.at["pan"] = Vector2(0.3, 0.1)
	var right := true
	for radius: float in [0.04, 0.12]:
		var ring := DriedRing.laid({"under": "pan"}, on, radius, 5)
		var box := ring.transform * ring.mesh.get_aabb()
		var wide := maxf(box.size.x, box.size.z) * 0.5
		right = right and wide > radius and wide < radius * 1.4 and box.size.y < 1e-4 and box.position.y > 0.8 \
			and box.position.y < 0.802 \
			and absf(Vector2(ring.position.x, ring.position.z).distance_to(on.at_of("pan")) - 0.014) < 1e-4 \
			and (ring.material_override as StandardMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
		ring.free()
	_ok(right, "it is as round as the foot that left it, beside it, flat on the top and opaque")
	var row: Dictionary = Schema.filled({"under": "pan"}, DriedRing.SCHEMA)
	var whole := row.duplicate()
	whole["gap"] = 0.0
	_ok(_faces(row, 5).size() < _faces(whole, 5).size(),
		"it has a gap where it never was wet (CONTROL: with none, more of a rim)")
	_ok(_faces(row, 5) == _faces(row, 5) and _faces(row, 5) != _faces(row, 6), "the same number dries the same ring")
	print("dried_ring_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _faces(row: Dictionary, seed: int) -> PackedVector3Array:
	return DriedRing.mesh(row, seed).get_faces()
