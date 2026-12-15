extends Layer.Base

## escape_field - an escape-time set over the whole frame ([EscapeTime]: the Mandelbrot set and its kin), colored by how each
## point leaves, and a view of it that closes on a point of its edge, or draws away from one, for as long as it is shown
## ([constant Layer.REGISTRY] names it by path).
##
## The frame is one fragment program (shaders/fractal_field.gdshader). This half finds the point, lays the colors out as a ramp
## that closes on itself, and moves the view.
##
## THE VIEW GOES ONE WAY and never turns round. It is measured in e-folds of its scale, so it opens at one rate at any depth, and
## it eases to rest at the end of its range. What it can resolve differs twentyfold between families, so its pace is a `journey`
## in seconds over the depth there is, never a rate. Loud music only quickens it: the set itself never moves to the music.
##
## HOW DEEP IT GOES is what the arithmetic can tell apart: about 3e-4 of the plane in 32 bits. The plain squared set goes to 1e-7,
## since its point's orbit is followed here in 64 bits and the program holds only the difference from it (see the shader's
## header); past that the steps allowed run out before the edge is resolved, and it grows a flat skirt.
##
## Its canvas item is a child's, in front of every other layer of the scene.
##
## The point is sought with the scene's own dice as the layer is made; the rest may be told after (`tell`), and draws nothing.
##
## Test: tests/layers/escape_field_unit.gd

## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Layer.Base.COMMON].
const FIELDS := {
	"quickens_by": {"label": "Quickened by", "type": "data", "moves": true,
		"default": {"signal": "energy", "min": 0.0, "max": 1.0},
		"blurb": "What it goes, turns and flows faster by, eased slowly."},
	"glows_by": {"label": "Glows by", "type": "data", "moves": true,
		"default": {"signal": "beat", "times": 0.22, "min": 0.0, "max": 0.22},
		"blurb": "What makes it glow, at once, dying away after."},
	"family": {"label": "Family", "type": "text", "default": "mandelbrot",
		"blurb": "Which set: mandelbrot, julia, burning_ship, tricorn, celtic or buffalo. Told as it is made."},
	"power": {"label": "Power", "type": "whole", "min": 2, "max": 6, "default": 2,
		"blurb": "The power each step raises a point to: 2 is the familiar set, more are rounder and have more lobes. Told as it is made."},
	"cardioid": {"label": "Place on the cardioid", "type": "list", "default": [],
		"blurb": "Which julia set: the angle its constant stands at round the main cardioid, in radians, and how far off it. Told as it is made; empty for a set that is none."},
	"direction": {"label": "Direction", "type": "text", "default": "push",
		"blurb": "push closes on the point, pull draws away from it."},
	"start": {"label": "Start", "type": "number", "min": 0.0, "max": 16.0, "default": 0.0,
		"blurb": "How far from the end of its range the view sets out, in e-folds: a push from the widest view, a pull from the deepest."},
	"journey": {"label": "Journey", "type": "seconds", "max": 3600.0, "default": 180.0,
		"blurb": "How long it takes to the other end in middling music; 0 holds it where it is."},
	"widest": {"label": "Widest view", "type": "number", "min": 0.01, "max": 4.0, "default": 1.45,
		"blurb": "Half the height of the widest view, in the plane's own units; the whole set is about 1.45."},
	"turn": {"label": "Turn", "type": "number", "min": -7.0, "max": 7.0, "default": 0.0,
		"blurb": "The angle it opens at, in radians."},
	"spin": {"label": "Spin", "type": "number", "min": -2.0, "max": 2.0, "default": 0.0,
		"blurb": "How fast the view turns, in radians a second, and which way."},
	"color": {"label": "Coloring", "type": "text", "default": "smooth",
		"blurb": "What a point is colored by: smooth (how soon it leaves), stripe (the way it winds as it goes), trap_point, trap_cross or trap_circle (how near it comes to a shape), or distance (how far it is from the edge; not for the plain squared set)."},
	"stripes": {"label": "Stripes", "type": "whole", "min": 1, "max": 32, "default": 5,
		"blurb": "How many times round a stripe coloring repeats."},
	"trap": {"label": "Trap", "type": "list", "default": [0.0, 0.0, 0.6],
		"blurb": "The shape a trap coloring measures to: the angle it stands at, how far from the middle of the plane, and a circle's radius."},
	"bail": {"label": "Escape radius", "type": "number", "min": 4.0, "max": 10000.0, "default": 256.0,
		"blurb": "How far out, squared, a point counts as gone: more smooths the bands."},
	"steps": {"label": "Steps", "type": "list", "default": [320, 90.0],
		"blurb": "How many steps a point is given to leave in the widest view, and how many more for each e-fold deeper."},
	"cycle": {"label": "Bands", "type": "number", "min": 0.0, "max": 1.0, "default": 0.06,
		"blurb": "How many times the colors come round for each step."},
	"flow": {"label": "Color flow", "type": "number", "min": -2.0, "max": 2.0, "default": 0.05,
		"blurb": "How many times a second the colors come round, and which way."},
	"gain": {"label": "Brightness", "type": "times", "default": 1.0,
		"blurb": "How bright it is all over."},
	"vignette": {"label": "Vignette", "type": "fraction", "default": 0.25,
		"blurb": "How much the corners of the frame darken."},
	"inner": {"label": "Inside", "type": "text", "default": "flat",
		"blurb": "How the inside of the set is drawn: flat, near (lit by how near its points come to the trap) or palette (the same, in the colors of the outside)."},
	"inner_val": {"label": "Inside brightness", "type": "fraction", "default": 0.05,
		"blurb": "How bright the inside is."},
	"inner_hue": {"label": "Inside hue", "type": "fraction", "default": 0.66,
		"blurb": "The hue of the inside, 0 to 1 around the wheel."},
	"inner_sat": {"label": "Inside saturation", "type": "fraction", "default": 0.6,
		"blurb": "Color saturation of the inside."},
	"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
		"blurb": "The hue the colors set out from, 0 to 1 around the wheel."},
	"stops": {"label": "Stops", "type": "whole", "min": 2, "max": 16, "default": 4,
		"blurb": "How many colors stand round the ramp, which closes on itself."},
	"walk": {"label": "Hue walk", "type": "signed", "default": 0.2,
		"blurb": "How far round the wheel the colors go, and back again."},
	"vals": {"label": "Values", "type": "list", "default": [0.08, 0.9],
		"blurb": "The brightness of the darkest color and of the lightest."},
	"sats": {"label": "Saturations", "type": "list", "default": [0.4, 0.9],
		"blurb": "The saturation of the lightest color and of the darkest."},
	"lead": {"label": "Light's lead", "type": "number", "min": -7.0, "max": 7.0, "default": 0.0,
		"blurb": "How far round the ramp the light runs ahead of the hue, in radians."},
}

