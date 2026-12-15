extends RefCounted
class_name Layer

## Layer - the registry of reusable visual components: appearance composed by key.
##
## The visual sibling of [Primitives] (the force registry). A layer is a small self-contained class that seeds
## itself, advances on the audio, and draws itself onto the scene's canvas (a drift of snow, a bank of fog, a swarm of
## fireflies, a field of stars); the same snow that is a scene on its own also falls over a city, because it is a component.
##
## A scene composes layers through [GhostScene] helpers (add_layer / update_layers / draw_layers), a scene written as data
## through its declaration ([ScenePlay]). Layers draw in ghost's centered unit-fraction space (multiply by the scene's
## unit() at draw time) and are handed the visible half-extents each frame, so they fill any aspect ratio without showing an
## edge. Two methods to override:
##   update(f, dt, half) - advance state; `half` is the visible half-size in unit
##                         fractions (Vector2), so a layer knows where the frame ends.
##   draw(ci, u)         - draw onto CanvasItem `ci` at unit `u` (pixels per unit).
##
## A layer may be what a declared scene is about, so it may say what the scene says to the Director - the shapes it morphs
## between and what it hands on, that it plays one sequence and has finished it - and ask the scene that plays it for its
## hold, the music's harmony, its elements' own motion and its camera: the members of [Layer.Base], each neutral here.
##
## A KIND IS A CLASS HERE OR A SCRIPT OF ITS OWN (`extends Layer.Base`, with its `FIELDS`), one row of [constant REGISTRY]
## either way; a folder above this one gives a kind by its path.

const FlowField := preload("res://src/motion/flow.gd")


## A setting that moves with the music, as a layer reads it ([method Base.listen]).
class Heard extends RefCounted:
	var _value: ShowValue
	var _hearing: ShowValue.Now
	var _was := 0.0

	func _init(told: Variant, hearing: ShowValue.Now) -> void:
		_value = ShowValue.of(told)
		_hearing = hearing

	## What it is as last heard ([method Base.hear]).
	func now() -> float:
		return float(_value.at(_hearing))

	## Whether it is over [param mark] and was not when last asked: asked every time it is heard, whatever comes of it.
	func rises(mark: float) -> bool:
		var is_now := now()
		var was := _was
		_was = is_now
		return is_now > mark and was <= mark


class Base:
	extends RefCounted
	## What every layer can be told, beside its own [code]FIELDS[/code] ([method Layer.fields_of]).
	const COMMON := {
		"z": {"label": "Depth band", "type": "text", "default": "front",
			"blurb": "Which depth band: back draws behind a coded scene's own shapes, front over them. A scene written as data draws its layers in the order it makes them, those told under before the rest."},
	}

	var cfg: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	var half := Vector2(0.9, 0.55)     ## visible half-extent (unit fractions); set each update
	var t := 0.0

	## The scene that plays it ([method GhostScene.add_layer]): the canvas item it draws on, which [method FrameForge.kick]
	## takes, and its camera, `scene.view` (a layer that leans it sets `scene.view.skew` every update, never adds to it).
	## Null while the layer is made, and for a layer no scene holds.
	var scene: GhostScene
	## The shape it can grow out of and the shape it leaves ([member GhostScene.morph_in], [member GhostScene.morph_out]),
	## set by the end of its making: a declared scene morphs as its layers say. "" for none.
	var morph_in := ""
	var morph_out := ""
	## "oneshot" where it plays one sequence and ends ([member GhostScene.lifecycle], [method finished]), set by the end of its
	## making: a declared scene with such a layer is one.
	var lifecycle := "loop"
	## Whether a texture it draws repeats past its edges, set by the end of its making: the scene's canvas item then repeats.
	var repeats := false

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		cfg = c
		# A private, deterministic stream from the scene's build rng, so a layer's runtime randomness (gusts, retargets) is
		# reproducible per session.
		rng.seed = seed_rng.randi()
		# Seed the clock too, not just the randomness: layers that drive slow patterns straight off `t` (the snow squall centers,
		# the rain's slant sway) would otherwise trace the identical path in every session. Large, because the periods run to 90
		# s.
		t = rng.randf() * 600.0

	func num(k: String, d: float) -> float:
		return float(cfg.get(k, d))
	func flag(k: String, d: bool) -> bool:
		return bool(cfg.get(k, d))
	func txt(k: String, d: String) -> String:
		return String(cfg.get(k, d))

	## Depth band for compositing onto a geometry scene: "back" (behind the geometry, e.g. stars) or "front" (over it,
	## e.g. snow). Standalone weather scenes ignore this and draw everything in add order.
	func z() -> String:
		return txt("z", "front")

	## What it hears this frame, or step of its own ([method hear]), as each [Heard] reads it.
	var _hearing := ShowValue.Now.new()

	func hear(f: AudioFeatures, dt: float) -> void:
		_hearing.features = f
		_hearing.dt = dt
		_hearing.t += dt
		_hearing.frame += 1
		if scene != null:
			_hearing.mod = scene.mod

	## Setting [param k], one that moves (its row's `"moves": true`), as it is told: taken as the layer settles, read as it plays.
	func listen(k: String) -> Heard:
		return Heard.new(cfg.get(k, ((get_script() as Script).get_script_constant_map()["FIELDS"] as Dictionary)[k]["default"]),
			_hearing)

	func update(_f: AudioFeatures, dt: float, h: Vector2) -> void:
		half = h
		t += dt

	func draw(_ci: CanvasItem, _u: float) -> void:
		pass

	## Whether its one sequence is over: asked only of a "oneshot".
	func finished() -> bool:
		return false

	## What it hands a scene that grows out of its [member morph_out] ([method GhostScene.morph_payload]).
	func morph_payload() -> Dictionary:
		return {}

	## The scene has grown out of another through [member morph_in]: begin again from [param _handed], what that one handed on
	## (empty for nothing). It comes after the pre-warm, so a clock its keyframes run on starts again here.
	func begin_morph(_handed: Dictionary) -> void:
		pass

	## The seconds its keyframes are spread over, [param nominal] where nothing holds the scene ([method GhostScene.phase_span]).
	## Asked as it updates: while it is made the hold is not known.
	func phase_span(nominal: float) -> float:
		return scene.phase_span(nominal) if scene != null else maxf(0.05, nominal)

	## The music's twelve chroma bins now ([method GhostScene.signature]); empty with no show.
	func signature() -> PackedFloat32Array:
		return scene.signature() if scene != null else PackedFloat32Array()

	## Element [param i]'s own drift in -1..1, 0 where the behavior keeps elements rigid ([method GhostScene.wobble]).
	func wobble(key: String, i: int) -> float:
		return scene.wobble(key, i) if scene != null else 0.0

	## How much of what it builds has arrived, 0..1 ([member SceneView.reveal]).
	func reveal() -> float:
		return scene.view.reveal if scene != null else 1.0


# ---------------------------------------------------------------------------------
# Shared drawing helpers (used by several layers and by scenes).
# ---------------------------------------------------------------------------------

## A soft glowing disc: concentric circles, bright tight center to a wide faint halo.
static func glow(ci: CanvasItem, c: Vector2, radius: float, color: Color, layers := 6) -> void:
	for i in layers:
		var frac := float(i) / float(layers - 1)
		var r := radius * (1.0 - 0.82 * frac)
		var al := color.a * (0.05 + 0.30 * frac)
		ci.draw_circle(c, r, Color(color.r, color.g, color.b, al))


## A wide very soft disc (one puff of fog / haze): the alpha fades smoothly to zero at the rim, so blobs read as soft
## gradients rather than nested hard-edged circles, which band over dark backgrounds.
static func soft_blob(ci: CanvasItem, c: Vector2, radius: float, color: Color, layers := 8) -> void:
	for i in layers:
		var frac := float(i) / float(layers - 1)     # 0 outer .. 1 inner
		var r := radius * (1.0 - 0.78 * frac)
		var al := color.a * smoothstep(0.0, 1.0, frac)
		ci.draw_circle(c, r, Color(color.r, color.g, color.b, al))


# A reusable soft radial-gaussian sprite (white, alpha falling to nothing at the edge), built once. Drawn tinted and
# scaled it is a true soft particle: smooth (no concentric-ring banding) and cheap (one textured quad). The base
# primitive for fire tongues, cloud puffs, fog and soft glows.
static var _puff_tex: Texture2D = null
static func puff_texture() -> Texture2D:
	if _puff_tex == null:
		var s := 64
		var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
		var hf := float(s) * 0.5
		for y in s:
			for x in s:
				var dx := (float(x) + 0.5 - hf) / hf
				var dy := (float(y) + 0.5 - hf) / hf
				var a := clampf(exp(-3.6 * (dx * dx + dy * dy)) - 0.03, 0.0, 1.0)   # gaussian -> 0 at rim
				img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


# A plain white quad texture: a UV carrier for shader-drawn rects (the shader computes everything from UV).
static var _white_tex: Texture2D = null
static func white_texture() -> Texture2D:
	if _white_tex == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white_tex = ImageTexture.create_from_image(img)
	return _white_tex


## Draw a soft gaussian puff of `radius` at `c`, tinted (and alpha-scaled) by `color`.
static func puff(ci: CanvasItem, c: Vector2, radius: float, color: Color) -> void:
	ci.draw_texture_rect(puff_texture(),
		Rect2(c - Vector2(radius, radius), Vector2(radius * 2.0, radius * 2.0)), false, color)


## Drifting gaussian "squall" centers in normalized [-1, 1] frame space: the wandering hot-spots where a harmonic-coverage veil
## (snow, rain, ...) piles heaviest. Deterministic from time; shared so every obscuring effect moves the same way.
static func squall_centers(time: float) -> Array:
	return [
		Vector2(sin(time * 0.13) * 0.6, cos(time * 0.11) * 0.4),
		Vector2(sin(time * 0.09 + 2.0) * 0.7, sin(time * 0.15 + 1.0) * 0.5),
		Vector2(cos(time * 0.07 + 4.0) * 0.5, cos(time * 0.12 + 3.0) * 0.45),
	]


## Harmonic "coverage" drive in [0, 1]: how thick an obscuring veil should be right now, from musical intensity
## (energy / bass / spectral flux / beat). Pair with an EMA in the caller (fast swell, slow clear).
static func coverage_drive(f: AudioFeatures) -> float:
	return clampf(0.25 * f.energy + 0.55 * f.bass + 1.6 * f.flux + 0.2 * f.beat, 0.0, 1.0)


## Harmonic "density" drive in [0, 1]: how hard it should be precipitating right now (the drizzle-to-downpour axis).
## The companion to [method coverage_drive] with a different mix: coverage is haze and obscuration, density is how
## many particles there are. Pair with an EMA in the caller.
##
## The gains are set against what these features measure, not their nominal range: `f.energy` is the mean over all 64
## bands and rarely passes 0.5 even on a loud passage; `f.flux` is a mean of positive per-band deltas and typically
## sits between 0.01 and 0.05. An ordinary loud passage reaches the top of the range.
static func density_drive(f: AudioFeatures) -> float:
	return clampf(1.5 * f.energy + 0.7 * f.bass + 5.0 * f.flux + 0.15 * f.beat, 0.0, 1.0)


## An ellipse outline as a point ring (for a wobbling bubble rim, etc.).
static func ellipse(c: Vector2, rx: float, ry: float, segs := 22) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in segs:
		var th := TAU * float(i) / float(segs)
		pts.append(c + Vector2(cos(th) * rx, sin(th) * ry))
	return pts


## Flood [param half] (pixels) with one bright, flat ground, its hue taken toward [param tint_hue] by [param tint]: paper,
## daylight, water seen from above, where the ground is the subject.
##
## Flat, not vignetted: a gradient toward the corners reads as a spotlight on paper. A plain fill, never fill_aa, whose
## stroke lands on the frame's edge as a bright hairline. A bright scene answers the music by shifting temperature, not by
## dimming: the tint is blended on the wheel ([method GhostScene.blend_hue]), this being the largest surface in the frame.
static func ground(ci: CanvasItem, half: Vector2, hue: float, sat := 0.06, val := 0.94, tint := 0.0, tint_hue := 0.0) -> void:
	var h := GhostScene.blend_hue(hue, tint_hue, clampf(tint, 0.0, 1.0) * 0.5)
	ci.draw_colored_polygon(PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half,
		Vector2(-half.x, half.y)]),
		Color.from_hsv(fposmod(h, 1.0), clampf(sat, 0.0, 1.0), clampf(val, 0.0, 1.0)))


