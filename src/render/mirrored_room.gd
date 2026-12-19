extends RefCounted
class_name MirroredRoom

## MirroredRoom - what the polished things of a 3D world reflect where nothing stands: a dim room with a soft window, or the open
## sky, hung in the world's environment as its reflections alone (the background stays the world's own color). With neither, a
## flat background gives a mirror nothing and metal, glaze and varnish reflect black.
##
## It is as bright as the world's ambient light and in its color ([method follow], asked each frame), so a set lit by one candle
## reflects no daylight and a light chosen on the Environment card is in every polished thing - but never darker than its `least`,
## a level of its own whatever the ambient light is:
## a lamp in a room with no ambient light still falls on walls. The light is followed in steps
## ([method stepped]): the renderer filters the reflections again at each, and a step is a function of the light alone, so a scrub
## and an export agree.
##
## A [ReflectionProbe] (a card table's) lies over it for what the probe reaches.
##
## Test: tests/render/mirrored_room_unit.gd; tests/render/world_polish_check.gd (pixels).

const SHADER := preload("res://shaders/mirrored_room.gdshader")
## The shapes, by the name a world's definition gives: how open each is (the shader's `open`).
const SHAPES := {"room": 0.0, "sky": 1.0}
## The steps the light is followed in, to each doubling, and the shades of its color.
const STEPS := 6.0
const SHADES := 24.0
## Light under this is none.
const DARK := 0.0005

var _env: Environment = null
var _mat: ShaderMaterial = null
var _least := 0.0
var _seen := Color(-1.0, 0.0, 0.0)     # the ambient light last followed, and its strength
var _strong := -1.0
var _light := Vector3(-1.0, 0.0, 0.0)


## Shape [param shape] hung in [param env], never darker than [param least] (a linear level, in the ambient light's hue); null
## where it is none of [constant SHAPES].
static func hang(env: Environment, shape: String, least := 0.0) -> MirroredRoom:
	if not SHAPES.has(shape):
		return null
	var out := MirroredRoom.new()
	out._env = env
	out._least = least
	out._mat = ShaderMaterial.new()
	out._mat.shader = SHADER
	out._mat.set_shader_parameter("open", float(SHAPES[shape]))
	var sky := Sky.new()
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_QUALITY
	sky.sky_material = out._mat
	env.sky = sky
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	out.follow()
	return out


## As bright as the world's ambient light is now.
func follow() -> void:
	var color := _env.ambient_light_color
	var strong := _env.ambient_light_energy
	if color == _seen and strong == _strong:
		return
	_seen = color
	_strong = strong
	var now := stepped(color, strong, _least)
	if now == _light:
		return
	_light = now
	_mat.set_shader_parameter("light", now)


## Ambient light [param color] at [param strong], linear, on the nearest step, no darker than [param least].
static func stepped(color: Color, strong: float, least := 0.0) -> Vector3:
	var lin := color.srgb_to_linear()
	var most := maxf(lin.r, maxf(lin.g, lin.b))
	var bright := maxf(most * strong, least)
	if bright < DARK or most <= 0.0:
		return Vector3.ZERO
	var level := pow(2.0, roundf(log(bright) / log(2.0) * STEPS) / STEPS)
	return (Vector3(lin.r, lin.g, lin.b) / most * SHADES).round() / SHADES * level
