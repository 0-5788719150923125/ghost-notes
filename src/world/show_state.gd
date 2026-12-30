extends RefCounted
class_name ShowState

## ShowState - what every material of a scene of copies is told of the moment: the show's clock, what moves by it ([Movers], the
## water), the clouds whose shadows drift over the land, as its sky says ([SkyField] `cloud_shadow`, `clouds`, `cloud_drift`), and
## the world's one wind ([Weather]), which its cloth moves in ([HungCloth]), how far its bells have swung ([Tolls]), and how
## far down the sky's light reaches ([constant DARK]). One
## picture of nine pixels that they all read (shaders/show_state.gdshaderinc), written once a frame ([method tick]), so a scene of
## hundreds of materials costs a frame one small write.
##
## Use: [method of] where the scene is built (a worker may), [method wear] its materials, [method tick] each frame.
##
## Test: tests/world/show_state_unit.gd.

## How far across a cloud's shadow is at `cloud_size` 1 (m), and how far a full `cloud_drift` carries it in a second (its own
## widths).
const ACROSS := 5.5
const DRIFT := 0.02
## No sun is so low that a shadow is carried farther aside than this for each meter of height.
const SLANT_MOST := 4.0
## A sun's shadow reach goes in and out in steps this far apart, and holds one while it is no more than this many steps too long
## ([method held_reach]).
const REACH_STEP := 1.4142135
const REACH_SLACK := 2.0

const WIDE := 9
const DARK := {"type": "record", "blurb": "How far down the sky's light reaches, where the place goes deep: a chasm is black under its lip, seen from over it, and only what shines by itself is seen in it.", "fields": {
	"from": {"type": "centimeters", "min": -100000.0, "max": 100000.0, "default": -20.0,
		"blurb": "The height it begins to fail at, going down (m)."},
	"gone": {"type": "centimeters", "min": -100000.0, "max": 100000.0, "default": -200.0,
		"blurb": "The height it is gone by (m), below `from`."},
	"until": {"type": "fraction", "default": 1.0,
		"blurb": "The share of the show it is so until: from there on the eye is down in it with a light of its own, which this would put out, and the sky's own `later` has it dark."}}}
## No sun is so low that what it casts far off ([FarShade]) is carried farther than this for each meter of height.
const LOWEST := 14.0

var texture: ImageTexture = null
## How high everything stands, for the shade past the light's own ([method FarShade.picture]); {} for none.
var stands := {}
## The bells heard, for those seen to swing with them; null for none.
var tolls: Tolls = null
var _image: Image = null
var _told := PackedFloat32Array()
var _drift := 0.0
## The water that carries what is afloat, whose thick and thin spells the copies that wander keep ([method Ebb.afloat]); null for
## none.
var ebb: Ebb = null
var _dark := 0.0                     # how much of the sky's light fails in the deep, and until what share of the show
var _dark_until := 1.0
var _reach := 0.0                    # how far the sun's own shadows reach (m)


static func of(sky: Dictionary, seed: int, water := 0.0) -> ShowState:
	var s := ShowState.new()
	s._told.resize(WIDE * 4)
	s._told[9] = float(absi(hash([seed, "cloud shade"])) % 65536)
	s._told[10] = water
	s.under(SkyLook.of(sky))
	s._told[14] = 1.0
	s._image = Image.create_from_data(WIDE, 1, false, Image.FORMAT_RGBAF, s._told.to_byte_array())
	s.texture = ImageTexture.create_from_image(s._image)
	return s


## The sky's light failing going down as [param said] has it ([constant DARK]; nothing said: it reaches all the way).
func deepen(said: Variant) -> void:
	_dark = 0.0
	if not said is Dictionary:
		return
	var d: Dictionary = Schema.filled(said, DARK)
	_dark = 1.0
	_dark_until = float(d["until"])
	_told[32] = float(d["from"]) * 0.01
	_told[33] = float(d["gone"]) * 0.01


## The clouds of sky [param sky] (null: none) from now on.
func under(sky: SkyLook) -> void:
	if sky == null:
		_told[1] = 0.0
		_told[22] = 0.0
		return
	var toward := sky.toward_sun()
	var lean := Vector2(toward.x, toward.z) / maxf(toward.y, 0.05)
	lean = lean.limit_length(SLANT_MOST)
	_told[1] = sky.cloud_shadow if sky.clouds > 0.0 else 0.0
	_drift = sky.cloud_drift
	_told[2] = sky.clouds
	_told[3] = sky.cloud_soft
	_told[6] = lean.x
	_told[7] = lean.y
	_told[8] = ACROSS * sky.cloud_size
	var far := (Vector2(toward.x, toward.z) / maxf(toward.y, 0.01)).limit_length(LOWEST)
	_told[20] = far.x
	_told[21] = far.y
	_told[22] = _reach
	var sun := sky.sun.srgb_to_linear() * sky.light * SkyLook.SUN
	var fill := sky.fill.srgb_to_linear() * maxf(sky.fill_light * SkyLook.FILL, 0.01)
	_told[24] = sun.r / maxf(fill.r, 0.01)
	_told[25] = sun.g / maxf(fill.g, 0.01)
	_told[26] = sun.b / maxf(fill.b, 0.01)


