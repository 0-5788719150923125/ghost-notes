extends "res://tests/unit_ok_case.gd"

## bound_block_unit - a block of leaves in section ([BoundBlock]): a ledger twice as deep as a page is wide, on a counter a meter
## up.
##
## - Each side stands on the floor it was given, its own side of the spine, as deep as it is, and under its leaf by its margin.
## - What casts its shadow has its shape and no step longer than told (control: as drawn, it has).
## - Filled, the block drawn casts nothing and the one under it does.
##
##   a unit of tests/world/world_units_check.gd (`-- --only=bound_block_unit`); a bound book's: tests/format/popup_check.gd

const LEDGER := {"under": 0.01, "dark_under": 0.02, "inside": 0.02, "dark": "#101010", "step": 0.1}


func _init() -> void:
	var ledger := BoundBlock.new(LEDGER, 2.0, 1.0, 0.0)
	var thick := 0.3
	var prof := BoundSection.profile(BoundSection.roll_of(thick, BoundSection.crest_of(0.1, thick)), thick)
	var high := 0.0
	for p in prof.top:
		high = maxf(high, p.y)
	for side: float in [-1.0, 1.0]:
		var box := ledger.mesh(side, prof).get_aabb()
		_ok(absf(box.position.y - 1.0) < 1e-5 and absf(box.size.z - 2.0) < 1e-5 and absf(box.end.y - (1.0 + high - 0.01)) < 1e-3,
			"on the counter, as deep as it is, under its leaf by its margin (%s, its leaf %.3f up)" % [box, high])
		_ok((box.end.x < 1e-5 and box.position.x < -0.8) if side < 0.0 else (box.position.x > -1e-5 and box.end.x > 0.8),
			"its own side of the spine")
		var cast := ledger.caster(side, prof)
		_ok(cast.get_aabb().position.distance_to(box.position) < 5e-3 and cast.get_aabb().end.distance_to(box.end) < 5e-3
			and _longest(cast) < 0.1 * 1.5 and _longest(ledger.mesh(side, prof)) > 0.5,
				"its shadow's caster, cut fine (%.3f; control: as drawn)"
				% _longest(cast))
	var root := Node3D.new()
	var block := BoundBlock.stood(root, "Ledger")
	var look := StandardMaterial3D.new()
	ledger.fill(block, 1.0, prof, look)
	var under := block.get_child(0) as MeshInstance3D
	_ok(block.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and block.mesh.surface_get_material(0) == look
		and under.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY and under.mesh != null,
			"filled, its caster casts for it")
	root.free()
	quit(0 if _fails == 0 else 1)


func _longest(m: ArrayMesh) -> float:
	var f := MeshFaces.of(m)
	var most := 0.0
	for i in range(0, f.size() - 2, 3):
		most = maxf(most, maxf(f[i].distance_to(f[i + 1]), maxf(f[i + 1].distance_to(f[i + 2]), f[i + 2].distance_to(f[i]))))
	return most
