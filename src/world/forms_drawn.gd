extends RefCounted
class_name FormsDrawn

## FormsDrawn - the round forms of a world ([RoundForm]) as nodes: each its face and its ledges in the shader they are read by,
## and the lamps hung in a hollow one. What stands on them is drawn as any row's copies are ([Distribution]).
##
## A worker's: nothing of the tree is touched. Test: tests/world/city_stages_unit.gd.

const SHADER := preload("res://shaders/round_form.gdshader")
## The most lamps of one world whose light is drawn.
const LAMPS := 96
## The most places of it what shines there mirrors, and how wide a hollow has to be for one (cm).
const MIRRORS := 20
const LEAST_MIRROR := 12.0


## A node for each of [param forms].
static func nodes(forms: Array[RoundForm]) -> Array[Node3D]:
	var out: Array[Node3D] = []
	var lit := 0
	var mirrored := 0
	for f in forms:
		var node := Node3D.new()
		node.name = "Form %s" % f.key
		var block := float(f.spec["block"])
		node.add_child(_drawn("Face", f.mesh(), _material(f, String(f.spec["color"]), block, f.girth()), f.hollow))
		for l: Array in f.ledge_meshes():
			var said := String(l[0])
			node.add_child(_drawn("Ledges", l[1] as ArrayMesh,
				_material(f, said if not said.is_empty() else String(f.spec["color2"]),
				0.0, f.girth()), false))
		for l: Array in f.lamps():
			if lit >= LAMPS:
				break
			lit += 1
			var lamps: Dictionary = f.spec["lamps"]
			var light := OmniLight3D.new()
			light.name = "Lamp%d" % lit
			light.position = l[0]
			light.omni_range = l[1]
			light.light_color = Color.html(String(lamps["color"]))
			# (as bright on its own wall, however far off that is)
			light.light_energy = float(lamps["light"]) * float(l[1]) / maxf(float(lamps["reach"]), 0.1)
			light.omni_attenuation = 1.0
			light.shadow_enabled = false
			node.add_child(light)
		if f.hollow:
			for n in _mirrors(f, MIRRORS - mirrored):
				mirrored += 1
				node.add_child(n)
		out.append(node)
	return out


# What is in hollow `f` as its polished things show it: a probe each stretch of it about as long as it is wide, `most` at the
# most, each taken once.
static func _mirrors(f: RoundForm, most: int) -> Array[ReflectionProbe]:
	var out: Array[ReflectionProbe] = []
	var u := 0.0
	while u < 1.0 and out.size() < most:
		var r := maxf(f.radius(u), 1.0)
		var step := clampf(r * 1.7 / maxf(f.long, 1.0), 0.03, 1.0)
		var mid := minf(u + step * 0.5, 1.0)
		var wide := maxf(f.radius(mid), r)
		u += step
		if f.radius(mid) < LEAST_MIRROR:
			continue
		var p := ReflectionProbe.new()
		p.name = "Mirror%d" % out.size()
		p.position = f.middle(mid) * 0.01
		p.size = Vector3.ONE * maxf(wide * 2.6, f.long * step * 1.5) * 0.01
		p.blend_distance = wide * 0.004
		p.box_projection = true
		p.interior = true
		p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		p.update_mode = ReflectionProbe.UPDATE_ONCE
		p.max_distance = wide * 0.08
		p.enable_shadows = false
		out.append(p)
	return out


static func _material(f: RoundForm, color: String, block: float, around: float) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("color", Color.html(color))
	mat.set_shader_parameter("color2", Color.html(String(f.spec["color2"])))
	for k: String in ["top", "sea"]:
		var said := String(f.spec[k])
		if not said.is_empty():
			mat.set_shader_parameter(k, Color(Color.html(said), 1.0))
	for k: String in ["streaks", "polish", "glow"]:
		mat.set_shader_parameter(k, float(f.spec[k]))
	mat.set_shader_parameter("block", block)
	mat.set_shader_parameter("around", around)
	mat.set_shader_parameter("lump", f.lump())
	mat.set_shader_parameter("hollow", 1.0 if f.hollow else 0.0)
	return mat


# (a hollow one is shut to the light outside it from either side)
static func _drawn(named: String, mesh: Mesh, mat: ShaderMaterial, hollow: bool) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = named
	node.mesh = mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if hollow \
		else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return node