# ---------------------------------------------------------------------------------
# Bed - a full-frame color wash: a soft vertical gradient plus a few slow color pools that breathe with the spectrum; the ground
# that fog, snow or stars sit on. `flat`, it is one even color instead, bright where it is told to be, tinted by the music's key
# (`live`: `tonal`, and `lift` for a brightness that moves). With a `horizon` it is open air over a line: its own color there,
# going over to the `zenith`'s above it and the `land`'s below, tinted alike and a little brighter when it is loud.
# ---------------------------------------------------------------------------------
class Bed:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"hue": {"label": "Hue", "type": "fraction", "default": null,
			"blurb": "The wash's base color, 0 to 1 around the wheel; it creeps slowly round the wheel as the show plays. Unset, drawn between 0 and 1."},
		"pools": {"label": "Pools", "type": "count", "default": 3,
			"blurb": "How many soft color pools drift over the wash, near its hue, brightening as the music gets louder."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.5,
			"blurb": "Color saturation of the wash, 0 to 1; the pools take 0.1 more."},
		"val": {"label": "Brightness", "type": "fraction", "default": 0.32,
			"blurb": "Brightness of the wash's middle band; the top is half that, the bottom about a third, and loudness scales it 0.7x to 1.2x. Flat, the whole frame's."},
		"flat": {"label": "Flat", "type": "toggle", "default": false,
			"blurb": "One even color over the whole frame, as paper or daylight is: no gradient, no pools, its hue still and its brightness as told."},
		"tint": {"label": "Tint", "type": "fraction", "default": 0.0,
			"blurb": "How far a flat ground's hue, or the air's, is taken toward the music's key, as far again as the moment is tonal."},
		"horizon": {"label": "Horizon", "type": "fraction", "default": 0.0,
			"blurb": "How far down the frame a horizon is, the wash's color as told there; 0 for none. With one there are no pools."},
		"strips": {"label": "Strips", "type": "whole", "min": 1, "max": 64, "default": 18,
			"blurb": "How many strips the air over a horizon is painted in, each going over to the next."},
		"zenith": {"label": "Zenith", "type": "list", "default": [0.6, 0.3, 0.6],
			"blurb": "The color over a horizon at the top of the frame, [hue, saturation, brightness] from 0 to 1."},
		"land": {"label": "Land", "type": "list", "default": [0.2, 0.5],
			"blurb": "How strong and how bright the color under a horizon is at the bottom of the frame, [saturation, brightness] from 0 to 1."},
	}

	## How many strips the land under a horizon is painted in.
	const LAND_STRIPS := 4

	## The music's key as Vector2(hue, how tonal), which tints a flat ground: a declaration's `live`, the `key` signal.
	var tonal := Vector2.ZERO
	## Added to a flat ground's brightness: a declaration's `live`.
	var lift := 0.0

	var _pools: Array = []
	var _hue := 0.0
	var _energy := 0.0

	var _told_sat: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_val: float = 0.0
	var _told_flat: bool = false
	var _told_tint: float = 0.0
	var _told_horizon: float = 0.0
	var _told_strips: int = 18
	var _zenith := Vector3.ZERO
	var _land := Vector2.ZERO
	var _loud := 0.0
	var _tb: TriBatch

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		var state := seed_rng.state
		super(seed_rng, c)
		_told_horizon = num("horizon", 0.0)
		if _told_horizon > 0.0:
			# The air is told whole: it draws nothing, and the scene's dice are left as they were.
			_hue = num("hue", rng.randf())
			_told_sat = num("sat", 0.5)
			_told_val = num("val", 0.32)
			_told_tint = num("tint", 0.0)
			_told_strips = int(num("strips", 18))
			var top: Array = cfg.get("zenith", [0.6, 0.3, 0.6])
			_zenith = Vector3(float(top[0]), float(top[1]), float(top[2]))
			var low: Array = cfg.get("land", [0.2, 0.5])
			_land = Vector2(float(low[0]), float(low[1]))
			_tb = TriBatch.new()
			seed_rng.state = state
			return
		_told_sat = num("sat", 0.5)
		_told_val = num("val", 0.32)
		_told_flat = flag("flat", false)
		_told_tint = num("tint", 0.0)
		_hue = num("hue", seed_rng.randf())
		var n := int(num("pools", 3)) if not _told_flat else 0
		for i in n:
			_pools.append({
				# Spread wider (partly off-frame) and larger, so the pools read as a soft wash rather than discrete lights at the
				# edges.
				"home": Vector2(seed_rng.randf_range(-0.95, 0.95), seed_rng.randf_range(-0.6, 0.6)),
				"size": seed_rng.randf_range(0.7, 1.25),
				"hue_off": seed_rng.randf_range(-0.12, 0.16),
				"band": seed_rng.randf(),
				"px": seed_rng.randf() * TAU, "py": seed_rng.randf() * TAU,
				"rx": seed_rng.randf_range(0.05, 0.12), "ry": seed_rng.randf_range(0.04, 0.10),
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		if _told_horizon > 0.0:
			_loud = Nonlinear.flare(_loud, clampf(f.energy * 1.8 + 0.4 * f.beat, 0.0, 1.0), dt, 5.0, 0.9)
			return
		if _told_flat:
			return
		_hue += dt * 0.012
		_energy = lerpf(_energy, f.energy, 1.0 - exp(-3.0 * dt))

	func draw(ci: CanvasItem, u: float) -> void:
		if _told_flat:
			Layer.ground(ci, half * u, _hue, _told_sat, _told_val + lift, _told_tint * tonal.y, tonal.x)
			return
		if _told_horizon > 0.0:
			_paint_air(half * u)
			_tb.flush(ci)
			return
		# Vertical gradient quad (per-vertex colors), darker at the edges.
		var sat: float = _told_sat
		var val: float = _told_val * (0.7 + 0.5 * _energy)
		var top := Color.from_hsv(fposmod(_hue, 1.0), sat, val * 0.5)
		var midc := Color.from_hsv(fposmod(_hue + 0.04, 1.0), sat, val)
		var bot := Color.from_hsv(fposmod(_hue - 0.06, 1.0), sat * 0.8, val * 0.35)
		# Oversized so a pull-back shot never reveals an edge of the wash.
		var x := half.x * u * 1.5
		var y := half.y * u * 1.5
		# Two stacked quads so the brightest band sits in the middle.
		ci.draw_polygon(PackedVector2Array([
			Vector2(-x, -y), Vector2(x, -y), Vector2(x, 0), Vector2(-x, 0)]),
			PackedColorArray([top, top, midc, midc]))
		ci.draw_polygon(PackedVector2Array([
			Vector2(-x, 0), Vector2(x, 0), Vector2(x, y), Vector2(-x, y)]),
			PackedColorArray([midc, midc, bot, bot]))
		# Slow color pools breathing with their band.
		for p: Variant in _pools:
			var c: Vector2 = (p.home + Vector2(
				p.rx * sin(t * 0.18 + p.px), p.ry * cos(t * 0.15 + p.py))) * u
			var bright: float = _energy * 0.4 + 0.6
			var col := Color.from_hsv(fposmod(_hue + p.hue_off, 1.0), sat + 0.1, val * 1.4 * bright,
				0.10 + 0.12 * bright)
			Layer.soft_blob(ci, c, float(p.size) * u, col, 6)

	## Strips one under another, the frame's half extent [param h] in pixels.
	func _paint_air(h: Vector2) -> void:
		var line := h.y * (2.0 * _told_horizon - 1.0)
		for i in _told_strips:
			var a := float(i) / _told_strips
			var b := float(i + 1) / _told_strips
			_strip(h.x, lerpf(-h.y, line, a), lerpf(-h.y, line, b), _air_at(1.0 - a), _air_at(1.0 - b))
		for i in LAND_STRIPS:
			var a := float(i) / LAND_STRIPS
			var b := float(i + 1) / LAND_STRIPS
			_strip(h.x, lerpf(line, h.y, a), lerpf(line, h.y, b), _land_at(a), _land_at(b))

	func _strip(x: float, top: float, bottom: float, over: Color, under: Color) -> void:
		_tb.tri_colored(Vector2(-x, top), Vector2(x, top), Vector2(x, bottom), over, over, under)
		_tb.tri_colored(Vector2(-x, top), Vector2(x, bottom), Vector2(-x, bottom), over, under, under)

	## The air [param up] of the way from the horizon to the top of the frame.
	func _air_at(up: float) -> Color:
		var e: float = smoothstep(0.0, 1.0, up)
		var off := _zenith.x - _hue
		var h := _hue + (off - roundf(off)) * e
		var key := tonal.x - h
		return Color.from_hsv(fposmod(h + (key - roundf(key)) * _told_tint * tonal.y * 0.5, 1.0),
			clampf(lerpf(_told_sat, _zenith.y, e), 0.0, 1.0),
			clampf(lerpf(_told_val, _zenith.z, e) + 0.05 * _loud * (1.0 - e), 0.0, 1.0))

	## The land [param down] of the way from the horizon to the bottom, darker than the air it meets, so the line is an edge.
	func _land_at(down: float) -> Color:
		return Color.from_hsv(fposmod(_hue + 0.02, 1.0), clampf(lerpf(_told_sat, _land.x, down), 0.0, 1.0),
			clampf(lerpf(_told_val * 0.94, _land.y, down) + 0.04 * _loud, 0.0, 1.0))


# ---------------------------------------------------------------------------------
# Fog - big faint blobs rolling across the frame, diffusing whatever is behind them. A tempo-kicked swirl gives the bank velocity
# that decays.
# ---------------------------------------------------------------------------------
class Fog:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Blobs", "type": "count", "default": 7,
			"blurb": "How many big soft blobs roll across the frame."},
		"swirl": {"label": "Beat swirl", "type": "toggle", "default": true,
			"blurb": "Whether a beat kicks the whole bank into a faster turn that eases back; off, it turns at a slow steady rate."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
			"blurb": "Tint of the fog, 0 to 1 around the wheel."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.12,
			"blurb": "Color saturation of the fog; near 0 it is gray-white."},
		"alpha": {"label": "Opacity", "type": "fraction", "default": 0.045,
			"blurb": "Opacity of each blob; it builds up where blobs overlap."},
	}

	var _blobs: Array = []
	var _swirl := 0.0
	var _swirl_vel := 0.06
	var _beat_prev := 0.0
	var _drift := 0.0

	var _told_swirl: bool = false   # told at its making ([method _init]): what a frame reads
	var _told_hue: float = 0.0
	var _told_sat: float = 0.0
	var _told_alpha: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_swirl = flag("swirl", true)
		_told_hue = num("hue", 0.6)
		_told_sat = num("sat", 0.12)
		_told_alpha = num("alpha", 0.045)
		var n := int(num("count", 7))
		for i in n:
			_blobs.append({
				"home": Vector2(seed_rng.randf_range(-0.8, 0.8), seed_rng.randf_range(-0.5, 0.5)),
				"size": seed_rng.randf_range(0.35, 0.8),
				"px": seed_rng.randf() * TAU, "py": seed_rng.randf() * TAU,
				"speed": seed_rng.randf_range(0.04, 0.12) * (1.0 if seed_rng.randf() < 0.5 else -1.0),
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		var beat_edge: bool = f.beat > 0.55 and _beat_prev <= 0.55
		_beat_prev = f.beat
		if beat_edge and _told_swirl:
			_swirl_vel += 0.5 * (0.4 + f.energy)
		_swirl_vel = 0.05 + (_swirl_vel - 0.05) * exp(-1.2 * dt)
		_swirl += _swirl_vel * dt
		_drift += dt

	func draw(ci: CanvasItem, u: float) -> void:
		var tint_h: float = _told_hue
		var sat: float = _told_sat
		var alpha: float = _told_alpha
		var tint := Color.from_hsv(tint_h, sat, 0.92, alpha)
		for b: Variant in _blobs:
			var p: Vector2 = b.home
			# Wrap far off-screen (±2.4, past the frame and the blob's own radius) so a big blob drifts fully out of view before
			# reappearing.
			p.x = wrapf(p.x + _drift * float(b.speed), -2.4, 2.4)
			var sway := Vector2(0.06 * sin(t * 0.2 + b.px), 0.05 * cos(t * 0.17 + b.py))
			var pos := Vector2((p.x + sway.x) * half.x, (b.home.y + sway.y) * half.y) \
				.rotated(_swirl * 0.4) * u
			Layer.soft_blob(ci, pos, float(b.size) * u, tint, 5)


# ---------------------------------------------------------------------------------
# Snow - a drift of falling flakes: soft out-of-focus dots for the many small ones, a procedural six-fold dendrite for
# the few large near ones. Each flake has its own depth (parallax fall speed), sway phase and spin; gusts ride the
# energy/treble; it wraps seamlessly, so it is an endless field at any aspect.
# ---------------------------------------------------------------------------------
class Snow:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Flakes", "type": "particles", "default": 140,
			"blurb": "How many flakes there are at most; the music decides how many of them show (see Density floor)."},
		"size": {"label": "Flake size", "type": "fraction", "default": 0.006,
			"blurb": "How large the biggest flakes grow, as a fraction of the frame's shorter side; sizes skew small and near flakes are larger."},
		"least": {"label": "Smallest flake", "type": "fraction", "default": 0.0014,
			"blurb": "How large the smallest flakes are, as a fraction of the frame's shorter side: raised, no flake is a speck."},
		"habits": {"label": "Crystal shapes", "type": "map", "default": {"stellar": 0.6, "sectored": 0.2, "plate": 0.2},
			"blurb": "Relative weights of the crystal shapes made: plate, sectored, stellar, fern, needle, column, capped, bullet. A shape left out never appears."},
		"bank": {"label": "Crystal variety", "type": "count", "default": 20,
			"blurb": "How many different crystal shapes are made and shared among the flakes."},
		"complexity": {"label": "Branching", "type": "fraction", "default": 0.5,
			"blurb": "The chance, 0 to 1, that a six-armed crystal's side branches carry branches of their own (ferns always do)."},
		"rime": {"label": "Rime", "type": "fraction", "default": 0.0,
			"blurb": "The most frost a crystal can carry, 0 to 1: each gets a random amount up to it, drawn as lumpy stubs on its arms."},
		"crystal_frac": {"label": "Crystal share", "type": "fraction", "default": 0.06,
			"blurb": "The share of flakes drawn as tumbling crystals instead of soft dots, where they are large enough on screen to read."},
		"line": {"label": "Line width", "type": "fraction", "default": 0.22,
			"blurb": "How thick a crystal's arms are drawn, as a fraction of its flake's size (never under a hairline)."},
		"density_floor": {"label": "Density floor", "type": "fraction", "default": 0.35,
			"blurb": "The share of flakes that show in silence, 0 to 1 (every one, whole); the music adds more on top."},
		"density_gain": {"label": "Density gain", "type": "number", "min": 0.0, "max": 4.0, "default": 0.85,
			"blurb": "How much loudness, bass and onsets raise the share of flakes that show above the floor."},
		"fall": {"label": "Fall speed", "type": "number", "min": 0.0, "max": 5.0, "default": 0.1,
			"blurb": "How fast the nearest flakes fall, in frame heights per second; far ones are slower and loud passages up to 1.5x faster."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.58,
			"blurb": "Tint of the flakes and of the whiteout that builds on big moments, 0 to 1 around the wheel."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.06,
			"blurb": "Color saturation of the flakes; near 0 they are white."},
		"hue_spread": {"label": "Hue spread", "type": "fraction", "default": 0.0,
			"blurb": "How far each flake's own hue may stray from the hue, either way; at 0 they share it."},
		"glow": {"label": "Glow", "type": "fraction", "default": 0.0,
			"blurb": "How bright the soft halo around each crystal is; loudness brightens it, and at 0 there is none."},
		"tumble": {"label": "Tumble", "type": "toggle", "default": false,
			"blurb": "Whether a crystal turns on all three axes, each at a pace of its own that its own part of the spectrum quickens; off, it turns on one."},
		"breeze": {"label": "Breeze", "type": "number", "min": 0.0, "max": 1.0, "default": 0.0,
			"blurb": "How fast a curling wind carries the flakes about, the near ones faster; at 0 they only fall and sway."},
		"whiteout": {"label": "Whiteout", "type": "toggle", "default": true,
			"blurb": "Whether soft white masses gather over the frame on big moments."},
	}

	## How far past the frame a flake on the breeze drifts before it comes back on the other side, a share of the frame.
	const PAST := 0.075
	## How far above its rank the density takes to bring a flake in whole.
	const FADE := 0.14

	var _flakes: Array = []
	var _gust := 0.0
	var _coverage := 0.0     # harmonic-driven density: swells into obscuring squalls, then clears
	var _density := 0.6      # how many of the allocated flakes are currently VISIBLE (0..1)
	var _bank: Array = []    # shared crystal geometries (see [Crystal])
	var _tb := TriBatch.new()

	var _told_density_floor: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_density_gain: float = 0.0
	var _told_fall: float = 0.0
	var _told_hue: float = 0.0
	var _told_sat: float = 0.0
	var _told_line: float = 0.0
	var _told_glow: float = 0.0
	var _told_tumble: bool = false
	var _told_breeze: float = 0.0
	var _told_whiteout: bool = true
	var _energy := 0.0
	var _hues := PackedFloat32Array()        # a flake's own, by its place in _flakes
	var _turns := PackedVector3Array()       # a tumbling crystal's angles, how fast each turns, the part of the spectrum
	var _paces := PackedVector3Array()       # that quickens it (high, treble, mid, energy) and by how much; empty for none
	var _hears := PackedInt32Array()
	var _quickens := PackedFloat32Array()
	var _flow: FlowField     # the breeze's, null for none
	var _past := 0.0         # PAST on a breeze, else flakes come round at the frame's edge

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_line = num("line", 0.22)
		_told_glow = num("glow", 0.0)
		_told_tumble = flag("tumble", false)
		_told_breeze = num("breeze", 0.0)
		_told_whiteout = flag("whiteout", true)
		_told_density_floor = num("density_floor", 0.35)
		_told_density_gain = num("density_gain", 0.85)
		_told_fall = num("fall", 0.10)
		_told_hue = num("hue", 0.58)
		_told_sat = num("sat", 0.06)
		var n := int(num("count", 140))
		# Most flakes are tiny flecks: squaring the size roll skews the distribution small so a few near ones read bigger.
		var smax: float = num("size", 0.006)
		var smin: float = num("least", 0.0014)
		# The crystal bank: a few dozen genuinely different crystals shared across the whole field. Habit weights come from
		# the weather (see snowfall.gd's SNOWS), because habit is a function of the conditions, not of the individual flake.
		var habits: Dictionary = cfg.get("habits", {"stellar": 0.6, "sectored": 0.2, "plate": 0.2})
		_bank = Crystal.bank(seed_rng, int(num("bank", 20)), habits,
			num("complexity", 0.5), num("rime", 0.0))
		for i in n:
			var depth := seed_rng.randf_range(0.3, 1.0)        # near flakes are bigger + faster
			var sz := pow(seed_rng.randf(), 2.0)               # skew toward small
			_flakes.append({
				"x": seed_rng.randf(), "y": seed_rng.randf(),  # normalized 0..1 within the frame
				"depth": depth,
				"size": (smin + smax * sz) * (0.5 + depth),
				"sway_amp": seed_rng.randf_range(0.01, 0.05),
				"sway_rate": seed_rng.randf_range(0.3, 0.9),
				"phase": seed_rng.randf() * TAU,
				"spin": seed_rng.randf_range(-1.0, 1.0),
				"tilt": seed_rng.randf() * TAU,
				"tilt_rate": seed_rng.randf_range(0.2, 0.8) * (1.0 if seed_rng.randf() < 0.5 else -1.0),
				# A stable rank, which is what lets density be an audio-driven scalar: fading by `density - rank` means the same
				# flakes always occupy the same positions in the ordering, so a swell brings back exactly the flakes it dismissed
				# and nothing is spawned or destroyed. Growing the array instead would need a new flake to enter off-frame (3 to
				# 111 seconds of latency) and would draw from the rng on an audio-conditioned event, letting an export diverge
				# from the preview it was made from.
				"rank": seed_rng.randf(),
				"crystal": seed_rng.randi() % maxi(1, _bank.size()),
				# The gate: the configured fraction of flakes drawn as crystals. The size condition applies only at draw time (no
				# point drawing a dendrite smaller than its own line width).
				"is_crystal": seed_rng.randf() < num("crystal_frac", 0.06),
			})
			_hues.append(_told_hue)
		# What only some snow is told is drawn after all the rest, so a snow not told it draws as it would without.
		var stray := num("hue_spread", 0.0)
		for i in _flakes.size():
			if _told_density_floor >= 1.0:
				_flakes[i]["rank"] *= 1.0 - FADE     # the last flakes' fade would never end
			if stray > 0.0:
				_hues[i] = fposmod(_told_hue + seed_rng.randf_range(-stray, stray), 1.0)
			if _told_tumble:
				_turns.append(Vector3(seed_rng.randf(), seed_rng.randf(), seed_rng.randf()) * TAU)
				var pace := Vector3.ZERO
				for axis in 3:
					pace[axis] = seed_rng.randf_range(0.35, 1.1) * (1.0 if seed_rng.randf() < 0.5 else -1.0)
				_paces.append(pace)
				_hears.append(seed_rng.randi() % 4)
				_quickens.append(seed_rng.randf_range(0.9, 2.6))
		if _told_breeze > 0.0:
			_flow = FlowField.new(seed_rng.randi(), 1.6, 0.05)
			_past = PAST

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_gust = lerpf(_gust, f.treble * 0.5 + f.beat * 0.3, 1.0 - exp(-4.0 * dt))
		# Harmonic-driven coverage: swells fast with musical intensity (energy / bass / spectral flux), clears slowly, so
		# the snow thickens into an obscuring squall on a big moment, then thins back out.
		_coverage = lerpf(_coverage, Layer.coverage_drive(f), 1.0
			- exp(-(3.0 if Layer.coverage_drive(f) > _coverage else 0.8) * dt))
		# Density, the drizzle-to-downpour axis: the same fast-attack, slow-release shape as coverage, but it moves the flake
		# count rather than the haze.
		var want: float = clampf(_told_density_floor
			+ _told_density_gain * Layer.density_drive(f), 0.0, 1.0)
		_density = lerpf(_density, want, 1.0 - exp(-(2.2 if want > _density else 0.5) * dt))
		_energy = lerpf(_energy, f.energy, 1.0 - exp(-6.0 * dt))
		if _told_tumble:
			var heard := PackedFloat32Array([f.high, f.treble, f.mid, f.energy])
			for i in _turns.size():
				_turns[i] += _paces[i] * (dt * (0.5 + heard[_hears[i]] * _quickens[i]))
		if _flow != null:
			_blow(dt)
		var speed: float = _told_fall * (1.0 + 0.5 * f.energy)
		for fl: Variant in _flakes:
			var y0: float = fl.y
			fl.y = fposmod(y0 + speed * float(fl.depth) * dt + _past, 1.0 + 2.0 * _past) - _past
			fl.tilt = float(fl.tilt) + float(fl.tilt_rate) * dt * (0.4 + 1.6 * f.treble)
			# Re-roll at the wrap, so a flake does not fall down its own fixed column forever (the field would be exactly
			# periodic). The wrap happens off-frame, so re-siting there is invisible. It uses a hash of the flake's own identity
			# and wrap count rather than the shared rng: rng draws timed by an audio-dependent wrap schedule would make the
			# sequence differ between the live analyzer and the offline export bake.
			if fl.y < y0:
				var k := int(fl.phase * 10007.0) ^ (int(t) * 31)
				fl.x = float(hash([k, "x"]) & 0xFFFF) / 65535.0
				fl.phase = float(hash([k, "p"]) & 0xFFFF) / 65535.0 * TAU
				fl.crystal = int(hash([k, "c"]) & 0x7FFFFFFF) % maxi(1, _bank.size())

	## The flakes carried on the breeze, coming round past the frame's edge.
	func _blow(dt: float) -> void:
		_flow.advance(dt)
		for fl: Variant in _flakes:
			var at := Vector2(fl.x, fl.y) * 2.0 - Vector2.ONE
			at = (at + _flow.at(at) * (_told_breeze * dt * float(fl.depth)) + Vector2.ONE) * 0.5
			fl.x = wrapf(at.x, -_past, 1.0 + _past)
			fl.y = wrapf(at.y, -_past, 1.0 + _past)

	func draw(ci: CanvasItem, u: float) -> void:
		var sat: float = _told_sat
		var centers := Layer.squall_centers(t)
		# Whiteout veil: soft gaussian masses of heavy snow centered on the squalls, swelling with the harmonic coverage.
		var va := clampf((_coverage - 0.12) * 0.85, 0.0, 0.62)
		if va > 0.004 and _told_whiteout:
			for sc: Variant in centers:
				Layer.puff(ci, Vector2(sc.x * half.x, sc.y * half.y) * u,
					(0.55 + 0.45 * _coverage) * maxf(half.x, half.y) * u,
					Color.from_hsv(_told_hue, sat * 0.5, 1.0, va))
		# Crystals go through one batched submission rather than 30 line calls each, which makes drawn crystals affordable
		# at blizzard counts (flush() empties the buffers itself, so no reset is needed here).
		for i in _flakes.size():
			var fl: Variant = _flakes[i]
			# Rank fade, the density knob: skipping the draw below the threshold keeps the draw cost proportional to what is
			# visible.
			var vis: float = smoothstep(0.0, FADE, _density - float(fl.rank))
			if vis < 0.02:
				continue
			var sway: float = (fl.sway_amp + 0.04 * _gust) * sin(t * fl.sway_rate + fl.phase)
			var px: float = (fl.x * 2.0 - 1.0) * half.x + sway
			var py: float = (fl.y * 2.0 - 1.0) * half.y
			var pos := Vector2(px, py) * u
			var r: float = fl.size * u
			var bright: float = 0.7 + 0.3 * sin(t * 1.3 + fl.phase)
			# Gaussian coverage: a flake fades up where a squall passes over it and the harmonics are loud.
			var nrm := Vector2(fl.x * 2.0 - 1.0, fl.y * 2.0 - 1.0)
			var sw := 0.0
			for sc: Variant in centers:
				sw = maxf(sw, exp(-nrm.distance_squared_to(sc) / 0.35))
			var cov := clampf(0.55 + _coverage * (0.35 + 0.85 * sw), 0.0, 1.4)
			var a0: float = clampf(0.5 + 0.4 * float(fl.depth), 0.3, 0.95) * cov * vis
			var col := Color.from_hsv(_hues[i], sat, 1.0, clampf(a0, 0.0, 1.0))
			if fl.is_crystal and r > 2.2 and not _bank.is_empty():
				if _told_glow > 0.0:
					Layer.glow(ci, pos, r * 3.15, Color(col.r, col.g, col.b, _told_glow * (0.7 + 0.3 * _energy) * vis), 4)
				_draw_crystal(_bank[int(fl.crystal) % _bank.size()], pos, _plane(i, float(fl.tilt), r * 2.1),
					Color(col.r, col.g, col.b, col.a * 0.9), maxf(0.9, r * _told_line))
			else:
				ci.draw_circle(pos, r * 1.8, Color(col.r, col.g, col.b, col.a * 0.18))
				ci.draw_circle(pos, r, Color(col.r, col.g, col.b, col.a * bright))
		_tb.flush(ci)

	## The plane flake [param i], at [param tilt], lies in, its two axes [param r] pixels long as the eye has them. It tumbles
	## rather than spinning in plane: a six-fold figure turning about its center maps onto itself every sixty degrees, whereas
	## foreshortening an axis reads as a plate turning in space.
	func _plane(i: int, tilt: float, r: float) -> Transform2D:
		if _told_tumble:
			var b := Basis.from_euler(_turns[i])
			return Transform2D(Vector2(b.x.x, b.x.y) * r, Vector2(b.y.x, b.y.y) * r, Vector2.ZERO)
		var ex := Vector2(cos(tilt * 0.7), sin(tilt * 0.7)) * r
		return Transform2D(ex, Vector2(-ex.y, ex.x) * cos(tilt), Vector2.ZERO)

	## One banked crystal, placed in [param plane].
	func _draw_crystal(shape: Crystal.Shape, c: Vector2, plane: Transform2D, col: Color, width: float) -> void:
		var ex := plane.x
		var ey := plane.y
		if not shape.fill.is_empty():
			var poly := PackedVector2Array()
			for p in shape.fill:
				poly.append(c + ex * p.x + ey * p.y)
			_tb.poly(poly, Color(col.r, col.g, col.b, col.a * 0.22))
		for i in shape.size():
			var a := shape.a[i]
			var b := shape.b[i]
			_tb.line(c + ex * a.x + ey * a.y, c + ex * b.x + ey * b.y,
				col, maxf(0.7, width * shape.w[i]))


