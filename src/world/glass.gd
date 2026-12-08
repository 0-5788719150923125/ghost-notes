extends RefCounted
class_name Glass

## Glass - a picture shown on a thing's face, as a screen's glass shows it (next/formats_as_data.md):
## `shaders/dispatch_screen.gdshader` told what the make's face says of its glass ([constant Props.SHAPES] `face`: its `glass`, a
## round one masked round). What any part with a screen binds its picture by ([method material], [method of_face]) and lights by
## the grid ([method power]).
##
## Test: tests/legacy/bespoke/dispatch_check.gd (the Dispatch desk's screens).

const SHADER := "res://shaders/dispatch_screen.gdshader"


## A screen's canvas: a 2D viewport of [param size] under [param owner], drawn once each time it is asked ([constant
## SubViewport.UPDATE_ONCE]), [param face]
## (where given) drawing in it.
static func canvas(owner: Node, size: Vector2i, face: Node = null) -> SubViewport:
	var vp := SubViewport.new()
	vp.size = size
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	owner.add_child(vp)
	if face != null:
		vp.add_child(face)
	return vp


## The screen shader's settings for a make's face [param part] ([PropRig.face_part]): its glass's, and a round face masked round.
static func of_face(part: PropPart) -> Dictionary:
	var out: Dictionary = part.glass.duplicate() if part != null else {}
	out["round_mask"] = 1.0 if part != null and part.outline == "round" else 0.0
	return out


## A glass showing [param tex] (none: dark until told) in [param tint], told [param opts] ([method of_face]).
static func material(tex: Texture2D, tint: Color, opts: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(SHADER)
	m.set_shader_parameter("has_face", tex != null)
	if tex != null:
		m.set_shader_parameter("face", tex)
	m.set_shader_parameter("tint", tint)
	for k: Variant in opts:
		m.set_shader_parameter(String(k), opts[k])
	return m


## Glass [param m] as lit as [param level] (0-1), told whether it is coming up ([param rising]: a warm-up, never a collapse).
static func power(m: ShaderMaterial, level: float, rising: bool) -> void:
	if m != null:
		m.set_shader_parameter("power", level)
		m.set_shader_parameter("rising", rising)


## Thing [param role]'s face [param face] in the set [param stood] given glass [param tex], [param flat] a panel with no tube's
## roll of brightness: the material put on it, null where the set has no such face.
static func bind(stood: Dictionary, role: String, face: String, tex: Texture2D, flat := false) -> ShaderMaterial:
	var rig: Variant = (stood.get("rigs", {}) as Dictionary).get(role)
	var node: MeshInstance3D = (rig as Object).call("face", face) if rig is Object else null
	if node == null:
		return null
	var opts := of_face((rig as Object).call("face_part", face))
	if flat:
		opts["flicker"] = 0.0
	var m := material(tex, Color.WHITE, opts)
	node.material_override = m
	return m


## [param own], a color made to go with [param from], made to go with [param to] instead: [param to]'s hue, its saturation and
## brightness scaled by how far [param to]'s are from [param from]'s (a pale tint stays paler than the color, a gray one goes
## gray). [param own] itself where the two are the same color to 8 bits.
static func tinted(own: Color, from: Color, to: Color) -> Color:
	if from.to_html(false) == to.to_html(false):
		return own
	var s := clampf(own.s * to.s / maxf(from.s, 0.001), 0.0, 1.0)
	var v := clampf(own.v * to.v / maxf(from.v, 0.001), 0.0, 1.0)
	return Color.from_hsv(to.h if to.s > 0.001 else own.h, s, v, own.a)
