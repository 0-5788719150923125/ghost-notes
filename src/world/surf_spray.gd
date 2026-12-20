extends RefCounted
class_name SurfSpray

## SurfSpray - the sea thrown up the rocks it strikes: a burst of drops and mist at each place a land's [Swell] comes to rock,
## gone up as each crest arrives and as high as that one is (shaders/surf_spray.gdshader). Everything in it follows from the
## show's clock, so a scrub, a render and the live show see the same wave break.
##
##   var node := SurfSpray.node(swell, level)      # null where nothing is struck
##
## A worker may build it. Test: tests/world/surf_spray_unit.gd.

const SHADER := preload("res://shaders/surf_spray.gdshader")
## The drops of a burst, how far apart two bursts stand (cm) and the most of them there are: the hardest struck are kept.
const DROPS := 30
const APART := 8.0
const MOST := 900


## The places of [param swell] a burst is thrown from, the hardest struck first.
static func places(swell: Swell) -> Array[Swell.Hit]:
	var all := swell.hits.duplicate()
	all.sort_custom(func(a: Swell.Hit, b: Swell.Hit) -> bool: return a.strength() > b.strength())
	var out: Array[Swell.Hit] = []
	var by := {}
	for hit: Swell.Hit in all:
		var at := Vector2i((hit.at / APART).floor())
		var near := false
		for j in range(-1, 2):
			for i in range(-1, 2):
				var o: Swell.Hit = by.get(at + Vector2i(i, j))
				near = near or o != null and o.at.distance_to(hit.at) < APART
		if near:
			continue
		by[at] = hit
		out.append(hit)
		if out.size() >= MOST:
			break
	return out


static func node(swell: Swell, level: float) -> MultiMeshInstance3D:
	var at := places(swell)
	if at.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _burst()
	mm.instance_count = at.size()
	var buffer := PackedFloat32Array()
	for hit in at:
		var z := Vector3(hit.out.x, 0.0, hit.out.y)
		var x := Vector3.UP.cross(z)
		buffer.append_array(PackedFloat32Array([x.x, 0.0, z.x, hit.at.x * 0.01, x.y, 1.0, z.y, level * 0.01, x.z, 0.0, z.z,
			hit.at.y * 0.01,
			hit.waves[0].x, hit.waves[0].y, hit.waves[1].x, hit.waves[1].y]))
	mm.buffer = buffer
	MadeOf.tell(mm, buffer)
	var out := MultiMeshInstance3D.new()
	out.name = "Spray"
	out.multimesh = mm
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("swell_rates", Vector2(swell.rates[0], swell.rates[1]))
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.extra_cull_margin = 0.5
	return out


# A burst's drops, a square each, what is drawn for each of them in its CUSTOM0.
static func _burst() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	var verts := PackedVector3Array()
	var uv := PackedVector2Array()
	var own := PackedFloat32Array()
	for k in DROPS:
		var mine := [r.randf(), r.randf(), r.randf(), (float(k) + 0.5) / DROPS]
		for c: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			verts.append(Vector3(c.x - 0.5, c.y, 0.0) * 0.1)
			uv.append(c)
			own.append_array(PackedFloat32Array(mine))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_CUSTOM0] = own
	var out := ArrayMesh.new()
	var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
	return out