# ---------------------------------------------------------------------------------
# Rain - fast streaks falling at a wind-blown slant, with faint splash flecks near the floor. Density and slant ride the audio.
# ---------------------------------------------------------------------------------
class Rain:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Drops", "type": "particles", "default": 130,
			"blurb": "How many drops there are at most; the music decides how many of them show (see Density floor)."},
		"slant": {"label": "Slant", "type": "signed", "default": 0.16,
			"blurb": "How far the streaks lean from vertical, sideways per unit down (positive leans right); it sways slowly and bass leans it more."},
		"density_floor": {"label": "Density floor", "type": "fraction", "default": 0.35,
			"blurb": "The share of drops that show in silence, 0 to 1; the music adds more on top."},
		"density_gain": {"label": "Density gain", "type": "number", "min": 0.0, "max": 4.0, "default": 0.85,
			"blurb": "How much loudness, bass and onsets raise the share of drops that show above the floor."},
		"fall": {"label": "Fall speed", "type": "number", "min": 0.0, "max": 5.0, "default": 1.1,
			"blurb": "How fast drops fall, in frame heights per second, times 0.36 to 1.5 per drop by depth; loud passages fall up to 1.3x faster."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.58,
			"blurb": "Tint of the streaks, 0 to 1 around the wheel."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.14,
			"blurb": "Color saturation of the streaks; near 0 they are white."},
		"width": {"label": "Line width", "type": "number", "min": 0.0, "max": 10.0, "default": 1.5,
			"blurb": "Line width of the nearest streaks in pixels (never under 1); farther drops are thinner."},
	}

	var _drops: Array = []
	var _slant := 0.18
	var _density := 0.6
	var _tb := TriBatch.new()

	var _told_slant: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_density_floor: float = 0.0
	var _told_density_gain: float = 0.0
	var _told_fall: float = 0.0
	var _told_hue: float = 0.0
	var _told_sat: float = 0.0
	var _told_width: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_slant = num("slant", 0.16)
		_told_density_floor = num("density_floor", 0.35)
		_told_density_gain = num("density_gain", 0.85)
		_told_fall = num("fall", 1.1)
		_told_hue = num("hue", 0.58)
		_told_sat = num("sat", 0.14)
		_told_width = num("width", 1.5)
		var n := int(num("count", 130))
		for i in n:
			var depth := seed_rng.randf_range(0.4, 1.0)
			_drops.append({
				"x": seed_rng.randf(), "y": seed_rng.randf(), "depth": depth,
				"len": seed_rng.randf_range(0.03, 0.07) * depth,
				"speed": seed_rng.randf_range(0.9, 1.5) * depth,
				"rank": seed_rng.randf(),        # see Snow: the density ordering
				"phase": seed_rng.randf() * TAU,
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		# The slant is smoothed: it shears every drop's x by slant*y, moving position and not just direction, so raw f.bass
		# would scissor the whole sheet sideways by up to 60 px in a frame.
		var want_slant: float = _told_slant + 0.12 * sin(t * 0.3) + 0.16 * f.bass
		_slant = lerpf(_slant, want_slant, 1.0 - exp(-2.5 * dt))
		var want: float = clampf(_told_density_floor
			+ _told_density_gain * Layer.density_drive(f), 0.0, 1.0)
		_density = lerpf(_density, want, 1.0 - exp(-(2.5 if want > _density else 0.6) * dt))
		var spd: float = _told_fall * (1.0 + 0.3 * f.energy)
		for d: Variant in _drops:
			var y0: float = d.y
			d.y = fposmod(y0 + spd * float(d.speed) * dt, 1.0)
			# Re-site off-frame at the wrap, as in the snow: hashed, not drawn from the rng, so an export cannot diverge.
			if d.y < y0:
				var k := int(d.phase * 10007.0) ^ (int(t) * 31)
				d.x = float(hash([k, "rx"]) & 0xFFFF) / 65535.0

	func draw(ci: CanvasItem, u: float) -> void:
		var col := Color.from_hsv(_told_hue, _told_sat, 0.9)
		var w: float = maxf(1.0, _told_width)
		var dir := Vector2(_slant, 1.0).normalized()
		for d: Variant in _drops:
			var vis: float = smoothstep(0.0, 0.14, _density - float(d.rank))
			if vis < 0.02:
				continue
			var py: float = (d.y * 2.0 - 1.0) * half.y
			# Shear x by slant*y so each drop travels along its streak (dx/dy == slant): wind-blown, not straight down past a
			# tilted streak.
			var px: float = (d.x * 2.0 - 1.0) * half.x + _slant * py
			var top := Vector2(px, py) * u
			var bottom := top + dir * float(d.len) * u
			var a: float = (0.15 + 0.35 * float(d.depth)) * vis
			_tb.line(top, bottom, Color(col.r, col.g, col.b, a), w * float(d.depth))
		_tb.flush(ci)


# ---------------------------------------------------------------------------------
# Fireflies - warm motes wandering a curl-noise flow field, blinking async. Each has its own glow phase; a beat
# lights the subset whose threshold it crosses, so the meadow sparkles in ripples, not in unison.
# ---------------------------------------------------------------------------------
class Fireflies:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Fireflies", "type": "particles", "default": 40,
			"blurb": "How many fireflies wander the frame."},
		"speed": {"label": "Flow speed", "type": "number", "min": 0.0, "max": 1.0, "default": 0.06,
			"blurb": "How fast the slow curl-noise current carries them."},
		"jitter": {"label": "Wander", "type": "number", "min": 0.0, "max": 1.0, "default": 0.16,
			"blurb": "Strength of the random wander that keeps them from bunching into knots."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.16,
			"blurb": "Color of their glow, 0 to 1 around the wheel (0.16 is yellow); each varies a little from it."},
		"real_light": {"label": "Real light", "type": "toggle", "default": false,
			"blurb": "Draw each as a light source - a wide faint wash and a white-hot core - instead of a tighter soft glow."},
	}

	var _bugs: Array = []
	var _flow: FlowField

	var _told_speed: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_jitter: float = 0.0
	var _told_hue: float = 0.0
	var _told_real_light: bool = false

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_speed = num("speed", 0.06)
		_told_jitter = num("jitter", 0.16)
		_told_hue = num("hue", 0.16)
		_told_real_light = flag("real_light", false)
		_flow = FlowField.new(seed_rng.randi(), 2.2, 0.08)
		var n := int(num("count", 40))
		for i in n:
			_bugs.append({
				"pos": Vector2(seed_rng.randf_range(-0.8, 0.8), seed_rng.randf_range(-0.5, 0.5)),
				"phase": seed_rng.randf() * TAU,
				"rate": seed_rng.randf_range(1.0, 3.0),
				"thresh": 0.2 + 0.5 * seed_rng.randf(),
				"hue_off": seed_rng.randf_range(-0.04, 0.06),
				"size": seed_rng.randf_range(0.006, 0.013),
				"glow": 0.0,
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_flow.advance(dt)
		var spd: float = _told_speed
		var beat_drive := f.beat + 0.3 * f.energy
		for b: Variant in _bugs:
			var v := _flow.at(b.pos) * spd
			# Curl advection alone channels them into knots; a small random-walk diffusion keeps the field spread out.
			var jit := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * _told_jitter * dt
			b.pos += v * dt + jit + Vector2(0.0, -0.004 * dt)   # slight rise
			b.pos.x = wrapf(b.pos.x, -half.x - 0.05, half.x + 0.05)
			b.pos.y = clampf(b.pos.y, -half.y - 0.05, half.y + 0.05)
			var twinkle := 0.5 + 0.5 * sin(t * float(b.rate) + b.phase)
			var flare := Nonlinear.apply("spike", clampf(beat_drive - float(b.thresh), 0.0, 1.0), 3.0)
			b.glow = clampf(0.25 * twinkle + 0.85 * flare, 0.0, 1.0)

	func draw(ci: CanvasItem, u: float) -> void:
		var base_h: float = _told_hue
		var real: bool = _told_real_light
		for b: Variant in _bugs:
			var c: Vector2 = b.pos * u
			var v: float = b.glow
			var col := Color.from_hsv(fposmod(base_h + b.hue_off, 1.0), 0.55, clampf(0.35 + 0.65 * v, 0.0, 1.0))
			var r: float = float(b.size) * u
			if real:
				# A point light, not a pasted halo: a faint wide wash, a steep additive falloff and a white-hot core.
				ci.draw_circle(c, r * (7.0 + 9.0 * v), Color(col.r, col.g, col.b, 0.02 + 0.04 * v))
				for k in 4:
					var fk := float(k) / 3.0
					ci.draw_circle(c, r * (0.8 + (1.0 - fk) * 3.0 * (0.6 + 0.7 * v)),
						Color(col.r, col.g, col.b, (0.05 + 0.20 * fk) * (0.4 + 0.6 * v)))
				ci.draw_circle(c, r * (0.6 + 0.4 * v), Color(1, 1, 1, 0.55 * v))   # hot core
			else:
				# A tight glow with a hot core on the flare.
				Layer.glow(ci, c, r * (2.2 + 3.2 * v), Color(col.r, col.g, col.b, 0.10 + 0.26 * v), 5)
				ci.draw_circle(c, r * 0.7, Color(1, 1, 1, 0.4 * v))
			ci.draw_circle(c, r, col)


# ---------------------------------------------------------------------------------
# Stars - a parallax starfield that twinkles, with the occasional shooting star. A quiet backdrop; pairs with bed/fog/aurora.
# ---------------------------------------------------------------------------------
class Stars:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Stars", "type": "count", "max": 2000, "default": 150,
			"blurb": "How many stars fill the sky; a shooting star crosses now and then whatever the count."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
			"blurb": "Base color of the stars, 0 to 1 around the wheel; each strays up to 0.12 either way, and all are pale."},
	}

	var _stars: Array = []
	var _shoot: Dictionary = {}
	var _next_shoot := 3.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		var n := int(num("count", 150))
		for i in n:
			_stars.append({
				"pos": Vector2(seed_rng.randf_range(-1.0, 1.0), seed_rng.randf_range(-0.7, 0.7)),
				"size": seed_rng.randf_range(0.0012, 0.004),
				"phase": seed_rng.randf() * TAU,
				"rate": seed_rng.randf_range(0.4, 1.6),
				"hue": fposmod(num("hue", 0.6) + seed_rng.randf_range(-0.12, 0.12), 1.0),
				"depth": seed_rng.randf_range(0.2, 1.0),
			})
		_next_shoot = seed_rng.randf_range(4.0, 10.0)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		if _shoot.is_empty():
			_next_shoot -= dt * (1.0 + 0.8 * f.beat)
			if _next_shoot <= 0.0:
				# Enter from a random edge and cross in a varied direction, at a sampled depth: near ones streak big, fast and
				# bright, far ones small, slow and faint.
				var from: Vector2
				match rng.randi() % 4:
					0: from = Vector2(rng.randf_range(-1.1, 1.1), -0.8)   # top
					1: from = Vector2(rng.randf_range(-1.1, 1.1), 0.8)    # bottom
					2: from = Vector2(-1.2, rng.randf_range(-0.7, 0.7))   # left
					_: from = Vector2(1.2, rng.randf_range(-0.7, 0.7))    # right
				var aim := Vector2(rng.randf_range(-0.5, 0.5), rng.randf_range(-0.5, 0.5))
				var ang := (aim - from).angle() + rng.randf_range(-0.45, 0.45)
				var depth := rng.randf()                              # 0 far .. 1 near
				_shoot = {"p": from, "v": Vector2.from_angle(ang) * lerpf(0.8, 2.6, depth),
					"life": 1.0, "depth": depth}
				_next_shoot = rng.randf_range(5.0, 13.0)
		else:
			_shoot.p += _shoot.v * dt
			_shoot.life -= dt * lerpf(0.55, 1.0, float(_shoot.depth))   # far ones linger to cross
			if _shoot.life <= 0.0:
				_shoot = {}

	func draw(ci: CanvasItem, u: float) -> void:
		for s: Variant in _stars:
			var c: Vector2 = s.pos * Vector2(half.x / 0.9, half.y / 0.55) * u
			var tw: float = 0.5 + 0.5 * sin(t * float(s.rate) + s.phase)
			var v: float = clampf(0.35 + 0.65 * tw * float(s.depth), 0.0, 1.0)
			var col := Color.from_hsv(float(s.hue), 0.25, v)
			var r: float = float(s.size) * u
			if r > 1.5:
				Layer.glow(ci, c, r * 3.0, Color(col.r, col.g, col.b, 0.25 * v), 4)
			ci.draw_circle(c, maxf(0.8, r), col)
		if not _shoot.is_empty():
			var dep: float = _shoot.depth
			var p: Vector2 = _shoot.p * Vector2(half.x / 0.9, half.y / 0.55) * u
			var taillen: float = lerpf(0.06, 0.17, dep)        # near streaks are longer
			var tail: Vector2 = p - (_shoot.v as Vector2).normalized() * taillen * u * clampf(_shoot.life, 0.0, 1.0)
			var a: float = clampf(_shoot.life, 0.0, 1.0) * lerpf(0.4, 1.0, dep)   # far ones fainter
			ci.draw_line(tail, p, Color(1, 1, 1, a), lerpf(1.0, 2.6, dep), true)
			ci.draw_circle(p, lerpf(1.4, 3.6, dep), Color(1, 1, 1, a))


