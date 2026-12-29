extends RefCounted
class_name InstancedProps

## InstancedProps - one built prop drawn many times at once: a MultiMesh for each of its meshes, every copy where its transform
## says with its own numbers ([Copies]) - a tint multiplied into its colors, light of its own, its own number, how brightly its
## shining parts shine - read by the prop shader's instanced path (`instanced`, prop_common.gdshaderinc). Ten thousand towers are
## a few draws, never ten thousand nodes.
##
## A copy is drawn still and small: what moves or works in the prop stands as it was built, its lights and its faces are left out
## (a light a copy throws is the city's glow, never a light), and what is see-through is drawn solid in its own color
## ([method drawable]: a glass lamp is its glow). A prop built for it is built once ([method Props.build]) from its materials as
## [method drawable] gives them, and its meshes taken.
##
## Use: [method drawn] on a worker ([Workers.away]), its node added to the tree on the app's thread; [method buffer] is the
## MultiMesh's numbers, pure. `shadows` says whether the copies cast them; `far` (meters, 0 none) where they stop being drawn.
##
## Test: tests/world/instanced_props_unit.gd (the buffer and the build), tests/world/instanced_props_check.gd (drawn, on a GPU).


## Many copies of one thing: each its transform and its own numbers.
class Copies:
	extends RefCounted
	var xforms: Array[Transform3D] = []
	## Each copy's tint, multiplied into its colors (white: as built).
	var tint := PackedColorArray()
	## ...and the tint of each of its parts that has its own: the part's name -> a color a copy ([ColorSets]); any other part
	## takes [member tint].
	var parts := {}
	## Each copy's light of its own over all of it (0 none).
	var glow := PackedFloat32Array()
	## Each copy's own number, 0..1.
	var own := PackedFloat32Array()
	## How brightly each copy's shining parts shine (1 as built).
	var lit := PackedFloat32Array()
	## A copy's that moves ([Movers]): which line it follows and how far along it it begins (0 to 1), and how far over it (cm).
	var on := PackedVector2Array()
	var lift := PackedFloat32Array()
	## Where these are some of another's ([method take]): which of that one's each is.
	var which := PackedInt32Array()

	func count() -> int:
		return xforms.size()

	## The tints part [param part] of every copy takes.
	func tints(part := "") -> PackedColorArray:
		return parts.get(part, tint)

	## Copy [param i] of [param from] added to these.
	func take(from: Copies, i: int) -> void:
		add(from.xforms[i], from.tint[i], from.glow[i], from.own[i], from.lit[i])
		which.append(from.which[i] if i < from.which.size() else i)
		for k: Variant in from.parts:
			paint(String(k), (from.parts[k] as PackedColorArray)[i])

	## The tint of part [param part] of the copy added last.
	func paint(part: String, color: Color) -> void:
		var list: PackedColorArray = parts.get(part, PackedColorArray())
		list.append(color)
		parts[part] = list

	func add(xf: Transform3D, tint_of := Color.WHITE, glow_of := 0.0, own_of := 0.0, lit_of := 1.0) -> void:
		xforms.append(xf)
		tint.append(tint_of)
		glow.append(glow_of)
		own.append(own_of)
		lit.append(lit_of)


## The floats a MultiMesh holds for each copy: a transform's twelve, then the four of its own.
## The name of the part that is a building's windows ([method is_window]).
const GLASS := preload("res://shaders/prop_glass.gdshader")
const WINDOWS := {"window": true}
## ...of one that is a bell ([method is_bell])
const BELLS := {"bell": true}
## ...and of those that are a mass of leaves ([method is_leaves]).
const LEAVES := {"leaves": true, "leaf": true, "foliage": true, "canopy": true, "needles": true}
const STRIDE := 16
## The metadata of a drawing of some of a row's copies: which of the row's each is, in its order ([member Copies.which]).
const WHICH := &"which"


