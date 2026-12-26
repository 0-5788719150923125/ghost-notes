extends FormatPart
class_name WorldPart

## WorldPart - the 3D world a format is seen in (next/formats_as_data.md), a part any format with one names first in its
## definition: the node its world is built under ([member Format.world_root]), the environment it is seen through ([member
## Format.world_env]: its background, the room's ambient light, the tonemapper at its exposure, the Graphics menu's quality) and
## the eye that sees it ([member Format.world_camera]: its lens and how near and far it sees, standing at `eye` looking at `look`
## until a part or the format moves it) - and the stage set as every 3D world sets it ([constant WorldStage.STAGE]), given back as
## the format leaves. Its cast is its own: the Director's scenes stand in as a hidden placeholder, unless a part after it casts
## them (`stands_in`).
##
## Built as the format is mounted, so the parts after it in the definition (a set, an environment) find the world standing.
##
## Test: tests/format/format_parts_check.gd (a format made of parts alone stands a world and sees it).

const FIELDS := {
	"background": {"label": "Background", "type": "color", "default": "#000000",
		"blurb": "What is seen where nothing stands."},
	"ambient": {"label": "Ambient", "type": "color", "default": "#0d0d0f",
		"blurb": "How little the room gives back where no light falls (its lights are its set's and the Environment's)."},
	"ambient_energy": {"label": "Ambient strength", "type": "number", "default": 1.0,
		"blurb": "How strongly that ambient light shines."},
	"exposure": {"label": "Exposure", "type": "number", "default": 1.0,
		"blurb": "The tonemapper's exposure ([Tonemaps]); none: the environment part sets it."},
	"glow": {"label": "Glow", "type": "map",
		"fields": {"intensity": {"type": "number"}, "bloom": {"type": "number"}, "threshold": {"type": "number"},
		"strength": {"type": "number"}, "hdr_scale": {"type": "number"},
		"blend": {"type": "choice", "options": ["additive", "screen", "softlight", "replace", "mix"]},
		"levels": {"type": "list", "of": {"type": "fraction"}}, "burning": {"type": "toggle"}}, "default": {},
		"blurb": "A glow round what is brightest, `{intensity, bloom, threshold, strength, hdr_scale, blend, levels}` - `blend` \"additive\", \"screen\", \"softlight\", \"replace\" or \"mix\", `levels` each level's share from the finest, `burning` whether it is there only while something burns on the set (none: no glow)."},
	"fog": {"label": "Fog", "type": "map", "fields": {"color": {"type": "color"}, "density": {"type": "number"}}, "default": {},
		"blurb": "A fog through the world, `{color, density}` (none: no fog; the environment part's own fog is its)."},
	"mirrored": {"label": "Mirrored", "type": "map", "default": {},
		"fields": {"shape": {"type": "choice", "options": ["room", "sky"]}, "least": {"type": "number"}},
		"blurb": "What polished things reflect where nothing stands, `{shape, least}` - `shape` a \"room\" with a soft window or the open \"sky\", as bright as the ambient light and never darker than `least`, a level from 0 to 1 ([MirroredRoom]; none: they reflect black)."},
	"contact": {"label": "Contact shade", "type": "map", "default": {},
		"fields": {"reach": {"type": "meters"}, "depth": {"type": "number"}},
		"blurb": "The soft shade in the ambient light where things meet, `{reach, depth}` ([ContactShade]; none: no shade)."},
	"eye": {"label": "Eye", "type": "vec3", "default": [0.0, 1.3, 0.0], "blurb": "Where the eye stands (meters, the world's)."},
	"look": {"label": "Looks at", "type": "vec3", "default": [0.0, 1.27, -0.95], "blurb": "What the eye looks at."},
	"fov": {"label": "Lens", "type": "degrees", "default": 28.0, "blurb": "The eye's lens: degrees, the frame's short side."},
	"near": {"label": "Nearest", "type": "meters", "default": 0.02, "blurb": "How near the eye sees."},
	"far": {"label": "Farthest", "type": "meters", "max": 80.0, "default": 30.0, "blurb": "How far the eye sees."},
	"room": {"label": "Room", "type": "ref", "to": "roles", "default": "",
		"blurb": "The role of the thing that is the room round the set: cut away where the eye stands outside it (none: no room)."},
	"room_wall": {"label": "Room's walls", "type": "meters", "default": 0.3,
		"blurb": "How thick the room's walls, floor and ceiling are."},
	"stands_in": {"label": "Stands in", "type": "toggle", "default": true,
		"blurb": "Whether a hidden scene of its own stands in for the Director's: off where a part after it casts the show's scenes into the world (framed scenes)."},
}


## A glow's blend by name.
const GLOW_BLENDS := {"additive": Environment.GLOW_BLEND_MODE_ADDITIVE, "screen": Environment.GLOW_BLEND_MODE_SCREEN,
	"softlight": Environment.GLOW_BLEND_MODE_SOFTLIGHT, "replace": Environment.GLOW_BLEND_MODE_REPLACE,
	"mix": Environment.GLOW_BLEND_MODE_MIX}

var _stage: SubViewport = null
var _placeholder: GhostScene = null
var _stage_was := {}
var _mirrored: MirroredRoom = null     # what its polished things reflect


