extends "res://tests/probe_case.gd"

## ink_hand_over_check - a world in ink ([InkSheet]) while a thing goes from one drawing to the next
## (shaders/handed_over.gdshaderinc): the two share out the frame's points, neither lies just where the other does, and the ink
## reads nothing but how far off each point is. It holds:
##
## - a round thing half way from one drawing to the next is inked no more than by either alone, within its outline;
## - what is cut in faces is creased along them still, about as much half way over as before;
## - control: a round thing whose points are truly in and out is inked, so the picture would show it.
##
##   GHOST_PROBE_GPU=1 tests/run_boot_probe.sh tests/render/ink_hand_over_check.gd 90 [--look: its pictures into dist/ink_hand_over/]

const PX := 720
const CODE := """shader_type spatial;
render_mode cull_back;
#include "res://shaders/handed_over.gdshaderinc"
uniform vec2 share = vec2(0.0, 1.0);
uniform float rough = 0.0;
uniform vec3 color = vec3(0.95, 0.6, 0.25);
varying vec3 own;
void vertex() { own = VERTEX; VERTEX += NORMAL * rough * sign(sin(VERTEX.x * 90.0) * sin(VERTEX.y * 90.0)); }
void fragment() { if (handed_off(share, FRAGCOORD.xy)) { discard; } ALBEDO = color; ROUGHNESS = 1.0; SPECULAR = 0.0; }
"""

var _view: SubViewport
var _shader := Shader.new()
var _sheet: InkSheet
var _points := PackedInt32Array()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	_shader.code = CODE
	_view = SubViewport.new()
	_view.size = Vector2i(PX, PX)
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.6, 0.7, 0.8)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	_view.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 35, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 8.0
	_view.add_child(sun)
	var eye := Camera3D.new()
	eye.fov = 36.0
	eye.position = Vector3(0, 0, 4)
	_view.add_child(eye)
	eye.make_current()
	_sheet = InkSheet.new(env.environment)
	_view.add_child(_sheet)
	_sheet.take({"contours": 0.5, "hatching": 0.23, "ink": "#0f0d0d"})
	var fine := _ball(160)
	var coarse := _ball(52)
	var alone := maxf(await _inked("fine", [[fine, 0.0, 1.0]]), await _inked("coarse", [[coarse, 0.0, 1.0]]))
	for share: float in [0.15, 0.5, 0.85]:
		var over := await _inked("over_%d" % roundi(share * 100), [[fine, 0.0, share], [coarse, share, 1.0]])
		_ok(over < alone + 0.004, "a round thing %.2f of the way over is inked as before (%.4f of it, alone %.4f)"
			% [share, over, alone])
	var rough := await _inked("rough", [[fine, 0.0, 1.0]], 0.02)
	_ok(rough > alone + 0.02, "CONTROL: one truly in and out is inked (%.4f)" % rough)
	var cut := _ball(14)
	var other := _ball(14)
	other.radius = 0.4985
	other.height = 0.997
	# (its lines alone, with no shade to hatch)
	_sheet.take({"contours": 0.5, "hatching": 0.0, "ink": "#0f0d0d"})
	var smooth := await _inked("smooth", [[fine, 0.0, 1.0]])
	var edges := await _inked("cut", [[cut, 0.0, 1.0]])
	var half := await _inked("cut_over", [[cut, 0.0, 0.5], [other, 0.5, 1.0]])
	_ok(edges > smooth + 0.003 and half > edges * 0.4 and half < edges * 1.8,
		"what is cut in faces is creased along them, and half way over (%.4f, %.4f; one that is not %.4f)"
			% [edges, half, smooth])
	print("ink_hand_over_check: %s" % ("ALL OK" if _fails == 0 else "%d FAILED" % _fails))
	get_tree().quit(0 if _fails == 0 else 1)


func _ball(sides: int) -> SphereMesh:
	var out := SphereMesh.new()
	out.radial_segments = sides
	out.rings = sides / 2
	return out


## How much of what is within the outline is ink, the things [param drawn] (`[mesh, from, to]` each, its share of the points)
## standing there.
func _inked(name: String, drawn: Array, rough := 0.0) -> float:
	var held: Array[Node] = []
	for row: Array in drawn:
		var mat := ShaderMaterial.new()
		mat.shader = _shader
		mat.set_shader_parameter("share", Vector2(row[1], row[2]))
		mat.set_shader_parameter("rough", rough)
		var node := MeshInstance3D.new()
		node.mesh = row[0]
		node.material_override = mat
		_view.add_child(node)
		held.append(node)
	_sheet.show()
	for _i in 4:
		await RenderingServer.frame_post_draw
	var img := _view.get_texture().get_image()
	_sheet.hide()
	for _i in 3:
		await RenderingServer.frame_post_draw
	var bare := _view.get_texture().get_image()
	if OS.get_cmdline_user_args().has("--look"):
		DirAccess.make_dir_recursive_absolute("res://dist/ink_hand_over")
		img.save_png("res://dist/ink_hand_over/%s.png" % name)
	for node in held:
		node.free()
	img.convert(Image.FORMAT_L8)
	bare.convert(Image.FORMAT_L8)
	var inked := img.get_data()
	var plain := bare.get_data()
	var dark := 0
	for k in _within():
		dark += int(inked[k] < plain[k] * 0.85)
	return float(dark) / _within().size()


## The points looked at: a ball half a meter round at four, a circle this many points round its middle, in from its outline.
func _within() -> PackedInt32Array:
	if _points.is_empty():
		var r := 0.4 / (4.0 * tan(deg_to_rad(18.0))) * PX * 0.5
		for y in PX:
			for x in PX:
				if Vector2(x - PX * 0.5, y - PX * 0.5).length() < r:
					_points.append(y * PX + x)
	return _points