# ---------------------------------------------------------------------------------
# Aurora - slow flowing curtains of light: a few horizontal ribbons, each a wavy band whose vertical wander and
# brightness ride a band of the spectrum. Green / violet by default.
# ---------------------------------------------------------------------------------
class Aurora:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Ribbons", "type": "count", "default": 4,
			"blurb": "How many wavy curtains of light cross the frame, mostly in its upper half."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.38,
			"blurb": "Base color of the curtains, 0 to 1 around the wheel (0.38 is green); each ribbon shifts up to 0.18 from it."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.55,
			"blurb": "Color saturation of the curtains."},
	}

	var _ribbons: Array = []
	var _f_cache: AudioFeatures = AudioFeatures.new()

	var _told_hue: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_sat: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_hue = num("hue", 0.38)
		_told_sat = num("sat", 0.55)
		var n := int(num("count", 4))
		for i in n:
			# A few sparse, slowly drifting nodes along the wavelength where a gentle vibrato in the wave amplitude may act
			# (elsewhere the ribbon stays calm).
			var nodes := []
			for j in seed_rng.randi_range(2, 4):
				nodes.append({
					"pos": seed_rng.randf(),
					"w": seed_rng.randf_range(0.04, 0.10),
					"drift": seed_rng.randf_range(-0.03, 0.03),
				})
			_ribbons.append({
				"y": seed_rng.randf_range(-0.35, 0.1),
				"amp": seed_rng.randf_range(0.06, 0.16),
				"thick": seed_rng.randf_range(0.06, 0.14),
				"freq": seed_rng.randf_range(1.2, 2.6),
				"speed": seed_rng.randf_range(0.1, 0.3) * (1.0 if seed_rng.randf() < 0.5 else -1.0),
				"phase": seed_rng.randf() * TAU,
				"hue_off": seed_rng.randf_range(0.0, 0.18),
				"band": seed_rng.randf(),
				# Harmonic vibrato on the amplitude: a gentle quiver (rate in rad/s) that rides the high band, only near the nodes
				# above.
				"vib_rate": seed_rng.randf_range(3.0, 7.0),
				"vib_depth": seed_rng.randf_range(0.20, 0.45),
				"vib_phase": seed_rng.randf() * TAU,
				"vib_sx": seed_rng.randf_range(1.5, 4.0),
				"nodes": nodes,
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_f_cache = f

	# The wave amplitude at position fx along a ribbon: the base amp plus a gentle harmonic vibrato that is sparsely
	# active along the wavelength (only near a few slowly drifting nodes) and rides the high band; away from the nodes
	# the ribbon keeps its calm wave.
	func _amp_at(rb: Dictionary, fx: float) -> float:
		var env := 0.0
		for nd: Variant in rb.nodes:
			var pos: float = fposmod(float(nd.pos) + t * float(nd.drift), 1.0)
			var d: float = fx - pos
			var w: float = float(nd.w)
			env = maxf(env, exp(-(d * d) / (2.0 * w * w)))
		var voice: float = 0.4 + 0.6 * _f_cache.high
		var vib: float = float(rb.vib_depth) * env * voice \
			* sin(float(rb.vib_rate) * t + fx * float(rb.vib_sx) * TAU + float(rb.vib_phase))
		return float(rb.amp) * (1.0 + vib)

	func draw(ci: CanvasItem, u: float) -> void:
		var base_h: float = _told_hue
		var sat: float = _told_sat
		var f := _f_cache
		var steps := 26
		for rb: Variant in _ribbons:
			var bright: float = 0.45 + 0.55 * f.sample(float(rb.band))
			var hue := fposmod(base_h + rb.hue_off, 1.0)
			# Build the ribbon as a vertical strip of translucent quads following a wave.
			for k in steps:
				var fx0 := float(k) / float(steps)
				var fx1 := float(k + 1) / float(steps)
				var x0 := (fx0 * 2.0 - 1.0) * half.x
				var x1 := (fx1 * 2.0 - 1.0) * half.x
				var y0: float = rb.y + _amp_at(rb, fx0) * sin(rb.freq * TAU * fx0 + t * rb.speed * TAU + rb.phase)
				var y1: float = rb.y + _amp_at(rb, fx1) * sin(rb.freq * TAU * fx1 + t * rb.speed * TAU + rb.phase)
				var th: float = rb.thick * (0.6 + 0.6 * bright)
				var top := Color.from_hsv(hue, sat, bright, 0.0)
				var midc := Color.from_hsv(hue, sat, bright, 0.16 + 0.30 * bright)
				ci.draw_polygon(
					PackedVector2Array([
						Vector2(x0, (y0 - th) * 1.0) * u, Vector2(x1, (y1 - th)) * u,
						Vector2(x1, y1) * u, Vector2(x0, y0) * u]),
					PackedColorArray([top, top, midc, midc]))
				ci.draw_polygon(
					PackedVector2Array([
						Vector2(x0, y0) * u, Vector2(x1, y1) * u,
						Vector2(x1, (y1 + th)) * u, Vector2(x0, (y0 + th)) * u]),
					PackedColorArray([midc, midc, top, top]))


# ---------------------------------------------------------------------------------
# Petals - drifting petals / leaves that tumble as they fall, riding a curl-noise breeze. Flat quads rotating slowly
# (drift and spin, never fake depth). Warm or pink by default.
# ---------------------------------------------------------------------------------
class Petals:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Petals", "type": "particles", "default": 46,
			"blurb": "How many petals drift down."},
		"fall": {"label": "Fall speed", "type": "number", "min": 0.0, "max": 5.0, "default": 0.08,
			"blurb": "How fast petals fall, in frame heights per second, scaled by each petal's depth and rate; loud passages up to 1.2x faster."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.95,
			"blurb": "Base color of the petals, 0 to 1 around the wheel (0.95 is pink); each strays up to 0.05 either way."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.5,
			"blurb": "Color saturation of the petals."},
	}

	var _petals: Array = []
	var _flow: FlowField

	var _told_fall: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_hue: float = 0.0
	var _told_sat: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_fall = num("fall", 0.08)
		_told_hue = num("hue", 0.95)
		_told_sat = num("sat", 0.5)
		_flow = FlowField.new(seed_rng.randi(), 1.6, 0.06)
		var n := int(num("count", 46))
		for i in n:
			var depth := seed_rng.randf_range(0.4, 1.0)
			_petals.append({
				"x": seed_rng.randf(), "y": seed_rng.randf(), "depth": depth,
				"size": seed_rng.randf_range(0.016, 0.032) * depth,
				"width": seed_rng.randf_range(0.52, 0.74),          # petal fullness (half-width fraction)
				"curl": seed_rng.randf_range(-0.32, 0.32),          # sideways bend of the blade
				"ang": seed_rng.randf() * TAU,
				"spin": seed_rng.randf_range(-0.6, 0.6),
				"hue_off": seed_rng.randf_range(-0.05, 0.05),
				"flutter": seed_rng.randf() * TAU,
				# A steady, gentle descent and a slow regular side-to-side sway (a leaf gliding down), each petal a little
				# different.
				"fall_rate": seed_rng.randf_range(0.7, 1.2),
				"sway_amp": seed_rng.randf_range(0.05, 0.11),
				"sway_rate": seed_rng.randf_range(0.30, 0.6),
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		var spd: float = _told_fall
		for p: Variant in _petals:
			# Gentle, steady descent (each petal its own calm rate).
			var vy: float = spd * float(p.fall_rate) * float(p.depth) * (1.0 + 0.2 * f.energy)
			p.y = fposmod(p.y + vy * dt, 1.0)
			# A calm, constant-rate tumble: it turns at the same speed the whole way down.
			p.ang += float(p.spin) * dt * (0.6 + 0.25 * f.energy)

	func draw(ci: CanvasItem, u: float) -> void:
		var base_h: float = _told_hue
		var sat: float = _told_sat
		for p: Variant in _petals:
			# A smooth, slow, regular pendulum sway: the petal glides side to side at one steady rhythm.
			var rock: float = float(p.sway_amp) * sin(t * float(p.sway_rate) + float(p.flutter))
			var px: float = (p.x * 2.0 - 1.0) * half.x + rock
			var py: float = (p.y * 2.0 - 1.0) * half.y
			var c: Vector2 = Vector2(px, py) * u
			var s: float = float(p.size) * u
			# Foreshorten in step with the same slow sway, so the blade turns as it glides.
			var fold := 0.35 + 0.65 * absf(sin(t * float(p.sway_rate) + float(p.flutter)))
			var col := Color.from_hsv(fposmod(base_h + p.hue_off, 1.0), sat,
				0.85, 0.5 + 0.4 * float(p.depth))
			ci.draw_colored_polygon(_petal_poly(c, s, float(p.width) * fold, float(p.curl), float(p.ang)), col)

	# A petal outline: convex curved sides tapering to a pointed base, a broad rounded outer end with a soft central notch (the
	# cherry-blossom silhouette), gently curled. Built parametrically in local space, then rotated and translated to `c`.
	func _petal_poly(c: Vector2, s: float, width: float, curl: float, ang: float) -> PackedVector2Array:
		var right := PackedVector2Array()
		var left := PackedVector2Array()
		var N := 8
		for i in N + 1:
			var lz := float(i) / float(N)                     # 0 base (point) .. 1 outer edge
			var yy := s - 1.9 * s * lz                        # +s (base) .. ~-0.9s (near outer)
			var w := s * width * pow(sin(PI * 0.5 * lz), 0.8) # 0 at base, widest at the outer end
			var cx := curl * s * sin(PI * lz)                 # gentle sideways curl
			right.append(Vector2(cx + w, yy))
			left.append(Vector2(cx - w, yy))
		var topw := s * width                                 # full half-width at the outer edge
		var pts := PackedVector2Array(right)                  # base -> up the right side
		pts.append(Vector2(topw * 0.55, -s))                  # right lobe of the outer edge
		pts.append(Vector2(0.0, -s + 0.34 * s))               # central notch (dips back toward base)
		pts.append(Vector2(-topw * 0.55, -s))                 # left lobe
		for j in left.size():
			pts.append(left[left.size() - 1 - j])             # down the left side -> base
		var out := PackedVector2Array()
		for pt in pts:
			out.append(c + pt.rotated(ang))
		return out


# ---------------------------------------------------------------------------------
# Dust - tiny slow motes adrift in a soft light shaft; a faint overlay for any scene.
# ---------------------------------------------------------------------------------
class Dust:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Motes", "type": "particles", "default": 110,
			"blurb": "How many motes float in the frame."},
		"speed": {"label": "Flow speed", "type": "number", "min": 0.0, "max": 1.0, "default": 0.02,
			"blurb": "How fast the slow curl-noise current carries the motes."},
		"jitter": {"label": "Wander", "type": "number", "min": 0.0, "max": 1.0, "default": 0.1,
			"blurb": "Strength of the random wander added to each mote."},
		"drift": {"label": "Drift", "type": "signed", "default": 0.006,
			"blurb": "A steady sideways drift, in the frame's shorter side per second; negative drifts left."},
		"shaft": {"label": "Light shaft", "type": "toggle", "default": true,
			"blurb": "Whether a soft beam of light falls from above the frame behind the motes."},
		"shaft_x": {"label": "Shaft position", "type": "signed", "default": -0.2,
			"blurb": "Where the beam falls across the frame, as a fraction of the half-width (-1 left edge, 1 right)."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.12,
			"blurb": "Color of the motes and the beam, 0 to 1 around the wheel (0.12 is warm gold); both are pale."},
	}

	var _motes: Array = []
	var _flow: FlowField

	var _told_speed: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_jitter: float = 0.0
	var _told_drift: float = 0.0
	var _told_shaft: bool = false
	var _told_shaft_x: float = 0.0
	var _told_hue: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_speed = num("speed", 0.02)
		_told_jitter = num("jitter", 0.10)
		_told_drift = num("drift", 0.006)
		_told_shaft = flag("shaft", true)
		_told_shaft_x = num("shaft_x", -0.2)
		_told_hue = num("hue", 0.12)
		_flow = FlowField.new(seed_rng.randi(), 1.4, 0.04)
		var n := int(num("count", 110))
		for i in n:
			_motes.append({
				"pos": Vector2(seed_rng.randf_range(-0.9, 0.9), seed_rng.randf_range(-0.6, 0.6)),
				"size": seed_rng.randf_range(0.0008, 0.0026),
				"phase": seed_rng.randf() * TAU,
				"rate": seed_rng.randf_range(0.3, 0.9),
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_flow.advance(dt)
		var spd: float = _told_speed
		for m: Variant in _motes:
			var jit := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * _told_jitter * dt
			m.pos += _flow.at(m.pos) * spd * dt + jit + Vector2(_told_drift * dt, 0.0)
			m.pos.x = wrapf(m.pos.x, -half.x - 0.05, half.x + 0.05)
			m.pos.y = wrapf(m.pos.y, -half.y - 0.05, half.y + 0.05)

	func draw(ci: CanvasItem, u: float) -> void:
		# An optional soft shaft of light behind the motes.
		if _told_shaft:
			# A soft shaft of light from above: a column of overlapping soft gaussian puffs that widen and fade as they descend.
			# Its bright end sits well above the frame (only the soft falloff reaches in), so there is no hard flat top when the
			# scene is panned or zoomed.
			var sh := _told_shaft_x
			var hue := _told_hue
			var x := sh * half.x * u
			for i in 7:
				var fy := float(i) / 6.0                        # 0 high (off-screen) .. 1 mid-low
				var py := lerpf(-half.y * 1.4, half.y * 0.55, fy) * u
				var pw := lerpf(0.22, 0.7, fy) * half.x * u     # the beam spreads downward
				Layer.puff(ci, Vector2(x + sh * 0.08 * fy * half.x * u, py), pw,
					Color.from_hsv(hue, 0.2, 1.0, 0.055 * (1.0 - 0.85 * fy)))
		var mc := Color.from_hsv(_told_hue, 0.15, 1.0)
		for m: Variant in _motes:
			var c: Vector2 = m.pos * u
			var v: float = 0.4 + 0.6 * (0.5 + 0.5 * sin(t * float(m.rate) + m.phase))
			ci.draw_circle(c, maxf(0.7, float(m.size) * u), Color(mc.r, mc.g, mc.b, 0.15 + 0.4 * v))


# ---------------------------------------------------------------------------------
# Bubbles - underwater bubbles released in bursts (gurgles) from bed emitters, rising, meandering and popping near
# the surface: a few vents trickle bubbles and periodically (and on beats) belch a cluster of mostly tiny ones,
# which ascend at size-dependent speeds and burst into a quick ring.
# ---------------------------------------------------------------------------------
class Bubbles:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Bubbles", "type": "count", "max": 260, "default": 60,
			"blurb": "How many bubbles fill the frame when the layer starts; after that the vents release their own, in trickles and bursts."},
		"rise": {"label": "Rise speed", "type": "number", "min": 0.0, "max": 5.0, "default": 0.17,
			"blurb": "How fast bubbles climb, in the frame's shorter side per second; larger bubbles climb a little faster."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.55,
			"blurb": "The water's color tinting the glass, 0 to 1 around the wheel."},
	}

	var _bubbles: Array = []
	var _pops: Array = []
	var _emitters: Array = []        # vent x positions, normalized -1..1
	var _flow: FlowField
	var _trickle := 0.0
	var _gurgle := 0.0
	var _beat_prev := 0.0
	var _seeded := false              # prefill the whole frame on the first update (see update)
	const CAP := 260

	var _told_rise: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_hue: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_rise = num("rise", 0.17)
		_told_hue = num("hue", 0.55)
		_flow = FlowField.new(seed_rng.randi(), 1.4, 0.05)
		# Vents spread across nearly the full width so bubbles rise from everywhere.
		for i in seed_rng.randi_range(4, 7):
			_emitters.append(seed_rng.randf_range(-0.92, 0.92))
		_gurgle = seed_rng.randf_range(0.4, 1.8)

	# Release one bubble from vent `ex` (normalized x). `scale` shrinks a burst's bubbles.
	func _spawn(ex: float, scale: float) -> void:
		if _bubbles.size() >= CAP:
			return
		# Depth sets how near or far this bubble is: near ones are bigger and crisp, far ones tiny and blurred (see draw); skewed
		# so most sit back.
		var depth := pow(rng.randf(), 1.5)
		var size: float = (0.004 + 0.024 * depth) * scale * rng.randf_range(0.7, 1.15) + 0.0018
		_bubbles.append({
			"x": ex * half.x + rng.randf_range(-0.03, 0.03),
			"y": half.y * rng.randf_range(0.82, 0.98),         # near the bed, clearly inside the frame
			"size": size, "depth": depth,
			# Terminal-velocity rise: buoyancy balances drag, so bubbles climb at a calm, bounded speed (bigger ones a little
			# faster), heading for the surface.
			"vy": _told_rise * (0.7 + 10.0 * size) * rng.randf_range(0.9, 1.15),
			# A slight, slow lateral sway on the way up.
			"wob_amp": rng.randf_range(0.005, 0.018),
			"wob_rate": rng.randf_range(0.25, 0.7),
			"squash_rate": rng.randf_range(1.2, 2.8),
			"squash_amp": rng.randf_range(0.07, 0.17),         # how hard the skin jiggles (oblate<->prolate)
			"phase": rng.randf() * TAU,
			"hl_phase": rng.randf() * TAU,                     # the catch-light's own drift phase
			"age": 0.0,
			# Long enough to travel the frame; most pop at the surface, not mid-water.
			"life": 4.0 + pow(rng.randf(), 0.7) * 9.0,
		})

	# Scatter a full frame of bubbles at varied heights and lifecycle points so the scene opens populated. Done once, on
	# the first update, when `half` (the real visible extent) is known.
	func _prefill() -> void:
		var target := int(num("count", 60))
		for i in target:
			_spawn(0.0, rng.randf_range(0.4, 1.0))
			if _bubbles.is_empty():
				break
			var b: Dictionary = _bubbles[-1]
			b.x = rng.randf_range(-1.0, 1.0) * half.x
			b.y = rng.randf_range(-half.y * 0.85, half.y * 0.98)
			b.age = rng.randf_range(0.0, float(b.life) * 0.6)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		if not _seeded:
			_seeded = true
			_prefill()
		_flow.advance(dt)
		# A steady trickle from the vents.
		_trickle -= dt
		if _trickle <= 0.0:
			_trickle = rng.randf_range(0.05, 0.16)
			_spawn(_emitters[rng.randi() % _emitters.size()], 1.0)
			_spawn(_emitters[rng.randi() % _emitters.size()], 1.0)
		# Gurgles: a modest timed burst, and a slightly bigger burp on a strong beat, gated through a spike curve so it fires only
		# on real hits.
		var beat_edge: bool = f.beat > 0.6 and _beat_prev <= 0.6
		_beat_prev = f.beat
		var burp: float = Nonlinear.apply("spike", clampf(f.beat - 0.5, 0.0, 1.0), 3.0)
		_gurgle -= dt
		if _gurgle <= 0.0 or beat_edge:
			_gurgle = rng.randf_range(2.2, 4.8)
			var ex: float = _emitters[rng.randi() % _emitters.size()]
			var k := rng.randi_range(3, 6) + int(round(3.0 * burp))
			for j in k:
				_spawn(ex, rng.randf_range(0.35, 1.0))
		# Advance: rise (size-dependent), meander, age; pop near the surface / at end of life.
		var boost: float = 1.0 + 0.08 * f.energy        # audio barely nudges the rise - bubbles stay calm
		var live: Array = []
		for b: Variant in _bubbles:
			b.age += dt
			b.y -= float(b.vy) * boost * dt
			b.x += _flow.at(Vector2(b.x / maxf(0.01, half.x), b.y / maxf(0.01, half.y))).x * 0.025 * dt
			# Pop at the end of life, at the surface, or rarely mid-water; the random hazard is low so bubbles mostly survive the
			# climb.
			var pop: bool = b.age > float(b.life) or b.y < -half.y * 0.85 \
				or (b.age > 1.0 and rng.randf() < 0.22 * dt)
			if pop:
				_pops.append({"x": b.x, "y": b.y, "size": float(b.size), "age": 0.0})
			else:
				live.append(b)
		_bubbles = live
		var lp: Array = []
		for p: Variant in _pops:
			p.age += dt
			if p.age < 0.22:
				lp.append(p)
		_pops = lp

	func draw(ci: CanvasItem, u: float) -> void:
		var tint := Color.from_hsv(_told_hue, 0.25, 1.0)   # the water's color bleeds into the glass
		for b: Variant in _bubbles:
			# Ease in at birth and out in the last moments, so a bubble thins away before it pops.
			var fin: float = clampf(b.age * 3.0, 0.0, 1.0) * clampf((float(b.life) - b.age) * 4.0, 0.0, 1.0)
			# Bubbles are only slightly opaque, and each one's transparency breathes gently as it flows up.
			var a: float = fin * (0.62 + 0.26 * sin(t * 0.5 + float(b.phase)))
			# Spiral path: a smooth two-frequency lateral sway, so the bubble corkscrews up.
			var wob: float = float(b.wob_amp) * (sin(t * float(b.wob_rate) + b.phase)
				+ 0.4 * sin(t * float(b.wob_rate) * 1.7 + float(b.phase) * 2.0))
			var c: Vector2 = Vector2(b.x + wob, b.y) * u
			var r: float = float(b.size) * u
			# Depth of field: near bubbles (sharp~1) are crisp glassy spheres; far ones (sharp~0) are small, soft, low-contrast
			# blooms.
			var sharp: float = float(b.depth)
			var soft := 1.0 - sharp
			if r < 1.6:
				Layer.puff(ci, c, maxf(2.0, r * (2.2 + 2.0 * soft)), Color(0.85, 0.93, 1.0, 0.14 * a))   # distant blurred fleck
				continue
			# A glassy, transparent sphere. Its rest shape is a circle; the only deformation is a gentle vertical stretch that
			# pulses up from the circle and relaxes back.
			var wf: float = t * float(b.squash_rate) + float(b.phase)
			var st: float = float(b.squash_amp) * 0.5 * (1.0 - cos(wf))   # 0 = circle .. squash_amp = tallest
			var rx: float = r * (1.0 - 0.5 * st)                          # narrows a touch as it heightens (area ~kept)
			var ry: float = r * (1.0 + st)
			var ring := Layer.ellipse(c, rx, ry, 26)
			# Refraction halo: wider and filling in for far (out of focus) bubbles.
			Layer.puff(ci, c, r * (1.6 + 1.9 * soft), Color(tint.r, tint.g, tint.b, 0.07 * a * (0.5 + 0.7 * sharp)))
			ci.draw_colored_polygon(ring, Color(tint.r * 0.7, tint.g * 0.85, 1.0, 0.045 * a * (0.6 + 0.5 * sharp)))
			# Rim: crisp thin+bright when near, soft thick+faint when far.
			var rim := PackedVector2Array(ring)
			rim.append(ring[0])
			ci.draw_polyline(rim, Color(0.80, 0.90, 1.0, 0.30 * a * (0.3 + 0.7 * sharp)), maxf(1.0, r * (0.05 + 0.18 * soft)),
				true)
			# Lit crescent + sharp specular only really register on the nearer, crisper bubbles.
			if sharp > 0.28:
				var cr0: float = PI * 1.12 + 0.08 * sin(wf * 0.7)
				ci.draw_arc(c, maxf(rx, ry) * 0.94, cr0, cr0 + 0.5, 12, Color(0.97, 0.99, 1.0, 0.48 * a * sharp),
					maxf(1.1, r * 0.09), true)
			# Specular catch-light: a tight bright dot up near, a wide soft glow when far.
			var hp: Vector2 = c + Vector2(-0.34 + 0.09 * sin(wf * 0.9 + float(b.hl_phase)),
				-0.34 + 0.07 * cos(wf * 1.1 + float(b.hl_phase))) * r
			Layer.puff(ci, hp, r * (0.45 + 0.7 * soft), Color(1, 1, 1, 0.5 * a * (0.4 + 0.6 * sharp)))
			var gp: Vector2 = c + Vector2(0.30 + 0.05 * sin(wf * 1.2), 0.32 + 0.05 * cos(wf)) * r
			Layer.puff(ci, gp, r * (0.32 + 0.3 * soft), Color(0.9, 0.96, 1.0, 0.26 * a * (0.4 + 0.6 * sharp)))
		# Pops: a faint, quick wisp fading out (a skin breaking, not an explosion), close to the bubble's own size and barely
		# expanding.
		for p: Variant in _pops:
			var k: float = float(p.age) / 0.22
			Layer.puff(ci, Vector2(p.x, p.y) * u, float(p.size) * u * (0.9 + 0.4 * k),
				Color(0.85, 0.93, 1.0, (1.0 - k) * 0.09))