const SHADER := preload("res://shaders/fractal_field.gdshader")
## By the program's own numbers.
const COLORS := ["smooth", "stripe", "trap_point", "trap_cross", "trap_circle", "distance"]
const INSIDES := ["flat", "near", "palette"]
## The most steps a point is given: what a deep frame costs.
const STEPS_MOST := 3000
## The longest orbit kept. A short one costs accuracy, since the program begins it again at its end.
const ORBIT_MOST := 4096
## The ramp's colors: it is read between them.
const RAMP := 256
## The deepest half-height, followed in 32 bits and measured from an orbit.
const DEEPEST := 3.0e-4
const DEEPEST_BY_ORBIT := 1.0e-7
## How many e-folds from its end the view begins to slow: it arrives, and neither stops short nor turns round.
const ARRIVE := 1.6
## How far past the frame's edge it is painted: the camera moves over it.
const PAST := 1.15
const GROUND_PAST := 1.25

var _mat := ShaderMaterial.new()
var _quad: Layer.FieldQuad                # its canvas item, made at the first draw
var _of: EscapeTime
var _at := PackedFloat64Array([0.0, 0.0]) # the point, as two 64-bit floats ([EscapeTime])
var _ground := Color.BLACK

# The view: the log of its half-height, and the ends of its range.
var _depth := 0.0
var _deep := 0.0
var _wide := 0.0
var _way := -1.0
var _pace := 0.0
var _spin := 0.0
var _turn := 0.0

