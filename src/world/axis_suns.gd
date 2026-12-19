extends Node3D
class_name AxisSuns

## AxisSuns - the suns hung down the middle of a ribbon's coil ([member Ribbon.hung_suns]): each a burning ball that stands still,
## a glow round it, and a light that falls on the ground going round it as brightly as its `light` says, and no farther than its
## `reach`. Their faces seethe slowly by the show's clock ([ShowState]); nothing else of them moves, and no frame costs a script.
##
## Each is a node in the group [constant GROUP] with metas `color`, `radius` (m) and `bright`, for whatever wants the bright
## things in view. Their lights throw no shadows (what stands is shaded by the sky's own sun).
##
## Test: tests/world/axis_suns_unit.gd.

const GROUP := "bright_suns"
const FACE := preload("res://shaders/axis_sun.gdshader")
const ROUND := preload("res://shaders/axis_sun_glow.gdshader")
## How far out the glow round one goes, in its radii.
const GLOW_OUT := 6.0


## The suns of [param ribbon]. A worker's.
static func built(ribbon: Ribbon) -> AxisSuns:
	var out := AxisSuns.new()
	out.name = "Suns"
	var spec: Dictionary = ribbon.spec["suns"]
	var color := Color.html(String(spec["color"]))
	var edge := Color.html(String(spec["edge"]))
	var bright := float(spec["light"])
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 96
	ball.rings = 48
	var card := QuadMesh.new()
	card.size = Vector2.ONE * 2.0 * GLOW_OUT
	var face := _material(FACE, color, edge)
	var glow := _material(ROUND, color, edge)
	glow.set_shader_parameter("out_to", GLOW_OUT)
	glow.set_shader_parameter("strength", float(spec["glow"]))
	for s: Array in ribbon.hung_suns:
		var sun := Node3D.new()
		sun.name = "Sun%d" % out.get_child_count()
		sun.position = s[0]
		var wide: float = s[1]
		var off: float = s[2]
		sun.add_to_group(GROUP, true)
		sun.set_meta("color", color)
		sun.set_meta("radius", wide)
		sun.set_meta("bright", bright)
		sun.add_child(_drawn("Face", ball, face, wide))
		if float(spec["glow"]) > 0.0:
			sun.add_child(_drawn("Glow", card, glow, wide))
		var light := OmniLight3D.new()
		light.name = "Light"
		light.light_color = color
		light.omni_range = off * float(spec["reach"])
		light.omni_attenuation = 1.0
		# (as bright at its own ground as the show's sun would be at that `light`)
		light.light_energy = bright * SkyLook.SUN * off
		light.light_specular = 0.4
		light.shadow_enabled = false
		sun.add_child(light)
		out.add_child(sun)
	return out


static func _material(shader: Shader, color: Color, edge: Color) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.set_shader_parameter("color", color)
	mat.set_shader_parameter("edge", edge)
	return mat


static func _drawn(named: String, mesh: Mesh, mat: ShaderMaterial, wide: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = named
	node.mesh = mesh
	node.material_override = mat
	node.scale = Vector3.ONE * wide
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
