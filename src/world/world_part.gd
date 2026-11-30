extends FormatPart
class_name WorldPart

## WorldPart - the 3D world a format is seen in (next/formats_as_data.md), a part any format with one names first in its
## definition: the node its world is built under ([member Format.world_root]), the environment it is seen through ([member
## Format.world_env]: its background, the room's ambient light, the tonemapper at its exposure, the Graphics menu's quality) and
## the eye that sees it ([member Format.world_camera]: its lens and how near and far it sees, standing at `eye` looking at `look`
## until a part or the format moves it) - and the stage set as every 3D world sets it ([constant STAGE]), given back as the format
## leaves. Its cast is its own: the Director's scenes stand in as a hidden placeholder.
##
## Built as the format is mounted, so the parts after it in the definition (a set, an environment) find the world standing.
##
## Test: tests/formats/format_parts_check.gd (a format made of parts alone stands a world and sees it).

const FIELDS := {
	"background": {"label": "Background", "type": "color", "default": [0.0, 0.0, 0.0],
		"blurb": "What is seen where nothing stands, `[r, g, b]`."},
	"ambient": {"label": "Ambient", "type": "color", "default": [0.05, 0.05, 0.06],
		"blurb": "How little the room gives back where no light falls, `[r, g, b]` (its lights are its set's and the Environment's)."},
	"ambient_energy": {"label": "Ambient strength", "type": "num", "default": 1.0,
		"blurb": "How strongly that ambient light shines."},
	"exposure": {"label": "Exposure", "type": "num", "default": 1.0,
		"blurb": "The tonemapper's exposure ([Tonemaps]); none: the environment part sets it."},
	"glow": {"label": "Glow", "type": "map", "default": {},
		"blurb": "A glow round what is brightest, `{intensity, bloom, threshold}` (none: no glow)."},
	"fog": {"label": "Fog", "type": "map", "default": {},
		"blurb": "A fog through the world, `{color: [r, g, b], density}` (none: no fog; the environment part's own fog is its)."},
	"eye": {"label": "Eye", "type": "vec3", "default": [0.0, 1.3, 0.0], "blurb": "Where the eye stands (meters, the world's)."},
	"look": {"label": "Looks at", "type": "vec3", "default": [0.0, 1.27, -0.95], "blurb": "What the eye looks at."},
	"fov": {"label": "Lens", "type": "num", "default": 28.0, "blurb": "The eye's lens: degrees, the frame's short side."},
	"near": {"label": "Nearest", "type": "num", "default": 0.02, "blurb": "How near the eye sees (meters)."},
	"far": {"label": "Farthest", "type": "num", "default": 30.0, "blurb": "How far the eye sees (meters)."},
	"room": {"label": "Room", "type": "text", "default": "",
		"blurb": "The role of the thing that is the room round the set: cut away where the eye stands outside it (none: no room)."},
	"room_wall": {"label": "Room's walls", "type": "num", "default": 0.3,
		"blurb": "How thick the room's walls, floor and ceiling are (meters)."},
}

## The stage as every 3D world sets it: 4x MSAA; one big positional shadow atlas whose first two quadrants are each one slot (a
## lamp's or candle's shadow a slot of its own of a big atlas, debanded: the stage's own atlas shows a diagonal moire of a lamp's
## shadow map on a page) and the other two in fours for everything else cast (an omni light takes two). 8192 (128 MB): a candle's
## slot is 2048 texels, its cube drawn at half that, and the normal bias a filter needs ([ShadowFilter]) is counted in texels, so
## at 4096 every shadow is lifted twice as far off what cast it. Debanding: a candle's pool on something smooth and dark falls off
## over a few levels of 8 bits, each a ring round the flame; dithered, they are gone.
const STAGE := {"msaa_3d": Viewport.MSAA_4X, "use_debanding": true, "positional_shadow_atlas_size": 8192,
	"positional_shadow_atlas_quad_0": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1,
	"positional_shadow_atlas_quad_1": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1,
	"positional_shadow_atlas_quad_2": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4,
	"positional_shadow_atlas_quad_3": Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4}

var _stage: SubViewport = null
var _placeholder: GhostScene = null
var _stage_was := {}


