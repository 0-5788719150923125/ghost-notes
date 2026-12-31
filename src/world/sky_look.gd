extends RefCounted
class_name SkyLook

## SkyLook - a sky ([SkyField]) as what it lights and what draws it read it, its colors and numbers typed fields worked out once:
## the light, the haze and the dark behind a world ([method dress]), its sun ([method shine_on]), and the sky itself
## (sky.gdshader: [method quad], [method draw]). One that becomes another over its show, once or more, for good or for a while, is
## as it is at any share of it by [method at]. Any stage may stand under one: the show's ([SkyPart]), one seen through something
## ([ThroughPart]).
##
## Test: tests/world/sky_field_unit.gd.

const SHADER := preload("res://shaders/sky.gdshader")
## What a sky's light and the light in its shade are to the scene's lights: a model city is seen dim, a day is not.
const SUN := 1.5
const FILL := 1.7
## How wide its shadows are filtered for how wide its disc is (texels of its map a degree), and the least and most: past the most,
## a house's own shadow comes away from it. Never by giving the light a width ([ShadowFilter]): what hangs over a place is far
## off, and the search for it finds nothing at one pixel in ten, lit in the middle of the shade.
const SOFT := 2.5
const SOFT_LEAST := 2.0
const SOFT_MOST := 5.0
## Over a world bent onto a band: how soft its shadows are (a filter's `shadow_blur`) and their biases. What stands between it and
## the ground may be a loop meters off, and shadows softened by how far that is leave none of a house's.
const BENT_BLUR := 1.5
const BENT_BIAS := Vector2(0.02, 0.5)
## How much of a thing its haze hides at the most, and how much of its sight is clear before it.
const FOG_MOST := 0.96
const CLEAR_SHARE := 0.07

var top := Color.BLACK
var horizon := Color.BLACK
var sun := Color.WHITE
var glow := Color.WHITE
var fill := Color.WHITE
var cloud := Color.WHITE
var cloud_shade := Color.WHITE
var aurora_foot := Color.WHITE
var aurora_crown := Color.WHITE
var sun_height := 0.0      # radians
var sun_turn := 0.0        # radians
var sun_size := 0.0
var light := 0.0
var fill_light := 0.0
var glow_reach := 0.0
var haze := 0.0
var sight := 0.0           # m
var clouds := 0.0
var cloud_size := 1.0
var cloud_soft := 0.0
var cloud_drift := 0.0
var cloud_shadow := 0.0
var stars := 0.0
var aurora := 0.0
var banks := 0.0
var space := 0.0
var under := 0.0
var bloom := 0.0
## What it has become by its end (null: nothing else), and between which shares of the show.
## What it becomes over its show, in order ([SkyField] `later`): `{look, over, back}` each - the sky it changes to, from when to
## when it does (shares of the show), and from when to when it goes back ((-1, -1) never).
var changes: Array[Dictionary] = []


## Sky [param sky] ([method SkyField.sanitize]); null for {}, no sky.
static func of(sky: Dictionary) -> SkyLook:
	if sky.is_empty():
		return null
	var s := _read(sky)
	# (each change is to the sky as the changes before it that stay have left it)
	var kept := sky.duplicate()
	kept.erase("later")
	for then: Variant in SkyField.changes_in(sky.get("later")):
		var c: Dictionary = then
		var back := Vector2(float(c["back"][0]), float(c["back"][1])) if c.has("back") else Vector2(-1.0, -1.0)
		s.changes.append({"look": _read(kept.merged(c, true)), "over": Vector2(float(c["over"][0]), float(c["over"][1])),
			"back": back})
		if back.x < 0.0:
			kept.merge(c, true)
	return s


static func _read(sky: Dictionary) -> SkyLook:
	var s := SkyLook.new()
	for k: String in SkyField.COLORS:
		s.set(k, Color.html(String(sky[k])))
	for k: String in SkyField.NUMBERS:
		s.set(k, float(sky[k]))
	s.sun_height = deg_to_rad(s.sun_height)
	s.sun_turn = deg_to_rad(s.sun_turn)
	s.sight *= 0.01
	return s


