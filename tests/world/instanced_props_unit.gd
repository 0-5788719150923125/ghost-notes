extends "res://tests/unit_ok_case.gd"

## One built prop drawn many times (src/world/instanced_props.gd): a unit of tests/world/world_units_check.gd
## (`-- --only=instanced_props_unit`)
##
## - the buffer: each copy's transform row by row, after where its mesh stands in the prop, then its numbers - its tint as one
##   whole number, glow, own number and lit (the MultiMesh reading them back as set is tests/world/instanced_props_check.gd's: a
##   headless MultiMesh keeps nothing).
## - drawn: a MultiMeshInstance3D for each mesh of the prop, as many copies as given, its material told it is instanced, shadows
##   and the far distance as asked.
## - a prop as a designer writes it: a named part (one that works, under a node of its own) is drawn where it was built, and a
##   glass one solid in its color ([method InstancedProps.drawable]). Controls: the named part does hang under `works`, and
##   glass left as glass is not taken.

const STUFF := {"grey": {"kind": "painted", "color": "#ffffff"}, "red": {"kind": "painted", "color": "#ff0000"},
	"glass": {"kind": "glass", "color": "#ffffff", "clarity": 0.25}}


func _init() -> void:
	_layout()
	_drawn()
	_as_designed()
	print("instanced_props_unit: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	quit(0 if _fails == 0 else 1)


func _copies() -> InstancedProps.Copies:
	var c := InstancedProps.Copies.new()
	c.add(Transform3D(Basis.from_euler(Vector3(0.0, 0.7, 0.0)).scaled(Vector3(1.0, 3.0, 1.0)), Vector3(2.0, 0.0, -1.0)),
		Color("#ff3fa4"), 2.0, 0.25, 0.5)
	c.add(Transform3D(Basis.IDENTITY, Vector3(-4.0, 0.0, 5.0)))
	return c


func _layout() -> void:
	var c := _copies()
	var inner := Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0))
	var buf := InstancedProps.buffer(c, inner)
	_ok(buf.size() == c.count() * InstancedProps.STRIDE, "sixteen floats a copy")
	var want := c.xforms[0] * inner
	var rows := true
	for r in 3:
		rows = rows and is_equal_approx(buf[r * 4], want.basis.x[r]) and is_equal_approx(buf[r * 4 + 1], want.basis.y[r]) \
			and is_equal_approx(buf[r * 4 + 2], want.basis.z[r]) and is_equal_approx(buf[r * 4 + 3], want.origin[r])
	_ok(rows, "a copy's transform, after its mesh's place, row by row of its 3 by 4")
	var o := InstancedProps.STRIDE
	_ok(is_equal_approx(buf[o + 3], -4.0) and is_equal_approx(buf[o + 7], 0.5) and is_equal_approx(buf[o + 11], 5.0),
		"...and the next copy's after it")
	_ok(int(buf[12]) == 0xff3fa4 and is_equal_approx(buf[13], 2.0) and is_equal_approx(buf[14], 0.25)
		and is_equal_approx(buf[15], 0.5), "a copy's tint as one whole number, then its glow, own number and lit")
	_ok(int(buf[o + 12]) == 0xffffff and is_equal_approx(buf[o + 15], 1.0), "a copy given no numbers is white and lit as built")
	_ok(InstancedProps.packed(Color("#ff3fa4")) != InstancedProps.packed(Color("#a43fff")),
		"control: two tints are two numbers")


func _drawn() -> void:
	var safe := Props.sanitize({"things": [{"name": "tower", "parts": [
		{"shape": "box", "size": [10, 60, 10], "material": "grey"},
		{"shape": "ball", "size": 4, "at": [0, 62, 0], "material": "red"}]}], "materials": STUFF}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 3)
	var meshes := InstancedProps.meshes_of(built)
	_ok(meshes.size() == 2, "both meshes of the prop are taken (%d)" % meshes.size())
	var node := InstancedProps.drawn(built, _copies(), false, 40.0)
	var mmis := node.get_children().filter(func(n: Node) -> bool: return n is MultiMeshInstance3D)
	_ok(mmis.size() == 2, "a MultiMeshInstance3D for each mesh (%d)" % mmis.size())
	var first := mmis[0] as MultiMeshInstance3D
	_ok(first.multimesh.instance_count == 2, "as many copies as given")
	_ok((first.material_override as ShaderMaterial).get_shader_parameter("instanced") == true,
		"its material is told it is instanced")
	_ok((meshes[0]["material"] as ShaderMaterial).get_shader_parameter("instanced") != true,
		"control: the prop's own material is not")
	_ok(first.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and is_equal_approx(first.visibility_range_end, 40.0),
		"shadows and the far distance as asked")
	_ok(InstancedProps.triangles(built, 100) > 100 * 12, "drawing it a hundred times costs a hundred times its triangles")
	node.free()
	(built["node"] as Node).free()


func _as_designed() -> void:
	var thing := {"name": "lamp post", "parts": [
		{"name": "post", "shape": "box", "size": [2, 40, 2], "material": "grey"},
		{"name": "bulb", "shape": "ball", "size": 5, "at": [0, 42, 0], "material": "glass"}]}
	var safe := Props.sanitize({"things": [thing], "materials": InstancedProps.drawable(STUFF)}, [])
	var built := Props.build(safe["things"][0], safe["materials"], 3)
	var meshes := InstancedProps.meshes_of(built)
	_ok(meshes.size() == 2, "a named part and a glass one are both drawn (%d)" % meshes.size())
	_ok(not (built["node"] as Node).find_children("works *", "", true, false).is_empty(),
		"control: a named part hangs under a node of its own that works")
	(built["node"] as Node).free()
	var raw := Props.sanitize({"things": [thing], "materials": STUFF}, [])
	var glassy := Props.build(raw["things"][0], raw["materials"], 3)
	_ok(InstancedProps.meshes_of(glassy).size() == 1, "control: glass left as glass is not taken (%d)"
		% InstancedProps.meshes_of(glassy).size())
	(glassy["node"] as Node).free()
	_ok(String((InstancedProps.drawable(STUFF)["glass"] as Dictionary)["kind"]) != "glass"
		and InstancedProps.drawable(STUFF)["grey"] == STUFF["grey"], "drawable: glass made solid, the rest as it is")