## The MultiMesh buffer for [param copies], each transform after [param inner] (where a mesh stands in its prop): row by row of
## the transform's 3 by 4, then the copy's tint (that of its part [param part], where it has one) as one whole number (0xRRGGBB,
## sRGB), its glow, its own number and its lit.
static func buffer(copies: Copies, inner := Transform3D.IDENTITY, part := "") -> PackedFloat32Array:
	var n := copies.count()
	var tints := copies.tints(part)
	var out := PackedFloat32Array()
	out.resize(n * STRIDE)
	for i in n:
		var t: Transform3D = copies.xforms[i] * inner
		var b := t.basis
		var o := i * STRIDE
		out[o] = b.x.x
		out[o + 1] = b.y.x
		out[o + 2] = b.z.x
		out[o + 3] = t.origin.x
		out[o + 4] = b.x.y
		out[o + 5] = b.y.y
		out[o + 6] = b.z.y
		out[o + 7] = t.origin.y
		out[o + 8] = b.x.z
		out[o + 9] = b.y.z
		out[o + 10] = b.z.z
		out[o + 11] = t.origin.z
		var c := tints[i] if i < tints.size() else Color.WHITE
		out[o + 12] = float(packed(c))
		out[o + 13] = copies.glow[i] if i < copies.glow.size() else 0.0
		out[o + 14] = copies.own[i] if i < copies.own.size() else 0.0
		out[o + 15] = copies.lit[i] if i < copies.lit.size() else 1.0
	return out


## A color as the whole number 0xRRGGBB the shader reads (sRGB, alpha left out).
static func packed(c: Color) -> int:
	return (clampi(c.r8, 0, 255) << 16) | (clampi(c.g8, 0, 255) << 8) | clampi(c.b8, 0, 255)


## Materials [param materials] (`{name: material}`) as a copy draws them: each see-through one ([method Props.see_through])
## solid in its own color - a copy is seen small, and only the opaque prop shader draws a copy's own numbers - any other as it is.
## One that says `stays_clear`, or every one where [param clear], is left clear, in its own color under every copy: for the few
## seen large.
static func drawable(materials: Dictionary, clear := false) -> Dictionary:
	var out := {}
	for k: Variant in materials:
		var m: Variant = materials[k]
		if not clear and m is Dictionary and Props.see_through(m) and not bool((m as Dictionary).get("stays_clear", false)):
			var solid := (m as Dictionary).duplicate()
			solid["kind"] = "plastic"
			solid["clarity"] = 0.0
			out[k] = solid
		else:
			out[k] = m
	return out


## The meshes of built prop [param built] ([method Props.build]) that a copy draws: each `{mesh, material, xform, name}` where it
## stands in the prop at rest, its material its own and the name that goes by - each whose shader draws a copy's own numbers
## ([method draws_copies]). A record that holds them already, under `copied`, answers those.
static func meshes_of(built: Dictionary) -> Array[Dictionary]:
	if built.has("copied"):
		return built["copied"]
	var out: Array[Dictionary] = []
	var root: Node3D = built["node"]
	_walk(root, Transform3D.IDENTITY, out)
	return out


## Whether the part named [param part] is a building's windows, each a room lit or dark by itself (shaders/rooms_lit.gdshaderinc).
static func is_window(part: String) -> bool:
	return not ColorSets.part_for(part, WINDOWS).is_empty()


## Whether the part named [param part] is a bell, which swings as its sound rings ([Tolls]).
static func is_bell(part: String) -> bool:
	return not ColorSets.part_for(part, BELLS).is_empty()


## Material [param mat] of mesh [param m] ([method meshes_of]) told where it hangs from, the middle of its top, if it is a bell.
static func hang(mat: ShaderMaterial, m: Dictionary) -> void:
	mat.set_shader_parameter("grows_from", (m["xform"] as Transform3D).affine_inverse().origin)
	if not is_bell(m["name"]):
		return
	var box := (m["mesh"] as Mesh).get_aabb()
	var top := box.get_center() + Vector3.UP * box.size.y * 0.5
	mat.set_shader_parameter("hung", Vector4(top.x, top.y, top.z, 1.0))


## Whether the part named [param part] is a mass of leaves, drawn broken as leaves are far away ([TieredProps]).
static func is_leaves(part: String) -> bool:
	return not ColorSets.part_for(part, LEAVES).is_empty()


## Whether a copy is drawn by [param shader]: the opaque prop shader, or one made from it ([Ornaments]), which draws its own
## numbers, or glass that stays clear ([method drawable]) - never a lens, which only shares their include.
static func draws_copies(shader: Shader) -> bool:
	return shader != null and (shader.code.contains("inst_tint") or shader == GLASS)