## It as it is [param share] of the way through its show (0 to 1): itself where it becomes no other.
func at(share: float) -> SkyLook:
	var out := self
	for c: Dictionary in changes:
		var over: Vector2 = c["over"]
		var back: Vector2 = c["back"]
		var k := _come(over, share)
		if back.x >= 0.0:
			k *= 1.0 - _come(back, share)
		if k > 0.0:
			out = out._toward(c["look"], k)
	return out


# How much of a change over `over` has come at `share`: one that takes no time is there whole from its own moment on.
static func _come(over: Vector2, share: float) -> float:
	return float(share >= over.x) if _at_once(over) else smoothstep(over.x, over.y, share)


static func _at_once(over: Vector2) -> bool:
	return over.y - over.x <= SkyField.AT_ONCE * 1.5


## The share of its show whose sky is held at [param share], each held for [param held] (a share): the last of those moments, or
## what has changed at once since then ([method at]) - a sky changes with the shot it changes for, never a moment after.
func moment(share: float, held: float) -> float:
	var out := floorf(share / held) * held if held > 0.0 else share
	for c: Dictionary in changes:
		for when: Vector2 in [c["over"], c["back"]]:
			if when.x >= 0.0 and _at_once(when) and when.x <= share:
				out = maxf(out, when.x)
	return out


# Between it and `later`, `k` of the way.
func _toward(later: SkyLook, k: float) -> SkyLook:
	var s := SkyLook.new()
	s.top = top.lerp(later.top, k)
	s.horizon = horizon.lerp(later.horizon, k)
	s.sun = sun.lerp(later.sun, k)
	s.glow = glow.lerp(later.glow, k)
	s.fill = fill.lerp(later.fill, k)
	s.cloud = cloud.lerp(later.cloud, k)
	s.cloud_shade = cloud_shade.lerp(later.cloud_shade, k)
	s.aurora_foot = aurora_foot.lerp(later.aurora_foot, k)
	s.aurora_crown = aurora_crown.lerp(later.aurora_crown, k)
	s.sun_height = lerpf(sun_height, later.sun_height, k)
	s.sun_turn = lerp_angle(sun_turn, later.sun_turn, k)
	s.sun_size = sun_size
	s.light = lerpf(light, later.light, k)
	s.fill_light = lerpf(fill_light, later.fill_light, k)
	s.glow_reach = lerpf(glow_reach, later.glow_reach, k)
	s.haze = lerpf(haze, later.haze, k)
	s.sight = lerpf(sight, later.sight, k)
	s.clouds = lerpf(clouds, later.clouds, k)
	s.cloud_size = cloud_size
	s.cloud_soft = lerpf(cloud_soft, later.cloud_soft, k)
	s.cloud_drift = cloud_drift
	s.cloud_shadow = lerpf(cloud_shadow, later.cloud_shadow, k)
	s.stars = lerpf(stars, later.stars, k)
	s.aurora = lerpf(aurora, later.aurora, k)
	s.banks = lerpf(banks, later.banks, k)
	s.space = space
	s.under = under
	s.bloom = lerpf(bloom, later.bloom, k)
	return s


## The way to its sun or its moon.
func toward_sun() -> Vector3:
	return Vector3(sin(sun_turn) * cos(sun_height), sin(sun_height), cos(sun_turn) * cos(sun_height))


## Environment [param env] under it: the light in the shade, its haze, and what is behind it all. What is near stands clear, and
## the haze thickens out to its sight, where all but a little is lost; open space has none.
func dress(env: Environment) -> void:
	env.background_color = horizon.lerp(top, space)
	env.ambient_light_color = fill
	env.ambient_light_energy = fill_light * FILL
	env.fog_enabled = space < 0.5
	env.fog_light_color = horizon
	env.fog_light_energy = 1.0
	env.fog_sun_scatter = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = FOG_MOST
	env.fog_depth_begin = sight * CLEAR_SHARE
	env.fog_depth_end = sight * 1.15
	env.fog_depth_curve = 0.8
	env.fog_sky_affect = 0.0