func mount(st: SubViewport) -> void:
	_stage = st
	_stage_was = {}
	for k in STAGE:
		_stage_was[k] = st.get(k)
		st.set(k, STAGE[k])
	var root := Node3D.new()
	root.name = "%sWorld" % format.key.capitalize().replace(" ", "")
	format.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = color("background")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = color("ambient")
	env.ambient_light_energy = float(setting("ambient_energy"))
	if setting("exposure") != null:
		Tonemaps.dress(env, float(setting("exposure")))
	var glow: Dictionary = setting("glow") if setting("glow") is Dictionary else {}
	if not glow.is_empty():
		env.glow_enabled = true
		env.glow_intensity = float(glow.get("intensity", 0.8))
		env.glow_bloom = float(glow.get("bloom", 0.0))
		env.glow_hdr_threshold = float(glow.get("threshold", 1.0))
	var fog: Dictionary = setting("fog") if setting("fog") is Dictionary else {}
	if not fog.is_empty():
		env.fog_enabled = true
		env.fog_light_color = FormatPart.as_color(fog.get("color", [0.1, 0.1, 0.1]))
		env.fog_density = float(fog.get("density", 0.01))
		env.fog_aerial_perspective = 0.0
		env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	Graphics.dress(env)
	var cam := Camera3D.new()
	cam.fov = float(setting("fov"))
	cam.near = float(setting("near"))
	cam.far = float(setting("far"))
	cam.environment = env
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = false
	cam.attributes = attrs
	root.add_child(cam)
	cam.transform = Transform3D(Basis.looking_at(vec3("look") - vec3("eye"), Vector3.UP), vec3("eye"))
	cam.current = true
	format.world_root = root
	format.world_env = env
	format.world_camera = cam
	# (the Director's scenes are never drawn here: a hidden one stands in for them)
	_placeholder = GhostScene.new()
	_placeholder.init_with_seed(1, "drift")
	_placeholder.visible = false
	format.add_child(_placeholder)


## A format seen in a world of its own draws its own cast, never the Director's scenes.
func owns_cast() -> bool:
	return true


func take_over(_outgoing: GhostScene) -> GhostScene:
	return _placeholder


## The room seen into from outside: while the eye stands outside its inside (a paused show looked over from far off), what stands
## between the eye and the inside is left out of every part of it (prop.gdshader's cutaway) - from inside, nothing is.
func after_advance(_delta: float) -> void:
	var role := String(setting("room"))
	var rigs: Dictionary = format.world_set.get("rigs", {})
	var cam := format.world_camera
	if role.is_empty() or not rigs.has(role) or cam == null or not cam.is_inside_tree():
		return
	var room: PropRig = rigs[role]
	if room != _room:
		_room = room
		_room_cut = -1
	var box := SetPlaces.box_of(room.node)
	var parent := room.node.get_parent() as Node3D
	if parent != null and parent.is_inside_tree():
		box = parent.global_transform * box
	# (its inside: the walls, floor and ceiling taken off)
	box = box.grow(-float(setting("room_wall")))
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return
	var outside := 1 if not box.has_point(cam.global_position) else 0
	if outside == _room_cut:
		return
	_room_cut = outside
	for mi in room.node.find_children("*", "GeometryInstance3D", true, false):
		var mat := (mi as GeometryInstance3D).material_override as ShaderMaterial
		if mat == null:
			continue
		mat.set_shader_parameter("cut_on", float(outside))
		mat.set_shader_parameter("cut_lo", box.position)
		mat.set_shader_parameter("cut_hi", box.end)


var _room: PropRig = null
var _room_cut := -1                    # whether the room is cut away now; -1 not yet said


## The stage given back its own settings as the format leaves.
func _exit_tree() -> void:
	if _stage != null and is_instance_valid(_stage):
		for k in _stage_was:
			_stage.set(k, _stage_was[k])
	_stage_was = {}


## Where format [param key]'s eye stands, what it looks at and its lens, as its definition's world part writes them.
static func eye_of(key: String) -> Vector3:
	return FormatPart.as_vec3(Format.part_settings(key, "world").get("eye", FIELDS["eye"]["default"]))


static func look_of(key: String) -> Vector3:
	return FormatPart.as_vec3(Format.part_settings(key, "world").get("look", FIELDS["look"]["default"]))


static func fov_of(key: String) -> float:
	return float(Format.part_settings(key, "world").get("fov", FIELDS["fov"]["default"]))