var _flow := 0.05
var _gain := 1.0
var _steps := 320
var _steps_more := 90.0
var _phase := 0.0
var _energy := 0.0
var _glow := 0.0


## What it hears ([method Layer.Base.listen]).
var _quickens_by: Layer.Heard
var _glows_by: Layer.Heard


func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
	var state := seed_rng.state
	super(seed_rng, c)
	seed_rng.state = state
	# (before anything is told to it: what is set on a material with no shader may be lost when one is given)
	_mat.shader = SHADER
	var family := txt("family", "mandelbrot")
	_of = EscapeTime.new(family, int(num("power", 2)))
	var cardioid: Array = cfg.get("cardioid", [])
	if cardioid.size() == 2:
		_of.hold_by_cardioid(float(cardioid[0]), float(cardioid[1]))
	var deepest := DEEPEST_BY_ORBIT if _of.squared() else DEEPEST
	_deep = log(deepest)
	_at = _of.edge_point(seed_rng, deepest, STEPS_MOST)
	if _of.squared():
		var orbit := _of.orbit(_at[0], _at[1], ORBIT_MOST)
		var many := orbit.size() / 2
		_mat.set_shader_parameter("u_orbit", ImageTexture.create_from_image(
			Image.create_from_data(many, 1, false, Image.FORMAT_RGF, orbit.to_byte_array())))
		_mat.set_shader_parameter("u_ref_len", many)
	_mat.set_shader_parameter("u_family", EscapeTime.FAMILIES.keys().find(family))
	_mat.set_shader_parameter("u_power", _of.power)
	_mat.set_shader_parameter("u_perturb", _of.squared())
	_mat.set_shader_parameter("u_center", Vector2(_at[0], _at[1]))
	_mat.set_shader_parameter("u_julia", Vector2(_of.held_x, _of.held_y))
	_settle()


## More settings, after its making: which set it is and the point it looks at stay.
func tell(more: Dictionary) -> void:
	cfg.merge(more, true)
	_settle()


func _settle() -> void:
	_quickens_by = listen("quickens_by")
	_glows_by = listen("glows_by")
	_wide = log(num("widest", 1.45))
	_way = 1.0 if txt("direction", "push") == "pull" else -1.0
	var start := num("start", 0.0)
	_depth = clampf(_deep + start if _way > 0.0 else _wide - start, _deep, _wide)
	var journey := num("journey", 180.0)
	_pace = absf(_end() - _depth) / journey if journey > 0.0 else 0.0
	_spin = num("spin", 0.0)
	_turn = num("turn", 0.0)
	_flow = num("flow", 0.05)
	_gain = num("gain", 1.0)
	var steps: Array = cfg.get("steps", [320, 90.0])
	_steps = int(steps[0])
	_steps_more = float(steps[1])
	var color := _named("coloring", txt("color", "smooth"), COLORS)
	if color == COLORS.find("distance") and _of.squared():
		push_error("ghost: escape_field - the plain squared set has no distance to color by")
		color = 0
	var trap: Array = cfg.get("trap", [0.0, 0.0, 0.6])
	var out := float(trap[1])
	_mat.set_shader_parameter("u_color", color)
	_mat.set_shader_parameter("u_trap_p", Vector2(cos(float(trap[0])) * out, sin(float(trap[0])) * out))
	_mat.set_shader_parameter("u_trap_r", float(trap[2]))
	_mat.set_shader_parameter("u_stripe", float(int(num("stripes", 5))))
	_mat.set_shader_parameter("u_cycle", num("cycle", 0.06))
	_mat.set_shader_parameter("u_bail", num("bail", 256.0))
	_mat.set_shader_parameter("u_vig", num("vignette", 0.25))
	_mat.set_shader_parameter("u_interior", _named("inside", txt("inner", "flat"), INSIDES))
	var inside := Color.from_hsv(fposmod(num("inner_hue", 0.66), 1.0), num("inner_sat", 0.6), num("inner_val", 0.05))
	_mat.set_shader_parameter("u_in_col", Vector3(inside.r, inside.g, inside.b))
	_ground = Color(inside.r * 0.5, inside.g * 0.5, inside.b * 0.5)
	var ramp := ramp_of(_stops())
	_mat.set_shader_parameter("u_ramp", ImageTexture.create_from_image(ramp))
	_push()