# ---------------------------------------------------------------------------------
# Embers - sparks on the wind, twinkling and flaring async: a beat lights only the subset above its own threshold. They rise on a
# current strewn over the frame, or are set in a form and moved about their places by forces ([Primitives]).
# ---------------------------------------------------------------------------------
class Embers:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Sparks", "type": "particles", "default": 110,
			"blurb": "How many sparks drift in the frame."},
		"size": {"label": "Spark size", "type": "list", "default": [0.004, 0.011],
			"blurb": "The smallest and the largest spark, as shares of the frame's shorter side."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.06,
			"blurb": "Base color of the sparks, 0 to 1 around the wheel (0.06 is orange); each shifts between -0.03 and +0.06."},
		"mood": {"label": "Mood", "type": "data", "default": null,
			"blurb": "The scene's mood (a Scheme), which gives each spark its hue in place of the one told."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.6,
			"blurb": "Color saturation of the sparks."},
		"speed": {"label": "Flow speed", "type": "number", "min": 0.0, "max": 1.0, "default": 0.05,
			"blurb": "How fast the curl-noise current carries the sparks."},
		"jitter": {"label": "Wander", "type": "number", "min": 0.0, "max": 1.0, "default": 0.12,
			"blurb": "Strength of the random wander added to each spark."},
		"lift": {"label": "Lift", "type": "signed", "default": -0.05,
			"blurb": "Steady vertical drift in the frame's shorter side per second; negative rises, and a spark leaving the top returns at the bottom."},
		"form": {"label": "Form", "type": "text", "default": "",
			"blurb": "The shape the sparks are set in: cloud, plume (dense at its foot, fanning as it rises) or ring; empty, they are strewn over the frame."},
		"spread": {"label": "Spread", "type": "fraction", "default": 0.3,
			"blurb": "How far from the middle the form reaches."},
		"ring_width": {"label": "Ring width", "type": "fraction", "default": 0.08,
			"blurb": "How thick a ring is, as a share of its radius."},
		"plume_width": {"label": "Plume width", "type": "fraction", "default": 0.1,
			"blurb": "How wide a plume is at its foot."},
		"forces": {"label": "Forces", "type": "map", "default": {},
			"blurb": "What moves each spark about the place it was set, by name, each with its settings: wind, spring, drag and the other forces of Primitives. Empty, the current carries them off."},
		"fling": {"label": "Fling", "type": "number", "min": 0.0, "max": 4.0, "default": 0.0,
			"blurb": "How hard a beat throws the sparks whose part of the spectrum is loud enough, where forces move them."},
		"heard": {"label": "Heard apart", "type": "toggle", "default": false,
			"blurb": "Whether each spark hears a part of the spectrum of its own and is as solid as that is loud."},
		"swell": {"label": "Swell", "type": "fraction", "default": 0.0,
			"blurb": "How much of its size a spark gains and loses as it twinkles."},
	}

	## The music's key as Vector2(hue, how tonal), which the sparks lean toward: a declaration's `live`.
	var tonal := Vector2.ZERO

	var _at := PackedVector2Array()
	var _size := PackedFloat64Array()
	var _hue := PackedFloat64Array()
	var _phase := PackedFloat64Array()
	var _rate := PackedFloat64Array()
	var _thresh := PackedFloat64Array()       # how hard a beat has to land for it to flare
	var _flare := PackedFloat64Array()
	var _glow := PackedFloat64Array()
	var _flow: FlowField                      # the current; null where forces move them
	var _held: ParticleSystem                 # the sparks as the forces move them; null on the current
	var _mobile := PackedFloat64Array()       # how easily one is moved, the part of the spectrum it hears, how loud that is, and
	var _band := PackedFloat64Array()         # how hard a beat has to land to throw it
	var _loud := PackedFloat64Array()
	var _launch := PackedFloat64Array()
	var _beat_was := 0.0

	var _told_speed: float = 0.0   # told at its making ([method _settle]): what a frame reads
	var _told_jitter: float = 0.0
	var _told_lift: float = 0.0
	var _told_sat: float = 0.6
	var _told_fling: float = 0.0
	var _told_heard: bool = false
	var _told_swell: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		var state := seed_rng.state
		super(seed_rng, c)
		_settle()
		var forces: Dictionary = cfg.get("forces", {})
		if forces.is_empty():
			_flow = FlowField.new(seed_rng.randi(), 2.0, 0.07)
		else:
			# Sparks that forces move draw nothing but themselves, and twinkle from the start.
			seed_rng.state = state
			t = 0.0
			_held = ParticleSystem.new()
		var own := _held != null or _told_heard
		var n := int(num("count", 110))
		var base_h := num("hue", 0.06)
		var mood := cfg.get("mood", null) as Scheme
		var form := txt("form", "")
		if not form in ["", "cloud", "plume", "ring"]:
			push_error("ghost: embers - no form named '%s' (cloud, plume, ring)" % form)
		var sizes: Array = cfg.get("size", [0.004, 0.011])
		for i in n:
			var home := _place(seed_rng, form)
			_at.append(home)
			_size.append(seed_rng.randf_range(float(sizes[0]), float(sizes[1])))
			_hue.append(mood.vary(seed_rng) if mood != null else fposmod(base_h + seed_rng.randf_range(-0.03, 0.06), 1.0))
			var noise := Vector2.ZERO
			if own:
				noise = Vector2(seed_rng.randf_range(-1.0, 1.0), seed_rng.randf_range(-1.0, 1.0))
			_phase.append(seed_rng.randf() * TAU)
			_rate.append(seed_rng.randf_range(0.8, 2.4))
			if own:
				_mobile.append(seed_rng.randf_range(0.45, 1.7))
				_band.append(seed_rng.randf())
				_launch.append(seed_rng.randf_range(0.7, 1.5))
			_thresh.append(0.18 + 0.5 * (absf(noise.y) if own else seed_rng.randf()))
			if _held != null:
				var p := Particle.new()
				p.home = home
				p.noise = noise
				p.data = {"mobility": _mobile[i]}
				_held.add(p)
		_loud.resize(_band.size())
		_flare.resize(n)
		_glow.resize(n)
		for key: String in forces:
			if Primitives.REGISTRY.has(key):
				_held.add_force(key, forces[key])
			else:
				push_error("ghost: embers - no force named '%s' (%s)" % [key, ", ".join(Primitives.REGISTRY.keys())])

	## More settings, after its making: what the sparks were drawn from stays.
	func tell(more: Dictionary) -> void:
		cfg.merge(more, true)
		_settle()

	func _settle() -> void:
		_told_speed = num("speed", 0.05)
		_told_jitter = num("jitter", 0.12)
		_told_lift = num("lift", -0.05)
		_told_sat = num("sat", 0.6)
		_told_fling = num("fling", 0.0)
		_told_heard = flag("heard", false)
		_told_swell = num("swell", 0.0)

	## Where one is set, in [param form].
	func _place(dice: RandomNumberGenerator, form: String) -> Vector2:
		if form.is_empty():
			return Vector2(dice.randf_range(-0.7, 0.7), dice.randf_range(-0.4, 0.6))
		var spread := num("spread", 0.3)
		var a := dice.randf() * TAU
		var way := Vector2(cos(a), sin(a))
		match form:
			"plume":
				var y: float = 0.45 - 0.95 * pow(dice.randf(), 2.0)
				return Vector2(dice.randf_range(-1.0, 1.0) * (num("plume_width", 0.1) + 0.55 * spread * (0.45 - y)), y)
			"ring":
				return way * (spread * (1.0 + dice.randf_range(-1.0, 1.0) * num("ring_width", 0.08)))
		return way * sqrt(dice.randf()) * dice.randf_range(spread * 0.6, spread)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		var listen := 1.0 - exp(-6.0 * dt)
		for i in _loud.size():
			_loud[i] = lerpf(_loud[i], f.sample(_band[i]), listen)
		if _held != null:
			if _told_fling > 0.0 and f.beat > 0.55 and _beat_was <= 0.55:
				_throw(f)
			_held.step(f, dt)
			for i in _at.size():
				_at[i] = _held.particles[i].pos()
		else:
			_carry(dt)
		_beat_was = f.beat
		var beat_drive := f.beat + 0.4 * f.energy
		for i in _at.size():
			var flare := Nonlinear.apply("spike", clampf(beat_drive - _thresh[i], 0.0, 1.0), 3.0)
			_flare[i] = flare
			_glow[i] = clampf(0.28 + 0.34 * _twinkle(i) + 0.75 * flare, 0.05, 1.0)

	func _twinkle(i: int) -> float:
		return 0.5 + 0.5 * sin(t * _rate[i] + _phase[i])

	## The sparks on the current, coming round past the frame's edge.
	func _carry(dt: float) -> void:
		_flow.advance(dt)
		for i in _at.size():
			var at := _at[i]
			var jit := Vector2(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)) * _told_jitter * dt
			at += _flow.at(at) * _told_speed * dt + jit + Vector2(0.0, _told_lift * dt)
			at.x = wrapf(at.x, -half.x - 0.05, half.x + 0.05)
			if at.y < -half.y - 0.05:
				at.y = half.y + 0.05
			_at[i] = at

	## A beat throws outward, in a swirl, those whose part of the spectrum is loud enough; a spring reels them in again.
	func _throw(f: AudioFeatures) -> void:
		for i in _at.size():
			var excess := (f.beat + 0.6 * f.energy) * (0.35 + _loud[i]) - _launch[i]
			if excess <= 0.0:
				continue
			var p := _held.particles[i]
			var mag := (1.2 + 6.0 * Nonlinear.apply("spike", clampf(excess, 0.0, 1.0), 2.0)) * _mobile[i] * _told_fling
			var dir := p.pos()
			if dir.length() < 0.05:
				dir = p.noise
			dir = dir.normalized()
			p.vel += (dir + Vector2(-dir.y, dir.x) * 0.45) * mag

	func draw(ci: CanvasItem, u: float) -> void:
		for i in _at.size():
			var c := _at[i] * u
			var v := _glow[i]
			var lean := tonal.x - _hue[i]
			var col := Color.from_hsv(fposmod(_hue[i] + (lean - roundf(lean)) * 0.4 * tonal.y, 1.0), _told_sat, v)
			var r := _size[i] * u * (1.0 + _told_swell * (_twinkle(i) - 0.5))
			if _told_heard:
				var flare := _flare[i]
				ci.draw_circle(c, r * (2.0 + 2.0 * flare),
					Color(col.r, col.g, col.b, (0.08 + 0.18 * flare) * (0.4 + 0.6 * _loud[i])))
				ci.draw_circle(c, r, Color(col.r, col.g, col.b, clampf(0.10 + 0.85 * _loud[i] + 0.45 * flare, 0.04, 1.0)))
			else:
				ci.draw_circle(c, r * (2.0 + 2.0 * v), Color(col.r, col.g, col.b, 0.10 + 0.18 * v))
				ci.draw_circle(c, r, col)


# ---------------------------------------------------------------------------------
# Cosmos - large, distant background bodies that give a star field depth: a shaded planet (a lit crescent over a dark globe,
# sometimes ringed), a soft colored nebula cloud, or a slowly turning spiral galaxy. Few, dim, drawn behind the stars (z = back);
# seeded.
# ---------------------------------------------------------------------------------
class Cosmos:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Bodies", "type": "count", "default": 1,
			"blurb": "How many distant bodies hang in the background, each a nebula or a spiral galaxy by a coin flip."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
			"blurb": "Base color of the bodies, 0 to 1 around the wheel; each strays up to 0.25 either way."},
	}

	var _bodies: Array = []

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		var n := int(num("count", 1))
		for i in n:
			var kind: String = "nebula" if seed_rng.randf() < 0.5 else "galaxy"   # planet is its own 3D layer now
			var blobs := []
			for k in 6:
				blobs.append(Vector2(seed_rng.randf_range(-1.0, 1.0), seed_rng.randf_range(-1.0, 1.0))
					* seed_rng.randf_range(0.2, 0.7))
			_bodies.append({
				"kind": kind,
				"pos": Vector2(seed_rng.randf_range(-0.85, 0.85), seed_rng.randf_range(-0.6, 0.6)),
				"size": seed_rng.randf_range(0.10, 0.24) * (1.0 if kind == "planet" else 1.4),
				"depth": seed_rng.randf_range(0.18, 0.7),      # far/dim .. nearer/brighter
				"hue": fposmod(num("hue", 0.6) + seed_rng.randf_range(-0.25, 0.25), 1.0),
				"light": seed_rng.randf() * TAU,               # planet sun direction
				"spin": seed_rng.randf_range(-0.04, 0.04),     # galaxy turn
				"arms": seed_rng.randi_range(2, 4),
				"wind": seed_rng.randf_range(3.5, 6.5),        # galaxy arm winding
				"phase": seed_rng.randf() * TAU,
				"ring": seed_rng.randf() < 0.4,
				"blobs": blobs,
			})

	func draw(ci: CanvasItem, u: float) -> void:
		for b: Variant in _bodies:
			var c: Vector2 = (b.pos as Vector2) * half * u
			match String(b.kind):
				"planet": _planet(ci, u, c, b)
				"nebula": _nebula(ci, u, c, b)
				_: _galaxy(ci, u, c, b)

	# A dark globe with a soft lit crescent toward the sun direction, sometimes ringed.
	func _planet(ci: CanvasItem, u: float, c: Vector2, b: Dictionary) -> void:
		var r: float = float(b.size) * u
		var dep: float = float(b.depth)
		var hue: float = float(b.hue)
		var ld := Vector2(cos(float(b.light)), sin(float(b.light)))
		ci.draw_circle(c, r, Color.from_hsv(hue, 0.5, 0.10 * dep))           # the shadowed globe
		for k in 6:                                                          # lit side: a soft terminator
			var f := float(k) / 5.0
			ci.draw_circle(c + ld * r * 0.55 * f, r * (1.0 - 0.55 * f),
				Color.from_hsv(hue, lerpf(0.5, 0.25, f), lerpf(0.12, 0.7, f) * dep))
		if bool(b.ring):
			var pts := Layer.ellipse(c, r * 1.7, r * 0.5, 30)
			pts.append(pts[0])
			ci.draw_polyline(pts, Color.from_hsv(hue, 0.3, 0.55 * dep, 0.5), maxf(1.0, r * 0.03), true)

	# A soft colored cloud from a few overlapping faint blobs, drifting slowly.
	func _nebula(ci: CanvasItem, u: float, c: Vector2, b: Dictionary) -> void:
		var r: float = float(b.size) * u
		var hue: float = float(b.hue)
		var dep: float = float(b.depth)
		var drift := Vector2(sin(t * 0.05 + float(b.phase)), cos(t * 0.04)) * r * 0.1
		for off: Vector2 in b.blobs:
			var col := Color.from_hsv(fposmod(hue + off.x * 0.05, 1.0), 0.55, 0.6 * dep, 0.06 * dep)
			Layer.soft_blob(ci, c + off * r + drift, r * (0.9 + 0.5 * off.length()), col, 8)

	# A glowing core with a few logarithmic arms of fading dots, turning slowly.
	func _galaxy(ci: CanvasItem, u: float, c: Vector2, b: Dictionary) -> void:
		var r: float = float(b.size) * u
		var hue: float = float(b.hue)
		var dep: float = float(b.depth)
		var rot := t * float(b.spin) + float(b.phase)
		var arms := int(b.arms)
		var wind: float = float(b.wind)
		var arm_h := fposmod(hue * 0.2 + 0.58, 1.0)            # arms cool blue-white (mostly), lightly tinted
		# Spiral arms first (under the core): bands of soft stars and dust jittered off the spiral line, brightening toward the
		# center.
		for arm in arms:
			var a0 := TAU * float(arm) / float(arms) + rot
			for k in 80:
				var f := float(k) / 79.0
				var ang := a0 + f * wind
				var on := Vector2(cos(ang), sin(ang))
				var perp := Vector2(-on.y, on.x)
				var jit := perp * sin(float(k) * 12.9898 + float(arm) * 7.5) * r * 0.07 * (1.0 - 0.5 * f)
				var p := c + on * (r * f) + jit
				var bv := 0.45 + 0.55 * absf(sin(float(k) * 4.73 + float(arm) * 2.1))   # star/gap variation
				var v := bv * (1.0 - 0.55 * f) * dep
				var ph := fposmod(arm_h + 0.10 * sin(float(k) * 0.7), 1.0)              # cool, the odd warm knot
				Layer.puff(ci, p, maxf(1.0, r * 0.05 * bv * (1.0 - 0.4 * f)),
					Color.from_hsv(ph, 0.45, v, 0.5 * bv))
		# Core last, on top: a warm, bright bulge.
		Layer.puff(ci, c, r * 0.55, Color.from_hsv(fposmod(hue * 0.2 + 0.09, 1.0), 0.45, 0.9 * dep, 0.30))
		Layer.puff(ci, c, r * 0.24, Color.from_hsv(0.11, 0.30, dep, 0.6))


