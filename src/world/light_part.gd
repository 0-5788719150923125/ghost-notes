extends FormatPart
class_name LightPart

## LightPart - a set's light as a part (next/formats_as_data.md): a lamp hung over the set and aimed at it, a soft fill from
## above, and the set's own light ([SetLight]: the flames standing on the set with their glow, heat and shadows, the rig its
## `light` builds, the room's ambient), lit again as the ground under it is repainted. What holds the show's plan hands it what it
## reads ([method hand]: where the flames stand, the eye, the room, the ground's lightness and the paper's) and aims its lamp
## ([method aim]); the show's frame asks it to [method tick]. Its lamp casts on a ground's scale, a tabletop's biases, softened by
## its filter alone.
##
## Built where the format is mounted, before the things it lights; nothing in it needs the tree once mounted (a table is lit on a
## worker).
##
## Test: tests/legacy/bespoke/table_light_check.gd, tests/legacy/bespoke/held_light_unit.gd.

## The set's light, handed what it reads ([method hand]): what flames, lights and shadows the set's things add go through it.
var rig := SetLight.new()
## The lamp over the set and its fill.
var lamp: SpotLight3D
var fill: DirectionalLight3D
## How its flames flicker: one field of noise for them all.
var noise := FastNoiseLite.new()
## A light per lit thing: `{light, base, light_base, energy, flames: [{mesh, base, flicker, glow}]}`, as the set's things add
## them.
var lights: Array = []
## The ground's painting the set was last lit for ([method relight]).
var lit_for: Texture2D = null


func mount(_st: SubViewport) -> void:
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 1.0
	var root := format.world_root
	lamp = SpotLight3D.new()
	lamp.light_energy = 1.6
	lamp.spot_range = 4.0
	lamp.spot_angle = 38.0
	lamp.spot_angle_attenuation = 2.2
	lamp.shadow_enabled = true
	lamp.shadow_blur = ShadowFilter.blur(3.2)
	# A tabletop's biases, as the candles' are. At Godot's own (made for rooms) the depth and normal biases come to
	# millimeters at the lamp's distance - more than a bowl's floor stands off the cloth - so anything low casts nothing
	# and taller things cast a shadow standing off their feet. Softened by the blur alone: a spot's light_size throws a
	# white glare off a geode's rim facing it.
	lamp.shadow_bias = 0.005
	lamp.shadow_normal_bias = 0.15
	# the sun's screens and birds ([Lights]) are the sun's alone
	lamp.shadow_caster_mask = 0xFFFFFFFF & ~Lights.SCREEN_MASK
	root.add_child(lamp)
	fill = DirectionalLight3D.new()
	fill.light_energy = 0.12
	fill.rotation_degrees = Vector3(-60.0, 25.0, 0.0)
	root.add_child(fill)


## The lamp hung at [param at] in [param color], aimed at [param toward] at [param energy], and the fill in [param fill_color].
## Aimed by its own transform, what look_at does under the world's root (never moved): look_at needs the tree, and a set is built
## out of it, on a worker.
func aim(at: Vector3, toward: Vector3, color: Color, energy: float, fill_color: Color) -> void:
	lamp.light_color = color
	lamp.position = at
	var lamp_scale := lamp.scale
	lamp.transform = Transform3D(Basis.looking_at(toward - lamp.position, Vector3.UP), lamp.position)
	lamp.scale = lamp_scale
	lamp.light_energy = energy
	fill.light_color = fill_color


## What the light reads of the set, handed to it as the set is built ([param given]): `props` (where its flames and shades stand),
## `camera` (the eye's base), `seed`, `middle` (the ground's middle), `lying_at` (where a face lies flat), `room` (the room's
## material), `lamp_base`, `ambient` (the room's own), `ride` (what the set rides), `lum_rect` and `lum_grid` (where the ground's
## lightness is gathered), `lum` and `flat` (the ground's lightness, and its fallback), `seen` (the ground the eye sees) and
## `paper_lum` (a face's stock) - and the lights it lights, none lit yet.
func hand(given: Dictionary) -> void:
	var l := rig
	l.props = given["props"]
	l.root3 = format.world_root
	l.cam = format.world_camera
	l.camera = given["camera"]
	l.aspect = float(format.asked("aspect", [], 16.0 / 9.0))
	l.seed_value = int(given["seed"])
	l.middle = given["middle"]
	l.lying_at = given["lying_at"]
	l.env = format.world_env
	l.room = given["room"]
	l.noise = noise
	l.lamp = lamp
	l.fill = fill
	l.lamp_base = float(given["lamp_base"])
	l.room_ambient = given["ambient"]
	l.ride = given["ride"]
	l.lights = lights
	l.lum_rect = given["lum_rect"]
	l.lum_grid = given["lum_grid"]
	l.hand_ground(given["lum"], float(given["flat"]))
	l.seen = given["seen"]
	l.paper_lum = float(given["paper_lum"])
	l.clear_flames()


## The set lit again ([method SetLight.light_set]) for the ground's painting [param painting], kept.
func relight(painting: Texture2D) -> void:
	rig.light_set()
	lit_for = painting


## In fog, a light is seen ([param foggy]): the lamp's beam and every flame's glow scatter in it, shafts and halos.
func fog(foggy: bool) -> void:
	lamp.light_volumetric_fog_energy = 1.6 if foggy else 1.0
	for l: Variant in lights:
		((l as Dictionary)["light"] as OmniLight3D).light_volumetric_fog_energy = 2.0 if foggy else 1.0
	if rig._rig != null:
		rig._rig.set_fog(foggy)


## The light at show time [param t]: the things' flames, each thing's as the note's Environment tunes it, then the rig and the
## room (the set's own room light standing down while the note's Environment lights the room, `environment_room`).
func tick(t: float) -> void:
	rig.given_room = bool(format.asked("environment_room", [], false)) if format != null else false
	var part := format.part_by("environment") if format != null else null
	var env: EnvironmentRig = part.call(&"rig") if part != null else null
	if env != null:
		rig.shares = env.spec["lights"]
		rig.flickers = env.spec.get("flicker", {})
	rig.tick_props(t)
	rig.tick(t)