## Where [param name] is in [param among].
static func _named(what: String, name: String, among: Array) -> int:
	var i := among.find(name)
	if i < 0:
		push_error("ghost: escape_field - no %s named '%s' (%s)" % [what, name, ", ".join(among)])
	return maxi(0, i)


## The end of its range the view is headed for.
func _end() -> float:
	return _wide if _way > 0.0 else _deep


## The colors round the ramp: the hue walks out and back, the light on a round of its own, so there is a dark band and a light
## one.
func _stops() -> PackedColorArray:
	var vals: Array = cfg.get("vals", [0.08, 0.9])
	var sats: Array = cfg.get("sats", [0.4, 0.9])
	var hue := num("hue", 0.6)
	var walk := num("walk", 0.2)
	var lead := num("lead", 0.0)
	var out := PackedColorArray()
	var n := maxi(2, int(num("stops", 4)))
	for i in n:
		var round_it := TAU * float(i) / float(n)
		var light := 0.5 - 0.5 * cos(round_it + lead)
		out.append(Color.from_hsv(fposmod(hue + walk * (0.5 - 0.5 * cos(round_it)), 1.0),
			lerpf(float(sats[1]), float(sats[0]), light), lerpf(float(vals[0]), float(vals[1]), light)))
	return out


## [param stops] as a strip that closes on itself, so that it repeats with no seam. It carries its smaller sizes: near the edge
## the colors come round many times within a pixel, and the program reads the size that has them averaged.
static func ramp_of(stops: PackedColorArray) -> Image:
	var n := stops.size()
	var img := Image.create(RAMP, 1, false, Image.FORMAT_RGBA8)
	for x in RAMP:
		var at := float(x) / float(RAMP) * float(n)
		var i := floori(at) % n
		var between := at - floorf(at)
		img.set_pixel(x, 0, stops[i].lerp(stops[(i + 1) % n], between * between * (3.0 - 2.0 * between)))
	img.generate_mipmaps()
	return img


func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
	super(f, dt, h)
	# (slow to follow: it only scales rates, and a quick one would be seen as the view stuttering)
	hear(f, dt)
	_energy = lerpf(_energy, _quickens_by.now(), 1.0 - exp(-1.6 * dt))
	_glow = maxf(_glow * exp(-3.2 * dt), _glows_by.now())
	var left := clampf(absf(_end() - _depth) / ARRIVE, 0.0, 1.0)
	_depth += _way * _pace * (0.55 + 0.9 * _energy) * left * left * (3.0 - 2.0 * left) * dt
	_depth = clampf(_depth, _deep, _wide)
	_turn += _spin * dt * (0.7 + 0.6 * _energy)
	_phase += _flow * dt * (0.6 + 0.9 * _energy)
	_push()


func _push() -> void:
	_mat.set_shader_parameter(&"u_scale", exp(_depth))
	_mat.set_shader_parameter(&"u_rot", _turn)
	_mat.set_shader_parameter(&"u_phase", _phase)
	_mat.set_shader_parameter(&"u_glow", _glow)
	_mat.set_shader_parameter(&"u_gain", _gain * (0.94 + 0.12 * _energy))
	_mat.set_shader_parameter(&"u_iter", clampi(_steps + int(_steps_more * maxf(0.0, _wide - _depth)), 64, STEPS_MOST))


func draw(ci: CanvasItem, u: float) -> void:
	if scene == null:
		return
	# A dark ground under it, seen only as the scene fades.
	var ground := scene.size * 0.5 * GROUND_PAST / maxf(0.001, scene.view.zoom_actual())
	ci.draw_colored_polygon(PackedVector2Array([-ground, Vector2(ground.x, -ground.y), ground, Vector2(-ground.x, ground.y)]),
		_ground)
	if _quad == null:
		_quad = Layer.FieldQuad.new()
		_quad.material = _mat
		# (after the draw: the tree may not change during one)
		ci.call_deferred("add_child", _quad)
	var reach := scene.size * 0.5 * PAST
	_quad.px_half = reach
	_mat.set_shader_parameter(&"u_half", reach / maxf(1.0, u))
	_quad.queue_redraw()