# ---------------------------------------------------------------------------------
# Clouds - soft cloud masses drifting horizontally across the sky, wrapping at the edges. Each is a clump of overlapping soft
# puffs; the wind picks up with energy.
# ---------------------------------------------------------------------------------
class Clouds:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Clouds", "type": "count", "default": 5,
			"blurb": "How many cloud masses drift across the sky, wrapping round at the edges."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
			"blurb": "Tint of the clouds, 0 to 1 around the wheel."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.12,
			"blurb": "Color saturation of the clouds; near 0 they are gray-white."},
		"val": {"label": "Brightness", "type": "fraction", "default": 0.62,
			"blurb": "Brightness of the nearest clouds; farther ones are dimmer."},
		"alpha": {"label": "Opacity", "type": "fraction", "default": 0.07,
			"blurb": "Opacity of each puff in the nearest clouds; farther ones are fainter."},
	}

	var _clouds: Array = []

	var _told_hue: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_sat: float = 0.0
	var _told_val: float = 0.0
	var _told_alpha: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_hue = num("hue", 0.6)
		_told_sat = num("sat", 0.12)
		_told_val = num("val", 0.62)
		_told_alpha = num("alpha", 0.07)
		for i in int(num("count", 5)):
			var puffs := []
			for k in seed_rng.randi_range(4, 7):
				puffs.append({"off": Vector2(seed_rng.randf_range(-1.0, 1.0),
					seed_rng.randf_range(-0.45, 0.45)), "r": seed_rng.randf_range(0.5, 1.0)})
			_clouds.append({
				"pos": Vector2(seed_rng.randf_range(-1.15, 1.15), seed_rng.randf_range(-0.6, 0.25)),
				"size": seed_rng.randf_range(0.18, 0.40),
				"depth": seed_rng.randf_range(0.3, 1.0),
				"speed": seed_rng.randf_range(0.012, 0.05) * (1.0 if seed_rng.randf() < 0.5 else -1.0),
				"puffs": puffs,
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		var wind := 0.6 + 0.9 * f.energy
		for cl: Variant in _clouds:
			cl.pos.x += float(cl.speed) * dt * wind
			if cl.pos.x > 1.35:
				cl.pos.x = -1.35
			elif cl.pos.x < -1.35:
				cl.pos.x = 1.35

	func draw(ci: CanvasItem, u: float) -> void:
		var hue := _told_hue
		var sat := _told_sat
		var val := _told_val
		var alpha := _told_alpha
		for cl: Variant in _clouds:
			var c: Vector2 = Vector2(cl.pos.x * half.x, cl.pos.y * half.y) * u
			var base: float = float(cl.size) * u
			var dep: float = cl.depth
			var col := Color.from_hsv(hue, sat, val * (0.4 + 0.6 * dep), alpha * dep)
			for pf: Variant in cl.puffs:
				Layer.soft_blob(ci, c + Vector2(pf.off) * base, base * float(pf.r), col, 8)


# ---------------------------------------------------------------------------------
# Fire - a living flame. The body is one shared GPU temperature field (see shaders/flame.gdshader) on a quad child
# item: heat sources along the bed, each fed by its own harmonic band, raise columns that rising domain-warped noise
# carves into licks. On top, CPU sparks ride a curl-noise wind out of the hottest regions and crackle up on beats. A
# quiet passage sits as a seam of embers, a swell sends columns up the frame, and where it roars is the spectrum
# (bass at the center, treble at the rim).
# ---------------------------------------------------------------------------------
class Fire:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"spread": {"label": "Spread", "type": "times", "default": 1.0,
			"blurb": "How wide the bed of flames reaches: 1 spans 0.82 of the half-width each side of center."},
		"count": {"label": "Sparks", "type": "particles", "default": 90,
			"blurb": "How many sparks can be alive at once; they are born from the heat, so a quiet passage has few."},
	}

	const SHADER := preload("res://shaders/flame.gdshader")
	var _quad: FieldQuad = null      # the shader quad (a child canvas item: materials
	var _mat := ShaderMaterial.new() # apply per-item, so the field needs its own)
	var _srcs: Array = []            # bed heat sources: {x, w, band, gam, atk, rel, heat}
	var _sparks: Array = []
	var _flow: Flow2D
	var _burst := 0.0                # beat/flux surge: taller, wilder, brighter
	var _wind := 0.0
	var _gust := 0.0                 # flux-kicked gust envelope (signed)
	var _gust_dir := 1.0
	var _energy := 0.0               # fast-attack / slow-release loudness register
	var _sig := 0.0                  # decaying peak of live energy: gates the idle burn
	var _last_beat := 0.0            # onset edge detector for the per-source kicks

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_flow = FlowField.new(seed_rng.randi(), 3.2, 0.5)
		# The bed sources: spread across the width with jitter, each listening to the band its position maps to (bass at the
		# center, treble at the rim).
		var nsrc := seed_rng.randi_range(5, 7)
		var span := 0.82 * num("spread", 1.0)
		var band_gamma := seed_rng.randf_range(0.80, 1.30)
		for i in nsrc:
			var x0 := lerpf(-span, span, (float(i) + 0.5) / float(nsrc))
			var x := x0 + seed_rng.randf_range(-0.07, 0.07)
			# Band cap at 0.8: the outermost sources listen high in the spectrum but not at its dead top, where most music has
			# nothing.
			_srcs.append({
				"x": x, "w": seed_rng.randf_range(0.13, 0.24),
				"band": clampf(pow(absf(x) / maxf(span, 0.01), band_gamma) * 0.8, 0.0, 1.0),
				"gam": seed_rng.randf_range(1.5, 2.1),    # per-source loudness expander
				"atk": seed_rng.randf_range(6.0, 11.0),   # heat rises fast...
				"rel": seed_rng.randf_range(0.9, 1.6),    # ...and cools slow
				"heat": 0.0, "kick": 0.0,
			})
		# The field's character, sampled per instance: how fine the turbulence, how hard
		# the warp shreds, how tall the columns, how bright the whole.
		_mat.shader = SHADER
		_mat.set_shader_parameter("u_scale", seed_rng.randf_range(0.85, 1.35))
		_mat.set_shader_parameter("u_turb", seed_rng.randf_range(0.60, 1.00))
		_mat.set_shader_parameter("u_lift", seed_rng.randf_range(0.90, 1.15))
		_mat.set_shader_parameter("u_gain", seed_rng.randf_range(0.90, 1.15))
		_mat.set_shader_parameter("u_seed",
			Vector2(seed_rng.randf_range(0.0, 97.0), seed_rng.randf_range(0.0, 97.0)))
		# The spark pool starts dead: sparks are born from heat.
		for i in int(num("count", 90)):
			_sparks.append({"life": 0.0})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		# The idle burn: with no audio (or long true silence) a gentle synthetic pulse keeps a modest fire breathing, gated on
		# a decaying peak of live energy so any actual music switches the fire onto the harmonics.
		_sig = maxf(_sig * exp(-0.25 * dt), f.energy)
		var idle := clampf(1.0 - _sig * 7.0, 0.0, 1.0)
		# The emotional register: loudness attacks fast and releases slow, so the fire leaps with a swell and settles after it.
		var e_in := maxf(f.energy, idle * (0.34 + 0.16 * sin(t * 0.23)))
		var ke := 1.0 - exp((-3.0 if e_in > _energy else -0.55) * dt)
		_energy = lerpf(_energy, e_in, ke)
		# Per-source heat from that source's OWN band, expanded nonlinearly so quiet
		# stays embers and power roars; same fast-attack / slow-release shape.
		for s: Variant in _srcs:
			var raw := clampf(f.sample(float(s.band)) * 1.30, 0.0, 1.0)
			raw = maxf(raw, idle * (0.40 + 0.30 * sin(t * 0.45 + float(s.band) * 6.0 + float(s.x) * 3.0)))
			var target := pow(raw, float(s.gam)) * (0.55 + 0.75 * _energy)
			var k := 1.0 - exp((-float(s.atk) if target > float(s.heat) else -float(s.rel)) * dt)
			s.heat = maxf(lerpf(float(s.heat), target, k), 0.025)
		# The burst is the transient (beats + arriving spectral content); sustained loudness lives in the source heats.
		_burst = maxf(_burst * exp(-2.4 * dt), clampf(0.8 * f.beat + 1.6 * f.flux, 0.0, 1.0))
		# A beat onset kicks one region: the hottest source flares alone and decays.
		if f.beat > _last_beat + 0.30:
			var hot: Dictionary = _srcs[0]
			for s: Variant in _srcs:
				s = s as Dictionary
				if float(s.heat) > float(hot.heat):
					hot = s
			hot.kick = 1.0
		_last_beat = f.beat
		for s: Variant in _srcs:
			s.kick = float(s.kick) * exp(-2.8 * dt)
		# Wind: a slow wander plus flux-kicked gusts in a randomly chosen direction.
		if f.flux * 2.0 > _gust and rng.randf() < 0.5 * dt * 60.0 * f.flux:
			_gust_dir = -1.0 if rng.randf() < 0.5 else 1.0
		_gust = maxf(_gust * exp(-1.1 * dt), clampf(f.flux * 2.2, 0.0, 0.8))
		_wind = clampf(0.22 * (sin(t * 0.16) * 0.6 + sin(t * 0.37 + 2.1) * 0.4)
			+ _gust * _gust_dir * 0.45, -0.65, 0.65)
		_flow.advance(dt * (0.6 + 2.4 * f.energy))     # the swirl quickens with the music
		_push_uniforms()
		_advance_sparks(f, dt)

	func _push_uniforms() -> void:
		var xs := PackedFloat32Array()
		var hs := PackedFloat32Array()
		var ws := PackedFloat32Array()
		for s: Variant in _srcs:
			xs.append(float(s.x) * half.x)     # unit fractions, matched to the quad
			hs.append(_hval(s))
			ws.append(float(s.w))
		while xs.size() < 8:                   # a uniform array only takes its FULL
			xs.append(0.0)                     # declared length - short sets are
			hs.append(0.0)                     # silently dropped
			ws.append(1.0)
		_mat.set_shader_parameter("u_n", _srcs.size())
		_mat.set_shader_parameter("u_x", xs)
		_mat.set_shader_parameter("u_heat", hs)
		_mat.set_shader_parameter("u_w", ws)
		_mat.set_shader_parameter("u_time", t)
		# The quad reaches well past the frame top so a roaring column's tip dissolves in noise instead of clipping on the quad
		# edge.
		_mat.set_shader_parameter("u_half", Vector2(half.x, half.y * 1.8))
		_mat.set_shader_parameter("u_base", half.y * 0.96)
		_mat.set_shader_parameter("u_burst", _burst)
		_mat.set_shader_parameter("u_wind", _wind)

	# A source's EFFECTIVE heat: its band-driven level, flared by its beat kick.
	func _hval(s: Dictionary) -> float:
		return float(s.heat) * (1.0 + 0.9 * float(s.kick))

	# A dead spark's chance to be born scales with the total heat (and leaps on a burst); its birthplace is a heat-weighted pick
	# of the sources.
	func _advance_sparks(f: AudioFeatures, dt: float) -> void:
		var total := 0.0
		for s: Variant in _srcs:
			total += _hval(s)
		var born := clampf((0.35 + 2.6 * _burst) * total * dt, 0.0, 0.9)
		for sp: Variant in _sparks:
			if float(sp.life) <= 0.0:
				if rng.randf() < born:
					_ignite(sp)
				continue
			sp.life -= dt
			var p: Vector2 = sp.pos
			var v: Vector2 = sp.vel
			var age := 1.0 - clampf(float(sp.life) / float(sp.span), 0.0, 1.0)
			var curl := _flow.at(p * 1.6) * (0.10 + 0.22 * _energy)
			# Buoyancy dies as the spark cools, so embers arc over and begin to sink.
			var buoy := (0.55 + 0.5 * _energy) * (1.0 - age * 1.25)
			v.x += (curl.x * 0.8 + _wind * 0.30 - v.x * 1.1) * dt * 3.0
			v.y += (curl.y * 0.5 - buoy - v.y * 0.5) * dt * 3.0
			sp.pos = p + v * dt
			sp.vel = v
			if float(sp.pos.y) < -half.y * 1.05:
				sp.life = 0.0

	func _ignite(sp: Dictionary) -> void:
		var pick := rng.randf() * maxf(0.001, _weight_total())
		var src: Dictionary = _srcs[0]
		for s: Variant in _srcs:
			pick -= pow(_hval(s), 1.5)
			if pick <= 0.0:
				src = s
				break
		var hx := float(src.x) * half.x + rng.randf_range(-0.7, 0.7) * float(src.w)
		sp.pos = Vector2(hx, half.y * 0.96 - rng.randf_range(0.0, 0.03))
		sp.vel = Vector2(_wind * 0.2 + rng.randf_range(-0.08, 0.08),
			-rng.randf_range(0.35, 0.85) * (0.5 + _hval(src)) * (1.0 + 0.8 * _burst))
		sp.span = rng.randf_range(0.5, 1.4)
		sp.life = sp.span
		sp.size = rng.randf_range(0.0018, 0.0042)
		sp.flicker = rng.randf_range(7.0, 18.0)
		sp.phase = rng.randf() * TAU
		sp.hot = rng.randf()

	func _weight_total() -> float:
		var w := 0.0
		for s: Variant in _srcs:
			w += pow(_hval(s), 1.5)
		return w

	func draw(ci: CanvasItem, u: float) -> void:
		if _quad == null:
			_quad = FieldQuad.new()
			_quad.material = _mat
			# Deferred: layers draw inside the scene's _draw, no tree changes mid-pass.
			ci.call_deferred("add_child", _quad)
		_quad.px_half = Vector2(half.x, half.y * 1.8) * u   # matches u_half above
		_quad.queue_redraw()
		for sp: Variant in _sparks:
			if float(sp.life) <= 0.0:
				continue
			var lf := clampf(float(sp.life) / float(sp.span), 0.0, 1.0)
			var flick := 0.65 + 0.35 * sin(t * float(sp.flicker) + float(sp.phase))
			var c: Vector2 = sp.pos * u
			var v: Vector2 = sp.vel
			# A short streak along the velocity with a hot head: white-yellow young,
			# cooling through orange to a dying red.
			var hue := lerpf(0.115, 0.015, pow(1.0 - lf, 1.4))
			var sat := lerpf(0.55, 1.0, 1.0 - lf)
			var val := clampf((0.55 + 0.5 * lf) * flick, 0.0, 1.0)
			var a := clampf(lf * 1.6, 0.0, 1.0) * (0.55 + 0.35 * flick)
			var col := Color.from_hsv(hue, sat, val, a)
			var w: float = maxf(float(sp.size) * u * (0.8 + 0.6 * lf), 1.0)
			ci.draw_line(c - v * u * 0.055, c, col, w)
			Layer.puff(ci, c, w * 3.0, Color(col.r, col.g, col.b, a * 0.30))


# A shader field's canvas item, shared by every layer whose body is a full-frame fragment program ([Fire], [Vapor]): a
# canvas material applies to a whole item, so a GPU field needs a child item of its own. It re-applies the scene's
# view matrix in its own draw, so the field and the layer's CPU parts (fire's sparks) share one camera. It renders in
# front of the parent (behind-parent would bury it under the scene's opaque bed layer), and because these fields are
# additive light it never occludes what the scene drew.
class FieldQuad:
	extends Node2D
	var px_half := Vector2(480.0, 300.0)   # half-extents in PIXELS (set by the layer)

	func _draw() -> void:
		var sc := get_parent() as GhostScene
		if sc == null or not ("view" in sc):
			return
		draw_set_transform_matrix(sc.view.matrix(sc.size))
		draw_texture_rect(Layer.white_texture(),
			Rect2(-px_half, px_half * 2.0), false)


# ---------------------------------------------------------------------------------
# Vapor - colored ink-in-water: heavy twisting masses with fibrous strands drawn out of them, lit from inside. The GPU
# field lives in shaders/vapor_field.gdshader (its header has the twist / fiber / hardness construction); this half
# is the simulation: where the masses are, what color each one is, and how loud it is right now.
#
# A plume is one mass: an elliptical gaussian that listens to its own harmonic band (fast attack, slow release,
# expanded through a per-plume gamma), drifts on a slow lissajous about its home, and carries its own hue. The field
# mixes their colors by contribution, so a violet mass and a teal one blend where they overlap and stay themselves
# where they do not; that is why plumes are separate objects instead of one density.
#
# The lamp is a real position in the same space, traveling on its own slow orbit; the shader taps the plume envelope
# toward it, which makes the masses read as volume.
#
# Tint it with hue / accent / sat / val, shape it with swirl / churn / crease / stretch / hard / thresh / haze /
# scale, and choose where the masses sit with `layout`. Additive, so it composes over anything without occluding it.
# ---------------------------------------------------------------------------------
class Vapor:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Masses", "type": "count", "min": 1, "max": 8, "default": 5,
			"blurb": "How many masses there are, 1 to 8; the first listens to the lowest band and is broadest, the last to the highest."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.72,
			"blurb": "The color the masses start from, 0 to 1 around the wheel; their hues walk toward the accent across the masses."},
		"accent": {"label": "Accent", "type": "fraction", "default": null,
			"blurb": "The hue the masses walk toward, and the color of their fringes. Unset, 0.42 of a turn round the wheel from the hue."},
		"spread": {"label": "Hue spread", "type": "fraction", "default": 0.1,
			"blurb": "How far each mass's hue may stray at random from its place between the hue and the accent."},
		"size": {"label": "Size", "type": "times", "default": 1.0,
			"blurb": "Scales the size of every mass; at 1 the low-band masses are broad and the high-band ones small."},
		"layout": {"label": "Layout", "type": "text", "default": "edges",
			"blurb": "Where the masses sit: edges (round the border, the middle left dark), sweep (one diagonal current), anything else scattered."},
		"counter": {"label": "Counter hue", "type": "fraction", "default": 0.0,
			"blurb": "The chance, 0 to 1, that a mass takes the hue opposite its own instead, for a two-sided frame."},
		"flow": {"label": "Flow", "type": "number", "min": 0.0, "max": 0.5, "default": null,
			"blurb": "How fast the threads stream through the masses in one steady direction; loud passages up to 1.25x. Unset, drawn between 0.012 and 0.032."},
		"swirl": {"label": "Swirl", "type": "number", "min": 0.0, "max": 3.0, "default": null,
			"blurb": "How hard the field twists, held constant whatever the music does. Unset, drawn between 0.45 and 0.80."},
		"churn": {"label": "Churn", "type": "number", "min": 0.0, "max": 4.0, "default": null,
			"blurb": "How fast the twisting turns over; loudness moves it between 0.8x and 1.2x. Unset, drawn between 0.75 and 1.35."},
		"scale": {"label": "Detail", "type": "times", "default": null,
			"blurb": "How fine the swirls and threads are: higher is finer. Unset, drawn between 0.8 and 1.25."},
		"stretch": {"label": "Stretch", "type": "times", "max": 8.0, "default": null,
			"blurb": "How drawn out the threads are along the flow: 1 is not at all. Unset, drawn between 1.3 and 3.0."},
		"crease": {"label": "Crease", "type": "number", "min": 0.25, "max": 6.0, "default": null,
			"blurb": "How sharp the ridges are: near 1 billowy, near 3 wiry filaments. Unset, drawn between 1.4 and 2.6."},
		"hard": {"label": "Hardness", "type": "fraction", "default": null,
			"blurb": "How cut a mass's edge is, 0 a soft haze and 1 a sharp front with a bright rim. Unset, drawn between 0.45 and 0.85."},
		"thresh": {"label": "Threshold", "type": "number", "min": 0.0, "max": 2.0, "default": null,
			"blurb": "The density a mass's edge sits at: higher shrinks the masses toward their cores. Unset, drawn between 0.42 and 0.60."},
		"haze": {"label": "Haze", "type": "fraction", "default": null,
			"blurb": "How much soft glow surrounds the masses past their edges. Unset, drawn between 0.10 and 0.22."},
		"shadow": {"label": "Shadow", "type": "number", "min": 0.0, "max": 8.0, "default": null,
			"blurb": "How dark a mass falls on the side away from the wandering lamp. Unset, drawn between 1.4 and 2.6."},
		"gain": {"label": "Overall glow", "type": "times", "default": null,
			"blurb": "Overall brightness of the field. Unset, drawn between 1.15 and 1.5."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.85,
			"blurb": "Color saturation of the masses, 0 to 1; the fringe color takes 0.9 of it."},
		"val": {"label": "Brightness", "type": "fraction", "default": 1.0,
			"blurb": "Brightness of each mass's color before the lighting, 0 to 1."},
	}

	const SHADER := preload("res://shaders/vapor_field.gdshader")
	var _quad: FieldQuad = null       # the shader quad (see FieldQuad)
	var _mat := ShaderMaterial.new()
	var _plumes: Array = []
	var _burst := 0.0                 # beat/flux surge: brighter, wilder, wider
	var _energy := 0.0                # fast-attack / slow-release loudness register
	var _sig := 0.0                   # decaying peak of live energy: gates the idle drift
	var _last_beat := 0.0
	var _spin := 0.0                  # the whole arrangement turning over (rad/s)
	var _swirl := 0.6                 # per-instance warp GAIN - constant, never audio-driven
	var _churn := 1.0                 # per-instance turn-over rate (a rate, integrated below)
	var _phase := 0.0                 # INTEGRATED field phase - what the shader's u_time is
	var _drift := Vector2.ZERO        # integrated travel of the format
	var _drift_dir := Vector2.RIGHT
	var _drift_speed := 0.02
	var _lamp := Vector2(-0.5, -0.3)  # the light, in unit fractions
	var _lamp_home := Vector2(-0.5, -0.3)
	var _lamp_orb := Vector2(0.35, 0.22)
	var _lamp_rate := Vector2(0.05, 0.037)
	var _lamp_ph := Vector2(0.0, 1.7)
	var _rim := 0.55                  # the fringe / shadow hue (the scheme's accent)

	## The tonal center as Vector2(hue, strength), set every frame by the scene (a declaration's `live`, the `key` signal of
	## [ShowValue]; a layer only sees AudioFeatures). Every plume's hue is pulled toward it by its strength. Left at zero it is
	## not used and the seeded hues stand.
	var tonal := Vector2.ZERO

	var _told_sat: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_val: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_sat = num("sat", 0.85)
		_told_val = num("val", 1.0)
		var n := clampi(int(num("count", 5)), 1, 8)
		var base_h := num("hue", 0.72)
		var accent_h := num("accent", fposmod(base_h + 0.42, 1.0))
		var spread := num("spread", 0.10)
		var size := num("size", 1.0)
		# The hue ladder: plume hues walk from the scheme's base to its accent across the frame (the arc Scheme.hue_at
		# describes, the short way round the wheel), so the frame is genuinely two-colored, blending only where masses overlap.
		var arc := fposmod(accent_h - base_h + 0.5, 1.0) - 0.5
		# The band ladder: plume 0 listens lowest and is the largest and slowest; the last listens high and is small and quick
		# (the same "bass is big" reading as the fire bed). Capped below the spectrum's dead top, as fire caps it.
		var band_gamma := seed_rng.randf_range(0.85, 1.35)
		var layout := txt("layout", "edges")
		var sweep := seed_rng.randf() * TAU
		for i in n:
			var f := (float(i) + 0.5) / float(n)
			var band := clampf(pow(f, band_gamma) * 0.82, 0.0, 1.0)
			var home: Vector2
			match layout:
				# Edges: the masses hug the borders and leave the middle dark, so what the scene puts at the focal point is framed
				# by vapor.
				"edges":
					var a := TAU * (float(i) + seed_rng.randf_range(-0.25, 0.25)) / float(n)
					var r := seed_rng.randf_range(0.78, 1.12)
					home = Vector2(cos(a) * r * 1.05, sin(a) * r * 0.78)
				# SWEEP - one diagonal current of vapor crossing the frame.
				"sweep":
					var s := lerpf(-1.05, 1.05, f) + seed_rng.randf_range(-0.1, 0.1)
					home = Vector2(cos(sweep), sin(sweep) * 0.7) * s \
						+ Vector2(-sin(sweep), cos(sweep) * 0.7) * seed_rng.randf_range(-0.3, 0.3)
				_:
					home = Vector2(seed_rng.randf_range(-0.95, 0.95),
						seed_rng.randf_range(-0.65, 0.65))
			# Radius falls with the band (bass masses are broad), and each plume is an ellipse at its own aspect (a circle reads
			# as a ball of gas).
			var r0 := lerpf(0.62, 0.26, band) * size * seed_rng.randf_range(0.82, 1.20)
			_plumes.append({
				"home": home, "pos": home,
				"rx": r0 * seed_rng.randf_range(0.7, 1.5),
				"ry": r0 * seed_rng.randf_range(0.6, 1.3),
				"band": band,
				"gam": seed_rng.randf_range(1.3, 2.0),           # loudness expander
				"atk": seed_rng.randf_range(0.45, 0.80),         # swells over a second or two...
				"rel": seed_rng.randf_range(0.20, 0.40),         # ...and sinks over three or four
				"amp": 0.0, "kick": 0.0,
				"hue": _plume_hue(seed_rng, base_h, arc, i, n, spread),
				# Its own slow travel: two decorrelated rates, so the arrangement never repeats a pose. Slow on purpose: vapor
				# this heavy moves like weather, and the fast motion is in the shader's warp.
				"orb": Vector2(seed_rng.randf_range(0.02, 0.09), seed_rng.randf_range(0.02, 0.08)),
				"orbr": Vector2(seed_rng.randf_range(0.05, 0.20), seed_rng.randf_range(0.04, 0.16)),
				"ph": Vector2(seed_rng.randf() * TAU, seed_rng.randf() * TAU),
				"breathe": seed_rng.randf_range(0.11, 0.34),     # the idle pulse
			})
		_spin = seed_rng.randf_range(-0.030, 0.030)
		# The forward motion: one steady direction, at a rate the music may only nudge. Seeded phase for the same reason Base
		# seeds its clock.
		_drift_dir = Vector2.from_angle(seed_rng.randf() * TAU)
		_drift_speed = num("flow", seed_rng.randf_range(0.012, 0.032))
		_phase = seed_rng.randf() * 600.0
		_swirl = num("swirl", seed_rng.randf_range(0.45, 0.80))
		_churn = num("churn", seed_rng.randf_range(0.75, 1.35))
		_rim = accent_h
		var la := seed_rng.randf() * TAU
		_lamp_home = Vector2(cos(la), sin(la) * 0.7) * seed_rng.randf_range(0.35, 0.8)
		_lamp_orb = Vector2(seed_rng.randf_range(0.15, 0.45), seed_rng.randf_range(0.10, 0.30))
		_lamp_rate = Vector2(seed_rng.randf_range(0.03, 0.10), seed_rng.randf_range(0.02, 0.08))
		_lamp_ph = Vector2(seed_rng.randf() * TAU, seed_rng.randf() * TAU)
		# The character of the field itself, sampled per instance (see the shader header).
		_mat.shader = SHADER
		_mat.set_shader_parameter("u_scale", num("scale", seed_rng.randf_range(0.8, 1.25)))
		_mat.set_shader_parameter("u_stretch", num("stretch", seed_rng.randf_range(1.3, 3.0)))
		_mat.set_shader_parameter("u_crease", num("crease", seed_rng.randf_range(1.4, 2.6)))
		_mat.set_shader_parameter("u_hard", num("hard", seed_rng.randf_range(0.45, 0.85)))
		_mat.set_shader_parameter("u_thresh", num("thresh", seed_rng.randf_range(0.42, 0.60)))
		_mat.set_shader_parameter("u_haze", num("haze", seed_rng.randf_range(0.10, 0.22)))
		_mat.set_shader_parameter("u_shadow", num("shadow", seed_rng.randf_range(1.4, 2.6)))
		_mat.set_shader_parameter("u_gain", num("gain", seed_rng.randf_range(1.15, 1.5)))
		_mat.set_shader_parameter("u_seed",
			Vector2(seed_rng.randf_range(0.0, 97.0), seed_rng.randf_range(0.0, 97.0)))

	# One plume's hue: its place on the base -> accent ladder, jittered, and for a `counter` share of them the opposing
	# hue instead (fposmod(h + 0.5), the complement idiom). A scheme's accent can sit a few hundredths from its base, and
	# a field of one hue is flat however well it moves.
	func _plume_hue(seed_rng: RandomNumberGenerator, base_h: float, arc: float,
			i: int, n: int, spread: float) -> float:
		var h := base_h + arc * (float(i) / float(maxi(1, n - 1))) \
			+ seed_rng.randf_range(-spread, spread)
		if seed_rng.randf() < num("counter", 0.0):
			h += 0.5
		return fposmod(h, 1.0)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		# The idle drift, on fire's gate: with no audio (or sustained true silence) a gentle synthetic pulse keeps the vapor
		# breathing; any real music switches it onto the harmonics.
		_sig = maxf(_sig * exp(-0.25 * dt), f.energy)
		var idle := clampf(1.0 - _sig * 7.0, 0.0, 1.0)
		var e_in := maxf(f.energy, idle * (0.30 + 0.14 * sin(t * 0.19)))
		# Slow on both edges: this register drives the brightness and the flow rate, which look wrong if they track the
		# waveform (a 3.0 attack is a third of a second, a flicker on music).
		_energy = Nonlinear.flare(_energy, e_in, dt, 1.1, 0.35)
		for pl: Variant in _plumes:
			var raw := clampf(f.sample(float(pl.band)) * 1.25, 0.0, 1.0)
			raw = maxf(raw, idle * (0.34 + 0.28 * sin(t * float(pl.breathe) + float(pl.ph.x))))
			# The mass is almost steady: a plume's amplitude is the mass at its center and the body exists where mass beats
			# u_thresh, so amplitude is the size of the mass. The band moves it by a fifth, over seconds (attack 0.45..0.8 is a
			# 1-2 s constant), so a swell reads as the vapor thickening, not pulsing; what the music does to the size it does to
			# the light.
			var target := (0.66 + 0.26 * pow(raw, float(pl.gam))) * (0.90 + 0.14 * _energy)
			pl.amp = maxf(Nonlinear.flare(float(pl.amp), target, dt,
				float(pl.atk), float(pl.rel)), 0.42)
			# The beat's answer decays as LIGHT (u_glow), not as size.
			pl.kick = float(pl.kick) * exp(-1.8 * dt)
			var orb: Vector2 = pl.orb
			var orbr: Vector2 = pl.orbr
			var ph: Vector2 = pl.ph
			var wander := Vector2(sin(t * orb.x + ph.x), sin(t * orb.y + ph.y)) * orbr
			pl.pos = (Vector2(pl.home) + wander).rotated(_spin * t)
		# The burst is the transient (beats and arriving spectral content); sustained loudness lives in the plume amplitudes.
		# Gentler and slower than fire's: it only lifts brightness, and a hard-edged brightness step on every beat is chaotic.
		_burst = maxf(_burst * exp(-1.3 * dt), clampf(0.45 * f.beat + 0.9 * f.flux, 0.0, 0.85))
		# An onset kicks one plume: the loudest flares alone and decays, so a hit belongs to a place in the vapor.
		if f.beat > _last_beat + 0.30:
			var hot: Dictionary = _plumes[0]
			for pl: Variant in _plumes:
				if float(pl.amp) > float(hot.amp):
					hot = pl
			hot.kick = 1.0
		_last_beat = f.beat
		_lamp = _lamp_home + Vector2(sin(t * _lamp_rate.x + _lamp_ph.x),
			sin(t * _lamp_rate.y + _lamp_ph.y)) * _lamp_orb
		# The motion, integrated: the music sets a rate and the phase/offset accumulate it, so every audio change is a change
		# of speed, never of position (scaling an absolute clock would teleport the field). Both rates stay inside a narrow
		# band: a 4x speed swing on a format this heavy reads as a jolt.
		var rate := _churn * (0.80 + 0.40 * _energy)
		_phase += dt * rate
		_drift += _drift_dir * _drift_speed * (0.75 + 0.50 * _energy) * dt
		_push_uniforms()

	func _push_uniforms() -> void:
		var xs := PackedFloat32Array()
		var ys := PackedFloat32Array()
		var amps := PackedFloat32Array()
		var rxs := PackedFloat32Array()
		var rys := PackedFloat32Array()
		var cols := PackedVector3Array()
		var glows := PackedFloat32Array()
		var sat: float = _told_sat
		var val: float = _told_val
		for pl: Variant in _plumes:
			var pos: Vector2 = pl.pos
			xs.append(pos.x * half.x)
			ys.append(pos.y * half.y)
			# Nothing geometric rides the beat: a kick that scaled amplitude or radii would inflate the mass.
			amps.append(float(pl.amp))
			rxs.append(maxf(0.02, float(pl.rx) * half.x))
			rys.append(maxf(0.02, float(pl.ry) * half.y))
			glows.append(float(pl.kick))
			# The plume's own hue, pulled toward the music's key by its strength, blended on the wheel (see GhostScene.blend_hue;
			# the shortest-arc form flips at the antipode).
			var hue := GhostScene.blend_hue(float(pl.hue), tonal.x, clampf(tonal.y, 0.0, 1.0) * 0.30)
			var c := Color.from_hsv(hue, clampf(sat, 0.0, 1.0), clampf(val, 0.0, 1.0))
			cols.append(Vector3(c.r, c.g, c.b))
		while xs.size() < 8:            # a uniform array only takes its FULL declared
			xs.append(0.0)              # length - a short set is silently dropped
			ys.append(0.0)
			amps.append(0.0)
			rxs.append(1.0)             # never zero: the shader divides by these
			rys.append(1.0)
			cols.append(Vector3.ZERO)
			glows.append(0.0)
		_mat.set_shader_parameter("u_n", _plumes.size())
		_mat.set_shader_parameter("u_px", xs)
		_mat.set_shader_parameter("u_py", ys)
		_mat.set_shader_parameter("u_amp", amps)
		_mat.set_shader_parameter("u_rx", rxs)
		_mat.set_shader_parameter("u_ry", rys)
		_mat.set_shader_parameter("u_col", cols)
		_mat.set_shader_parameter("u_glow", glows)
		_mat.set_shader_parameter("u_time", _phase)
		_mat.set_shader_parameter("u_drift", _drift)
		_mat.set_shader_parameter("u_half", half)
		_mat.set_shader_parameter("u_burst", _burst)
		_mat.set_shader_parameter("u_light", _lamp * half)
		# Constant: the warp gain is the shape of the twist, and modulating it re-warps space under the masses. Loudness
		# reaches the motion through the rate the phase is integrated at (see update), where it can only change the speed.
		_mat.set_shader_parameter("u_swirl", _swirl)
		var rim := Color.from_hsv(fposmod(_rim, 1.0), clampf(_told_sat * 0.9, 0.0, 1.0), 1.0)
		_mat.set_shader_parameter("u_rim", Vector3(rim.r, rim.g, rim.b))

	func draw(ci: CanvasItem, u: float) -> void:
		if _quad == null:
			_quad = FieldQuad.new()
			_quad.material = _mat
			# Deferred: layers draw inside the scene's _draw, no tree changes mid-pass.
			ci.call_deferred("add_child", _quad)
		_quad.px_half = half * u        # matches u_half above
		_quad.queue_redraw()