## Every mesh under [param node]: what moves or works hangs from a node of its own (`moves N`, `works N`: [method Props.build]),
## where it was built while it is at rest.
static func _walk(node: Node3D, at: Transform3D, out: Array[Dictionary]) -> void:
	for child in node.get_children():
		if not (child is Node3D):
			continue
		var c := child as Node3D
		var here := at * c.transform
		if c is MeshInstance3D:
			var mi := c as MeshInstance3D
			var mat := mi.material_override as ShaderMaterial
			if mi.mesh != null and mat != null and draws_copies(mat.shader):
				var m := {"mesh": mi.mesh, "material": mat, "xform": here, "name": String(mi.get_meta("material", ""))}
				if String(mi.get_meta("shape", "")) == "face" and not Wanders.is_wing(m["name"]):
					m["mesh"] = laid(mi.mesh as ArrayMesh, here)
					m["xform"] = Transform3D.IDENTITY
				out.append(m)
		_walk(c, here, out)


## Mesh [param mesh] with its points where [param at] stands them. A flat face hangs in its prop by a transform of its own, and a
## MultiMesh draws a mirrored one inside out, seen from behind alone; laid, both of a pair show, and all a prop has of one
## material stand one way and are one draw ([method TieredProps.merged]).
static func laid(mesh: ArrayMesh, at: Transform3D) -> ArrayMesh:
	if mesh == null or mesh.get_surface_count() != 1:
		return mesh
	var arrays := MadeOf.arrays(mesh, 0).duplicate()
	var points: PackedVector3Array = (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).duplicate()
	var normals: PackedVector3Array = (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array).duplicate()
	var turned := at.basis.inverse().transposed()
	for i in points.size():
		points[i] = at * points[i]
		normals[i] = (turned * normals[i]).normalized()
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mirrored := at.basis.determinant() < 0.0
	if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
		var along: PackedFloat32Array = (arrays[Mesh.ARRAY_TANGENT] as PackedFloat32Array).duplicate()
		for i in range(0, along.size(), 4):
			var t := (at.basis * Vector3(along[i], along[i + 1], along[i + 2])).normalized()
			along[i] = t.x
			along[i + 1] = t.y
			along[i + 2] = t.z
			along[i + 3] *= -1.0 if mirrored else 1.0
		arrays[Mesh.ARRAY_TANGENT] = along
	var index: PackedInt32Array = (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).duplicate() \
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
	if mirrored:
		for i in range(0, index.size(), 3):
			var second := index[i + 1]
			index[i + 1] = index[i + 2]
			index[i + 2] = second
	arrays[Mesh.ARRAY_INDEX] = index
	var flags := mesh.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM_BASE << Mesh.ARRAY_FORMAT_CUSTOM_BASE
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, flags)
	MadeOf.tell(out, [Mesh.PRIMITIVE_TRIANGLES, arrays, flags])
	return out


## Built prop [param built] drawn at every copy of [param copies]: a node holding a MultiMeshInstance3D for each of its meshes,
## the copies casting shadows when [param shadows], drawn no farther than [param far] meters (0: however far). Off the tree; the
## built prop's own node is the caller's to free.
static func drawn(built: Dictionary, copies: Copies, shadows := true, far := 0.0) -> Node3D:
	var holder := Node3D.new()
	holder.name = "Instanced"
	if copies.count() == 0:
		return holder
	var buffers := {}
	for m: Dictionary in meshes_of(built):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = m["mesh"]
		mm.instance_count = copies.count()
		var part := ColorSets.part_for(m["name"], copies.parts)
		var told: PackedFloat32Array = buffers.get_or_add([m["xform"], part], PackedFloat32Array())
		if told.is_empty():
			told = buffer(copies, m["xform"], part)
			buffers[[m["xform"], part]] = told
		mm.buffer = told
		MadeOf.tell(mm, told)
		var mat := PropBuilds.material_copy(m["material"] as ShaderMaterial) as ShaderMaterial
		mat.set_shader_parameter("instanced", true)
		mat.set_shader_parameter("window", is_window(m["name"]))
		hang(mat, m)
		mat.set_shader_parameter("wing", Wanders.is_wing(m["name"]))
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows \
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			mmi.visibility_range_end = far
		holder.add_child(mmi)
	return holder


## How many triangles drawing built prop [param built] [param count] times costs.
static func triangles(built: Dictionary, count: int) -> int:
	var each := 0
	for m: Dictionary in meshes_of(built):
		var mesh: Mesh = m["mesh"]
		for s in mesh.get_surface_count():
			each += (MadeOf.arrays(mesh, s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return each * count
