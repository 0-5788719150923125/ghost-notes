extends "res://tests/unit_ok_case.gd"

## stood_on_unit - what stands on a top ([StoodOn]): a crate 10 cm high and a shelf 20 cm over the top beside it.
##
## - A slab carried over the crate by more than the gap is clear, and not lower; nor is one that dips into the top.
## - What reaches over where a thing lies is let off its way, unless it must be cleared too; a thing skipped is never in the way.
## - A thing carried on a way passes beside the crate, never through it (CONTROL: the same way a hand's breadth over).
## - Only what comes near the top has a foot there: the shelf has none.
## - A box held in the air is judged by the surfaces once they are hardened.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=stood_on_unit`)

const SLAB := AABB(Vector3(-0.05, -0.005, -0.05), Vector3(0.1, 0.01, 0.1))


func _init() -> void:
	var root := Node3D.new()
	var on := StoodOn.new({"w": 2.0, "far": -0.5, "near": 0.5, "y": 0.8}, root, Vector3(0, 1.3, 0.9))
	on.stand("crate", _box(root, Vector3(0.1, 0.1, 0.1), Vector3(0, 0.85, 0)))
	on.stand("shelf", _box(root, Vector3(0.3, 0.02, 0.3), Vector3(0.6, 1.0, 0)))
	var lies := _at(-0.4, 0.81)
	_ok(on.slab_clear(SLAB, lies, [_at(0.0, 0.93)], 0.02, []) and not on.slab_clear(SLAB, lies, [_at(0.0, 0.91)], 0.02, [])
		and not on.slab_clear(SLAB, lies, [_at(-0.4, 0.79)], 0.02, []), "a slab goes over what it clears, and never into the top")
	_ok(on.slab_clear(SLAB, lies, [_at(0.0, 0.85)], 0.02, ["crate"]), "a thing skipped is in nobody's way")
	var under := _at(0.6, 0.81)
	var up: Array = [_at(0.6, 0.9), _at(0.6, 1.0)]
	_ok(on.slab_clear(SLAB, under, up, 0.01, []) and not on.slab_clear(SLAB, under, up, 0.01, [], false),
		"what reaches over where it lies is let off, unless it must be cleared")
	var beside := PackedVector3Array([Vector3(-0.3, 0.82, 0.2), Vector3(0.3, 0.82, 0.2)])
	var through := PackedVector3Array([Vector3(-0.3, 0.82, 0.0), Vector3(0.0, 0.82, 0.0)])
	_ok(on.way_clear(beside, 0.04, 0.1, 0.01, []) and not on.way_clear(through, 0.04, 0.1, 0.01, []),
		"a thing is carried past the crate (CONTROL: through it, it is not clear)")
	var feet := on.footprints(0.12)
	_ok(feet.size() == 1 and feet[0].is_equal_approx(Rect2(-0.05, -0.05, 0.1, 0.1)),
		"only what comes near the top has a foot (%s)" % [feet])
	var loose := on.held_clear(SLAB, _at(0.0, 0.9), 0.0)
	on.harden()
	_ok(loose and not on.held_clear(SLAB, _at(0.0, 0.9), 0.0) and on.held_clear(SLAB, _at(0.0, 0.95), 0.01),
		"a box in the air is judged by the surfaces, once hardened (CONTROL: before, none are kept)")
	root.free()
	print("stood_on_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _at(x: float, y: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, 0.0))


static func _box(root: Node3D, size: Vector3, at: Vector3) -> Node3D:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = size
	m.mesh = b
	m.position = at
	root.add_child(m)
	return m
