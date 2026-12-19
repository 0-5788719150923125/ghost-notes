extends MeshInstance3D
class_name LensFlare

## LensFlare - what the lens throws across the frame from the bright suns in view ([WorldLook], lens_flare.gdshader): ghosts, a
## halo, rays and a streak, in each sun's own color. A sun goes out as it leaves the frame or something comes before it, read off
## the depth as the frame is drawn, by each eye for itself.
##
## ITS SUNS are the nodes of its own world in two groups: [constant SUNS], things that shine (the node at its middle, metas
## `color` a Color, `radius` in meters, `bright` 1 for the show's own sun), and [constant SKY_SUNS], a sky's (metas `toward` the
## way to it, `color`, `radius` in radians, `bright`). Read as the frame is about to be drawn, so they are where the show has
## them.
##
## Test: tests/render/world_look_check.gd.

const SHADER := preload("res://shaders/lens_flare.gdshader")
const SUNS := &"bright_suns"
const SKY_SUNS := &"sky_suns"
## As many as the shader weighs (its MOST); it keeps the four strongest.
const MOST := 12
## Over all that is drawn in the world, under what is laid over the frame ([OverFrame], 100).
const PRIORITY := 90

var _mat: ShaderMaterial = null


func _init() -> void:
	name = "LensFlare"
	WorldLook.cover(self)


## The look [param look] ([method WorldLook.sanitize]) taken up.
func take(look: Dictionary) -> void:
	var amount := float(look["flare"])
	visible = amount > 0.0
	if not visible:
		_mat = null
		material_override = null
		return
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = SHADER
		_mat.render_priority = PRIORITY
	material_override = _mat
	_mat.set_shader_parameter("amount", amount)


func _enter_tree() -> void:
	RenderingServer.frame_pre_draw.connect(_before_drawn)


func _exit_tree() -> void:
	RenderingServer.frame_pre_draw.disconnect(_before_drawn)


func _before_drawn() -> void:
	if not visible:
		return
	var place := PackedVector4Array()
	var tint := PackedVector4Array()
	suns_of(self, place, tint)
	_mat.set_shader_parameter("count", place.size())
	place.resize(MOST)
	tint.resize(MOST)
	_mat.set_shader_parameter("place", place)
	_mat.set_shader_parameter("tint", tint)


## The suns hung in the world [param among] stands in, each its middle and its radius (m), into [param place]: the first
## [constant MOST].
static func hung_in(among: Node3D, place: PackedVector4Array) -> void:
	var here := among.get_viewport()
	for n in among.get_tree().get_nodes_in_group(SUNS):
		var sun := n as Node3D
		if sun != null and place.size() < MOST and sun.get_viewport() == here and sun.is_visible_in_tree():
			var at := sun.global_position
			place.append(Vector4(at.x, at.y, at.z, float(sun.get_meta(&"radius", 0.01))))


## The suns shining in the world [param among] stands in, as the shader takes them: where each is and its radius into [param
## place] (a sky's the way to it, its radius under 0), its color and how bright into [param tint]; at most [constant MOST], the
## brightest for how large they look from the eye where there are more.
static func suns_of(among: Node3D, place: PackedVector4Array, tint: PackedVector4Array) -> void:
	var here := among.get_viewport()
	var eye := here.get_camera_3d()
	var rows: Array[Vector4] = []
	var tints: Array[Vector4] = []
	var much: Array[float] = []
	for group: StringName in [SKY_SUNS, SUNS]:
		for n in among.get_tree().get_nodes_in_group(group):
			var sun := n as Node3D
			if sun == null or sun.get_viewport() != here or not sun.is_visible_in_tree():
				continue
			var bright := float(sun.get_meta(&"bright", 1.0))
			if bright <= 0.0:
				continue
			var radius := float(sun.get_meta(&"radius", 0.01))
			var at := sun.global_position
			var large := 1e3
			if group == SKY_SUNS:
				at = sun.get_meta(&"toward", Vector3.UP)
				radius = -maxf(radius, 1e-4)
			elif eye != null:
				large = radius / maxf(at.distance_to(eye.global_position), 1e-4)
			var c := (sun.get_meta(&"color", Color.WHITE) as Color).srgb_to_linear()
			rows.append(Vector4(at.x, at.y, at.z, radius))
			tints.append(Vector4(c.r, c.g, c.b, bright))
			much.append(bright * large)
	var order := range(rows.size())
	if rows.size() > MOST:
		order.sort_custom(func(a: int, b: int) -> bool: return much[a] > much[b])
	for i: int in order.slice(0, MOST):
		place.append(rows[i])
		tint.append(tints[i])