# ---------------------------------------------------------------------------------
# Rays - god-rays / light shafts angling down from the top edge, swaying slowly, brighter at the top and fading to nothing below:
# the underwater (and fog-lit) light cue.
# ---------------------------------------------------------------------------------
class Rays:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"count": {"label": "Shafts", "type": "count", "default": 5,
			"blurb": "How many shafts of light angle down from above the frame, swaying slowly."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.52,
			"blurb": "Color of the shafts, 0 to 1 around the wheel; they are pale."},
	}


	## How far outside the visible top a shaft starts, as a multiple of the visible half-height. Anything that has an end
	## must begin beyond the frame by a real margin, or a camera easing toward its target walks the end into shot.
	const ORIGIN_OUT := 1.4
	var _rays: Array = []
	var _e := 0.0

	var _told_hue: float = 0.0   # told at its making ([method _init]): what a frame reads

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_hue = num("hue", 0.52)
		for i in int(num("count", 5)):
			_rays.append({
				"x": seed_rng.randf_range(-1.0, 1.0), "ang": seed_rng.randf_range(-0.3, 0.3),
				"w": seed_rng.randf_range(0.05, 0.13), "sway": seed_rng.randf_range(0.08, 0.25),
				"phase": seed_rng.randf() * TAU, "bright": seed_rng.randf_range(0.4, 1.0),
			})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_e = f.energy

	func draw(ci: CanvasItem, u: float) -> void:
		var hue := _told_hue
		for ry: Variant in _rays:
			var sway := sin(t * float(ry.sway) + float(ry.phase)) * 0.07
			# Above the visible top, not on it: `half` is what the camera can see (see [method SceneView.visible_half]), so a
			# shaft starting at -half.y begins on the exact edge of frame and the smallest camera move brings its end cap into
			# shot.
			var top := Vector2((float(ry.x) + sway) * half.x, -half.y * ORIGIN_OUT) * u
			var ang := float(ry.ang) + sway * 0.6
			var dir := Vector2(sin(ang), 1.0).normalized()
			var perp := Vector2(-dir.y, dir.x)
			# Long enough to cross the frame from that raised origin and still run off the bottom.
			var length := (2.4 + ORIGIN_OUT) * half.y * u
			var w0: float = float(ry.w) * half.x * u * 0.35
			var w1: float = float(ry.w) * half.x * u * 1.7
			var br: float = float(ry.bright) * (0.6 + 0.5 * _e)
			var col := Color.from_hsv(hue, 0.28, 1.0)
			var c_top := Color(col.r, col.g, col.b, 0.22 * br)
			var c_bot := Color(col.r, col.g, col.b, 0.0)
			ci.draw_polygon(
				PackedVector2Array([top - perp * w0, top + perp * w0,
					top + dir * length + perp * w1, top + dir * length - perp * w1]),
				PackedColorArray([c_top, c_top, c_bot, c_bot]))


# ---------------------------------------------------------------------------------
# Planet - a real 3D sphere: a smooth-shaded [Mesh3D] icosphere drawn through a private [Lens3D], the way the eye's sclera is
# built, so it is round and lit with a true terminator. Opaque, so the stars behind it are occluded; drawn after the stars by the
# scene.
# ---------------------------------------------------------------------------------
class Planet:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"hue": {"label": "Hue", "type": "fraction", "default": 0.6,
			"blurb": "Base color of the planet, 0 to 1 around the wheel; the seed shifts it up to 0.3 either way."},
	}

	var _lens := Lens3D.new()
	var _sphere: Mesh3D
	var _pos := Vector2.ZERO
	var _size := 0.2
	var _hue := 0.6
	var _sat := 0.5
	var _basis := Basis.IDENTITY
	var _spin := Vector3.ZERO

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_sphere = Mesh3D.icosphere(3)
		_sphere.compute_normals()
		_pos = Vector2(seed_rng.randf_range(-0.7, 0.7), seed_rng.randf_range(-0.4, 0.35))
		_size = seed_rng.randf_range(0.12, 0.28)
		_hue = fposmod(num("hue", 0.6) + seed_rng.randf_range(-0.3, 0.3), 1.0)
		_sat = seed_rng.randf_range(0.30, 0.7)
		_basis = Basis.from_euler(Vector3(seed_rng.randf() * TAU, seed_rng.randf() * TAU, 0.0))
		_spin = Vector3(seed_rng.randf_range(-0.04, 0.04), seed_rng.randf_range(0.03, 0.12), 0.0)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_basis = _basis * Basis.from_euler(_spin * dt)        # the planet turns

	func draw(ci: CanvasItem, u: float) -> void:
		var fov := 50.0
		var dist := 6.0
		_lens.eye = Vector3(0.0, 0.0, dist)
		_lens.look = Vector3.ZERO
		_lens.fov = fov
		_lens.prepare()
		var sc := dist * tan(deg_to_rad(fov) * 0.5)           # world units per screen unit-fraction
		# Place the sphere in 3D so it projects to its screen spot at its screen size, then draw it as a smooth-shaded, opaque
		# sphere.
		var wpos := Vector3(_pos.x * half.x * sc, -_pos.y * half.y * sc, 0.0)
		_sphere.draw_through(ci, _lens, u, _basis, wpos, _size * sc,
			_hue, _sat, 0, 1.0, 0.0, 0.0, 0.18, 0.7, Color(0, 0, 0, 0), true)


# ---------------------------------------------------------------------------------
# Volumetric - real 3D clouds / fog: a field of soft gaussian puffs placed in 3D space, lit volumetrically (sorted from
# the sun inward, accumulating optical depth, so puffs facing the sun are bright and those buried behind others fall
# into shadow), depth-sorted and projected through a private [Lens3D], drifting and billowing over time. Atmospheric,
# so it washes well over other scenes (the LAYER transition can stack it).
# ---------------------------------------------------------------------------------
class Volumetric:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"mode": {"label": "Mode", "type": "text", "default": "cloud",
			"blurb": "What it builds: cloud (three or four billowing sunlit masses in the sky) or fog (a wide bank of haze receding into depth)."},
		"hue": {"label": "Hue", "type": "number", "min": -1.0, "max": 1.0, "default": -1.0,
			"blurb": "Tint of the sunlit side, 0 to 1 around the wheel, the shade 0.55 of a turn away; below 0, warm white and cool gray."},
	}

	var _lens := Lens3D.new()
	var _puffs: Array = []
	var _sun := Vector3(0.4, 0.85, 0.3)
	var _driftx := 0.05
	var _fov := 62.0
	var _mode := "cloud"
	var _energy := 0.0

	var _told_hue: float = 0.0   # told at its making ([method _init]): what a frame reads

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_hue = num("hue", -1.0)
		_mode = txt("mode", "cloud")
		_sun = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.55, 1.0), rng.randf_range(-0.2, 0.5)).normalized()
		_driftx = rng.randf_range(0.03, 0.09) * (1.0 if rng.randf() < 0.5 else -1.0)
		_fov = rng.randf_range(56.0, 70.0)
		if _mode == "fog":
			_build_fog()
		else:
			_build_clouds()
		_relight()

	func _build_clouds() -> void:
		for ci in rng.randi_range(3, 4):           # several billowing masses, spread across the sky
			var ctr := Vector3(rng.randf_range(-2.2, 2.2), rng.randf_range(0.1, 1.3), rng.randf_range(-1.8, -3.5))
			var ext := Vector3(rng.randf_range(0.8, 1.4), rng.randf_range(0.30, 0.55), rng.randf_range(0.6, 1.0))
			for pi in rng.randi_range(44, 72):     # many overlapping puffs so they merge into a mass
				var off := Vector3(rng.randfn(0.0, 0.5), rng.randfn(0.0, 0.42), rng.randfn(0.0, 0.5))
				var pos := ctr + Vector3(off.x * ext.x, off.y * ext.y * 0.7 + ext.y * 0.15, off.z * ext.z)
				var rad := rng.randf_range(0.35, 0.70) * clampf(1.0 - 0.30 * off.length(), 0.45, 1.0)
				_puffs.append({"home": pos, "pos": pos, "r": rad,
					"dens": rng.randf_range(0.6, 1.0), "ph": rng.randf() * TAU, "lit": 1.0})

	func _build_fog() -> void:
		# A wide bank of haze receding into depth. The horizontal spread runs WELL past the frame at
		# every depth (and the drift shifts it), so its edge never slides into view as a hard seam.
		for pi in rng.randi_range(130, 180):
			var pos := Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(-0.7, 0.25), rng.randf_range(-0.5, -6.5))
			_puffs.append({"home": pos, "pos": pos, "r": rng.randf_range(0.7, 1.5),
				"dens": rng.randf_range(0.3, 0.6), "ph": rng.randf() * TAU, "lit": 1.0})

	# Self-shadowing: sort puffs from the sun inward and accumulate optical depth, so the sunlit
	# edge is bright and the buried core darkens - the cue that reads as real cloud volume.
	func _relight() -> void:
		var n := _puffs.size()
		if n == 0:
			return
		var order := range(n)
		order.sort_custom(_sunward)
		var total := 0.0
		for p: Variant in _puffs:
			total += float(p.dens)
		# Walk from the sun inward; lit = exp(-K x fraction-of-the-cloud-already-passed). The fraction (not raw count) keeps
		# the gradient the same whatever the puff count, so more puffs make the cloud denser, not uniformly black.
		var cum := 0.0
		for idx: Variant in order:
			_puffs[idx].lit = exp(-2.2 * (cum / maxf(total, 0.001)))
			cum += float(_puffs[idx].dens)

	## Whether puff [param a] stands nearer the sun than puff [param b] (indices): the order the light reaches them.
	func _sunward(a: int, b: int) -> bool:
		return ((_puffs[a] as Dictionary)["pos"] as Vector3).dot(_sun) > ((_puffs[b] as Dictionary)["pos"] as Vector3).dot(_sun)

	## Whether seen puff [param a] is farther than [param b]: drawn first.
	func _farther(a: Dictionary, b: Dictionary) -> bool:
		return a.d > b.d

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_energy = lerpf(_energy, clampf(f.energy, 0.0, 1.0), 1.0 - exp(-3.0 * dt))
		for p: Variant in _puffs:
			var hm: Vector3 = p.home
			hm.x += _driftx * dt                   # the field drifts across
			p.home = hm
			# a slow billow: each puff bobs and breathes around its home
			p.pos = hm + Vector3(sin(t * 0.30 + float(p.ph)) * 0.06,
				sin(t * 0.40 + float(p.ph) * 1.3) * 0.05, cos(t * 0.25 + float(p.ph)) * 0.06)
		_relight()

	func draw(ci: CanvasItem, u: float) -> void:
		_lens.eye = Vector3.ZERO
		_lens.look = Vector3(0.0, 0.25, -1.0)      # camera looks slightly up into the sky
		_lens.fov = _fov
		_lens.prepare()
		var focal := 1.0 / tan(deg_to_rad(_fov) * 0.5)
		var tint := _told_hue
		var sun_c := Color(1.0, 0.96, 0.88)        # warm sunlit white ...
		var shad_c := Color(0.42, 0.46, 0.6)       # ... cool shadow
		if tint >= 0.0:                            # optional palette tint (e.g. sunset clouds)
			sun_c = Color.from_hsv(tint, 0.12, 1.0)
			shad_c = Color.from_hsv(fposmod(tint + 0.55, 1.0), 0.4, 0.55)
		var vis: Array = []
		for p: Variant in _puffs:
			var d := _lens.depth(p.pos)
			if d > _lens.near:
				vis.append({"p": p, "d": d})
		vis.sort_custom(_farther)        # far first (painter's)
		var base_a := 0.30 if _mode == "fog" else 0.42
		for it: Variant in vis:
			var p: Dictionary = it.p
			var pr := _lens.project(p.pos)
			var rad := float(p.r) * focal / float(it.d) * u
			if rad < 1.0:
				continue
			var lit := float(p.lit)
			var b := (0.5 + 0.55 * lit) * (0.9 + 0.25 * _energy)
			var col := shad_c.lerp(sun_c, lit)
			var a := clampf(float(p.dens) * base_a * (0.85 + 0.3 * _energy), 0.0, 0.95)
			Layer.puff(ci, Vector2(pr.x, pr.y) * u, rad, Color(col.r * b, col.g * b, col.b * b, a))


