extends "res://tests/unit_ok_case.gd"

## sphere_body_unit - a loose thing's body in the sim is a record ([SphereBody]):
##
## - WRITTEN OUT AND READ BACK IT IS THE SAME BODY: [method SphereBody.to_dict] then [method SphereBody.of] keeps every field, a
##   bent body's links and a surface with it (CONTROL: a field changed before it is written out reads back changed).
## - THE COPY READ BACK IS ITS OWN: its surface changed leaves the body's as it was.
## - A FIELD THAT IS NONE OF A BODY'S IS AN ERROR AS IT IS READ (`## script errors: 1`).
##
##   a unit of tests/world/world_units_check.gd (`-- --only=sphere_body_unit`)
## script errors: 1

func _init() -> void:
	print("-- written out and read back")
	var b := SphereBody.new()
	b.ids = PackedInt32Array([3, 4, 5])
	b.c = Vector3(0.1, 0.2, 0.3)
	b.held = Transform3D(Basis.IDENTITY, Vector3.ONE)
	b.has_links = true
	b.links = PackedInt32Array([3, 4])
	b.has_surface = true
	b.surface = {"verts": PackedVector3Array([Vector3.UP])}
	b.piece_of = 2
	var back := SphereBody.of(b.to_dict())
	_ok(var_to_str(back.to_dict()) == var_to_str(b.to_dict()), "every field read back as written")
	var moved := b.to_dict()
	moved["c"] = Vector3.ZERO
	_ok(SphereBody.of(moved).c == Vector3.ZERO and b.c == Vector3(0.1, 0.2, 0.3), "CONTROL: a field changed reads back changed")

	print("-- the copy read back is its own")
	(back.surface["verts"] as PackedVector3Array).append(Vector3.DOWN)
	back.surface["more"] = true
	_ok(not b.surface.has("more"), "its surface changed leaves the body's as it was")

	print("-- a field that is none of a body's")
	var odd := SphereBody.of({"ids": PackedInt32Array([1]), "nonsense": 1})
	_ok(odd.ids.size() == 1, "the rest is read (and the error said above)")
	quit(1 if _fails > 0 else 0)