## Environment [param env] given back all that [method dress] sets, as [param was] has it.
static func undress(env: Environment, was: Environment) -> void:
	env.background_color = was.background_color
	env.ambient_light_color = was.ambient_light_color
	env.ambient_light_energy = was.ambient_light_energy
	env.fog_enabled = was.fog_enabled
	env.fog_light_color = was.fog_light_color
	env.fog_light_energy = was.fog_light_energy
	env.fog_sun_scatter = was.fog_sun_scatter
	env.fog_mode = was.fog_mode
	env.fog_density = was.fog_density
	env.fog_depth_begin = was.fog_depth_begin
	env.fog_depth_end = was.fog_depth_end
	env.fog_depth_curve = was.fog_depth_curve
	env.fog_sky_affect = was.fog_sky_affect


## Light [param key] made its sun or its moon, over a world bent onto a band where [param bent].
func shine_on(key: DirectionalLight3D, bent := false) -> void:
	var to := toward_sun()
	key.global_transform = Transform3D(Basis.looking_at(-to, Vector3.UP if absf(to.y) < 0.99 else Vector3.BACK),
		key.global_position)
	key.light_color = sun
	key.light_energy = light * SUN
	# (one with no light at all is put out: it would still draw everything over again for its shadows)
	key.visible = light > 0.0
	soften(key, bent)


## The shadows of light [param key] as soft as it says, over a world bent onto a band where [param bent].
func soften(key: DirectionalLight3D, bent := false) -> void:
	key.light_angular_distance = 0.0
	key.shadow_blur = ShadowFilter.blur(clampf(sun_size * SOFT, SOFT_LEAST, SOFT_MOST))
	if bent:
		key.shadow_blur = BENT_BLUR
		key.shadow_bias = BENT_BIAS.x
		key.shadow_normal_bias = BENT_BIAS.y


## The quad a sky is drawn on by [param mat]: the whole frame from anywhere, never left out for where it stands.
static func quad(mat: ShaderMaterial, shader := SHADER) -> MeshInstance3D:
	var out := MeshInstance3D.new()
	out.name = "Sky"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(2.0, 2.0)
	out.mesh = mesh
	mat.shader = shader
	out.material_override = mat
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.custom_aabb = AABB(Vector3.ONE * -1e4, Vector3.ONE * 2e4)
	return out


## Material [param mat] drawing it, its clouds and stars laid by [param seed].
func draw(mat: ShaderMaterial, seed: int) -> void:
	mat.set_shader_parameter("top", top)
	mat.set_shader_parameter("horizon", horizon)
	mat.set_shader_parameter("sun", sun)
	mat.set_shader_parameter("glow", glow)
	mat.set_shader_parameter("cloud", cloud)
	mat.set_shader_parameter("cloud_shade", cloud_shade)
	mat.set_shader_parameter("sun_size", sun_size)
	mat.set_shader_parameter("glow_reach", glow_reach)
	mat.set_shader_parameter("haze", haze)
	mat.set_shader_parameter("clouds", clouds)
	mat.set_shader_parameter("cloud_size", cloud_size)
	mat.set_shader_parameter("cloud_soft", cloud_soft)
	mat.set_shader_parameter("cloud_drift", cloud_drift)
	mat.set_shader_parameter("stars", stars)
	mat.set_shader_parameter("aurora", aurora)
	mat.set_shader_parameter("banks", banks)
	mat.set_shader_parameter("aurora_foot", aurora_foot)
	mat.set_shader_parameter("aurora_crown", aurora_crown)
	mat.set_shader_parameter("space", space)
	mat.set_shader_parameter("under", under)
	mat.set_shader_parameter("light", minf(light, 2.0))
	mat.set_shader_parameter("to_sun", toward_sun())
	mat.set_shader_parameter("salt", absi(hash([seed, "sky"])) % 100000)