func mount(st: SubViewport) -> void:
	_stage = st
	_stage_was = {}
	for k: Variant in WorldStage.STAGE:
		_stage_was[k] = st.get(k)
		st.set(k, WorldStage.STAGE[k])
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
		env.glow_enabled = not bool(glow.get("burning", false))
		env.glow_intensity = float(glow.get("intensity", 0.8))
		env.glow_bloom = float(glow.get("bloom", 0.0))
		env.glow_hdr_threshold = float(glow.get("threshold", 1.0))
		env.glow_strength = float(glow.get("strength", env.glow_strength))
		env.glow_hdr_scale = float(glow.get("hdr_scale", env.glow_hdr_scale))
		if glow.has("blend"):
			env.glow_blend_mode = GLOW_BLENDS[String(glow["blend"])]
		var levels: Array = glow.get("levels", []) if glow.get("levels") is Array else []
		for i in mini(levels.size(), 7):
			env.set_glow_level(i, float(levels[i]))
	var fog: Dictionary = setting("fog") if setting("fog") is Dictionary else {}
	if not fog.is_empty():
		env.fog_enabled = true
		env.fog_light_color = FormatPart.as_color(fog.get("color", "#1a1a1a"))
		env.fog_density = float(fog.get("density", 0.01))
		env.fog_aerial_perspective = 0.0
		env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	Graphics.dress(env)
	var mirrored: Dictionary = setting("mirrored") if setting("mirrored") is Dictionary else {}
	_mirrored = MirroredRoom.hang(env, String(mirrored.get("shape", "")), float(mirrored.get("least", 0.0)))
	var contact: Dictionary = setting("contact") if setting("contact") is Dictionary else {}
	if not contact.is_empty():
		ContactShade.dress(env, float(contact.get("reach", 0.0)), float(contact.get("depth", 0.0)))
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
	WorldLook.hang(root, env)
	format.world_root = root
	format.world_env = env
	format.world_camera = cam
	format.looks_down_to = vec3("look").y
	# (the Director's scenes are never drawn here: a hidden one stands in for them)
	_placeholder = GhostScene.new()
	_placeholder.init_with_seed(1, "drift")
	_placeholder.visible = false
	format.add_child(_placeholder)


## Something burns on the world's set now, or ([param on] false) nothing does: a glow that is `burning`'s is on only then.
func burns(on: bool) -> void:
	var glow: Dictionary = setting("glow") if setting("glow") is Dictionary else {}
	if bool(glow.get("burning", false)) and format.world_env != null:
		format.world_env.glow_enabled = on


## A format seen in a world of its own draws its own cast, never the Director's scenes.
func owns_cast() -> bool:
	return true


## The settings its frame reads, read once into typed fields (again as a note sets one, [method settings_changed]).
func _take_settings() -> void:
	_settings_taken = true
	_room_role = String(setting("room"))
	_room_wall = float(setting("room_wall"))


func settings_changed() -> void:
	_settings_taken = false


var _settings_taken := false
var _room_role := ""
var _room_wall := 0.0


func take_over(_outgoing: GhostScene) -> GhostScene:
	return _placeholder if bool(setting("stands_in")) else null


## The room seen into from outside: while the eye stands outside its inside (a paused show looked over from far off), what stands
## between the eye and the inside is left out of every part of it (prop.gdshader's cutaway) - from inside, nothing is.
func after_advance(_delta: float) -> void:
	if _mirrored != null:
		_mirrored.follow()
	if not _settings_taken:
		_take_settings()
	var role := _room_role
	if not is_same(format.world_set, _set_seen):
		_set_seen = format.world_set
		_set_rigs = _set_seen.get("rigs", {})
	var rigs := _set_rigs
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
	box = box.grow(-_room_wall)
	if box.size.x <= 0.0 or box.size.y <= 0.0 or box.size.z <= 0.0:
		return
	# (from where the eye is drawn: a look over the paused show is laid on the eye after the parts advance)
	var outside := 1 if not box.has_point(format.eye_drawn()) else 0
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
var _set_seen: Dictionary = {}         # the set stood the room is looked for in, and its rigs
var _set_rigs: Dictionary = {}
var _room_cut := -1                    # whether the room is cut away now; -1 not yet said


## The stage given back its own settings as the format leaves.
func _exit_tree() -> void:
	if _stage != null and is_instance_valid(_stage):
		for k: Variant in _stage_was:
			_stage.set(k, _stage_was[k])
	_stage_was = {}


## Back on its stage after leaving it (a table built away on a worker, the whole format out of the tree meanwhile): the stage set
## as every 3D world sets it again.
func _enter_tree() -> void:
	if _stage == null or not is_instance_valid(_stage) or not _stage_was.is_empty():
		return
	for k: Variant in WorldStage.STAGE:
		_stage_was[k] = _stage.get(k)
		_stage.set(k, WorldStage.STAGE[k])


## Where format [param key]'s eye stands, what it looks at and its lens, as its definition's world part writes them.
static func eye_of(key: String) -> Vector3:
	return FormatPart.as_vec3(Format.part_settings(key, "world").get("eye", FIELDS["eye"]["default"]))


static func look_of(key: String) -> Vector3:
	return FormatPart.as_vec3(Format.part_settings(key, "world").get("look", FIELDS["look"]["default"]))


static func fov_of(key: String) -> float:
	return float(Format.part_settings(key, "world").get("fov", FIELDS["fov"]["default"]))