## Sun [param key]'s own shadows reach as far as it says, and [FarShade] takes over past them; null: it has none to take over
## from.
func cast_by(key: DirectionalLight3D) -> void:
	_reach = 0.0
	if key != null and key.shadow_enabled and not stands.is_empty():
		# (as its row has it, kept with it: a shot may have drawn it in, [method cast_within])
		if not key.has_meta(&"as_said"):
			key.set_meta(&"as_said", {"reach": key.directional_shadow_max_distance, "bias": key.shadow_bias,
				"deep": key.directional_shadow_pancake_size, "splits": key.directional_shadow_mode})
		_reach = float((key.get_meta(&"as_said") as Dictionary)["reach"])
	_told[22] = _reach
	if key != null:
		SunReach.hand_over(key, _reach > 0.0)


## ...and no farther than [param most] (m) for the shot shown now ([method SunReach.of]), their bias with them: a shadow's
## texels are as large as its reach is long. How deep its map goes is drawn in too, or a map's few bits cannot tell a grain's
## height from none (not where a piece of land [param hangs] over the place, [method SunReach.hung_over]); and one map serves
## a shot with no horizon in it, whose ground is all about as far off, as sharply as four would, for a quarter of their cost.
func cast_within(key: DirectionalLight3D, most: float, hangs := false) -> void:
	if _reach <= 0.0:
		return
	var now := held_reach(_reach, most, key.directional_shadow_max_distance)
	if is_equal_approx(now, key.directional_shadow_max_distance):
		return
	key.directional_shadow_max_distance = now
	var said := key.get_meta(&"as_said") as Dictionary
	key.shadow_bias = float(said["bias"]) * now / _reach
	if not hangs:
		key.directional_shadow_pancake_size = float(said["deep"]) * now / _reach
	key.directional_shadow_mode = (DirectionalLight3D.SHADOW_ORTHOGONAL if now < _reach else int(said["splits"])) \
		as DirectionalLight3D.ShadowMode
	_told[22] = now


## The reach (m) a sun's shadows are drawn to for a shot that needs [param most] of the [param full] they may have, now at
## [param held]: one of fixed steps down from [param full] ([constant REACH_STEP] apart), the nearest that covers [param most],
## and [param held] kept while it covers it and is no more than [constant REACH_SLACK] steps too long. A reach changed every
## frame re-scales the map's texels and bias under every edge, and the shadows flicker as the camera drifts.
static func held_reach(full: float, most: float, held: float) -> float:
	var need := minf(full, most)
	if need >= full or need <= 0.0:
		return full
	var at := full * pow(REACH_STEP, -floorf(log(full / need) / log(REACH_STEP)))
	if held >= need and held <= at * pow(REACH_STEP, REACH_SLACK) + 1e-4 and held <= full:
		return held
	return at


## What stands gives way round [param at] (x and z in the world, m) as far as [param reach] (m), [param k] of the way (0 to 1; 0
## nowhere): a vignette's place cleared for it while it is seen ([VignettesDrawn]).
func give_way(at: Vector2, reach: float, k: float) -> void:
	_told[28] = at.x
	_told[29] = at.y
	_told[30] = reach
	_told[31] = k


## As at show time [param t], [param share] of the show gone, in the wind [param weather] (null: still air).
func tick(t: float, share := 0.0, weather: Weather.Plan = null) -> void:
	_told[0] = t
	var wind := blow_at(weather, t)
	_told[12] = wind.x
	_told[13] = wind.y
	_told[11] = share
	_told[35] = 1.0 - ebb.afloat(t) if ebb != null else 0.0
	_told[34] = _dark if share < _dark_until or _dark_until >= 1.0 else 0.0
	var swung := tolls.at(t) if tolls != null else Vector4.ZERO
	for i in 4:
		_told[16 + i] = swung[i]
	var gone := DRIFT * t * _drift
	_told[4] = gone
	_told[5] = gone * 0.375
	_image.set_data(WIDE, 1, false, Image.FORMAT_RGBAF, _told.to_byte_array())
	texture.update(_image)


## The wind of [param weather] at show time [param t]: its way over the ground (x, z), as long as it blows hard, 0 to 1.
static func blow_at(weather: Weather.Plan, t: float) -> Vector2:
	if weather == null:
		return Vector2.ZERO
	return (Weather.velocity_at(weather, t) / maxf(weather.open * weather.scale * Winds.FULL, 1e-6)).limit_length(1.0)


## The wind of [param weather] at show time [param t] told to the water on the lens ([member LensRain.air]): its part across
## what [param eye] sees, -1 to the left to 1 to the right.
static func tell_lens(weather: Weather.Plan, t: float, eye: Camera3D) -> void:
	var blow := blow_at(weather, t)
	if eye == null or not is_instance_valid(eye) or not eye.is_inside_tree():
		LensRain.air = 0.0
		return
	var right := eye.global_transform.basis.x
	LensRain.air = clampf(blow.x * right.x + blow.y * right.z, -1.0, 1.0)


## Every material drawn under [param root] handed it, and the world's climes ([param climes], [method Climes.volume]).
func wear(root: Node, climes := {}) -> void:
	var done := {}
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mat := (n as GeometryInstance3D).material_override as ShaderMaterial
		if mat != null and not done.has(mat):
			done[mat] = true
			mat.set_shader_parameter("show_state", texture)
			mat.set_shader_parameter("told", true)
			Climes.tell(mat, climes)
			FarShade.tell(mat, stands)
