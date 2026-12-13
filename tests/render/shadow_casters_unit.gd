extends "res://tests/unit_ok_case.gd"

## shadow_casters_unit - what casts a flame's shadow cut fine once, however often the set it is in is stood again
## ([ShadowCasters]):
##
## - a thing's twin is hung once, and a copy of the thing sharing its mesh hangs the same cut, nothing cut again (control: a mesh
##   of its own is cut);
## - cut ahead, the twins are only hung;
## - one that only casts, so wide that its pieces are still long at the most it is cut into (a window's screen), is cut once: cut
##   under again it stands as it was (control: its cut cut again has many times its points); given another mesh it is cut again.
##
##   a unit of tests/render/render_units_check.gd (`-- --only=shadow_casters_unit`)


func _init() -> void:
	var plate := BoxMesh.new()
	plate.size = Vector3(0.2, 0.01, 0.2)
	var set_a := _with(plate)
	var set_b := _with(plate)
	var was := ShadowCasters.cuts
	ShadowCasters.cut_under(set_a)
	ShadowCasters.cut_under(set_a)
	ShadowCasters.cut_under(set_b)
	var shared := ShadowCasters.cuts - was
	var other := BoxMesh.new()
	other.size = Vector3(0.3, 0.01, 0.2)
	var set_c := _with(other)
	ShadowCasters.cut_ahead(set_c)
	var ahead := ShadowCasters.cuts - was
	ShadowCasters.cut_under(set_c)
	_ok(shared == 1 and _twins(set_a).size() == 1 and _twins(set_b).size() == 1
		and _twins(set_a)[0].mesh == _twins(set_b)[0].mesh,
		"a thing stood again hangs the twin it had: %d cut for two of one mesh" % shared)
	_ok(ahead == 2 and ShadowCasters.cuts - was == 2 and _twins(set_c).size() == 1,
		"cut ahead, its twin is only hung (control: a mesh of its own is cut, %d in all)" % ahead)
	var screen := QuadMesh.new()
	screen.size = Vector2(6.0, 6.0)
	var room := _with(screen)
	var mi := room.get_child(0) as MeshInstance3D
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	ShadowCasters.cut_under(room)
	var cut := mi.mesh
	ShadowCasters.cut_under(room)
	var again := ShadowCasters.cut(cut, 0.03)
	_ok(cut != screen and mi.mesh == cut and MeshFaces.of(again).size() > MeshFaces.of(cut).size() * 4,
		"a wide one that only casts is cut once, %d points (control: its cut cut again has %d)"
			% [MeshFaces.of(cut).size(), MeshFaces.of(again).size()])
	mi.mesh = plate
	ShadowCasters.cut_under(room)
	_ok(mi.mesh != plate and mi.mesh != cut, "given another mesh it is cut again")
	for n: Node in [set_a, set_b, set_c, room]:
		n.free()
	print("shadow_casters_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


static func _with(mesh: Mesh) -> Node3D:
	var root := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	root.add_child(mi)
	return root


static func _twins(root: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if n.has_meta("shadow_of"):
			out.append(n as MeshInstance3D)
	return out
