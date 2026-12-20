extends "res://tests/unit_ok_case.gd"

## A city's lights as the scene has them (src/world/city_lights.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=city_lights_unit`)
##
## - A member's own light is as strong as the Environment's light for it says, by its member key or its make's name (control:
##   told nothing, as made).
## - A lamp flickers and has no windows; a building has windows and does not flicker; one drawn once is neither.
## - A building whose row says it has windows of its own is given none; one given them over its own has them only from afar.
## - Beams run on the streets, as many as told, each where its run has taken it and on its street; a beam moves on the show's
##   clock (control: told none, none are drawn).

const CITY := {"flicker": 0.3, "depth": 0.7, "rate": 3.0, "windows": 0.2, "floor": 1.2, "width": 0.9, "warm": 0.6,
	"window_glow": 1.3, "beams": 5, "speed": 30.0, "length": 12.0, "beam_glow": 4.0, "color": ""}


func _member(root: Node3D, key: String, name: String, glow: float, copies: int) -> ShaderMaterial:
	var node := Node3D.new()
	node.set_meta("member", key)
	node.set_meta("name", name)
	node.set_meta("glow", glow)
	node.set_meta("copies", copies)
	var mmi := MultiMeshInstance3D.new()
	var mat := ShaderMaterial.new()
	mmi.material_override = mat
	node.add_child(mmi)
	root.add_child(node)
	return mat


func _init() -> void:
	var root := Node3D.new()
	var orb := _member(root, "member_4", "glowing orb", 3.0, 400)
	var tower := _member(root, "member", "slab tower", 0.1, 900)
	var slab := _member(root, "member_6", "base slab", 0.0, 1)
	var street := PackedVector3Array([Vector3(-1, 0, 0), Vector3(1, 0, 0)])
	var lights := CityLights.new()
	lights.laid(root, [street], 5)
	lights.lit({}, {})
	_ok(float(orb.get_shader_parameter("copy_glow")) == 1.0, "THE CONTROL: told nothing, a member's light is as made")
	var rooms: Vector2 = tower.get_shader_parameter("copy_rooms")
	_ok(rooms.x > 0.0 and rooms.x < 0.5 and InstancedProps.is_window("Windows") and not InstancedProps.is_window("wall"),
		"with no card most rooms of a building's own windows are dark, and only a window is one")
	lights.lit(CITY, {"member_4": 0.0, "slab tower": 2.0})
	_ok(float(orb.get_shader_parameter("copy_glow")) == 0.0 and float(tower.get_shader_parameter("copy_glow")) == 2.0,
		"a member's light is as the Environment says, by its key or its make's name")
	lights.tick(3.0)
	var lamp_f: Vector4 = orb.get_shader_parameter("copy_flicker")
	var tower_f: Variant = tower.get_shader_parameter("copy_flicker")
	_ok(is_equal_approx(lamp_f.x, 0.3) and is_equal_approx(lamp_f.w, 3.0) and tower_f == null,
		"a lamp flickers on the show's clock; a building does not")
	var tw: Vector4 = tower.get_shader_parameter("copy_windows")
	var ow: Vector4 = orb.get_shader_parameter("copy_windows")
	var sw: Vector4 = slab.get_shader_parameter("copy_windows")
	_ok(is_equal_approx(tw.x, 0.2) and is_equal_approx(tw.y, 0.012) and ow == Vector4.ZERO and sw == Vector4.ZERO,
		"a building has windows (a floor %.3f m); a lamp and one drawn once have none" % tw.y)
	var beams: MultiMeshInstance3D = root.get_node("Beams")
	_ok(beams.multimesh.instance_count == 5 and beams.visible, "as many beams as told")
	# (headless, the renderer keeps no MultiMesh's numbers: each beam's place is asked as tick asks it)
	var on_street := true
	var moved := false
	for i in 5:
		var a := lights.beam_at(i, 3.0, 0.3, 0.12)
		var b := lights.beam_at(i, 3.5, 0.3, 0.12)
		on_street = on_street and absf(a.origin.z) < 0.001 and absf(a.origin.x) <= 1.0001 \
			and is_equal_approx(a.origin.y, CityLights.BEAM_LIFT) and is_equal_approx(a.basis.x.length(), 0.12)
		moved = moved or not b.origin.is_equal_approx(a.origin)
	_ok(on_street and moved, "each beam runs on its street, lifted over it, and moves on the show's clock")
	var place := Node3D.new()
	var cottage := _member(place, "member_2", "cottage", 0.0, 300)
	(place.get_child(0) as Node).set_meta("windows", false)
	var unlit := CityLights.new()
	unlit.laid(place, [], 5)
	unlit.lit(CITY, {})
	_ok((cottage.get_shader_parameter("copy_windows") as Vector4) == Vector4.ZERO,
		"a building with windows of its own is given none")
	(place.get_child(0) as Node).set_meta("windows", true)
	unlit.laid(place, [], 7)
	unlit.lit(CITY, {})
	var plain := float(cottage.get_shader_parameter("copy_windows_from"))
	cottage.set_shader_parameter("window", true)
	unlit.laid(place, [], 7)
	unlit.lit(CITY, {})
	_ok(plain == 0.0 and float(cottage.get_shader_parameter("copy_windows_from")) > 0.1,
		"one given them over its own has them only from afar (control: one with none of its own, close by too)")
	place.free()
	var none := CITY.duplicate()
	none["beams"] = 0
	lights.lit(none, {})
	_ok(beams.multimesh.instance_count == 0 and not beams.visible, "control: told none, no beams are drawn")
	root.free()
	quit(1 if _fails > 0 else 0)