# ---------------------------------------------------------------------------------
# Flare - a lens flare drawn in front: a bright off-frame source with a starburst and anamorphic streak, plus a chain
# of translucent "ghost" discs and rings along the line from the source through the optical center to the far side.
# Its brightness pulses with the harmonics, and a barrel "fisheye" bows the whole chain outward. Add it last (front).
# ---------------------------------------------------------------------------------
class Flare:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"hue": {"label": "Hue", "type": "fraction", "default": 0.58,
			"blurb": "Color of the flare's source, 0 to 1 around the wheel; its ghost discs stray from -0.18 to +0.22 of it."},
		"fisheye": {"label": "Fisheye", "type": "fraction", "default": 0.22,
			"blurb": "How strongly a barrel distortion bows the source and its chain of discs outward; 0 leaves them straight."},
	}

	var _src := Vector2(0.7, -0.5)
	var _ghosts: Array = []
	var _energy := 0.0
	var _drift := 0.0

	var _told_hue: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_fisheye: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_hue = num("hue", 0.58)
		_told_fisheye = num("fisheye", 0.22)
		var ang := seed_rng.randf() * TAU
		_src = Vector2(cos(ang), sin(ang)) * seed_rng.randf_range(0.5, 0.85)   # source toward an edge
		for i in seed_rng.randi_range(6, 10):
			_ghosts.append({
				"t": seed_rng.randf_range(-0.3, 1.7),         # position along source->center->far line
				"size": seed_rng.randf_range(0.02, 0.09),
				"hue_off": seed_rng.randf_range(-0.18, 0.22),
				"sat": seed_rng.randf_range(0.1, 0.5),
				"ring": seed_rng.randf() < 0.45,
			})
		_drift = seed_rng.randf_range(-1.0, 1.0)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_energy = lerpf(_energy, clampf(0.35 + 0.55 * f.energy + 0.5 * f.beat, 0.0, 1.0), 1.0 - exp(-4.5 * dt))

	# Map a normalized [-1,1] point to pixels, bowing it outward by the barrel "fisheye" first.
	func _px(p: Vector2, k: float, u: float) -> Vector2:
		var d := p * (1.0 + k * p.length_squared())
		return Vector2(d.x * half.x, d.y * half.y) * u

	func draw(ci: CanvasItem, u: float) -> void:
		var base_h: float = _told_hue
		var k_fish: float = _told_fisheye
		var e := _energy
		var src := _src.rotated(0.08 * sin(t * 0.2 + _drift))        # the source drifts slowly
		var src_px := _px(src, k_fish, u)
		var diag := maxf(half.x, half.y) * u
		# Source: a broad halo, a bright core, a radial starburst, and an anamorphic streak.
		Layer.puff(ci, src_px, diag * 0.55 * (0.6 + 0.5 * e), Color.from_hsv(base_h, 0.30, 1.0, 0.10 * e))
		Layer.puff(ci, src_px, diag * 0.12, Color.from_hsv(base_h, 0.12, 1.0, 0.55 * e))
		for s in 10:
			var a := TAU * float(s) / 10.0 + 0.1 * sin(t * 0.3)
			var ln := diag * (0.16 + 0.13 * float(s % 2)) * (0.5 + 0.7 * e)
			ci.draw_line(src_px, src_px + Vector2(cos(a), sin(a)) * ln,
				Color.from_hsv(base_h, 0.2, 1.0, 0.16 * e), maxf(1.0, diag * 0.0035), true)
		ci.draw_line(src_px - Vector2(diag * 0.95, 0), src_px + Vector2(diag * 0.95, 0),
			Color.from_hsv(base_h, 0.25, 1.0, 0.09 * e), maxf(1.0, diag * 0.006), true)
		# Ghosts along the source -> center -> far line.
		for g: Variant in _ghosts:
			var p := src * (1.0 - 2.0 * float(g.t))
			var pp := _px(p, k_fish, u)
			var col := Color.from_hsv(fposmod(base_h + float(g.hue_off), 1.0), float(g.sat), 1.0)
			var gr: float = float(g.size) * diag
			if bool(g.ring):
				var ring := Layer.ellipse(pp, gr, gr, 22)
				ring.append(ring[0])
				ci.draw_polyline(ring, Color(col.r, col.g, col.b, 0.22 * e), maxf(1.0, gr * 0.06), true)
			else:
				Layer.puff(ci, pp, gr, Color(col.r, col.g, col.b, 0.18 * e))


# ---------------------------------------------------------------------------------
# Veil - a composable harmonic obscuring layer: drifting gaussian masses (snow squalls, rain sheets, haze) that swell
# with musical intensity and fade out between, softening and hiding the scene behind. The general form of the snow
# whiteout. Tint with hue/sat/val; floor/gain/max shape how the swell maps to opacity. Add it last (front).
# ---------------------------------------------------------------------------------
class Veil:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"floor": {"label": "Floor", "type": "fraction", "default": 0.12,
			"blurb": "How much musical intensity, 0 to 1, it takes before the veil shows at all."},
		"gain": {"label": "Gain", "type": "number", "min": 0.0, "max": 4.0, "default": 0.9,
			"blurb": "How quickly the veil thickens as intensity rises past the floor."},
		"max": {"label": "Max opacity", "type": "fraction", "default": 0.6,
			"blurb": "The most opaque the veil ever gets, 0 to 1."},
		"hue": {"label": "Hue", "type": "fraction", "default": 0.58,
			"blurb": "Tint of the veil, 0 to 1 around the wheel."},
		"sat": {"label": "Saturation", "type": "fraction", "default": 0.05,
			"blurb": "Color saturation of the veil; near 0 it is white."},
		"val": {"label": "Brightness", "type": "fraction", "default": 1.0,
			"blurb": "Brightness of the veil's color, 0 to 1."},
	}

	var _coverage := 0.0

	var _told_floor: float = 0.0   # told at its making ([method _init]): what a frame reads
	var _told_gain: float = 0.0
	var _told_max: float = 0.0
	var _told_hue: float = 0.0
	var _told_sat: float = 0.0
	var _told_val: float = 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_told_floor = num("floor", 0.12)
		_told_gain = num("gain", 0.9)
		_told_max = num("max", 0.6)
		_told_hue = num("hue", 0.58)
		_told_sat = num("sat", 0.05)
		_told_val = num("val", 1.0)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		var drive := Layer.coverage_drive(f)
		_coverage = lerpf(_coverage, drive, 1.0 - exp(-(3.0 if drive > _coverage else 0.8) * dt))

	func draw(ci: CanvasItem, u: float) -> void:
		var va := clampf((_coverage - _told_floor) * _told_gain, 0.0, _told_max)
		if va <= 0.004:
			return
		var hue := _told_hue
		var sat := _told_sat
		var val := _told_val
		for sc: Variant in Layer.squall_centers(t):
			Layer.puff(ci, Vector2(sc.x * half.x, sc.y * half.y) * u,
				(0.55 + 0.45 * _coverage) * maxf(half.x, half.y) * u,
				Color.from_hsv(hue, sat, val, va))


# ---------------------------------------------------------------------------------
# Surface - the lit water surface far above: a bright wash of light pouring down from a distant sun, and drifting
# caustic ripples (the refracted light-net). Fills the dead space at the top of the underwater scenes. Soft, additive,
# brightest at the top and fading into the depths; brightens and shimmers with the music.
# ---------------------------------------------------------------------------------
class Surface:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"hue": {"label": "Hue", "type": "fraction", "default": 0.54,
			"blurb": "Color of the light pouring down from the surface, 0 to 1 around the wheel."},
		"sun_x": {"label": "Sun position", "type": "signed", "default": null,
			"blurb": "Where the distant sun glows across the top, as a fraction of the half-width (-1 left edge, 1 right). Unset, drawn between -0.45 and 0.45."},
		"caustics": {"label": "Caustics", "type": "count", "default": 8,
			"blurb": "How many wavy bands of refracted light shimmer across the frame, packed toward the top and fading with depth."},
	}

	var _hue := 0.54
	var _sun := 0.0
	var _e := 0.0
	var _caustics: Array = []

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_hue = num("hue", 0.54)
		_sun = num("sun_x", seed_rng.randf_range(-0.45, 0.45))
		for i in int(num("caustics", 8)):
			# Each caustic is a wavy bright band shimmering across the frame, packed toward the top
			# (the light-net is strongest near the surface and dissolves with depth).
			var d := pow(seed_rng.randf(), 1.6)                      # 0 top .. 1 deeper (skewed shallow)
			_caustics.append({
				"y": lerpf(-1.02, 0.35, d), "depth": d,
				"amp": seed_rng.randf_range(0.02, 0.07), "freq": seed_rng.randf_range(1.6, 4.5),
				"speed": seed_rng.randf_range(0.12, 0.4) * (1.0 if seed_rng.randf() < 0.5 else -1.0),
				"phase": seed_rng.randf() * TAU, "w": seed_rng.randf_range(0.015, 0.05),
				"bright": seed_rng.randf_range(0.35, 0.9)})

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_e = lerpf(_e, f.energy, 1.0 - exp(-3.0 * dt))

	func draw(ci: CanvasItem, u: float) -> void:
		var lit := 0.55 + 0.55 * _e
		# The surface glow: a bright gradient band pouring down from the top edge, fading into depth.
		var top := Color.from_hsv(_hue, 0.16, 1.0, 0.30 * lit)
		var midf := Color.from_hsv(_hue, 0.34, 1.0, 0.10 * lit)
		var zero := Color.from_hsv(_hue, 0.4, 1.0, 0.0)
		var x := half.x * u * 1.5
		var y0 := -half.y * u * 1.5
		var y1 := -half.y * u * 0.15
		var y2 := half.y * u * 0.6
		ci.draw_polygon(PackedVector2Array([Vector2(-x, y0), Vector2(x, y0), Vector2(x, y1), Vector2(-x, y1)]),
			PackedColorArray([top, top, midf, midf]))
		ci.draw_polygon(PackedVector2Array([Vector2(-x, y1), Vector2(x, y1), Vector2(x, y2), Vector2(-x, y2)]),
			PackedColorArray([midf, midf, zero, zero]))
		# The distant SUN through the surface: a soft bright bloom at the top, swaying gently.
		var sunp := Vector2((_sun + 0.06 * sin(t * 0.2)) * half.x, -half.y * 0.98) * u
		Layer.puff(ci, sunp, maxf(half.x, half.y) * u * (0.6 + 0.2 * _e), Color.from_hsv(_hue, 0.10, 1.0, 0.22 * lit))
		Layer.puff(ci, sunp, maxf(half.x, half.y) * u * 0.28, Color(1.0, 1.0, 1.0, 0.16 * lit))
		# Caustics: drifting wavy bright bands - the refracted light-net - fading with depth.
		var segs := 22
		for ca: Variant in _caustics:
			var yb: float = float(ca.y)
			var fade := clampf(1.0 - float(ca.depth) * 0.85, 0.08, 1.0)
			var a: float = float(ca.bright) * fade * lit * 0.5
			if a < 0.01:
				continue
			var pts := PackedVector2Array()
			for i in segs + 1:
				var fx := float(i) / float(segs)
				var wx := (fx * 2.0 - 1.0) * half.x
				var wy := yb + float(ca.amp) * sin(wx * float(ca.freq) + t * float(ca.speed) + float(ca.phase)) \
					+ 0.02 * sin(wx * float(ca.freq) * 2.3 - t * float(ca.speed) * 0.7)
				pts.append(Vector2(wx, wy * half.y) * u)
			var col := Color.from_hsv(_hue, 0.2, 1.0, a)
			ci.draw_polyline(pts, Color(col.r, col.g, col.b, a * 0.4), float(ca.w) * half.y * u * 2.2, true)
			ci.draw_polyline(pts, col, maxf(1.0, float(ca.w) * half.y * u * 0.7), true)


# ---------------------------------------------------------------------------------
# Kelp - the sea floor: tall soft kelp fronds swaying up from the bottom, and a few blurry bioluminescent glows pooled
# among them; abstract, transparent, all out of focus in the deep water.
# ---------------------------------------------------------------------------------
class Kelp:
	extends Base
	## What it can be told, as rows ([method Layer.fields_of]); every layer also takes [constant Base.COMMON].
	const FIELDS := {
		"hue": {"label": "Hue", "type": "fraction", "default": 0.48,
			"blurb": "Color of the fronds and the floor's glows, 0 to 1 around the wheel; each frond and glow varies a little from it."},
		"form": {"label": "Form", "type": "text", "default": "kelp",
			"blurb": "The growth habit: kelp (tall, wavy), grass (short, quick), fan (broad, stiff), whip (very tall, thin) or bulb (stubby, fat)."},
		"fronds": {"label": "Fronds", "type": "count", "default": 14,
			"blurb": "How many fronds rise from the floor, swaying more toward their tips."},
		"glows": {"label": "Glows", "type": "count", "default": 4,
			"blurb": "How many blurry bioluminescent lights pool near the floor, pulsing slowly."},
	}

	var _fronds: Array = []
	var _glows: Array = []
	var _hue := 0.5
	var _e := 0.0

	func _init(seed_rng: RandomNumberGenerator, c: Dictionary = {}) -> void:
		super(seed_rng, c)
		_hue = num("hue", 0.48)
		# Plant form: a whole growth habit (how tall, how broad, how stiff, how much it leans), so a reef of short stiff fans
		# reads as a different place from a kelp forest.
		var form := txt("form", "kelp")
		var hs := Vector2(0.55, 1.25)      # height range, unit fractions
		var ws := Vector2(0.02, 0.055)     # width
		var sw := Vector2(0.05, 0.16)      # sway amplitude at the tip
		var rt := Vector2(0.3, 0.8)        # sway rate
		var ln := 0.12                     # lean
		match form:
			"grass":                       # seagrass: short, dense, quick
				hs = Vector2(0.18, 0.42); ws = Vector2(0.010, 0.024)
				sw = Vector2(0.10, 0.24); rt = Vector2(0.7, 1.5); ln = 0.06
			"fan":                         # sea fans / gorgonians: broad, stiff
				hs = Vector2(0.28, 0.62); ws = Vector2(0.07, 0.16)
				sw = Vector2(0.01, 0.05); rt = Vector2(0.15, 0.4); ln = 0.22
			"whip":                        # sea whips: very tall, thin, slow
				hs = Vector2(0.95, 1.6); ws = Vector2(0.008, 0.02)
				sw = Vector2(0.14, 0.30); rt = Vector2(0.2, 0.5); ln = 0.05
			"bulb":                        # bladder wrack: stubby and fat
				hs = Vector2(0.30, 0.70); ws = Vector2(0.09, 0.20)
				sw = Vector2(0.04, 0.11); rt = Vector2(0.4, 0.9); ln = 0.16
		for i in int(num("fronds", 14)):
			_fronds.append({
				"x": seed_rng.randf_range(-1.05, 1.05),
				"h": seed_rng.randf_range(hs.x, hs.y),
				"w": seed_rng.randf_range(ws.x, ws.y),
				"sway": seed_rng.randf_range(sw.x, sw.y), "rate": seed_rng.randf_range(rt.x, rt.y),
				"phase": seed_rng.randf() * TAU, "lean": seed_rng.randf_range(-ln, ln),
				"hue_off": seed_rng.randf_range(-0.06, 0.10), "bright": seed_rng.randf_range(0.5, 1.0)})
		for i in int(num("glows", 4)):
			_glows.append({
				"x": seed_rng.randf_range(-0.9, 0.9), "y": seed_rng.randf_range(0.55, 0.95),
				"size": seed_rng.randf_range(0.12, 0.32), "hue_off": seed_rng.randf_range(-0.05, 0.2),
				"phase": seed_rng.randf() * TAU, "bright": seed_rng.randf_range(0.4, 0.9),
				"near": seed_rng.randf()})     # 0 far/big/soft .. 1 near/tighter/brighter (uneven diffusion)

	func update(f: AudioFeatures, dt: float, h: Vector2) -> void:
		super(f, dt, h)
		_e = lerpf(_e, f.energy, 1.0 - exp(-3.0 * dt))

	func draw(ci: CanvasItem, u: float) -> void:
		var lit := 0.6 + 0.5 * _e
		# Blurry bioluminescent light-source glows pooled on the floor (drawn first, behind the fronds), each at its own depth:
		# far ones bloom big and soft, near ones are tighter and brighter, so they diffuse unevenly. Smooth gaussian puffs, not
		# stacked discs.
		for g: Variant in _glows:
			var pulse := 0.6 + 0.4 * sin(t * 0.6 + float(g.phase))
			var gc := Vector2(float(g.x) * half.x, float(g.y) * half.y) * u
			var near: float = float(g.near)
			var base := float(g.size) * maxf(half.x, half.y) * u
			var hue := fposmod(_hue + float(g.hue_off), 1.0)
			var br: float = float(g.bright) * pulse * lit
			# A wide soft halo (bigger/fainter for far lights) plus a tighter, brighter core (near).
			Layer.puff(ci, gc, base * (2.0 - 1.1 * near), Color.from_hsv(hue, 0.5, 1.0, (0.04 + 0.05 * (1.0 - near)) * br))
			Layer.puff(ci, gc, base * (0.9 - 0.4 * near), Color.from_hsv(hue, 0.4, 1.0, (0.06 + 0.12 * near) * br))
		# Kelp fronds: a wavy strand rooted at the floor, swaying more toward its tip, soft and
		# translucent (blurry silhouettes fading out into the water above).
		var base_y := half.y * u
		var segs := 12
		for fr: Variant in _fronds:
			var pts := PackedVector2Array()
			var cols := PackedColorArray()
			var col := Color.from_hsv(fposmod(_hue + float(fr.hue_off), 1.0), 0.55, 0.5 + 0.4 * lit)
			for i in segs + 1:
				var fy := float(i) / float(segs)                      # 0 root .. 1 tip
				var sway := (float(fr.lean) + float(fr.sway) * sin(t * float(fr.rate) + float(fr.phase) + fy * 2.5)) * fy * fy
				var px := (float(fr.x) + sway) * half.x
				var py := (1.0 - fy * float(fr.h)) * half.y
				pts.append(Vector2(px, py) * u)
				cols.append(Color(col.r, col.g, col.b, (0.5 * float(fr.bright)) * (1.0 - fy) * lit))   # fade to the tip
			var wpx := float(fr.w) * half.x * u
			ci.draw_polyline_colors(pts, cols, wpx * 2.4, true)       # soft wide pass (blur)
			ci.draw_polyline_colors(pts, cols, maxf(1.0, wpx), true)


## The kinds by key: a class of this file, or the path of a script of its own, loaded when a scene asks ([method script_of]).
const REGISTRY := {
	"bed": Bed,
	"surface": Surface,
	"kelp": Kelp,
	"fog": Fog,
	"snow": Snow,
	"rain": Rain,
	"fireflies": Fireflies,
	"stars": Stars,
	"aurora": Aurora,
	"petals": Petals,
	"dust": Dust,
	"bubbles": Bubbles,
	"embers": Embers,
	"cosmos": Cosmos,
	"clouds": Clouds,
	"fire": Fire,
	"vapor": Vapor,
	"rays": Rays,
	"planet": Planet,
	"volumetric": Volumetric,
	"veil": Veil,
	"flare": Flare,
	"elements": "res://src/layers/elements.gd",
	"strands": "res://src/layers/strands.gd",
	"cast": "res://src/stage/cast_layer.gd",
	"land": "res://src/layers/land.gd",
	"isolines": "res://src/layers/isolines.gd",
	"lettering": "res://src/layers/lettering.gd",
	"tiling": "res://src/layers/tiling.gd",
	"ridges": "res://src/layers/ridges.gd",
	"solids": "res://src/layers/solids.gd",
	"shaken": "res://src/layers/shaken.gd",
	"matter": "res://src/layers/matter.gd",
	"caustics": "res://src/layers/caustics.gd",
	"flock": "res://src/layers/flock.gd",
	"binned": "res://src/layers/binned.gd",
	"escape_field": "res://src/layers/escape_field.gd",
	"meshed": "res://src/layers/meshed.gd",
	"bore": "res://src/layers/bore.gd",
	"relay": "res://src/layers/relay_layer.gd",
	"woven": "res://src/layers/woven_layer.gd",
}

## Kinds beside them, by key, each row as [constant REGISTRY] writes one: what a test stands up, empty in the app.
static var extra := {}


## Build a layer by registry key, seeding it from `rng` with its constants baked in.
static func make(key: String, rng: RandomNumberGenerator, cfg := {}) -> Base:
	return script_of(key).new(rng, cfg)


## Whether [param key] names a kind.
static func known(key: String) -> bool:
	return REGISTRY.has(key) or extra.has(key)


## The script of the kind [param key], loaded where its row is a path; null for none. Nothing here keeps a loaded one: a
## caller that asks twice holds it between, or it is compiled twice.
static func script_of(key: String) -> GDScript:
	var row: Variant = REGISTRY.get(key, extra.get(key))
	if row is String:
		return load(row as String) as GDScript
	return row as GDScript


## What the layer [param key] can be told: every setting it reads off its config, as rows - `label`, `type` (a [Types]
## name), `default` (null: drawn from the seed, or worked out, as the `blurb` says), the shared ones first.
## What a timeline's inspector builds its rows from ([SchemaForm]), and what an agent choosing a layer is shown.
static func fields_of(key: String) -> Dictionary:
	var out: Dictionary = Base.COMMON.duplicate(true)
	if known(key):
		out.merge(script_of(key).get("FIELDS") as Dictionary, true)
	return out
